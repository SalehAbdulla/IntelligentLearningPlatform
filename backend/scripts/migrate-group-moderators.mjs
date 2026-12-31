import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import {
  eligibleModerators,
  isEligibleModerator,
  resolveModeratorAssignment,
} from '../functions/moderator-policy.mjs';

/**
 * Idempotent migration: assign one real system admin as moderator for every group.
 *
 * Safe behavior:
 * - A valid existing moderator is preserved.
 * - Missing/invalid assignments are repaired only with an account whose custom claim role is 'admin'.
 * - Groups with no owner UID are reported and skipped.
 * - Conflicting/stale moderator roles are changed to ordinary member roles; all documents and
 *   non-moderation member fields are retained.
 */

initializeApp({ credential: applicationDefault() });
const auth = getAuth();
const db = getFirestore();

const dryRun = process.argv.includes('--dry-run');

async function allAuthUsers() {
  const users = [];
  let nextPageToken;

  do {
    const page = await auth.listUsers(1000, nextPageToken);
    users.push(...page.users);
    nextPageToken = page.pageToken;
  } while (nextPageToken);

  return users;
}

const authUsers = await allAuthUsers();

const snapshot = await db.collection('groups').get();
const report = {
  scanned: snapshot.size,
  alreadyValid: 0,
  migrated: 0,
  skipped: 0,
};

for (const groupDoc of snapshot.docs) {
  const data = groupDoc.data();
  const ownerUid = typeof data.ownerUid === 'string' ? data.ownerUid : '';
  const moderators = eligibleModerators(authUsers, ownerUid);
  if (!moderators.length) {
    report.skipped += 1;
    console.log(`SKIP ${groupDoc.id}: no enabled admin other than owner ${ownerUid}`);
    continue;
  }

  try {
    await auth.getUser(ownerUid);
  } catch (error) {
    if (error.code === 'auth/user-not-found') {
      report.skipped += 1;
      console.log(`SKIP ${groupDoc.id}: owner account ${ownerUid} does not exist`);
      continue;
    }
    throw error;
  }

  const result = await db.runTransaction(async (tx) => {
    const [currentGroup, members] = await Promise.all([
      tx.get(groupDoc.ref),
      tx.get(groupDoc.ref.collection('members')),
    ]);
    if (!currentGroup.exists || currentGroup.get('ownerUid') !== ownerUid) {
      return { status: 'skip', reason: 'group changed or ownerUid no longer matches' };
    }

    const moderatorDocs = members.docs
      .filter((member) => member.get('role') === 'moderator')
      .map((member) => ({
        uid: member.id,
        role: member.get('role'),
        isSystemAdmin: member.get('isSystemAdmin'),
        memberId: member.get('memberId'),
      }));
    if (moderatorDocs.length > 450) {
      return { status: 'skip', reason: 'too many moderator documents; manual cleanup required' };
    }

    let assignment;
    try {
      assignment = resolveModeratorAssignment({
        ownerUid,
        parentModeratorUid: currentGroup.get('moderatorUid'),
        moderatorDocuments: moderatorDocs,
        eligibleUids: new Set(moderators.map((admin) => admin.uid)),
        fallbackUid: moderators[0].uid,
        allowRepairInvalidParent: true,
      });
    } catch (error) {
      return { status: 'skip', reason: error instanceof Error ? error.message : 'ambiguous moderator data' };
    }

    const moderatorUid = assignment.moderatorUid;
    let selectedAuthUser;
    try {
      selectedAuthUser = await auth.getUser(moderatorUid);
    } catch (error) {
      if (error.code === 'auth/user-not-found') {
        return { status: 'skip', reason: `moderator account ${moderatorUid} no longer exists` };
      }
      throw error;
    }
    if (!isEligibleModerator({
      uid: selectedAuthUser.uid,
      disabled: selectedAuthUser.disabled,
      customClaims: selectedAuthUser.customClaims,
    }, ownerUid)) {
      return { status: 'skip', reason: `moderator account ${moderatorUid} is no longer an enabled admin` };
    }

    const alreadyValid = currentGroup.get('moderatorUid') === moderatorUid
      && assignment.demoteUids.length === 0
      && members.docs.some((member) => member.id === moderatorUid
        && member.get('role') === 'moderator'
        && member.get('isSystemAdmin') === true
        && member.get('memberId') === assignment.moderatorUid)
      && members.docs.some((member) => member.id === ownerUid);
    if (alreadyValid) return { status: 'valid', moderatorUid };

    if (dryRun) {
      return { status: 'dry-run', moderatorUid, demoteUids: assignment.demoteUids };
    }

    const ownerRef = groupDoc.ref.collection('members').doc(ownerUid);
    const moderatorRef = groupDoc.ref.collection('members').doc(moderatorUid);
    const moderatorMember = members.docs.find((member) => member.id === moderatorUid);
    const ownerMember = members.docs.find((member) => member.id === ownerUid);
    const memberUids = new Set(
      Array.isArray(currentGroup.get('memberUids')) ? currentGroup.get('memberUids') : [],
    );
    memberUids.add(ownerUid);
    memberUids.add(moderatorUid);
    const now = FieldValue.serverTimestamp();

    tx.set(groupDoc.ref, {
      moderatorUid,
      memberUids: [...memberUids],
      updatedAt: now,
    }, { merge: true });
    tx.set(ownerRef, {
      role: 'member',
      isOwner: true,
      isOnline: ownerMember?.get('isOnline') ?? false,
      memberId: ownerUid,
      displayName: ownerMember?.get('displayName')
        ?? (typeof currentGroup.get('ownerName') === 'string' ? currentGroup.get('ownerName') : 'Group Owner'),
      updatedAt: now,
    }, { merge: true });

    for (const staleUid of assignment.demoteUids) {
      if (staleUid !== ownerUid) {
        tx.set(groupDoc.ref.collection('members').doc(staleUid), {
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
      tx.set(moderatorRef, {
        role: 'moderator',
        isSystemAdmin: true,
        isOwner: false,
        isOnline: moderatorMember?.get('isOnline') ?? false,
        memberId: moderatorUid,
        displayName: moderatorMember?.get('displayName') ?? selectedAuthUser.displayName ?? 'StudyForge Admin',
        updatedAt: now,
      }, { merge: true });
    }

    return { status: 'migrated', moderatorUid, demoteUids: assignment.demoteUids };
  });
  if (result.status === 'valid') {
    report.alreadyValid += 1;
    continue;
  }
  if (result.status === 'skip') {
    report.skipped += 1;
    console.log(`SKIP ${groupDoc.id}: ${result.reason}`);
    continue;
  }
  if (result.status === 'dry-run') {
    report.migrated += 1;
    console.log(`DRY-RUN ${groupDoc.id}: moderatorUid=${result.moderatorUid}; demote stale roles=${result.demoteUids.join(',') || 'none'}`);
    continue;
  }

  report.migrated += 1;
  console.log(`MIGRATED ${groupDoc.id}: moderatorUid=${result.moderatorUid}; demoted stale roles=${result.demoteUids.join(',') || 'none'}`);
}

console.log(JSON.stringify(report, null, 2));
