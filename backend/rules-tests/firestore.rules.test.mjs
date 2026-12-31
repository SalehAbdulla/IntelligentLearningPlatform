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
  doc, getDoc, setDoc, updateDoc, deleteDoc, collection, addDoc, getDocs,
  query, where,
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
  otherAdmin:   () => env.authenticatedContext('admin_2',   { role: 'admin',   plan: 'pro' }),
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

// `onUserCreate` is not deployed (needs Blaze), so a student who signed up normally carries NO
// `role` claim. `request.auth.token.role` on a token without it is an evaluation ERROR, and an
// error inside the `||` in `allow read` is a DENY — which denied a student's OWN materials and
// made their whole Library empty while tutors (claim set out of band) still worked. The helper
// uses `.get('role', '')`, so the claim-less account falls back to least privilege: a student.
test('materials: a claim-less student (no role claim) may read their own material', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'materials/m1'), {
      ownerUid: 'claimless_1', title: 'Lecture 4', visibility: 'private', textHash: 'sha256:abc',
    });
  });
  const db = env.authenticatedContext('claimless_1').firestore();
  await assertSucceeds(getDoc(doc(db, 'materials/m1')));
  await assertSucceeds(
    getDocs(query(collection(db, 'materials'), where('ownerUid', '==', 'claimless_1'))),
  );
});

test('materials: a claim-less student is still DENIED another student private material', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'materials/m1'), {
      ownerUid: 'student_1', title: 'Lecture 4', visibility: 'private', textHash: 'sha256:abc',
    });
  });
  const db = env.authenticatedContext('claimless_1').firestore();
  await assertFails(getDoc(doc(db, 'materials/m1')));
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

// ═════════════ 6. F16 group moderation — assigned-admin enforcement ════════

async function seedAssignedGroup() {
  await seed(async (db) => {
    await setDoc(doc(db, 'groups/g1'), {
      ownerUid: 'student_1',
      name: 'Revision',
      moderatorUid: 'admin_1',
    });
    await setDoc(doc(db, 'groups/g1/members/admin_1'), {
      role: 'moderator',
      displayName: 'Amina',
      isSystemAdmin: true,
      memberId: 'admin_1',
    });
    await setDoc(doc(db, 'groups/g1/members/student_1'), {
      role: 'member',
      displayName: 'Sara',
    });
    await setDoc(doc(db, 'groups/g1/members/student_2'), {
      role: 'member',
      displayName: 'Omar',
    });
    await setDoc(doc(db, 'groups/g1/messages/m1'), {
      uid: 'student_2',
      senderName: 'Omar',
      text: 'Original body',
    });
  });
}

function validAction(kind = 'hide', reason = 'spam', note = null, moderatorUid = 'admin_1') {
  return {
    kind,
    messageId: 'm1',
    moderatorUid,
    reason,
    note,
    at: 3100000,
  };
}

test('F16: assigned moderator MAY create hide/delete/pin/flag records', async () => {
  await seedAssignedGroup();
  const db = as.admin().firestore();

  await assertSucceeds(setDoc(doc(db, 'groups/g1/moderation/hide'), validAction('hide')));
  await assertSucceeds(setDoc(doc(db, 'groups/g1/moderation/delete'), validAction('delete', 'unsafe')));
  await assertSucceeds(setDoc(doc(db, 'groups/g1/moderation/pin'), validAction('pin', 'offTopic')));
  await assertSucceeds(setDoc(doc(db, 'groups/g1/moderation/flag'), validAction('flag')));
});

test('F16: an unassigned admin MAY NOT create moderation records', async () => {
  await seedAssignedGroup();
  const db = as.otherAdmin().firestore();
  await assertFails(setDoc(
    doc(db, 'groups/g1/moderation/unassigned'),
    validAction('hide', 'spam', null, 'admin_2'),
  ));
});

test('F16: a student MAY NOT create moderation records', async () => {
  await seedAssignedGroup();
  const db = as.student().firestore();
  await assertFails(setDoc(doc(db, 'groups/g1/moderation/student'), validAction()));
});

test('F16: invalid action kind, reason, and moderator UID are denied', async () => {
  await seedAssignedGroup();
  const db = as.admin().firestore();

  await assertFails(setDoc(doc(db, 'groups/g1/moderation/bad-kind'), { ...validAction(), kind: 'ban' }));
  await assertFails(setDoc(doc(db, 'groups/g1/moderation/bad-reason'), { ...validAction(), reason: 'vulgar' }));
  await assertFails(setDoc(doc(db, 'groups/g1/moderation/bad-uid'), { ...validAction(), moderatorUid: 'admin_2' }));
});

