#!/usr/bin/env node
//
// seed-demo-content.mjs — richer, deterministic demo content for the seeded demo accounts.
//
// WHY THIS EXISTS
// ---------------
// `seed-demo-accounts.mjs` created the four accounts and wrote three materials each. That was
// enough to prove sign-in, but every other screen opened empty: no summaries, no decks, no
// quizzes, no study plan, no group chat, no notifications, no shared folder. The brief's demo
// path (upload -> summarise -> generate cards -> quiz -> plan -> group) reads as broken when
// every hop lands on an empty state.
//
// THIS SCRIPT WRITES THE REST, USING THE EXACT SHAPES THE APP DECODES
// ------------------------------------------------------------------
// Every document here mirrors the app's `*FirestoreMapper` files field-for-field:
//   • dates are `timeIntervalSince1970` NUMBERS (not FieldValue.serverTimestamp) — the mappers
//     decode `as? Double`, so a timestamp would decode as a type mismatch and be dropped;
//   • `ownerUid` / `uid` come from the account, because `firestore.rules` compares them to the
//     caller (Admin writes bypass rules, but the read queries filter by them);
//   • children are written AFTER their parent and committed in the right order, exactly like the
//     stores do, so the app's own reads (which resolve children through the parent) work;
//   • `quizAttempts` are created once and never rewritten — the rules make them immutable, and the
//     app's `FirestoreQuizStore.add` only creates attempts it has not seen.
//
// DETERMINISTIC IDS, IDEMPOTENT
// -----------------------------
// Every document id is derived from the account uid and a stable suffix (`seed-<uid>-...`), so
// re-running updates the same documents rather than duplicating them. `--clear` deletes exactly
// the documents this script (and the original seeder) created, by id prefix, and nothing else.
//
// WHAT IT NEEDS
// -------------
// A service-account key, exactly as `seed-demo-accounts.mjs`:
//
//   export GOOGLE_APPLICATION_CREDENTIALS=/absolute/path/to/key.json
//   npm run seed:content                # every demo account
//   npm run seed:content -- --email student@studyforge.test
//   npm run seed:content -- --clear     # remove the seeded content (accounts stay)
//
// It is also called by `seed-demo-accounts.mjs` (`seedContentForAccount`), so
// `npm run seed:accounts` seeds accounts AND content in one pass.

import { readFileSync, existsSync } from 'node:fs';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { initializeApp, cert, getApps } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { createHash } from 'node:crypto';

// ── the four demo accounts (must agree with seed-demo-accounts.mjs / DemoAccounts.swift) ──

export const DEMO_ACCOUNTS = [
  { label: 'Student', email: 'student@studyforge.test', displayName: 'Saleh Abdulla' },
  { label: 'Tutor', email: 'tutor@studyforge.test', displayName: 'Dr Ali Hassan' },
  { label: 'Group member', email: 'group@studyforge.test', displayName: 'Omar Noor' },
  { label: 'Admin', email: 'admin@studyforge.test', displayName: 'StudyForge Admin' },
];

// The id prefix the app's DemoSeeder uses (`DemoSeeder.isDemo`) and the original material
// seeder uses (`seed-<uid>-...`). `--clear` deletes by this prefix.
const SEED_PREFIX = 'seed-';

const die = (message) => {
  console.error(`\n✗ ${message}\n`);
  process.exit(1);
};
const ok = (message) => console.log(`✓ ${message}`);

// ── credentials (same contract as seed-demo-accounts.mjs) ─────────────────────

function loadCredential() {
  const flagIndex = process.argv.indexOf('--key');
  const path = flagIndex !== -1
    ? process.argv[flagIndex + 1]
    : process.env.GOOGLE_APPLICATION_CREDENTIALS;

  if (!path) {
    die(
      'no service-account key given.\n' +
      '    export GOOGLE_APPLICATION_CREDENTIALS=/absolute/path/to/key.json\n' +
      '    npm run seed:content\n' +
      '    or: npm run seed:content -- --key /absolute/path/to/key.json'
    );
  }

  const absolute = resolve(path);
  if (!existsSync(absolute)) die(`no file at ${absolute}`);

  const json = JSON.parse(readFileSync(absolute, 'utf8'));
  if (json.type !== 'service_account') {
    die(`${absolute} is not a service-account key (type is "${json.type}").`);
  }
  return { credential: cert(json), projectId: json.project_id };
}

