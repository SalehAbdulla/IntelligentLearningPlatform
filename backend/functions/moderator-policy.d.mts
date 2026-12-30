export interface AuthModeratorCandidate {
  uid: string;
  displayName?: string;
  disabled?: boolean;
  customClaims?: Record<string, unknown>;
}

export interface ModeratorMemberRecord {
  uid: string;
  role?: unknown;
  isSystemAdmin?: unknown;
  memberId?: unknown;
}

export function normalizeGroupSubject(subject: string): string;
export function stableGroupId(ownerUid: string, subject: string): string;
export function isEligibleModerator(user: AuthModeratorCandidate, ownerUid: string): boolean;
export function eligibleModerators(
  users: AuthModeratorCandidate[],
  ownerUid: string,
): Array<{ uid: string; displayName: string }>;
export function resolveModeratorAssignment(input: {
  ownerUid: string;
  parentModeratorUid?: string;
  moderatorDocuments: ModeratorMemberRecord[];
  eligibleUids: Set<string>;
  fallbackUid?: string;
  allowRepairInvalidParent?: boolean;
}): { moderatorUid: string; demoteUids: string[] };
