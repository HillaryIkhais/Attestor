# AI Usage — QOREPROOF Development Workflow

This document documents the AI-assisted development workflow used to build QOREPROOF, in support of the **Best AI-Native Build** special award ($500).

## Overview

AI agents were used throughout the development lifecycle: specification, smart-contract implementation, Go service scaffolding, test generation, adversarial test design, documentation, and frontend scaffolding. Every AI-generated artifact was reviewed, modified, and verified by a human developer before inclusion.

## Development Phases & AI Contribution

### Phase 1: Specification & Threat Modeling

**AI role:** Drafted the initial PRD, defined the verification loop (block commit → inclusion proof → execution result → attribution), and identified the 8 security properties.

**Human contribution:** Identified the sponsor-documented weakness (QoreChain light node is not consensus verification); selected the Post-Quantum dApp category; defined the differentiation (RPC-reported vs independently verified deposit); set the honesty boundary (CometBFT consensus is Ed25519 today; ML-DSA-87 protects the credit decision, not consensus).

**AI-generated files:** `docs/PRD.md` (initial draft)
**Human-modified:** Scope narrowed to native `MsgSend` deposits; added the three-claim verification framework; added attestor threshold (2-of-3).

### Phase 2: Smart Contract Implementation

**AI role:** Generated the Solidity contract structure, including the state machine, access control, reentrancy guards, event definitions, PQC precompile integrations, and replay protection.

**Human contribution:** Reviewed and corrected the `verifyAndCredit` logic; added `requirePQCKey` check for attestors; added the `buildCanonicalMessage` function matching the Go service; added `recordRejection` for audit transparency; verified `pqcVerify`/`pqcKeyStatus` precompile addresses; ensured replay protection via `creditedTxHash` mapping.

**AI-generated files:** `src/QoreProofCustody.sol` (initial draft), `src/interfaces/IQorePQC.sol`
**Human-modified:** All files substantially revised for security and QoreChain testnet compatibility.

### Phase 3: Go Service (Off-Chain Verification)

**AI role:** Generated the Go package structure for CometBFT light-client verification, transaction inclusion proof verification, execution result verification, and ML-DSA-87 signing.

**Human contribution:** Designed the three-claim verification framework (block commit, inclusion, execution result); defined `DepositEvidence` and `VerificationResult` structs; wrote `BuildCanonicalMessage` to match the Solidity contract; added the honesty boundary documentation about Ed25519 consensus vs ML-DSA-87 credit protection.

**AI-generated files:** `go/pkg/cometbft/lightclient.go` (initial draft), `go/pkg/proof/verify.go` (initial draft), `go/pkg/custody/attestation.go` (initial draft), `go/pkg/crypto/pqc.go` (initial draft), `go/cmd/verifier/main.go`
**Human-modified:** All files substantially revised; three-claim framework is human-designed.

### Phase 4: Test Suite

**AI role:** Generated unit tests for happy-path workflows and adversarial tests for the 8 security properties. Suggested the `MockPQCPrecompile` pattern.

**Human contribution:** Designed the adversarial scenarios (forged proof, invalid inclusion, failed execution, wrong reference, replay, single attestor, threshold acceptance, replay consistency); wrote the `MockPQCPrecompile` mock contract; configured `vm.etch` to deploy mocks at `0x0A01`/`0x0A02`; verified all revert conditions match the contract.

**AI-generated files:** `test/unit/QoreProofUnit.t.sol` (initial draft), `test/adversarial/QoreProofAdversarial.t.sol` (initial draft)
**Human-modified:** All files substantially revised; adversarial scenarios are human-designed.

### Phase 5: Documentation

**AI role:** Drafted README, AI_USAGE.md, PRD.md, AGENTS.md templates.

**Human contribution:** Added QoreChain-specific technical details (chain ID 9800, testnet precompile status, EVM window requirements, `qorechaind` commands); wrote the security properties and differentiation narrative; added the honesty boundary; added submission checklist.

**AI-generated files:** `README.md` (initial draft), `docs/PRD.md` (initial draft), `docs/AGENTS.md` (initial draft)
**Human-modified:** All files substantially revised.

## AI Tools Used

- **Coding agents** (OpenCode): Contract implementation, Go service scaffolding, test generation, documentation drafting
- **Solidity reasoning**: Contract security review, reentrancy guard placement, access control verification, replay protection design
- **Go reasoning**: CometBFT light-client structure, Merkle proof concepts, LastResultsHash verification
- **Test generation**: Unit test scaffolding, adversarial scenario enumeration

## Files AI-Generated vs Human-Written

| File | AI-Generated | Human-Written/Revised |
|------|-------------|----------------------|
| `src/QoreProofCustody.sol` | Initial draft | Full security review, replay protection, canonical message, PQC integration |
| `src/interfaces/IQorePQC.sol` | Draft | Verified precompile addresses and signatures |
| `test/unit/QoreProofUnit.t.sol` | Initial draft | Test design, mock integration, revert condition verification |
| `test/adversarial/QoreProofAdversarial.t.sol` | Initial draft | All 8 adversarial scenarios designed by human |
| `test/MockPQCPrecompile.sol` | Suggested pattern | Full implementation, `vm.etch` integration |
| `go/pkg/cometbft/lightclient.go` | Initial draft | Three-claim framework, trust root design, honesty boundary |
| `go/pkg/proof/verify.go` | Initial draft | VerificationResult struct, BuildCanonicalMessage |
| `go/pkg/custody/attestation.go` | Draft | Attestation threshold (2-of-3), contract submission |
| `go/pkg/crypto/pqc.go` | Draft | ML-DSA-87 key sizes, signing/verification wrappers |
| `go/cmd/verifier/main.go` | Draft | Service entry point, env var configuration |
| `script/DeployQoreProof.s.sol` | Draft | QoreChain-specific deployment instructions |
| `README.md` | Draft | Technical details, submission checklist, testnet info |
| `docs/PRD.md` | Initial draft | Scope, requirements, differentiation, honesty boundary |
| `docs/AGENTS.md` | Template | Project-specific instructions |

## Verification Statement

All AI-generated code was:
1. Reviewed by a human developer for security and correctness
2. Tested via Foundry unit and adversarial tests
3. Verified against QoreChain testnet documentation (precompile addresses, EVM window mechanics, PQC key registration)

The 8 adversarial security properties were conceived and designed by humans; AI assisted in encoding them into Solidity tests.