function ensureApp() {
  if (getApps().length > 0) return;
  const { credential, projectId } = loadCredential();
  initializeApp({ credential, projectId });
}

const db = () => getFirestore();

// ── helpers ───────────────────────────────────────────────────────────────────

const nowSeconds = () => Math.floor(Date.now() / 1000);
const sha256 = (text) => createHash('sha256').update(text, 'utf8').digest('hex');

/** Deterministic document id for one account's seeded document. */
export const seedId = (uid, suffix) => `${SEED_PREFIX}${uid}-${suffix}`;

/** True for any document this script (or the original material seeder) wrote. */
const isSeeded = (id) => id.startsWith(SEED_PREFIX);

// ── content fixtures ──────────────────────────────────────────────────────────

const MATERIALS = [
  {
    suffix: 'normalisation',
    title: 'Lecture 3 — Normalisation',
    sourceType: 'pdf',
    text:
      'A relation is in third normal form when it is in second normal form and every non-prime ' +
      'attribute depends only on the candidate keys. Decompose until each determinant is a key.',
    pageCount: 24,
    storagePath: 'studyforge/seed/normalisation.pdf',
    tags: ['databases', 'week3'],
  },
  {
    suffix: 'join-algorithms',
    title: 'Whiteboard — join algorithms',
    sourceType: 'image',
    text:
      'Nested loop, hash join, sort-merge. Hash join is the default when the smaller side fits in ' +
      'memory; sort-merge wins when both inputs are already ordered.',
    pageCount: 1,
    tags: ['databases'],
  },
  {
    suffix: 'exam-checklist',
    title: 'Pasted notes — exam checklist',
    sourceType: 'text',
    text:
      'Normalisation, relational algebra, indexes, transactions, isolation levels. Revise the ' +
      'isolation anomalies first: they are the ones that get marked wrong.',
    tags: ['revision'],
  },
  {
    suffix: 'trees',
    title: 'Data Structures: Trees',
    sourceType: 'pdf',
    text:
      'A binary search tree keeps every left descendant smaller than the node and every right ' +
      'descendant larger. In-order traversal of a binary search tree visits keys in sorted order. ' +
      'A balanced tree keeps its height logarithmic in the number of nodes, so search is O(log n). ' +
      'An unbalanced tree can degenerate into a list, and search becomes O(n).',
    pageCount: 18,
    storagePath: 'studyforge/seed/trees.pdf',
    tags: ['data-structures', 'trees'],
  },
  {
    suffix: 'unix',
    title: 'Unix Fundamentals',
    sourceType: 'scan',
    text:
      'The shell reads a command line and forks a process. Pipes connect one command\'s standard ' +
      'output to the next command\'s standard input. File permissions are read, write and execute ' +
      'for owner, group and others.',
    pageCount: 18,
    storagePath: 'studyforge/seed/unix.pdf',
    tags: ['unix', 'shell'],
  },
  {
    suffix: 'chem-scan',
    title: 'Chem lab notes',
    sourceType: 'scan',
    text:
      'An acid donates a proton and a base accepts one. The pH scale measures hydrogen ion ' +
      'concentration from 0 to 14. A neutral solution has a pH of 7 at 25 degrees Celsius. ' +
      'Titration adds a known concentration until the indicator changes colour.',
    pageCount: 6,
    tags: ['chemistry'],
  },
];

