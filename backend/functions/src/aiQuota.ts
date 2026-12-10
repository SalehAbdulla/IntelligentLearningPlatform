/**
 * aiQuota.ts — the AI quota DECISIONS, with no Firebase in them.
 *
 * WHY THIS FILE EXISTS SEPARATELY
 * -------------------------------
 * Same split, and for the same reason, as `payments.ts`: `index.ts` calls `initializeApp()` and
 * `getFirestore()` at module scope, so anything living there is reachable only by reading, never by
 * `node:test`. The reservation state machine is a decision about data — it needs no Firestore — so it
 * lives here where `aiQuota.test.ts` can call it directly, and `index.ts` imports it.
 *
 * WHAT THIS FILE DOES **NOT** DO
 * ------------------------------
 * It does not talk to Firestore, does not authenticate anyone, and does not make anything atomic.
 * The caller applies a decision inside a Firestore TRANSACTION on one day document; that transaction
 * is the concurrency boundary. These functions are pure so the RULES can be proven independently of
 * the database.
 *
 * ONE THING IT DELIBERATELY DOES NOT CLAIM
 * ----------------------------------------
 * It does not guarantee exactly-once PROVIDER execution. Nothing that runs on this side of a
 * client-held API key can: tier 1 is a direct Gemini call from the device
 * (`Core/AI/GeminiCloudProvider.swift`). What it guarantees is that one logical operation cannot be
 * executed twice THROUGH THIS LEDGER, and that a late or duplicated settlement cannot move state it
 * no longer owns. Exactly-once needs the provider call itself to move server-side.
 */

import { createHash } from 'node:crypto';

// ───────────────────────────── approved product rules ─────────────────────────────

/**
 * The approved daily cloud-generation ceilings (docs/04 §6).
 *
 * Mirrors `SubscriptionPlan.dailyAIGenerationLimit` in the app. On-device generation is exempt and is
 * never counted here, because it costs nothing. Nothing in this file may narrow these.
 */
export const AI_PLAN_LIMITS: Record<string, number> = {
  free: 15,
  plus: 100,
  pro: Number.MAX_SAFE_INTEGER,
};

/** Bahrain is UTC+3 with no daylight saving, so a fixed offset is exact. */
export const BAHRAIN_OFFSET_MS = 3 * 60 * 60 * 1000;

/** The Bahrain-local calendar day (YYYY-MM-DD) containing `date`. Mirrors `dayKey` in index.ts. */
export function dayKey(date: Date): string {
  return new Date(date.getTime() + BAHRAIN_OFFSET_MS).toISOString().slice(0, 10);
}

/** The day before a YYYY-MM-DD key. */
export function previousDayKey(key: string): string {
  const d = new Date(`${key}T00:00:00.000Z`);
  d.setUTCDate(d.getUTCDate() - 1);
  return d.toISOString().slice(0, 10);
}

/** The time after which a pending reservation is treated as uncertain. */
export const RESERVATION_TTL_MS = 2 * 60 * 1000;

/**
 * The hard ceiling on operation records retained in one day document.
 *
 * A CAPACITY bound, not a quota. Reaching it REFUSES new work (`deniedCapacity`) rather than
 * forgetting a terminal record, because forgetting a `consumed` operation would make it executable
 * again — the unsafe pruning this module exists to prevent.
 */
export const MAX_OPERATION_RECORDS = 2000;

// ───────────────────────────── state ─────────────────────────────

/** The five states a logical operation can be in. */
export type OperationState = 'pending' | 'consumed' | 'released' | 'expired' | 'blocked';

/**
 * One stored operation record.
 *
 * `a` is the FENCING token: it increments on every takeover, and a settlement must present the
 * current value. That is what stops a late response from an abandoned attempt moving state that a
 * newer attempt now owns.
 */
export interface OperationRecord {
  /** State. */
  s: OperationState;
  /** Reservation time, epoch ms. Used for TTL and for reporting only. */
  t: number;
  /** Fencing attempt. 1 on first grant, +1 per takeover. */
  a: number;
  /** Truncated SHA-256 of the canonical request payload — the REQUEST BINDING. */
  f: string;
}

/** The operation map as stored on the day document. */
export type OperationMap = Record<string, OperationRecord>;

// ───────────────────────────── request binding ─────────────────────────────

/**
 * A stable fingerprint of the request an operation id is bound to.
 *
 * Why it matters: an operation id alone proves nothing about WHAT was asked for. Without this, a
 * caller could reserve once for a cheap request and then present the same id for an expensive one,
 * or reuse an id across two genuinely different generations. Key order is normalised so the same
 * logical payload always hashes the same way.
 */
export function requestFingerprint(payload: Record<string, unknown>): string {
  const canonical = canonicalise(payload);
  return createHash('sha256').update(canonical, 'utf8').digest('hex').slice(0, 32);
}

