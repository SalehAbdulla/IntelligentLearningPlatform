/**
 * StudyForge — Cloud Firestore security-rules tests
 *
 * Run against the Firestore emulator via:  npm test   (from backend/)
 *
 * These tests are deliberately NEGATIVE-first. Proving the rules DENY the wrong
 * people is stronger evidence of professional practice (LO3) than proving they
 * allow the right ones — and it is the failure mode that actually leaks data.
 *
 * Uses Node's built-in test runner: no mocha, no jest, no extra dependency.
 */

import { test, before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from '@firebase/rules-unit-testing';
import {
  doc, getDoc, setDoc, updateDoc, deleteDoc, collection, addDoc, getDocs, writeBatch,
} from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const RULES = readFileSync(join(here, '..', 'firestore.rules'), 'utf8');

let env;

// ───────────────────────────── setup ─────────────────────────────

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-studyforge',
    firestore: { rules: RULES },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
});

/** Write fixture data with rules bypassed (Admin-SDK-equivalent). */
async function seed(write) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await write(ctx.firestore());
  });
}

/** Auth contexts, with custom claims exactly as the Cloud Function sets them. */
const as = {
  student:      () => env.authenticatedContext('student_1', { role: 'student', plan: 'free' }),
  otherStudent: () => env.authenticatedContext('student_2', { role: 'student', plan: 'free' }),
  tutor:        () => env.authenticatedContext('tutor_1',   { role: 'tutor',   plan: 'plus' }),
  admin:        () => env.authenticatedContext('admin_1',   { role: 'admin',   plan: 'pro' }),
  anonymous:    () => env.unauthenticatedContext(),
};

// ═══════════════════════ 1. users — no self-promotion ═══════════════════════

test('users: a user may read their own document', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertSucceeds(getDoc(doc(db, 'users/student_1')));
});

test('users: DENY reading another user document', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_2'), { displayName: 'Omar', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertFails(getDoc(doc(db, 'users/student_2')));
});

test('users: a new user may create their own document as a student on the free plan', async () => {
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' }),
  );
});

test('users: DENY self-registering as an admin (privilege escalation)', async () => {
  const db = as.student().firestore();
  await assertFails(
    setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'admin', plan: 'free' }),
  );
});

test('users: DENY granting yourself the pro plan', async () => {
  const db = as.student().firestore();
  await assertFails(
    setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'pro' }),
  );
});

test('users: DENY promoting your existing account to admin', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertFails(updateDoc(doc(db, 'users/student_1'), { role: 'admin' }));
});

test('users: DENY upgrading your own plan after the fact', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertFails(updateDoc(doc(db, 'users/student_1'), { plan: 'pro' }));
});

// ── text bounds ──────────────────────────────────────────────────────────────
// The 50-character name limit lived only in the Swift client, so a REST caller — which has no
// client — could write anything. These four tests are the server's half of that rule.

test('users: DENY a 500-character display name at creation', async () => {
  const db = as.student().firestore();
  await assertFails(
    setDoc(doc(db, 'users/student_1'), {
      displayName: 'a'.repeat(500),
      role: 'student',
      plan: 'free',
    }),
  );
});

test('users: ALLOW a 101-character display name, which is 50 + space + 50', async () => {
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'users/student_1'), {
      displayName: 'a'.repeat(101),
      role: 'student',
      plan: 'free',
    }),
  );
});

test('users: DENY a first name over 50 characters', async () => {
  const db = as.student().firestore();
  await assertFails(
    setDoc(doc(db, 'users/student_1'), {
      displayName: 'Sara',
      firstName: 'a'.repeat(51),
      role: 'student',
      plan: 'free',
    }),
  );
});

test('users: DENY growing the display name past the bound after the fact', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertFails(updateDoc(doc(db, 'users/student_1'), { displayName: 'a'.repeat(500) }));
});

// ── the role an applicant may ask for ────────────────────────────────────────
// `requestedRole` is read by the app (the pending-approval row), so the server bounds what may be
// written into it. It is not authority — `role` is — but an unbounded role name is a trap for the
// next reader.

test('users: ALLOW asking to be a tutor at creation', async () => {
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'users/student_1'), {
      displayName: 'Sara',
      role: 'student',
      plan: 'free',
      requestedRole: 'tutor',
    }),
  );
});

test('users: DENY asking to be an admin — only tutor or student are requests', async () => {
  const db = as.student().firestore();
  await assertFails(
    setDoc(doc(db, 'users/student_1'), {
      displayName: 'Sara',
      role: 'student',
      plan: 'free',
      requestedRole: 'admin',
    }),
  );
});

test('users: ALLOW creating a document with no requestedRole at all', async () => {
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' }),
  );
});

