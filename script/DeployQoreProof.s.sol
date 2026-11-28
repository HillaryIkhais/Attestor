// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/QoreProofCustody.sol";

/**
 * @title DeployQoreProof
 * @notice Deployment script for QOREPROOF custody contract on QoreChain.
 * 
 * Pre-deployment (via qorechaind or QoreX):
 *   1. Register ML-DSA-87 PQC keys for all 3 attestors
 *   2. Open EVM authorisation windows with --allowed-targets including this contract
 *   3. Fund the deployer account with test QOR
 * 
 * Usage:
 *   forge script script/DeployQoreProof.s.sol \
 *     --rpc-url https://evm-testnet.qore.host \
 *     --private-key 0x... \
 *     --broadcast
 */
contract DeployQoreProof is Script {
    address public owner;
    address public attestor1;
    address public attestor2;
    address public attestor3;

    bytes[3] public attestorPubkeys;

    function run() external {
        vm.loadBroadcast();

        owner = vm.envAddress("OWNER");
        attestor1 = vm.envAddress("ATTESTOR1");
        attestor2 = vm.envAddress("ATTESTOR2");
        attestor3 = vm.envAddress("ATTESTOR3");

        require(owner != address(0), "Set OWNER env var");
        require(attestor1 != address(0), "Set ATTESTOR1 env var");
        require(attestor2 != address(0), "Set ATTESTOR2 env var");
        require(attestor3 != address(0), "Set ATTESTOR3 env var");

        // ML-DSA-87 public keys are 2592 bytes each
        // These are placeholders — replace with actual registered keys
        attestorPubkeys = new bytes[](3);
        attestorPubkeys[0] = bytes(2592);
        attestorPubkeys[1] = bytes(2592);
        attestorPubkeys[2] = bytes(2592);

        // Deploy the custody contract
        QoreProofCustody custody = new QoreProofCustody(
            [attestor1, attestor2, attestor3],
            [attestorPubkeys[0], attestorPubkeys[1], attestorPubkeys[2]]
        );

        broadcast(custody);

        console.log("Deployed QoreProofCustody at:", address(custody));
        console.log("Owner:", owner);
        console.log("Attestor 1:", attestor1);
        console.log("Attestor 2:", attestor2);
        console.log("Attestor 3:", attestor3);

        console.log("");
        console.log("Next steps:");
        console.log("1. Register ML-DSA-87 PQC keys for all 3 attestors (qorechaind tx pqc register-key-v2)");
        console.log("2. Open EVM authorisation windows with --allowed-targets including the contract address");
        console.log("3. Update attestor pubkeys in the contract via registerAttestor if needed");
        console.log("4. Start the Go verification service with QORE_CUSTODY_CONTRACT set");
    }
}
