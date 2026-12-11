/**
 * F06 — TRUSTED STUDY-PLAN PUBLICATION (FD-16 atomicity, FD-17 concurrency, FD-11 evidence).
 *
 * WHY THIS FUNCTION EXISTS
 * ------------------------
 * The client writes `studyPlans/{planId}` plus `studyPlans/{planId}/sessions/{sessionId}`, and the
 * security rules bound that write with a document-access budget: 20 accesses per multi-document
 * request, one per session. A client-published plan is therefore limited to ~18 sessions — a CLIENT
 * limit, not a product rule. A long or fragmented week must still be publishable.
 *
 * WHAT THE ADMIN SDK DOES AND DOES NOT CHANGE
 * ------------------------------------------
 * It bypasses SECURITY-RULE EVALUATION. It does NOT bypass Firestore SERVICE limits: 500 writes per
 * batch, 1 MiB per document, ~10 MiB per request. This function therefore publishes atomically inside
 * those limits and REFUSES anything larger rather than splitting it into a partially visible plan.
 * Every check the rules perform for a client write is performed here explicitly, because nothing is
 * enforcing them any more.
 *
 * THE REVISION PROTOCOL (FD-17) IS ENFORCED HERE, ONCE, INSIDE A TRANSACTION
 * ------------------------------------------------------------------------
 * Read the parent in the transaction, compare `expectedRevision` with what is stored, and only then
 * write. `expectedRevision === 0` is accepted ONLY when the parent is absent or is itself revision 0,
 * so an unversioned caller cannot overwrite a live plan while a legacy document can still be
 * initialised exactly once.
 */
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { getFirestore, FieldValue, Timestamp } from 'firebase-admin/firestore';

/** Created lazily by the Admin SDK; no credentials are read at import time. */
const db = getFirestore();

/** Firestore rejects a batch above 500 writes, so one parent + 499 sessions is the atomic ceiling. */
const MAX_BATCH_WRITES = 500;
const MAX_ATOMIC_SESSIONS = MAX_BATCH_WRITES - 1;

/** Bounds memory: a caller cannot stream an arbitrarily large array into the function. */
const MAX_SESSIONS_IN_REQUEST = 4000;

/** The roll-up scans 30 days, so evidence older than that cannot affect any metric it computes. */
const EVIDENCE_BACKFILL_DAYS = 30;

const COLLECTIONS = {
  plans: 'studyPlans',
  sessions: 'sessions',
  events: 'activityEvents',
  /**
   * Durable idempotency records, one document per `operationId`.
   *
   * OUTSIDE the plan on purpose: `lastOperationId` on the plan document failed the moment a LATER write
   * overwrote it, or the plan was deleted — the retry then looked like a fresh operation and the whole
   * mutation was applied twice. A record that outlives the plan it describes is the only kind that can
   * answer "did this already happen?" after a deletion.
   */
  operations: 'studyPlanOperations',
} as const;

/** Evidence-bearing sessions, read from the stored subcollection rather than from the request. */
function storedSessionsForEvidence(
  snapshot: { docs: Array<{ id: string; data: () => Record<string, unknown> }> },
): SessionPayload[] {
  return snapshot.docs.map((doc) => {
    const data = doc.data();
    return {
      id: doc.id,
      subject: String(data.subject ?? ''),
      estimatedMinutes: Number(data.estimatedMinutes ?? 0),
      scheduledAt: Number(data.scheduledAt ?? 0),
      status: String(data.status ?? 'pending'),
      completedAt: typeof data.completedAt === 'number' ? data.completedAt : null,
      storedStatus: null,
    } as SessionPayload;
  });
}

/** One session as the client sends it. Validated field by field; never trusted. */
interface SessionPayload {
  id: string;
  subject: string;
  estimatedMinutes: number;
  scheduledAt: number;
  status: string;
  startedAt?: number | null;
  completedAt?: number | null;
  storedStatus?: string | null;
}

interface PublishRequest {
  /** Stable id for THIS logical mutation. Retries reuse it; the server dedupes on it. */
  operationId: string;
  planId: string;
  expectedRevision: number;
  intent: 'publish' | 'delete';
  plan?: {
    input: Record<string, unknown>;
    createdAt?: number;
    updatedAt?: number;
    sessions: SessionPayload[];
  };
}

/** A refusal the client can act on, distinct from an unexpected failure. */
function refuse(code: string, message: string): never {
  throw new HttpsError('failed-precondition', `${code}: ${message}`);
}

function invalid(message: string): never {
  throw new HttpsError('invalid-argument', message);
}