/** Deterministic JSON: sorted keys, no undefined, stable for nested objects. */
function canonicalise(value: unknown): string {
  if (value === null || typeof value !== 'object') return JSON.stringify(value) ?? 'null';

  if (Array.isArray(value)) return `[${value.map(canonicalise).join(',')}]`;

  const entries = Object.entries(value as Record<string, unknown>)
    .filter(([, v]) => v !== undefined)
    .sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0))
    .map(([k, v]) => `${JSON.stringify(k)}:${canonicalise(v)}`);

  return `{${entries.join(',')}}`;
}

// ───────────────────────────── reservation ─────────────────────────────

export type ReserveOutcome =
  | 'granted'
  | 'deniedInFlight'
  | 'deniedAlreadyConsumed'
  | 'deniedPayloadMismatch'
  | 'deniedAmbiguous'
  | 'deniedBlocked'
  | 'deniedExhausted'
  | 'deniedCapacity';

export interface ReserveDecision {
  outcome: ReserveOutcome;
  /** The account's total for the day after this decision. */
  used: number;
  /** The fencing attempt to present at settlement. 0 when not granted. */
  attempt: number;
  /** The day the decision applies to, echoed so the caller stores it where it was charged. */
  dayKey: string;
  /** The operation map the caller must persist. Unchanged when not granted. */
  operations: OperationMap;
}

export interface ReserveInput {
  operations: OperationMap;
  /** Generations already spent today. */
  count: number;
  limit: number;
  operationId: string;
  requestFingerprint: string;
  dayKey: string;
  now: number;
  ttlMs?: number;
  capacity?: number;
}

/**
 * Decides whether this operation may execute the provider, and returns the map to persist.
 *
 * Validate persisted state before deciding. Only a released operation can be retried.
 * Expired or abandoned work may still have reached the provider.
 */
export function decideReservation(input: ReserveInput): ReserveDecision {
  const ttl = input.ttlMs ?? RESERVATION_TTL_MS;
  const capacity = input.capacity ?? MAX_OPERATION_RECORDS;
  const now = input.now;

  const operations = sanitise(input.operations);
  const existing = operations[input.operationId];
  const used = usageCount(input.count);
  if (used < Object.keys(operations).length) throw new Error('Inconsistent AI quota count');

  const refuse = (outcome: ReserveOutcome): ReserveDecision => ({
    outcome,
    used,
    attempt: 0,
    dayKey: input.dayKey,
    operations: input.operations,
  });

  if (existing) {
    // Request binding outranks state: an id belongs to one payload, always.
    if (existing.f !== input.requestFingerprint) return refuse('deniedPayloadMismatch');

    if (existing.s === 'consumed') return refuse('deniedAlreadyConsumed');

    if (existing.s === 'blocked') return refuse('deniedBlocked');
    if (existing.s === 'expired') return refuse('deniedAmbiguous');
    if (existing.s === 'pending') {
      return refuse(now - existing.t <= ttl ? 'deniedInFlight' : 'deniedAmbiguous');
    }

    // Takeover: the unit was already taken and is NOT taken again, and the attempt is bumped so a
    // late settlement from the previous attempt can no longer move this record.
    const attempt = existing.a + 1;
    if (!Number.isSafeInteger(attempt)) return refuse('deniedBlocked');
    const taken: OperationMap = {
      ...operations,
      [input.operationId]: { s: 'pending', t: now, a: attempt, f: existing.f },
    };
    return { outcome: 'granted', used, attempt, dayKey: input.dayKey, operations: taken };
  }

  // A brand-new logical operation: it costs a unit.
  if (used >= input.limit) return refuse('deniedExhausted');
  if (Object.keys(operations).length >= capacity) return refuse('deniedCapacity');

  const taken: OperationMap = {
    ...operations,
    [input.operationId]: { s: 'pending', t: now, a: 1, f: input.requestFingerprint },
  };
  return {
    outcome: 'granted',
    used: used + 1,
    attempt: 1,
    dayKey: input.dayKey,
    operations: taken,
  };
}

// ───────────────────────────── settlement ─────────────────────────────

export type SettleOutcome =
  | 'consumed'
  | 'released'
  | 'ignoredUnknown'
  | 'ignoredStaleAttempt'
  | 'ignoredTerminal';

export interface SettleDecision {
  outcome: SettleOutcome;
  /** The account's total for the day. NEVER reduced — see the note on refunds. */
  used: number;
  /** What the caller must persist. Unchanged when the settlement was ignored. */
  operations: OperationMap;
  /** Whether the stored map actually changed. */
  changed: boolean;
}

