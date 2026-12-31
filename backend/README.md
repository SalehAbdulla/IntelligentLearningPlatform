# backend/ — Firebase configuration and server-side functions

> **This is the backend half of the repository.** The other half is [`ios/`](../ios/), the app itself.
> Everything here is declared, deployed and enforced by Firebase — there is no server of ours to run.

**Why this directory is called `backend/` and not `firebase/`:** it names the *tier* rather than the
*vendor*, so the repo has two clearly labelled halves without implying a codebase we don't own.
Worth being explicit about, because the split is deliberately **asymmetric**:

| | `ios/` | `backend/` |
|---|---|---|
| What it is | The product — **60% must-pass** deliverable | ~95% declarative config + **6 Cloud Functions** |
| Language | Swift 6, SwiftUI | Firestore rules syntax · TypeScript (functions only) |
| Move to the app? | — | No. The AI router, repositories, offline cache and data model all live in `ios/`, because generation is on-device-first |

So if a marker asks *"where is your server code?"* — the honest answer is
*"there isn't one by design; the tier-0 AI runs on the device and Firebase enforces authorisation
declaratively."* See [docs/00 §3](../docs/00-MASTER-PLAN.md) and [docs/04 §4](../docs/04-TECH-ARCHITECTURE-COST.md).

---

## Status — Sprint S0 ✅

The configuration is written and the rules are **verified against the emulator**:
**58 tests, 0 failures** (40 Firestore + 18 Storage), including the negative tests.

| Path | What it is | Verified |
|---|---|---|
| `firebase.json` | CLI config: rules/indexes paths, emulator ports, small function surface | ✅ |
| `.firebaserc` | Project alias → `studyforge-it8108` | ✅ |
| `firestore.rules` | **Role-based, deny-by-default** rules for all 40 collections | ✅ 40 tests |
| `firestore.indexes.json` | 10 composite indexes — no cold-query crashes | ✅ |
| `storage.rules` | Owner-only paths plus shared-folder grants resolved from Firestore | ✅ 18 tests |
| `rules-tests/` | Emulator suites, **negative tests first** | ✅ |
| `functions/src/index.ts` | **Six functions, all implemented**: `onUserCreate`, `createCharge`, `tapWebhook`, `refundCharge`, `rollupDailyMetrics`, and `createStudyGroupWithModerator` | ✅ Typechecked · ⚠️ not deployed |
| `functions/.env.example` | Required secrets, documented; the real `.env` is gitignored | ✅ |

Full schema, role model and rule rationale: [docs/05-DATA-MODEL-SECURITY.md](../docs/05-DATA-MODEL-SECURITY.md).

### ⚠️ Two honest limitations

1. **The Tap payment functions are implemented but not deployed.** `createCharge` and
   `tapWebhook` are ported from a working Tap Company integration (Bearer `sk_` key,
   `POST /v2/charges`, and `X-Tap-Signature` HMAC-SHA256 over the raw body). Their payment
   **rules are tested** — `cd functions && npm test`, 36 tests on Node's own runner, with no
   project, credentials or network — but they cannot deploy without the Blaze plan plus a
   budget alert and spend cap (docs/04 §5) and Tap secret keys from a merchant account
   (docs/09 Q2/Q3). **Corrected 28 Oct 2026: `rollupDailyMetrics` is NOT a skeleton.** This file
   said it was, in two places, while `docs/TODOLIST.md` had it ticked and the code was a real
   `onSchedule` roll-up — it reads the activity and quiz windows, groups them by user, chunks the
   writes so the 300 s timeout holds, and records each run in `aiConfig/rollupStatus` so a silent
   failure is visible. **What remains is deployment, not implementation.** Nothing here pretends
   otherwise.
2. **The Storage emulator prints a Java warning** on newer JDKs
   (`sun.misc.Unsafe::arrayBaseOffset` from protobuf). It is a deprecation notice from
   the emulator's own dependency, not a failure — all 18 Storage tests pass. If a future
   JDK finally removes the API, pin JDK 21 for emulator work.

## Commands (run from this directory)

