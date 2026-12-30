/**
 * StudyForge — Cloud Functions
 *
 * STATUS: all functions are IMPLEMENTED and typecheck. Tap's createCharge and tapWebhook are
 * ported from a working Tap integration (the `beyond` project), so the endpoints, the charge
 * payload, the status set and the X-Tap-Signature HMAC verification match a real deployment.
 * onUserCreate grants the default role and plan as custom claims at sign-up. rollupDailyMetrics
 * rolls the activity log into the dashboard's read-optimised documents. NONE of it is deployed:
 * that needs the Blaze plan plus a budget alert and spend cap (docs/04 §5), Identity Platform
 * enabled for the blocking function, and the Tap secret keys (docs/09 Q2/Q3).
 *
 * WHY THIS SURFACE IS DELIBERATELY TINY
 * -------------------------------------
 * Cloud Functions are the only component that can produce an unbudgeted bill,
 * because the Blaze plan is tied to a billing account. Everything that can run
 * on-device does (docs/04 §4). The server-owned exceptions live here:
 *
 *   1. createCharge       : the Tap SECRET key must never ship inside the app
 *   2. tapWebhook         : entitlement is granted by the gateway, never by a
 *                           client that merely claims success
 *   3. refundCharge       : refunds require an admin-only server decision
 *   4. rollupDailyMetrics : roll-ups must not become billable client writes
 *   5. onUserCreate       : the role claim must be server-owned, never client-chosen
 *   6. createStudyGroupWithModerator : group moderator assignment must be server-owned
 *
 * Anything else belongs in the app.
 */

import { setGlobalOptions } from 'firebase-functions/v2';
import { onCall, onRequest, HttpsError } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { beforeUserCreated } from 'firebase-functions/v2/identity';
import { defineSecret } from 'firebase-functions/params';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore, FieldValue, Timestamp, type DocumentSnapshot } from 'firebase-admin/firestore';
import { getAuth } from 'firebase-admin/auth';
import {
  PLANS,
  TAP_CURRENCY,
  TAP_STATUS,
  canRefund,
  filsToBhd,
  isLiveChargeStatus,
  periodEnd,
  resolveAmount,
  revokedSubscription,
  vatPortionOf,
  verifyTapSignature,
} from './payments.js';
import {
  eligibleModerators,
  isEligibleModerator,
  normalizeGroupSubject,
  resolveModeratorAssignment,
  stableGroupId,
} from '../moderator-policy.mjs';

initializeApp();

// Keep the blast radius small: one region, few instances, bounded concurrency.
setGlobalOptions({ region: 'us-central1', maxInstances: 3 });

const db = getFirestore();

/** Secrets live only in the function environment — never in the app bundle. */
const TAP_SECRET_KEY = defineSecret('TAP_SECRET_KEY');
const TAP_WEBHOOK_SECRET = defineSecret('TAP_WEBHOOK_SECRET');
/** Optional merchant id (TAP_MERCHANT_ID); Tap uses it to attribute the charge. */
const TAP_MERCHANT_ID = defineSecret('TAP_MERCHANT_ID');

// DEPLOY PREREQUISITES (not code, do not forget them): this surface cannot deploy itself. It needs
// the Blaze plan with a budget alert and spend cap (docs/04 §5), Identity Platform enabled for the
// onUserCreate blocking function, the Tap secret keys (docs/09 Q2/Q3), and the Functions SDK linked
// in the app. Until then the app runs on the local payment simulator and out-of-band roles.

// ═════════════ 0. onUserCreate, the server owns the role claim ═════════════

/**
 * The role and plan every new account starts with.
 *
 * Tutor and admin are NOT here: granting them is a deliberate, audited admin action (docs/09 Q13),
 * never something a sign-up can request.
 */
const DEFAULT_CLAIMS = { role: 'student', plan: 'free' } as const;

/**
 * Grants every new account its default role and plan as CUSTOM CLAIMS at creation.
 *
 * WHY CLAIMS AND NOT A FIELD: the role model reads `role` off the ID token (docs/05 §2.1), which is
 * exactly what makes the client unable to choose its own role. Setting the claim at CREATION rather
 * than a moment later means it is present on the very first token, so there is no window in which a
 * fresh sign-up has no role.
 *
 * WHY A BLOCKING FUNCTION: it runs inside the sign-up call, so the claim exists before Auth ever
 * returns a token. It requires Identity Platform (GCIP) to be enabled on the project.
 */
export const onUserCreate = beforeUserCreated(async () => ({
  customClaims: DEFAULT_CLAIMS,
}));

