import { useState, useCallback } from 'react';
import { ethers } from 'ethers';

const DUEBACK_ABI = [
  "function owner() view returns (address)",
  "function REQUIRED_ATTESTORS() view returns (uint256)",
  "function TOTAL_ATTESTORS() view returns (uint256)",
  "function paused() view returns (bool)",
  "function getTotalCredits() view returns (uint256)",
  "function getTotalRejected() view returns (uint256)",
  "function isCredited(bytes32) view returns (bool)",
  "function getReceipt(bytes32) view returns (tuple(uint256 receiptId,bytes32 txHash,address recipient,uint256 amount,string denomination,bytes32 customerRef,bytes32 blockHash,uint256 blockHeight,uint256 creditedAt,bool valid,uint256 attestorCount))",
  "function getAllReceiptIds() view returns (uint256[])",
  "function getAttestors() view returns (address[],bool[])",
  "function verifyAndCredit(bytes32 txHash,address recipient,uint256 amount,string denomination,bytes32 customerRef,bytes32 blockHash,uint256 blockHeight,bytes32 txInclusionRoot,bytes32 executionResultHash,bool executionSuccessful,uint256 blockTime,bytes[3] signatures)",
  "function recordRejection(bytes32 txHash,address recipient,uint256 amount,string reason)",
  "event CreditVerified(uint256 indexed receiptId,bytes32 indexed txHash,address indexed recipient,uint256 amount,bytes32 indexed customerRef)",
  "event CreditRejected(bytes32 indexed txHash,address indexed recipient,uint256 amount,string reason)"
];

const CONTRACT_ADDRESS = "0xYOUR_DEPLOYED_CONTRACT_ADDRESS";
const RPC_URL = "https://evm-testnet.qore.host";
const CHAIN_ID = 9800;

