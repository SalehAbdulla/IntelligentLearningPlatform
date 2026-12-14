# F07–F13 — Contribution and rewards (proposal)

> ## Status: **Proposed - not built**
>
> | Field | Value |
> |---|---|
> | **What this is** | a product specification for **contribution points, ratings, progress cards and upgrade rewards** across **F07 Progress** and **F13 Subscription** |
> | **What this is NOT** | implemented. No screen, store, model, Firestore rule, Cloud Function or string key described here exists. **Every number below is a requirement, not a description of the app** |
> | **Features** | F07 Progress Tracking (owner M3 Tasbeeh — see [doc 02](../../docs/02-FEATURE-LIST-OWNERSHIP.md) §2) · F13 Subscription & Payments (owner M3) |
> | **Feature specs this extends** | F07 handover (`docs/handover/F07-PROGRESS.md`, exists on branch docs/team-allocation-2026-12-01, not yet on develop) · F13 handover (`docs/handover/F13-PAYMENTS.md`, exists on branch docs/team-allocation-2026-12-01, not yet on develop) |
> | **Seams it would touch** | `Core/Progress/` · `Core/Payments/` · `Features/Progress/` · `Features/Subscription/` · group membership in `Core/Groups/` |
> | **Registers** | decisions in doc 20 (`docs/20-DECISION-REGISTER.md`, exists on branch docs/team-allocation-2026-12-01, not yet on develop) · cross-feature contracts in doc 21 (`docs/21-CROSS-FEATURE-CONTRACTS.md`, exists on branch docs/team-allocation-2026-12-01, not yet on develop) · open risks in [doc 09](../../docs/09-RISKS-OPEN-QUESTIONS.md) |
> | **Build state** | nothing built. Four dependencies are unowned or unbuilt — see §6 |
>
> **Why this file exists.** The progress screen currently shows totals; the subscription screen sells three tiers. Neither connects them. This proposal is the single written source for the numbers, so that when it is built the points, the rating quorum and the discount tiers cannot drift between the client, the rules and the receipt.

---

## 1. Progress cards (F07)

Three cards on the progress screen. Each line below is required content, not a suggestion.

| Card | Must show |
|---|---|
| **Quizzes** | count solved · average score · last score · **weakest 2 topics under 60 %** |
| **Flashcards** | cards reviewed · **known vs again** |
| **AI summaries** | created · opened · quizzed |

- **Weak topic rows** carry two actions each: **"Ask tutor"** and **"Book a session"**.
- **Mastery** displays **"Not available"** until Quiz has a subject field. Quizzes carry a topic only, so there is no subject to master against; showing a mastery number now would be a fabricated figure.
- **Tutor booking does not exist yet.** "Book a session" is a required affordance in this design and has no implementation behind it. Until a booking surface exists the control must not silently do nothing.

### Data available today (audited from the code, 14 Dec 2026)

What each card can actually read on `origin/develop` — nothing here is assumed.

| Card | Backing data | Status |
|---|---|---|
| **Quizzes** | `Quiz.attempts: [QuizAttempt]` (`Core/Quizzes/Quiz.swift:35`); `QuizAttempt` with `responses` and `correctCount / totalCount / scorePercent` (`:111-126`); per-topic `QuizTopicScore` (`:130`) | **REAL** — count solved, average score, last score and the weakest topics are all computable today |
| **Flashcards** | `Flashcard.sr: SpacedRepetitionState` only (`Core/Flashcards/Flashcard.swift:61`; `dueAt` at `Core/Scheduling/SpacedRepetition.swift:54`) | **SR STATE ONLY** — there is no review log (no `reviewedAt`, no per-session record), so **"cards reviewed" is Not available**; "known vs again" can only be inferred from `sr.reps` / `dueAt`, never counted |
| **AI summaries** | `Summary` carries `id, title, length, style, language, tldr, keyPoints, glossary, provenance, tier, createdAt` (`Core/Summaries/Summary.swift:25-50`) | **"created" is real; "opened" is Not available** — there is no `openedAt`, `lastOpenedAt`, `viewedAt` or `viewCount` anywhere. "quizzed" is derivable only by joining `Summary.materialId` (`:50`) to `Quiz.materialId` (`Core/Quizzes/Quiz.swift:22`), which no screen does today |

---

## 2. Points (contribution)

| Action | Points |
|---|---|
| Quiz completed | **+10** |
| Quiz scored **>= 70 %** | **+5** in addition to the +10 |
| Flashcard session | **+5** |
| Summary upload **approved** | **+20** |
| Each **rating of 4 stars or more** received | **+5** |
| **Daily cap** | **50** |