/** Plan catalogue. Mirrors docs/04 §6. Prices are VAT-inclusive, in BHD fils. */
// The price table, the VAT rate, the status vocabulary and the payment RULES live in
// `payments.ts`, which has no Firebase in it — so `npm test` proves them with no project, no
// credentials and no network. This file keeps only what has to talk to the outside world.
/** Tap REST base. The trailing slash on create matters (ported from the `beyond` integration). */
const TAP_API = 'https://api.tap.company/v2/charges';
/** Tap's refund endpoint. Same trailing-slash rule as charges, same `beyond` port. */
const TAP_REFUNDS_API = 'https://api.tap.company/v2/refunds';
/** Tap hosted payment page: the student pays on Tap's page, then Tap redirects back. */
const TAP_SOURCE_ALL = 'src_all';
/** Where Tap sends the student back. Set TAP_REDIRECT_URL in the function env. */
const TAP_RETURN_URL = process.env.TAP_REDIRECT_URL ?? 'https://studyforge.app/payment/return';
/** Where Tap posts async status updates (this webhook). Set TAP_WEBHOOK_URL in the env. */
const TAP_WEBHOOK_URL = process.env.TAP_WEBHOOK_URL ?? '';

// ═════════════ 1. createCharge — keeps the secret key server-side ═════════════

/**
 * Creates a Tap charge and returns the redirect URL for the client to present.
 *
 * SECURITY: the client sends only a plan id and a term — never an amount. The
 * amount is resolved HERE from PLANS, so a tampered price in the app is ignored
 * because the server recomputes what is actually owed.
 */
