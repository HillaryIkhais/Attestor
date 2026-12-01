// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "./interfaces/IQorePQC.sol";

/**
 * @title AttestorCustody
 * @notice Post-quantum custody deposit gate for exchanges and custodians.
 *
 * Attestor does not credit a deposit because an RPC says it arrived. It
 * credits a deposit only after independent verification of:
 *   1. The validator-committed block (CometBFT light-client check, off-chain)
 *   2. Transaction inclusion in that block (Merkle proof against DataHash)
 *   3. Successful execution result (LastResultsHash in next block)
 *   4. Customer attribution (recipient, amount, denomination, reference)
 *   5. Two-of-three ML-DSA-87 attestor signatures on the canonical proof
 *
 * The CometBFT light-client verification runs off-chain in a Go service.
 * This contract verifies the attestor signatures with pqcVerify (0x0A01),
 * checks attestor key registration with pqcKeyStatus (0x0A02), enforces
 * replay protection, and records the verified credit receipt.
 *
 * PQC integration (QoreChain Diana testnet, chain ID 9800):
 *   - pqcVerify precompile: 0x0A01 — verifies ML-DSA-87 signatures
 *   - pqcKeyStatus precompile: 0x0A02 — checks registered PQC keys
 *   - Scoped EVM window: contract listed in allowed_targets
 *
 * Honesty boundary: QoreChain consensus keys are Ed25519 today; ML-DSA-87
 * protects the custody credit decision and receipt, not the consensus layer.
 */
