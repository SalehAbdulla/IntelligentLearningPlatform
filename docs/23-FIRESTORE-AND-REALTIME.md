# 23, Firestore data layer and realtime

> Written **29 Nov 2026** by M1. Companion to [doc 21](21-FINAL-SPRINT-PLAN.md) §G3, which sets the
> order; this document sets the **how**, so eleven collections can be built by five people without
> eleven different designs.

---

## 1. The two decisions

### D33 · "Realtime" is Firestore snapshot listeners, not a new Firebase product

The request was to "add the realtime package in Firebase". Three facts decide the shape:

| Fact | Evidence |
|---|---|
| The project links **only** `FirebaseAuth`, `FirebaseFirestore`, `FirebaseFunctions` | `project.pbxproj` product references |
| Adding `FirebaseDatabase` means editing `*.xcodeproj` | `tools/check-lane.sh` FORBIDDEN list, every member including the owner |
| Firestore already delivers realtime, offline cache and the same rules | `addSnapshotListener`, unused in the app today |

So: **`addSnapshotListener`, wrapped in an `AsyncStream`, behind a protocol.** No new package, no
project edit, no second rules file, no second data model, one bill.

| | Firestore listeners (chosen) | Realtime Database (rejected here) |
|---|---|---|
| New dependency | none | `FirebaseDatabase` + `pbxproj` edit |
| Security rules | existing `firestore.rules`, already tested | new `database.rules.json`, untested |
| Offline | built-in persistent cache | separate persistence model |
| Data model | one | two — the same object in two shapes |
| When it *would* be right | — | presence, typing indicators, >100 ops/sec on one node |

**What would change this decision:** if the live group quiz needed sub-100 ms presence at scale,
RTDB would earn its place. With one group of five on a campus network, it would cost a project edit
and a duplicate model to save a few hundred milliseconds nobody can measure.

### D34 · One data-layer pattern, applied per collection

```
View → ViewModel → Store (actor) → Mapper (pure) → Firestore
                        ↑
             File*Store stays as the offline fallback
```

| Piece | Rule |
|---|---|
| `*FirestoreMapper` | **pure Foundation** — `[String: Any]` ⇄ domain. No Firebase import, so it is unit-tested with no project, no emulator, no SDK (the test target links no Firebase product, docs/04 §8) |
| Dates | `timeIntervalSince1970` as `Double`, following `BookmarkFirestoreMapper`, so every field stays Foundation-typed |
| `*Store` | an `actor` behind the **existing** protocol. `Firestore.firestore()` reached lazily on first use, never in `init` (a test host has no `FirebaseApp`) |
| Scoping | every read and write filtered by `ownerUid` from `AuthService.currentSession()?.id`; rules enforce the same server-side |
| Streaming (only where needed) | `func stream() -> AsyncStream<[T]>`: one `addSnapshotListener`, cancelled on termination |
| Selection | `AppContainer.live()` picks the Firestore store; the `File*Store` remains for offline and for tests |

### Cache settings: no code change needed — checked, not assumed

The plan said this work would "switch on the persistent cache". Reading `FirebaseBootstrap` shows
that is **already true for real builds**: `MemoryCacheSettings()` is set **only inside
`connectEmulators()`**, so the emulator path keeps memory (correct — test data must not survive a
run) while a real-project build keeps Firestore's default, which is the persistent SQLite cache.
Offline reads therefore already survive a relaunch. Recorded here so nobody later "fixes" the
emulator setting to persistent and starts leaking seeded data between runs.

---

## 2. Which surfaces actually need realtime

Realtime is a cost and a complexity, so it is granted per surface, not globally:

| Surface | Needs live? | Why | Port |
|---|---|---|---|
| F09 live group quiz (leaderboard, answers) | **yes** | the feature *is* synchronisation | `LiveQuizStreaming` |
| F16 group chat + moderation banner | **yes** | a message that needs pull-to-refresh is not chat | `GroupChatStreaming` |
| F08 shared folder activity | yes, low priority | members see each other's additions | `FolderActivityStreaming` |
| Everything else (library, summaries, decks, quizzes, plans, progress, admin) | **no** | one read on appear is cheaper, simpler and indistinguishable to the user | — |