export const createCharge = onCall(
  { secrets: [TAP_SECRET_KEY, TAP_MERCHANT_ID] },
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) {
      throw new HttpsError('unauthenticated', 'Sign in before upgrading.');
    }

    const { planId, term } = (request.data ?? {}) as {
      planId?: string;
      term?: 'monthly' | 'annual';
    };

    if (!planId || !PLANS[planId]) {
      throw new HttpsError('invalid-argument', 'Unknown plan.');
    }
    if (term !== 'monthly' && term !== 'annual') {
      throw new HttpsError('invalid-argument', 'Unknown billing term.');
    }

    // The price is resolved from the SERVER's own table — the client sends a plan id and a term
    // and nothing else, so a tampered price in the app is ignored because it is never read. The
    // guard makes a plan with no price for this term fail loudly instead of charging zero.
    const amount = resolveAmount(planId, term);
    if (amount === undefined) {
      throw new HttpsError('invalid-argument', 'That plan has no price for that term.');
    }

    // IDEMPOTENCY, ENFORCED HERE RATHER THAN ASSERTED.
    //
    // This used to be a comment and nothing else: the key was only SENT to Tap as a reference, and
    // no code ever checked it. So *"a retried tap must not produce a second charge"* was a claim the
    // implementation did not keep — and a double-tap is the easiest way to take a student's money
    // twice, which is the one failure a payment flow cannot survive. The check is now ours, and it
    // costs one indexed read.
    const idempotencyKey =
      `${uid}:${planId}:${term}:${new Date().toISOString().slice(0, 10)}`;

    const existing = await db
      .collection('payments')
      .where('idempotencyKey', '==', idempotencyKey)
      .limit(1)
      .get();

    const prior = existing.docs[0];
    const priorStatus = prior ? String(prior.get('status') ?? '') : '';

    // Only a charge that is still LIVE blocks a new one. A DECLINED or FAILED attempt has to stay
    // retryable, or a student whose card was refused once could never pay at all — which is why
    // this is a status check rather than merely "a row exists".
    if (prior && isLiveChargeStatus(priorStatus)) {
      return {
        tapChargeId: String(prior.get('tapChargeId') ?? prior.id),
        redirectURL: (prior.get('redirectURL') as string | null) ?? null,
        status: priorStatus,
        // Tells the caller this is the SAME charge, so a UI that wants to say so can. The app's
        // `ChargeTicket` ignores unknown fields, so this is additive rather than a breaking change.
        reused: true,
      };
    }

    // POST to Tap. The amount is resolved HERE from PLANS, so a tampered price in the app is
    // ignored. Ported from the working `beyond` Tap integration (goSell hosted page): Tap wants
    // BHD as a decimal with three places, not fils.
    const tapBody = {
      amount: filsToBhd(amount),
      currency: TAP_CURRENCY,
      customer_initiated: true,
      threeDSecure: true,
      save_card: false,
      description: `StudyForge ${planId} (${term})`,
      metadata: { uid, planId, term, idempotencyKey },
      reference: { order: idempotencyKey, transaction: uid },
      merchant: TAP_MERCHANT_ID.value() ? { id: TAP_MERCHANT_ID.value() } : undefined,
      customer: request.auth?.token?.email
        ? { email: String(request.auth.token.email) }
        : undefined,
      source: { id: TAP_SOURCE_ALL },
      post: TAP_WEBHOOK_URL ? { url: TAP_WEBHOOK_URL } : undefined,
      redirect: { url: TAP_RETURN_URL },
    };

    const tapResponse = await fetch(`${TAP_API}/`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${TAP_SECRET_KEY.value()}`,
        'Content-Type': 'application/json',
        Accept: 'application/json',
      },
      body: JSON.stringify(tapBody),
    });
    const charge = (await tapResponse.json()) as {
      id?: string;
      status?: string;
      redirect?: { url?: string };
      transaction?: { url?: string };
      errors?: unknown;
    };
    if (!tapResponse.ok || charge.errors) {
      throw new HttpsError('internal', `Tap charge failed (HTTP ${tapResponse.status}).`);
    }

    // Record the attempt, keyed by the Tap charge id, so the webhook can match it and a later
    // restore can read the outcome.
    await db.collection('payments').doc(String(charge.id)).set(
      {
        uid,
        plan: planId,
        term,
        amountFils: amount,
        currency: TAP_CURRENCY,
        status: charge.status ?? TAP_STATUS.initiated,
        tapChargeId: charge.id,
        idempotencyKey,
        redirectURL: charge.redirect?.url ?? charge.transaction?.url ?? null,
        createdAt: FieldValue.serverTimestamp(),
      },
      { merge: true },
    );

    return {
      tapChargeId: charge.id,
      redirectURL: charge.redirect?.url ?? charge.transaction?.url ?? null,
      status: charge.status ?? null,
    };
  },
);

// ═════════════ 2. tapWebhook — the single source of truth ═════════════

/**
 * Receives Tap's payment notification and grants the entitlement.
 *
 * SECURITY: the client is never trusted. An in-app "success" callback changes
 * nothing — this webhook is the only writer of `subscriptions/{uid}` and the only
 * place the `plan` custom claim is set. The signature is verified first, then the
 * amount and currency are re-checked against PLANS so a tampered notification
 * cannot buy a Pro plan for one fils.
 */
export const tapWebhook = onRequest(
  { secrets: [TAP_SECRET_KEY, TAP_WEBHOOK_SECRET], cors: false },
  async (req, res) => {
    if (req.method !== 'POST') {
      res.status(405).send('Method not allowed');
      return;
    }

    // 1. Verify the X-Tap-Signature HMAC-SHA256 over the RAW body. Fail closed: no valid
    //    signature, no entitlement, ever.
    const raw = req.rawBody?.toString('utf8') ?? '';
    const signature = req.get('X-Tap-Signature') ?? undefined;
    if (!verifyTapSignature(raw, signature, TAP_WEBHOOK_SECRET.value())) {
      res.status(401).send('Invalid signature');
      return;
    }

    // 2. Parse and read the charge.
    let payload: {
      id?: string;
      status?: string;
      amount?: number;
      currency?: string;
      metadata?: { uid?: string; planId?: string; term?: string };
    };
    try {
      payload = JSON.parse(raw);
    } catch {
      res.status(400).send('Malformed JSON');
      return;
    }

    const chargeId = String(payload.id ?? '');
    if (!chargeId) {
      res.status(400).send('Missing charge id');
      return;
    }

    // 3. Only a CAPTURED charge grants an entitlement. Anything else is acknowledged and ignored
    //    (Tap retries are cheap; we answer inside the 2-second window).
    if (payload.status !== TAP_STATUS.captured) {
      res.status(200).send('ignored');
      return;
    }

    const meta = payload.metadata ?? {};
    const uid = meta.uid;
    const planId = meta.planId;
    const term = meta.term === 'annual' ? 'annual' : 'monthly';
    if (!uid || !planId || !PLANS[planId]) {
      res.status(400).send('Missing order metadata');
      return;
    }

    // 4. RE-RESOLVE the amount from PLANS and reject a payload that disagrees, so a tampered
    //    notification cannot buy Pro for one fils.
    const expectedFils = PLANS[planId]![term];
    if (Number(payload.amount) !== filsToBhd(expectedFils) || payload.currency !== TAP_CURRENCY) {
      res.status(409).send('Amount mismatch');
      return;
    }

    // 5. Idempotent write, keyed on the charge id, then mirror the plan into a custom claim.
    const now = new Date();
    const end = periodEnd(term, now);

    await db.runTransaction(async (tx) => {
      const payRef = db.collection('payments').doc(chargeId);
      const snap = await tx.get(payRef);
      if (snap.exists && snap.get('status') === TAP_STATUS.captured) return; // already granted

      tx.set(
        payRef,
        {
          uid,
          plan: planId,
          term,
          amountFils: expectedFils,
          // The VAT portion inside the total, so the app's receipt adds up. `vatPortionOf` is the
          // same arithmetic the app's receipt uses, and it is tested against a wrong-inclusive
          // formula that would otherwise overstate the tax by 10%.
          vatFils: vatPortionOf(expectedFils),
          currency: TAP_CURRENCY,
          status: TAP_STATUS.captured,
          tapChargeId: chargeId,
          paidAt: now,
        },
        { merge: true },
      );
      tx.set(
        db.collection('subscriptions').doc(uid),
        {
          plan: planId,
          status: 'active',
          periodStart: now,
          periodEnd: end,
          tapChargeId: chargeId,
          autoRenews: true,
          updatedAt: now,
        },
        { merge: true },
      );
      tx.set(db.collection('auditLog').doc(), {
        actor: 'tap-webhook',
        action: 'entitlement.granted',
        uid,
        plan: planId,
        tapChargeId: chargeId,
        at: now,
      });
    });

    await getAuth().setCustomUserClaims(uid, { plan: planId });

    // 6. 200 only after the writes commit, so Tap retries on a failure.
    res.status(200).send('ok');
  },
);

// ═════════════ 3. refundCharge — the other half of F13 ═════════════

/**
 * Refunds a captured charge and takes the entitlement back with it.
 *
 * WHY THIS EXISTS AT ALL: docs/02 §F13 lists *"refund path"* among the flow's edge cases, and the
 * feature's whole claim is that the server owns the entitlement. A payment system that can take
 * money and never give it back is not half a feature, it is an asymmetry — and the money and the
 * access have to move together or neither should move.
 *
 * ADMIN ONLY, and that is a product decision rather than a limitation: a refund is money leaving
 * the business, so it is never self-serve. The role is read from the CUSTOM CLAIM, which the client
 * cannot set (docs/05 §2.1) — the same rule the webhook relies on.
 *
 * PORTED FROM THE `beyond` INTEGRATION for the endpoint and the body shape
 * (`POST /v2/refunds/` with `charge_id`), exactly as the charge endpoint was.
 */
export const refundCharge = onCall(
  { secrets: [TAP_SECRET_KEY] },
  async (request) => {
    if (request.auth?.token?.role !== 'admin') {
      throw new HttpsError('permission-denied', 'Only an admin can refund a charge.');
    }

    const { tapChargeId, reason } = (request.data ?? {}) as {
      tapChargeId?: string;
      reason?: string;
    };
    if (!tapChargeId) {
      throw new HttpsError('invalid-argument', 'Which charge should be refunded?');
    }

    const payRef = db.collection('payments').doc(tapChargeId);
    const snap = await payRef.get();
    if (!snap.exists) {
      throw new HttpsError('not-found', 'No such charge.');
    }
    // Only a CAPTURED charge has money to return — `canRefund` owns that rule and the tests pin
    // it. Refunding an INITIATED one would race the webhook, and the student could end up
    // entitled AND refunded.
    if (!canRefund(String(snap.get('status') ?? ''))) {
      throw new HttpsError('failed-precondition', 'Only a captured charge can be refunded.');
    }
    const uid = String(snap.get('uid') ?? '');
    if (!uid) {
      throw new HttpsError('failed-precondition', 'The charge has no owner to unentitle.');
    }

    // FULL REFUND, and deliberately no `amount`.
    //
    // Tap's CHARGE api takes BHD as a decimal with three places — `filsToBhd` exists for exactly
    // that — while a refund amount is documented as a minor-unit integer. Guessing between the two
    // is how a refund silently becomes 1000x or 1/1000x: a wrong number that looks plausible.
    // Omitting the field returns exactly what was taken, so the ambiguity cannot bite. A PARTIAL
    // refund needs those units confirmed against Tap's documentation first, and is recorded as
    // follow-on work rather than guessed here.
    const response = await fetch(`${TAP_REFUNDS_API}/`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${TAP_SECRET_KEY.value()}`,
        'Content-Type': 'application/json',
        Accept: 'application/json',
      },
      body: JSON.stringify({
        charge_id: tapChargeId,
        currency: TAP_CURRENCY,
        reason: reason ?? 'requested_by_admin',
        metadata: { uid, refundedBy: request.auth.uid },
      }),
    });

    const refund = (await response.json()) as {
      id?: string;
      status?: string;
      errors?: unknown;
    };
    if (!response.ok || refund.errors) {
      throw new HttpsError('internal', `Tap refund failed (HTTP ${response.status}).`);
    }

    // Revoke in ONE transaction, and only if the payment is still captured — so a second call
    // cannot revoke twice, and the money and the access move together or not at all.
    const now = new Date();
    await db.runTransaction(async (tx) => {
      const fresh = await tx.get(payRef);
      if (fresh.get('status') === TAP_STATUS.refunded) return;

      tx.set(
        payRef,
        {
          // Lowercase, because the app's decoder matches that literal — see TAP_STATUS.refunded.
          status: TAP_STATUS.refunded,
          tapRefundId: refund.id ?? null,
          refundedAt: now,
          refundReason: reason ?? null,
        },
        { merge: true },
      );

      // Back to free, and EXPIRED rather than CANCELLED — `revokedSubscription` owns that decision
      // and `payments.test.ts` pins it, `periodEnd` included: leaving the old end in place would
      // read as entitled on paper even though the plan says expired.
      tx.set(
        db.collection('subscriptions').doc(uid),
        {
          ...revokedSubscription(now),
          refundedAt: now,
          updatedAt: now,
        },
        { merge: true },
      );

      // The server already writes an audit entry when it GRANTS an entitlement. Taking one back is
      // at least as interesting, and the pair is what makes the money trail readable.
      tx.set(db.collection('auditLog').doc(), {
        actor: request.auth?.uid,
        action: 'entitlement.revoked',
        uid,
        tapChargeId,
        tapRefundId: refund.id ?? null,
        reason: reason ?? null,
        at: now,
      });
    });

    // The claim is the authority for the AI quota, so it has to move with the document — the same
    // two-step the webhook performs in the other direction.
    await getAuth().setCustomUserClaims(uid, { plan: 'free' });

    return { tapRefundId: refund.id ?? null, status: refund.status ?? null };
  },
);

