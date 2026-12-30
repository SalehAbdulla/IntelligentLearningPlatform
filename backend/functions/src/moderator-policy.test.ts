import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  eligibleModerators,
  isEligibleModerator,
  resolveModeratorAssignment,
  stableGroupId,
} from '../moderator-policy.mjs';

const activeAdmin = (uid: string) => ({
  uid,
  displayName: uid,
  disabled: false,
  customClaims: { role: 'admin' },
});

const moderatorDocument = (uid: string) => ({
  uid,
  role: 'moderator',
  isSystemAdmin: true,
  memberId: uid,
});

describe('F016 moderator policy', () => {
  it('excludes the owner, disabled accounts and non-admin claims', () => {
    const eligible = eligibleModerators([
      activeAdmin('owner'),
      activeAdmin('z-admin'),
      { ...activeAdmin('disabled'), disabled: true },
      { ...activeAdmin('student'), customClaims: { role: 'student' } },
    ], 'owner');

    assert.deepEqual(eligible.map(({ uid }) => uid), ['z-admin']);
    assert.equal(isEligibleModerator(activeAdmin('owner'), 'owner'), false);
    assert.deepEqual(eligibleModerators([activeAdmin('owner')], 'owner'), []);
  });

  it('rejects a previously assigned account after it is disabled or loses its admin claim', () => {
    assert.equal(isEligibleModerator({ ...activeAdmin('admin-a'), disabled: true }, 'owner'), false);
    assert.equal(isEligibleModerator({
      ...activeAdmin('admin-a'),
      customClaims: { role: 'student' },
    }, 'owner'), false);
  });

  it('uses a stable logical group ID across process/view-model restarts', () => {
    const first = stableGroupId('owner', '  Databases ');
    const recreatedViewModel = stableGroupId('owner', 'databases');

    assert.equal(first, recreatedViewModel);
    assert.notEqual(first, stableGroupId('another-owner', 'databases'));
    assert.notEqual(first, stableGroupId('owner', 'Operating Systems'));
  });

  it('retains the valid parent assignment and demotes a stale moderator role', () => {
    const assignment = resolveModeratorAssignment({
      ownerUid: 'owner',
      parentModeratorUid: 'admin-a',
      moderatorDocuments: [moderatorDocument('admin-a'), moderatorDocument('former-admin')],
      eligibleUids: new Set(['admin-a', 'admin-b']),
      fallbackUid: 'admin-b',
    });

    assert.deepEqual(assignment, {
      moderatorUid: 'admin-a',
      demoteUids: ['former-admin'],
    });
  });

  it('does not silently demote a second valid moderator even when the parent selects one', () => {
    assert.throws(() => resolveModeratorAssignment({
      ownerUid: 'owner',
      parentModeratorUid: 'admin-a',
      moderatorDocuments: [moderatorDocument('admin-a'), moderatorDocument('admin-b')],
      eligibleUids: new Set(['admin-a', 'admin-b']),
      fallbackUid: 'admin-a',
    }), /Multiple valid moderator assignments/);
  });

  it('does not choose between two valid moderators when no valid parent breaks the tie', () => {
    assert.throws(() => resolveModeratorAssignment({
      ownerUid: 'owner',
      moderatorDocuments: [moderatorDocument('admin-a'), moderatorDocument('admin-b')],
      eligibleUids: new Set(['admin-a', 'admin-b']),
      fallbackUid: 'admin-a',
    }), /Multiple valid moderator assignments/);
  });

  it('does not silently reuse an invalid existing parent assignment', () => {
    assert.throws(() => resolveModeratorAssignment({
      ownerUid: 'owner',
      parentModeratorUid: 'disabled-admin',
      moderatorDocuments: [moderatorDocument('disabled-admin')],
      eligibleUids: new Set(['active-admin']),
      fallbackUid: 'active-admin',
    }), /Existing moderator assignment is invalid/);
  });

  it('permits migration repair of stale roles while retaining other member data', () => {
    const assignment = resolveModeratorAssignment({
      ownerUid: 'owner',
      parentModeratorUid: 'disabled-admin',
      moderatorDocuments: [moderatorDocument('disabled-admin')],
      eligibleUids: new Set(['active-admin']),
      fallbackUid: 'active-admin',
      allowRepairInvalidParent: true,
    });

    assert.deepEqual(assignment, {
      moderatorUid: 'active-admin',
      demoteUids: ['disabled-admin'],
    });
  });
});
