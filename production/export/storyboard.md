# FINALITY — Storyboard

## Scene-by-Scene Breakdown

### Scene 0: Black Screen (0:00-0:01)
**Visual:** Black screen
**Audio:** Silence
**Purpose:** Clean opening

### Scene 1: The Blind Trust (0:01-0:12)
**Visual:** Terminal-style interface showing:
- "RPC Response: Deposit Detected. 50,000 QOR Received. Credit Customer."
**Narration:** "An exchange receives a notification from its QoreChain RPC provider: deposit detected. Fifty thousand QOR received. Credit customer."
**Visual transition:** Text glitches, red "VERIFIED: FALSE" stamp appears briefly
**Narration:** "The exchange credits the customer's internal account. But what if the RPC response is fabricated? Compromised? Inconsistent?"

### Scene 2: QoreChain Docs Admission (0:12-0:18)
**Visual:** Center-aligned text:
- "QoreChain's own light node documentation"
- "admits its current approach is"
- "NOT consensus verification." (large, red)
**Narration:** "QoreChain's own light node documentation admits its current approach is not consensus verification."

### Scene 3: Core Problem (0:18-0:25)
**Visual:** Center-aligned text:
- "A transaction appearing in an RPC response"
- "is not proof" (large, cyan)
- "the network committed it."
**Narration:** "A transaction appearing in an RPC response is not proof the network committed it."

### Scene 4: FINALITY Reveal (0:25-0:32)
**Visual:** "FINALITY" logo in electric cyan with gradient, assembling from fragments
**Subtitle:** "Don't credit what you can't prove."
**Narration:** "FINALITY doesn't credit a deposit because an RPC says it arrived. It independently verifies three claims:"

### Scene 5: Three Verification Steps (0:32-0:42)
**Visual:** Three cards side by side:
1. Block Commit — Validator signatures vs pinned trust root
2. Transaction Inclusion — Merkle proof vs DataHash  
3. Execution Result — LastResultsHash in next block
**Narration:** "...the validator-committed block, the transaction's inclusion in that block, and the committed execution result."

### Scene 6: Attestors (0:42-0:52)
**Visual:** Three circles (A, B, C). A and B turn green (2-of-3 threshold).
**Text:** "2-of-3 Attestors Valid"
**Narration:** "Two of three independent ML-DSA-87 attestors sign the canonical proof. Then the credit receipt is recorded on-chain via pqcVerify. Replay protected. Final."

### Scene 7: On-Chain Receipt (0:52-1:02)
**Visual:** Text showing receipt recorded, replay protected, final
**Narration:** "Here's a legitimate deposit: fifty thousand QOR for customer INV-99412. FINALITY verifies the block commit, validates the Merkle inclusion proof, confirms successful execution against LastResultsHash."

### Scene 8: Adversarial Rejections (1:02-1:15)
**Visual:** Four rejection scenarios, each with red X icon:
1. Forged RPC response → REJECTED
2. Invalid inclusion proof → REJECTED
3. Failed execution result → REJECTED
4. Duplicate transaction → REJECTED
**Narration:** "Two of three attestors authorize. The credit receipt is recorded. Funds move from pending to credited. A forged RPC response? Rejected. Invalid inclusion proof? Rejected. Failed execution? Rejected. Duplicate transaction? Replay protection stops it."

### Scene 9: Closing (1:15-1:35)
**Visual:** "Don't credit what you can't prove." (large cyan text)
**Subtitles:** "FINALITY — Post-Quantum Custody Deposit Gate" / "QoreChain Build Before Q-Day · Deadline: December 2"
**Narration:** "FINALITY. Don't credit what you can't prove. Post-quantum custody deposit gate for QoreChain. Build Before Q-Day. Deadline: December 2."

## Audio Plan

**Voiceover:** Conversational, confident, natural (Daniel voice, en_GB)
**Music:** Restrained atmospheric synth, low tempo
**Sound Design:** UI clicks, ascending tone on verification, descending buzz on rejection

## Visual Identity

**Palette:**
- Background: #05050A (near-black)
- Primary: #00F3FF (electric cyan)
- Secondary: #7C3AED (vivid purple)
- Success: #10B981 (green)
- Danger: #EF4444 (red)

**Typography:**
- Headings: Inter, bold, 72-96px
- Body: Inter, regular, 24-32px
- Code: JetBrains Mono, 20px

## Production Tools

| Tool | Purpose |
|------|---------|
| ffmpeg | Screen capture, encoding, composition |
| say (macOS) | Voiceover generation |
| Motion Canvas | Motion graphics project (source) |
| HTML/CSS | Presentation and demo UI |
| Python/Node.js | Asset generation |