// ═════════════ 4. rollupDailyMetrics — nightly aggregation ═════════════

const DAY_MS = 24 * 60 * 60 * 1000;
/** Bahrain is UTC+3 with no daylight saving, so a fixed offset is exact. */
const BAHRAIN_OFFSET_MS = 3 * 60 * 60 * 1000;
/** The streak/scan window. 30 days covers a streak and the current week, and bounds the read. */
const ROLLUP_WINDOW_DAYS = 30;
/** Users per chunk, so one slow user cannot blow the 300s timeout. */
const ROLLUP_CHUNK = 20;

/** A unit of student activity. One document per action (docs/02 section 6). */
interface ActivityEvent {
  uid?: string;
  at?: Timestamp;
  minutes?: number;
  items?: number;
}

/** One answered question inside a quiz attempt. */
interface QuizResponse {
  questionId?: string;
  topic?: string;
  isCorrect?: boolean;
}

/** One completed quiz attempt. */
interface QuizAttempt {
  uid?: string;
  at?: Timestamp;
  responses?: QuizResponse[];
}

/** The Bahrain-local calendar day (YYYY-MM-DD) containing `date`. */
function dayKey(date: Date): string {
  return new Date(date.getTime() + BAHRAIN_OFFSET_MS).toISOString().slice(0, 10);
}