```bash
cd backend
npm install                       # firebase-tools + @firebase/rules-unit-testing

# ── run the rules tests (this is the gate before any deploy) ──
npm test                          # both suites
npm run test:firestore            # 40 tests
npm run test:storage              # 18 tests (needs Firestore too — see below)

# ── the Cloud Functions payment rules (Node's own runner: no emulator, no credentials) ──
cd functions && npm test          # 36 tests — signature, prices, VAT, refunds

# ── local development ──
npm run emulators                 # auth + firestore + storage, with the emulator UI

# ── the four demo accounts (docs/08 demo3) ──
# Needs a service-account key. The password defaults to "changeme". See below.
npm run seed:accounts             # creates student / tutor / group member / admin + their content
npm run seed:content              # (re)seed only the content, for every demo account
npm run seed:content -- --email student@studyforge.test
npm run seed:content -- --clear   # remove seeded content, keep the accounts

# ── deploy (never deploy rules without the tests passing first) ──
npm run deploy:rules            # Firestore rules — the ones that matter
npm run deploy:indexes
# npm run deploy:rules:storage  # requires Blaze; Storage is bypassed — see D24 below
```

**Why `test:storage` also starts Firestore:** `storage.rules` calls `firestore.get()`
to resolve shared-folder permission, so folder permission lives in exactly **one**
place instead of being duplicated into the auth token. That is a deliberate design
choice, and the Storage tests prove the cross-service lookup actually enforces.

**Why `--test-concurrency=1` is not optional:** both suites share one emulator, and
Node runs test *files* concurrently by default. Run together, the Firestore suite's
`clearFirestore()` wipes the folder membership the Storage suite has just seeded — so
the Storage tests that *expect success* fail with `storage/unauthorized`, while the
ones that *expect denial* still pass. That asymmetry makes the bug easy to misread as
a rules problem when it is a test-harness one. Serialising the files fixes it:

```
node --test --test-concurrency=1 rules-tests/*.test.mjs     # 58/58 pass
node --test rules-tests/*.test.mjs                          # 56/58 — cross-talk
```

**Recommended before every deploy:**
```bash
npm test && npm run deploy:rules
```

## F16 — system moderator assignment

New groups created from the signed-in iOS group flow call the `createStudyGroupWithModerator`
callable before local persistence. The callable chooses the first active Auth account (UID-sorted)
with custom claim `role == "admin"`, then atomically creates the Firestore group, owner membership,
and permanent moderator membership. Clients cannot set `moderatorUid`; the Admin SDK callable and
migration are the assignment authorities. Deploy the Functions and Firestore rules before enabling
this path in a real Firebase project.

For existing Firestore groups, first inspect the proposed changes using
`npm run migrate:moderators -- --dry-run`, then apply with
`npm run migrate:moderators`. The script uses Application Default Credentials, requires each
owner UID to resolve to an Auth account, preserves a valid single assignment, and skips groups
with conflicting valid moderators rather than choosing between them. Stale moderator-role entries
are demoted to ordinary members by changing role fields only; member documents and other member
data are retained. Review all `SKIP` lines before considering the migration complete.

**Current chat boundary:** group membership and messages remain in the app's `FileGroupStore`;
the callable mirrors group ownership and moderator membership to Firestore, while Firestore stores
the append-only moderation log. Moderation records therefore reference local chat message IDs; the
rules intentionally do not require a Firestore message document. Firestore's `/messages` rules
remain deny-by-default for moderation-field edits and hard deletes if message sync is added later.

---

## The demo accounts

`docs/08` row **demo3** asks for *"four demo accounts + demo content seeded and frozen"*, and
`docs/01` P7-19 / P10-02 ask for the same thing. They **cannot** be created by the app:

- `firestore.rules` accepts only `role == 'student'` on create and pins it with `keeps('role')`
  on update, so a client can never promote itself;
- the role is read off the ID token as a **custom claim** (`docs/05` §2.1), and
  `CustomClaims.swift` resolves `AppRole(rawValue: claims["role"]) ?? .student` — so an account
  created by hand in the Firebase console is **always a student**, and the tutor studio (F11) and
  the admin area (F12) are unreachable;
