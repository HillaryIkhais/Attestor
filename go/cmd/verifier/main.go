// Package main is the QOREPROOF custody verification service entry point.
//
// It connects to a QoreChain RPC, independently verifies incoming deposits
// using CometBFT light-client proofs, and submits attested credit receipts
// to the SuretyCustody EVM contract.
package main

import (
	"fmt"
	"log"
	"os"

	"attestor/verifier/pkg/cometbft"
	"attestor/verifier/pkg/custody"
	"attestor/verifier/pkg/proof"
)

func main() {
	rpcURL := os.Getenv("QORE_RPC_URL")
	if rpcURL == "" {
		rpcURL = "https://evm-testnet.qore.host"
		log.Printf("QORE_RPC_URL not set, using default: %s", rpcURL)
	}

	contractAddr := os.Getenv("QORE_CUSTODY_CONTRACT")
	if contractAddr == "" {
		log.Fatal("QORE_CUSTODY_CONTRACT environment variable is required")
	}

	trustRoot := os.Getenv("QORE_TRUST_ROOT")
	if trustRoot == "" {
		log.Fatal("QORE_TRUST_ROOT environment variable is required (pinned CometBFT trust root)")
	}

	log.Println("QOREPROOF custody verification service starting...")
	log.Printf("RPC: %s", rpcURL)
	log.Printf("Custody contract: %s", contractAddr)

	// Initialize CometBFT light client with pinned trust root
	lc, err := cometbft.NewLightClient(trustRoot)
	if err != nil {
		log.Fatalf("Failed to initialize light client: %v", err)
	}

	// Initialize proof verifier
	pv := proof.NewVerifier(lc)

	// Initialize custody attestation service
	cs := custody.NewService(contractAddr)

	// Main verification loop (simplified for demonstration)
	// In production, this would watch for new deposits via block scanning
	log.Println("QOREPROOF service ready. Waiting for deposits...")

	_ = rpcURL
	_ = pv
	_ = cs

	fmt.Println("QOREPROOF verifier initialized successfully")
}