test('users: a user may update their own display name', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertSucceeds(updateDoc(doc(db, 'users/student_1'), { displayName: 'Sara A.' }));
});

// ── The allowlist on `users/{uid}` updates ──────────────────────────────
//
// Before this guard existed, the rule pinned only `role` and `plan`, which left every
// OTHER field implicitly writable. These tests exist because that is the failure mode
// that appears when the schema grows: a new field is client-writable by default unless
// something says otherwise.

test('users: a user may complete their academic profile (the profile wizard)', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertSucceeds(
    updateDoc(doc(db, 'users/student_1'), {
      // The confirmed sample profile (docs/09 §3, Q10): "Programming" is the MAJOR and
      // IT8108 is the course id. These values are irrelevant to the rule, but using the
      // real ones keeps the app, the fixtures and the documentation telling one story.
      university: 'Bahrain Polytechnic',
      major: 'Programming',
      year: 3,
      courseIds: ['IT8108'],
    }),
  );
});

test('users: a user may write every field the client names (the whole allowlist)', async () => {
  // The Swift side keeps the same list, in `ProfileField`. This is the other half of that
  // agreement, and it is the half that catches drift: a field the APP can send but the rule
  // does not name fails here, at test time, instead of on a student's device where it
  // surfaces as a permission error on a form that looks complete.
  //
  // `avatarUrl` and `updatedAt` are covered here and nowhere else — they belong to screens
  // that are not built yet, and an allowlist nobody exercises is an allowlist that quietly
  // stops matching.
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertSucceeds(
    updateDoc(doc(db, 'users/student_1'), {
      displayName: 'Sara Ali',
      university: 'Bahrain Polytechnic',
      major: 'Programming',
      year: 3,
      courseIds: ['IT8108'],
      learningStyle: 'readwrite',
      weeklyStudyGoalHours: 9,
      targetGrade: 'B',
      avatarUrl: 'users/student_1/avatar.png',
      updatedAt: '2026-09-30T09:00:00Z',
    }),
  );
});

test('users: a user may record a learning style (B02)', async () => {
  // Named in the allowlist rather than routed to `users/{uid}/private`, because that
  // subcollection has no field guard at all and would be client-writable by default.
  // See the WHY block above `editableProfileFields()` in firestore.rules.
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertSucceeds(updateDoc(doc(db, 'users/student_1'), { learningStyle: 'visual' }));
});

test('users: a user may set their study goals (B03)', async () => {
  // B03 writes BOTH of these in one update: the weekly hours and the target grade are
  // answers to the same question and are saved together, so they are asserted together.
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertSucceeds(
    updateDoc(doc(db, 'users/student_1'), {
      weeklyStudyGoalHours: 12,
      targetGrade: 'B',
    }),
  );
});

test('users: the wizard completes end to end — B01, then B02, then B03', async () => {
  // The failure this guards against is ordering, not authorisation. The wizard writes
  // the profile in THREE steps; if B02's or B03's field is missing from the allowlist,
  // step 1 succeeds and the flow then dies half-built against deployed rules — the
  // worst place to discover it, because the screen looks finished. Sequential updates
  // here, each asserted, reproduce that sequence rather than testing one fat write.
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  const profile = doc(db, 'users/student_1');

  // Step B01 — academic.
  await assertSucceeds(updateDoc(profile, {
    university: 'Bahrain Polytechnic',
    major: 'Programming',
    year: 3,
    courseIds: ['IT8108'],
  }));

  // Step B02 — learning style.
  await assertSucceeds(updateDoc(profile, { learningStyle: 'kinesthetic' }));

  // Step B03 — study goals. Both fields, in the one write the step performs.
  await assertSucceeds(updateDoc(profile, {
    weeklyStudyGoalHours: 9,
    targetGrade: 'A',
  }));
});

test('users: DENY a learning preference smuggled alongside a forged streak', async () => {
  // Widening the allowlist must not make the guard any easier to defeat: bundling a
  // now-permitted field with a forbidden one still fails, so the new entries widen the
  // allowlist without widening the hole. Every family is in the bundle, so this is the
  // test that fails if any single name were implemented as "allow if anything changed"
  // rather than "allow only these keys".
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertFails(
    updateDoc(doc(db, 'users/student_1'), {
      learningStyle: 'visual',
      weeklyStudyGoalHours: 40,
      targetGrade: 'A',
      streak: 999,
    }),
  );
});