- `onUserCreate` in `functions/src/index.ts` would grant the default claims automatically, but the
  functions are **not deployed** — there is no Blaze plan.

So the role is granted **out of band**, which is the path `docs/09` Q13 records, made repeatable by
`scripts/seed-demo-accounts.mjs`.

### Running it

```bash
cd backend

# 1. Generate a service-account key (owner only):
#    Firebase console -> Project settings -> Service accounts -> Generate new private key
#    Save it OUTSIDE the repo, or as backend/serviceAccountKey.json — both that name and
#    *firebase-adminsdk*.json are gitignored, because the file grants full admin access.
export GOOGLE_APPLICATION_CREDENTIALS=/absolute/path/to/key.json

# 2. Optional: override the demo password. It defaults to "changeme" — see the note below.
export SF_DEMO_PASSWORD='<the demo password>'

npm run seed:accounts
```

### What it creates

| Account | Role | Plan | Group ids | Reaches |
|---|---|---|---|---|
| `student@studyforge.test` | `student` | `free` | — | the golden path: upload → summary → cards → review |
| `tutor@studyforge.test` | `tutor` | `pro` | — | the tutor studio (F11) |
| `group@studyforge.test` | `student` | **`plus`** | `g_1042` | the collaboration surfaces, on the **middle tier** |
| `admin@studyforge.test` | `admin` | `pro` | — | the admin area (F12) |

**The four cover all three tiers, deliberately.** The paywall sells three plans and
`PlanCompareView` compares all three, so an account list of free / pro / pro / pro would leave
the middle tier impossible to demonstrate. The tiers differ in three ways:

| | `free` | `plus` | `pro` |
|---|---|---|---|
| Cloud AI generations/day | 15 | 100 | unlimited |
| Saved materials | 20 | 200 | unlimited |
| Group spaces | 1 | 5 | unlimited |

*(On-device generation is unlimited on every tier — `docs/04` §4.)* The **middle tier sits on
the group member** rather than the student because the student is the account the paywall
upsells *from*, and PLUS's 5 group spaces is what this account is for. A unit test asserts the
coverage, so adding a tier to `SubscriptionPlan` fails the build until an account carries it.

**Why the group member is a `student` and not a fourth role:** `UserSession.swift` is explicit that
*Study Group Member* is deliberately **not** a role — it is a capability layered on top of
`student`, expressed through `groupIds`. One human, one account, many contexts.

### What content it seeds

`npm run seed:accounts` also calls `scripts/seed-demo-content.mjs`, which writes a full,
deterministic data set for **every** demo account so no screen opens empty:

| Collection | What is seeded |
|---|---|
| `materials` | 6 documents — a lecture PDF with a cloud copy, a whiteboard image, pasted notes, Trees, Unix, a chemistry scan |
| `summaries` | 3 summaries (one per source) with tldr, key points, glossary, provenance and tier |
| `decks` + `decks/{id}/cards` | 3 decks / 10 cards, some due now and some scheduled ahead |
| `quizzes` + `quizzes/{id}/questions` + `quizAttempts` | 3 quizzes / 10 questions and one completed attempt (4/5) |
| `studyPlans` + `studyPlans/{id}/sessions` | a weekly plan with 7 sessions relative to today |
| `notifications` | 3 inbox items (study reminder, quiz due, achievement) |
| `folders` + members + items | a shared "IT8108 Revision" folder owned by the account |
| `groups` + members + messages | for student accounts: "IT8108 Revision" with a short chat |
| `courses` | for the tutor: the IT8108 cohort, enrolling the demo students |

The document shapes mirror the app's `*FirestoreMapper` files field-for-field (notably
`timeIntervalSince1970` **numbers** for every date, never `FieldValue.serverTimestamp()`), so
what the script writes is exactly what the app decodes. Content is re-runnable: ids are
`seed-<uid>-…`, so re-seeding updates the same documents instead of duplicating them, and
`seed:content -- --clear` deletes only those ids. The standalone `seed:content` script also
accepts `--key <path>` and `--email <address>` helpers, exactly like `seed:accounts`.