test('F16: moderation accepts IDs from the current local-only group chat', async () => {
  await seedAssignedGroup();
  const db = as.admin().firestore();
  await assertSucceeds(setDoc(
    doc(db, 'groups/g1/moderation/local-message'),
    { ...validAction(), messageId: 'local-only-message-id' },
  ));
});

test('F16: other requires a non-empty note', async () => {
  await seedAssignedGroup();
  const db = as.admin().firestore();

  await assertFails(setDoc(
    doc(db, 'groups/g1/moderation/other-empty'),
    validAction('hide', 'other', ''),
  ));
  await assertSucceeds(setDoc(
    doc(db, 'groups/g1/moderation/other-note'),
    validAction('hide', 'other', 'Policy-specific reason'),
  ));
});

test('F16: moderation history is append-only', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'groups/g1'), { ownerUid: 'student_1', moderatorUid: 'admin_1' });
    await setDoc(doc(db, 'groups/g1/members/admin_1'), { role: 'moderator', isSystemAdmin: true, memberId: 'admin_1', displayName: 'Amina' });
    await setDoc(doc(db, 'groups/g1/messages/m1'), { uid: 'student_2', text: 'Body' });
    await setDoc(doc(db, 'groups/g1/moderation/a1'), validAction());
  });

  const db = as.admin().firestore();
  await assertFails(updateDoc(doc(db, 'groups/g1/moderation/a1'), { kind: 'delete' }));
  await assertFails(deleteDoc(doc(db, 'groups/g1/moderation/a1')));
});

test('F16: assigned moderator assignment cannot be changed or demoted', async () => {
  await seedAssignedGroup();

  const assigned = as.admin().firestore();
  await assertFails(updateDoc(doc(assigned, 'groups/g1/members/admin_1'), { role: 'member' }));
  await assertFails(deleteDoc(doc(assigned, 'groups/g1/members/admin_1')));
  await assertFails(updateDoc(doc(assigned, 'groups/g1'), { moderatorUid: 'admin_2' }));
});

test('F16: only the parent-assigned admin may become the moderator', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'groups/g1'), { ownerUid: 'student_1', moderatorUid: 'admin_1' });
  });

  await assertSucceeds(setDoc(doc(as.admin().firestore(), 'groups/g1/members/admin_1'), {
    role: 'moderator',
    displayName: 'Amina',
    isSystemAdmin: true,
    memberId: 'admin_1',
  }));

  await assertFails(setDoc(doc(as.otherAdmin().firestore(), 'groups/g1/members/admin_2'), {
    role: 'moderator',
    displayName: 'Other',
    isSystemAdmin: true,
    memberId: 'admin_2',
  }));
});

test('F16: owner may assign ordinary members and a student cannot assign themselves', async () => {
  await seed(async (db) => {
    await setDoc(doc(db, 'groups/g1'), { ownerUid: 'student_1', moderatorUid: 'admin_1' });
  });

  await assertSucceeds(setDoc(doc(as.student().firestore(), 'groups/g1/members/student_2'), {
    role: 'member',
    displayName: 'Omar',
  }));

  await assertFails(setDoc(doc(as.otherStudent().firestore(), 'groups/g1/members/student_2'), {
    role: 'member',
    displayName: 'Omar',
  }));
});

test('F16: ordinary member may edit text but may not touch moderation fields or delete', async () => {
  await seedAssignedGroup();

  const own = as.otherStudent().firestore();
  await assertSucceeds(updateDoc(doc(own, 'groups/g1/messages/m1'), { text: 'Edited body' }));
  await assertFails(updateDoc(doc(own, 'groups/g1/messages/m1'), { deletedAt: 1234 }));
  await assertFails(deleteDoc(doc(own, 'groups/g1/messages/m1')));
});

test('F16: admins cannot directly edit or delete group messages', async () => {
  await seedAssignedGroup();
  const db = as.admin().firestore();

  await assertFails(updateDoc(doc(db, 'groups/g1/messages/m1'), { text: 'Admin bypass' }));
  await assertFails(deleteDoc(doc(db, 'groups/g1/messages/m1')));
});

// ═════════════ 7. tutor review queue — the human-in-the-loop gate ═════════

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

// ══════════════ 8. deny-by-default, across the board ══════════════════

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

