/**
 * aiQuota.test.ts — the reservation state machine, proven without Firebase.
 *
 * Same runner and same reason as `payments.test.ts`: Node's own `node:test`, no dependencies, and no
 * emulator. Every case here is a pure function call, so the RULES can be verified even though the
 * database and the provider cannot be reached from a unit test.
 *
 * WHAT THESE TESTS DO **NOT** PROVE
 * ---------------------------------
 * They do not prove Firestore security, transaction isolation, or exactly-once provider execution.
 * Those depend on the deployed callable and on where the provider call physically happens. A green
 * run here means the DECISIONS are right; it says nothing about the wiring.
 *
 * Run with: `cd backend/functions && npm test`
 */

import assert from 'node:assert/strict';
import test from 'node:test';

import {
  AI_PLAN_LIMITS,
  MAX_OPERATION_RECORDS,
  RESERVATION_TTL_MS,
  dayKey,
  decideReservation,
  decideSettlement,
  entitlementIsLive,
  expireAbandoned,
  limitForPlan,
  needsCompaction,
  previousDayKey,
  requestFingerprint,
  sanitise,
  type OperationMap,
} from './aiQuota.js';

const NOW = Date.UTC(2026, 11, 9, 9, 0, 0); // 2026-12-09T09:00:00Z
const DAY = '2026-12-09';

function fingerprint() {
  return requestFingerprint({ task: 'summarize', materialId: 'm1', length: 'short' });
}

function reserve(overrides: Partial<Parameters<typeof decideReservation>[0]> = {}) {
  return decideReservation({
    operations: {},
    count: 0,
    limit: AI_PLAN_LIMITS.free,
    operationId: 'operation_1',
    requestFingerprint: fingerprint(),
    dayKey: DAY,
    now: NOW,
    ...overrides,
  });
}

// ───────────────────────── day and plan rules ─────────────────────────

test('the day key is Bahrain-local, not UTC', () => {
  // 22:30 UTC on 1 March is 01:30 on 2 March in Bahrain.
  const utcEvening = new Date(Date.UTC(2026, 2, 1, 22, 30));
  assert.equal(dayKey(utcEvening), '2026-03-02');
  assert.equal(previousDayKey('2026-03-02'), '2026-03-01');
});

test('the approved ceilings are unchanged', () => {
  assert.equal(limitForPlan('free'), 15);
  assert.equal(limitForPlan('plus'), 100);
  assert.equal(limitForPlan('pro'), Number.MAX_SAFE_INTEGER);
  // An unknown or missing plan is Free, never something invented.
  assert.equal(limitForPlan('platinum'), 15);
  assert.equal(limitForPlan(undefined), 15);
});

test('a live entitlement is active, or cancelled inside its paid period', () => {
  assert.equal(entitlementIsLive('active', null, NOW), false);
  assert.equal(entitlementIsLive('cancelled', NOW + 86_400_000, NOW), true);
  assert.equal(entitlementIsLive('cancelled', NOW - 1, NOW), false);
  assert.equal(entitlementIsLive('expired', NOW + 86_400_000, NOW), false);
  assert.equal(entitlementIsLive('none', null, NOW), false);
});

// ───────────────────────── duplicate execution ─────────────────────────

test('a new operation is granted one unit and one fencing attempt', () => {
  const decision = reserve();
  assert.equal(decision.outcome, 'granted');
  assert.equal(decision.used, 1);
  assert.equal(decision.attempt, 1, 'the first grant is attempt 1');
});

test('a repeated operation id must not authorise a second execution', () => {
  const first = reserve();
  const second = reserve({ operations: first.operations, count: first.used });

  assert.equal(second.outcome, 'deniedInFlight');
  assert.equal(second.attempt, 0, 'no fencing token is handed out for a refusal');
  assert.equal(second.used, 1, 'and no second unit is taken');
});

