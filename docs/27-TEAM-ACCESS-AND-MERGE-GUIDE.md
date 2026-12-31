# 27 · Team access and the merge guide

> **Who this is for.** Every member of the team (M1–M5), and anyone joining the project.
> It answers two questions only: **how do I get access to Firebase**, and **how do I merge
> my work**. Everything else about contributing is in [`CONTRIBUTING.md`](../CONTRIBUTING.md)
> and [`docs/12-GIT-WORKFLOW.md`](12-GIT-WORKFLOW.md).

---

## 1. What "access" means here

Access is in **two** places, and they are independent:

| Where | What it gives you | Who holds it |
|---|---|---|
| **GitHub** — `SalehAbdulla/IntelligentLearningPlatform` | clone, push your branch, open a PR, **review and merge** a PR | every member has **Write** ✅ |
| **Firebase** — the `studyforge-it8108` project | the console, the rules, the live database, the data | every member has access ✅ |

Neither one is obtained by asking in chat for a token. A token is a copy nobody can revoke.
Both are granted **to your own account**, so whatever you do is attributable to you.

---

## 2. GitHub — what you already have

The repository is **public**, so you do not need an invitation to clone it. What you need is
**Write**, so you can push a branch and merge.

| Member | GitHub account | Role | Can merge? |
|---|---|---|---|
| M1 Saleh Abdulla | `SalehAbdulla` | Admin (owner) | ✅ |
| M2 Mohammed Almadhoon | `mohdalmadhon` | **Write** | ✅ |
| M3 Tasbeeh Saeed | `Tasbeeh37` | **Write** | ✅ |
| M4 Shahad Ashoor | `shaahaadhani43-debug` | **Write** | ✅ |
| M5 Fatema Ghareeb | `FatemaGhareeb` | **Write** | ✅ |

**Write** is the role that allows you to:

- push to a **branch** you own (`feat/…`, `fix/…`, `docs/…`, `chore/…`);
- open a **pull request**;
- **approve** someone else's pull request;
- **merge** a pull request into `develop` once the gates are green.

**Nobody pushes directly to `main` or `develop`** — that is enforced by branch protection
and is not changed by having Write. The *only* way onto either branch is a pull request.
(The owner's deliberate exemption from admin enforcement is documented in
[doc 12 §3.1](12-GIT-WORKFLOW.md) and applies to nobody else.)

### 2.1 If you are not on the collaborators list

Ask M1, who runs:

```bash
gh api -X PUT repos/SalehAbdulla/IntelligentLearningPlatform/collaborators/<your-login> \
  -f permission=write
```

…then accept the e-mail invitation. Verify with:

```bash
gh api repos/SalehAbdulla/IntelligentLearningPlatform/collaborators \
  | python3 -c "import json,sys; print([(c['login'], c['role_name']) for c in json.load(sys.stdin)])"
```

### 2.2 One-time GitHub CLI sign-in

```bash
gh auth login            # HTTPS, then your browser
gh auth status
```


---

## 3. Firebase — your own access

The project is **`studyforge-it8108`**. It is on the **Spark (no-cost)** plan, and that is
deliberate: no billing account exists, so nothing can be charged by accident.

There are **three levels** of Firebase access, and you should only ever take the one you need.

| Level | What it lets you do | How you get it | Share by |
|---|---|---|---|
| **A · Console viewer/editor** | open the console, read collections, read the rules, manage indexes | an invitation to the project | **your own Google account** — added to the project by M1 |
| **B · Rules / index / functions deploy** | `firebase deploy` from your machine | the Firebase CLI, signed in as **you** | your own `npx firebase login` |
| **C · Admin SDK key** | *full admin*: read and write anything, bypass rules, mint auth tokens | a downloaded service-account JSON | ❌ **never share this** — it is a private key |

> ⚠️ **Level C is not a convenience.** `serviceAccountKey.json` and
> `*firebase-adminsdk*.json` are gitignored for this reason: a key checked in grants
> full admin on the project to anyone who can read the repository. If a key leaks,
> **rotate it** in the console immediately (Google Cloud → IAM → Service Accounts →
> Keys → delete) — you cannot "un-share" a key that has been sent.