const SUMMARIES = [
  {
    suffix: 'summary-trees',
    materialSuffix: 'trees',
    title: 'Data Structures: Trees — summary',
    length: 'standard',
    style: 'bullets',
    tldr:
      'A balanced binary search tree keeps search logarithmic; in-order traversal visits keys in ' +
      'sorted order; an unbalanced tree can degenerate into a linked list.',
    keyPoints: [
      'A binary search tree orders keys: left descendants smaller, right descendants larger.',
      'In-order traversal of a binary search tree visits keys in sorted order.',
      'A balanced tree keeps height logarithmic; search is O(log n).',
      'An unbalanced tree can degenerate into a list; search becomes O(n).',
    ],
    glossary: [
      { term: 'BST', definition: 'A binary tree where every node\'s left subtree holds smaller keys and its right subtree larger keys.' },
      { term: 'balanced tree', definition: 'A tree whose height stays logarithmic in the number of nodes.' },
    ],
    tier: 'on-device',
    pageNumbers: [1, 6],
    confidence: 'high',
  },
  {
    suffix: 'summary-normalisation',
    materialSuffix: 'normalisation',
    title: 'Lecture 3 — Normalisation — summary',
    length: 'short',
    style: 'narrative',
    tldr:
      'Normalisation decomposes relations until each non-prime attribute depends only on ' +
      'candidate keys, reaching third normal form.',
    keyPoints: [
      'Third normal form: second normal form plus every non-prime attribute depends only on candidate keys.',
      'Decompose until each determinant is a key.',
    ],
    glossary: [
      { term: '3NF', definition: 'Second normal form plus no transitive dependency of a non-prime attribute on a candidate key.' },
    ],
    tier: 'firebase-ai',
    pageNumbers: [2, 9],
    confidence: 'high',
  },
  {
    suffix: 'summary-unix',
    materialSuffix: 'unix',
    title: 'Unix Fundamentals — summary',
    length: 'standard',
    style: 'cornell',
    tldr:
      'The shell forks a process for each command and connects commands with pipes; file ' +
      'permissions are rwx for owner, group and others.',
    keyPoints: [
      'A pipe connects one command\'s standard output to the next command\'s standard input.',
      'File permissions are read, write and execute for owner, group and others.',
    ],
    glossary: [
      { term: 'pipe', definition: 'A connection from one command\'s stdout to the next command\'s stdin.' },
    ],
    tier: 'on-device',
    pageNumbers: [1],
    confidence: 'high',
  },
];

const DECKS = [
  {
    suffix: 'deck-trees',
    materialSuffix: 'trees',
    title: 'Trees — flashcards',
    cards: [
      { front: 'What property defines a binary search tree?', back: 'Every left descendant is smaller than the node; every right descendant is larger.', type: 'qa', tags: ['trees'] },
      { front: 'What does in-order traversal of a BST produce?', back: 'Keys in sorted order.', type: 'qa', tags: ['trees', 'traversal'] },
      { front: 'Why is a balanced tree O(log n) to search?', back: 'Its height grows logarithmically with the number of nodes, so search compares one node per level.', type: 'qa', tags: ['trees', 'complexity'] },
      { front: 'A balanced tree of 1,000 nodes has height about ____.', back: '10', type: 'cloze', tags: ['trees'] },
      { front: 'An unbalanced binary search tree can degenerate into a ____.', back: 'linked list', type: 'cloze', tags: ['trees'] },
    ],
  },
  {
    suffix: 'deck-unix',
    materialSuffix: 'unix',
    title: 'Unix — flashcards',
    cards: [
      { front: 'What does a pipe connect?', back: 'One command\'s standard output to the next command\'s standard input.', type: 'qa', tags: ['unix'] },
      { front: 'What are the three file permission bits?', back: 'Read, write and execute.', type: 'qa', tags: ['unix'] },
      { front: 'Permissions are checked for owner, ____ and others.', back: 'group', type: 'cloze', tags: ['unix'] },
    ],
  },
  {
    suffix: 'deck-normalisation',
    materialSuffix: 'normalisation',
    title: 'Normalisation — flashcards',
    cards: [
      { front: 'What does third normal form require beyond second normal form?', back: 'Every non-prime attribute depends only on the candidate keys.', type: 'qa', tags: ['databases'] },
      { front: 'Decompose until each ____ is a key.', back: 'determinant', type: 'cloze', tags: ['databases'] },
    ],
  },
];