test('a consumed operation is never retryable, so an id cannot buy a second generation', () => {
  const first = reserve();
  const settled = decideSettlement({
    operations: first.operations,
    count: first.used,
    operationId: 'operation_1',
    attempt: first.attempt,
    settlement: 'consumed',
    now: NOW + 1_000,
  });
  assert.equal(settled.outcome, 'consumed');

  const retry = reserve({ operations: settled.operations, count: settled.used, now: NOW + 2_000 });
  assert.equal(retry.outcome, 'deniedAlreadyConsumed');
});

// ───────────────────────── request binding ─────────────────────────

test('the same id with a different request is refused outright', () => {
  const first = reserve();
  const other = requestFingerprint({ task: 'makeQuiz', materialId: 'm1', count: 40 });

  const attempt = reserve({ operations: first.operations, count: first.used, requestFingerprint: other });
  assert.equal(attempt.outcome, 'deniedPayloadMismatch');
});

test('the fingerprint ignores key order but not values', () => {
  const a = requestFingerprint({ task: 'summarize', materialId: 'm1' });
  const b = requestFingerprint({ materialId: 'm1', task: 'summarize' });
  const c = requestFingerprint({ materialId: 'm2', task: 'summarize' });

  assert.equal(a, b, 'canonical JSON makes key order irrelevant');
  assert.notEqual(a, c);
});


// ───────────────────────── expiry, takeover and fencing ─────────────────────────

test('a pending operation inside the TTL refuses a retry', () => {
  const first = reserve();
  const retry = reserve({
    operations: first.operations,
    count: first.used,
    now: NOW + RESERVATION_TTL_MS - 1,
  });
  assert.equal(retry.outcome, 'deniedInFlight');
});

test('abandoned work remains ambiguous and cannot be redispatched', () => {
  const first = reserve();
  const retry = reserve({
    operations: first.operations,
    count: first.used,
    now: NOW + RESERVATION_TTL_MS + 1,
  });
  assert.equal(retry.outcome, 'deniedAmbiguous');
  assert.equal(retry.used, 1);
  assert.equal(retry.attempt, 0);
});

test('settlement requires the exact attempt, even after the pending TTL', () => {
  const first = reserve();
  const input = {
    operations: first.operations,
    count: first.used,
    operationId: 'operation_1',
    settlement: 'consumed' as const,
    now: NOW + RESERVATION_TTL_MS + 1,
  };
  assert.equal(decideSettlement({ ...input, attempt: 2 }).outcome, 'ignoredStaleAttempt');
  assert.equal(decideSettlement({ ...input, attempt: 1 }).outcome, 'consumed');
});

// ───────────────────────── settlement never refunds ─────────────────────────

test('a client-reported release does not refund the unit', () => {
  const first = reserve();
  const released = decideSettlement({
    operations: first.operations,
    count: first.used,
    operationId: 'operation_1',
    attempt: first.attempt,
    settlement: 'released',
    now: NOW + 1_000,
  });

  assert.equal(released.outcome, 'released');
  assert.equal(released.used, 1, 'the count is unchanged: a client cannot refund consumed usage');
});

test('settling twice is a no-op, so a retried settlement cannot move state twice', () => {
  const first = reserve();
  const once = decideSettlement({
    operations: first.operations,
    count: first.used,
    operationId: 'operation_1',
    attempt: first.attempt,
    settlement: 'consumed',
    now: NOW + 1_000,
  });
  const twice = decideSettlement({
    operations: once.operations,
    count: once.used,
    operationId: 'operation_1',
    attempt: first.attempt,
    settlement: 'released',
    now: NOW + 2_000,
  });

  assert.equal(twice.outcome, 'ignoredTerminal');
  assert.equal(twice.changed, false);
});

test('a released operation may be retried under a new fence', () => {
  const first = reserve();
  const released = decideSettlement({
    operations: first.operations,
    count: first.used,
    operationId: 'operation_1',
    attempt: first.attempt,
    settlement: 'released',
    now: NOW + 1_000,
  });

  const retry = reserve({
    operations: released.operations,
    count: released.used,
    now: NOW + 2_000,
  });

  assert.equal(retry.outcome, 'granted');
  assert.equal(retry.attempt, 2);
  assert.equal(retry.used, 1, 'the retry reuses the unit it already paid for');
});