test('users: DENY another student completing YOUR profile', async () => {
  // `isSelf` is the third guard on the update rule. Every field written here IS in the
  // allowlist, so this test isolates the identity check: a wider allowlist must not
  // mean one student can fill in another student's academic record.
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.otherStudent().firestore();
  await assertFails(
    updateDoc(doc(db, 'users/student_1'), {
      university: 'Bahrain Polytechnic',
      learningStyle: 'visual',
    }),
  );
});

test('users: DENY forging your own streak', async () => {
  // `streak` does not exist on the document yet, and that is precisely the point: an
  // allowlist denies fields the rules have never heard of. The profile screen (B06)
  // SHOWS the streak, so a client-writable value is a falsified achievement.
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertFails(updateDoc(doc(db, 'users/student_1'), { streak: 999 }));
});

test('users: DENY awarding yourself a badge', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertFails(
    updateDoc(doc(db, 'users/student_1'), { badges: ['night_owl', 'first_steps'] }),
  );
});

test('users: DENY writing a field the rules do not name (the general case)', async () => {
  // The catch-all that the old rule allowed. Any field not in the allowlist is denied,
  // so a future sprint cannot accidentally open a client-writable hole.
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertFails(updateDoc(doc(db, 'users/student_1'), { somethingInventedLater: true }));
});

test('users: DENY tampering with a server-owned field', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), {
      displayName: 'Sara', role: 'student', plan: 'free', createdAt: '2026-01-01T00:00:00Z',
    });
  });
  const db = as.student().firestore();
  await assertFails(
    updateDoc(doc(db, 'users/student_1'), { createdAt: '2030-01-01T00:00:00Z' }),
  );
});

test('users: DENY smuggling a forbidden field alongside a permitted one', async () => {
  // A partial allowlist must not be defeatable by bundling: mixing an allowed field with
  // a forbidden one has to fail, or the guard is worthless.
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertFails(
    updateDoc(doc(db, 'users/student_1'), { displayName: 'Sara A.', streak: 999 }),
  );
});

test('users: an admin may update any user field', async () => {
  // The allowlist constrains SELF-service edits only. Server-side admin tooling is
  // unaffected, otherwise the escape hatch for correcting bad data would be gone.
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_2'), { displayName: 'Omar', role: 'student', plan: 'free' });
  });
  const db = as.admin().firestore();
  await assertSucceeds(
    updateDoc(doc(db, 'users/student_2'), { displayName: 'Omar K.', plan: 'plus' }),
  );
});

test('users: an admin may read any user', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_2'), { displayName: 'Omar', role: 'student', plan: 'free' });
  });
  const db = as.admin().firestore();
  await assertSucceeds(getDoc(doc(db, 'users/student_2')));
});

test('users: DENY a user deleting their own account document', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1'), { displayName: 'Sara', role: 'student', plan: 'free' });
  });
  const db = as.student().firestore();
  await assertFails(deleteDoc(doc(db, 'users/student_1')));
});

test('users/private: DENY another user reading your notification preferences', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'users/student_1/private/prefs'), { quietHours: '22:00-07:00' });
  });
  const db = as.otherStudent().firestore();
  await assertFails(getDoc(doc(db, 'users/student_1/private/prefs')));
});

// ══════════════════ 2b. summaries — the one artefact that syncs ══════════════════
//
// The sign-up screen promises "only summaries sync", and `FirestoreSummaryStore` now writes them
// (docs/23 §3.2). These two cases are the automated gate for that write path: the owner can create and
// read their own summary, and another student cannot read it. A summary contains a student's own
// condensation of their own notes, so a leak here is a privacy defect, not a sharing nicety.

test('summaries: the owner may create and read their own summary', async () => {
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'summaries/s1'), {
      ownerUid: 'student_1',
      title: 'Normalisation, short',
      materialId: 'm1',
      pageNumbers: [12, 13],
      confidence: 'high',
      tldr: 'Normalisation removes redundancy.',
      createdAt: 1764100000,
    }),
  );
  await assertSucceeds(getDoc(doc(db, 'summaries/s1')));
});

test('summaries: DENY reading another student summary', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'summaries/s1'), {
      ownerUid: 'student_1',
      title: 'Normalisation, short',
      materialId: 'm1',
      tldr: 'Normalisation removes redundancy.',
      createdAt: 1764100000,
    });
  });
  const db = as.otherStudent().firestore();
  await assertFails(getDoc(doc(db, 'summaries/s1')));
});

test('summaries: DENY creating a summary that claims another owner', async () => {
  const db = as.student().firestore();
  await assertFails(
    setDoc(doc(db, 'summaries/s2'), {
      ownerUid: 'student_2',
      title: 'Not mine',
      materialId: 'm1',
      tldr: 'Written on someone else behalf.',
      createdAt: 1764100000,
    }),
  );
});


