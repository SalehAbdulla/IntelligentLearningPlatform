# F07–F13 — Contribution and rewards (proposal)

> ## Status: **Proposed - not built**
>
> | Field | Value |
> |---|---|
> | **What this is** | a product specification for **contribution points, ratings, progress cards and upgrade rewards** across **F07 Progress** and **F13 Subscription** |
> | **What this is NOT** | implemented. No screen, store, model, Firestore rule, Cloud Function or string key described here exists. **Every number below is a requirement, not a description of the app** |
> | **Features** | F07 Progress Tracking (owner M3 Tasbeeh — see [doc 02](../../docs/02-FEATURE-LIST-OWNERSHIP.md) §2) · F13 Subscription & Payments (owner M3) |
> | **Feature specs this extends** | [F07 handover](../../docs/handover/F07-PROGRESS.md) · [F13 handover](../../docs/handover/F13-PAYMENTS.md) |
> | **Seams it would touch** | `Core/Progress/` · `Core/Payments/` · `Features/Progress/` · `Features/Subscription/` · group membership in `Core/Groups/` |
> | **Registers** | decisions in [doc 20](../../docs/20-DECISION-REGISTER.md) · cross-feature contracts in [doc 21](../../docs/21-CROSS-FEATURE-CONTRACTS.md) · open risks in [doc 09](../../docs/09-RISKS-OPEN-QUESTIONS.md) |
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
- What happens to an award that would cross the cap (e.g. a +20 upload with 45 points already earned that day) is **not fixed by this proposal** and must be decided before build.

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

---

## 6. Dependencies and open decisions

| # | Dependency / decision | Who | Why it blocks |
|---|---|---|---|
| **D1** | **Who builds ratings** — the F10 owner or the F12 owner | **F10 owner** (Bookmarks) and **F12 owner** (Admin & Moderation) — both M4 Shahad under Version 3 | A rating needs a store (F10 item territory) and a moderation path (F12). Two owners means exactly one must build it, or it is built twice and neither copy is canonical. `ReportedContentKind` today is `summary · deck · quiz · comment` with **no material case**, so the reporting surface is not ready either |
| **D2** | **Blaze plan + Cloud Functions for server coupons** | **Saleh (M1)** | W1–W4 are server facts. `createCharge` takes a plan id and a term only and resolves the price from a server table; there is no code, no redemption record, no expiry job and no promo lookup. The `promoCodes` collection is declared in the rules with client read denied and **no callable serving it** |
| **D3** | **`AICostGovernor` plan bug** | unassigned | `AICostGovernor.plan` is a `let` and the live container builds the governor with its default `.free`, so **every account is capped at the Free allowance (15 cloud generations a day)** whichever plan it holds. Any reward or entitlement computed from the plan tier would be computed against the wrong tier |
| **D4** | **Display-only plan limits** | unassigned | Materials (20 / 200 / unlimited) and group spaces (1 / 5 / unlimited) are defined in the catalogue and used **only** for labels on the compare and receipt screens. §5 cannot be enforced, and points cannot be tied to a real quota, until they are actually checked |

---

## 7. Not built — what this proposal does not claim

- No progress card, no points ledger, no rating store, no star or ranking, no reward code, no redemption screen.
- No surface for "Ask tutor" on a weak topic and none for "Book a session".
- No subject field on Quiz, so **Mastery stays "Not available"**.
- No enforcement of the group-space limit in §5.

When any part of this is built, the status line of this file must change from **Proposed - not built**, and the numbers above must be read from code — never re-typed — or the two will disagree.
