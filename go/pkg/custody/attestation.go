// Package custody handles custody attestation creation and submission
// to the SuretyCustody EVM contract.
//
// It creates ML-DSA-87 attestations from verified deposit proofs and
// submits them with the required threshold of signatures (2-of-3).
package custody

import (
	"fmt"

	"attestor/verifier/pkg/proof"
)

// Service manages custody attestations and contract submission.
type Service struct {
	contractAddress string
}

// NewService creates a custody service.
func NewService(contractAddress string) *Service {
	return &Service{
		contractAddress: contractAddress,
	}
}

// Attestation represents a custody credit attestation ready for submission.
type Attestation struct {
	DepositProof   proof.DepositEvidence `json:"deposit_proof"`
	Signatures     [][]byte              `json:"signatures"` // ML-DSA-87 signatures from attestors
	AttestorIDs    []string              `json:"attestor_ids"`
	CanonicalMsg   []byte                `json:"canonical_message"`
	Verified       bool                  `json:"verified"`
}

// CreateAttestation creates an attestation from verified deposit evidence.
// Requires at least 2 attestor signatures (threshold).
func (s *Service) CreateAttestation(
	ev *proof.DepositEvidence,
	signatures [][]byte,
	attestorIDs []string,
) (*Attestation, error) {
	if len(signatures) < 2 {
		return nil, fmt.Errorf("need at least 2 attestor signatures, got %d", len(signatures))
	}

	if len(signatures) != len(attestorIDs) {
		return nil, fmt.Errorf("signatures and attestor IDs length mismatch")
	}

	canonicalMsg := proof.BuildCanonicalMessage(ev)

	return &Attestation{
		DepositProof: *ev,
		Signatures:   signatures,
		AttestorIDs:  attestorIDs,
		CanonicalMsg: canonicalMsg,
		Verified:     true,
	}, nil
}

// SubmitToContract prepares the transaction data for submission to the
// QoreProofCustody Solidity contract's verifyAndCredit function.
func (s *Service) SubmitToContract(a *Attestation) (map[string]interface{}, error) {
	if !a.Verified {
		return nil, fmt.Errorf("attestation not verified")
	}

	// In production, this would encode the Solidity calldata for:
	// verifyAndCredit(DepositProof calldata proof, bytes[3] calldata signatures)
	// and send it via an EVM transaction.

	txData := map[string]interface{}{
		"to":               s.contractAddress,
		"function":         "verifyAndCredit",
		"deposit_proof":    a.DepositProof,
		"signatures":       a.Signatures,
		"canonical_message": a.CanonicalMsg,
	}

	return txData, nil
}

// GetContractAddress returns the custody contract address.
func (s *Service) GetContractAddress() string {
	return s.contractAddress
}