// ══════════════════ 2c. decks and cards — the subcollection case ══════════════════
//
// Cards carry no `ownerUid`: `firestore.rules` protects them through their parent deck
// (`get(decks/$(deckId)).data.ownerUid == uid()`). That indirection is exactly where a rules mistake
// hides, so it gets its own cases: a stranger cannot read a card, and cannot write one either — the
// second is the one that would let a student inject cards into someone else's deck.

test('decks: the owner may create and read their own deck', async () => {
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'decks/d1'), {
      ownerUid: 'student_1', title: 'Normalisation', createdAt: 1764200000, updatedAt: 1764500000,
    }),
  );
  await assertSucceeds(getDoc(doc(db, 'decks/d1')));
});

test('cards: the owner may write a card into their own deck', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'decks/d1'), {
      ownerUid: 'student_1', title: 'Normalisation', createdAt: 1764200000, updatedAt: 1764500000,
    });
  });
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'decks/d1/cards/c1'), {
      front: 'What does 3NF remove?', back: 'Transitive dependencies.', ease: 2.5, interval: 6,
    }),
  );
});

test('cards: DENY reading a card from another student deck', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'decks/d1'), {
      ownerUid: 'student_1', title: 'Normalisation', createdAt: 1764200000, updatedAt: 1764500000,
    });
    await setDoc(doc(db, 'decks/d1/cards/c1'), { front: 'Q', back: 'A' });
  });
  const db = as.otherStudent().firestore();
  await assertFails(getDoc(doc(db, 'decks/d1/cards/c1')));
});

test('cards: DENY writing a card into another student deck', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'decks/d1'), {
      ownerUid: 'student_1', title: 'Normalisation', createdAt: 1764200000, updatedAt: 1764500000,
    });
  });
  const db = as.otherStudent().firestore();
  await assertFails(
    setDoc(doc(db, 'decks/d1/cards/injected'), { front: 'Q', back: 'A' }),
  );
});

// ══════════════════ 2. materials — ownership and visibility ══════════════════

test('materials: the owner may read their own material', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'materials/m1'), {
      ownerUid: 'student_1', title: 'Lecture 4', visibility: 'private', textHash: 'sha256:abc',
    });
  });
  const db = as.student().firestore();
  await assertSucceeds(getDoc(doc(db, 'materials/m1')));
});

test('materials: DENY reading another student private material', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'materials/m1'), {
      ownerUid: 'student_1', title: 'Lecture 4', visibility: 'private', textHash: 'sha256:abc',
    });
  });
  const db = as.otherStudent().firestore();
  await assertFails(getDoc(doc(db, 'materials/m1')));
});

test('materials: a cohort member may read material published to the course', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'materials/m1'), {
      ownerUid: 'tutor_1', title: 'Week 4 slides', visibility: 'course', textHash: 'sha256:def',
    });
  });
  const db = as.student().firestore();
  await assertSucceeds(getDoc(doc(db, 'materials/m1')));
});

test('materials: DENY creating material owned by somebody else', async () => {
  const db = as.student().firestore();
  await assertFails(
    setDoc(doc(db, 'materials/m9'), {
      ownerUid: 'student_2', title: 'Impersonated', visibility: 'private', textHash: 'sha256:x',
    }),
  );
});

test('materials: DENY creating material without a textHash (the AI cache key)', async () => {
  const db = as.student().firestore();
  await assertFails(
    setDoc(doc(db, 'materials/m9'), {
      ownerUid: 'student_1', title: 'No hash', visibility: 'private',
    }),
  );
});

test('materials: a tutor may read for review, but an anonymous client may not', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'materials/m1'), {
      ownerUid: 'student_1', title: 'Lecture 4', visibility: 'private', textHash: 'sha256:abc',
    });
  });
  await assertSucceeds(getDoc(doc(as.tutor().firestore(), 'materials/m1')));
  await assertFails(getDoc(doc(as.anonymous().firestore(), 'materials/m1')));
});

// ═════════ 3. server-owned collections — clients read, never write ═════════

test('subscriptions: a user may read their own entitlement', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'subscriptions/student_1'), { plan: 'plus', status: 'active' });
  });
  const db = as.student().firestore();
  await assertSucceeds(getDoc(doc(db, 'subscriptions/student_1')));
});

test('subscriptions: DENY a client writing its own entitlement (the whole point)', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'subscriptions/student_1'), { plan: 'free', status: 'active' });
  });
  const db = as.student().firestore();
  await assertFails(updateDoc(doc(db, 'subscriptions/student_1'), { plan: 'pro' }));
});

test('subscriptions: DENY creating an entitlement document from the client', async () => {
  const db = as.student().firestore();
  await assertFails(setDoc(doc(db, 'subscriptions/student_1'), { plan: 'pro', status: 'active' }));
});

