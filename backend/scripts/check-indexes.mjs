#!/usr/bin/env node
/**
 * check-indexes.mjs - run each store's real query against Firestore and report whether it works.
 *
 * WHY THIS EXISTS
 *   A composite index that is declared in `firestore.indexes.json` but never DEPLOYED is invisible to
 *   every test: the suite has no Firebase, the rules tests build their own queries, and the app swallows
 *   the failure into a friendly message (`study-plan-store-failed`). On 3 Dec 2026 that is exactly what
 *   happened: two queries were failing with "The query requires an index" while the file looked correct.
 *
 *   This runs the same queries the stores run, with Admin credentials, so the answer is about the
 *   DEPLOYMENT rather than the repository. It reuses `ownerUid` / `uid` values found in the data, so it
 *   needs no arguments and no signed-in user.
 *
 * USAGE
 *   cd backend && node scripts/check-indexes.mjs
 *   GOOGLE_APPLICATION_CREDENTIALS="$HOME/.studyforge/serviceAccountKey.json" node scripts/check-indexes.mjs
 *
 * EXIT
 *   0 = every query answered   1 = at least one query needs an index   2 = could not authenticate
 */

import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const keyPath =
  process.env.GOOGLE_APPLICATION_CREDENTIALS ?? `${process.env.HOME}/.studyforge/serviceAccountKey.json`;

initializeApp({ credential: cert(keyPath) });
const db = getFirestore();

/** The first value of a field found in a collection, so the queries use a real id. */
async function firstValue(collection, field) {
  const snap = await db.collection(collection).limit(25).get();
  for (const doc of snap.docs) {
    const value = doc.data()[field];
    if (typeof value === 'string' && value) return value;
    if (Array.isArray(value) && value.length) return value[0];
  }
  return null;
}

async function main() {
  const ownerUid = await firstValue('materials', 'ownerUid');
  const memberUid = (await firstValue('folders', 'memberUids')) ?? ownerUid;
  const uid = ownerUid ?? (await firstValue('users', 'uid'));

  if (!ownerUid) {
    console.log('No materials yet, so there is no ownerUid to query with. Sign in and import one first.');
    process.exit(2);
  }

  // Each entry mirrors one store's query. The comment names the store.
  const checks = [
    ['materials     FirestoreMaterialStore.all', () =>
      db.collection('materials').where('ownerUid', '==', ownerUid).orderBy('createdAt', 'desc').limit(100).get()],
    ['summaries     FirestoreSummaryStore.all', () =>
      db.collection('summaries').where('ownerUid', '==', ownerUid).orderBy('createdAt', 'desc').limit(100).get()],
    ['decks         FirestoreDeckStore.all', () =>
      db.collection('decks').where('ownerUid', '==', ownerUid).orderBy('updatedAt', 'desc').limit(50).get()],
    ['quizzes       FirestoreQuizStore.all', () =>
      db.collection('quizzes').where('ownerUid', '==', ownerUid).orderBy('createdAt', 'desc').limit(50).get()],
    ['quizAttempts  FirestoreQuizStore.loadedAttempts', () =>
      db.collection('quizAttempts').where('quizId', '==', 'probe').where('uid', '==', uid)
        .orderBy('createdAt', 'desc').limit(20).get()],
    ['studyPlans    FirestoreStudyPlanStore.all', () =>
      db.collection('studyPlans').where('ownerUid', '==', ownerUid).orderBy('updatedAt', 'desc').limit(20).get()],
    ['folders       FirestoreFolderStore.all', () =>
      db.collection('folders').where('memberUids', 'array-contains', memberUid)
        .orderBy('updatedAt', 'desc').limit(50).get()],
    ['groups        FirestoreGroupStore.all', () =>
      db.collection('groups').where('memberUids', 'array-contains', memberUid)
        .orderBy('updatedAt', 'desc').limit(50).get()],
    ['notifications FirestoreNotificationStore.all', () =>
      db.collection('notifications').where('uid', '==', uid).orderBy('createdAt', 'desc').limit(100).get()],
    ['notifications FirestoreNotificationStore.markAllRead', () =>
      db.collection('notifications').where('uid', '==', uid).where('isRead', '==', false).get()],
  ];

  let failures = 0;
  for (const [label, run] of checks) {
    try {
      const snap = await run();
      console.log(`PASS  ${label}  (${snap.size} docs)`);
    } catch (error) {
      failures += 1;
      const message = String(error.message ?? error);
      const building = message.includes('currently building');
      const missing = !building && (message.includes('requires an index') || error.code === 9);
      const label2 = building ? 'BUILD' : missing ? 'INDEX' : 'FAIL ';
      console.log(`${label2} ${label}`);
      console.log(`      ${message.split('\n')[0].slice(0, 160)}`);
      if (building) {
        console.log('      no action: Firestore is building it, which takes a few minutes on a new index');
      } else if (missing) {
        console.log('      fix: cd backend && npx firebase deploy --only firestore:indexes');
      }
    }
  }

  console.log(`\n${checks.length - failures}/${checks.length} queries answered`);
  process.exit(failures ? 1 : 0);
}

main().catch((error) => {
  console.error('FAILED to run the checks:', error.message);
  process.exit(2);
});
