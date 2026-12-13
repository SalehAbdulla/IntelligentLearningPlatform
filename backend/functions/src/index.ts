/**
 * StudyForge — Cloud Functions
 *
 * STATUS: all four functions are IMPLEMENTED and typecheck. Tap's createCharge and tapWebhook are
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
 * on-device does (docs/04 §4). So exactly four things live here:
 *
 *   1. createCharge       : the Tap SECRET key must never ship inside the app
 *   2. tapWebhook         : entitlement is granted by the gateway, never by a
 *                           client that merely claims success
 *   3. rollupDailyMetrics : roll-ups must not become billable client writes
 *   4. onUserCreate       : the role claim must be server-owned, never client-chosen
 *
 * Anything else belongs in the app.
 */

import { setGlobalOptions } from 'firebase-functions/v2';
import { onCall, onRequest, HttpsError } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { beforeUserCreated } from 'firebase-functions/v2/identity';
import { defineSecret } from 'firebase-functions/params';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore, FieldValue, Timestamp } from 'firebase-admin/firestore';
import { getAuth } from 'firebase-admin/auth';

import {
  decideReservation,
  decideSettlement,
  entitlementIsLive,
  limitForPlan,
  sanitise,
  usageCount,
  type OperationMap,
} from './aiQuota.js';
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

    const { planId, term, method = 'card' } = (request.data ?? {}) as {
      planId?: string;
      term?: 'monthly' | 'annual';
      method?: string;
    };
    if (method !== 'card' && method !== 'benefitPay') {
      throw new HttpsError('invalid-argument', 'Unsupported sandbox payment method.');
    }
    const sandboxKey = TAP_SECRET_KEY.value();
    if (!sandboxKey.startsWith('sk_test_')) {
      throw new HttpsError('failed-precondition', 'A Tap sandbox key is required.');
    }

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
      if ((prior.get('method') ?? 'card') !== method) {
        throw new HttpsError('failed-precondition', 'Another payment method is already pending.');
      }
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
      source: { id: method === 'benefitPay' ? 'src_benefitpay' : 'src_card' },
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
    const paymentRef = db.collection('payments').doc(String(charge.id));
    await db.runTransaction(async (tx) => {
      const current = await tx.get(paymentRef);
      tx.set(paymentRef, {
        uid,
        plan: planId,
        term,
        amountFils: amount,
        currency: TAP_CURRENCY,
        status: current.get('status') ??
          (charge.status === TAP_STATUS.captured ? TAP_STATUS.initiated : (charge.status ?? TAP_STATUS.initiated)),
        method,
        tapChargeId: charge.id,
        idempotencyKey,
        redirectURL: charge.transaction?.url ?? charge.redirect?.url ?? null,
        createdAt: FieldValue.serverTimestamp(),
      }, { merge: true });
    });

    return {
      tapChargeId: charge.id,
      redirectURL: charge.transaction?.url ?? charge.redirect?.url ?? null,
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

// ═════════════ 4. AI quota — server-authoritative reservations (F13) ═════════════
//
// WHY THIS LIVES ON THE SERVER
// ----------------------------
// `firestore.rules` already makes `aiUsage/{uid}/days/{day}` a client-READ, server-WRITE
// collection, and this is the writer. That is not ceremony: a "read the count, then write count + 1"
// performed in the app is atomic only inside one process on one device, so a student using a phone
// and an iPad would spend the last unit twice. A Firestore transaction is the smallest thing that is
// atomic across both.
//
// TWO RULES THE CLIENT CANNOT WIN
// -------------------------------
// 1. **The ceiling is resolved here.** The caller sends an operation id and nothing else; the plan
//    comes from the entitlement record the payment webhook writes. A tampered client cannot ask for
//    a bigger allowance because it has no way to express one.
// 2. **The day key is computed here.** Accepting the client's day would let it send yesterday's key
//    and mint a fresh allowance every time the limit was hit, and it would let a changed device
//    clock move the boundary. The server's own Bahrain day is the only day there is.
//
// No money is moved, no provider is contacted and no production data is written by this section:
// the only document it touches is the counter that already exists in the schema.

/** An administrator's ceiling override lives here (F12, K07). Absent means "use the plan". */
const AI_CONFIG_DOC = 'aiConfig/platform';
const AI_PLAN_LIMITS_DOC = 'aiConfig/quotaPlanLimits';

function quotaLimit(value: unknown): number | undefined {
  return typeof value === 'number' && Number.isSafeInteger(value) && value >= 0 ? value : undefined;
}

/** Changes allowance policy and records the actor and reason in the same write. */
export const setAIQuotaLimit = onCall(async (request) => {
  const actor = request.auth?.uid;
  if (!actor) throw new HttpsError('unauthenticated', 'Sign in required.');
  if (request.auth?.token.role !== 'admin') {
    throw new HttpsError('permission-denied', 'Administrator access required.');
  }

  const { scope, target, limit, reason } = request.data ?? {};
  if ((limit !== null && quotaLimit(limit) === undefined) ||
      typeof reason !== 'string' || reason.trim().length === 0 || reason.length > 500) {
    throw new HttpsError('invalid-argument', 'Provide a valid limit or null, and a reason.');
  }

  let path: string;
  let field: string;
  if (scope === 'plan' && (target === 'free' || target === 'plus' || target === 'pro')) {
    path = AI_PLAN_LIMITS_DOC;
    field = target;
  } else if (scope === 'user' && typeof target === 'string' && /^[A-Za-z0-9_-]{1,128}$/.test(target)) {
    path = `aiQuotaOverrides/${target}`;
    field = 'limit';
  } else {
    throw new HttpsError('invalid-argument', 'Specify a valid plan or user.');
  }

  const ref = db.doc(path);
  const audit = db.collection('auditLog').doc();
  await db.runTransaction(async (tx) => {
    const current = await tx.get(ref);
    if (scope === 'user' && limit === null) {
      tx.delete(ref);
    } else {
      tx.set(ref, { [field]: limit === null ? FieldValue.delete() : limit }, { merge: true });
    }
    tx.set(audit, {
      actor, action: 'aiQuota.limitChanged', scope, target,
      previousLimit: quotaLimit(current.get(field)) ?? null,
      limit, reason: reason.trim(), at: FieldValue.serverTimestamp(),
    });
  });
  return { updated: true };
});

/**
 * The ceiling for this account, resolved server-side.
 *
 * Resolve the account's effective plan, then apply its user override, configured plan limit,
 * legacy platform ceiling, or catalogue default in that order.
 * An entitlement only counts while it is live — `active`, or `cancelled` but still inside
 * `periodEnd` — so an expired, refunded or never-bought account is Free no matter what a client or
 * a stale token says.
 *
 * The PLAN CEILINGS themselves live in `aiQuota.ts` with the rest of the quota decisions, so the
 * product rules have exactly one home and can be tested without Firestore.
 */
async function aiLimitFor(uid: string): Promise<number> {
  const [override, plans, legacyConfig, snapshot] = await Promise.all([
    db.doc(`aiQuotaOverrides/${uid}`).get(),
    db.doc(AI_PLAN_LIMITS_DOC).get(),
    db.doc(AI_CONFIG_DOC).get(),
    db.doc(`subscriptions/${uid}`).get(),
  ]);
  const userLimit = quotaLimit(override.get('limit'));
  if (userLimit !== undefined) return userLimit;

  const plan = String(snapshot.get('plan') ?? 'free');
  const status = String(snapshot.get('status') ?? 'none');
  const periodEnd = snapshot.get('periodEnd') as Timestamp | undefined;
  const periodStart = snapshot.get('periodStart') as unknown;
  const now = Date.now();
  const end = periodEnd instanceof Timestamp ? periodEnd.toMillis() : undefined;
  const validStart = periodStart === undefined ||
    (periodStart instanceof Timestamp && end !== undefined && periodStart.toMillis() <= now && periodStart.toMillis() < end);
  const live = validStart && entitlementIsLive(status, end, now);

  const effectivePlan = live && (plan === 'plus' || plan === 'pro') ? plan : 'free';
  return quotaLimit(plans.get(effectivePlan)) ??
    quotaLimit(legacyConfig.get('dailyQuotaOverride')) ??
    limitForPlan(effectivePlan);
}

/** The operation-id shape the app mints (`AIQuotaClaim.makeOperationId`). Opaque to this function. */
const OPERATION_ID = /^[A-Za-z0-9_-]{8,80}$/;

/** The request fingerprint the app sends: lowercase hex, bounded length. */
const REQUEST_FINGERPRINT = /^[a-f0-9]{16,64}$/;

/** Missing day documents start at zero. Existing records must be readable in full. */
function quotaState(data: FirebaseFirestore.DocumentData | undefined): {
  count: number;
  operations: OperationMap;
} {
  if (!data) return { count: 0, operations: {} };
  try {
    const count = usageCount(data.count);
    const operations = sanitise(data.taken === undefined ? {} : data.taken);
    if (count < Object.keys(operations).length) throw new Error('Inconsistent quota count');
    return { count, operations };
  } catch {
    throw new HttpsError('failed-precondition', 'AI usage could not be verified.');
  }
}

/**
 * Atomically claims one cloud generation for this account.
 *
 * THE DECISION ITSELF LIVES IN `aiQuota.ts`, where `node:test` can prove it without Firestore. What
 * stays here is the part that needs a database: the transaction that makes the decision atomic, and
 * the day the server owns.
 *
 * A fresh operation takes one unit. A matching pending operation refuses redispatch,
 * including after its TTL. A released operation can retry under a new attempt.
 * The ledger binds a client-reported fingerprint to the operation, while settlement
 * requires the exact attempt. Provider execution remains outside this callable.
 */
export const reserveAIQuota = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Sign in to use online AI.');

  const operationId = String(request.data?.operationId ?? '');
  if (!OPERATION_ID.test(operationId)) {
    throw new HttpsError('invalid-argument', 'A valid operationId is required.');
  }

  const fingerprint = String(request.data?.requestFingerprint ?? '');
  if (!REQUEST_FINGERPRINT.test(fingerprint)) {
    // Without a fingerprint the id is not bound to a request, and the binding is the whole point.
    throw new HttpsError('invalid-argument', 'A requestFingerprint is required.');
  }

  const now = Date.now();
  const day = dayKey(new Date());
  const limit = await aiLimitFor(uid);
  const ref = db.collection('aiUsage').doc(uid).collection('days').doc(day);

  return db.runTransaction(async (tx) => {
    const snapshot = await tx.get(ref);
    const data = snapshot.data();

    const { count, operations } = quotaState(data);

    const decision = decideReservation({
      operations,
      count,
      limit,
      operationId,
      requestFingerprint: fingerprint,
      dayKey: day,
      now,
    });

    if (decision.outcome !== 'granted') {
      // Nothing is written on a refusal: no unit taken, no state moved.
      return { outcome: decision.outcome, used: decision.used, attempt: 0, dayKey: day };
    }

    tx.set(
      ref,
      { count: decision.used, taken: decision.operations, updatedAt: FieldValue.serverTimestamp() },
      { merge: true },
    );
    return {
      outcome: decision.outcome,
      used: decision.used,
      attempt: decision.attempt,
      dayKey: day,
    };
  });
});

