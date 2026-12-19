#!/usr/bin/env node
//
// seed-demo-accounts.mjs — create the four demo accounts, each with its role.
//
// WHY THIS EXISTS
// ---------------
// docs/01 P7-19 and P10-02 ask for four demo accounts (student, tutor, group
// member, admin) and docs/08 demo3 makes seeding them M1's evidence. The APP
// cannot create them: `firestore.rules` accepts only `role == 'student'` on
// create, pins it with `keeps('role')` on update, and the role model reads the
// role off the ID token as a CUSTOM CLAIM (docs/05 §2.1, docs/09 Q13). So the
// role has to be granted out of band, by something holding Admin credentials.
//
// `onUserCreate` (backend/functions/src/index.ts) would do it automatically, but
// the functions are NOT deployed — there is no Blaze plan — so this script is the
// "out of band" path docs/09 Q13 records, made repeatable.
//
// WHY THE ROLE MATTERS MORE THAN THE ACCOUNT
// ------------------------------------------
// `CustomClaims.swift` resolves `AppRole(rawValue: claims["role"]) ?? .student`.
// An account created in the Firebase console gets NO claims, so it is always a
// student — which means the tutor studio (F11) and the admin area (F12) are
// unreachable without this script. That is the whole reason it exists.
//
// WHAT IT NEEDS
// -------------
// A service-account key. Only the project owner can generate one:
//
//   Firebase console -> Project settings -> Service accounts
//     -> Generate new private key
//
// Save it OUTSIDE the repository, or as `backend/serviceAccountKey.json`. Both
// that name and `*firebase-adminsdk*.json` are in .gitignore deliberately: the
// file grants full admin access to the project.
//
//   export GOOGLE_APPLICATION_CREDENTIALS=/absolute/path/to/key.json
//   npm run seed:accounts
//
// The demo password defaults to "changeme" and can be overridden with SF_DEMO_PASSWORD.
// The default is published on purpose — see the note beside it — so a demo needs no
// lookup. The SERVICE-ACCOUNT KEY is the real credential here, and it is never committed:
// it is read from the path above, and nothing writes it anywhere.
//
// IDEMPOTENT: re-running updates the claims of accounts that already exist and
// leaves their password alone, so it is safe to run again after a claim change.
// To also RESET their password — an account whose password has drifted from the
// demo default, or one that `auth:import` left unreachable — add `--force-password`
// (documented in full below, beside the flag). Without it a password that no longer
// matches `DemoAccounts.password` in the app is NOT repaired by a re-run, and the
// switcher then fails with "couldn't find an account with those details".

import { readFileSync, existsSync } from 'node:fs';
import { resolve } from 'node:path';
import { initializeApp, cert } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { createHash } from 'node:crypto';

// ── the four accounts docs/08 demo3 asks for ───────────────────────────────────
//
// THE FOUR COVER ALL THREE SUBSCRIPTION TIERS, deliberately: free, plus and pro. The
// paywall sells three plans and `PlanCompareView` compares all three, so an account list
// that only ever showed free and pro would leave the middle tier undemonstrated — which is
// exactly what the first version of this file did. `DeveloperAccountSwitcherTests` now
// asserts the coverage so it cannot silently regress.
//
// `groupIds` is on the STUDENT, not a separate role: `UserSession.swift` is explicit that
// "Study Group Member" is deliberately not a role, it is a capability layered on top of
// `student` and expressed through `groupIds` — one human, one account, many contexts.
// `g_1042` is the group the seeded preview session uses, so the demo's group space is the
// one this account lands in.
const ACCOUNTS = [
  {
    label: 'Student',
    email: 'student@studyforge.test',
    // The owner's own name, matching `UserSession.preview`: B05 is drawn greeting "Saleh"
    // and B06 heads with "Saleh Abdulla". `DemoAccounts.swift` describes this same list and
    // must agree with it, account for account.
    displayName: 'Saleh Abdulla',
    // FREE: 15 cloud AI generations/day, 20 materials, 1 group space — the tier the
    // paywall upsells FROM, so the golden-path demo should start here.
    claims: { role: 'student', plan: 'free', groupIds: [] },
    why: 'the golden path — sign in, upload, summarise, generate cards, review',
  },
  {
    label: 'Tutor',
    email: 'tutor@studyforge.test',
    displayName: 'Dr Ali Hassan',
    // D36 (docs/09): a tutor is an approved provider, not a customer — no plan chip, no
    // paywall. `free` is the claim a provisioned tutor carries; nothing in the studio reads it.
    claims: { role: 'tutor', plan: 'free', groupIds: [] },
    why: 'the tutor studio (F11) — course list, roster, review queue, gradebook',
  },
  {
    label: 'Group member',
    email: 'group@studyforge.test',
    displayName: 'Omar Noor',
    // PLUS: 100 generations/day, 200 materials, 5 group spaces. The middle tier belongs
    // here rather than on the student, because this is the account that owns group spaces
    // and 5 is what PLUS buys over FREE's 1.
    claims: { role: 'student', plan: 'plus', groupIds: ['g_1042'] },
    why: 'a student who is also in a study group — the collaboration surfaces',
  },
  {
    label: 'Admin',
    email: 'admin@studyforge.test',
    displayName: 'StudyForge Admin',
    // D36: an admin has no plan — the claim is `free`, and Profile shows no plan chip.
    claims: { role: 'admin', plan: 'free', groupIds: [] },
    why: 'the admin area (F12) — moderation, taxonomy, users, broadcasts',
  },
];