const QUIZZES = [
  {
    suffix: 'quiz-trees',
    materialSuffix: 'trees',
    title: 'Trees quiz',
    questionType: 'multipleChoice',
    timerMinutes: 10,
    questions: [
      {
        stem: 'Which traversal of a binary search tree visits keys in sorted order?',
        options: ['Pre-order', 'In-order', 'Post-order', 'Level-order'],
        correctOptionIndex: 1,
        explanation: 'In-order traversal visits left subtree, node, right subtree — which is sorted order.',
        topic: 'trees',
      },
      {
        stem: 'What is the height of a balanced binary tree with 1,000 nodes, approximately?',
        options: ['10', '100', '1,000', '1'],
        correctOptionIndex: 0,
        explanation: 'A balanced tree\'s height grows logarithmically: log2(1000) ≈ 10.',
        topic: 'trees',
      },
      {
        stem: 'What can an unbalanced binary search tree degenerate into?',
        options: ['A hash table', 'A linked list', 'A balanced tree', 'A heap'],
        correctOptionIndex: 1,
        explanation: 'Without balancing, sorted insertions create a linear chain — a linked list.',
        topic: 'trees',
      },
      {
        stem: 'Search in a balanced binary search tree is which complexity?',
        options: ['O(1)', 'O(log n)', 'O(n)', 'O(n²)'],
        correctOptionIndex: 1,
        explanation: 'One comparison per level, and the height is logarithmic.',
        topic: 'trees',
      },
      {
        stem: 'In a binary search tree, keys in the left subtree are ____ the node.',
        options: ['greater than', 'smaller than', 'equal to', 'unrelated to'],
        correctOptionIndex: 1,
        explanation: 'The binary search tree ordering property places smaller keys on the left.',
        topic: 'trees',
      },
    ],
  },
  {
    suffix: 'quiz-unix',
    materialSuffix: 'unix',
    title: 'Unix check',
    questionType: 'multipleChoice',
    timerMinutes: null,
    questions: [
      {
        stem: 'What connects one command\'s standard output to the next command\'s standard input?',
        options: ['A fork', 'A pipe', 'A shell', 'A process'],
        correctOptionIndex: 1,
        explanation: 'A pipe connects stdout of one command to stdin of the next.',
        topic: 'unix',
      },
      {
        stem: 'Which are the three file permission bits?',
        options: ['Run, stop, pause', 'Read, write, execute', 'Open, close, read', 'Copy, move, delete'],
        correctOptionIndex: 1,
        explanation: 'Permissions are read, write and execute for owner, group and others.',
        topic: 'unix',
      },
      {
        stem: 'A shell reads a command line and ____ a process.',
        options: ['kills', 'forks', 'blocks', 'sleeps'],
        correctOptionIndex: 1,
        explanation: 'The shell forks a process to run each command.',
        topic: 'unix',
      },
    ],
  },
  {
    suffix: 'quiz-normalisation',
    materialSuffix: 'normalisation',
    title: 'Normalisation quick quiz',
    questionType: 'multipleChoice',
    timerMinutes: null,
    questions: [
      {
        stem: 'Third normal form adds which requirement to second normal form?',
        options: [
          'Every non-prime attribute depends only on the candidate keys',
          'Every attribute is atomic',
          'No two rows are identical',
          'Every table has a surrogate key',
        ],
        correctOptionIndex: 0,
        explanation: '3NF = 2NF + no transitive dependency of a non-prime attribute on a candidate key.',
        topic: 'normalisation',
      },
      {
        stem: 'Decompose until each ____ is a key.',
        options: ['row', 'determinant', 'column', 'index'],
        correctOptionIndex: 1,
        explanation: 'The decomposition rule concludes when each determinant is a candidate key.',
        topic: 'normalisation',
      },
    ],
  },
];

// ── seed writers ──────────────────────────────────────────────────────────────

/** `materials/{id}` — mirrors MaterialFirestoreMapper.document(for:ownerUid:). */
async function writeMaterials(uid, now) {
  let count = 0;
  for (const [index, material] of MATERIALS.entries()) {
    const createdAt = now - (index + 1) * 86_400;
    const document = {
      ownerUid: uid,
      byUid: uid,
      title: material.title,
      sourceType: material.sourceType,
      extractedChars: material.text.length,
      textHash: sha256(material.text),
      tags: material.tags ?? [],
      visibility: 'private',
      createdAt,
      updatedAt: createdAt,
      text: material.text,
      textStoredLocallyOnly: false,
    };
    if (material.pageCount) document.pageCount = material.pageCount;
    if (material.storagePath) document.storagePath = material.storagePath;
    await db().collection('materials').doc(seedId(uid, `mat-${material.suffix}`)).set(document, { merge: true });
    count += 1;
  }
  return count;
}