### 3.1 Your project access — already granted

Firebase project roles are managed in the **Google Cloud** console, not in GitHub, and
they are keyed on the **Google account** you sign in with. **All four members already
hold `roles/editor` on `studyforge-it8108`** — verified against the live IAM policy on
30 Dec 2026:

| Member | Google account | Role on `studyforge-it8108` |
|---|---|---|
| M2 Mohammed Almadhoon | `mohammedalmadhoon000@gmail.com` | `roles/editor` |
| M3 Tasbeeh Saeed | `tasbeehsaeed2018@gmail.com` | `roles/editor` |
| M4 Shahad Ashoor | `shaahaad.hani43@gmail.com` | `roles/editor` |
| M5 Fatema Ghareeb | `fatimaghareeb.19@gmail.com` | `roles/editor` |
| M1 Saleh Abdulla | `nonemask1@gmail.com` | `roles/owner` |

**What `roles/editor` gives you:** the Firebase console, Firestore and Storage data,
the rules and indexes, and `firebase deploy`. It is the same level the project was
built with, and it is enough for everything §3.3–3.4 describes.

**To use it, sign in with exactly that Google account.** If you open the console with a
different address, you will see *"You don't have permission"* — that is the account
being wrong, not the access being missing. Check the avatar in the top-right of
<https://console.firebase.google.com/project/studyforge-it8108/overview>.

If you ever need a role added for a different account (for example a new member), that is
M1, in the Google Cloud console → **IAM**:

1. Sign in to <https://console.cloud.google.com/> as the account that should receive it.
2. Send M1 that address (use a **personal Gmail** if your university account blocks
   adding members to a Google Cloud project; that block is common at the organisation
   level and is not a bug).
3. M1 grants the role — **Firebase Viewer** (read-only) or **Firebase Editor** (can
   edit and deploy).
4. Accept the e-mail invitation, then open the console and confirm you can see the project.

Confirm your own access without the console:

```bash
npx firebase login:list           # must print YOUR address, not someone else's
npx firebase projects:list        # must list studyforge-it8108
```

> **If your access is missing or wrong:** you can still do every piece of Firebase
> work locally, because the emulator needs no project. See §3.3. Cloud rules and indexes
> are deployed by a member who holds Editor.

### 3.2 Signing the Firebase CLI in as yourself (Level B)

The CLI has its own login, separate from the console. Sign in as **your own** Google
account so that a deploy is attributable and revocable:

```bash
cd backend
npx firebase login                 # opens the browser, then: "Logged in as <you>"
npx firebase login:list            # should print your address, not someone else's
npx firebase projects:list         # should list studyforge-it8108
```

The project alias is already committed — `.firebaserc` maps `default` to
`studyforge-it8108`, so you do not need to select a project.

```bash
cat .firebaserc                    # {"projects": {"default": "studyforge-it8108"}}
```

**If `projects:list` shows `Permission denied`**, your Google account is not a member of
the project yet — that is §3.1, not a CLI problem. Do **not** try `firebase login:ci`
and pass keys around; that is the token-sharing pattern this document exists to avoid.



### 3.3 The emulator — no access needed, and what you should use every day

**The Firebase emulator needs no project, no credentials, and no network.** It is the
right way to run the app and the rules tests while you build.

```bash
cd backend
npm install
npm run emulators        # terminal 1 — auth :9099, firestore :8080, storage :9199, UI :4000
```

Then run the app from Xcode: in Debug, `Core/Config/FirebaseBootstrap.swift` points Auth
and Firestore at those emulators automatically when `GoogleService-Info.plist` is absent.

Run the rules suite (111 tests — 93 Firestore + 18 Storage — no project, no network):

```bash
cd backend
npm test                                     # firestore + storage rules, in the emulator
npm run test:firestore
npm run test:storage
```

> ⚠️ **On a physical device** the emulator is not reachable at `127.0.0.1`. Set
> `STUDYFORGE_EMULATOR_HOST` to your Mac's LAN IP in the scheme's environment variables.
> (See [`backend/README.md`](../backend/README.md).)

### 3.4 Deploying to the live project — who may do it, and how

