// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "../src/interfaces/IQorePQC.sol";

/**
 * @title MockPQCPrecompile
 * @notice Mock of QoreChain PQC precompiles for local Foundry testing.
 * 
 * Etched at 0x0A01 (PQC Verify) and 0x0A02 (PQC Key Status) during test setup.
 * Allows tests to control signature verification outcomes and key registration.
 */
contract MockPQCPrecompile is IQorePQC {
    bool public verifyResult;
    bytes32 public lastMessageHash;
    address public lastCaller;
    uint256 public verifyCallCount;

    mapping(address => bool) public registeredKeys;
    mapping(address => bool) public possessionProven;

    constructor() {
        verifyResult = true;
    }

    function setVerifyResult(bool result) external {
        verifyResult = result;
    }

    function setVerifyResultFor(address attestor, bool result) external {
        // Per-attestor override: if set, use it; otherwise use global
        // Implemented via a mapping in derived tests if needed
    }

    function registerKey(address account, bool possessionProven_) external {
        registeredKeys[account] = true;
        possessionProven[account] = possessionProven_;
    }

    function revokeKey(address account) external {
        registeredKeys[account] = false;
    }

    function pqcVerify(
        bytes calldata pubkey,
        bytes calldata signature,
        bytes calldata message
    ) external view override returns (bool valid) {
        lastCaller = msg.sender;
        lastMessageHash = keccak256(message);
        verifyCallCount++;
        return verifyResult;
    }

    function pqcKeyStatus(
        address account
    ) external view override returns (
        bool registered,
        uint8 algorithmId,
        bytes memory pubkey,
        bool possessionProven_
    ) {
        registered = registeredKeys[account];
        algorithmId = 1; // ML-DSA-87
        pubkey = new bytes(0);
        possessionProven_ = possessionProven[account];
    }
}