/** `summaries/{id}` — mirrors SummaryFirestoreMapper.document(_:ownerUid:). */
async function writeSummaries(uid, now) {
  let count = 0;
  for (const [index, summary] of SUMMARIES.entries()) {
    const materialId = seedId(uid, `mat-${summary.materialSuffix}`);
    const createdAt = now - (index + 1) * 86_400;
    const document = {
      ownerUid: uid,
      materialId,
      title: summary.title,
      length: summary.length,
      style: summary.style,
      language: 'english',
      tldr: summary.tldr,
      keyPoints: summary.keyPoints,
      glossary: summary.glossary,
      provenance: {
        materialId,
        pageNumbers: summary.pageNumbers,
        confidence: summary.confidence,
      },
      tier: summary.tier,
      showsAIDraftLabel: true,
      createdAt,
      updatedAt: createdAt,
    };
    await db().collection('summaries').doc(seedId(uid, summary.suffix)).set(document, { merge: true });
    count += 1;
  }
  return count;
}

/** `decks/{id}` + `decks/{id}/cards/{id}` — mirrors DeckFirestoreMapper. */
async function writeDecks(uid, now) {
  let count = 0;
  for (const [deckIndex, deck] of DECKS.entries()) {
    const materialId = seedId(uid, `mat-${deck.materialSuffix}`);
    const deckId = seedId(uid, deck.suffix);
    const deckCreatedAt = now - (deckIndex + 1) * 86_400;
    const deckDocument = {
      ownerUid: uid,
      title: deck.title,
      materialId,
      cardCount: deck.cards.length,
      createdAt: deckCreatedAt,
      updatedAt: deckCreatedAt,
    };
    await db().collection('decks').doc(deckId).set(deckDocument, { merge: true });
    count += 1;

    for (const [position, card] of deck.cards.entries()) {
      const cardDocument = {
        position,
        front: card.front,
        back: card.back,
        cardType: card.type,
        tags: card.tags,
        aiDrafted: true,
        provenance: { materialId, pageNumbers: [1], confidence: 'high' },
        sr: {
          ease: 2.5,
          interval: position === 0 ? 0 : 1,
          dueAt: position === 0 ? now : now + (position + 1) * 86_400,
          reps: position === 0 ? 0 : 1,
          lapses: 0,
        },
        createdAt: deckCreatedAt,
      };
      await db()
        .collection('decks').doc(deckId)
        .collection('cards').doc(`${deckId}_card_${position}`)
        .set(cardDocument, { merge: true });
      count += 1;
    }
  }
  return count;
}

/** `quizzes/{id}` + questions + `quizAttempts/{id}` — mirrors QuizFirestoreMapper. */
async function writeQuizzes(uid, now) {
  let count = 0;
  for (const [quizIndex, quiz] of QUIZZES.entries()) {
    const materialId = seedId(uid, `mat-${quiz.materialSuffix}`);
    const quizId = seedId(uid, quiz.suffix);
    const quizCreatedAt = now - (quizIndex + 1) * 86_400;

    const quizDocument = {
      ownerUid: uid,
      title: quiz.title,
      materialId,
      questionType: quiz.questionType,
      createdAt: quizCreatedAt,
    };
    if (quiz.timerMinutes != null) quizDocument.timerMinutes = quiz.timerMinutes;

    // Parent first, committed, then questions and attempts — the same order FirestoreQuizStore.add
    // uses, because the rules authorise a question through its quiz (`quiz().ownerUid == uid()`).
    await db().collection('quizzes').doc(quizId).set(quizDocument, { merge: true });
    count += 1;

    const questionIds = [];
    for (const [index, question] of quiz.questions.entries()) {
      const questionId = `${quizId}_q_${index}`;
      questionIds.push(questionId);
      const questionDocument = {
        stem: question.stem,
        options: question.options,
        correctOptionIndex: question.correctOptionIndex,
        explanation: question.explanation,
        topic: question.topic,
        materialId,
        pageNumbers: [1],
        confidence: 'high',
      };
      await db()
        .collection('quizzes').doc(quizId)
        .collection('questions').doc(questionId)
        .set(questionDocument, { merge: true });
      count += 1;
    }

    // One completed attempt on the first quiz, so the quiz list shows a score. Attempts are
    // immutable in the rules, so this is created once and never rewritten.
    if (quizIndex === 0) {
      const attemptId = seedId(uid, 'attempt-trees-1');
      const existing = await db().collection('quizAttempts').doc(attemptId).get();
      if (!existing.exists) {
        const responses = questionIds.map((questionId, index) => {
          const question = quiz.questions[index];
          const isCorrect = index !== quiz.questions.length - 1;
          const selectedOptionIndex = isCorrect
            ? question.correctOptionIndex
            : (question.correctOptionIndex + 1) % question.options.length;
          return { questionId, selectedOptionIndex, isCorrect };
        });
        await db().collection('quizAttempts').doc(attemptId).set({
          uid,
          quizId,
          createdAt: now - 86_400,
          responses,
        });
        count += 1;
      }
    }
  }
  return count;
}