/**
 * Records how a granted reservation ended.
 *
 * THE TRUST PROBLEM, stated plainly. This callable cannot tell whether a generation actually ran:
 * tier 1 is a direct Gemini call from the device (`Core/AI/GeminiCloudProvider.swift`), so the only
 * party that knows is the client, and the client is the party being metered. A settlement that
 * REFUNDED on demand would therefore be a license to generate for free — reserve, generate, report
 * `released`, repeat.
 *
 * So `released` is accepted as a STATE TRANSITION but **never refunds**. The unit stays spent. The
 * outcome is returned so the device can correct its own mirror instead of believing it got a unit
 * back that the server never gave.
 *
 * The honest consequence, and it is a product decision rather than an oversight: in a production
 * configuration a generation that fails costs the student one unit, because the server cannot prove
 * it did not happen. Closing that properly means moving tier 1 behind a Cloud Function proxy so the
 * server performs the call and knows the answer — see the coordination note in the report.
 *
 * Idempotent by operation id: settling twice is a no-op, so a retried call cannot move the state
 * twice. The day key is accepted only when it is the server's own day or the one before it.
 */
export const settleAIQuota = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Sign in required.');

  const operationId = String(request.data?.operationId ?? '');
  const requestedDay = String(request.data?.dayKey ?? '');
  const outcome = String(request.data?.outcome ?? '');
  if (!OPERATION_ID.test(operationId)) {
    throw new HttpsError('invalid-argument', 'A valid operationId is required.');
  }
  if (outcome !== 'consumed' && outcome !== 'released') {
    throw new HttpsError('invalid-argument', 'outcome must be consumed or released.');
  }

  // The FENCING token the grant returned. Presenting it proves this settlement belongs to the
  // attempt that currently owns the reservation, not to an abandoned one that just woke up.
  const attempt = Number(request.data?.attempt ?? 0);
  if (!Number.isInteger(attempt) || attempt < 1) {
    throw new HttpsError('invalid-argument', 'The fencing attempt from the reservation is required.');
  }

  const today = dayKey(new Date());
  if (requestedDay !== today && requestedDay !== previousDayKey(today)) {
    throw new HttpsError('invalid-argument', 'dayKey is not a day that can still be settled.');
  }

  // The reservation is stored under the CALLER's own uid, so an operation taken by account A can
  // never be settled while account B is signed in: B's document does not contain A's operation id,
  // and this lookup would find nothing. Account identity is enforced by the path, not by a field.
  const ref = db.collection('aiUsage').doc(uid).collection('days').doc(requestedDay);

  return db.runTransaction(async (tx) => {
    const snapshot = await tx.get(ref);
    if (!snapshot.exists) return { settled: false, refunded: false, used: 0 };

    const data = snapshot.data();
    const { count, operations } = quotaState(data);

    const decision = decideSettlement({
      operations,
      count,
      operationId,
      attempt,
      settlement: outcome,
      now: Date.now(),
    });

    if (!decision.changed) {
      // Unknown, terminally settled, or a STALE FENCE — a settlement from an abandoned attempt that
      // finally answered. Rejecting it is the whole point of the attempt counter.
      return { settled: false, refunded: false, used: decision.used, reason: decision.outcome };
    }

    tx.set(
      ref,
      { taken: decision.operations, updatedAt: FieldValue.serverTimestamp() },
      { merge: true },
    );

    // `count` is unchanged in BOTH cases. The unit was taken at reserve time and is not returned.
    return { settled: true, refunded: false, used: decision.used, reason: decision.outcome };
  });
});

// ═════════════ 5. rollupDailyMetrics — nightly aggregation ═════════════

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