/** The day before a YYYY-MM-DD key. */
function previousDayKey(key: string): string {
  const d = new Date(`${key}T00:00:00.000Z`);
  d.setUTCDate(d.getUTCDate() - 1);
  return d.toISOString().slice(0, 10);
}

/** The day after a YYYY-MM-DD key. */
function nextDayKey(key: string): string {
  const d = new Date(`${key}T00:00:00.000Z`);
  d.setUTCDate(d.getUTCDate() + 1);
  return d.toISOString().slice(0, 10);
}

/** The Monday-start of the Bahrain-local week containing `date`. */
function weekStartKey(date: Date): string {
  const local = new Date(date.getTime() + BAHRAIN_OFFSET_MS);
  const mondayOffset = (local.getUTCDay() + 6) % 7; // Monday = 0
  local.setUTCDate(local.getUTCDate() - mondayOffset);
  return local.toISOString().slice(0, 10);
}

/**
 * Consecutive active days ending today, or yesterday.
 *
 * Mirrors `ProgressCalculator.streak`: a student who studied yesterday but has not opened the app
 * yet today keeps the streak they earned.
 */
function streakDays(activeDays: Set<string>, now: Date): number {
  const today = dayKey(now);
  let cursor = activeDays.has(today) ? today : previousDayKey(today);
  if (!activeDays.has(cursor)) return 0;
  let count = 0;
  while (activeDays.has(cursor)) {
    count += 1;
    cursor = previousDayKey(cursor);
  }
  return count;
}

/**
 * Rolls raw activity into the read-optimised documents the dashboards use.
 *
 * WHY: dashboards that recompute from raw events on the client are the classic Firestore read-cost
 * trap. One scheduled job does the work once, and the app then reads a single small document per user.
 *
 * WHAT IT READS (the event log the app writes once it is online):
 *   activityEvents/{id}  { uid, at, minutes?, items? }        one doc per unit of activity
 *   quizAttempts/{id}    { uid, at, responses: [Response] }   one doc per completed attempt
 *
 * WHAT IT WRITES (both are READ-ONLY to clients in the security rules):
 *   progress/{uid}                       the dashboard's headline numbers
 *   topicMastery/{uid}/topics/{topicId}  the weakness radar
 *
 * The window is 30 days: enough for a streak and the current week, and it bounds the scan. The read
 * uses a single-field range on `at` on purpose, so no composite index is required.
 */