export interface SettleInput {
  operations: OperationMap;
  count: number;
  operationId: string;
  /** The fencing attempt the caller was granted. */
  attempt: number;
  settlement: 'consumed' | 'released';
  now: number;
}

/**
 * Records how a granted attempt ended.
 *
 * THE REFUND QUESTION, answered once. This NEVER reduces the count. A settlement is a claim by the
 * party being metered, and the server cannot see the provider call, so honouring `released` as a
 * refund would be a licence to generate for free: reserve, generate, release, repeat. So `released`
 * marks the record retryable and nothing else. The honest consequence — a failed generation costs a
 * unit — is a product decision recorded in the report, NOT a policy this code adopts on its own.
 *
 * LATE SETTLEMENTS are fenced out: a settlement carrying an attempt lower than the record's current
 * attempt is ignored, so an abandoned attempt that finally answers cannot move state a takeover now
 * owns.
 */
export function decideSettlement(input: SettleInput): SettleDecision {
  const operations = sanitise(input.operations);
  const count = usageCount(input.count);
  if (count < Object.keys(operations).length) throw new Error('Inconsistent AI quota count');
  const record = operations[input.operationId];
  const unchanged = (outcome: SettleOutcome): SettleDecision => ({
    outcome,
    used: input.count,
    operations: input.operations,
    changed: false,
  });

  if (!record) return unchanged('ignoredUnknown');

  // Fencing: only the current attempt may settle.
  if (input.attempt !== record.a) return unchanged('ignoredStaleAttempt');

  // A terminal state does not move again, so a retried settlement is a no-op rather than a second
  // transition.
  if (record.s !== 'pending') return unchanged('ignoredTerminal');

  const next: OperationMap = {
    ...operations,
    [input.operationId]: {
      ...record,
      s: input.settlement === 'consumed' ? 'consumed' : 'released',
    },
  };

  return {
    outcome: input.settlement,
    used: input.count, // never reduced
    operations: next,
    changed: true,
  };
}

// ───────────────────────────── housekeeping ─────────────────────────────

/** Validates without discarding any operation history. */
export function sanitise(operations: unknown): OperationMap {
  if (!operations || typeof operations !== 'object' || Array.isArray(operations) ||
      ![Object.prototype, null].includes(Object.getPrototypeOf(operations))) {
    throw new Error('Invalid AI quota operation map');
  }
  const clean: OperationMap = Object.create(null);
  for (const [id, record] of Object.entries(operations)) {
    if (
      !/^[A-Za-z0-9_-]{8,80}$/.test(id) ||
      !record ||
      typeof record !== 'object' ||
      !Number.isSafeInteger(record.t) || record.t < 0 ||
      !Number.isSafeInteger(record.a) || record.a < 1 ||
      typeof record.f !== 'string' || !/^[a-f0-9]{16,64}$/.test(record.f) ||
      !['pending', 'consumed', 'released', 'expired', 'blocked'].includes(record.s)
    ) {
      throw new Error('Invalid AI quota operation record');
    }
    clean[id] = record;
  }
  return clean;
}

export function usageCount(value: unknown): number {
  if (typeof value !== 'number' || !Number.isSafeInteger(value) || value < 0) {
    throw new Error('Invalid AI quota count');
  }
  return value;
}

/** Expires `pending` records past the TTL, so the map reflects reality between requests. */
export function expireAbandoned(
  operations: OperationMap,
  now: number,
  ttlMs: number = RESERVATION_TTL_MS,
): OperationMap {
  const next: OperationMap = {};
  for (const [id, record] of Object.entries(sanitise(operations))) {
    next[id] = record.s === 'pending' && now - record.t > ttlMs ? { ...record, s: 'expired' } : record;
  }
  return next;
}

/** Whether the map has reached the capacity bound and needs an architecture decision. */
export function needsCompaction(operations: OperationMap, capacity = MAX_OPERATION_RECORDS): boolean {
  return Object.keys(sanitise(operations)).length >= capacity;
}

/** The ceiling for a plan id, falling back to Free for anything unrecognised. */
export function limitForPlan(plan: string | undefined | null): number {
  return plan && Object.hasOwn(AI_PLAN_LIMITS, plan) ? AI_PLAN_LIMITS[plan] : AI_PLAN_LIMITS.free;
}

/**
 * Whether an entitlement record currently justifies its plan's ceiling.
 *
 * `active`, or `cancelled` but still inside its paid period. Everything else — expired, refunded
 * (which the webhook writes as `expired` with the period closed), never bought — is Free.
 */
export function entitlementIsLive(
  status: string | undefined | null,
  periodEndMs: number | undefined | null,
  now: number,
): boolean {
  const live = status === 'active' || status === 'cancelled';
  if (!live) return false;
  return typeof periodEndMs === 'number' && Number.isFinite(periodEndMs) && periodEndMs > now;
}
