// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title IQorePQC
 * @notice QoreChain PQC precompile interface.
 * 
 * Active on QoreChain Diana testnet (EVM chain ID 9800):
 *   - PQC Verify: 0x0000000000000000000000000000000000000a01
 *   - PQC Key Status: 0x0000000000000000000000000000000000000a02
 * 
 * NOT active on mainnet at time of writing. These addresses return empty
 * data on mainnet; guard against empty return values.
 */
interface IQorePQC {
    /// @notice Verify an ML-DSA-87 (Dilithium-5) signature
    /// @param pubkey The 2592-byte ML-DSA-87 public key
    /// @param signature The 4627-byte ML-DSA-87 signature
    /// @param message The original message bytes
    /// @return valid True if the signature is valid
    function pqcVerify(
        bytes calldata pubkey,
        bytes calldata signature,
        bytes calldata message
    ) external view returns (bool valid);

    /// @notice Check if an account has a registered PQC public key
    /// @param account The Ethereum-style address to check
    /// @return registered True if a PQC key is registered
    /// @return algorithmId The PQC algorithm identifier (1 = ML-DSA-87)
    /// @return pubkey The registered public key bytes (empty if not registered)
    /// @return possessionProven True only if the key was registered with a verified proof of possession
    function pqcKeyStatus(address account)
        external
        view
        returns (bool registered, uint8 algorithmId, bytes memory pubkey, bool possessionProven);
}
