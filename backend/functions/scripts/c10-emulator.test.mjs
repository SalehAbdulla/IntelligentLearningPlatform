import assert from 'node:assert/strict';
import test from 'node:test';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';

const project = 'demo-studyforge';
assert.equal(process.env.GCLOUD_PROJECT, project);
assert.match(process.env.FIRESTORE_EMULATOR_HOST ?? '', /^127\.0\.0\.1:\d+$/);
const { setAIQuotaLimit, reserveAIQuota } = await import('../lib/index.js');
const db = getFirestore();
const admin = { uid: 'quota-test-admin', token: { role: 'admin' } };
const student = { uid: 'quota-test-student', token: { role: 'student' } };
const second = { uid: 'quota-test-second', token: { role: 'student' } };
const quota = (data, auth = admin) => setAIQuotaLimit.run({ auth, data });
const reserve = (auth, id) => reserveAIQuota.run({
  auth, data: { operationId: 'quota-test-' + id, requestFingerprint: 'a'.repeat(64) },
});
const change = (scope, target, limit) => ({ scope, target, limit, reason: 'Emulator regression' });

test('C-10 callable authorization, plan and user policy, atomic audit, and preserved usage', async () => {
  const plan = db.doc('aiConfig/quotaPlanLimits');
  const override = db.doc('aiQuotaOverrides/' + student.uid);
  const audits = db.collection('auditLog');
  const policy = change('plan', 'plus', 1);
  assert.equal((await audits.get()).size, 0);
  await assert.rejects(setAIQuotaLimit.run({ data: policy }), { code: 'unauthenticated' });
  await assert.rejects(quota(policy, student), { code: 'permission-denied' });
  await assert.rejects(quota(change('plan', 'plus', -1)), { code: 'invalid-argument' });
  assert.equal((await audits.get()).size, 0);
  assert.equal((await plan.get()).exists, false);

  for (const account of [student, second]) {
    await db.doc('subscriptions/' + account.uid).set({
      plan: 'plus', status: 'active', periodEnd: Timestamp.fromMillis(Date.now() + 86_400_000),
    });
  }

  await quota(policy);
  assert.equal((await plan.get()).get('plus'), 1);
  const firstAudit = (await audits.get()).docs[0].data();
  assert.equal(firstAudit.actor, admin.uid);
  assert.equal(firstAudit.previousLimit, null);
  assert.equal(firstAudit.limit, 1);
  assert.equal(firstAudit.reason, policy.reason);
  assert.ok(firstAudit.at instanceof Timestamp);

  const first = await reserve(student, 'first');
  assert.equal(first.outcome, 'granted');
  assert.notEqual((await reserve(student, 'over-plan')).outcome, 'granted');
  assert.equal((await reserve(second, 'second-account')).outcome, 'granted');

  await quota(change('user', student.uid, 2));
  assert.equal((await override.get()).get('limit'), 2);
  assert.equal((await reserve(student, 'overridden')).used, 2);
  assert.notEqual((await reserve(second, 'other-account')).outcome, 'granted');

  const usage = db.doc('aiUsage/' + student.uid + '/days/' + first.dayKey);
  const before = (await usage.get()).data();
  await quota(change('user', student.uid, null));
  assert.equal((await override.get()).exists, false);
  assert.notEqual((await reserve(student, 'after-removal')).outcome, 'granted');
  assert.deepEqual((await usage.get()).data(), before);

  const records = (await audits.get()).docs.map((doc) => doc.data());
  assert.equal(records.length, 3);
  assert.ok(records.some((row) => row.target === student.uid && row.previousLimit === 2 && row.limit === null));
});