function assertOperationId(value: unknown): string {
  // Idempotency depends on this being present and stable: without it a retry is indistinguishable
  // from a second legitimate mutation, and the plan would be published twice.
  if (typeof value !== 'string' || value.length < 8 || value.length > 128) {
    invalid('operationId must be a string of 8…128 characters');
  }
  return value;
}

function assertRevision(value: unknown): number {
  if (typeof value !== 'number' || !Number.isInteger(value) || value < 0) {
    invalid('expectedRevision must be a non-negative integer');
  }
  return value;
}

function assertPlanId(value: unknown): string {
  if (typeof value !== 'string' || value.length === 0 || value.includes('/')) {
    invalid('planId must be a non-empty document id');
  }
  return value;
}

function assertSeconds(value: unknown, field: string, required: boolean): number | null {
  if (value === undefined || value === null) {
    if (required) invalid(`${field} is required`);
    return null;
  }
  if (typeof value !== 'number' || !Number.isFinite(value)) invalid(`${field} must be a number`);
  return value as number;
}

function assertSession(raw: unknown, index: number): SessionPayload {
  if (typeof raw !== 'object' || raw === null) invalid(`sessions[${index}] must be an object`);
  const s = raw as Record<string, unknown>;

  // IDENTITY IS REQUIRED AND NAMED because the evidence id is derived from it. A blank id would make
  // two sessions indistinguishable and collapse two evidence records into one.
  if (typeof s.id !== 'string' || s.id.length === 0 || s.id.includes('/')) {
    invalid(`sessions[${index}].id must be a non-empty document id`);
  }
  if (typeof s.subject !== 'string' || s.subject.length === 0) {
    invalid(`sessions[${index}].subject must be a non-empty string`);
  }
  if (typeof s.estimatedMinutes !== 'number' || !Number.isInteger(s.estimatedMinutes) || s.estimatedMinutes <= 0) {
    invalid(`sessions[${index}].estimatedMinutes must be a positive integer`);
  }
  if (!['pending', 'completed', 'skipped', 'missed'].includes(String(s.status))) {
    invalid(`sessions[${index}].status is not a known state`);
  }
  assertSeconds(s.scheduledAt, `sessions[${index}].scheduledAt`, true);
  assertSeconds(s.startedAt, `sessions[${index}].startedAt`, false);
  assertSeconds(s.completedAt, `sessions[${index}].completedAt`, false);

  return {
    id: s.id as string,
    subject: s.subject as string,
    estimatedMinutes: s.estimatedMinutes as number,
    scheduledAt: s.scheduledAt as number,
    status: String(s.status),
    startedAt: (s.startedAt ?? null) as number | null,
    completedAt: (s.completedAt ?? null) as number | null,
    storedStatus: (s.storedStatus ?? null) as string | null,
  };
}

/** The session document, in the schema `StudyPlanFirestoreMapper+Sessions.swift` already writes. */
function sessionDocument(session: SessionPayload): Record<string, unknown> {
  const document: Record<string, unknown> = {
    subject: session.subject,
    estimatedMinutes: session.estimatedMinutes,
    scheduledAt: session.scheduledAt,
    status: session.storedStatus ?? session.status,
  };
  // Omitted when unknown, exactly as the client writes it: an epoch date would read as "started".
  if (session.startedAt !== null && session.startedAt !== undefined) {
    document.startedAt = session.startedAt;
  }
  if (session.completedAt !== null && session.completedAt !== undefined) {
    document.completedAt = session.completedAt;
  }
  return document;
}

/** Completed sessions that also carry a completion instant are the ones that constitute evidence. */
function evidenceSessions(sessions: SessionPayload[]): SessionPayload[] {
  return sessions.filter(
    (s) => (s.status === 'completed' || s.storedStatus !== null) && s.completedAt !== null,
  );
}

/** Durable evidence id — the same derivation F06 uses on the client, so a retry lands on one document. */
function evidenceId(planId: string, sessionId: string): string {
  return `session-${planId}-${sessionId}`;
}

export interface PublishResult {
  revision: number;
  publishedSessions: number;
  archivedEvidence: number;
  /** True when the operation had already been applied and nothing was written again. */
  replayed: boolean;
}