/** `studyPlans/{id}` + `studyPlans/{id}/sessions/{id}` — mirrors StudyPlanFirestoreMapper. */
async function writeStudyPlan(uid, now) {
  const planId = seedId(uid, 'plan');
  const day = 86_400;
  const planDocument = {
    ownerUid: uid,
    input: {
      subjects: ['Data Structures', 'Chemistry', 'Maths'],
      weeklyHours: 6,
      intensity: 'balanced',
      blockedDays: [],
      examDates: [],
    },
    createdAt: now - 3 * day,
    updatedAt: now,
  };
  await db().collection('studyPlans').doc(planId).set(planDocument, { merge: true });
  let count = 1;

  const sessions = [
    { id: 'sess-trees', subject: 'Data Structures: Trees', minutes: 45, offsetHours: 10 },
    { id: 'sess-chem', subject: 'Chemistry: Flashcards', minutes: 30, offsetHours: 14 },
    { id: 'sess-quiz', subject: 'Maths: Quiz 2', minutes: 45, offsetHours: 18 },
    { id: 'sess-unix', subject: 'Unix Fundamentals', minutes: 45, offsetHours: 34 },
    { id: 'sess-trees-2', subject: 'Data Structures: Trees', minutes: 45, offsetHours: 41 },
    { id: 'sess-algo', subject: 'Intro to Algorithms', minutes: 30, offsetHours: 58 },
    { id: 'sess-chem-2', subject: 'Chemistry: Flashcards', minutes: 30, offsetHours: 64 },
  ];

  for (const session of sessions) {
    const document = {
      subject: session.subject,
      estimatedMinutes: session.minutes,
      scheduledAt: now + session.offsetHours * 3_600,
      status: 'pending',
    };
    await db()
      .collection('studyPlans').doc(planId)
      .collection('sessions').doc(seedId(uid, session.id))
      .set(document, { merge: true });
    count += 1;
  }
  return count;
}

/** `notifications/{id}` — mirrors NotificationFirestoreMapper.notificationDocument(for:uid:). */
async function writeNotifications(uid, now) {
  const notifications = [
    {
      suffix: 'notif-reminder',
      kind: 'studyReminder',
      title: 'Time to study',
      body: 'Data Structures: Trees starts at 10:00.',
      target: 'plan',
      isRead: false,
      createdOffset: -30 * 60,
    },
    {
      suffix: 'notif-quiz',
      kind: 'quizDue',
      title: 'Quiz ready',
      body: 'Your Trees quiz is waiting.',
      target: 'quiz',
      isRead: false,
      createdOffset: -2 * 3_600,
    },
    {
      suffix: 'notif-achievement',
      kind: 'achievement',
      title: '3-day streak',
      body: 'You studied three days in a row. Keep it going.',
      target: 'progress',
      isRead: true,
      createdOffset: -86_400,
    },
  ];

  let count = 0;
  for (const notification of notifications) {
    const document = {
      uid,
      kind: notification.kind,
      title: notification.title,
      body: notification.body,
      isRead: notification.isRead,
      createdAt: now + notification.createdOffset,
    };
    if (notification.target) document.target = notification.target;
    await db().collection('notifications').doc(seedId(uid, notification.suffix)).set(document, { merge: true });
    count += 1;
  }
  return count;
}

/**
 * A shared group with members and a chat — only for the group-member (student) account, so the
 * collaboration surfaces (F16/F09) have something to open.
 */
