/**
 * StudyForge — F06 study-plan security-rules tests
 *
 * Run:  npx firebase emulators:exec --only firestore --project demo-studyforge \
 *         "node --test rules-tests/studyPlans.rules.test.mjs"
 *
 * WHY THIS FILE EXISTS: the general suite never touched `studyPlans`, so FD-16/FD-17 — the revision
 * compare-and-set and the atomic parent+sessions save — had no executable evidence. Negative-first,
 * like the main suite: the rule that matters is the one that denies.
 */

import { test, before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc, deleteDoc, writeBatch } from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const RULES = readFileSync(join(here, '..', 'firestore.rules'), 'utf8');

let env;
const plan = (revision, ownerUid = 'alice') => ({ ownerUid, revision, subjects: ['Maths'], weeklyHours: 6 });

before(async () => {
  // OWN PROJECT NAMESPACE. The general suite uses `demo-studyforge`; sharing it made the two files'
  // fixtures collide when they ran in one emulator (the combined run exited 1 while each file passed
  // alone). The emulator accepts any project id, so a distinct namespace is the whole fix — no change
  // to the other suite, no test reordering.
  env = await initializeTestEnvironment({
    projectId: 'demo-studyforge-f06',
    firestore: { rules: RULES },
  });
});

after(async () => {
  if (env) await env.cleanup();
});

// ISOLATION: every test starts from an empty database. Without this the seeded `p1` from an earlier
// test turns a CREATE into an UPDATE and the revision assertions test the wrong rule.
beforeEach(async () => {
  await env.clearFirestore();
});

/** Seeds a plan (and optional session) with rules bypassed, so a test starts from real state. */
async function seed({ revision = 1, ownerUid = 'alice', sessionId = null } = {}) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'studyPlans', 'p1'), plan(revision, ownerUid));
    if (sessionId) {
      await setDoc(doc(ctx.firestore(), 'studyPlans', 'p1', 'sessions', sessionId), { subject: 'Maths' });
    }
  });
}

// ───────────────────────── UID isolation & authentication ─────────────────────────

test('studyPlans: the owner may create their own plan at revision 1', async () => {
  const db = env.authenticatedContext('alice').firestore();
  await assertSucceeds(setDoc(doc(db, 'studyPlans', 'p1'), plan(1)));
});

test('studyPlans: DENY a student creating a plan owned by another UID', async () => {
  const db = env.authenticatedContext('alice').firestore();
  await assertFails(setDoc(doc(db, 'studyPlans', 'p1'), plan(1, 'bob')));
});

test('studyPlans: DENY a create that pre-seeds a later revision', async () => {
  const db = env.authenticatedContext('alice').firestore();
  await assertFails(setDoc(doc(db, 'studyPlans', 'p1'), plan(7)));
});

test('studyPlans: the owner may read their own plan', async () => {
  await seed();
  const db = env.authenticatedContext('alice').firestore();
  await assertSucceeds(getDoc(doc(db, 'studyPlans', 'p1')));
});

test('studyPlans: DENY another student reading the plan', async () => {
  await seed();
  const db = env.authenticatedContext('bob').firestore();
  await assertFails(getDoc(doc(db, 'studyPlans', 'p1')));
});

test('studyPlans: DENY an unauthenticated client reading and writing', async () => {
  await seed();
  const db = env.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(db, 'studyPlans', 'p1')));
  await assertFails(updateDoc(doc(db, 'studyPlans', 'p1'), { revision: 2 }));
});

test('studyPlans: DENY another student updating the plan', async () => {
  await seed();
  const db = env.authenticatedContext('bob').firestore();
  await assertFails(updateDoc(doc(db, 'studyPlans', 'p1'), { revision: 2 }));
});

// ───────────────────────────── revision conflicts ─────────────────────────────

test('studyPlans: the owner may update with stored + 1 (compare-and-set)', async () => {
  await seed({ revision: 3 });
  const db = env.authenticatedContext('alice').firestore();
  await assertSucceeds(updateDoc(doc(db, 'studyPlans', 'p1'), { revision: 4 }));
});

test('studyPlans: DENY a stale revision — two devices that both read 3 cannot both write 4', async () => {
  await seed({ revision: 4 }); // a second device already committed 4
  const db = env.authenticatedContext('alice').firestore();
  await assertFails(updateDoc(doc(db, 'studyPlans', 'p1'), { revision: 4 }));
  await assertFails(updateDoc(doc(db, 'studyPlans', 'p1'), { revision: 2 }));
});

test('studyPlans: DENY re-pointing ownerUid at another account', async () => {
  await seed();
  const db = env.authenticatedContext('alice').firestore();
  await assertFails(updateDoc(doc(db, 'studyPlans', 'p1'), { revision: 2, ownerUid: 'bob' }));
});

test('studyPlans: a blind duplicate create at revision 1 fails instead of overwriting', async () => {
  const db = env.authenticatedContext('alice').firestore();
  await assertSucceeds(setDoc(doc(db, 'studyPlans', 'p1'), plan(1)));
  // A retried create is an UPDATE to Firestore, so it must bump to 2 — which is what the store's
  // duplicate-write guard depends on.
  await assertFails(setDoc(doc(db, 'studyPlans', 'p1'), plan(1)));
});

// ─────────────────────── atomic save, archive & history ───────────────────────

test('sessions: the owner may write a session in the SAME batch as its parent (FD-16)', async () => {
  await seed({ revision: 1 });
  const db = env.authenticatedContext('alice').firestore();
  const batch = writeBatch(db);
  batch.update(doc(db, 'studyPlans', 'p1'), { revision: 2 });
  batch.set(doc(db, 'studyPlans', 'p1', 'sessions', 's1'), { subject: 'Maths' });
  await assertSucceeds(batch.commit());
});

test('sessions: DENY another student reading or writing a session they do not own', async () => {
  await seed({ sessionId: 's1' });
  const db = env.authenticatedContext('bob').firestore();
  await assertFails(setDoc(doc(db, 'studyPlans', 'p1', 'sessions', 's2'), { subject: 'Maths' }));
  await assertFails(getDoc(doc(db, 'studyPlans', 'p1', 'sessions', 's1')));
});

test('sessions: DENY a session write beneath a parent deleted in the same batch (orphan prevention)', async () => {
  await seed({ sessionId: 's1' });
  const db = env.authenticatedContext('alice').firestore();
  const batch = writeBatch(db);
  batch.delete(doc(db, 'studyPlans', 'p1'));
  batch.set(doc(db, 'studyPlans', 'p1', 'sessions', 's2'), { subject: 'Maths' });
  await assertFails(batch.commit());
});

test('archive/delete: the owner deletes plan + sessions ATOMICALLY', async () => {
  await seed({ sessionId: 's1' });
  const db = env.authenticatedContext('alice').firestore();
  const batch = writeBatch(db);
  batch.delete(doc(db, 'studyPlans', 'p1', 'sessions', 's1'));
  batch.delete(doc(db, 'studyPlans', 'p1'));
  await assertSucceeds(batch.commit());

  await env.withSecurityRulesDisabled(async (ctx) => {
    const gone = await getDoc(doc(ctx.firestore(), 'studyPlans', 'p1'));
    assert.equal(gone.exists(), false);
  });
});

test('archive/delete: DENY another student deleting the plan or its sessions', async () => {
  await seed({ sessionId: 's1' });
  const db = env.authenticatedContext('bob').firestore();
  await assertFails(deleteDoc(doc(db, 'studyPlans', 'p1', 'sessions', 's1')));
  await assertFails(deleteDoc(doc(db, 'studyPlans', 'p1')));
});