export const rollupDailyMetrics = onSchedule(
  { schedule: 'every day 02:00', timeZone: 'Asia/Bahrain', timeoutSeconds: 300 },
  async () => {
    const startedAt = Date.now();
    const now = new Date();
    const since = new Date(now.getTime() - ROLLUP_WINDOW_DAYS * DAY_MS);

    // 1. Read the activity window ONCE and group by user. Any user with an event in the last day is
    //    "active" and gets a fresh roll-up; the same read supplies their 30-day streak history.
    const activity = await db
      .collection('activityEvents')
      .where('at', '>=', Timestamp.fromDate(since))
      .orderBy('at', 'desc')
      .get();

    const eventsByUser = new Map<string, ActivityEvent[]>();
    const activeUsers = new Set<string>();
    const activeSince = now.getTime() - DAY_MS;
    for (const doc of activity.docs) {
      const event = doc.data() as ActivityEvent;
      const uid = event.uid;
      if (!uid) continue;
      const list = eventsByUser.get(uid);
      if (list) list.push(event);
      else eventsByUser.set(uid, [event]);
      if ((event.at?.toDate().getTime() ?? 0) >= activeSince) activeUsers.add(uid);
    }

    // 2. Quiz attempts in the same window, grouped the same way.
    const quizzes = await db
      .collection('quizAttempts')
      .where('at', '>=', Timestamp.fromDate(since))
      .orderBy('at', 'desc')
      .get();

    const attemptsByUser = new Map<string, QuizAttempt[]>();
    for (const doc of quizzes.docs) {
      const attempt = doc.data() as QuizAttempt;
      if (!attempt.uid) continue;
      const list = attemptsByUser.get(attempt.uid);
      if (list) list.push(attempt);
      else attemptsByUser.set(attempt.uid, [attempt]);
    }

    // 3. Roll up each active user, in chunks so the 300s timeout always holds.
    const uids = [...activeUsers];
    for (let i = 0; i < uids.length; i += ROLLUP_CHUNK) {
      const chunk = uids.slice(i, i + ROLLUP_CHUNK);
      await Promise.all(
        chunk.map((uid) =>
          rollupUser(uid, eventsByUser.get(uid) ?? [], attemptsByUser.get(uid) ?? [], now),
        ),
      );
    }

    // 4. Record the run so a silent failure is visible and the UI can show staleness.
    await db.collection('aiConfig').doc('rollupStatus').set(
      {
        status: 'ok',
        lastRunStartedAt: Timestamp.fromMillis(startedAt),
        lastRunFinishedAt: FieldValue.serverTimestamp(),
        durationMs: Date.now() - startedAt,
        usersActive: uids.length,
      },
      { merge: true },
    );
  },
);


