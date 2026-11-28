# FINALITY — Testnet Deployment Guide

**Target:** QoreChain Diana testnet (EVM chain ID 9800)
**Faucet:** https://dashboard.qorechain.io/faucet (sign-in required, 24h per Dashboard account limit)

## Critical Corrections (Read Before Deploying)

| # | Correction | Why |
|---|-----------|-----|
| 1 | **Only the OWNER needs QOR** | The faucet has a 24-hour per-Dashboard-account limit. Don't waste claims on attestors. |
| 2 | **Attestors need no QOR or EVM windows** | Their ML-DSA-87 public keys are registered via the owner's `registerAttestor()` call. Off-chain signing doesn't require on-chain accounts. |
| 3 | **No `--allowed-targets` during deployment** | `--allowed-targets` and `--native-only` both **refuse contract creation**. Deploy with an unrestricted window first. |
| 4 | **Gas ≠ QOR** | 600,000 gas × 0.1 uqor = 60,000 uqor = **0.06 QOR**. A 3M gas deployment ≈ 0.64 QOR. 100 QOR faucet claim is ample. |

---

## Step 0: Claim Testnet QOR

1. Open https://dashboard.qorechain.io/faucet and sign in to your Dashboard account.
2. Request 100 test QOR for your owner's `qor1...` address.
   - The faucet **rejects `0x...` addresses** — use the `qor1...` form.
   - The faucet has a **24-hour cooldown per Dashboard account**.
3. Verify the balance: `https://api-testnet.qore.host/cosmos/bank/v1beta1/balances/<your_qor1_address>`

---

## Step 1: Register Owner's ML-DSA-87 PQC Key

The owner's account must have a registered post-quantum key before opening an EVM window.

```bash
# Generate a Dilithium-5 key
qorechaind tx pqc gen-key owner-pqc

# Register the key (this is the ONE classical-signed transaction allowed for new accounts)
qorechaind tx pqc register-key-v2 dilithium5 <pubkey_hex> hybrid \
  --from owner \
  --chain-id qorechain-diana \
  --gas 600000 --fees 60000uqor

# Verify registration
qorechaind query pqc account <owner_qor1_address>
# or: curl https://api-testnet.qore.host/qorechain/pqc/v1/account/<owner_qor1_address>
```

**Expected output:** `possession_proven: true` (optional but recommended), `algorithm_id: 1` (ML-DSA-87)

---

## Step 2: Open Unrestricted EVM Window (for Deployment)

**Critical:** Do NOT use `--allowed-targets` or `--native-only` here — both refuse contract creation.

```bash
qorechaind tx pqc open-evm-window 7200 20 1000qor \
  --from owner \
  --chain-id qorechain-diana \
  --gas 400000 --fees 40000uqor

# Verify the window
qorechaind query pqc evm-window <owner_qor1_address>
# or: curl https://api-testnet.qore.host/qorechain/pqc/v1/evm_window/<owner_qor1_address>
```

**Expected output:** `blocks: 7200, max-txs: 20, max-value: 1000qor, native_only: null, allowed_targets: null`

---

## Step 3: Deploy SuretyCustody

Set environment variables and deploy:

```bash
export OWNER=<owner_evm_0x_address>
export ATTESTOR1=<attestor1_evm_0x_address>
export ATTESTOR2=<attestor2_evm_0x_address>
export ATTESTOR3=<attestor3_evm_0x_address>

forge script script/DeploySurety.s.sol \
  --rpc-url https://evm-testnet.qore.host \
  --private-key <owner_evm_private_key> \
  --broadcast
```

**Record:** Contract address, transaction hash, gas used.

---

## Step 4: Close Deployment Window

```bash
qorechaind tx pqc close-evm-window \
  --from owner \
  --chain-id qorechain-diana \
  --gas 400000 --fees 40000uqor
```

---

## Step 5: Open Restricted EVM Window

Restrict the window to only the deployed contract address:

```bash
qorechaind tx pqc open-evm-window 7200 20 1000qor \
  --from owner \
  --allowed-targets <deployed_contract_address> \
  --chain-id qorechain-diana \
  --gas 400000 --fees 40000uqor
```

---

## Step 6: Register Attestor Public Keys

Call `registerAttestor()` for each attestor through the restricted window:

```bash
# Example: register attestor 1
forge script script/RegisterAttestors.s.sol \
  --rpc-url https://evm-testnet.qore.host \
  --private-key <owner_evm_private_key> \
  --broadcast
```

Or via `cast`:
```bash
cast send <contract_address> \
  "registerAttestor(address,bytes)" \
  <attestor1_address> <attestor1_ml_dsa_pubkey_hex> \
  --rpc-url https://evm-testnet.qore.host \
  --private-key <owner_evm_private_key>
```

Repeat for attestors 2 and 3.

**Verify:** `cast call <contract_address> "getAttestors()" --rpc-url https://evm-testnet.qore.host`

---

## Step 7: Live Testnet Verification

Run these end-to-end tests against the live testnet:

| Test | Expected Result |
|------|----------------|
| `isCredited(tx_hash)` for a fresh deposit | `false` (not yet credited) |
| Submit valid 2-of-3 attestation | `CreditVerified` event emitted |
| Submit duplicate tx_hash | Revert: "Transaction already credited" |
| Submit invalid signatures | Revert: "Insufficient valid attestor signatures" |
| Query `getReceipt(tx_hash)` | Returns valid receipt with attestor count |
| Query `getTotalCredits()` | Increments after each successful credit |

---

## Step 8: Verify on Block Explorer

- **Testnet Explorer:** https://explore.qore.network (toggle to Testnet)
- **Contract Address:** `<deployed_address>`
- **Verify:** Contract bytecode matches, all state variables correct

---

## Estimated Gas Costs

| Operation | Gas | QOR Cost |
|-----------|-----|----------|
| PQC key registration | ~600,000 | ~0.06 QOR |
| EVM window open | ~400,000 | ~0.04 QOR |
| Contract deployment | ~3,000,000 | ~0.30 QOR |
| EVM window close | ~400,000 | ~0.04 QOR |
| EVM window reopen | ~400,000 | ~0.04 QOR |
| registerAttestor × 3 | ~200,000 each | ~0.06 QOR total |
| **Total** | **~5,200,000** | **~0.54 QOR** |

**100 QOR faucet claim provides ~185x headroom.**

---

## Security Notes

- ✅ **Keep all secrets local** — never commit private keys, mnemonics, or `.env` to Git
- ✅ **Protect `/tmp/surety-deploy/deploy-data.json`** — it contains recovery and signing secrets
- ✅ **Do not regenerate keys** — use the existing attestor keypairs
- ✅ **Attestors need no on-chain presence** unless they submit transactions
- ✅ **Report actual transaction hashes** — do not describe simulated results as live

---

## If You Need More QOR

The faucet has a 24-hour cooldown per Dashboard account. If you exhaust the 100 QOR:
1. Wait 24 hours and claim again from the same Dashboard account
2. Or transfer QOR from the owner account to any account that needs it (using hybrid-signed bank send)

---

## Official References

- [Faucet](https://docs.qorechain.io/dashboard/faucet/)
- [Deploy in 5 Minutes](https://docs.qorechain.io/getting-started/deploy-in-5-minutes/)
- [EVM Authorization Window Reference](https://docs.qorechain.io/developer-guide/evm-window-reference/)
- [Testnet Endpoints](https://docs.qorechain.io/getting-started/connecting-to-testnet/)
