# QOREPROOF — Product Requirements Document

**Project:** QOREPROOF — Post-Quantum Custody Deposit Gate
**Hackathon:** QoreChain "Build Before Q-Day"
**Category:** Post-Quantum dApp
**Target chain:** QoreChain Diana testnet (EVM chain ID 9800)
**Deadline:** 2 December 2026, 23:59 UTC

## 1. Problem Statement

Exchanges and custodians accept RPC-reported deposits as proof of financial events. QoreChain's own Light Node documentation admits its current approach is not consensus verification — it compares block hashes from primary/witness RPCs, and `trust_period`/`max_clock_drift` are unused. The Custody Kit teaches deposit scanning but does not turn an RPC response into an independently verified consensus proof.

## 2. Product Vision

A post-quantum custody deposit gate that independently verifies deposits before crediting customer accounts. Not "deposit found" — "deposit proven."

## 3. Core Verification Loop

| Step | Check | Implementation |
|------|-------|---------------|
| 1 | Find deposit | Decode native `MsgSend`; recipient, amount, denomination, customer memo |
| 2 | Verify block | CometBFT light-client block commit + validator-set transitions vs pinned trust root |
| 3 | Verify inclusion | Merkle inclusion proof against block `DataHash` |
| 4 | Verify execution | Transaction results hash vs next block's `LastResultsHash` |
| 5 | Validate attribution | Recipient, amount, denomination, customer reference; reject duplicates |
| 6 | Issue receipt | 2-of-3 ML-DSA-87 attestor signatures on canonical proof |
| 7 | Record credit | EVM contract: `pqcVerify` + replay protection + receipt storage |

## 4. Smart Contract: `QoreProofCustody`

### State
- 3 attestor addresses with ML-DSA-87 public keys
- `creditedTxHash` mapping (replay protection)
- `receipts` mapping (tx hash → credit receipt)
- `totalCredits`, `totalRejected` counters
- `paused` emergency flag
- Owner (attestor management, pause/unpause)

### Functions

| Function | Caller | Purpose |
|----------|--------|---------|
| `verifyAndCredit` | Any (with valid signatures) | Verify 2-of-3 attestor signatures, replay check, record credit |
| `recordRejection` | Any | Audit trail for rejected deposits |
| `registerAttestor` | Owner | Register new ML-DSA-87 attestor |
| `revokeAttestor` | Owner | Revoke attestor |
| `pause` / `unpause` | Owner | Emergency stop |
| `getReceipt` / `getAllReceiptIds` | Any | Query receipts |

### PQC Integration
- `pqcVerify` (0x0A01): Verify ML-DSA-87 attestor signatures
- `pqcKeyStatus` (0x0A02): Check attestor key registration

## 5. Go Service (Off-Chain Verification)

### Packages
- `pkg/cometbft` — Light client: block commit verification, validator-set transitions
- `pkg/proof` — Inclusion proof + execution result verification (3 claims)
- `pkg/custody` — Attestation creation (2-of-3 threshold), contract submission
- `pkg/crypto` — ML-DSA-87 key generation, signing, verification
- `cmd/verifier` — Service entry point

### Verification Result
```
VerificationResult {
  verified: bool
  block_verified: bool
  inclusion_verified: bool
  execution_verified: bool
  attribution_verified: bool
  reason: string
}
```

## 6. Security Properties (Adversarial)

1. Forged RPC transaction/block → Rejected
2. Invalid transaction inclusion proof → Rejected
3. Failed execution result → Rejected
4. Wrong customer reference → Rejected
5. Duplicate transaction output → Rejected (replay protection)
6. One compromised attestor → Cannot authorize (need 2-of-3)
7. Two valid attestors + valid deposit → Receipt recorded
8. Independent proof-bundle replay → Same verdict

## 7. Honesty Boundary

QoreChain consensus keys are Ed25519 today. ML-DSA-87 checkpoint light-client is not supported by either live network. QOREPROOF uses CometBFT light-client verification for consensus; ML-DSA-87 protects the credit decision and receipt only.

## 8. Submission Requirements

- [ ] Public GitHub repo under MIT licence
- [ ] README with project description
- [ ] Video demo (max 3 minutes)
- [ ] Testnet addresses disclosed
- [ ] Foundry tests
- [ ] Two-stage QCAI audit
- [ ] Scoped EVM window
- [ ] pqcVerify integration
- [ ] AI_USAGE.md (Best AI-Native Build)

## 9. Prize Targets

| Award | Prize | Requirement |
|-------|-------|-------------|
| Post-Quantum dApp 1st | $1,500 | Category entry |
| Best AI-Native Build | $500 | AI_USAGE.md |
| Quantum Campus | $500 | All team members verified students |

## 10. Out of Scope

- EVM token deposits (native `MsgSend` only in v1)
- ML-DSA-87 consensus (honesty boundary)
- Cross-chain bridges
- Fiat on/off-ramps