Deploying changes the shared database. Only do it when it is *your* change and the team
knows.

```bash
cd backend
npm run deploy:rules            # firebase deploy --only firestore:rules
npm run deploy:rules:storage    # firebase deploy --only storage:rules
npm run deploy:indexes          # firebase deploy --only firestore:indexes
npm run deploy:functions        # requires Blaze plan — NOT available on Spark
```

- **Rules, indexes and storage are safe to deploy** on the Spark plan. The rules are the
  boundary, and they are tested against the emulator before they go.
- **Cloud Functions cannot be deployed on Spark.** That needs the Blaze plan plus a budget
  alert and a spend cap in the Google Cloud console — this is the one path to a bill, so
  it is not a decision one member makes alone. See [doc 04 §5](04-TECH-ARCHITECTURE-COST.md).
- **Deploying rules from any member's machine is fine**, but announce it, because the
  rules are shared by everyone.

Check that what is deployed matches the file in the repository:

```bash
node tools/check-deployed-rules.js
```

> ⚠️ That check reads the **live** ruleset through the Firebase Rules API and needs a
> service-account key at `~/.studyforge/serviceAccountKey.json` — the Level C key in §3,
> held by M1 only. Run it after your own deploy; **do not** download a key to run it.
> The rules you can always verify without credentials are the emulator tests in §3.3.

### 3.5 Demo accounts and the seeder

The four demo accounts (`student@`, `tutor@`, `group@`, `admin@studyforge.test`) exist so a
demo can be run without looking anything up. The password is `changeme` **on purpose** —
published in this repository so anyone can run the demo. They are throwaway accounts on
reserved `.test` addresses with no real data.

**The seeder writes to the live project and needs a Level C Admin key** (the §3, §3.1 key
— M1 only, and never shared):

```bash
cd backend
npm run seed:accounts -- --key /absolute/path/to/key.json
```

The `DeveloperAccountSwitcher` (DEBUG only) offers these four accounts by name and signs
in with `changeme`; if one is missing or its password drifted, the sheet says so and points
at `npm run seed:accounts`. M1 runs it once per (re)seeded project — see the seeder's
header for the exact requirements.

**Day-to-day development needs none of this.** With no `GoogleService-Info.plist` in
Debug, the app runs against the **local emulators** (§3.3) on the `demo-studyforge`
project, and `-seedDemo` (plus `-seedRole student|tutor|admin`) starts a fabricated,
already-signed-in session with seeded content — no live project, no key, no seeder:

```bash
xcrun simctl launch <device> com.studyforge.app -seedDemo -tab library
```

That is the intended path for building features day to day. The live project (and so the
four seeded accounts on it) is for the **demo and the viva**, not for daily work.



---

## 4. The merge guide

This is the part that produces the evidence the **Sprints (10%, individual)** component is
marked from: your branch, its commits, a pull request a teammate actually read, and a merge.

### 4.1 The model in one picture

```
main        ●───────────────●────────────────●        stable, demo-ready, PROTECTED
             ╲             ╱ ╲              ╱
develop       ●───●───●───●    ●───●───●───●           integration, PROTECTED
               ╲   ╱ ╲   ╱      ╲   ╱ ╲   ╱
feat/*          ●─●   ●─●        ●─●   ●─●              one feature per branch
```

| Branch | Who pushes | Protected | How it changes |
|---|---|---|---|
| `main` | **nobody** directly | ✅ | PR from `develop` or `release/*`, merged by a member |
| `develop` | **nobody** directly | ✅ | PR from a feature branch, merged by a member |
| `feat/<Fxx>-<slug>` | the feature's developer | no | push freely, then PR |
| `fix/…` · `docs/…` · `chore/…` | whoever owns it | no | push freely, then PR |

### 4.2 The gates on `develop` — all four must hold

A PR into `develop` merges only when:

| Gate | Setting | What it means for you |
|---|---|---|
| **Pull request required** | ✅ all members | you can never push straight to `develop` (`GH006: Changes must be made through a pull request`) |
| **1 approval** | ✅ | **someone else** must approve — GitHub will not let you approve your own PR |
| **`Repo checks`** | ✅ required | docs integrity, commit hygiene, lane rules, string parity |
| **`iOS build and test`** | ✅ required | a real macOS build and the full test suite (only runs when `ios/` changed) |