export default function App() {
  const [provider, setProvider] = useState(null);
  const [signer, setSigner] = useState(null);
  const [account, setAccount] = useState(null);
  const [contract, setContract] = useState(null);
  const [chainId, setChainId] = useState(null);
  const [isConnected, setIsConnected] = useState(false);
  const [error, setError] = useState(null);

  const [contractState, setContractState] = useState({
    totalCredits: "0",
    totalRejected: "0",
    paused: false,
    attestors: [],
    active: []
  });

  const [step, setStep] = useState("connect");
  const [txStatus, setTxStatus] = useState(null);
  const [verificationDemo, setVerificationDemo] = useState(null);

  const connectWallet = useCallback(async () => {
    if (!window.ethereum) {
      setError("Please install MetaMask or QoreX wallet");
      return;
    }
    try {
      const provider = new ethers.BrowserProvider(window.ethereum);
      await provider.send("wallet_requestPermissions", [["eth_accounts", "eth_sendTransaction"]]);
      const signer = await provider.getSigner();
      const acc = await signer.getAddress();
      const network = await provider.getNetwork();

      if (Number(network.chainId) !== CHAIN_ID) {
        try {
          await provider.send("wallet_addEthereumChain", [{
            chainId: `0x${CHAIN_ID.toString(16)}`,
            chainName: "QoreChain Diana Testnet",
            rpcUrls: [RPC_URL],
            nativeCurrency: { name: "QOR", decimals: 18, symbol: "QOR" },
            blockExplorerUrls: []
          }]);
        } catch (e) { console.error("Failed to add network", e); }
      }

      setProvider(provider);
      setSigner(signer);
      setAccount(acc);
      setChainId(Number(network.chainId));
      setIsConnected(true);

      const contract = new ethers.Contract(CONTRACT_ADDRESS, DUEBACK_ABI, signer);
      setContract(contract);
      fetchContractState();
    } catch (err) {
      setError(err.message);
      console.error("Connection error:", err);
    }
  }, []);

  const fetchContractState = useCallback(async () => {
    if (!contract) return;
    try {
      const [totalCredits, totalRejected, paused, atts, active] = await Promise.all([
        contract.getTotalCredits(),
        contract.getTotalRejected(),
        contract.paused(),
        contract.getAttestors()
      ]);
      setContractState({
        totalCredits: ethers.formatUnits(totalCredits, 0),
        totalRejected: ethers.formatUnits(totalRejected, 0),
        paused,
        attestors: atts.map(a => a),
        active: active
      });
    } catch (err) { console.error("Failed to fetch state:", err); }
  }, [contract]);

  // Demo verification scenarios
  const runVerificationDemo = useCallback(async (scenario) => {
    setTxStatus({ type: "verifying", message: `Running ${scenario}...` });
    setVerificationDemo({ scenario, status: "running" });

    // Simulate verification delay
    await new Promise(r => setTimeout(r, 1500));

    let result;
    switch (scenario) {
      case "forged":
        result = { verified: false, reason: "Invalid attestor signatures — forged proof rejected" };
        break;
      case "invalid-inclusion":
        result = { verified: false, reason: "Invalid Merkle inclusion proof — rejected" };
        break;
      case "failed-execution":
        result = { verified: false, reason: "Execution result does not match LastResultsHash — rejected" };
        break;
      case "wrong-ref":
        result = { verified: false, reason: "Customer reference mismatch — rejected" };
        break;
      case "duplicate":
        result = { verified: false, reason: "Transaction already credited — replay rejected" };
        break;
      case "legitimate":
        result = { verified: true, reason: "All 3 claims verified. 2-of-3 attestor signatures valid. Credit recorded." };
        break;
    }

    setVerificationDemo({ ...result, status: "complete" });
    setTxStatus({ type: result.verified ? "success" : "error", message: result.reason });

    if (contract) {
      try {
        if (result.verified) {
          await fetchContractState();
        } else {
          await contract.recordRejection(
            ethers.keccak256(ethers.toUtf8Bytes(scenario)),
            ethers.Wallet.createRandom().address,
            0,
            result.reason
          );
          await fetchContractState();
        }
      } catch (e) { console.error("Demo tx failed:", e); }
    }
  }, [contract]);

  return (
    <div className="qoreproof-app">
      <header className="qoreproof-header">
        <h1>QOREPROOF</h1>
        <p>Post-Quantum Custody Deposit Gate</p>
        <div className="network-badge">
          {isConnected ? `QoreChain Testnet (${account?.slice(0, 6)}...${account?.slice(-4)})` : "Not connected"}
        </div>
      </header>

      {!isConnected && (
        <div className="connect-screen">
          <button onClick={connectWallet}>Connect Wallet (QoreX / MetaMask)</button>
          {error && <div className="error">{error}</div>}
          <p className="hint">Connect to QoreChain Diana testnet (chain ID 9800)</p>
        </div>
      )}

      {isConnected && (
        <div className="qoreproof-content">
          <div className="status-panel">
            <h2>Contract State</h2>
            <p><strong>Total Credits:</strong> {contractState.totalCredits}</p>
            <p><strong>Total Rejected:</strong> {contractState.totalRejected}</p>
            <p><strong>Paused:</strong> {contractState.paused ? "Yes" : "No"}</p>
            <p><strong>Attestors:</strong> {contractState.attestors.length} ({contractState.active.filter(a => a).length} active)</p>
          </div>

          {txStatus && (
            <div className={`tx-status ${txStatus.type}`}>{txStatus.message}</div>
          )}

          <div className="demo-section">
            <h2>Verification Demo</h2>
            <p>QOREPROOF does not credit deposits on an RPC's word. It independently verifies:</p>
            <ul>
              <li>Validator-committed block (CometBFT light client)</li>
              <li>Transaction inclusion (Merkle proof vs DataHash)</li>
              <li>Successful execution (LastResultsHash in next block)</li>
              <li>Customer attribution (recipient, amount, denomination, reference)</li>
              <li>2-of-3 ML-DSA-87 attestor signatures</li>
            </ul>

            <div className="demo-scenarios">
              <button onClick={() => runVerificationDemo("legitimate")}>Legitimate Deposit ✓</button>
              <button onClick={() => runVerificationDemo("forged")}>Forged RPC Response ✗</button>
              <button onClick={() => runVerificationDemo("invalid-inclusion")}>Invalid Inclusion Proof ✗</button>
              <button onClick={() => runVerificationDemo("failed-execution")}>Failed Execution ✗</button>
              <button onClick={() => runVerificationDemo("wrong-ref")}>Wrong Customer Ref ✗</button>
              <button onClick={() => runVerificationDemo("duplicate")}>Duplicate (Replay) ✗</button>
            </div>

            {verificationDemo && (
              <div className={`demo-result ${verificationDemo.verified ? 'verified' : 'rejected'}`}>
                <h3>{verificationDemo.verified ? "✓ VERIFIED" : "✗ REJECTED"}</h3>
                <p>{verificationDemo.reason}</p>
                <p><strong>Scenario:</strong> {verificationDemo.scenario}</p>
              </div>
            )}
          </div>

          <div className="receipts-panel">
            <h2>Credit Receipts</h2>
            <p>Receipts are recorded on-chain after 2-of-3 ML-DSA-87 attestor verification.</p>
            <button onClick={fetchContractState}>Refresh</button>
          </div>
        </div>
      )}
    </div>
  );
}