/** Writes one user's `progress/{uid}` and `topicMastery/{uid}/topics/*`. */
async function rollupUser(
  uid: string,
  events: ActivityEvent[],
  attempts: QuizAttempt[],
  now: Date,
): Promise<void> {
  // Activity: minutes this week, total items, and which days were active.
  const activeDays = new Set<string>();
  const weekDays = new Set<string>();
  let cursor = weekStartKey(now);
  for (let i = 0; i < 7; i += 1) {
    weekDays.add(cursor);
    cursor = nextDayKey(cursor);
  }

  let minutesThisWeek = 0;
  let itemsCompleted = 0;
  for (const event of events) {
    const at = event.at?.toDate();
    if (!at) continue;
    const key = dayKey(at);
    activeDays.add(key);
    itemsCompleted += event.items ?? 1;
    if (weekDays.has(key)) minutesThisWeek += event.minutes ?? 0;
  }

  // Quiz: overall accuracy, and per-topic mastery for the weakness radar.
  const correctByTopic = new Map<string, number>();
  const totalByTopic = new Map<string, number>();
  let correct = 0;
  let responses = 0;
  for (const attempt of attempts) {
    for (const response of attempt.responses ?? []) {
      responses += 1;
      if (response.isCorrect) correct += 1;
      const topic = response.topic ?? 'unclassified';
      totalByTopic.set(topic, (totalByTopic.get(topic) ?? 0) + 1);
      if (response.isCorrect) correctByTopic.set(topic, (correctByTopic.get(topic) ?? 0) + 1);
    }
  }

  await db.collection('progress').doc(uid).set(
    {
      uid,
      streakDays: streakDays(activeDays, now),
      minutesThisWeek,
      itemsCompleted,
      quizzesTaken: attempts.length,
      averageQuizScore: responses === 0 ? 0 : Math.round((correct / responses) * 100),
      windowStart: Timestamp.fromDate(new Date(now.getTime() - ROLLUP_WINDOW_DAYS * DAY_MS)),
      windowEnd: Timestamp.fromDate(now),
      // The UI reads this to show staleness, so it is SERVER time, not the job's `now`.
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  for (const [topic, total] of totalByTopic) {
    if (total === 0) continue;
    const hits = correctByTopic.get(topic) ?? 0;
    await db
      .collection('topicMastery')
      .doc(uid)
      .collection('topics')
      // A topic label is not a valid document id, so any slash is escaped.
      .doc(topic.replace(/\//g, '_'))
      .set(
        {
          topic,
          correct: hits,
          total,
          mastery: hits / total,
          updatedAt: FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
  }
}

// ═════════════ F16 — create and assign a real group moderator ═════════════

interface CreateStudyGroupRequest {
  groupId?: string;
  name?: string;
  subject?: string;
  inviteCode?: string;
  ownerUid?: string;
  ownerName?: string;
  coverSeed?: number;
}

async function findSystemModerators(ownerUid: string): Promise<Array<{ uid: string; displayName: string }>> {
  const auth = getAuth();
  const users: Array<{
    uid: string;
    disabled?: boolean;
    displayName?: string;
    customClaims?: Record<string, unknown>;
  }> = [];
  let pageToken: string | undefined;
  do {
    const page = await auth.listUsers(1000, pageToken);
    users.push(...page.users.map((user) => ({
      uid: user.uid,
      disabled: user.disabled,
      displayName: user.displayName,
      customClaims: user.customClaims,
    })));
    pageToken = page.pageToken;
  } while (pageToken);
  const eligible = eligibleModerators(users, ownerUid);
  if (!eligible.length) {
    throw new HttpsError('failed-precondition', 'No system admin account is available for moderator assignment.');
  }
  return eligible;
}

export const createStudyGroupWithModerator = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError('unauthenticated', 'Sign in before creating a group.');
  }

  const data = (request.data ?? {}) as CreateStudyGroupRequest;
  const name = String(data.name ?? '').trim();
  const subject = String(data.subject ?? '').trim();
  const inviteCode = String(data.inviteCode ?? '').trim().toUpperCase();
  const ownerUid = String(data.ownerUid ?? '').trim();
  const ownerName = String(data.ownerName ?? '').trim();
  const coverSeed = typeof data.coverSeed === 'number' ? data.coverSeed : 0;

  if (!name) {
    throw new HttpsError('invalid-argument', 'A group name is required.');
  }
  if (!subject) {
    throw new HttpsError('invalid-argument', 'A subject is required.');
  }
  if (!inviteCode || inviteCode.length !== 6) {
    throw new HttpsError('invalid-argument', 'A valid invite code is required.');
  }
  if (!ownerUid || ownerUid !== uid) {
    throw new HttpsError('permission-denied', 'A student may create only their own group.');
  }
  if (!ownerName) {
    throw new HttpsError('invalid-argument', 'A display name is required.');
  }

  const groupId = stableGroupId(ownerUid, subject);
  if (groupId.length > 120) {
    throw new HttpsError('invalid-argument', 'A valid group identity is required.');
  }
  const systemModerators = await findSystemModerators(ownerUid);
  const fallbackModerator = systemModerators[0];
  if (!fallbackModerator) {
    throw new HttpsError('failed-precondition', 'No eligible moderator is available.');
  }
  const stableGroupRef = db.collection('groups').doc(groupId);
  const creationKeyRef = db.collection('groupCreationKeys').doc(groupId);
  const eligibleUids = new Set(systemModerators.map((moderator) => moderator.uid));

  const assignment = await db.runTransaction(async (tx) => {
    const creationKey = await tx.get(creationKeyRef);
    let groupRef = stableGroupRef;
    let existingGroup: DocumentSnapshot | undefined;
    if (creationKey.exists) {
      const mappedGroupId = creationKey.get('groupId');
      if (creationKey.get('ownerUid') !== ownerUid
        || creationKey.get('subjectKey') !== normalizeGroupSubject(subject)
        || typeof mappedGroupId !== 'string'
        || mappedGroupId.includes('/')) {
        throw new HttpsError('failed-precondition', 'The logical group key is invalid.');
      }
      groupRef = db.collection('groups').doc(mappedGroupId);
      existingGroup = await tx.get(groupRef);
      if (!existingGroup.exists) {
        throw new HttpsError('failed-precondition', 'The existing logical group is missing.');
      }
    } else {
      const ownedGroups = await tx.get(
        db.collection('groups').where('ownerUid', '==', ownerUid),
      );
      const matches = ownedGroups.docs.filter((group) =>
        typeof group.get('subject') === 'string'
        && normalizeGroupSubject(String(group.get('subject'))) === normalizeGroupSubject(subject),
      );
      if (matches.length > 1) {
        throw new HttpsError('already-exists', 'Multiple legacy groups match this subject; manual deduplication is required.');
      }
      const matchingGroup = matches[0];
      if (matchingGroup) {
        groupRef = matchingGroup.ref;
        existingGroup = matchingGroup;
      } else {
        existingGroup = await tx.get(groupRef);
      }
      if (!existingGroup) {
        throw new HttpsError('internal', 'Unable to resolve the logical group record.');
      }
      if (existingGroup.exists && existingGroup.get('ownerUid') !== ownerUid) {
        throw new HttpsError('already-exists', 'The logical group identity is owned by another account.');
      }
    }

    const members = await tx.get(groupRef.collection('members'));
    if (!existingGroup) {
      throw new HttpsError('internal', 'Unable to resolve the logical group record.');
    }
    const parentModeratorUid = existingGroup.exists
      ? existingGroup.get('moderatorUid')
      : undefined;
    const moderatorDocuments = members.docs
      .filter((member) => member.get('role') === 'moderator')
      .map((member) => ({
        uid: member.id,
        role: member.get('role'),
        isSystemAdmin: member.get('isSystemAdmin'),
        memberId: member.get('memberId'),
      }));
    if (moderatorDocuments.length > 450) {
      throw new HttpsError('failed-precondition', 'Too many conflicting moderator documents; manual cleanup is required.');
    }
    let moderatorUid: string;
    try {
      moderatorUid = resolveModeratorAssignment({
        ownerUid,
        parentModeratorUid: typeof parentModeratorUid === 'string' ? parentModeratorUid : undefined,
        moderatorDocuments,
        eligibleUids,
        fallbackUid: fallbackModerator.uid,
      }).moderatorUid;
    } catch (error) {
      throw new HttpsError('failed-precondition', error instanceof Error ? error.message : 'Moderator assignment is invalid.');
    }

    let selectedAuthUser;
    try {
      selectedAuthUser = await getAuth().getUser(moderatorUid);
    } catch {
      throw new HttpsError('failed-precondition', 'Selected moderator account no longer exists.');
    }
    if (!isEligibleModerator({
      uid: selectedAuthUser.uid,
      disabled: selectedAuthUser.disabled,
      customClaims: selectedAuthUser.customClaims,
    }, ownerUid)) {
      throw new HttpsError('failed-precondition', 'Selected moderator account is disabled, is the owner, or no longer has the admin role.');
    }

    const moderatorMemberRef = groupRef.collection('members').doc(moderatorUid);
    const ownerMemberRef = groupRef.collection('members').doc(ownerUid);
    const moderatorMember = members.docs.find((member) => member.id === moderatorUid);
    const ownerMember = members.docs.find((member) => member.id === ownerUid);
    const now = FieldValue.serverTimestamp();

    if (!creationKey.exists) {
      tx.create(creationKeyRef, {
        ownerUid,
        subjectKey: normalizeGroupSubject(subject),
        groupId: groupRef.id,
        createdAt: now,
      });
    }
    const priorMemberUids = existingGroup.get('memberUids');
    const memberUids = new Set(Array.isArray(priorMemberUids) ? priorMemberUids : []);
    memberUids.add(ownerUid);
    memberUids.add(moderatorUid);

    // Existing valid assignments keep their identity and parent data. On first creation,
    // values are taken from the request; on retry, stored values are authoritative.
    tx.set(groupRef, {
      ownerUid,
      name: existingGroup.exists ? existingGroup.get('name') : name,
      subject: existingGroup.exists ? existingGroup.get('subject') : subject,
      inviteCode: existingGroup.exists ? existingGroup.get('inviteCode') : inviteCode,
      coverSeed: existingGroup.exists ? existingGroup.get('coverSeed') : coverSeed,
      moderatorUid,
      memberUids: [...memberUids],
      createdAt: existingGroup.exists ? existingGroup.get('createdAt') : now,
      updatedAt: now,
    }, { merge: true });

    if (!ownerMember
      || ownerMember.get('role') === 'moderator'
      || ownerMember.get('isSystemAdmin') === true) {
      tx.set(ownerMemberRef, {
        role: 'member',
        isSystemAdmin: false,
        displayName: existingGroup.exists
          ? ownerMember?.get('displayName') ?? ownerName
          : ownerName,
        isOwner: true,
        isOnline: ownerMember?.get('isOnline') ?? true,
        memberId: ownerUid,
        updatedAt: now,
      }, { merge: true });
    }

    for (const staleUid of moderatorDocuments.map((document) => document.uid)) {
      if (staleUid !== moderatorUid && staleUid !== ownerUid) {
        tx.set(groupRef.collection('members').doc(staleUid), {
          role: 'member',
          isSystemAdmin: false,
          updatedAt: now,
        }, { merge: true });
      }
    }

    if (!moderatorMember
      || moderatorMember.get('role') !== 'moderator'
      || moderatorMember.get('isSystemAdmin') !== true
      || moderatorMember.get('memberId') !== moderatorUid) {
      tx.set(moderatorMemberRef, {
        role: 'moderator',
        displayName: moderatorMember?.get('displayName') ?? selectedAuthUser.displayName ?? 'StudyForge Admin',
        isSystemAdmin: true,
        isOwner: false,
        isOnline: moderatorMember?.get('isOnline') ?? true,
        memberId: moderatorUid,
        updatedAt: now,
      }, { merge: true });
    }
    return {
      groupId: groupRef.id,
      moderatorUid,
      name: existingGroup.exists ? String(existingGroup.get('name') ?? name) : name,
      subject: existingGroup.exists ? String(existingGroup.get('subject') ?? subject) : subject,
      inviteCode: existingGroup.exists ? String(existingGroup.get('inviteCode') ?? inviteCode) : inviteCode,
      coverSeed: existingGroup.exists && Number.isSafeInteger(existingGroup.get('coverSeed'))
        ? Number(existingGroup.get('coverSeed'))
        : coverSeed,
    };
  });

  return assignment;
});

