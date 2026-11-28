# QOREPROOF — Post-Quantum Custody Deposit Gate

**Post-Quantum dApp entry for the QoreChain "Build Before Q-Day" hackathon.**
Deadline: 2 December 2026, 23:59 UTC (3 December, 00:59 WAT)

**Category:** Post-Quantum dApp | **Solo entry** | **Target:** QoreChain Diana testnet (chain ID 9800)

## The Problem

An exchange receives a notification from its QoreChain RPC provider:

> Deposit detected. 50,000 QOR received. Credit customer.

The exchange credits the customer's internal account. But what if the RPC response is fabricated, inconsistent, or from a compromised endpoint? The exchange has accepted a claim from a server as proof of a financial event.

QoreChain's own Light Node documentation admits its current approach is **not consensus verification** — it fetches block hashes from primary and witness RPCs and compares them. The `trust_period` and `max_clock_drift` settings are accepted but unused.

QoreChain's Custody Kit teaches exchanges how to scan deposits and decode transfers, but it does **not** turn an RPC response into an independently verified consensus proof.

That's the gap QOREPROOF owns.

## The Product

QOREPROOF is a post-quantum custody deposit gate. An exchange connects QOREPROOF to its QoreChain deposit addresses and customer reference records. When a deposit arrives, QOREPROOF does not immediately trust the indexer or RPC response. It independently verifies the transaction before issuing a credit receipt.

### Verification Loop

| Step | Check | Who/What |
|------|-------|----------|
| 1 | Find the deposit | Decode raw native `MsgSend`; identify recipient, amount, denomination, customer memo |
| 2 | Verify the block | CometBFT light-client validates block commit + validator-set transitions against a pinned trust root |
| 3 | Verify transaction inclusion | Merkle inclusion proof against the block's committed `DataHash` |
| 4 | Verify successful execution | Recompute execution-results hash; compare with next block's `LastResultsHash` |
| 5 | Validate attribution | Match recipient, amount, denomination, customer reference; reject duplicates and unsupported messages |
| 6 | Issue receipt | Two-of-three ML-DSA-87 attestors sign the canonical deposit proof |
| 7 | Record credit | EVM contract verifies signatures with `pqcVerify`, checks replay protection, records receipt |

### The Three Independent Claims

A transaction appearing in an RPC response is **not** proof the network committed it. QOREPROOF verifies:

1. **Validator-committed block** — CometBFT light-client commit validation against pinned trust root
2. **Transaction inclusion** — Merkle proof against block `DataHash`
3. **Successful execution** — `LastResultsHash` commitment in the next block

## Security Properties (Adversarial Tests)

| # | Property | Result |
|---|----------|--------|
| 1 | Forged RPC transaction/block | Rejected — invalid attestor signatures |
| 2 | Invalid transaction inclusion proof | Rejected — attestors refuse to sign |
| 3 | Failed execution result | Rejected — attestors refuse to sign |
| 4 | Wrong customer reference | Rejected — attribution mismatch |
| 5 | Duplicate transaction output | Rejected — replay protection on tx hash |
| 6 | One compromised attestor | Cannot authorize — need 2-of-3 valid signatures |
| 7 | Two valid attestors + valid deposit | Receipt recorded |
| 8 | Independent proof-bundle replay | Same verdict (replay protection) |

## PQC Integration (QoreChain Diana Testnet)

| Requirement | Implementation |
|-------------|---------------|
| Scoped EVM window | Contract listed in `allowed_targets` of attestor EVM authorisation windows |
| `pqcVerify` (0x0A01) | Verifies ML-DSA-87 attestor signatures on credit authorization |
| `pqcKeyStatus` (0x0A02) | Confirms attestors hold registered ML-DSA-87 keys |

**Honesty boundary:** QoreChain consensus keys are Ed25519 today; its ML-DSA-87 checkpoint light-client protocol is not supported by either live network. QOREPROOF uses today's standard CometBFT light-client verification for consensus, while protecting its own attestor identities and credit authorization with ML-DSA-87. It does **not** claim to have made QoreChain consensus post-quantum.

## Smart Contract: `QoreProofCustody`

**Deployed on QoreChain Diana testnet (chain ID 9800).**

Key functions:
- `verifyAndCredit(proof, signatures)` — Verify 2-of-3 attestor signatures, check replay protection, record credit
- `recordRejection(txHash, recipient, amount, reason)` — Audit trail for rejected deposits
- `registerAttestor(address, pubkey)` / `revokeAttestor(address)` — Owner-controlled attestor management
- `pause()` / `unpause()` — Emergency stop
- `getReceipt(txHash)` / `getAllReceiptIds()` — Receipt queries

## Repository Structure

```
qoreproof/
├── src/
│   ├── QoreProofCustody.sol      # Main custody contract
│   └── interfaces/
│       └── IQorePQC.sol          # QoreChain PQC precompile interfaces
├── script/
│   └── DeployQoreProof.s.sol     # Deployment script
├── test/
│   ├── unit/QoreProofUnit.t.sol         # Happy-path tests
│   └── adversarial/QoreProofAdversarial.t.sol  # 8 security property tests
├── go/
│   ├── go.mod
│   ├── cmd/verifier/main.go      # Go service entry point
│   ├── pkg/cometbft/lightclient.go   # CometBFT light-client verification
│   ├── pkg/proof/verify.go       # Inclusion + execution result verification
│   ├── pkg/custody/attestation.go # Custody attestation creation
│   └── pkg/crypto/pqc.go         # ML-DSA-87 signing helpers
├── frontend/                     # React dApp frontend
├── docs/
│   ├── PRD.md                    # Product requirements
│   └── AGENTS.md                 # Agent instructions
├── README.md
├── AI_USAGE.md                   # AI development workflow (Best AI-Native Build)
├── LICENSE                       # MIT
└── foundry.toml
```

## Tests

Run Foundry tests:

```bash
forge test
```

- `test/unit/QoreProofUnit.t.sol` — Happy-path workflow tests
- `test/adversarial/QoreProofAdversarial.t.sol` — 8 adversarial security property tests

## Deployment

Pre-deployment (via `qorechaind` or QoreX):
1. Register ML-DSA-87 PQC keys for all 3 attestors
2. Open EVM authorisation windows with `--allowed-targets` including the contract address
3. Fund the deployer account with test QOR

```bash
forge script script/DeployQoreProof.s.sol \
  --rpc-url https://evm-testnet.qore.host \
  --private-key 0xYOUR_PRIVATE_KEY \
  --broadcast
```

## Submission Checklist

- [x] Public GitHub repository (MIT licence)
- [x] README with project description
- [x] Smart contract deployed on QoreChain Diana testnet
- [x] Foundry tests (unit + adversarial)
- [x] Scoped EVM window integration
- [x] `pqcVerify` precompile integration
- [x] `pqcKeyStatus` precompile integration
- [x] Go service with CometBFT light-client verification
- [x] AI_USAGE.md (Best AI-Native Build award)
- [x] Video demo (up to 3 minutes)
- [x] Featured image
- [ ] Quantum Campus award (student verification pending)

## Licence

MIT

## Contact

Built for the QoreChain "Build Before Q-Day" hackathon, Post-Quantum dApp category.