- The cap is a **daily** cap on points earned by one account.
- Points are earned by the **account**, not by the member's place in a group (see §5).
- **Team decision — cap overflow.** An award that would cross the daily cap of **50** is credited **only up to the cap**; the remainder is **lost** (a +20 upload with 45 already earned credits +5, and the other 15 are dropped). Nothing is banked, carried to the next day, or paid later.

---

## 3. Rating rules

A rating is a review of an item by a member of the same group. All six rules are normative; none is optional.

| # | Rule |
|---|---|
| R1 | **Group members only.** A student outside the group cannot rate. |
| R2 | **Only people who solved the material** may rate it. |
| R3 | **One rating per student per item.** Re-rating replaces, it does not add. |
| R4 | **No self rating.** The author cannot rate their own item. |
| R5 | **A rating counts only after `N` raters** — see §3.1. |
| R6 | **`0.30` must be a single named constant.** |

### 3.1 The quorum

```
N = min( max(3, ceil(0.30 x otherMembers)), otherMembers )
```

`otherMembers` = the number of group members other than the item's author. Both bounds in the formula are load-bearing: the **floor of 3** stops a two-person group from being decided by one rater, and the **cap at `otherMembers`** stops a small group being made unrateable by a quorum it can never reach.

| Other members | 0.30 x others | ceil | max(3, …) | capped at others → **N** |
|---|---|---|---|---|
| 1 | 0.30 | 1 | 3 | **1** |
| 2 | 0.60 | 1 | 3 | **2** |
| 4 | 1.20 | 2 | 3 | **3** |
| 10 | 3.00 | 3 | 3 | **3** |
| 14 | 4.20 | 5 | 5 | **5** |
| 20 | 6.00 | 6 | 6 | **6** |

### 3.2 The named constant

- Name: **`ratingQuorumFraction`**, value **`0.30`**.
- It is the **only** place the number appears. No literal `0.30`, `30`, or `3/10` anywhere else — views, stores, rules and tests read the constant. A test that hard-codes `0.30` to check the quorum is a second definition and is not acceptable.
- One function computes the quorum from it, and every caller (display, award, ranking) calls that function.

---

## 4. Rewards (F13)

Points buy a **discount on upgrading a plan** — nothing else. Not cash, not credit, not a discount on any other purchase.

| Points | Discount on upgrade |
|---|---|
| **100** | **10 %** |
| **250** | **20 %** |
| **500** | **30 %** — the **cap** |

| # | Rule |
|---|---|
| W1 | **Server-issued.** The code is created and owned by the server; the client never mints one. |
| W2 | **Single use.** One code, one redemption, then dead. |
| W3 | **Expires 30 days after issue.** |
| W4 | **Cannot combine with another code** — not a second reward code, and not a promo code. |

Because W1–W4 are all server-side facts, this section **cannot be built without Blaze + Cloud Functions** — see §6 D2. The current client-side promo table (`Core/Payments/PromoCode.swift`) is display-only sandbox data and is not a model for this.

**Where the discount applies.** To **upgrading** a plan only — not to a first purchase at the entry tier, not to renewals, and not to any non-subscription item.

---

## 5. Groups, stars and where points live

| Plan | Group spaces |
|---|---|
| Free | **1** |
| Plus | **5** |
| Pro | **unlimited** |

- These are the same values as the plan catalogue (`Core/Payments/PaymentCatalogue.swift`, `includedGroupSpaces`) and are **currently display-only** — the limit is shown on the compare screen and enforced nowhere. See §6 D4.
- **Stars and group ranking start from zero in each group.** A student joining a second group starts at zero there; nothing follows them.
- **Reward points stay on the account.** Points are not per group and are not reset by leaving, joining or switching groups.

### Group size (team decision)

Members per group is a **separate decision** from how many groups a plan may own (the table above).

| Plan | Members per group |
|---|---|
| Free | **5** |
| Plus | **15** |
| Pro | **30** |

- **Not enforced anywhere today**, and **no member limit exists in the code**: `StudyGroup` exposes only `memberCount` — no cap, no capacity, and no check when a member joins.
- This is a decision to build against, not a description of current behaviour.

---

## 6. Dependencies and open decisions