Three listeners, each attached only while its screen is visible. A listener left attached in a tab
nobody is looking at is the most common way a free-tier Firestore bill appears.

---

## 3. The eleven collections, in build order

| # | Collection | Shape | Owner | Store | Stream | Effort |
|---|---|---|---|---|---|---|
| 1 | `materials` ✅ **built** | flat + `textHash`, `storagePath` (D29) | M1 | `FirestoreMaterialStore` | no | 5 h |
| 2 | `summaries` | flat, provenance map | M2 | `FirestoreSummaryStore` | no | 4 h |
| 3 | `decks` + `cards` | parent + subcollection | M2 | `FirestoreDeckStore` | no | 7 h |
| 4 | `quizzes` + `questions` | parent + subcollection | M2 | `FirestoreQuizStore` | no | 7 h |
| 5 | `studyPlans` + `sessions` | parent + subcollection | M3 | `FirestoreStudyPlanStore` | no | 7 h |
| 6 | `folders` + `items`/`members` | parent + 2 subcollections | M4 | `FirestoreFolderStore` | activity only | 7 h |
| 7 | `groups` + `members`/`messages` | parent + 2 subcollections | M5 | `FirestoreGroupStore` | chat yes | 8 h |
| 8 | `liveSessions` + `answers` | parent + subcollection | M4/M5 | `FirestoreLiveQuizStore` | **yes** | 8 h |
| 9 | `progress` + `topicMastery` + `aiUsage` | three small docs | M1 | `FirestoreProgressStore` | no | 5 h |
| 10 | `notifications` | flat, owner-scoped | M1 | `FirestoreNotificationStore` | no | 4 h |
| 11 | `courses`, `enrollments`, `reviewQueue` | tutor-side | M2 | `FirestoreCourseStore` | no | 8 h |

**Rule for all eleven:** the protocol does not change. If a migration needs to change a protocol,
that protocol was wrong for a single device too, and that is a separate review with its own decision.

### 3.1 `materials`, built 29 Nov — and the three things checked before claiming it works

| Check | Result |
|---|---|
| Composite index for `ownerUid == uid` ordered by `createdAt desc` | **already present** in `backend/firestore.indexes.json` (line 4), no index change needed |
| `create` allowed | rule needs `ownerUid == uid()` **and** `textHash is string`; the mapper always writes both |
| `update` allowed | rule requires `keeps('createdAt')` and `keeps('byUid')`; `createdAt` is a `let` on `Material`, and `byUid` is always written as the owner, so an edit cannot drift either |
| Read path | `ownerUid` filter matches the rule's `isOwner()`, so the query is provably inside the policy |

What is **not** yet proven: an actual read and write against a live project or the emulator. The
store is written, compiles, and is selected by `AppContainer.live()` when a real project is
configured; that first live exercise is the acceptance test for §4 item 2, and the one-line revert
(`return FileMaterialStore()`) is the escape hatch if it fails under demo pressure.

---

### 3.2 `summaries`, built 1 Dec — the promise the sign-up screen makes

| Check | Result |
|---|---|
| Rules already exist owner-scoped | **yes** — `firestore.rules` §"AI artefacts", `create` requires `ownerUid == uid()`; no rules change needed |
| Rules test: owner creates and reads | **added**, passes (`firestore.rules.test.mjs` §2b) |
| Rules test: another student is denied | **added**, passes |
| Rules test: claiming another `ownerUid` on create is denied | **added**, passes |
| Composite index for `ownerUid == uid` ordered by `createdAt desc` | **added** to `firestore.indexes.json` (11 indexes now) |
| Mapper is pure Foundation | **yes** — `SummaryFirestoreMapper`, 12 tests, no Firebase import |
| `AppContainer.live()` selects it | **yes**, with `FileSummaryStore` still the fallback for emulator/test/no-project |
| Seen in a live project | **not yet** — needs one saved summary from the app; that is the first item of the Sprint 2 human test (docs/26 §5) |

Why this collection is the second one built: the sign-up copy says *only summaries sync*, and until now
that sentence was false — the app wrote JSON. That is a defect no unit test could see, because every
test used `InMemorySummaryStore` and the promise lived only in copy. Two conservative decode defaults
are deliberate: an unknown `confidence` reads as `.low` (so the review flag appears rather than trust),
and an unlabelled `tier` reads as `.onDevice` (so a summary is never presented as having gone to the
cloud).

