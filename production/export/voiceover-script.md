# FINALITY — Voiceover Script

**[0:00-0:05]**
An exchange receives a notification from its QoreChain RPC provider: deposit detected. Fifty thousand QOR received. Credit customer.

**[0:05-0:10]**
The exchange credits the customer's internal account. But what if the RPC response is fabricated? Compromised? Inconsistent?

**[0:10-0:14]**
QoreChain's own light node documentation admits its current approach is not consensus verification.

**[0:14-0:18]**
A transaction appearing in an RPC response is not proof the network committed it.

**[0:18-0:25]**
FINALITY doesn't credit a deposit because an RPC says it arrived. It independently verifies three claims: the validator-committed block, the transaction's inclusion in that block, and the committed execution result.

**[0:25-0:32]**
Two of three independent ML-DSA-87 attestors sign the canonical proof. Then the credit receipt is recorded on-chain via pqcVerify. Replay protected. Final.

**[0:32-0:37]**
Here's a legitimate deposit: fifty thousand QOR for customer INV-99412. FINALITY verifies the block commit, validates the Merkle inclusion proof, confirms successful execution against LastResultsHash.

**[0:37-0:42]**
Two of three attestors authorize. The credit receipt is recorded. Funds move from pending to credited.

**[0:42-0:45]**
A forged RPC response? Rejected. Invalid inclusion proof? Rejected. Failed execution? Rejected. Duplicate transaction? Replay protection stops it.

**[0:42-0:47]**
FINALITY. Don't credit what you can't prove. Post-quantum custody deposit gate for QoreChain. Build Before Q-Day. Deadline: December 2.