export const publishStudyPlan = onCall(
  { enforceAppCheck: true, timeoutSeconds: 300 },
  async (request): Promise<PublishResult> => {
    const uid = request.auth?.uid;
    if (!uid) throw new HttpsError('unauthenticated', 'Sign-in required');

    const body = (request.data ?? {}) as Partial<PublishRequest>;
    const operationId = assertOperationId(body.operationId);
    const planId = assertPlanId(body.planId);
    const expectedRevision = assertRevision(body.expectedRevision);
    const intent = body.intent ?? 'publish';
    if (intent !== 'publish' && intent !== 'delete') invalid('intent must be publish or delete');

    // ── VALIDATE EVERYTHING BEFORE TOUCHING FIRESTORE ───────────────────────────────────────────
    // A malformed request should cost one rejection, not a half-read plan.
    let sessions: SessionPayload[] = [];
    if (intent === 'publish') {
      const raw = body.plan?.sessions;
      if (!Array.isArray(raw)) invalid('plan.sessions must be an array');
      if (raw.length > MAX_SESSIONS_IN_REQUEST) invalid(`plan.sessions exceeds ${MAX_SESSIONS_IN_REQUEST}`);
      if (raw.length > MAX_ATOMIC_SESSIONS) {
        // REFUSED, NOT SPLIT. Publishing half a week would leave the student looking at a schedule
        // that is neither the old one nor the new one, with nothing in the app able to tell.
        refuse(
          'plan-too-large-for-atomic-publication',
          `${raw.length} sessions exceed the ${MAX_ATOMIC_SESSIONS} that fit in one atomic commit`,
        );
      }
      const seen = new Set<string>();
      sessions = raw.map((rawSession, index) => {
        const parsed = assertSession(rawSession, index);
        // Duplicate ids would make one evidence document stand for two sessions.
        if (seen.has(parsed.id)) invalid(`duplicate session id ${parsed.id}`);
        seen.add(parsed.id);
        return parsed;
      });
    }

    const planRef = db.collection(COLLECTIONS.plans).doc(planId);
    const sessionsRef = planRef.collection(COLLECTIONS.sessions);

    // ── THE STORED SET IS READ INSIDE THE TRANSACTION (release-blocking fix) ─────────────────────
    // It used to be read before the transaction opened, so the delete set was computed from a snapshot
    // another writer could already have invalidated — the read did not participate in the transaction's
    // consistency guarantees. `tx.get(query)` keeps the read and the writes in one serialisable unit,
    // so the delete set describes the subcollection as it is at commit.
    //
    // A client-supplied `deletedSessionIds` is NEVER consulted: the delete set is a fact about the
    // database, not a claim by the caller.
    const incoming = new Map(sessions.map((s) => [s.id, s]));

    // ── ONE TRANSACTION: ownership, idempotency, revision, evidence and every write ──────────────
    const nowSeconds = Date.now() / 1000;

    return db.runTransaction(async (tx): Promise<PublishResult> => {
      const parentSnap = await tx.get(planRef);
      const parent = parentSnap.exists ? parentSnap.data() ?? null : null;

      // Durable idempotency, read in the same transaction as the writes it protects.
      const operationRef = db.collection(COLLECTIONS.operations).doc(operationId);
      const operationSnap = await tx.get(operationRef);
      if (operationSnap.exists) {
        // The same logical mutation, already committed — including one whose client crashed before it
        // learned the outcome. Return the recorded answer; write nothing again.
        const recorded = operationSnap.data() ?? {};
        return {
          revision: Number(recorded.revision ?? 0),
          publishedSessions: 0,
          archivedEvidence: 0,
          replayed: true,
        };
      }

      // OWNERSHIP, checked on the document that is actually about to change.
      if (parent && typeof parent.ownerUid === 'string' && parent.ownerUid !== uid) {
        throw new HttpsError('permission-denied', 'not-owner');
      }

      // ── THE STORED SUBCOLLECTION, READ INSIDE THE TRANSACTION ───────────────────────────────────
      const storedSnapshot = await tx.get(sessionsRef);
      const storedIds = storedSnapshot.docs.map((doc) => doc.id);
      const removedIds = storedIds.filter((id) => !incoming.has(id));

      // COUNT EVERY ACTUAL WRITE. The previous version assumed 499 sessions always fit, but archived
      // evidence and the delete set are writes too, so a plan that passed the request-size check could
      // still exceed the transaction ceiling. This counts what will really be written and refuses
      // BEFORE any of it lands.
      const evidenceCount = evidenceSessions(
        intent === 'delete' ? storedSessionsForEvidence(storedSnapshot) : sessions,
      ).length;
      const totalWrites = intent === 'delete'
        ? storedIds.length + evidenceCount + 2   // sessions, evidence, parent, operation record
        : 1 + sessions.length + removedIds.length + evidenceCount + 1;
      if (totalWrites > MAX_BATCH_WRITES) {
        refuse(
          'publication-too-large',
          `${totalWrites} writes exceed the ${MAX_BATCH_WRITES}-write atomic ceiling`,
        );
      }

      const storedRevision =
        parent && Number.isInteger(parent.revision) ? Number(parent.revision) : 0;
      // REVISION-ZERO PROTECTION: 0 matches nothing, or another 0. It can never match a live plan.
      const isCurrent =
        expectedRevision === storedRevision || (expectedRevision === 0 && storedRevision === 0);
      if (!isCurrent) {
        throw new HttpsError(
          'aborted',
          `stale-write: expected ${expectedRevision}, stored ${storedRevision}`,
        );
      }
      const nextRevision = storedRevision + 1;

      let archived = 0;
      const archive = (sessions: SessionPayload[]): number => {
        let count = 0;
        for (const session of evidenceSessions(sessions)) {
          const completedAt = session.completedAt as number;
          // The completion instant is CLIENT-REPORTED, so it is bounded here: it cannot be in the
          // future, and it cannot reach back further than the roll-up window. That is what stops a
          // caller from minting activity for a period no metric can honestly cover.
          if (completedAt > nowSeconds) {
            refuse('completion-in-future', `session ${session.id} claims a future completion`);
          }
          if (completedAt < nowSeconds - EVIDENCE_BACKFILL_DAYS * 86_400) {
            refuse(
              'completion-too-old',
              `session ${session.id} predates the ${EVIDENCE_BACKFILL_DAYS}-day evidence window`,
            );
          }
          const document: Record<string, unknown> = {
            uid,
            // The ACTIVITY DATE: when the student said they finished. Not the planned slot.
            at: Timestamp.fromMillis(Math.round(completedAt * 1000)),
            items: 1,
            kind: 'studySessionCompleted',
            planId,
            sessionId: session.id,
            subject: session.subject,
            estimatedMinutes: session.estimatedMinutes,
            // WHAT THIS RECORD ACTUALLY IS. A bounded, client-reported completion date is still
            // SELF-REPORTED: it proves the student said they finished, not that study was measured.
            // Nothing here is verified duration, and this field is what stops a later reader treating
            // it as such.
            evidenceSource: 'selfReportedCompletion',
            // AUTHORITATIVE recording time, taken from the server clock. The client cannot influence
            // it, so "when this became evidence" is a fact rather than a claim.
            recordedAt: FieldValue.serverTimestamp(),
            // NO `minutes`, NO `measuredMinutes`. A completion is not a measurement, and the roll-up
            // sums `minutes` — writing either here would report planned time as studied time.
          };
          // Deterministic id: a retry, a replay or a re-archive lands on the SAME document.
          tx.set(db.collection(COLLECTIONS.events).doc(evidenceId(planId, session.id)), document);
          count += 1;
        }
        return count;
      };

      if (intent === 'delete') {
        // EVIDENCE FIRST, IN THE SAME COMMIT. The scheduling records cannot disappear before their
        // record of study exists, and the transcript either contains both halves or neither.
        archived = archive(storedSessionsForEvidence(storedSnapshot));
        for (const id of storedIds) tx.delete(sessionsRef.doc(id));
        tx.delete(planRef);
        // THE RECORD OUTLIVES THE PLAN, which is the whole point: a retry after this deletion must
        // still be recognised as the same operation.
        tx.set(operationRef, {
          uid,
          planId,
          operationId,
          intent,
          payload: intent === 'delete' ? null : body.plan,
          revision: nextRevision,
          at: nowSeconds,
        });
        return {
          revision: nextRevision,
          publishedSessions: 0,
          archivedEvidence: archived,
          replayed: false,
        };
      }

      archived = archive(sessions);

      const plan = body.plan!;
      tx.set(
        planRef,
        {
          ownerUid: uid,
          input: plan.input,
          createdAt: plan.createdAt ?? parent?.createdAt ?? nowSeconds,
          updatedAt: plan.updatedAt ?? nowSeconds,
          revision: nextRevision,
        },
        { merge: true },
      );

      // The durable idempotency record, written in the same commit as the mutation it describes. It
      // does NOT live on the plan: a later write would overwrite it, and a deletion would remove it,
      // and a retry would then be applied twice.
      tx.set(operationRef, {
        uid,
        planId,
        operationId,
        intent,
        payload: body.plan,
        revision: nextRevision,
        at: nowSeconds,
      });

      for (const session of sessions) {
        tx.set(sessionsRef.doc(session.id), sessionDocument(session), { merge: true });
      }
      // The delete set was computed from the STORE, not from the caller.
      for (const id of removedIds) tx.delete(sessionsRef.doc(id));

      return {
        revision: nextRevision,
        publishedSessions: sessions.length,
        archivedEvidence: archived,
        replayed: false,
      };
    });
  },
);