---

### 3.3 `decks` + `cards`, built 1 Dec — the subcollection case, and the only real logic so far

This is the first collection **pair**: `decks/{id}` holds the metadata, `decks/{id}/cards/{id}` holds the
cards, because a card's back can be long and Firestore caps a document at 1 MiB. The domain keeps
`cards` on the `Deck` (a review session needs all of them), so the store assembles the two halves.

| Check | Result |
|---|---|
| Rules exist for both halves | **yes** — decks are owner-scoped; a card is read and written only through `get(decks/$(deckId)).data.ownerUid == uid()` |
| Rules test: owner creates a deck, reads it | **added**, passes |
| Rules test: owner writes a card into their own deck | **added**, passes |
| Rules test: stranger denied READING a card | **added**, passes |
| Rules test: stranger denied WRITING a card | **added**, passes — the injection case |
| Composite index `ownerUid + updatedAt desc` on decks | **already present** |
| Mapper is pure Foundation | **yes** — `DeckFirestoreMapper`, 11 tests |
| `AppContainer.live()` selects it | **yes**, `FileDeckStore` stays as the offline fallback |
| Seen in a live project | **not yet** — Sprint 2 human-test item 5 |

**The one piece of real logic in the whole data layer is here**, and it is a delete: Firestore does not
cascade, and `add(_:)` only writes. So `FirestoreDeckStore.add` **reconciles** — it reads the stored card
ids, writes the current ones, and deletes the difference — inside one atomic batch. Without that, a card
the student deleted from a deck would silently come back on the next read, and deleting a deck would
leave its cards orphaned in the database forever. Both are invisible in the app and visible in the
console, which is why the console check in docs/26 §5 exists.

Two defaults are deliberate: a missing `dueAt` falls back to `createdAt` (the card surfaces again rather
than hiding), and a missing `aiDrafted` reads as `false` (an unlabelled card never claims a model wrote
it).

---

### 3.4 `quizzes` + `questions` + `quizAttempts`, built 1 Dec — where the rules decide the schema

The domain has one `Quiz` that owns its questions **and** its attempts. Firestore needs three
collections, and the reason is not size — it is policy:

| Part | Where | Why there |
|---|---|---|
| Quiz metadata | `quizzes/{id}` | owner-scoped, exactly like a material |
| Questions (with `correctOptionIndex`) | `quizzes/{id}/questions/{id}` | the **answer key** must be readable only through a readable parent |
| Attempts | `quizAttempts/{id}` (top-level) | **immutable by rule** — `allow update, delete: if false` — because mastery is derived server-side in `topicMastery` |

| Check | Result |
|---|---|
| Rules exist for all three | **yes**, no rules change needed |
| Rules test: owner creates and reads a quiz | **added**, passes |
| Rules test: owner writes a question into their own quiz | **added**, passes |
| Rules test: **stranger denied reading an answer key** | **added**, passes |
| Rules test: attempt create / forged uid / edit-after-the-fact | **already existed**, still pass |
| Indexes: `quizzes(ownerUid, createdAt desc)` + `quizAttempts(quizId, uid, createdAt desc)` | **added** (13 indexes now) |
| Mapper is pure Foundation | **yes** — `QuizFirestoreMapper`, 11 tests |
| `AppContainer.live()` selects it | **yes**, `FileQuizStore` stays as the offline fallback |
| Seen in a live project | **not yet** — Sprint 2 human-test item 5 |

**The consequence that matters is in the write.** Because an attempt is immutable, `add(_:)` may only
*create* attempts it has not seen: writing an existing one — even `merge: true` with identical data — is
an update and is denied. A naive `setData` per attempt would fail the whole batch the second time a
student opened a scorecard, and the app would report "could not save your score" for a score that was
already saved. So the store reads the existing attempt ids first and appends only the new ones.

Two mapper guards are worth naming: an `correctOptionIndex` outside `options` is **rejected** (a question
that cannot be marked would score every student wrong, and a negative index would crash an array
subscript), and a skipped question omits `selectedOptionIndex` rather than writing `0` (which would record
"chose the first option" for a question never answered).