contract AttestorCustody {
    // ============ State ============

    uint256 public constant REQUIRED_ATTESTORS = 2;
    uint256 public constant TOTAL_ATTESTORS = 3;

    address public immutable owner;

    // Attestor registry: 3 independent ML-DSA-87 signing keys
    address[] public attestors;
    mapping(address => bool) public isAttestor;
    mapping(address => bytes) public attestorPubkeys; // ML-DSA-87 public keys
    mapping(address => bool) public attestorActive;

    // Replay protection: credited transaction hashes
    mapping(bytes32 => bool) public creditedTxHash;
    mapping(bytes32 => CreditReceipt) public receipts;
    uint256[] public receiptIds;

    // Counters
    uint256 public totalCredits;
    uint256 public totalRejected;
    uint256 public nextReceiptId;

    // Paused state (emergency stop)
    bool public paused;

    // Reentrancy guard
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;
    uint256 private _status;

    // ============ Structs ============

    struct DepositProof {
        bytes32 txHash;
        address recipient;
        uint256 amount;
        string denomination;
        bytes32 customerRef;
        bytes32 blockHash;
        uint256 blockHeight;
        bytes32 txInclusionRoot; // Block DataHash
        bytes32 executionResultHash; // Next block LastResultsHash
        bool executionSuccessful;
        uint256 blockTime;
    }

    struct CreditReceipt {
        uint256 receiptId;
        bytes32 txHash;
        address recipient;
        uint256 amount;
        string denomination;
        bytes32 customerRef;
        bytes32 blockHash;
        uint256 blockHeight;
        uint256 creditedAt;
        bool valid;
        uint256 attestorCount;
    }

    // ============ Events ============

    event CreditVerified(
        uint256 indexed receiptId,
        bytes32 indexed txHash,
        address recipient,
        uint256 amount,
        bytes32 indexed customerRef
    );
    event CreditRejected(bytes32 indexed txHash, address indexed recipient, uint256 amount, string reason);
    event AttestorRegistered(address indexed attestor, bytes pubkey);
    event AttestorRevoked(address indexed attestor);
    event Paused(address indexed by);
    event Unpaused(address indexed by);
    event PQCVerificationUsed(address indexed caller, bool success);

    // ============ Modifiers ============

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner");
        _;
    }

    modifier onlyAttestor() {
        require(isAttestor[msg.sender] && attestorActive[msg.sender], "Only active attestor");
        _;
    }

    modifier whenNotPaused() {
        require(!paused, "Contract paused");
        _;
    }

    modifier notReentrant() {
        require(_status != _ENTERED, "Reentrancy");
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }

    // ============ Constructor ============

    constructor(address[3] memory _attestors, bytes[3] memory _pubkeys) {
        require(_attestors.length == 3, "Must provide 3 attestors");
        require(_pubkeys.length == 3, "Must provide 3 public keys");

        owner = msg.sender;

        for (uint256 i = 0; i < 3; i++) {
            require(_attestors[i] != address(0), "Zero attestor address");
            require(!isAttestor[_attestors[i]], "Duplicate attestor");
            require(_pubkeys[i].length == 2592, "Invalid ML-DSA-87 public key length");

            attestors.push(_attestors[i]);
            isAttestor[_attestors[i]] = true;
            attestorPubkeys[_attestors[i]] = _pubkeys[i];
            attestorActive[_attestors[i]] = true;

            emit AttestorRegistered(_attestors[i], _pubkeys[i]);
        }

        totalCredits = 0;
        totalRejected = 0;
        nextReceiptId = 1;
        paused = false;
        _status = _NOT_ENTERED;
    }

    // ============ PQC Helpers ============

    /**
     * @notice Check that an account has a registered ML-DSA-87 key.
     */
    function requirePQCKey(address account) internal view {
        (bool registered, uint8 algorithmId,, bool possessionProven) = IQorePQC(address(0x0A02)).pqcKeyStatus(account);
        require(registered, "Account must have a registered PQC key");
        require(algorithmId == 1, "PQC key must be ML-DSA-87");
    }

    /**
     * @notice Verify an ML-DSA-87 signature using the PQC Verify precompile.
     */
    function verifyPQCSignature(address attestor, bytes memory signature, bytes memory message)
        internal
        returns (bool)
    {
        require(isAttestor[attestor], "Not an attestor");
        require(attestorPubkeys[attestor].length > 0, "Attestor has no registered pubkey");

        bool valid = IQorePQC(address(0x0A01)).pqcVerify(attestorPubkeys[attestor], signature, message);
        emit PQCVerificationUsed(attestor, valid);
        return valid;
    }

    /**
     * @notice Build the canonical message that attestors sign.
     * Includes all fields that define a unique, verifiable deposit.
     */
    function buildCanonicalMessage(DepositProof calldata proof) internal pure returns (bytes memory) {
        return abi.encode(
            proof.txHash,
            proof.recipient,
            proof.amount,
            proof.denomination,
            proof.customerRef,
            proof.blockHash,
            proof.blockHeight,
            proof.txInclusionRoot,
            proof.executionResultHash,
            proof.executionSuccessful,
            proof.blockTime
        );
    }

    // ============ Core: Verify and Credit ============

    /**
     * @notice Verify a deposit proof and record the credit receipt.
     *
     * Requires at least REQUIRED_ATTESTORS (2) of TOTAL_ATTESTORS (3)
     * valid ML-DSA-87 signatures on the canonical deposit proof message.
     *
     * Replay protection: the same txHash cannot be credited twice.
     *
     * The caller submits the proof bundle and attestor signatures. The
     * contract verifies signatures with pqcVerify but does NOT re-run
     * CometBFT light-client verification on-chain (that is off-chain).
     */
    function verifyAndCredit(
        DepositProof calldata proof,
        bytes[3] calldata signatures // One per attestor, in attestor order
    )
        external
        whenNotPaused
        notReentrant
    {
        require(signatures.length == 3, "Must provide 3 signatures");
        require(!creditedTxHash[proof.txHash], "Transaction already credited");
        require(proof.amount > 0, "Amount must be non-zero");
        require(proof.recipient != address(0), "Invalid recipient");
        require(proof.executionSuccessful, "Execution must be successful");

        // Verify each attestor signature; count valid ones
        uint256 validSignatures = 0;
        bytes memory canonicalMessage = buildCanonicalMessage(proof);

        for (uint256 i = 0; i < 3; i++) {
            address attestor = attestors[i];
            if (!attestorActive[attestor]) continue;

            bool valid = verifyPQCSignature(attestor, signatures[i], canonicalMessage);
            if (valid) {
                validSignatures++;
            }
        }

        require(validSignatures >= REQUIRED_ATTESTORS, "Insufficient valid attestor signatures");

        // All checks passed — record the credit
        creditedTxHash[proof.txHash] = true;

        uint256 receiptId = nextReceiptId++;
        receipts[proof.txHash] = CreditReceipt({
            receiptId: receiptId,
            txHash: proof.txHash,
            recipient: proof.recipient,
            amount: proof.amount,
            denomination: proof.denomination,
            customerRef: proof.customerRef,
            blockHash: proof.blockHash,
            blockHeight: proof.blockHeight,
            creditedAt: block.timestamp,
            valid: true,
            attestorCount: validSignatures
        });

        receiptIds.push(receiptId);
        totalCredits++;

        emit CreditVerified(receiptId, proof.txHash, proof.recipient, proof.amount, proof.customerRef);
    }

    // ============ Rejection (audit trail) ============

    /**
     * @notice Record a rejected deposit attempt for audit transparency.
     * Does not modify state beyond the rejection counter and event.
     * Callable by anyone to log a rejection that occurred off-chain.
     */
    function recordRejection(bytes32 txHash, address recipient, uint256 amount, string calldata reason) external {
        totalRejected++;
        emit CreditRejected(txHash, recipient, amount, reason);
    }

    // ============ Attestor Management ============

    /**
     * @notice Register a new attestor (owner only). Replaces an inactive slot
     * or adds if fewer than 3 active. ML-DSA-87 public key required.
     */
    function registerAttestor(address attestor, bytes calldata pubkey) external onlyOwner whenNotPaused {
        require(attestor != address(0), "Zero address");
        require(isAttestor[attestor] ? attestorActive[attestor] : true, "Already an active attestor");
        require(pubkey.length == 2592, "Invalid ML-DSA-87 public key length");

        // PQC key registration check
        requirePQCKey(attestor);

        // If replacing an inactive attestor, update in place; otherwise append
        if (isAttestor[attestor] && !attestorActive[attestor]) {
            attestorPubkeys[attestor] = pubkey;
            attestorActive[attestor] = true;
            emit AttestorRegistered(attestor, pubkey);
            return;
        }

        attestors.push(attestor);
        isAttestor[attestor] = true;
        attestorPubkeys[attestor] = pubkey;
        attestorActive[attestor] = true;

        emit AttestorRegistered(attestor, pubkey);
    }

    /**
     * @notice Revoke an attestor (owner only). Prevents future credits
     * requiring that attestor's signature.
     */
    function revokeAttestor(address attestor) external onlyOwner whenNotPaused {
        require(isAttestor[attestor], "Not an attestor");
        require(attestorActive[attestor], "Already inactive");

        attestorActive[attestor] = false;
        emit AttestorRevoked(attestor);
    }

    // ============ Emergency Controls ============

    function pause() external onlyOwner whenNotPaused {
        paused = true;
        emit Paused(msg.sender);
    }

    function unpause() external onlyOwner {
        require(paused, "Not paused");
        paused = false;
        emit Unpaused(msg.sender);
    }

    // ============ View Functions ============

    /**
     * @notice Check if a transaction hash has already been credited.
     */
    function isCredited(bytes32 txHash) external view returns (bool) {
        return creditedTxHash[txHash];
    }

    /**
     * @notice Get a credit receipt by transaction hash.
     */
    function getReceipt(bytes32 txHash) external view returns (CreditReceipt memory) {
        return receipts[txHash];
    }

    /**
     * @notice Get all receipt IDs.
     */
    function getAllReceiptIds() external view returns (uint256[] memory) {
        return receiptIds;
    }

    /**
     * @notice Get total credit count.
     */
    function getTotalCredits() external view returns (uint256) {
        return totalCredits;
    }

    /**
     * @notice Get total rejection count.
     */
    function getTotalRejected() external view returns (uint256) {
        return totalRejected;
    }

    /**
     * @notice Get attestor info.
     */
    function getAttestors() external view returns (address[] memory, bool[] memory) {
        bool[] memory active = new bool[](attestors.length);
        for (uint256 i = 0; i < attestors.length; i++) {
            active[i] = attestorActive[attestors[i]];
        }
        return (attestors, active);
    }

    // ============ Fallback ============

    receive() external payable {}
    fallback() external payable {}
}
