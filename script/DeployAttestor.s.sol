// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/AttestorCustody.sol";

/**
 * @title DeploySurety
 * @notice Deployment script for FINALITY custody contract on QoreChain Diana testnet.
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
 *    forge script script/DeploySurety.s.sol \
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

contract DeploySurety is Script {
    address public owner;
    address public attestor1;
    address public attestor2;
    address public attestor3;

    function run() external {
        owner = vm.envAddress("OWNER");
        attestor1 = vm.envAddress("ATTESTOR1");
        attestor2 = vm.envAddress("ATTESTOR2");
        attestor3 = vm.envAddress("ATTESTOR3");

        require(owner != address(0), "Set OWNER env var");
        require(attestor1 != address(0), "Set ATTESTOR1 env var");
        require(attestor2 != address(0), "Set ATTESTOR2 env var");
        require(attestor3 != address(0), "Set ATTESTOR3 env var");

        // ML-DSA-87 public keys are 2592 bytes each
        // Replace with actual registered keys from QoreChain SDK/qorechaind
        bytes[3] memory pubkeys;
        pubkeys[0] = new bytes(2592);
        pubkeys[1] = new bytes(2592);
        pubkeys[2] = new bytes(2592);

        // Deploy the custody contract
        SuretyCustody custody = new SuretyCustody(
            [attestor1, attestor2, attestor3],
            [pubkeys[0], pubkeys[1], pubkeys[2]]
        );

        console.log("Deployed SuretyCustody at:", address(custody));
        console.log("Owner:", owner);
        console.log("Attestor 1:", attestor1);
        console.log("Attestor 2:", attestor2);
        console.log("Attestor 3:", attestor3);

        console.log("");
        console.log("POST-DEPLOYMENT STEPS:");
        console.log("1. Close broad EVM window: qorechaind tx pqc close-evm-window --from owner");
        console.log("2. Open restricted window: qorechaind tx pqc open-evm-window 7200 20 1000qor --from owner --allowed-targets <contract_addr>");
        console.log("3. Register attestor pubkeys via registerAttestor()");
        console.log("4. Verify on explore.qore.network (testnet)");
    }
}