// ───────────────────────── exhaustion, concurrency and capacity ─────────────────────────

test('an allowance of one cannot authorise a second new operation', () => {
  const first = reserve({ count: 14, limit: 15 });
  assert.equal(first.outcome, 'granted');
  assert.equal(first.used, 15);

  const second = reserve({
    operations: first.operations,
    count: first.used,
    limit: 15,
    operationId: 'operation_2',
  });
  assert.equal(second.outcome, 'deniedExhausted');
});

test('two claimants of one remaining unit produce exactly one grant', () => {
  // The Firestore transaction serialises these; this models the SEQUENCE it guarantees, so the
  // second caller observes the first caller's record and count.
  const winner = reserve({ count: 14, limit: 15, operationId: 'operation_a' });
  const loser = reserve({
    operations: winner.operations,
    count: winner.used,
    limit: 15,
    operationId: 'operation_b',
  });

  assert.equal(winner.outcome, 'granted');
  assert.equal(loser.outcome, 'deniedExhausted');
  assert.equal(winner.used, 15);
  assert.equal(loser.used, 15, 'the refusal reports the real count');
});

test('Pro is bounded only by the capacity guard, never by a plan limit', () => {
  const decision = reserve({ count: 500_000, limit: AI_PLAN_LIMITS.pro });
  assert.equal(decision.outcome, 'granted');
});

// ───────────────────────── safe storage bounding ─────────────────────────

test('malformed history and counters fail closed', () => {
  const first = reserve();
  assert.throws(() => reserve({ count: -1 }));
  assert.throws(() => reserve({ count: 1.5 }));
  assert.throws(() => reserve({ operations: first.operations, count: 0 }));
  assert.throws(() => sanitise({ ...first.operations, operation_bad: { s: 'consumed' } }));
  assert.equal(sanitise(first.operations).operation_1?.s, 'pending');
});

test('a consumed operation still refuses AFTER a sanitise pass', () => {
  const first = reserve();
  const settled = decideSettlement({
    operations: first.operations,
    count: first.used,
    operationId: 'operation_1',
    attempt: first.attempt,
    settlement: 'consumed',
    now: NOW + 1_000,
  });

  const cleaned = sanitise(settled.operations);
  const retry = reserve({ operations: cleaned, count: settled.used, now: NOW + 5_000 });

  assert.equal(retry.outcome, 'deniedAlreadyConsumed', 'bounded storage must not reopen history');
});

test('reaching the capacity bound FAILS CLOSED instead of forgetting operations', () => {
  const operations: OperationMap = {};
  for (let i = 0; i < 5; i += 1) {
    operations[`operation_${i}`] = { s: 'consumed', t: NOW, a: 1, f: fingerprint() };
  }

  assert.equal(needsCompaction(operations, 5), true);

  const decision = reserve({ operations, count: 5, capacity: 5, operationId: 'operation_new' });
  assert.equal(decision.outcome, 'deniedCapacity');
  assert.equal(decision.used, 5, 'nothing is spent and nothing is forgotten');
});

test('expiring an abandoned operation does not drop it', () => {
  const first = reserve();
  const expired = expireAbandoned(first.operations, NOW + RESERVATION_TTL_MS + 1);

  assert.ok(expired.operation_1, 'the record is still there, so the fencing history is intact');
  assert.equal(expired.operation_1.s, 'expired');
  assert.equal(expired.operation_1.a, 1, 'and its attempt is remembered');
});

// ───────────────────────── the global capacity constant ─────────────────────────

test('the storage bound is a capacity guard and is generous enough to be invisible', () => {
  assert.ok(MAX_OPERATION_RECORDS >= AI_PLAN_LIMITS.plus,
    'a Plus account must never reach the storage bound within one day of real use');
});


test('a settlement for an unknown operation is ignored', () => {
  const decision = decideSettlement({
    operations: {},
    count: 3,
    operationId: 'operation_missing',
    attempt: 1,
    settlement: 'consumed',
    now: NOW,
  });
  assert.equal(decision.outcome, 'ignoredUnknown');
  assert.equal(decision.used, 3);
});
