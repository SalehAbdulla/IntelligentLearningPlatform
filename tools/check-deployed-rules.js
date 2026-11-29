#!/usr/bin/env node
/**
 * check-deployed-rules.js - compare the LIVE Firestore rules with the ones in this repo.
 *
 * WHY THIS EXISTS
 *   On 29 Nov 2026 the deployed ruleset was last updated on 30 September. In those two months
 *   `backend/firestore.rules` gained `learningStyle`, `weeklyStudyGoalHours` and `targetGrade` in
 *   the profile allowlist - and the app shipped all three. The result was that the profile wizard
 *   could not be completed against the real project: every step after the first came back
 *   PERMISSION_DENIED, which the app surfaces as "Something went wrong on our side / quote
 *   reference profile-write-denied". Nothing in CI caught it, because the rules TESTS run against
 *   the emulator and the emulator was never stale.
 *
 * WHAT IT DOES
 *   Reads the active ruleset through the Firebase Rules API and compares it, whitespace-insensitively,
 *   with backend/firestore.rules. Prints the deployed release time and the first differing lines.
 *
 * USAGE (run from the repo root or backend/)
 *   node tools/check-deployed-rules.js            # compare, exit 1 on drift
 *   node tools/check-deployed-rules.js --write    # also save the live ruleset to /tmp for a diff
 *
 * REQUIRES
 *   A service-account key at ~/.studyforge/serviceAccountKey.json (the same one the demo seeder
 *   uses), and `google-auth-library` from backend/node_modules. The script is READ-ONLY: it never
 *   deploys anything. Deploying stays a deliberate, human action after `npm test` in backend/.
 */
const path = require('path');
const fs = require('fs');

const ROOT = path.resolve(__dirname, '..');
const PROJECT = 'studyforge-it8108';
const LOCAL = path.join(ROOT, 'backend/firestore.rules');
const KEY = `${process.env.HOME}/.studyforge/serviceAccountKey.json`;

// `google-auth-library` is resolved from backend/node_modules, so the tool works when run from
// anywhere in the repo without installing anything at the root.
const { GoogleAuth } = require(path.join(ROOT, 'backend/node_modules/google-auth-library'));

const squash = (text) => text.replace(/\r\n/g, '\n').replace(/[ \t]+$/gm, '').trim();

(async () => {
  if (!fs.existsSync(KEY)) {
    console.error(`skip: no service-account key at ${KEY}`);
    process.exit(2);
  }

  const auth = new GoogleAuth({
    keyFile: KEY,
    scopes: ['https://www.googleapis.com/auth/cloud-platform'],
  });
  const token = (await (await auth.getClient()).getAccessToken()).token;
  const headers = { Authorization: `Bearer ${token}` };

  const releases = await fetch(
    `https://firebaserules.googleapis.com/v1/projects/${PROJECT}/releases`,
    { headers }
  ).then((r) => r.json());

  const release = (releases.releases || []).find((r) =>
    (r.name || '').includes('cloud.firestore')
  );
  if (!release) {
    console.error('FAIL: no cloud.firestore release found for this project');
    process.exit(1);
  }

  const ruleset = await fetch(`https://firebaserules.googleapis.com/v1/${release.rulesetName}`, {
    headers,
  }).then((r) => r.json());
  const live = (ruleset.source?.files || []).map((f) => f.content).join('\n');

  if (process.argv.includes('--write')) {
    fs.writeFileSync('/tmp/deployed-firestore.rules', live);
    console.log('live ruleset written to /tmp/deployed-firestore.rules');
  }

  console.log(`check-deployed-rules.js - ${PROJECT}`);
  console.log(`  deployed  : ${release.updateTime}`);
  console.log(`  local file: backend/firestore.rules`);

  const local = fs.readFileSync(LOCAL, 'utf8');
  if (squash(live) === squash(local)) {
    console.log('\nVERDICT: deployed rules match the repo');
    process.exit(0);
  }

  const liveLines = squash(live).split('\n');
  const localLines = squash(local).split('\n');
  const first = liveLines.findIndex((line, i) => line !== localLines[i]);

  console.log(`\nVERDICT: DRIFT - deployed and repo rules differ at line ${first + 1}`);
  console.log(`  deployed: ${(liveLines[first] || '(end of file)').trim()}`);
  console.log(`  repo    : ${(localLines[first] || '(end of file)').trim()}`);
  console.log('\nA stale deployment denies writes the app legitimately makes, and the failure looks');
  console.log('like an app bug. Fix: `cd backend && npm test && firebase deploy --only firestore:rules`.');
  process.exit(1);
})();