`strict` is **false**, so a green PR is not invalidated every time `develop` moves.
`enforce_admins` is **off**, so the **owner** may merge without an approval — the only
exception, and one that exists for a broken-`main` hotfix. It applies to nobody else.

> **Why "any member may approve".** The review trail is the evidence. If only the owner
> could approve, the owner would be a single point of failure for four people. Any
> member may approve anyone's PR — including the owner's. The requirement is that
> *somebody else read it*, not that a particular somebody did.

### 4.3 The merge, step by step

Let's say you are M2, working on `feat/F04-flashcards`.

```bash
# 1. start from an up-to-date develop, and make a branch that carries the feature ID
git switch develop && git pull
bash tools/new-branch.sh feat/F04-flashcards

# 2. commit one file per commit, with a Conventional Commit message
bash tools/commit.sh StudyForge/StudyForge/Features/Flashcards/FlashcardsViewModel.swift \
  "feat(F04): wire SM-2 intervals into the review view model"
bash tools/commit.sh --push StudyForge/StudyForgeTests/SpacedRepetitionTests.swift \
  "test(F04): cover SM-2 lapse and interval growth"

# 3. before you push — the lane guard must be happy
bash tools/check-lane.sh M2
python3 tools/verify-docs.py
python3 tools/check-strings.py       # only if you touched a .strings file
```

Now open the pull request:

```bash
gh pr create --base develop \
  --title "feat(F04): track the Hard grade separately in SM-2" \
  --body-file .github/PULL_REQUEST_TEMPLATE.md
```

Fill in the template — **it is a gate, not a formality**. The four fields that matter:

1. **A 3-sentence plain-English explanation** of what the code does and why. If you
   cannot write it, you do not understand the change yet.
2. **Traceability:** feature ID, sprint, screens touched, rubric row, branch.
3. **How it was tested:** unit tests, physical device (model + iOS version), simulator,
   and the states verified (loading / empty / error / offline).
4. **AI-assistance disclosure:** which tools, for what, what you corrected, and which
   part was hand-written. Using AI is permitted; disclosing it is required.

Wait for CI:

```bash
gh pr checks          # the fast answer — both required checks must be green
gh pr checks --watch  # wait until they finish (~10 min on a Swift change)
```

Ask a teammate to review. When **both** required checks are green **and** the PR has
**one approval** from another member, **you** merge it:

```bash
gh pr merge --merge --delete-branch
```

The `--merge` flag is deliberate: it keeps your per-file commits as individual commits.
**Do not squash** — the per-file history *is* the evidence. `--delete-branch` tidies up
after you, which rule 8 asks for.

Then update your branch locally and confirm what landed:

```bash
git switch develop && git pull
git log --oneline -5 origin/develop
```



### 4.4 Reviewing someone else's PR — the approval you give

GitHub will not let you approve your own PR, so every merge needs a second person. When
you are asked to approve, actually read the diff:

```bash
gh pr view <number> --web            # the browser view
gh pr diff <number>                  # the diff in the terminal
```

Then work down this checklist:

- [ ] **The 3-sentence explanation is true** of the code you are looking at.
- [ ] **The lane is respected** — no files outside the author's lane.
- [ ] **No secrets** — no `GoogleService-Info.plist`, no keys, no `.env`, no
      `allow read, write: if true` in rules.
- [ ] **One file per commit**, messages are Conventional Commits and meaningful.
- [ ] **The states are handled** — loading / empty / error / offline.
- [ ] **No hard-coded user-facing strings** (English **and** Arabic parity).
- [ ] **No AI call on the main thread.**
- [ ] **`gh pr checks` is green.** (A red check is a hard block — CI is a gate, not advice.)

If it passes, approve it:

```bash
gh pr review <number> --approve --body "Read the diff. Lanes respected, states handled, CI green."
```

If something is wrong, request changes instead of approving — that is cheaper than a
revert:

```bash
gh pr review <number> --request-changes --body "…the specific problem…"
```

### 4.5 What the gates refuse, and what to say when they do

