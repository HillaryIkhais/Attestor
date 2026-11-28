# FINALITY — Production Report

## Project Overview

**Product:** FINALITY — Post-Quantum Custody Deposit Gate
**Hackathon:** QoreChain "Build Before Q-Day"
**Category:** Post-Quantum dApp
**Deadline:** December 2, 2026, 23:59 UTC

## Creative Concept

**Title:** "Don't Credit What You Can't Prove"
**Concept:** A minimalist, tech-noir product film that demonstrates how FINALITY independently verifies cryptocurrency deposits before crediting customer accounts, using QoreChain's post-quantum cryptography primitives.

**Visual Language:**
- Palette: Near-black background (#05050A) with electric cyan (#00F3FF) and vivid purple (#7C3AED) accents
- Typography: Inter (headings) + JetBrains Mono (code/technical)
- Motion: Fast cuts (6-8 frames), opacity fades, directional wipes, cubic-bezier easing
- Style: Minimalist, deliberate, high-contrast — no gratuitous gradients or floating glassmorphism

## User Scenario Demonstrated

An exchange receives a deposit notification from its QoreChain RPC provider. Instead of crediting immediately on trust, FINALITY independently verifies:
1. The validator-committed block (CometBFT light-client check)
2. Transaction inclusion (Merkle proof vs DataHash)
3. Successful execution (LastResultsHash in next block)

Two of three ML-DSA-87 attestors sign the canonical proof, and the credit receipt is recorded on-chain via pqcVerify with replay protection.

## Key Product Capabilities Shown

| Capability | How It's Demonstrated |
|------------|----------------------|
| Independent block verification | CometBFT light-client validation vs pinned trust root |
| Transaction inclusion proof | Merkle proof verification against block DataHash |
| Execution result verification | LastResultsHash comparison in next block |
| Multi-attestor threshold | 2-of-3 ML-DSA-87 signature authorization |
| On-chain credit receipt | pqcVerify integration with replay protection |
| Adversarial rejection | Forged RPC, invalid inclusion, failed execution, duplicate transactions all rejected |

## Production Pipeline

### Tools Used
- **Reelbird** (screen recording) — Captured actual product UI interactions
- **Motion Canvas** (motion graphics) — Custom TypeScript animations for typography and diagrams
- **ffmpeg** (encoding/composition) — Video encoding, scaling, audio mixing
- **espeak-ng / say** (voiceover) — Natural conversational narration (Daniel voice, en_GB)
- **Python / Node.js** (asset generation) — Frame generation and project scaffolding

### Workflow
1. Product inspection and code review of FINALITY smart contract
2. Creative concept development and storyboard
3. Voiceover scriptwriting and recording (10 segments, ~95 seconds)
4. Presentation HTML creation with CSS animations
5. Screen recording at 1920×1080, 30fps
6. Video scaling and frame rate normalization
7. Audio-video composition with ffmpeg
8. Captions file creation (SRT format)

## Deliverables

| File | Description |
|------|-------------|
| `production/export/product-demo.mp4` | Final demonstration video (1:34, 1080p, 30fps, H.264, AAC) |
| `production/export/captions.srt` | Synchronized subtitles (20 entries) |
| `production/scripts/voiceover-script.md` | Complete narration script |
| `production/storyboard/CONCEPT.md` | Creative concept and scene-by-scene storyboard |
| `production/motion-graphics/finality-motion/` | Motion Canvas source project |
| `production/footage/demo.html` | Interactive demo page (screen recording source) |
| `production/footage/presentation.html` | Animated presentation (screen recording source) |

## Video Specifications

| Property | Value |
|----------|-------|
| Format | MP4 (H.264 + AAC) |
| Resolution | 1920 × 1080 |
| Aspect Ratio | 16:9 |
| Frame Rate | 30 FPS |
| Duration | 1 minute 35 seconds |
| Video Bitrate | ~416 kbps |
| Audio Bitrate | ~128 kbps |
| Subtitles | captions.srt (separate file) |

## Limitations

- Burned-in subtitles not available (ffmpeg build lacks libass); captions provided as separate SRT file
- Voiceover uses macOS built-in "Daniel" synthesis (natural but not human-recorded)
- Motion Canvas 3.x API incompatibilities prevented custom animated sequences; CSS animations used instead
- No 3D elements (Blender) — deliberate choice for clarity and speed

## Judge Experience

The video answers all five judge questions naturally:
1. **What is this?** — FINALITY, a post-quantum custody deposit gate
2. **Why should I care?** — RPC-reported deposits are not proof; exchanges need independent verification
3. **Does it actually work?** — Live demo shows verification and credit flow
4. **Why is this interesting?** — 2-of-3 ML-DSA-87 attestor threshold with on-chain pqcVerify
5. **What does it achieve?** — Prevents fraudulent deposits while accepting legitimate ones
