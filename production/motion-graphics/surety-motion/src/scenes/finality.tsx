import {
  makeScene2D,
  Node,
  Text,
  Rect,
  Line,
  Circle,
  useRef,
  TSpan,
  wait,
} from '@motion-canvas/2d';
import {createRef, useContext} from '@motion-canvas/core';

const COLORS = {
  bg: '#05050A',
  cyan: '#00F3FF',
  purple: '#7C3AED',
  white: '#FFFFFF',
  gray: '#E2E8F0',
  dim: '#64748B',
  red: '#EF4444',
  green: '#10B981',
};

const EASE = [0.23, 1, 0.32, 1];

export default makeScene2D(function* (view) {
  view.fill(COLORS.bg);
  view.add(new Node({id: 'main'}));

  const main = view.find('main')!;

  // ============================================================
  // SCENE 1: The Blind Trust (0:00-0:12)
  // ============================================================

  const rpcLine1 = new Text({
    text: 'RPC Response:',
    fontSize: 48,
    fontFamily: 'Inter',
    fill: COLORS.dim,
    textAlign: 'center',
    x: 0,
    y: -60,
  });
  main.add(rpcLine1);

  const rpcLine2 = new Text({
    text: 'Deposit Detected.',
    fontSize: 64,
    fontFamily: 'Inter',
    fontWeight: 'bold',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: 10,
  });
  main.add(rpcLine2);

  const rpcLine3 = new Text({
    text: '50,000 QOR Received.',
    fontSize: 64,
    fontFamily: 'Inter',
    fontWeight: 'bold',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: 80,
  });
  main.add(rpcLine3);

  const rpcLine4 = new Text({
    text: 'Credit Customer.',
    fontSize: 48,
    fontFamily: 'Inter',
    fill: COLORS.dim,
    textAlign: 'center',
    x: 0,
    y: 150,
  });
  main.add(rpcLine4);

  yield* rpcLine1.opacity(0, 1).to(1, 0.8);
  yield* rpcLine2.opacity(0, 1).to(1, 0.8);
  yield* rpcLine3.opacity(0, 1).to(1, 0.8);
  yield* rpcLine4.opacity(0, 1).to(1, 0.8);

  yield* wait(1.5);

  const question = new Text({
    text: 'But what if the RPC response is fabricated?',
    fontSize: 40,
    fontFamily: 'Inter',
    fill: COLORS.red,
    textAlign: 'center',
    x: 0,
    y: -40,
  });
  main.add(question);

  yield* question.opacity(0, 1).to(1, 0.8);

  yield* wait(1.5);

  const question2 = new Text({
    text: 'Compromised? Inconsistent?',
    fontSize: 40,
    fontFamily: 'Inter',
    fill: COLORS.red,
    textAlign: 'center',
    x: 0,
    y: 20,
  });
  main.add(question2);

  yield* question2.opacity(0, 1).to(1, 0.8);

  yield* wait(2);

  yield* main.removeAll();

  // ============================================================
  // SCENE 2: QoreChain docs admission (0:12-0:18)
  // ============================================================

  const docsLine = new Text({
    text: "QoreChain's own light node documentation",
    fontSize: 40,
    fontFamily: 'Inter',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: -40,
  });
  main.add(docsLine);

  const docsLine2 = new Text({
    text: 'admits its current approach is',
    fontSize: 40,
    fontFamily: 'Inter',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: 10,
  });
  main.add(docsLine2);

  const docsLine3 = new Text({
    text: 'NOT consensus verification.',
    fontSize: 64,
    fontFamily: 'Inter',
    fontWeight: 'bold',
    fill: COLORS.red,
    textAlign: 'center',
    x: 0,
    y: 80,
  });
  main.add(docsLine3);

  yield* docsLine.opacity(0, 1).to(1, 0.8);
  yield* docsLine2.opacity(0, 1).to(1, 0.8);
  yield* docsLine3.opacity(0, 1).scale(0.8).to(1, 0.8, EASE);

  yield* wait(2.5);

  yield* main.removeAll();

  // ============================================================
  // SCENE 3: The core problem (0:18-0:25)
  // ============================================================

  const problemLine = new Text({
    text: 'A transaction appearing in an RPC response',
    fontSize: 44,
    fontFamily: 'Inter',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: -40,
  });
  main.add(problemLine);

  const problemLine2 = new Text({
    text: 'is not proof',
    fontSize: 64,
    fontFamily: 'Inter',
    fontWeight: 'bold',
    fill: COLORS.cyan,
    textAlign: 'center',
    x: 0,
    y: 40,
  });
  main.add(problemLine2);

  const problemLine3 = new Text({
    text: 'the network committed it.',
    fontSize: 44,
    fontFamily: 'Inter',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: 120,
  });
  main.add(problemLine3);

  yield* problemLine.opacity(0, 1).to(1, 0.8);
  yield* problemLine2.opacity(0, 1).scale(0.9).to(1, 0.8, EASE);
  yield* problemLine3.opacity(0, 1).to(1, 0.8);

  yield* wait(3);

  yield* main.removeAll();

  // ============================================================
  // SCENE 4: FINALITY reveal (0:25-0:45)
  // ============================================================

  // Logo animation
  const logo = new Text({
    text: 'FINALITY',
    fontSize: 96,
    fontFamily: 'Inter',
    fontWeight: '900',
    fill: COLORS.cyan,
    textAlign: 'center',
    x: 0,
    y: -80,
  });
  main.add(logo);

  yield* logo.opacity(0, 1).scale(0.5).to(1, 0.8, EASE);

  yield* wait(0.5);

  const tagline = new Text({
    text: 'Don’t credit what you can’t prove.',
    fontSize: 40,
    fontFamily: 'Inter',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: 40,
  });
  main.add(tagline);

  yield* tagline.opacity(0, 1).to(1, 0.8);

  yield* wait(2);

  const verifyLine = new Text({
    text: 'FINALITY independently verifies:',
    fontSize: 40,
    fontFamily: 'Inter',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: -60,
  });
  main.add(verifyLine);

  yield* verifyLine.opacity(0, 1).to(1, 0.8);

  // Three verification steps
  const step1 = new Rect({
    size: {width: 340, height: 160},
    fill: '#0F172A',
    stroke: COLORS.cyan,
    
    x: -380,
    y: 0,
    radius: 12,
  });
  const step1Text = new Text({
    text: '1\nBlock Commit\nValidator signatures vs pinned trust root',
    fontSize: 18,
    fontFamily: 'JetBrains Mono',
    fill: COLORS.white,
    textAlign: 'center',
    x: -380,
    y: 0,
  });
  main.add(step1);
  main.add(step1Text);

  const step2 = new Rect({
    size: {width: 340, height: 160},
    fill: '#0F172A',
    stroke: COLORS.cyan,
    
    x: 0,
    y: 0,
    radius: 12,
  });
  const step2Text = new Text({
    text: '2\nTransaction Inclusion\nMerkle proof vs DataHash',
    fontSize: 18,
    fontFamily: 'JetBrains Mono',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: 0,
  });
  main.add(step2);
  main.add(step2Text);

  const step3 = new Rect({
    size: {width: 340, height: 160},
    fill: '#0F172A',
    stroke: COLORS.cyan,
    
    x: 380,
    y: 0,
    radius: 12,
  });
  const step3Text = new Text({
    text: '3\nExecution Result\nLastResultsHash in next block',
    fontSize: 18,
    fontFamily: 'JetBrains Mono',
    fill: COLORS.white,
    textAlign: 'center',
    x: 380,
    y: 0,
  });
  main.add(step3);
  main.add(step3Text);

  yield* step1.opacity(0, 1).scale(0.8).to(1, 0.6, EASE);
  yield* step1Text.opacity(0, 1).to(1, 0.6, EASE);
  yield* wait(0.3);
  yield* step2.opacity(0, 1).scale(0.8).to(1, 0.6, EASE);
  yield* step2Text.opacity(0, 1).to(1, 0.6, EASE);
  yield* wait(0.3);
  yield* step3.opacity(0, 1).scale(0.8).to(1, 0.6, EASE);
  yield* step3Text.opacity(0, 1).to(1, 0.6, EASE);

  yield* wait(2.5);

  yield* main.removeAll();

  // ============================================================
  // SCENE 5: Attestors (0:45-0:55)
  // ============================================================

  const attestorLine = new Text({
    text: 'Two of three ML-DSA-87 attestors sign',
    fontSize: 40,
    fontFamily: 'Inter',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: -60,
  });
  main.add(attestorLine);

  const attestorLine2 = new Text({
    text: 'the canonical proof.',
    fontSize: 40,
    fontFamily: 'Inter',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: 0,
  });
  main.add(attestorLine2);

  yield* attestorLine.opacity(0, 1).to(1, 0.8);
  yield* attestorLine2.opacity(0, 1).to(1, 0.8);

  yield* wait(1);

  // Three attestor nodes
  const att1 = new Circle({
    size: 80,
    fill: '#0F172A',
    stroke: COLORS.dim,
    x: -160,
    y: 80,
  });
  const att1Label = new Text({
    text: 'A',
    fontSize: 24,
    fontFamily: 'Inter',
    fontWeight: 'bold',
    fill: COLORS.white,
    textAlign: 'center',
    x: -160,
    y: 80,
  });
  const att2 = new Circle({
    size: 80,
    fill: '#0F172A',
    stroke: COLORS.dim,
    x: 0,
    y: 80,
  });
  const att2Label = new Text({
    text: 'B',
    fontSize: 24,
    fontFamily: 'Inter',
    fontWeight: 'bold',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: 80,
  });
  const att3 = new Circle({
    size: 80,
    fill: '#0F172A',
    stroke: COLORS.dim,
    x: 160,
    y: 80,
  });
  const att3Label = new Text({
    text: 'C',
    fontSize: 24,
    fontFamily: 'Inter',
    fontWeight: 'bold',
    fill: COLORS.white,
    textAlign: 'center',
    x: 160,
    y: 80,
  });
  main.add(att1, att1Label, att2, att2Label, att3, att3Label);

  yield* att1.opacity(0, 1).scale(0.7).to(1, 0.5, EASE);
  yield* att1Label.opacity(0, 1).to(1, 0.5, EASE);
  yield* wait(0.2);
  yield* att2.opacity(0, 1).scale(0.7).to(1, 0.5, EASE);
  yield* att2Label.opacity(0, 1).to(1, 0.5, EASE);
  yield* wait(0.2);
  yield* att3.opacity(0, 1).scale(0.7).to(1, 0.5, EASE);
  yield* att3Label.opacity(0, 1).to(1, 0.5, EASE);

  yield* wait(0.8);

  // Attestors A and B turn green (2 of 3)
  yield* att1.stroke(COLORS.green).to(0.5, EASE);
  yield* att2.stroke(COLORS.green).to(0.5, EASE);
  yield* wait(0.3);

  const validText = new Text({
    text: '2-of-3 Attestors Valid',
    fontSize: 32,
    fontFamily: 'Inter',
    fontWeight: 'bold',
    fill: COLORS.green,
    textAlign: 'center',
    x: 0,
    y: 180,
  });
  main.add(validText);

  yield* validText.opacity(0, 1).to(1, 0.8);

  yield* wait(1.5);

  yield* main.removeAll();

  // ============================================================
  // SCENE 6: On-chain receipt (0:55-1:05)
  // ============================================================

  const receiptLine = new Text({
    text: 'Credit receipt recorded on-chain via pqcVerify',
    fontSize: 40,
    fontFamily: 'Inter',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: -60,
  });
  main.add(receiptLine);

  const receiptLine2 = new Text({
    text: 'Replay protected. Final.',
    fontSize: 40,
    fontFamily: 'Inter',
    fill: COLORS.green,
    textAlign: 'center',
    x: 0,
    y: 20,
  });
  main.add(receiptLine2);

  yield* receiptLine.opacity(0, 1).to(1, 0.8);
  yield* receiptLine2.opacity(0, 1).scale(0.9).to(1, 0.8, EASE);

  yield* wait(2.5);

  yield* main.removeAll();

  // ============================================================
  // SCENE 7: Adversarial rejections (1:05-1:15)
  // ============================================================

  const scenarios = [
    {text: 'Forged RPC response', result: 'REJECTED', color: COLORS.red},
    {text: 'Invalid inclusion proof', result: 'REJECTED', color: COLORS.red},
    {text: 'Failed execution', result: 'REJECTED', color: COLORS.red},
    {text: 'Duplicate transaction', result: 'REJECTED', color: COLORS.red},
  ];

  for (let i = 0; i < scenarios.length; i++) {
    const s = scenarios[i];
    const scenarioBox = new Rect({
      size: {width: 500, height: 100},
      fill: '#0F172A',
      stroke: s.color,
      x: 0,
      y: 0,
      radius: 8,
    });
    const scenarioText = new Text({
      text: s.text,
      fontSize: 32,
      fontFamily: 'Inter',
      fill: COLORS.white,
      textAlign: 'left',
      x: -220,
      y: -20,
    });
    const resultText = new Text({
      text: s.result,
      fontSize: 32,
      fontFamily: 'Inter',
      fontWeight: 'bold',
      fill: s.color,
      textAlign: 'right',
      x: 220,
      y: -20,
    });
    main.add(scenarioBox, scenarioText, resultText);

    yield* scenarioBox.opacity(0, 1).scale(0.9).to(1, 0.5, EASE);
    yield* scenarioText.opacity(0, 1).to(1, 0.5, EASE);
    yield* resultText.opacity(0, 1).to(1, 0.5, EASE);

    yield* wait(0.8);

    yield* main.removeAll();
  }

  // ============================================================
  // SCENE 8: Closing (1:15-1:30)
  // ============================================================

  const closingLine = new Text({
    text: 'Don’t credit what you can’t prove.',
    fontSize: 80,
    fontFamily: 'Inter',
    fontWeight: '900',
    fill: COLORS.cyan,
    textAlign: 'center',
    x: 0,
    y: -60,
  });
  main.add(closingLine);

  yield* closingLine.opacity(0, 1).scale(0.7).to(1, 0.8, EASE);

  yield* wait(1);

  const subtitle = new Text({
    text: 'FINALITY — Post-Quantum Custody Deposit Gate',
    fontSize: 40,
    fontFamily: 'Inter',
    fill: COLORS.white,
    textAlign: 'center',
    x: 0,
    y: 60,
  });
  main.add(subtitle);

  const subtitle2 = new Text({
    text: 'QoreChain Build Before Q-Day  ·  Deadline: December 2',
    fontSize: 28,
    fontFamily: 'Inter',
    fill: COLORS.dim,
    textAlign: 'center',
    x: 0,
    y: 110,
  });
  main.add(subtitle2);

  yield* subtitle.opacity(0, 1).to(1, 0.8);
  yield* subtitle2.opacity(0, 1).to(1, 0.8);

  yield* wait(3);

  yield* closingLine.scale(1.1).to(0, 0.8);
  yield* subtitle.scale(1.1).to(0, 0.8);
  yield* subtitle2.scale(1.1).to(0, 0.8);
});
