// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/AttestorCustody.sol";

/**
 * @title DeployAttestor
 * @notice Deployment script for AttestorCustody contract on QoreChain Diana testnet.
 *
 * CORRECTED DEPLOYMENT PROCEDURE (per QoreChain docs):
 *
 * 1. Fund owner account with 100 test QOR from faucet (dashboard.qorechain.io/faucet)
 *    - Faucet has 24h per-Dashboard-account limit
 *    - Faucet accepts qor1... addresses, NOT 0x... addresses
 *
 * 2. Register owner's ML-DSA-87 PQC key:
 *    qorechaind tx pqc gen-key owner-pqc
 *    qorechaind tx pqc register-key-v2 dilithium5 <pubkey> hybrid --from owner \
 *      --chain-id qorechain-diana --gas 600000 --fees 60000uqor
 *
 * 3. Open UNRESTRICTED EVM window for deployment (no --allowed-targets, no --native-only):
 *    qorechaind tx pqc open-evm-window 7200 20 1000qor --from owner \
 *      --chain-id qorechain-diana --gas 400000 --fees 40000uqor
 *    NOTE: --allowed-targets and --native-only both REFUSE contract creation
 *
 * 4. Deploy this contract:
 *    forge script script/DeployAttestor.s.sol:DeployAttestor \
 *      --rpc-url https://evm-testnet.qore.host \
 *      --private-key <owner_evm_private_key> \
 *      --broadcast
 *
 * 5. Close the broad deployment window:
 *    qorechaind tx pqc close-evm-window --from owner \
 *      --chain-id qorechain-diana --gas 400000 --fees 40000uqor
 *
 * 6. Open RESTRICTED EVM window for contract interaction:
 *    qorechaind tx pqc open-evm-window 7200 20 1000qor --from owner \
 *      --allowed-targets <deployed_contract_address> \
 *      --chain-id qorechain-diana --gas 400000 --fees 40000uqor
 *
 * 7. Register attestor public keys via registerAttestor():
 *    (Called by owner through the restricted EVM window)
 *
 * 8. Verify deployment on testnet explorer (explore.qore.network)
 *
 * IMPORTANT: Only the OWNER needs QOR, PQC registration, and EVM windows.
 * Attestors only need ML-DSA-87 keypairs for OFF-CHAIN signing — their public
 * keys are registered via owner's registerAttestor() call. No attestor EVM
 * windows or QoreChain account keys are needed unless they submit on-chain txs.
 *
 * Estimated gas costs:
 *   - PQC key registration: ~0.09 QOR (600,000 gas × 0.1 uqor)
 *   - Contract deployment: ~0.64 QOR (3,000,000 gas × 0.1 uqor)
 *   - EVM window ops: ~0.04 QOR each
 *   - registerAttestor per call: ~0.01 QOR
 *   Total: well under 1 QOR — 100 QOR faucet claim is ample
 */

contract DeployAttestor is Script {
    address public owner;
    address public attestor1;
    address public attestor2;
    address public attestor3;

    // ML-DSA-87 public keys (2592 bytes each) loaded from QoreChain SDK output
    bytes public attestor1Pubkey;
    bytes public attestor2Pubkey;
    bytes public attestor3Pubkey;

    function run() external {
        vm.startBroadcast();

        owner = vm.envAddress("OWNER");
        attestor1 = vm.envAddress("ATTESTOR1");
        attestor2 = vm.envAddress("ATTESTOR2");
        attestor3 = vm.envAddress("ATTESTOR3");

        require(owner != address(0), "Set OWNER env var");
        require(attestor1 != address(0), "Set ATTESTOR1 env var");
        require(attestor2 != address(0), "Set ATTESTOR2 env var");
        require(attestor3 != address(0), "Set ATTESTOR3 env var");

        // Load ML-DSA-87 public keys from deploy-data.json via environment variables
        // Each key is 2592 bytes hex-encoded (5184 hex chars)
        attestor1Pubkey = vm.envBytes("ATTESTOR1_PUBKEY");
        attestor2Pubkey = vm.envBytes("ATTESTOR2_PUBKEY");
        attestor3Pubkey = vm.envBytes("ATTESTOR3_PUBKEY");

        require(attestor1Pubkey.length == 2592, "ATTESTOR1_PUBKEY must be 2592 bytes");
        require(attestor2Pubkey.length == 2592, "ATTESTOR2_PUBKEY must be 2592 bytes");
        require(attestor3Pubkey.length == 2592, "ATTESTOR3_PUBKEY must be 2592 bytes");

        // Deploy the custody contract with real PQC public keys
        AttestorCustody custody =
            new AttestorCustody([attestor1, attestor2, attestor3], [attestor1Pubkey, attestor2Pubkey, attestor3Pubkey]);

        vm.stopBroadcast();

        console.log("Deployed AttestorCustody at:", address(custody));
        console.log("Owner:", owner);
        console.log("Attestor 1:", attestor1);
        console.log("Attestor 2:", attestor2);
        console.log("Attestor 3:", attestor3);

        console.log("");
        console.log("POST-DEPLOYMENT STEPS:");
        console.log("1. Close broad EVM window: qorechaind tx pqc close-evm-window --from owner");
        console.log(
            "2. Open restricted window: qorechaind tx pqc open-evm-window 7200 20 1000qor --from owner --allowed-targets <contract_addr>"
        );
        console.log("3. Register attestor pubkeys via registerAttestor()");
        console.log("4. Verify on explore.qore.network (testnet)");
    }
}