async function writeGroup(uid, name, now) {
  const groupId = seedId(uid, 'group-it8108');
  const groupDocument = {
    ownerUid: uid,
    name: 'IT8108 Revision',
    coverSeed: 1,
    inviteCode: 'DEMO01',
    memberUids: [uid],
    invites: [],
    resources: [],
    createdAt: now - 5 * 86_400,
    updatedAt: now - 1_800,
    nextSessionAt: now + 20 * 3_600,
  };
  await db().collection('groups').doc(groupId).set(groupDocument, { merge: true });
  let count = 1;

  // The owner's membership document is what lets them read the group (the rules check it).
  await db()
    .collection('groups').doc(groupId)
    .collection('members').doc(uid)
    .set({ name, role: 'owner' }, { merge: true });
  count += 1;

  const messages = [
    { id: 'gmsg-1', text: 'Anyone want to revise trees tonight?', offset: -1_800 },
    { id: 'gmsg-2', text: 'Lab notes are uploaded.', offset: -7_200 },
  ];
  for (const message of messages) {
    await db()
      .collection('groups').doc(groupId)
      .collection('messages').doc(seedId(uid, message.id))
      .set({
        uid,
        senderName: name,
        text: message.text,
        sentAt: now + message.offset,
        isSystem: false,
      }, { merge: true });
    count += 1;
  }
  return count;
}

/** `folders/{id}` + `members/{uid}` + `items/{id}` — mirrors FolderFirestoreMapper. */
async function writeFolder(uid, name, now) {
  const folderId = seedId(uid, 'folder-revision');
  const folderDocument = {
    ownerUid: uid,
    name: 'IT8108 Revision',
    memberUids: [uid],
    invites: [],
    createdAt: now - 6 * 86_400,
    updatedAt: now - 86_400,
    ownerName: name,
  };
  await db().collection('folders').doc(folderId).set(folderDocument, { merge: true });
  let count = 1;

  // The membership document that IS the read permission for the owner.
  await db()
    .collection('folders').doc(folderId)
    .collection('members').doc(uid)
    .set({ name, permission: 'edit', isOwner: true }, { merge: true });
  count += 1;

  const items = [
    { id: 'item-trees', kind: 'material', referenceId: seedId(uid, 'mat-trees'), title: 'Data Structures: Trees', offset: -86_400 },
    { id: 'item-summary', kind: 'summary', referenceId: seedId(uid, 'summary-trees'), title: 'Data Structures: Trees — summary', offset: -86_400 },
    { id: 'item-deck', kind: 'deck', referenceId: seedId(uid, 'deck-trees'), title: 'Trees — flashcards', offset: -86_400 },
  ];
  for (const item of items) {
    await db()
      .collection('folders').doc(folderId)
      .collection('items').doc(seedId(uid, item.id))
      .set({
        kind: item.kind,
        referenceId: item.referenceId,
        title: item.title,
        addedAt: now + item.offset,
      }, { merge: true });
    count += 1;
  }
  return count;
}

/** `courses/{id}` — the cohort the tutor owns, with the demo students enrolled. */
async function writeCourse(tutorUid, enrolledUids, now) {
  const courseId = seedId(tutorUid, 'course-it8108');
  const courseDocument = {
    name: 'IT8108: Project Design & Prototype',
    code: 'IT8108',
    tutorUid,
    termStart: now - 40 * 86_400,
    termEnd: now + 60 * 86_400,
    enrolmentMode: 'code',
    colourIndex: 1,
    enrolledUids,
    publishedMaterials: [],
    isArchived: false,
    createdAt: now - 40 * 86_400,
    updatedAt: now,
  };
  await db().collection('courses').doc(courseId).set(courseDocument, { merge: true });
  return 1;
}

// ── orchestration ─────────────────────────────────────────────────────────────

/**
 * Seeds all content for one account. Returns the number of documents written.
 *
 * `enrolledUids` is used only for the tutor's course; it defaults to the demo students' uids
 * when the caller knows them (the CLI collects them across the accounts).
 */
export async function seedContentForAccount(uid, role, name, enrolledUids = []) {
  const now = nowSeconds();
  let total = 0;
  total += await writeMaterials(uid, now);
  total += await writeSummaries(uid, now);
  total += await writeDecks(uid, now);
  total += await writeQuizzes(uid, now);
  total += await writeStudyPlan(uid, now);
  total += await writeNotifications(uid, now);
  total += await writeFolder(uid, name, now);
  if (role === 'student') total += await writeGroup(uid, name, now);
  if (role === 'tutor') total += await writeCourse(uid, enrolledUids, now);
  return total;
}

