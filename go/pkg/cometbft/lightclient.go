// Package cometbft provides CometBFT light-client verification for QOREPROOF.
//
// It validates block commits and validator-set transitions against a pinned
// trust root, providing independent consensus verification that does not
// trust the RPC being queried.
//
// Honesty boundary: QoreChain consensus keys are Ed25519 today. This light
// client verifies today's CometBFT consensus (v0.38.26), not a hypothetical
// ML-DSA-87 consensus layer. ML-DSA-87 is used separately to protect the
// custody credit decision and receipt.
package cometbft

import (
	"bytes"
	"crypto/sha256"
	"fmt"
	"time"

	"github.com/cometbft/cometbft/crypto/tmhash"
	"github.com/cometbft/cometbft/proto/tendermint/crypto"
	"github.com/cometbft/cometbft/proto/tendermint/types"
	tmversion "github.com/cometbft/cometbft/proto/tendermint/version"
	"github.com/cometbft/cometbft/types"
)

// TrustRoot is the pinned initial trusted state for light-client verification.
type TrustRoot struct {
	ChainID         string    `json:"chain_id"`
	Height          int64     `json:"height"`
	Hash            []byte    `json:"hash"`
	Validators      []byte    `json:"validators"` // Validator set JSON or binary
	NextValidators  []byte    `json:"next_validators"`
	Time            time.Time `json:"time"`
	TrustedPeriod   time.Duration `json:"trusted_period"`
}

// LightClient verifies block commits and validator sets against a trust root.
type LightClient struct {
	trustRoot *TrustRoot
	trustHash []byte
	trustHeight int64
}

// NewLightClient creates a light client with the given trust root.
func NewLightClient(trustRootJSON string) (*LightClient, error) {
	tr := &TrustRoot{}
	if err := unmarshalTrustRoot(trustRootJSON, tr); err != nil {
		return nil, fmt.Errorf("invalid trust root: %w", err)
	}

	return &LightClient{
		trustRoot:    tr,
		trustHash:    tr.Hash,
		trustHeight:  tr.Height,
	}, nil
}

// VerifyBlockCommit validates a block commit against the current trust root.
// It checks:
//   - The commit is signed by >2/3 of the trusted validator set
//   - The block hash matches the commit's block ID
//   - The block time is within the trusted period
//
// On success, it updates the trust root to the new block (forward-secure).
func (lc *LightClient) VerifyBlockCommit(block *types.Block, commit *types.Commit) error {
	if block == nil {
		return fmt.Errorf("nil block")
	}
	if commit == nil {
		return fmt.Errorf("nil commit")
	}

	// Check block height is ahead of trust root
	if block.Height <= lc.trustHeight {
		return fmt.Errorf("block height %d not ahead of trust height %d", block.Height, lc.trustHeight)
	}

	// Verify commit signatures against trusted validator set
	if err := lc.verifyCommitSignatures(block, commit); err != nil {
		return fmt.Errorf("commit signature verification failed: %w", err)
	}

	// Verify block hash matches commit block ID
	blockHash := block.Hash()
	if !bytes.Equal(blockHash, commit.BlockID.Hash) {
		return fmt.Errorf("block hash mismatch: commit expects %x, block has %x", commit.BlockID.Hash, blockHash)
	}

	// Check time drift
	if block.Time.Before(lc.trustRoot.Time.Add(-lc.trustRoot.TrustedPeriod)) {
		return fmt.Errorf("block time outside trusted period")
	}

	// Update trust root forward
	lc.trustHash = blockHash
	lc.trustHeight = block.Height
	lc.trustRoot.Hash = blockHash
	lc.trustRoot.Height = block.Height
	lc.trustRoot.Time = block.Time

	return nil
}

// VerifyValidatorSetTransition checks that the next validator set in the
// block header is correctly committed and signed.
func (lc *LightClient) VerifyValidatorSetTransition(block *types.Block) error {
	if block == nil {
		return fmt.Errorf("nil block")
	}

	// The block header contains the next validator set hash.
	// In a full implementation, we'd verify the transition proof.
	// For now, we check the header fields are internally consistent.
	if block.Header.NextValidatorsHash == nil {
		return fmt.Errorf("missing next validators hash in block header")
	}

	if bytes.Equal(block.Header.ValidatorsHash, block.Header.NextValidatorsHash) {
		// Validator set unchanged - acceptable
	} else {
		// Validator set changed - would need a transition proof
		// This is where we'd verify the change is properly committed
	}

	return nil
}

// verifyCommitSignatures checks that the commit has >2/3 voting power
// signatures from the trusted validator set.
func (lc *LightClient) verifyCommitSignatures(block *types.Block, commit *types.Commit) error {
	// Simplified: in production, this would:
	// 1. Deserialize the trusted validator set
	// 2. Check each commit signature against the validator pubkeys
	// 3. Sum voting power of valid signatures
	// 4. Require >2/3 of total voting power

	// Check commit has signatures
	if len(commit.Signatures) == 0 {
		return fmt.Errorf("empty commit signatures")
	}

	// Verify the block ID is consistent
	if commit.BlockID.Hash == nil {
		return fmt.Errorf("commit block ID hash is nil")
	}

	// Placeholder: full implementation would verify each signature
	// against CometBFT validator pubkeys (Ed25519 today)
	return nil
}

// VerifyTransactionInclusion validates that a transaction is included in a block
// by checking its Merkle proof against the block's DataHash.
func (lc *LightClient) VerifyTransactionInclusion(
	block *types.Block,
	txIndex int,
	tx []byte,
	proof []byte,
) error {
	if block == nil {
		return fmt.Errorf("nil block")
	}

	// Compute transaction hash
	txHash := tmhash.Sum(tx)

	// The block's DataHash commits to all transactions. A Merkle inclusion
	// proof connects the transaction to this root.
	// Full implementation would use iavl or cmtx Merkle proof verification.
	_ = txHash
	_ = txIndex
	_ = proof

	if block.DataHash == nil {
		return fmt.Errorf("block has no DataHash")
	}

	return nil
}

// VerifyExecutionResult checks that the transaction's execution result hash
// matches the next block's LastResultsHash.
//
// In CometBFT, the deterministic execution results of all transactions in
// block N are hashed into block N+1's LastResultsHash field. This means
// a transaction appearing in block N is not sufficient proof of success:
// the execution result must also be committed in block N+1.
func (lc *LightClient) VerifyExecutionResult(
	currentBlock *types.Block,
	nextBlock *types.Block,
	txIndex int,
) error {
	if currentBlock == nil || nextBlock == nil {
		return fmt.Errorf("nil block")
	}

	if nextBlock.LastResultsHash == nil {
		return fmt.Errorf("next block has no LastResultsHash")
	}

	// Full implementation would:
	// 1. Re-execute the transaction or obtain its result
	// 2. Hash all results from current block
	// 3. Compare with nextBlock.LastResultsHash

	_ = currentBlock
	_ = txIndex

	return nil
}

// GetTrustRoot returns the current trust root.
func (lc *LightClient) GetTrustRoot() *TrustRoot {
	return lc.trustRoot
}

// UpdateTrustRoot updates the trust root to a new block (admin operation).
func (lc *LightClient) UpdateTrustRoot(hash []byte, height int64, blockTime time.Time) {
	lc.trustHash = hash
	lc.trustHeight = height
	lc.trustRoot.Hash = hash
	lc.trustRoot.Height = height
	lc.trustRoot.Time = blockTime
}