test('topicMastery: DENY a client writing its own mastery score', async () => {
  const db = as.student().firestore();
  await assertFails(
    setDoc(doc(db, 'topicMastery/student_1/topics/normalisation'), { score: 1.0 }),
  );
});

test('topicMastery: DENY a student reading another student mastery', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'topicMastery/student_1/topics/normalisation'), { score: 0.4 });
  });
  const db = as.otherStudent().firestore();
  await assertFails(getDoc(doc(db, 'topicMastery/student_1/topics/normalisation')));
});

test('progress: DENY a client writing its own progress roll-up', async () => {
  const db = as.student().firestore();
  await assertFails(setDoc(doc(db, 'progress/student_1'), { streak: 999, masteryPercent: 100 }));
});

test('aiCache: DENY every client read and write of the generation cache', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'aiCache/sha256abc'), { summary: 'cached' });
  });
  const db = as.student().firestore();
  await assertFails(getDoc(doc(db, 'aiCache/sha256abc')));
  await assertFails(setDoc(doc(db, 'aiCache/sha256zzz'), { summary: 'injected' }));
});

// ═════════════════════════ 4. quiz attempts ════════════════════════════

test('folders: the owner cannot read their own folder without a membership document', async () => {
  // This is the trap `FirestoreFolderStore.add` is written around: writing the folder is allowed, but the
  // read permission is `exists(folders/{id}/members/{uid})`, so a folder created without its owner's
  // membership document is a folder its own owner can never open again.
  await seed(async (db) => {
    await setDoc(doc(db, 'folders/f_unowned'), {
      ownerUid: 'student_1', name: 'Orphaned', memberUids: ['student_1'],
    });
  });
  const db = as.student().firestore();
  await assertFails(getDoc(doc(db, 'folders/f_unowned')));
});

test('folders: adding the owner membership document makes it readable', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'folders/f_owned'), {
      ownerUid: 'student_1', name: 'Mine', memberUids: ['student_1'],
    });
    await setDoc(doc(db, 'folders/f_owned/members/student_1'), {
      name: 'Saleh', permission: 'edit', isOwner: true,
    });
  });
  const db = as.student().firestore();
  await assertSucceeds(getDoc(doc(db, 'folders/f_owned')));
});

// ── Bootstrapping and batched writes: two ways a rule looks right and is not ──
// These pin the two defects found on device on 3 Dec 2026:
//   1. a folder's owner could not create their own membership document (`isMember()` needs it to exist);
//   2. a batch that creates a parent and a child together is DENIED, because a rule's `get()` sees the
//      state before the batch. That is why the stores now write the parent first (FirestoreDeckStore.add).

test('folders: the owner may create their OWN membership document (bootstrap)', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'folders/f_boot'), {
      ownerUid: 'student_1', name: 'Fresh folder', memberUids: ['student_1'],
    });
  });
  const db = as.student().firestore();
  // Without this clause a folder can never be opened by the student who created it.
  await assertSucceeds(
    setDoc(doc(db, 'folders/f_boot/members/student_1'), {
      name: 'Saleh', permission: 'edit', isOwner: true,
    }),
  );
});

test('folders: DENY the owner creating a membership for somebody else', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'folders/f_boot2'), {
      ownerUid: 'student_1', name: 'Fresh folder', memberUids: ['student_1'],
    });
  });
  const db = as.student().firestore();
  // The bootstrap clause is narrow on purpose: it grants no power over another row.
  await assertFails(
    setDoc(doc(db, 'folders/f_boot2/members/student_2'), {
      name: 'Not mine to grant', permission: 'edit', isOwner: false,
    }),
  );
});

test('decks: a batch creating deck + card together is DENIED (get() sees pre-batch state)', async () => {
  const db = as.student().firestore();
  const batch = writeBatch(db);
  batch.set(doc(db, 'decks/d_batched'), { ownerUid: 'student_1', title: 'New', createdAt: 1765100000 });
  batch.set(doc(db, 'decks/d_batched/cards/c1'), { front: 'Q', back: 'A' });
  // The card rule reads `get(decks/d_batched)`, which does not exist yet inside this batch, so the whole
  // batch fails. This is the defect that produced `deck-store-failed` on Save.
  await assertFails(batch.commit());
});

test('decks: writing the deck first, then the card, is allowed', async () => {
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'decks/d_seq'), { ownerUid: 'student_1', title: 'New', createdAt: 1765100000 }),
  );
  await assertSucceeds(
    setDoc(doc(db, 'decks/d_seq/cards/c1'), { front: 'Q', back: 'A', createdAt: 1765100000 }),
  );
});

