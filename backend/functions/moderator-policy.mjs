import { createHash } from 'node:crypto';

export function normalizeGroupSubject(subject) {
  return subject.normalize('NFC').trim().toLowerCase();
}

export function stableGroupId(ownerUid, subject) {
  const identity = `${ownerUid}\0${normalizeGroupSubject(subject)}`;
  return `g_${createHash('sha256').update(identity, 'utf8').digest('hex')}`;
}

export function isEligibleModerator(user, ownerUid) {
  return user.uid !== ownerUid
    && user.disabled !== true
    && user.customClaims?.role === 'admin';
}

export function eligibleModerators(users, ownerUid) {
  return users
    .filter((user) => isEligibleModerator(user, ownerUid))
    .map((user) => ({ uid: user.uid, displayName: user.displayName || 'StudyForge Admin' }))
    .sort((a, b) => a.uid.localeCompare(b.uid));
}

export function resolveModeratorAssignment({
  ownerUid,
  parentModeratorUid,
  moderatorDocuments,
  eligibleUids,
  fallbackUid,
  allowRepairInvalidParent = false,
}) {
  const validDocuments = moderatorDocuments.filter((document) =>
    document.uid !== ownerUid
    && eligibleUids.has(document.uid)
    && document.role === 'moderator'
    && document.isSystemAdmin === true
    && document.memberId === document.uid
  );
  const validParent = validDocuments.find((document) => document.uid === parentModeratorUid);

  if (parentModeratorUid && !validParent && !allowRepairInvalidParent) {
    throw new Error('Existing moderator assignment is invalid; migration is required.');
  }
  if (validDocuments.length > 1) {
    throw new Error('Multiple valid moderator assignments conflict and require manual resolution.');
  }

  const moderatorUid = validParent?.uid ?? validDocuments[0]?.uid ?? fallbackUid;
  if (!moderatorUid || moderatorUid === ownerUid || !eligibleUids.has(moderatorUid)) {
    throw new Error('No eligible non-owner moderator is available.');
  }

  return {
    moderatorUid,
    demoteUids: moderatorDocuments
      .filter((document) => document.uid !== moderatorUid)
      .map((document) => document.uid),
  };
}