---

### 3.5 `studyPlans` + `sessions`, built 1 Dec — the first collection that meets someone else's code

| Check | Result |
|---|---|
| Rules exist | **yes** — plan owner-scoped; a session is read/written through `get(studyPlans/$(planId)).data.ownerUid == uid()` |
| Rules test: owner creates and reads a plan | **added**, passes |
| Rules test: owner writes a session into their own plan | **added**, passes |
| Rules test: **stranger denied writing a session into another plan** | **added**, passes |
| Index `studyPlans(ownerUid, updatedAt desc)` | **added** (14 indexes now) |
| Mapper is pure Foundation | **yes** — `StudyPlanFirestoreMapper`, 11 tests |
| `AppContainer.live()` selects it | **yes** — and this is where it gets interesting, below |
| Seen in a live project | **not yet** — Sprint 2 human-test item 5 |

**The decorator stays outside — that is the whole point of this collection.** `AppContainer` builds
`ReminderSyncingStudyPlanStore(inner: planStorage, …)`, where `planStorage` is either
`FirestoreStudyPlanStore` or `FileStudyPlanStore`. The decorator writes to its inner store first and only
then reconciles reminders, so it is correct over either. Nothing inside `FirestoreStudyPlanStore` knows
that reminders exist: no scheduler, no notification types, no `reminder-` prefix. That is how M3's lane
keeps working untouched while the storage underneath changes, and it is the pattern for every other
store whose owner also added behaviour.

**Sessions are reconciled, like cards.** A re-plan replaces the week — new session ids — so `add(_:)`
writes the current sessions and deletes the stored ids that are gone, in one atomic batch. Without that,
the student would see last week's sessions *and* this week's on the same screen, and mark a stale block
done.

Three defaults are deliberate: `startedAt` is **omitted** when nil (writing `0` would make every
unstarted session read back as started in 1970, and `isInProgress` would headline it), an unknown
session `status` reads as `.pending` (never `.completed`, which would claim work the student had not
done), and a plan with **no `input`** is rejected outright — a week that cannot be explained or
re-planned is not a plan.

---

### 3.6 `folders` + `members` + `items`, built 2 Dec — the first SHARED data

Every collection before this one was private: `ownerUid == uid()` decided everything. A folder is
readable by a **member**, and the rules express that as the *existence of a document*:

```
function isMember() {
  return signedIn() && exists(/folders/$(folderId)/members/$(uid()));
}
allow read: if isAdmin() || isMember();
```

That one line changes three things, and each is a real decision rather than a translation:

| Consequence | What this implementation does |
|---|---|
| The list query cannot be `ownerUid == uid` | it is `memberUids arrayContains uid`, which returns exactly the folders the rules will allow; the index for it was already declared |
| The owner needs a membership document too | `add` writes `folders/{id}/members/{ownerUid}` in the same batch, or the student creates a folder they can never reopen |
| A member's identity must be a real uid | unresolved people are stored as `invites: [{name, permission}]`, never as a membership document for an invented id |

| Check | Result |
|---|---|
| Rules tests | **6 already existed** (member read, non-member denied, viewer cannot write, commenter can, member cannot promote themselves, member cannot remove the owner) |
| Rules test: **owner without a membership document cannot read their own folder** | **added**, passes |
| Rules test: adding the owner's membership makes it readable | **added**, passes |
| Index `folders(memberUids, updatedAt desc)` | **already present** |
| Mapper is pure Foundation | **yes** — `FolderFirestoreMapper`, 10 tests |
| `AppContainer.live()` selects it | **yes**, `FileFolderStore` stays as the fallback |
| Seen in a live project | **not yet** — docs/26 §5 |

**The known limit, stated rather than hidden:** a folder shared with another person stores their name and
permission but does not yet grant them access, because `FolderMember.id` is a UUID and the rules compare
against a Firebase uid. The invite flow (F12) resolves a name to a uid; until then the folder is "shared,
waiting for the invite". Writing the UUID as a membership document would have made the folder *look*
shared while granting nothing, which is the worse failure of the two, and it is why `memberUids` and the
`members` subcollection contain only identities that really are uids.

---

### 3.7 `groups` + `members` + `messages`, built 2 Dec — where the chat cannot be rewritten