// ── Notifications: the inbox that had no rule at all ───────────────────────
// `firestore.indexes.json` declared `notifications(uid, createdAt)` but `firestore.rules` had no
// matching block, so every read and write was denied by default. These cases pin the rule that now
// exists, including the one that stops a student moving a notification to another uid.

test('notifications: the owner may create and read their own notification', async () => {
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'notifications/n1'), {
      uid: 'student_1', title: 'Session at 18:00', body: 'Databases', isRead: false,
      createdAt: 1765100000,
    }),
  );
  await assertSucceeds(getDoc(doc(db, 'notifications/n1')));
});

test('notifications: DENY reading another student notification', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'notifications/n1'), {
      uid: 'student_1', title: 'Private', body: 'x', isRead: false, createdAt: 1765100000,
    });
  });
  const db = as.otherStudent().firestore();
  await assertFails(getDoc(doc(db, 'notifications/n1')));
});

test('notifications: DENY creating a notification for another student', async () => {
  const db = as.student().firestore();
  await assertFails(
    setDoc(doc(db, 'notifications/n2'), {
      uid: 'student_2', title: 'Not yours', body: 'x', isRead: false, createdAt: 1765100000,
    }),
  );
});

test('notifications: the owner may mark one read', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'notifications/n1'), {
      uid: 'student_1', title: 'Session', body: 'x', isRead: false, createdAt: 1765100000,
    });
  });
  const db = as.student().firestore();
  await assertSucceeds(updateDoc(doc(db, 'notifications/n1'), { isRead: true }));
});

test('notifications: DENY handing a notification to another uid', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'notifications/n1'), {
      uid: 'student_1', title: 'Session', body: 'x', isRead: false, createdAt: 1765100000,
    });
  });
  const db = as.student().firestore();
  // Reassigning the uid would move the row into somebody else's inbox.
  await assertFails(updateDoc(doc(db, 'notifications/n1'), { uid: 'student_2' }));
});

// ── Groups: membership, authorship and the moderator guarantee ─────────────
// These rules are the most intricate in the file and had no tests at all before this. Three promises
// are load-bearing: a non-member cannot read a group, a message cannot be posted in someone else's
// name, and the admin's moderator membership is permanent (an admin must not be able to delete it, or
// F16's "an admin is always in the space" guarantee is decoration).

async function seedGroup(db, groupId = 'g1') {
  await setDoc(doc(db, `groups/${groupId}`), {
    ownerUid: 'student_1', name: 'IT8108 revision', inviteCode: 'AB12CD', updatedAt: 1765000000,
  });
  await setDoc(doc(db, `groups/${groupId}/members/student_1`), {
    name: 'Saleh', role: 'owner',
  });
}

test('groups: a member may read the group', async () => {
  await seed(async (db) => { await seedGroup(db); });
  const db = as.student().firestore();
  await assertSucceeds(getDoc(doc(db, 'groups/g1')));
});

test('groups: DENY a non-member reading the group', async () => {
  await seed(async (db) => { await seedGroup(db); });
  const db = as.otherStudent().firestore();
  await assertFails(getDoc(doc(db, 'groups/g1')));
});

test('groups: the owner may create their own group', async () => {
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'groups/g2'), {
      ownerUid: 'student_1', name: 'Mine', inviteCode: 'ZZ99YY', updatedAt: 1765000000,
    }),
  );
});

test('groups: DENY creating a group that claims another owner', async () => {
  const db = as.student().firestore();
  await assertFails(
    setDoc(doc(db, 'groups/g3'), {
      ownerUid: 'student_2', name: 'Not mine', inviteCode: 'QQ11WW', updatedAt: 1765000000,
    }),
  );
});

test('messages: a member may post in their own name', async () => {
  await seed(async (db) => { await seedGroup(db); });
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'groups/g1/messages/m1'), {
      uid: 'student_1', senderName: 'Saleh', text: 'Anyone started 3NF?', sentAt: 1765000100,
    }),
  );
});

test('messages: DENY posting in another member name', async () => {
  await seed(async (db) => { await seedGroup(db); });
  const db = as.student().firestore();
  await assertFails(
    setDoc(doc(db, 'groups/g1/messages/m2'), {
      uid: 'student_2', senderName: 'Not me', text: 'Impersonation', sentAt: 1765000100,
    }),
  );
});

test('messages: DENY the author hiding or pinning their own message', async () => {
  await seed(async (db) => {
    await seedGroup(db);
    await setDoc(doc(db, 'groups/g1/messages/m1'), {
      uid: 'student_1', senderName: 'Saleh', text: 'Original', sentAt: 1765000100,
    });
  });
  const db = as.student().firestore();
  // Otherwise a hidden message could un-hide itself and `hiddenAt` would be a decoration.
  await assertFails(
    updateDoc(doc(db, 'groups/g1/messages/m1'), { hiddenAt: null, hiddenReason: null }),
  );
});

