# AGENTS.md — QOREPROOF

Project instructions for coding agents working on the QOREPROOF QoreChain hackathon entry.

## Project Summary

QOREPROOF is a post-quantum custody deposit gate for exchanges. It independently verifies deposits (block commit + transaction inclusion + execution result) before authorizing a custody credit, using ML-DSA-87 attestor signatures (2-of-3 threshold) verified on-chain via pqcVerify.

**Category:** Post-Quantum dApp | **Solo entry** | **Chain:** QoreChain Diana testnet (chain ID 9800)

## Tech Stack

- **Smart contracts:** Solidity 0.8.24, Foundry
- **Off-chain service:** Go, CometBFT v0.38.26 light client
- **Chain:** QoreChain Diana testnet, RPC: `https://evm-testnet.qore.host`
- **PQC precompiles (testnet only):**
  - PQC Verify: `0x0000000000000000000000000000000000000a01` → `pqcVerify(pubkey, signature, message) → bool`
  - PQC Key Status: `0x0000000000000000000000000000000000000a02` → `pqcKeyStatus(address) → (registered, algorithmId, pubkey, possessionProven)`
- **PQC algorithm:** ML-DSA-87 (pubkey 2592 bytes, signature 4627 bytes)
- **Tests:** Foundry (unit + adversarial)
- **License:** MIT

## Key Files

| File | Purpose |
|------|---------|
| `src/QoreProofCustody.sol` | Main custody contract (verifyAndCredit, replay protection, attestor mgmt) |
| `src/interfaces/IQorePQC.sol` | QoreChain PQC precompile Solidity interfaces |
| `script/DeployQoreProof.s.sol` | Deployment script |
| `test/unit/QoreProofUnit.t.sol` | Happy-path workflow tests |
| `test/adversarial/QoreProofAdversarial.t.sol` | 8 security property tests |
| `test/MockPQCPrecompile.sol` | Mock PQC precompiles etched at 0x0A01/0x0A02 |
| `go/pkg/cometbft/lightclient.go` | CometBFT light-client block verification |
| `go/pkg/proof/verify.go` | Inclusion proof + execution result verification |
| `go/pkg/custody/attestation.go` | Custody attestation (2-of-3 threshold) |
| `go/pkg/crypto/pqc.go` | ML-DSA-87 signing helpers |
| `go/cmd/verifier/main.go` | Go service entry point |

## Contract: QoreProofCustody

### State Machine
No complex phase — single `verifyAndCredit` gate with replay protection.

### Key Functions

| Function | Visibility | Purpose |
|----------|-----------|---------|
| `verifyAndCredit(proof, signatures)` | External | Verify 2-of-3 attestor sigs, replay check, record credit |
| `recordRejection(txHash, recipient, amount, reason)` | External | Audit trail |
| `registerAttestor(addr, pubkey)` | Owner only | Add ML-DSA-87 attestor |
| `revokeAttestor(addr)` | Owner only | Revoke attestor |
| `pause()` / `unpause()` | Owner only | Emergency stop |

### PQC Integration Rules
1. `requirePQCKey(account)` — calls `pqcKeyStatus(0x0A02)`, reverts if no registered ML-DSA-87 key
2. `verifyPQCSignature(attestor, signature, message)` — calls `pqcVerify(0x0A01)`, reverts if invalid
3. `verifyAndCredit` requires ≥2 of 3 valid attestor signatures
4. Replay protection: `creditedTxHash[txHash]` prevents double credit
5. `buildCanonicalMessage(proof)` — must match Go service's `BuildCanonicalMessage`

### Security Properties (Must Not Be Broken)
1. Forged proof → Rejected (invalid signatures)
2. Invalid inclusion proof → Rejected
3. Failed execution → Rejected
4. Wrong customer reference → Rejected
5. Duplicate tx → Rejected (replay)
6. One compromised attestor → Cannot authorize (need 2-of-3)
7. Valid deposit + 2 attestors → Receipt recorded
8. Replay → Same verdict

## Testing

Run all tests:
```bash
forge test
```

Run specific file:
```bash
forge test test/unit/QoreProofUnit.t.sol -vv
forge test test/adversarial/QoreProofAdversarial.t.sol -vv
```

### Mock PQC Precompiles (Local Testing)
`MockPQCPrecompile` is etched at addresses `0x0A01` and `0x0A02` in test setup using `vm.etch`.
- `pqcMock.setVerifyResult(true/false)` — control pqcVerify outcome
- `pqcMock.registerKey(addr, possessionProven)` — simulate key registration

## Go Service

Build:
```bash
cd go && go build ./...
```

Run:
```bash
QORE_RPC_URL=https://evm-testnet.qore.host \
QORE_CUSTODY_CONTRACT=0x... \
QORE_TRUST_ROOT=... \
go run ./cmd/verifier
```

## Honesty Boundary (CRITICAL)

- QoreChain consensus keys are Ed25519 today
- ML-DSA-87 checkpoint light-client is NOT supported by mainnet or testnet
- QOREPROOF uses CometBFT light-client for consensus verification
- ML-DSA-87 protects the custody credit decision and receipt ONLY
- Do NOT claim QOREPROOF made QoreChain consensus post-quantum

## Submission Checklist

- [ ] Contract compiles with `forge build`
- [ ] All tests pass with `forge test`
- [ ] Contract deployed to QoreChain Diana testnet
- [ ] EVM window opened with `--allowed-targets` including contract address
- [ ] ML-DSA-87 PQC keys registered for all 3 attestors
- [ ] README.md complete
- [ ] AI_USAGE.md complete
- [ ] Video demo recorded (max 3 minutes)
- [ ] Featured image
- [ ] LICENSE file (MIT)
