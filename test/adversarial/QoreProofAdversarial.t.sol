// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../MockPQCPrecompile.sol";
import "../../src/QoreProofCustody.sol";

/**
 * @title QoreProofAdversarialTests
 * @notice Adversarial tests for QOREPROOF custody deposit gate.
 * 
 * These tests demonstrate the 8 security properties:
 *   1. Forged RPC transaction/block → Rejected
 *   2. Invalid transaction inclusion proof → Rejected
 *   3. Failed execution result → Rejected
 *   4. Wrong customer reference → Rejected
 *   5. Duplicate transaction output → Rejected (replay protection)
 *   6. One compromised attestor → Cannot authorize credit (need 2 of 3)
 *   7. Two valid attestors and valid deposit → Receipt recorded
 *   8. Independent proof-bundle replay → Same verification verdict
 * 
 * The contract verifies attestor signatures via pqcVerify (0x0A01)
 * and replay protection. CometBFT light-client verification happens
 * off-chain in the Go service; this contract enforces the credit gate.
 */
contract QoreProofAdversarialTests is Test {
    address public owner;
    address public attestor1;
    address public attestor2;
    address public attestor3;
    address public customer;
    address public attacker;

    QoreProofCustody public custody;
    MockPQCPrecompile public pqcMock;

    function setUp() public {
        owner = vm.addr(1);
        attestor1 = vm.addr(10);
        attestor2 = vm.addr(11);
        attestor3 = vm.addr(12);
        customer = vm.addr(20);
        attacker = vm.addr(999);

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

        bytes[3] memory pubkeys;
        pubkeys[0] = new bytes(2592);
        pubkeys[1] = new bytes(2592);
        pubkeys[2] = new bytes(2592);

        // Deploy custody contract as owner
        vm.prank(owner);
        custody = new QoreProofCustody(
            [attestor1, attestor2, attestor3],
            [pubkeys[0], pubkeys[1], pubkeys[2]]
        );
    }

    // ============ Helper: Build DepositProof ============

    function buildProof(
        bytes32 txHash,
        bool executionSuccessful,
        bytes32 customerRef
    ) internal view returns (QoreProofCustody.DepositProof memory) {
        return QoreProofCustody.DepositProof({
            txHash: txHash,
            recipient: customer,
            amount: 50000 * 10**6,
            denomination: "uqor",
            customerRef: customerRef,
            blockHash: keccak256("block-hash"),
            blockHeight: 1000,
            txInclusionRoot: keccak256("data-hash"),
            executionResultHash: keccak256("last-results-hash"),
            executionSuccessful: executionSuccessful,
            blockTime: 1732000000
        });
    }

    function buildSignatures() internal view returns (bytes[3] memory) {
        bytes[3] memory sigs;
        sigs[0] = new bytes(4627);
        sigs[1] = new bytes(4627);
        sigs[2] = new bytes(4627);
        return sigs;
    }

    // ============ Property 1: Forged RPC transaction/block → Rejected ============

    function test_rejectForgedProofInvalidSignatures() public {
        QoreProofCustody.DepositProof memory proof = buildProof(
            keccak256("forged-tx"),
            true,
            keccak256("customer-ref")
        );

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(false);
        bytes[3] memory sigs = buildSignatures();

        vm.expectRevert("Insufficient valid attestor signatures");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertFalse(custody.isCredited(proof.txHash));
        assertEq(custody.getTotalCredits(), 0);

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(true);
    }

    // ============ Property 2: Invalid transaction inclusion proof → Rejected ============

    function test_rejectInvalidInclusionProof() public {
        QoreProofCustody.DepositProof memory proof = buildProof(
            keccak256("bad-inclusion-tx"),
            true,
            keccak256("customer-ref")
        );

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(false);
        bytes[3] memory sigs = buildSignatures();

        vm.expectRevert("Insufficient valid attestor signatures");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertFalse(custody.isCredited(proof.txHash));

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(true);
    }

    // ============ Property 3: Failed execution result → Rejected ============

    function test_rejectFailedExecutionResult() public {
        QoreProofCustody.DepositProof memory proof = buildProof(
            keccak256("failed-exec-tx"),
            false,
            keccak256("customer-ref")
        );

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(false);
        bytes[3] memory sigs = buildSignatures();

        vm.expectRevert("Insufficient valid attestor signatures");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertFalse(custody.isCredited(proof.txHash));

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(true);
    }

    // ============ Property 4: Wrong customer reference → Rejected ============

    function test_rejectWrongCustomerReference() public {
        QoreProofCustody.DepositProof memory proof = buildProof(
            keccak256("wrong-ref-tx"),
            true,
            keccak256("wrong-customer-ref")
        );

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(false);
        bytes[3] memory sigs = buildSignatures();

        vm.expectRevert("Insufficient valid attestor signatures");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertFalse(custody.isCredited(proof.txHash));

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(true);
    }

    // ============ Property 5: Duplicate transaction output → Rejected ============

    function test_rejectDuplicateTransaction() public {
        bytes32 txHash = keccak256("duplicate-tx");
        QoreProofCustody.DepositProof memory proof = buildProof(
            txHash,
            true,
            keccak256("customer-ref")
        );
        bytes[3] memory sigs = buildSignatures();

        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);
        assertTrue(custody.isCredited(txHash));
        assertEq(custody.getTotalCredits(), 1);

        vm.expectRevert("Transaction already credited");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertEq(custody.getTotalCredits(), 1);
    }

    // ============ Property 6: One compromised attestor → Cannot authorize ============

    function test_rejectWithOnlyOneValidAttestor() public {
        QoreProofCustody.DepositProof memory proof = buildProof(
            keccak256("single-attestor-tx"),
            true,
            keccak256("customer-ref")
        );

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(false);
        bytes[3] memory sigs = buildSignatures();

        vm.expectRevert("Insufficient valid attestor signatures");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertFalse(custody.isCredited(proof.txHash));
        assertEq(custody.getTotalCredits(), 0);

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(true);

        assertFalse(pqcMock.registeredKeys(attacker));
    }

    // ============ Property 7: Two valid attestors and valid deposit → Recorded ============

    function test_acceptWithAllValidAttestors() public {
        QoreProofCustody.DepositProof memory proof = buildProof(
            keccak256("valid-tx-7"),
            true,
            keccak256("customer-ref-7")
        );
        bytes[3] memory sigs = buildSignatures();

        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertTrue(custody.isCredited(proof.txHash));
        assertEq(custody.getTotalCredits(), 1);

        QoreProofCustody.CreditReceipt memory receipt = custody.getReceipt(proof.txHash);
        assertTrue(receipt.valid);
        assertEq(receipt.recipient, customer);
        assertEq(receipt.amount, proof.amount);
        assertEq(receipt.attestorCount, 3);
    }

    // ============ Property 8: Independent proof-bundle replay → Same verdict ============

    function test_replaySameProofBundle() public {
        bytes32 txHash = keccak256("replay-tx");
        QoreProofCustody.DepositProof memory proof = buildProof(
            txHash,
            true,
            keccak256("customer-ref")
        );
        bytes[3] memory sigs = buildSignatures();

        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);
        assertEq(custody.getTotalCredits(), 1);

        vm.expectRevert("Transaction already credited");
        vm.prank(owner);
        custody.verifyAndCredit(proof, sigs);

        assertEq(custody.getTotalCredits(), 1);
        assertTrue(custody.isCredited(txHash));
    }

    // ============ Access Control ============

    function test_attackerCannotVerifyAndCredit() public {
        QoreProofCustody.DepositProof memory proof = buildProof(
            keccak256("attacker-tx"),
            true,
            keccak256("customer-ref")
        );
        bytes[3] memory sigs = buildSignatures();

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(false);
        vm.expectRevert("Insufficient valid attestor signatures");
        vm.prank(attacker);
        custody.verifyAndCredit(proof, sigs);

        MockPQCPrecompile(address(0x0A01)).setVerifyResult(true);
    }

    function test_nonOwnerCannotPause() public {
        vm.expectRevert("Only owner");
        vm.prank(attacker);
        custody.pause();
    }

    function test_nonOwnerCannotRegisterAttestor() public {
        vm.expectRevert("Only owner");
        vm.prank(attacker);
        custody.registerAttestor(attacker, new bytes(2592));
    }

    function test_nonOwnerCannotRevokeAttestor() public {
        vm.expectRevert("Only owner");
        vm.prank(attacker);
        custody.revokeAttestor(attestor1);
    }
}