test('members: DENY the owner removing the moderator membership', async () => {
  await seed(async (db) => {
    await seedGroup(db);
    await setDoc(doc(db, 'groups/g1/members/admin_1'), {
      name: 'Admin', role: 'moderator',
    });
  });
  const db = as.student().firestore();
  // The owner is allowed to manage members, but never this one: the guarantee is the rule.
  await assertFails(deleteDoc(doc(db, 'groups/g1/members/admin_1')));
});

test('members: DENY demoting the moderator role', async () => {
  await seed(async (db) => {
    await seedGroup(db);
    await setDoc(doc(db, 'groups/g1/members/admin_1'), {
      name: 'Admin', role: 'moderator',
    });
  });
  const db = as.student().firestore();
  await assertFails(updateDoc(doc(db, 'groups/g1/members/admin_1'), { role: 'member' }));
});

// ── Study plans: a session is owned through its plan ───────────────────────
// `studyPlans/{id}/sessions/{id}` is read and written only through the parent plan, which is what
// keeps a week private. The write case is the one that matters: without it a student could add study
// blocks to someone else's plan.

test('studyPlans: the owner may create and read their own plan', async () => {
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'studyPlans/p1'), {
      ownerUid: 'student_1',
      input: { subjects: ['Databases'], weeklyHours: 10, intensity: 'balanced', blockedDays: [] },
      createdAt: 1764700000,
      updatedAt: 1764800000,
    }),
  );
  await assertSucceeds(getDoc(doc(db, 'studyPlans/p1')));
});

test('sessions: the owner may write a session into their own plan', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'studyPlans/p1'), {
      ownerUid: 'student_1', input: { subjects: ['Databases'], weeklyHours: 10 },
      createdAt: 1764700000, updatedAt: 1764800000,
    });
  });
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'studyPlans/p1/sessions/s1'), {
      subject: 'Databases', estimatedMinutes: 45, scheduledAt: 1764900000, status: 'pending',
    }),
  );
});

test('sessions: DENY writing a session into another student plan', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'studyPlans/p1'), {
      ownerUid: 'student_1', input: { subjects: ['Databases'], weeklyHours: 10 },
      createdAt: 1764700000, updatedAt: 1764800000,
    });
  });
  const db = as.otherStudent().firestore();
  await assertFails(
    setDoc(doc(db, 'studyPlans/p1/sessions/injected'), {
      subject: 'Not mine', estimatedMinutes: 45, scheduledAt: 1764900000, status: 'pending',
    }),
  );
});

// ── Quizzes and their questions: the answer key is the secret ──────────────
// A `quizzes/{id}/questions/{qid}` document holds `correctOptionIndex`. If a stranger could read the
// questions without the quiz, they could read every answer key in the database by id. The rules
// protect the subcollection through the parent, so that is exactly what these cases pin down.

test('quizzes: the owner may create and read their own quiz', async () => {
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'quizzes/z1'), {
      ownerUid: 'student_1', title: 'Normalisation check', questionType: 'multipleChoice',
      createdAt: 1764600000,
    }),
  );
  await assertSucceeds(getDoc(doc(db, 'quizzes/z1')));
});

test('questions: the owner may write a question into their own quiz', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'quizzes/z1'), {
      ownerUid: 'student_1', title: 'Normalisation check', questionType: 'multipleChoice',
      createdAt: 1764600000,
    });
  });
  const db = as.student().firestore();
  await assertSucceeds(
    setDoc(doc(db, 'quizzes/z1/questions/q1'), {
      stem: 'What does 3NF remove?',
      options: ['Repeating groups', 'Partial dependencies', 'Transitive dependencies', 'Nothing'],
      correctOptionIndex: 2,
      topic: 'Normalisation',
    }),
  );
});

test('questions: DENY a stranger reading an answer key', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'quizzes/z1'), {
      ownerUid: 'student_1', title: 'Normalisation check', questionType: 'multipleChoice',
      createdAt: 1764600000,
    });
    await setDoc(doc(db, 'quizzes/z1/questions/q1'), {
      stem: 'What does 3NF remove?', options: ['A', 'B', 'C', 'D'], correctOptionIndex: 2,
    });
  });
  const db = as.otherStudent().firestore();
  await assertFails(getDoc(doc(db, 'quizzes/z1/questions/q1')));
});