| Symptom | What it means | Fix |
|---|---|---|
| `GH006: Changes must be made through a pull request` | you tried to push to a protected branch | push to your feature branch, open a PR |
| "Pull request is not mergeable: review required" | no approval yet | ask a teammate to review; any member may approve |
| "Required status check `Repo checks` is expected" | CI has not run or is red | `gh pr checks --watch`; fix the failure, push again |
| your own approval is refused ("can't approve your own PR") | GitHub's rule | ask a teammate; this is why the rule is *any member* |
| `bash tools/check-lane.sh M2` says REFUSING | you are on a protected branch, or a file is outside your lane | `git switch -c …` first; `bash tools/check-lane.sh M2 --help` |
| the merge conflicts | `develop` moved under you | rebase as soon as you see it, §4.6 |

### 4.6 Staying mergeable — the daily habit

Branches in this repository live for **days, not weeks**. The merge pain is proportional
to the gap you leave before you rebase.

```bash
git fetch origin
git switch <your-branch>
git rebase origin/develop             # day, every day
git push --force-with-lease           # only on YOUR branch — never on a shared one
```

Resolve a conflict by keeping **both** sides' intent, then:

```bash
git add <resolved-file>
git rebase --continue
git rebase --abort                    # if you want to be back where you started
```

Rules for a conflict:

- **A file outside your lane?** Stop and ask the person who owns it. Do not resolve it
  yourself.
- **A shared file** (`AppContainer.swift`, the two `.strings`)? Keep the change to the
  minimum and take both sides' additions.
- **Touched a `.strings` file?** Run `python3 tools/check-strings.py` afterwards.

### 4.7 Releasing `develop` → `main`

`main` is the stable line. It moves only as a whole:

```bash
gh pr create --base main --head develop \
  --title "release(sprint-4): merge develop into main" \
  --body-file .github/PULL_REQUEST_TEMPLATE.md
```

`main` requires a pull request but **no approval and no status check** — its protection
is the PR requirement plus the "force-push blocked / deletion blocked" pair. Do not let
`main` drift: `bash tools/check-release.sh` fails when a whole directory exists on
`develop` and is absent from `main`.




### 4.8 What NOT to do — the things that cost marks

| Do not | Why |
|---|---|
| `gh pr merge` on a PR you have not had reviewed | the review trail is the evidence |
| push to `develop` or `main` | rejected by GitHub; the error is `GH006` |
| force-push a shared branch | rule 5 — others may have based work on it |
| squash your per-file commits | the per-file history is the evidence |
| merge with a red check | CI is a gate, not a verdict someone chooses to read |
| share your `serviceAccountKey.json` or `.env` | a copy nobody can revoke |
| commit `GoogleService-Info.plist` or a key | gitignored for a reason; if it happens, rotate immediately |

---

## 5. The 60-second version

```bash
# GitHub: you already have Write → push a branch, open a PR, get a review, merge.
gh auth status
bash tools/check-lane.sh M2

# Firebase: no access needed to build — the emulator is free and offline.
cd backend && npm install && npm run emulators

# …and if you need the live project: sign in as YOURSELF, then projects:list.
npx firebase login && npx firebase projects:list    # should list studyforge-it8108

# The merge, in four lines
gh pr create --base develop --fill
gh pr checks --watch
gh pr review <n> --approve        # a teammate does this, not you
gh pr merge --merge --delete-branch
```

---

## 6. Who to ask

| Question | Ask |
|---|---|
| "I'm not on the collaborators list" | **M1** — M1 adds you with `gh api … permission=write` (§2.1) |
| "I can't see the Firebase project" | Check you signed in with the account in the §3.1 table first; if it is missing, **M1** |
| "I can't deploy the rules" | You already hold `roles/editor` (§3.1) — check `npx firebase login:list` is YOUR address |
| "The merge is blocked by a check" | `gh pr checks --watch`, then the failure is the answer; ask the feature owner if it is their lane |
| "Should I share my Firebase key?" | **No** — never. §3 |

---

*Written 30 Dec 2026. If a link here is wrong, run `python3 tools/verify-docs.py` — it
scans every `docs/*.md` for broken links.*
