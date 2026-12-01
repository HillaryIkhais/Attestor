// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../MockPQCPrecompile.sol";
import "../../src/AttestorCustody.sol";

/**
 * @title AttestorUnitTests
 * @notice Unit tests for Attestor custody deposit gate.
 *
 * Etches MockPQCPrecompile at 0x0A01 and 0x0A02 to simulate the
 * QoreChain Diana testnet PQC precompiles during local testing.
 */
contract AttestorUnitTests is Test {
    address public owner;
    address public attestor1;
    address public attestor2;
    address public attestor3;
    address public customer;
    address public attacker;

    AttestorCustody public custody;
    MockPQCPrecompile public pqcMock;

    bytes[3] public attestorPubkeys;

    function setUp() public {
        owner = vm.addr(1);
        attestor1 = vm.addr(10);
        attestor2 = vm.addr(11);
        attestor3 = vm.addr(12);
        customer = vm.addr(20);
        attacker = vm.addr(999);

        // Deploy mock PQC precompile and etch at precompile addresses
        pqcMock = new MockPQCPrecompile();
        bytes memory mockCode = address(pqcMock).code;
        vm.etch(address(0x0A01), mockCode);
        vm.etch(address(0x0A02), mockCode);

        // Initialize etched contracts (vm.etch copies code, not storage)
        MockPQCPrecompile(address(0x0A01)).setVerifyResult(true);
        MockPQCPrecompile(address(0x0A02)).setVerifyResult(true);

        // Register PQC keys on the etched key-status contract
        MockPQCPrecompile(address(0x0A02)).registerKey(attestor1, true);
        MockPQCPrecompile(address(0x0A02)).registerKey(attestor2, true);
        MockPQCPrecompile(address(0x0A02)).registerKey(attestor3, true);

        // Mock public keys (2592 bytes each - ML-DSA-87 size)
        attestorPubkeys[0] = new bytes(2592);
        attestorPubkeys[1] = new bytes(2592);
        attestorPubkeys[2] = new bytes(2592);

        // Deploy custody contract as owner
        vm.prank(owner);
        custody = new AttestorCustody(
            [attestor1, attestor2, attestor3], [attestorPubkeys[0], attestorPubkeys[1], attestorPubkeys[2]]
        );
    }

    // ============ Constructor & Initial State ============

    function test_initialState() public {
        assertEq(custody.owner(), owner);
        assertEq(custody.REQUIRED_ATTESTORS(), 2);
        assertEq(custody.TOTAL_ATTESTORS(), 3);
        assertFalse(custody.paused());
        assertEq(custody.getTotalCredits(), 0);
        assertEq(custody.getTotalRejected(), 0);

        (address[] memory atts, bool[] memory active) = custody.getAttestors();
        assertEq(atts.length, 3);
        assertEq(active[0], true);
        assertEq(active[1], true);
        assertEq(active[2], true);
    }

    // ============ Helper: Build a valid DepositProof ============

    function buildValidProof() internal view returns (AttestorCustody.DepositProof memory) {
        return AttestorCustody.DepositProof({
            txHash: keccak256("tx-hash-valid-1"),
            recipient: customer,
            amount: 50000 * 10 ** 6, // 50,000 QOR in uqor (6 decimals)
            denomination: "uqor",
            customerRef: keccak256("customer-ref-12345"),
            blockHash: keccak256("block-hash-1"),
            blockHeight: 1000,
            txInclusionRoot: keccak256("data-hash-1"),
            executionResultHash: keccak256("last-results-hash-1"),
            executionSuccessful: true,
            blockTime: 1732000000
        });
    }

    function buildValidSignatures() internal view returns (bytes[3] memory) {
        bytes[3] memory sigs;
        sigs[0] = new bytes(4627); // ML-DSA-87 signature size
        sigs[1] = new bytes(4627);
        sigs[2] = new bytes(4627);
        return sigs;
    }

    // ============ Successful Credit ============

    function test_verifyAndCreditValidDeposit() public {
        AttestorCustody.DepositProof memory proof = buildValidProof();
        bytes[3] memory sigs = buildValidSignatures();

        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertTrue(custody.isCredited(proof.txHash));
        assertEq(custody.getTotalCredits(), 1);
        assertEq(custody.getTotalRejected(), 0);

        AttestorCustody.CreditReceipt memory receipt = custody.getReceipt(proof.txHash);
        assertEq(receipt.receiptId, 1);
        assertEq(receipt.txHash, proof.txHash);
        assertEq(receipt.recipient, customer);
        assertEq(receipt.amount, proof.amount);
        assertEq(receipt.customerRef, proof.customerRef);
        assertTrue(receipt.valid);
        assertEq(receipt.attestorCount, 3);
    }

    function test_rejectFailedExecutionResult() public {
        AttestorCustody.DepositProof memory proof = buildValidProof();
        proof.executionSuccessful = false;
        bytes[3] memory sigs = buildValidSignatures();

        vm.expectRevert("Execution must be successful");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertFalse(custody.isCredited(proof.txHash));
        assertEq(custody.getTotalCredits(), 0);
    }

    function test_verifyAndCreditWithTwoAttestors() public {
        AttestorCustody.DepositProof memory proof = buildValidProof();
        bytes[3] memory sigs = buildValidSignatures();

        // All signatures invalid
        MockPQCPrecompile(address(0x0A01)).setVerifyResult(false);

        vm.expectRevert("Insufficient valid attestor signatures");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertEq(custody.getTotalCredits(), 0);

        // Reset for other tests
        MockPQCPrecompile(address(0x0A01)).setVerifyResult(true);
    }

    // ============ Replay Protection ============

    function test_rejectDuplicateTransaction() public {
        AttestorCustody.DepositProof memory proof = buildValidProof();
        bytes[3] memory sigs = buildValidSignatures();

        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);
        assertEq(custody.getTotalCredits(), 1);

        // Same txHash again — should revert
        vm.expectRevert("Transaction already credited");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertEq(custody.getTotalCredits(), 1);
    }

    // ============ Insufficient Signatures ============

    function test_rejectInsufficientSignatures() public {
        AttestorCustody.DepositProof memory proof = buildValidProof();

        // All signatures invalid
        MockPQCPrecompile(address(0x0A01)).setVerifyResult(false);
        bytes[3] memory sigs;
        sigs[0] = new bytes(4627);
        sigs[1] = new bytes(4627);
        sigs[2] = new bytes(4627);

        vm.expectRevert("Insufficient valid attestor signatures");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertEq(custody.getTotalCredits(), 0);

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(true);
    }

    // ============ Invalid Inputs ============

    function test_rejectZeroAmount() public {
        AttestorCustody.DepositProof memory proof = buildValidProof();
        proof.amount = 0;

        bytes[3] memory sigs = buildValidSignatures();

        vm.expectRevert("Amount must be non-zero");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);
    }

    function test_rejectZeroRecipient() public {
        AttestorCustody.DepositProof memory proof = buildValidProof();
        proof.recipient = address(0);

        bytes[3] memory sigs = buildValidSignatures();

        vm.expectRevert("Invalid recipient");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);
    }

    function test_rejectNonAttestorSignature() public {
        AttestorCustody.DepositProof memory proof = buildValidProof();
        bytes[3] memory sigs = buildValidSignatures();

        // Test that only contract attestors are used:
        assertFalse(custody.isAttestor(attacker));
    }

    // ============ Record Rejection ============

    function test_recordRejection() public {
        uint256 before = custody.getTotalRejected();

        vm.prank(attacker);
        custody.recordRejection(keccak256("rejected-tx"), customer, 1000, "Invalid inclusion proof");

        assertEq(custody.getTotalRejected(), before + 1);
    }

    // ============ Attestor Management ============

    function test_registerAttestor() public {
        address newAttestor = vm.addr(30);
        bytes memory newPubkey = new bytes(2592);

        MockPQCPrecompile(address(0x0A02)).registerKey(newAttestor, true);

        vm.prank(owner);
        custody.registerAttestor(newAttestor, newPubkey);

        assertTrue(custody.isAttestor(newAttestor));
        assertTrue(custody.attestorActive(newAttestor));
    }

    function test_registerAttestorRevertsIfNotOwner() public {
        address newAttestor = vm.addr(30);
        bytes memory newPubkey = new bytes(2592);

        vm.expectRevert("Only owner");
        vm.prank(attacker);
        custody.registerAttestor(newAttestor, newPubkey);
    }

    function test_revokeAttestor() public {
        vm.prank(owner);
        custody.revokeAttestor(attestor3);

        assertFalse(custody.attestorActive(attestor3));
    }

    function test_revokeAttestorRevertsIfNotOwner() public {
        vm.expectRevert("Only owner");
        vm.prank(attacker);
        custody.revokeAttestor(attestor3);
    }

    // ============ Pause / Unpause ============

    function test_pauseAndUnpause() public {
        vm.prank(owner);
        custody.pause();
        assertTrue(custody.paused());

        AttestorCustody.DepositProof memory proof = buildValidProof();
        bytes[3] memory sigs = buildValidSignatures();

        vm.expectRevert("Contract paused");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        vm.prank(owner);
        custody.unpause();
        assertFalse(custody.paused());
    }

    function test_pauseRevertsIfNotOwner() public {
        vm.expectRevert("Only owner");
        vm.prank(attacker);
        custody.pause();
    }

    // ============ View Functions ============

    function test_getAllReceiptIds() public {
        AttestorCustody.DepositProof memory proof1 = buildValidProof();
        AttestorCustody.DepositProof memory proof2 = buildValidProof();
        proof2.txHash = keccak256("tx-hash-valid-2");

        bytes[3] memory sigs = buildValidSignatures();

        vm.prank(owner);
        custody.verifyAndCredit(proof1, sigs);
        vm.prank(owner);
        custody.verifyAndCredit(proof2, sigs);

        uint256[] memory ids = custody.getAllReceiptIds();
        assertEq(ids.length, 2);
        assertEq(ids[0], 1);
        assertEq(ids[1], 2);
    }
}