const die = (message) => {
  console.error(`\n✗ ${message}\n`);
  process.exit(1);
};
const ok = (message) => console.log(`✓ ${message}`);

// ── credentials ───────────────────────────────────────────────────────────────
function loadCredential() {
  const flagIndex = process.argv.indexOf('--key');
  const path = flagIndex !== -1
    ? process.argv[flagIndex + 1]
    : process.env.GOOGLE_APPLICATION_CREDENTIALS;

  if (!path) {
    die(
      'no service-account key given.\n' +
      '    Generate one: Firebase console -> Project settings -> Service accounts\n' +
      '                  -> Generate new private key\n' +
      '    Then either:\n' +
      '      export GOOGLE_APPLICATION_CREDENTIALS=/absolute/path/to/key.json\n' +
      '      npm run seed:accounts\n' +
      '    or:\n' +
      '      npm run seed:accounts -- --key /absolute/path/to/key.json\n' +
      '\n' +
      '    Keep the key OUTSIDE the repository. `serviceAccountKey.json` and\n' +
      '    `*firebase-adminsdk*.json` are gitignored, but the file grants full\n' +
      '    admin access to the project, so treat it as a credential.'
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

// The demo password. `changeme` by default, because the whole point of these accounts is
// that a demo can be run without looking a password up.
//
// THE TRADE-OFF, STATED PLAINLY: this repository is public, so `changeme` is a PUBLISHED
// credential. That is acceptable for these four accounts and nothing else — they hold no
// real data, they use reserved `.test` addresses, and docs/09 R4 already treats the free
// tier as burnable. It would not be acceptable for an account holding anything real, which
// is why the script prints the warning below rather than staying quiet.
const DEFAULT_DEMO_PASSWORD = 'changeme';

const usingDefaultPassword = !process.env.SF_DEMO_PASSWORD;
const password = process.env.SF_DEMO_PASSWORD ?? DEFAULT_DEMO_PASSWORD;

// `--force-password` sets the password on accounts that already exist, instead of leaving
// it alone. It exists because there is one case where leaving it alone is wrong: an account
// that exists but cannot sign in. `auth:import` with no hash algorithm sets the claims and
// CLEARS the password, so an account created that way is unreachable — and without this flag
// the seeder cannot repair it.
const forcePassword = process.argv.includes('--force-password');

if (password.length < 8) {
  die('the demo password must be at least 8 characters — Firebase Auth rejects shorter ones.');
}

// ── run ───────────────────────────────────────────────────────────────────────
const { credential, projectId } = loadCredential();
initializeApp({ credential, projectId });

const auth = getAuth();
// ── library content ──────────────────────────────────────────────────────────
//
// WHY THIS EXISTS
// ---------------
// The seed used to create accounts and nothing else, so every demo account opened onto an EMPTY
// library. That reads as a broken screen rather than an empty one, and it made the tutor look
// specifically at fault — a tutor has no reason to have materials of another user's, and none
// of their own.
//
// These documents must match `MaterialFirestoreMapper.document(for:ownerUid:)` exactly, including
// the NUMERIC timestamps: the app decodes `createdAt` as seconds, so a `FieldValue.serverTimestamp()`
// here would decode as a type mismatch and be dropped.
const SAMPLE_MATERIALS = [
  {
    title: 'Lecture 3 — Normalisation',
    sourceType: 'pdf',
    text: 'A relation is in third normal form when it is in second normal form and every non-prime '
      + 'attribute depends only on the candidate keys. Decompose until each determinant is a key.',
    pageCount: 24,
    // One cloud copy, so the badge and the Download action have something to act on in a demo.
    storagePath: 'studyforge/seed/normalisation.pdf',
    tags: ['databases', 'week3'],
  },
  {
    title: 'Whiteboard — join algorithms',
    sourceType: 'image',
    text: 'Nested loop, hash join, sort-merge. Hash join is the default when the smaller side fits in '
      + 'memory; sort-merge wins when both inputs are already ordered.',
    pageCount: 1,
    // Deliberately on-device only: half the point of the badge is that it can be absent.
    tags: ['databases'],
  },
  {
    title: 'Pasted notes — exam checklist',
    sourceType: 'text',
    text: 'Normalisation, relational algebra, indexes, transactions, isolation levels. Revise the '
      + 'isolation anomalies first: they are the ones that get marked wrong.',
    tags: ['revision'],
  },
];

/** Writes the sample library for one account, using Admin credentials (rules are bypassed). */
async function seedMaterials(user) {
  const now = Math.floor(Date.now() / 1000);

  for (const sample of SAMPLE_MATERIALS) {
    const document = {
      ownerUid: user.uid,
      byUid: user.uid,
      title: sample.title,
      sourceType: sample.sourceType,
      extractedChars: sample.text.length,
      // The app computes SHA-256 of the text; the rules require the field to exist. Recomputing it
      // here in Node keeps the seeded document honest rather than a placeholder that would never
      // match a real hash.
      textHash: createHash('sha256').update(sample.text, 'utf8').digest('hex'),
      tags: sample.tags ?? [],
      visibility: 'private',
      createdAt: now,
      updatedAt: now,
      text: sample.text,
      textStoredLocallyOnly: false,
    };

    if (sample.storagePath) document.storagePath = sample.storagePath;
    if (sample.pageCount) document.pageCount = sample.pageCount;

    // Deterministic id, so re-running the seed updates these instead of duplicating them.
    const id = `seed-${user.uid}-${sample.title.toLowerCase().replace(/[^a-z0-9]+/g, '-')}`;
    await getFirestore().collection('materials').doc(id).set(document, { merge: true });
  }
}

const results = [];

for (const account of ACCOUNTS) {
  let user;
  let created = false;

  try {
    user = await auth.getUserByEmail(account.email);
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
  }

  if (user) {
    // The password is deliberately NOT reset on a re-run by default: rotating it would
    // invalidate a password already written on the demo run sheet. `--force-password` is the
    // opt-in for the one case where leaving it alone is wrong — see the note beside the flag.
    const update = { displayName: account.displayName };
    if (forcePassword) update.password = password;
    await auth.updateUser(user.uid, update);
  } else {
    user = await auth.createUser({
      email: account.email,
      password,
      displayName: account.displayName,
      // `onUserCreate` would have done this. It is not deployed, so it is done
      // here — and doing it HERE rather than in the app is the point: the client
      // must never be able to choose its own role (docs/09 Q13).
      emailVerified: true,
    });
    created = true;
  }

  await auth.setCustomUserClaims(user.uid, account.claims);

  // The `users/{uid}` document. `onUserCreate` would have written it and is not deployed, and
  // `firestore.rules` only lets a client CREATE a document whose role is `student` - so an admin or
  // tutor document can only come from Admin credentials, exactly like the custom claim above.
  //
  // WHY THIS WAS MISSING MATTERS: on 29 Nov 2026 signing in as admin@studyforge.test, which had an
  // account and a claim but no document, put the admin into the STUDENT profile wizard, because
  // "no document" and "no profile yet" are the same answer to the gate. Seeded accounts now start
  // complete.
  const profile = {
    displayName: account.displayName,
    email: account.email.toLowerCase(),
    role: account.claims.role,
    plan: account.claims.plan ?? 'free',
  };
  if (created) profile.createdAt = FieldValue.serverTimestamp();
  await getFirestore().collection('users').doc(user.uid).set(profile, { merge: true });

  await seedMaterials(user);

  results.push({ ...account, uid: user.uid, created });
}

// ── report ────────────────────────────────────────────────────────────────────
console.log(`\nProject: ${projectId}\n`);
console.log('  Account        Role     Plan   Group ids        Email');
console.log('  ─────────────  ───────  ─────  ───────────────  ─────────────────────────');
for (const row of results) {
  const groups = row.claims.groupIds.length ? row.claims.groupIds.join(', ') : '—';
  console.log(
    `  ${row.label.padEnd(13)}  ${row.claims.role.padEnd(7)}  ${row.claims.plan.padEnd(5)}  ` +
    `${groups.padEnd(15)}  ${row.email}`
  );
}

console.log('');
for (const row of results) {
  ok(`${row.label}: ${row.created ? 'created' : 'already existed, claims updated'}  (${row.why})`);
}

if (usingDefaultPassword) {
  console.log(
    `  ! These accounts use the DEFAULT demo password "${DEFAULT_DEMO_PASSWORD}".\n` +
    '    It is published in this repository on purpose, so a demo needs no lookup —\n' +
    '    and that means anyone can sign in as them. Never put real data in these\n' +
    '    accounts. Set SF_DEMO_PASSWORD to use a different one.\n'
  );
}
console.log('Sign in on the device and confirm each account lands on the right home screen.\n');
console.log(
  'NOTE: a claim change only reaches the app on a fresh ID token. If a role change does\n' +
  'not show up, sign out and in again.\n'
);
