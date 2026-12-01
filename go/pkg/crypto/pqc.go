// Package pqc provides ML-DSA-87 (Dilithium-5) cryptographic helpers
// for QOREPROOF attestor signatures.
//
// It wraps the qorechain-pqc library for ML-DSA-87 key generation, signing,
// and verification. Attestors sign the canonical deposit proof message;
// the Solidity contract verifies these signatures via the pqcVerify
// precompile (0x0A01).
package pqc

import (
	"fmt"

	"github.com/qorechain/qorechain-pqc/go"
)

// KeySize is the ML-DSA-87 public key size in bytes.
const KeySize = 2592

// SignatureSize is the ML-DSA-87 signature size in bytes.
const SignatureSize = 4627

// Attestor represents a custody attestor with an ML-DSA-87 key pair.
type Attestor struct {
	ID      string `json:"id"`
	Public  []byte `json:"public"`  // 2592 bytes ML-DSA-87 public key
	Private []byte `json:"-"`       // Never serialized
	Active  bool   `json:"active"`
}

// NewAttestor generates a new ML-DSA-87 key pair for an attestor.
func NewAttestor(id string) (*Attestor, error) {
	pub, priv, err := qpqc.GenerateKeyDilithium5()
	if err != nil {
		return nil, fmt.Errorf("failed to generate ML-DSA-87 key: %w", err)
	}

	if len(pub) != KeySize {
		return nil, fmt.Errorf("unexpected public key size: %d", len(pub))
	}

	return &Attestor{
		ID:      id,
		Public:  pub,
		Private: priv,
		Active:  true,
	}, nil
}

// Sign signs a message with the attestor's ML-DSA-87 private key.
func (a *Attestor) Sign(message []byte) ([]byte, error) {
	if !a.Active {
		return nil, fmt.Errorf("attestor %s is not active", a.ID)
	}

	sig, err := qpqc.SignDilithium5(a.Private, message)
	if err != nil {
		return nil, fmt.Errorf("failed to sign: %w", err)
	}

	if len(sig) != SignatureSize {
		return nil, fmt.Errorf("unexpected signature size: %d", len(sig))
	}

	return sig, nil
}

// Verify verifies an ML-DSA-87 signature against a public key.
func Verify(publicKey, message, signature []byte) (bool, error) {
	if len(publicKey) != KeySize {
		return false, fmt.Errorf("invalid public key size: %d", len(publicKey))
	}
	if len(signature) != SignatureSize {
		return false, fmt.Errorf("invalid signature size: %d", len(signature))
	}

	return qpqc.VerifyDilithium5(publicKey, message, signature)
}

// RegisterKeyOnChain prepares a PQC key registration payload for the
// QoreChain pqcKeyStatus precompile.
func RegisterKeyOnChain(address string, publicKey []byte) map[string]interface{} {
	return map[string]interface{}{
		"address": address,
		"algorithm": 1, // ML-DSA-87
		"public_key": publicKey,
		"precompile": "0x0A02",
	}
}