test('quizAttempts: a student may record their own attempt', async () => {
  const db = as.student().firestore();
  await assertSucceeds(addDoc(collection(db, 'quizAttempts'), { uid: 'student_1', score: 8 }));
});

test('quizAttempts: DENY recording an attempt for another student', async () => {
  const db = as.student().firestore();
  await assertFails(addDoc(collection(db, 'quizAttempts'), { uid: 'student_2', score: 10 }));
});

test('quizAttempts: DENY editing an attempt after the fact', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'quizAttempts/a1'), { uid: 'student_1', score: 3 });
  });
  const db = as.student().firestore();
  await assertFails(updateDoc(doc(db, 'quizAttempts/a1'), { score: 10 }));
});


// ══════════════════ 5. folders — membership governs access ══════════════════

async function seedFolder(permission) {
  await seed(async (db) => {
    await setDoc(doc(db, 'folders/f1'), { ownerUid: 'student_1', name: 'CS201 revision' });
    await setDoc(doc(db, 'folders/f1/members/student_1'), { permission: 'edit' });
    await setDoc(doc(db, 'folders/f1/members/student_2'), { permission });
    await setDoc(doc(db, 'folders/f1/items/i1'), { title: 'Shared notes' });
  });
}

test('folders: a member may read the folder', async () => {
  await seedFolder('view');
  const db = as.otherStudent().firestore();
  await assertSucceeds(getDoc(doc(db, 'folders/f1')));
});

test('folders: DENY a non-member reading the folder', async () => {
  await seedFolder('view');
  // Even a tutor is denied: folder access is membership-based, not role-based.
  await assertFails(getDoc(doc(as.tutor().firestore(), 'folders/f1')));
});

test('folders: a viewer may NOT write a folder item', async () => {
  await seedFolder('view');
  const db = as.otherStudent().firestore();
  await assertFails(setDoc(doc(db, 'folders/f1/items/i2'), { title: 'sneaky' }));
});

test('folders: a commenter MAY write a folder item', async () => {
  await seedFolder('comment');
  const db = as.otherStudent().firestore();
  await assertSucceeds(setDoc(doc(db, 'folders/f1/items/i2'), { title: 'my note' }));
});

test('folders: DENY a member promoting their own permission to edit', async () => {
  await seedFolder('view');
  const db = as.otherStudent().firestore();
  await assertFails(updateDoc(doc(db, 'folders/f1/members/student_2'), { permission: 'edit' }));
});

test('folders: DENY a member removing the owner from the folder', async () => {
  await seedFolder('edit');
  const db = as.otherStudent().firestore();
  await assertFails(deleteDoc(doc(db, 'folders/f1/members/student_1')));
});

// ═════════════ 6. tutor review queue — the human-in-the-loop gate ═════════

test('reviewQueue: a tutor may read the queue', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'reviewQueue/q1'), { courseId: 'cs201', status: 'pending' });
  });
  await assertSucceeds(getDoc(doc(as.tutor().firestore(), 'reviewQueue/q1')));
});

test('reviewQueue: DENY a student reading AI content awaiting review', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'reviewQueue/q1'), { courseId: 'cs201', status: 'pending' });
  });
  await assertFails(getDoc(doc(as.student().firestore(), 'reviewQueue/q1')));
});

test('reviewQueue: DENY a student writing the queue', async () => {
  const db = as.student().firestore();
  await assertFails(setDoc(doc(db, 'reviewQueue/q2'), { courseId: 'cs201', status: 'approved' }));
});

// ══════════════ 7. deny-by-default, across the board ══════════════════

test('auditLog: DENY every client write, even by an admin (append-only via Cloud Functions)', async () => {
  const admin = as.admin().firestore();
  await assertFails(setDoc(doc(admin, 'auditLog/e1'), { action: 'tamper' }));
});

test('auditLog: DENY rewriting an existing entry, even as an admin', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'auditLog/e1'), { action: 'role-change', actor: 'admin_1' });
  });
  const admin = as.admin().firestore();
  await assertFails(updateDoc(doc(admin, 'auditLog/e1'), { action: 'nothing-happened' }));
});

test('deny-by-default: DENY reading an unmatched collection', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'somethingNeverMatched/x1'), { secret: true });
  });
  await assertFails(getDoc(doc(as.student().firestore(), 'somethingNeverMatched/x1')));
});

test('deny-by-default: DENY an unauthenticated client reading anything', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'materials/m1'), {
      ownerUid: 'student_1', title: 'Lecture 4', visibility: 'course', textHash: 'sha256:abc',
    });
  });
  const db = as.anonymous().firestore();
  await assertFails(getDoc(doc(db, 'materials/m1')));
  await assertFails(getDoc(doc(db, 'users/student_1')));
});