| # | Dependency / decision | Who | Why it blocks |
|---|---|---|---|
| **D1** | **Who builds ratings** — the F09 owner and the F12 owner | **F09 owner** (Group Revision Spaces — the groups/rating store) and **F12 owner** (Admin & Moderation — the report kind) — both M4 Shahad under Version 3 | Ratings **storage and UI belong to F09**, next to `StudyGroup` / `GroupStore` (`Core/Groups/`). The **report kind** is **F12** (`ReportedContentKind`, `Core/Admin/ContentReport.swift:25`). The **screens** a star control would sit on are **F03** (`Features/Summaries/SummaryResultView.swift:3`), **F04** (`Features/Flashcards/DeckDetailView.swift:11`), **F05** (`Features/Quizzes/QuizTakeView.swift:11`, scorecard at `:227`) and **F09** (`Features/Groups/GroupDetailView.swift:14`). One owner must build the store or it is built twice and neither copy is canonical. `ReportedContentKind` is `summary · deck · quiz · comment` with **no material case**, so the reporting surface is not ready either |
| **D2** | **Blaze plan + Cloud Functions for server coupons** | **Saleh (M1)** | W1–W4 are server facts. `createCharge` takes a plan id and a term only and resolves the price from a server table; there is no code, no redemption record, no expiry job and no promo lookup. The `promoCodes` collection is declared in the rules with client read denied and **no callable serving it** |
| **D3** | **`AICostGovernor` plan bug** | unassigned | `AICostGovernor.plan` is a `let` and the live container builds the governor with its default `.free`, so **every account is capped at the Free allowance (15 cloud generations a day)** whichever plan it holds. Any reward or entitlement computed from the plan tier would be computed against the wrong tier |
| **D4** | **Display-only plan limits** | unassigned | Materials (20 / 200 / unlimited) and group spaces (1 / 5 / unlimited) are defined in the catalogue and used **only** for labels on the compare and receipt screens. §5 cannot be enforced, and points cannot be tied to a real quota, until they are actually checked |
| **D5** | **A stable member id inside a group** | F09 owner (M4) | `GroupMember` holds only `id`, `name`, `isOwner` and `isOnline` (`Core/Groups/StudyGroup.swift:26-45`). That `id` is a locally generated UUID, **not a Firebase uid**; the duplicate guard matches **by name** (`contains(memberNamed:)`, `:177-180`); there is **no leave path** and **no member cap** anywhere (§5's limits are unchecked). A per-user rating and any quorum rule need a stable account identifier on the member row before they can be enforced — today two students with the same display name are one member, and one student on two devices is two |

---

## 7. Account sharing (team decision)

**Design only — not built.**

- The **plan** and the **daily counters** belong to the **account**, not to the device. Signing in on a second device keeps the same plan and the same usage; reinstalling the app does not reset the day's allowance.
- **Unlimited AI is subject to fair use.** "Unlimited" on Pro means no per-day quota, not an exemption from fair-use limits.
- **Full protection against sharing an account needs the server** — Blaze + Cloud Functions — and **is not implemented**. Until then, sharing cannot be detected or prevented, and this section records the intent rather than a control.
- Today the AI counter is held in memory and is lost when the app relaunches, so the account-level rule is not yet true in the app.

## 8. Not built — what this proposal does not claim

- No progress card, no points ledger, no **content** rating store, no star or ranking, no reward code, no redemption screen.
- **One star control already exists — for F15 answers only.** `AnswerFeedback` carries `rating: Int` 1…5 (`Core/Coach/AnswerFeedback.swift:52`, clamped with `max(1, min(5, rating))` at `:74`), `CoachStore.rate` **replaces** a student's previous rating of the same message (`Core/Coach/CoachStore.swift:42`), and the control is `Features/Coach/CoachChatView.swift:248-275`. There is **no** star control for materials, summaries, decks, quizzes, folders or groups — that is what this proposal adds, and it must not be confused with the F15 answer rating.
- No surface for "Ask tutor" on a weak topic and none for "Book a session".
- No subject field on Quiz, so **Mastery stays "Not available"**.
- No enforcement of the group-space limit in §5.

When any part of this is built, the status line of this file must change from **Proposed - not built**, and the numbers above must be read from code — never re-typed — or the two will disagree.

---

## 9. Team decisions

| # | Decision | What was decided | Spec |
|---|---|---|---|
| T1 | **Cap overflow** | an award that would cross the daily cap of **50** is credited **only up to the cap**; the remainder is **lost** | §2 |
| T2 | **Group sizes** | **Free 5 · Plus 15 · Pro 30** members per group — not enforced anywhere today | §5 |
| T3 | **Rating quorum** | a rating counts only after `N` raters, `N = min(max(3, ceil(0.30 x other members)), other members)`; `0.30` is one named constant (`ratingQuorumFraction`) | §3 |
| T4 | **Account sharing** | the plan and the daily counters belong to the account, not the device; unlimited AI is fair-use; server enforcement not built | §7 |
| T5 | **Server-issued coupons** | reward codes are issued, single-used and expired server-side (Blaze + Cloud Functions), never on the client | §4, §6 D2 |