/** Deletes every seeded document belonging to one account. Returns the number deleted. */
export async function clearContentForAccount(uid) {
  let deleted = 0;

  const parents = [
    { collection: 'materials' },
    { collection: 'summaries' },
    { collection: 'decks', children: ['cards'] },
    { collection: 'quizzes', children: ['questions'] },
    { collection: 'studyPlans', children: ['sessions'] },
    { collection: 'notifications', ownerField: 'uid' },
    { collection: 'folders', children: ['items'], members: true, ownerField: 'ownerUid' },
    { collection: 'groups', children: ['messages'], members: true, ownerField: 'ownerUid' },
    { collection: 'courses', ownerField: 'tutorUid' },
  ];

  for (const { collection, children, members, ownerField = 'ownerUid' } of parents) {
    const snapshot = await db().collection(collection).where(ownerField, '==', uid).get();
    for (const doc of snapshot.docs.filter((d) => isSeeded(d.id))) {
      const ref = db().collection(collection).doc(doc.id);
      for (const childCollection of children ?? []) {
        const childSnapshot = await ref.collection(childCollection).get();
        for (const child of childSnapshot.docs) {
          await ref.collection(childCollection).doc(child.id).delete();
          deleted += 1;
        }
      }
      if (members) {
        const memberSnapshot = await ref.collection('members').get();
        for (const member of memberSnapshot.docs) {
          await ref.collection('members').doc(member.id).delete();
          deleted += 1;
        }
      }
      await ref.delete();
      deleted += 1;
    }
  }

  // Immutable attempts belonging to this account: delete by uid filter.
  const attempts = await db().collection('quizAttempts').where('uid', '==', uid).get();
  for (const doc of attempts.docs.filter((d) => isSeeded(d.id))) {
    await db().collection('quizAttempts').doc(doc.id).delete();
    deleted += 1;
  }
  return deleted;
}

// ── CLI ───────────────────────────────────────────────────────────────────────

async function main() {
  ensureApp();
  const auth = getAuth();
  const args = process.argv.slice(2);
  const clear = args.includes('--clear');
  const emailIndex = args.indexOf('--email');
  const onlyEmail = emailIndex !== -1 ? args[emailIndex + 1] : null;

  const accounts = onlyEmail
    ? DEMO_ACCOUNTS.filter((account) => account.email === onlyEmail.toLowerCase())
    : DEMO_ACCOUNTS;

  if (accounts.length === 0) die(`no demo account matches --email ${onlyEmail}`);

  // Collect the uids first, so a tutor's course can enrol the demo students.
  const resolved = [];
  for (const account of accounts) {
    try {
      const user = await auth.getUserByEmail(account.email);
      const claims = user.customClaims ?? {};
      resolved.push({ account, uid: user.uid, role: claims.role ?? 'student' });
    } catch (error) {
      if (error.code === 'auth/user-not-found') {
        console.log(`  ! ${account.email} does not exist yet — run npm run seed:accounts first.`);
        continue;
      }
      throw error;
    }
  }

  const studentUids = [];
  for (const account of DEMO_ACCOUNTS) {
    const isStudent = !['tutor@studyforge.test', 'admin@studyforge.test'].includes(account.email);
    if (!isStudent) continue;
    try {
      const user = await auth.getUserByEmail(account.email);
      studentUids.push(user.uid);
    } catch {
      // not created yet — nothing to enrol
    }
  }

  let total = 0;
  for (const { account, uid, role } of resolved) {
    const count = clear
      ? await clearContentForAccount(uid)
      : await seedContentForAccount(uid, role, account.displayName, studentUids);
    total += count;
    console.log(`  ${clear ? 'cleared' : 'seeded'}  ${account.label.padEnd(13)} ${count} documents`);
  }

  ok(`${clear ? 'cleared' : 'seeded'} ${total} documents across ${resolved.length} account(s)`);
  if (!clear) {
    console.log(
      '\nOpen the app signed in as one of the demo accounts; the library, summaries, decks, ' +
      'quizzes, plan, group and inbox are populated.\n'
    );
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  main().catch((error) => {
    console.error(error);
    process.exit(1);
  });
}