Groups reuse the folder's membership rule and add three constraints of their own. The most useful thing
this collection produced is not code, it is **nine rules tests that did not exist**: the group rules were
the most intricate in the file and had no coverage at all.

| Rule | What it means for the store |
|---|---|
| `exists(groups/{id}/members/{uid()})` | the owner needs `members/{ownerUid}` written with the group, exactly as with folders |
| `messages` create requires `uid == uid()` | the author's uid comes from the session; `GroupMessage` has no uid, so the mapper takes it as a parameter |
| `messages` update only by the author, and refuses `hiddenAt`/`hiddenBy`/`hiddenReason`/`pinnedBy` | **the chat is append-only**: `add` creates unseen messages and never rewrites a stored one |
| no `resources` collection is declared | pinned resources live as an array on the group document, which the group update rule already authorises |
| a moderator member document may not be deleted or demoted, not even by an admin | verified by test, not by reading the rule |

| Check | Result |
|---|---|
| Rules tests for groups | **9 added** (member read, non-member denied, owner create, forged owner denied, message as self, message as someone else denied, author cannot hide/pin own message, moderator cannot be removed, moderator cannot be demoted) |
| Mapper is pure Foundation | **yes**, `GroupFirestoreMapper`, 7 tests |
| `AppContainer.live()` selects it | **yes**, `FileGroupStore` stays as the fallback |
| Seen in a live project | **not yet** |

**Joining by invite code cannot work from the client, and that is now stated in code.** `group(withInviteCode:)`
queries `inviteCode == code`, but a group may be read only by a member, so a student who is not yet in the
group is denied and the query returns nothing for every genuine invitee. The store therefore throws
`.codeNotFound` and the header explains that a real invite needs a callable Cloud Function which resolves
the code server-side and writes the membership. A query that silently returns `nil` would have looked
like a working feature and failed for every user.

**Still deferred on purpose:** the `addSnapshotListener` that D33 calls "realtime". The `GroupStore`
protocol has no listen method, and adding one changes a contract other lanes compile against, so it is a
separate, additive step (a `GroupStream` beside the store) rather than a change smuggled in with the
storage. That is the next commit in this lane, not this one.

---

### 3.8 Two collections that must NOT be migrated the same way (audited 2 Dec)

The pattern has worked seven times, so the temptation is to apply it to the last three areas without
reading their rules. Doing that would have produced two broken features. Both were found by reading the
rules before writing code, which is cheaper than finding them on device.

**`notifications` had no rule at all.** `firestore.indexes.json` declares
`notifications(uid, createdAt)`, and the app has a full `NotificationStore` with a file backing, but
`firestore.rules` had no `match /notifications/...` block. Firestore denies what it does not authorise, so
every client read and write was refused: an inbox migrated to this collection would have been *empty*, and
the error would have looked like "no notifications" rather than a permissions fault. Fixed in this commit:
an owner-scoped rule (`uid == uid()` on read, create, update and delete), with an update that may not move
the document to another uid. Five rules tests now pin it.

**`progress`, `topicMastery` and `aiUsage` are `allow write: if false` on purpose.** They are derived
server-side from `quizAttempts` (docs/05 §2.3), so that a client cannot inflate its own weakness radar.
There is therefore no store to write behind: the correct shape is a **read-only repository**
(`progress/{uid}`, `topicMastery/{uid}/topics`, `aiUsage/{uid}/days`), and any "save my progress" path has
to be a Cloud Function. Writing a `FirestoreProgressStore` that conforms to a write protocol would have
produced a type that compiles, is wired in, and throws on its first write with PERMISSION_DENIED.

**The sequencing rule that follows from this**, added to the merge protocol: *a collection gets its rules,
a rules test and a deployment before its store is wired.* A store selected before the rules are live turns
a working file-backed feature into a runtime permission error, which is exactly the class of defect
(docs/23 §7) this project keeps finding late.

---

### 3.9 `notifications` + `prefs`, built 2 Dec — the inbox that could never have worked

This is the collection where the audit (§3.8) paid for itself twice: it had **no rule**, and the domain
type has **no owner field**, because on device there is only one owner.