### Two things worth knowing

- **It is idempotent.** Re-running updates the claims of accounts that already exist and leaves
  their password alone, so it is safe after a claim change. It deliberately does **not** reset
  passwords, because that would invalidate one already written on the demo run sheet.
- **`--force-password` repairs an account that cannot sign in.** It sets the password on
  existing accounts too. It exists because one tool in this project can leave an account in
  exactly that state: `firebase auth:import` **without** a hash algorithm sets the custom claims
  and **clears the password**. An account created that way has the right role and no way in, and
  without this flag the seeder cannot fix it.
- **A claim change needs a fresh ID token.** If you change a role and the app still shows the old
  one, sign out and in again.

### The demo password is `changeme`, on purpose

It is **published in this repository**, which is a deliberate trade: these accounts exist so a
demo can be run without looking anything up, and a password nobody can find defeats that. It is
acceptable **only** because they are throwaway accounts — reserved `.test` addresses, no real
data, and `docs/09` R4 already treats the free tier as burnable.

It would **not** be acceptable for an account holding anything real. Set `SF_DEMO_PASSWORD` to
use a different one, and the script will say so on every run that it is using the default.

The **service-account key is the real credential here**, and it is never committed — both
`serviceAccountKey.json` and `*firebase-adminsdk*.json` are in `.gitignore`.

The script refuses to run without a key, and it never echoes the password back.

---

## Creating the Firebase project — and how to proceed if the console blocks you

### The CLI path (preferred)

The console's project-creation flow can fail with **`OR_BACR2_59`** ("Billing setup can't
be completed"). **Spark needs no billing account**, so that error means the flow routed
you toward a Blaze upgrade you never asked for — it does not mean a card is required.

Creating the project from the CLI sidesteps that flow entirely:

```bash
cd backend
npx firebase login
npx firebase projects:create studyforge-it8108 -n "StudyForge"
npx firebase apps:create IOS StudyForge -b com.studyforge.app    # prints an App ID
npx firebase apps:sdkconfig IOS <APP_ID> -o ../ios/StudyForge/StudyForge/GoogleService-Info.plist
```

`apps:sdkconfig` writes `GoogleService-Info.plist` **without the console**, so the entire
setup can be completed from a terminal.

If `OR_BACR2_59` persists, the likeliest cause is that the Google account is a
**university/Workspace account**, where creating a billing profile is blocked at the
organisation level. The usual support response is a dead end ("you are not an
administrator on any Billing Account" — true, but circular, since you have never had
one). Use a **personal Gmail** instead.

### You do not have to wait for this

The iOS app runs with **no Firebase project at all**. In Debug, when
`GoogleService-Info.plist` is absent, `Core/Config/FirebaseBootstrap.swift` synthesises
options against the demo project and points Auth + Firestore at the local emulators — so
every Firebase-backed screen is developable and testable today.

```bash
cd backend && npm run emulators     # terminal 1: auth :9099, firestore :8080, storage :9199
# terminal 2: run the app from Xcode — it will use the emulators automatically
```

Release builds still require the plist: `FirebaseBootstrap` calls `fatalError` rather than
allow a production build to run against a fake project. See **D22** in
[docs/09](../docs/09-RISKS-OPEN-QUESTIONS.md).

> On a **physical device** the emulators are not reachable at `127.0.0.1`. Set
> `STUDYFORGE_EMULATOR_HOST` to the Mac's LAN IP in the scheme's environment variables.

---

> ⚠️ **Before the FIRST Cloud Functions deploy:** set a **budget alert and a spend cap** in the
> Google Cloud console. Cloud Functions requires the Blaze plan, which is tied to a billing
> account — this is the only path to an unbudgeted bill.
> See [docs/04 §5](../docs/04-TECH-ARCHITECTURE-COST.md).

> ⚠️ **Storage bucket region:** create the default bucket in **`us-central1`** (or `us-west1` /
> `us-east1`). The Firebase no-cost Storage quota applies *only* to those regions — a
> Bahrain-region bucket drops straight onto a billing plan. We accept ~200 ms extra latency
> in exchange for staying at $0.

