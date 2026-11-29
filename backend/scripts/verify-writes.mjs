#!/usr/bin/env node
//
// verify-writes.mjs - read what the APP actually wrote to Firestore, without the app.
//
// WHY THIS EXISTS
// ---------------
// "It worked on the screen" is not evidence. A Firestore write can look successful in the UI and
// never reach the server, because the SDK QUEUES writes while it has no route to the backend -
// which is exactly what the app's "You're offline. Changes will sync when you're back." banner is
// telling you. This script is the server's answer: it reads `materials` and `users` with Admin
// credentials and prints what is really stored.
//
// It is READ-ONLY. It never writes, updates or deletes anything.
//
// USAGE
//   cd backend
//   GOOGLE_APPLICATION_CREDENTIALS="$HOME/.studyforge/serviceAccountKey.json" \
//     node scripts/verify-writes.mjs
//
// EXIT
//   0 = read succeeded (emptiness is still reported, and is a real answer)
//   1 = the read itself failed
//
// Needs firebase-admin 14's modular API: the subpath imports below are why this lives inside
// backend/ rather than /tmp - package `exports` are resolved by package name, not by path.

import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const keyPath =
  process.env.GOOGLE_APPLICATION_CREDENTIALS ?? `${process.env.HOME}/.studyforge/serviceAccountKey.json`;

const app = initializeApp({
  credential: cert(keyPath),
  projectId: process.env.GCLOUD_PROJECT ?? 'studyforge-it8108',
});
const db = getFirestore(app);

const stamp = (value) => {
  if (value?.toDate) return value.toDate().toISOString();
  return value === undefined ? '(missing)' : String(value);
};

try {
  const materials = await db.collection('materials').get();
  console.log(`materials documents: ${materials.size}`);
  if (materials.size === 0) {
    console.log('  (none - a local import that has not synced yet looks exactly like this)');
  }
  materials.forEach((doc) => {
    const d = doc.data();
    console.log('  ---');
    console.log(`  id             : ${doc.id}`);
    console.log(`  title          : ${d.title}`);
    console.log(`  ownerUid       : ${d.ownerUid}`);
    console.log(`  sourceType     : ${d.sourceType}`);
    console.log(`  textHash       : ${(d.textHash ?? '').slice(0, 16)}…`);
    console.log(`  extractedChars : ${d.extractedChars}`);
    console.log(`  text length    : ${(d.text ?? '').length}`);
    console.log(`  storagePath    : ${d.storagePath ?? '(none)'}`);
    console.log(`  visibility     : ${d.visibility}`);
    console.log(`  createdAt      : ${stamp(d.createdAt)}`);
  });

  const users = await db.collection('users').get();
  console.log(`\nusers documents: ${users.size}`);
  users.forEach((doc) => {
    const d = doc.data();
    console.log('  ---');
    console.log(`  uid                : ${doc.id}`);
    console.log(`  displayName        : ${d.displayName ?? '(missing)'}`);
    console.log(`  role / plan        : ${d.role ?? '(missing)'} / ${d.plan ?? '(missing)'}`);
    console.log(`  learningStyle      : ${d.learningStyle ?? '(missing)'}`);
    console.log(`  weeklyStudyGoalHrs : ${d.weeklyStudyGoalHours ?? '(missing)'}`);
    console.log(`  targetGrade        : ${d.targetGrade ?? '(missing)'}`);
    console.log(`  university / major : ${d.university ?? '-'} / ${d.major ?? '-'}`);
    console.log(`  updatedAt          : ${stamp(d.updatedAt)}`);
  });

  process.exit(0);
} catch (error) {
  console.error('FAILED to read Firestore:', error.message);
  process.exit(1);
}