| Half | Where it lives | Why |
|---|---|---|
| Inbox | `notifications/{id}` with `uid` | a list: own collection, indexed `(uid, createdAt)` |
| Choices | `users/{uid}/private/prefs` | a private document, `allow read, write: if isSelf(uid)` |

| Check | Result |
|---|---|
| Rules existed | **no** — the collection had an index and no rule, so every read and write was denied. Added and **deployed** 2 Dec (docs/23 §3.8) |
| Rules tests | **5 added** (owner create/read, stranger denied, forged uid denied, mark-read allowed, uid reassignment denied) |
| Index for `markAllRead` | **added** `notifications(uid, isRead)`, because the query filters on two fields |
| Mapper is pure Foundation | **yes**, 7 tests |
| `AppContainer.live()` selects it | **yes**, and the **same instance** is handed to the F06 reminder decorator, so one store serves both |
| Scheduling moved to the cloud | **no, deliberately**: a local notification is scheduled by the OS on one device (`SystemNotificationScheduler`), and only the inbox it mirrors is in the cloud |

**`markAllRead` is a query, not a loop.** It selects the unread documents for this uid and updates them in
batches, so "mark all read" either happens or does not. Reading the inbox and writing each row back would
be N round trips and N chances to stop half-way.

**The preferences default is the interesting test.** Every missing key falls back to
`NotificationPreferences.default`, never to `false`, because a partial document written by an older build
would otherwise silently mute a student's study reminders. That is the same fail-safe direction as the quiz
`status` and the folder `permission`: an unreadable value must never become the permissive one.

---

## 4. Verification, per collection

A collection is done when **all five** hold:

1. The mapper round-trips in a pure test (`document → model → document` equality).
2. The store's happy path is exercised against the **emulator** (a scripted run is acceptable; the
   rules tests below are the automated gate).
3. `backend/rules-tests/firestore.rules.test.mjs` has a positive *and* a negative case for the new
   write path (the owner can write, another uid cannot), and the suite passes.
4. Every new query has an index in `backend/firestore.indexes.json`, or one is added.
5. `AppContainer.live()` selects it, and the `File*Store` still passes its own tests as the fallback.

---

## 5. Branches

**Live status, verified 30 Nov: [doc 24](24-TEAM-INTEGRATION-STATUS.md).** M3's F06 clock fix is merged
(973 green on `develop`, 986 on the Firestore branch); M2's six branches and M4's F09 are reviewed-
pending; Q15 decides how M3's documentation branch lands.

| Step | Branch | Who | State 30 Nov |
|---|---|---|---|
| 1 | Integrate what is finished | `feat/F02-cloud-media` → **`develop`** | ✅ merged locally `54426fc`, **not pushed** |
| 2 | F06 clock consistency | `feat/F06-wizard-clock-consistency` | ✅ verified (951) and merged `1bab7f41` |
| 3 | The pattern + `materials` + streaming ports | `feat/F02-firestore-data-layer` | 🟨 **current branch**, 986 green, 22 commits |
| 4 | `summaries`, `decks`, `quizzes` | `feat/F03-firestore-summaries` (+F04/F05) | ⬜ after 3 merges |
| 5 | `studyPlans` | `feat/F06-firestore-plans` | ⬜ |
| 6 | `folders`, `liveSessions` | `feat/F08-firestore-folders` | ⬜ |
| 7 | `groups` + chat streaming | `feat/F16-firestore-groups` | ⬜ |

Every branch is cut from `develop` **after** the pattern branch merges, so nobody invents a second
convention.

---

## 6. What this does NOT do

- No new Firebase product, therefore no `pbxproj` edit (D33).
- No bespoke offline **write** queue: Firestore's persistent cache covers reads, and resends
  pending writes when the connection returns — the behaviour a demo needs. A conflict resolver is a
  12-hour feature with no demo value this term.
- No realtime for the one-shot surfaces, and no listener that outlives its screen.
- No protocol changes.

---

## 7. What a stale deployment looks like (found on a real device, 29 Nov 2026)

The first time the profile wizard was driven against the **live** project, step 2 failed with
`Something went wrong on our side … reference profile-write-denied`. The app was correct, the
mapper was correct, and the rules *in the repository* were correct. What was wrong was that the
**deployed** ruleset had last been updated on **30 September**:

```
release      : projects/studyforge-it8108/releases/cloud.firestore
updateTime   : 2026-09-30T04:01:03Z          ← two months stale
deployed bytes: 19284                        (repo: 23563)

function editableProfileFields() {           ← deployed
  return ['displayName','university','major','year','courseIds','avatarUrl','updatedAt'];
}
function editableProfileFields() {           ← repo
  return [..., 'learningStyle', 'weeklyStudyGoalHours', 'targetGrade', ...];
}
```

So every step after the first wrote a field the live allowlist did not contain, and the server
answered `PERMISSION_DENIED`. The emulator suite could never catch it, because the emulator runs the
repo's rules: **greener tests, staler production.**

| | |
|---|---|
| **Symptom** | a write the app legitimately makes is denied, on the real project only |
| **Diagnosis** | `node tools/check-deployed-rules.js` → names the first differing line and the deploy time |
| **Fix** | `cd backend && npm test` (71 rules tests) then `firebase deploy --only firestore:rules` |
| **Guard** | the tool exits non-zero on drift, so it can be added to the pre-demo checklist and to CI (it needs the service account, so it runs locally) |
| **Second defect it exposed** | the wizard had **no way back** from step 2 — finishing or force-quitting were the only exits. Fixed in the same session: `ProfileSetupStep.previous`, `ProfileSetupFlowModel.goBack()`, and a Back control with an accessibility hint that says saved answers are kept. |

The lesson worth carrying into the VIVA: **a green test suite proves the repository, not the
deployment.** Rules, indexes and function code all have a deployed half that no unit test touches.

### 7.1 A banner that lied (found in the same session)

Once the rules were fixed, the wizard completed and a material import reached Firestore — while the
app displayed **"You're offline. Changes will sync when you're back."** The banner was driven by
`NWPathMonitor`, which on the Simulator reports an `unsatisfied` path when there is no IPv6 route
even though IPv4 traffic works. The consequence is subtle and bad: the app told the student their
work had not synced when it had, which is exactly the warning a demo audience learns to ignore.

Fixed in `OfflineMonitor`: a satisfied path clears the banner with no request; an **unsatisfied**
path is now confirmed with one 3-second HEAD to `firestore.googleapis.com` before the banner is
shown. Two tests pin it (`OfflineMonitorTests`): a working network costs zero requests and never
shows the banner, and a genuinely dead network still does.

### 7.2 "Something went wrong" on sign-in was an unsigned install

Tapping the developer account switcher failed with the app's generic
`Something went wrong — Please try again` while all four demo accounts signed in perfectly against
the Identity Toolkit API. The log had the answer:

```
[FirebaseAuth] Error loading saved user … Code=17995
SecItemCopyMatching (-34018) A required entitlement is not present
```

**The running app was unsigned.** A `xcodebuild test` run installs the app under test with
`CODE_SIGNING_ALLOWED=NO`, which replaces the signed copy `tools/run-ios.sh` had installed. Without
a signature there is no keychain entitlement, so FirebaseAuth cannot read or save a session and
*every* sign-in fails — looking exactly like wrong credentials.

| | |
|---|---|
| **Trap** | a green test run silently breaks manual testing minutes later |
| **Guard** | `tools/run-ios.sh` now prints `✓ bundle is signed (keychain available to FirebaseAuth)` or a red warning naming `-34018` |
| **Habit** | tests on one simulator, demo on another; or re-run `run-ios.sh` before tapping anything |

### 7.5 A retired AI model, surfaced as "something went wrong" (2 Dec 2026)

The demo path is: pick a material, choose *Short / Bullet points / English*, tap **Generate summary**. On
a real device that failed with **"Something went wrong on our side. We've logged the problem… ai-06F71A"**.

The reference code (`ai-` + a UUID prefix) is deliberately opaque, so the device log was the only
evidence. It said:

```
POST https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent
response_status = 404
```

Reproduced from the shell with the same key: **`gemini-2.5-flash` is no longer available to new users.**
Probing the candidates:

| Model | Result |
|---|---|
| `gemini-2.5-flash` (the app's default) | **404** retired |
| `gemini-2.5-flash-lite` | **404** retired |
| `gemini-2.0-flash` | **404** retired |
| `gemini-3.5-flash-lite` | **200 OK** |
| `gemini-3.1-flash-lite` | **200 OK** |
| `gemini-flash-latest` | 503, high demand (transient) |

Two fixes, because the model name was only half the defect:

1. The default becomes `gemini-3.5-flash-lite` (Google's recommended replacement), overridable with
   `GEMINI_MODEL` without a rebuild.
2. `mapStatus` gains an explicit `404` case that quotes the API's message. The generic branch used to bury
   "model retired" behind "something went wrong", which is why diagnosing the first occurrence needed a
   device log rather than the screen.

**The lesson worth keeping:** a green suite cannot see a vendor retiring a model. This is the same class as
7.1 to 7.4, correct code in a changed world, and the honest answer in the viva is that the app was right
and its dependency moved.

| **Recorded in** | `research/demo/pre-demo-checklist.md` §A, so it cannot bite during the VIVA |


### 7.6 Declared indexes that were never deployed (3 Dec 2026)

Opening the study-plan screen failed with "We've logged the problem… `study-plan-store-failed`". The message
is our own wrapper, so the device log carried the reason:

```
Listen for query at studyPlans|f:ownerUid==…|ob:updatedAt desc failed: The query requires an index.
Listen for query at quizzes|f:ownerUid==…|ob:createdAt desc failed: The query requires an index.
```

Every composite index was declared in `firestore.indexes.json` and every query was written against it. But
**only the rules had ever been deployed**: `firebase deploy --only firestore:rules` does not deploy indexes.
Firestore refuses a query whose index does not exist, and each store turned that refusal into its friendly
`.storageFailed`, so the app looked broken rather than misconfigured.

Why no test caught it: the Swift suite has no Firebase, the rules tests run against the emulator (which
creates indexes on the fly), and the error mapping is deliberately friendly. This is the purest example of
the project's recurring lesson, a correct repository is not a correct deployment.

Fixed with `firebase deploy --only firestore:indexes`, then waiting for the builds. **Guard added:**
`backend/scripts/check-indexes.mjs` runs the ten real store queries with Admin credentials and prints
`PASS`, `BUILD` (waiting is correct) or `INDEX` (deploy is needed) per query, because "I deployed it" and
"the query works" were two different facts for an afternoon. Result: 10/10 queries answered.


### 7.7 A batch that writes a parent and its child is denied (3 Dec 2026)

Saving a generated deck failed with `deck-store-failed`, and the device log named the collection but not the
reason:

```
Listen for query at decks/{id}/cards failed: Missing or insufficient permissions.
```

The deck collection held **zero** documents, so nothing had been written at all. The cause is a rule/batch
interaction that is invisible when reading either file alone:

```
match /cards/{cardId} {
  function deck() { return get(/databases/$(database)/documents/decks/$(deckId)).data; }
  allow write: if deck().ownerUid == uid();
}
```

Inside a `WriteBatch`, a rule's `get()` is evaluated against the state **before the batch**. So a batch that
creates the deck and its cards together asks `deck()` about a document that does not exist yet, the
expression throws, and the entire batch is denied. The store was correct in isolation and wrong in
combination.

**The same flaw existed in four other stores**, all of which write a parent and children together:
`FirestoreDeckStore` (deck + cards), `FirestoreQuizStore` (quiz + questions), `FirestoreStudyPlanStore`
(plan + sessions), `FirestoreGroupStore` (group + members/messages) and `FirestoreFolderStore` (folder +
members/items). Each now **writes the parent first, commits, then writes the children**.

**A second defect was hiding behind it.** A folder's owner could not create their own membership document,
because that rule required `isMember()`, which is `exists(members/{uid})`, the very document being created.
The bootstrap clause now allows the owner to create `members/{their own uid}` and nothing else.

Four rules tests pin both: a batched parent+child create is **denied**, the sequential writes are
**allowed**, the owner's own membership **succeeds**, and a membership for somebody else is **still denied**.
104 rules tests pass.

**Why the emulator missed the first one:** seeding uses Admin credentials, which bypass rules. **Why the Swift
suite missed it:** it has no Firebase. Same lesson as 7.6, one level deeper: a rule that is correct per
document can still be wrong for a transaction.
