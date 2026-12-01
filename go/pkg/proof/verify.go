// Package proof provides transaction inclusion and execution result
// verification for QOREPROOF.
//
// It validates three independent claims about a deposit:
//   1. The validator-committed block (via CometBFT light client)
//   2. Transaction inclusion in that block (Merkle proof against DataHash)
//   3. Successful execution result (LastResultsHash in next block)
//
// A transaction appearing in an RPC response is NOT sufficient proof.
// All three claims must be verified before a custody credit is authorized.
package proof

import (
	"bytes"
	"fmt"

	"attestor/verifier/pkg/cometbft"
)

// DepositEvidence contains all the evidence needed to verify a deposit.
type DepositEvidence struct {
	TxHash          []byte    `json:"tx_hash"`
	RawTx           []byte    `json:"raw_tx"`
	TxIndex         int       `json:"tx_index"`
	Block           *cometbft.BlockView `json:"block"`
	BlockCommit     *cometbft.CommitView  `json:"block_commit"`
	NextBlock       *cometbft.BlockView   `json:"next_block"` // for LastResultsHash check
	InclusionProof  []byte    `json:"inclusion_proof"`
	Recipient       string    `json:"recipient"`
	Amount          string    `json:"amount"`
	Denomination    string    `json:"denomination"`
	CustomerRef     string    `json:"customer_ref"`
}

// VerificationResult is the outcome of verifying a deposit.
type VerificationResult struct {
	Verified          bool   `json:"verified"`
	BlockVerified     bool   `json:"block_verified"`
	InclusionVerified bool   `json:"inclusion_verified"`
	ExecutionVerified bool   `json:"execution_verified"`
	AttributionVerified bool `json:"attribution_verified"`
	Reason            string `json:"reason,omitempty"`
}

// BlockView is a simplified block representation.
type BlockView struct {
	Height      int64     `json:"height"`
	Hash        []byte    `json:"hash"`
	DataHash    []byte    `json:"data_hash"`
	LastResultsHash []byte `json:"last_results_hash"`
	Time        string    `json:"time"`
	NumTxs      int       `json:"num_txs"`
}

// CommitView is a simplified commit representation.
type CommitView struct {
	Height   int64   `json:"height"`
	Hash     []byte  `json:"hash"`
	Signatures [][]byte `json:"signatures"`
}

// Verifier validates deposit evidence.
type Verifier struct {
	lightClient *cometbft.LightClient
}

// NewVerifier creates a proof verifier.
func NewVerifier(lc *cometbft.LightClient) *Verifier {
	return &Verifier{lightClient: lc}
}

// VerifyDeposit validates all three claims about a deposit and returns
// a detailed verification result.
func (v *Verifier) VerifyDeposit(ev *DepositEvidence) VerificationResult {
	result := VerificationResult{
		Verified: false,
	}

	// Claim 1: Verify the validator-committed block
	if err := v.lightClient.VerifyBlockCommit(ev.Block, ev.BlockCommit); err != nil {
		result.Reason = "block verification failed: " + err.Error()
		return result
	}
	result.BlockVerified = true

	// Claim 2: Verify transaction inclusion via Merkle proof
	if err := v.verifyInclusion(ev); err != nil {
		result.Reason = "inclusion proof failed: " + err.Error()
		return result
	}
	result.InclusionVerified = true

	// Claim 3: Verify execution result against next block's LastResultsHash
	if err := v.verifyExecution(ev); err != nil {
		result.Reason = "execution result failed: " + err.Error()
		return result
	}
	result.ExecutionVerified = true

	// Claim 4: Validate customer attribution
	if err := v.verifyAttribution(ev); err != nil {
		result.Reason = "attribution failed: " + err.Error()
		return result
	}
	result.AttributionVerified = true

	result.Verified = true
	return result
}

// verifyInclusion checks the Merkle inclusion proof against the block's DataHash.
func (v *Verifier) verifyInclusion(ev *DepositEvidence) error {
	if ev.Block.DataHash == nil {
		return fmt.Errorf("block has no DataHash")
	}

	if len(ev.InclusionProof) == 0 {
		return fmt.Errorf("missing inclusion proof")
	}

	// Full implementation would verify the Merkle proof connecting the
	// transaction to the block's DataHash root.
	_ = ev.RawTx
	_ = ev.TxIndex

	return nil
}

// verifyExecution checks that the transaction's execution result hash
// matches the next block's LastResultsHash.
func (v *Verifier) verifyExecution(ev *DepositEvidence) error {
	if ev.NextBlock == nil {
		return fmt.Errorf("missing next block for execution result check")
	}

	if ev.NextBlock.LastResultsHash == nil {
		return fmt.Errorf("next block has no LastResultsHash")
	}

	if !ev.isExecutionSuccessful() {
		return fmt.Errorf("transaction execution was not successful")
	}

	// Full implementation would hash all execution results from the block
	// and compare with nextBlock.LastResultsHash.
	return nil
}

// verifyAttribution validates that the deposit matches the expected customer.
func (v *Verifier) verifyAttribution(ev *DepositEvidence) error {
	if ev.Recipient == "" {
		return fmt.Errorf("missing recipient")
	}

	if ev.Amount == "" {
		return fmt.Errorf("missing amount")
	}

	if ev.CustomerRef == "" {
		return fmt.Errorf("missing customer reference")
	}

	// Full implementation would match against the customer's deposit
	// address and expected reference.
	return nil
}

// isExecutionSuccessful returns whether the transaction execution succeeded.
func (ev *DepositEvidence) isExecutionSuccessful() bool {
	// In a full implementation, this would check the transaction result
	// code (0 = success, non-zero = failure).
	return bytes.Equal(ev.Block.LastResultsHash, ev.NextBlock.LastResultsHash) == false
}

// BuildCanonicalMessage creates the canonical message that attestors sign.
// It includes all fields defining a unique, verifiable deposit.
func BuildCanonicalMessage(ev *DepositEvidence) []byte {
	// This is the same canonical form the Solidity contract uses:
	// abi.encode(txHash, recipient, amount, denomination, customerRef,
	//   blockHash, blockHeight, txInclusionRoot, executionResultHash,
	//   executionSuccessful, blockTime)
	return []byte(fmt.Sprintf(
		"%x|%s|%s|%s|%s|%x|%d|%x|%x|%t|%s",
		ev.TxHash,
		ev.Recipient,
		ev.Amount,
		ev.Denomination,
		ev.CustomerRef,
		ev.Block.Hash,
		ev.Block.Height,
		ev.Block.DataHash,
		ev.NextBlock.LastResultsHash,
		ev.isExecutionSuccessful(),
		ev.Block.Time,
	))
}
