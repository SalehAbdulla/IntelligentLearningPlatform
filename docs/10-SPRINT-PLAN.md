# 10, Sprint Plan & Individual Contribution

> **The Sprint component: 10% of the course, assessed individually.**
> Verbatim: *"Sprints (10%) – Individual assessment of each student's contribution and progress during the implementation of the group project."*

---

## 1. What is actually being assessed

Read the sentence closely, three words carry the whole design of this document:

| Word | Implication | Consequence for us |
|---|---|---|
| **Individual** | Not a group mark. Four separate marks | A strong teammate does **not** raise your score. Your own evidence is all that counts |
| **Contribution** | Work you personally did, produced, reviewed or verified | Must be attributable, per person, with timestamps |
| **Progress** | Continuous movement, not one end-of-project burst | Evidence must appear **across** the project, not in a single dump |

**Therefore:** every member must generate a visible, dated trail of their own work through every sprint, and it must be work they can *defend* in the VIVA.

---

## 2. What counts as your contribution

**The tutor has confirmed that using AI to write code is acceptable.** So the question is no longer *"did you write this by hand?"*, it is *"is there attributable work of yours around it, and can you defend it?"*

What the tutor **does** require: a branch-based workflow with meaningful, well-scoped commits, pushed regularly ([doc 12, Git Workflow](12-GIT-WORKFLOW.md)).

| Counts as your contribution | Does **not** count |
|---|---|
| Writing the specification, flow and acceptance criteria for your feature | Typing a prompt and accepting the output unread |
| **Reading, reviewing and correcting** generated code, with your corrections documented | Commits that only reformat or rename files |
| Writing the parts that matter by hand (scheduling maths, SM-2 intervals, security rules, state machines) | A single large commit at the sprint deadline |
| A **branch per feature with meaningful per-file commits**, pushed daily | Committing straight to `main`; `git commit -am "updates"` |
| Being the named **tester** for a feature and producing a real test log | "Attended the meeting" with no artefact |
| Debugging an integration failure to root cause | Work you cannot explain on demand |
| Authoring Figma frames named with your own student ID | Duplicated work a teammate already did |
| Writing documentation, references and test evidence | Anything you could not demo live |

> **The comprehension contract (§9) makes this real rather than cosmetic.** It is not busywork, it is the mechanism that turns "the AI wrote it" into "I own it, I can explain it, and I can change it."

---

## 3. Sprint cadence

> ⚠️ **Assumption to confirm:** the sprint boundaries and the final app/VIVA date are **not** stated in the Design Document brief. The cadence below assumes **five 2-week sprints** starting 28 Sep. **Confirm both with the tutor in the first interview** ([doc 01 §4](01-ROADMAP-PHASES-TODOLIST.md)) and adjust this table.

| Sprint | Dates | Theme | Demoable outcome at sprint review |
|---|---|---|---|
| **S0** | 28 Sep – 4 Oct | Foundation & requirements | App builds and runs; Firebase project live; feature table signed off; design system tokens frozen |
| **S1** | 5 Oct – 18 Oct | **Core loop MVP** | Sign up → upload a real PDF → get a real summary → generate cards → review them, on device |
| **S2** | 19 Oct – 1 Nov | **Assessment engine** | Generate + take a real quiz; study plan generated; progress dashboard populated from real data |
| **S3** | 2 Nov – 15 Nov | **Collaboration & monetisation** | Two accounts share a folder; live group quiz runs across two devices; Tap sandbox payment succeeds |
| **S4** | 16 Nov – 29 Nov | **Intelligence & polish** | F15 AI Coach answering grounded questions with citations; offline mode; RTL; accessibility pass |
| **S5** | 30 Nov – 13 Dec | **Hardening & VIVA** | Feature freeze; full regression; rehearsed demo; every member presents a feature they did *not* build |

**Design Document deadline (22 Oct)** falls inside S2. **Prototype deadline (12 Nov)** falls inside S3. Both are handled as fixed constraints inside those sprints, see [doc 01](01-ROADMAP-PHASES-TODOLIST.md).

**Rule:** a sprint is only "done" if the demoable outcome actually demos. Slipped scope moves to the next sprint and is recorded, never quietly dropped.

---

## 4. Per-sprint, per-member allocation

Each cell names the work that member personally owns that sprint, plus the evidence it produces. **This table is the spine of the sprint assessment**, it is what each member is judged on.

### S0 · Foundation & requirements (28 Sep – 4 Oct)

| Member | Owns | Evidence produced |
|---|---|---|
| **M1** Saleh | Firebase project + Auth + Firestore/Storage rules skeleton; requirements for F01, F02, F14 | `backend/` config, rules file, feature specs |
| **M2** Mohammed | AI feasibility spike: `FoundationModels` on a real device vs the Simulator, prompt prototype; specs for F03, F04, F05, F11 | Spike report, throwaway demo, prompt drafts |
| **M3** Tasbeeh | Xcode 27 project scaffold, `AppContainer` DI, `DesignSystem.swift` tokens, navigation shell; specs for F06, F07, F13 | Building app, token file, specs |
| **M4** Shahad | Figma file + 9 pages + component library + variables; specs for F08, F09, F10, F12 | Figma skeleton, component board |

### S1 · Core loop MVP (5 Oct – 18 Oct)

| Member | Owns | Evidence produced |
|---|---|---|
| **M1** Saleh | **F01** auth end-to-end (sign-up, email verification, role routing) + **F02** upload → compress → Vision OCR → Storage | Two features merged, test logs from M4/M3 |
| **M2** Mohammed | **F03** summary generation (tier 0 + tier 1) + **F04** flashcard generation with `@Generable` | Two features merged, prompt-eval notes |
| **M3** Tasbeeh | **F06** plan-wizard skeleton + **F07** activity-event writes; app-wide `LoadState` handling | Two skeletons, loading/empty/error states |
| **M4** Shahad | Figma P0 frames for groups A, C, D, E; **F10** bookmarking | Frames named per the rule, one merged feature |
| **M5** Fatema | *Joined 14 Oct, mid-sprint.* Git identity + `.mailmap` confirmed; reads F09's chat and F04's SM-2 engine to plan F16/F17; authors the first **F17** model files | First authored commits, a written plan, lane verified with `check-lane.sh M5` |

### S2 · Assessment engine (19 Oct – 1 Nov), *Design Document due 22 Oct*

| Member | Owns | Evidence produced |
|---|---|---|
| **M1** Saleh | **F12** admin shell + **F14** notifications; security-rules hardening + **emulator negative tests** | Merged features, passing rules tests |
| **M2** Mohammed | **F05** quiz generation + attempts + `topicMastery` writes; **F11** tutor review queue | Two features merged, test logs |
| **M3** Tasbeeh | **F06** adaptive re-planning + **F07** dashboard + weakness radar | Merged features, re-plan recording |
| **M4** Shahad | **F08** shared folders; Figma P0 for groups F, G, I; usability-test plan; Design Document assembly support | Merged feature, frames, test plan, doc sections |
| **M5** Fatema | **F17** Recall Space: cross-deck queue, learning steps, daily limits, session + tests; **F16** moderator model and the "cannot be removed" rules; Figma groups **N** and **O** | Two features merged, test logs; the F16/F17 frames were drawn by M1 and M3 |

### S3 · Collaboration & monetisation (2 Nov – 15 Nov), *Prototype due 12 Nov*

| Member | Owns | Evidence produced |
|---|---|---|
| **M1** Saleh | Realtime listeners for live sessions; rules for folders/groups; review-queue and moderation wiring | Merged PRs, rules tests |
| **M2** Mohammed | **F09** group-quiz generation; **F15** RAG index (chunking + `NLEmbedding` + retrieval) | Merged PRs, retrieval-accuracy log |
| **M3** Tasbeeh | **F13** Tap payments: SDK, order build, Cloud Function `createCharge`, webhook verification, entitlements | Sandbox payment recording, function logs |
| **M4** Shahad | **F09** live-quiz UI + leaderboard; **F12** moderation queue; **Figma wiring + `.fig` export + submission** | Merged PRs, submitted prototype |
| **M5** Fatema | **F16** moderation screens: presence banner, action sheet, tombstone, reason sheet, audit row; chat integration | Merged PRs, F16 test log |

### S4 · Intelligence & polish (16 Nov – 29 Nov)

| Member | Owns | Evidence produced |
|---|---|---|
| **M1** Saleh | **F14** local reminders + deep links; offline sync queue + conflict handling | Merged PRs, aeroplane-mode recording |
| **M2** Mohammed | **F15** coach UI, citation sheet, explain-level toggle, prompt templates in Firestore; AI quality review | Merged PRs, before/after prompt eval |
| **M3** Tasbeeh | AI cost governor, `aiCache`, admin AI-config screen; Instruments performance pass | Merged PRs, Instruments captures |
| **M4** Shahad | RTL Arabic, accessibility (VoiceOver / AX5 / contrast), dark mode, taxonomy management | Accessibility report, RTL capture |
| **M5** Fatema | **F17** stats (retention, maturity split, heatmap, streak) and the daily-limits UI; **F16** offline queue for moderation actions | Merged PRs, recordings |

### S5 · Hardening & VIVA (30 Nov – 13 Dec)

| Member | Owns | Evidence produced |
|---|---|---|
| **M1** Saleh | Security audit + rules re-test; regression of F01/F02/F12/F14; demo-data sealing | Audit report, test log |
| **M2** Mohammed | AI accuracy review across all generated artefacts; regression of F03/F04/F05/F11/F15 | Accuracy report, test log |
| **M3** Tasbeeh | Performance and stability pass; crash-free verification via Crashlytics; regression of F06/F07/F13 | Stability report, test log |
| **M4** Shahad | VIVA deck, demo script, **recorded walkthrough of every feature**, rehearsal coordination | Deck, script, recordings |
| **M5** Fatema | Regression of **F16/F17**; the **testing rotation** logs for F01, F05, F13; recorded walkthrough of her own two features | Test logs, recorded walkthrough |

> **Every member must appear in every sprint.** A blank cell is a lost individual mark, and it is visible to the marker.


---

## 5. Contribution evidence rules

The marker needs to attribute work to **you**. These are the only forms of evidence that count.

| # | Evidence type | Where it lives | Why it is credible |
|---|---|---|---|
| 1 | **Authored commits and PRs** on features you own | `git log --author`, GitHub PR list | Timestamped, attributable, code-level |
| 2 | **Sprint review demo** of your own work | Recorded review in `research/sprints/sprint-N/` | Shows you can operate what you claim to have built |
| 3 | **Review notes on AI-generated code**, what was wrong, what you changed and why | `research/reviews/` + the commit that fixes it | Proves genuine engineering judgement, not acceptance |
| 4 | **Test logs** for the features you test (per [doc 02 §7](02-FEATURE-LIST-OWNERSHIP.md)) | `research/testing/` | Independent verification by a named person |
| 5 | **Design and decision documents** you authored | `docs/` history, decision log | Design work is contribution |
| 6 | **Issue-board items you closed**, with linked PRs | GitHub Issues | Shows planned → done traceability |
| 7 | **Figma frames named with your own student ID** | The Figma file | The brief's own naming rule makes authorship provable |
| 8 | **Hand-written code** on the parts that matter (SM-2, scheduler, rules, state machines) | Commits you authored directly, not via Cline | The strongest possible evidence |

**Deliberately excluded:** prompting alone · reformatting-only commits · a single end-of-sprint commit dump · meeting attendance without an artefact · work you cannot demo or explain.

### 5.1 Commit discipline that makes attribution possible

```
feat(F04): SM-2 interval calculation and lapse handling      <- who did it is in --author
fix(F13): verify Tap webhook signature before writing entitlement
test(F12): add negative security-rules test for subscription write
docs(F06): plan wizard flow diagram and acceptance criteria
```
One feature per PR. Conventional Commits so the history is readable as a contribution record. **Never** push another member's work under your own name.

---

## 6. Contribution log template

Each member keeps their own log per sprint. This is the artefact you hand over if contribution is ever questioned.

**File:** `research/sprints/sprint-<N>/<yourname>-contribution.md`

| Date | Task / feature ID | What I personally did | Evidence (commit / PR / file) | Hours | Blocker |
|---|---|---|---|---|---|
| 07 Oct | F02 | Wrote the chunking spec; reviewed Cline's OCR pipeline and fixed the page-offset bug | PR #14, commit `a1b2c3d` | 4 | none |
| 09 Oct | F02 | Tested 6 scan types; found 2 OCR failures, raised bugs | `research/testing/F02-log.md` | 2 | needs a clearer scan sample |
| 12 Oct | - | Sprint review: demoed upload → OCR → library | `research/sprints/sprint-1/review.mp4` | 1 | - |

**Rules:** log within 24 h · one row per work session · always link evidence · never back-fill a whole sprint at once (it reads as fabricated and defeats the point).

---

## 7. Sprint ceremonies

| Ceremony | When | Duration | Output |
|---|---|---|---|
| **Sprint planning** | Monday, sprint start | 45 min | Sprint goal + task board with per-member assignments |
| **Async stand-up** | Every weekday | 5 min | 3 lines in the team channel: done · doing · blocked |
| **Mid-sprint check** | Thursday | 20 min | Unblock, re-scope, protect the sprint goal |
| **Sprint review & demo** | Final Sunday | 60 min | **Every member demos their own work.** Recorded |
| **Retrospective** | After the review | 30 min | One thing to keep, one to change |

**Evidence committed to `research/sprints/sprint-<N>/`:** `goal.md` · `board.png` · `review.mp4` (or screenshots) · `retro.md` · each member's contribution log.

---

## 8. Definition of done for a sprint

A sprint counts as complete only when **all** of these hold:

- [ ] The sprint's **demoable outcome actually demos**, live, from the real app — **reconciled 28 Oct 2026: not yet.** [`research/demo/regression-log.md`](../research/demo/regression-log.md) carries the eight-step table with **ten blank run rows** and an empty failure table, so no live run is recorded anywhere. The run sheet, the per-step fallback lines and the injected-failure plan are ready; the runs are not.
- [ ] Every member demonstrated something they personally built or fixed — **reconciled 28 Oct 2026: not yet.** No `review.mp4` and no `review/` exists in the tree, and `board.png` and `retro.md` are absent from all three sprint folders. [Doc 11 §4](11-APP-IMPLEMENTATION-VIVA.md) gives every member a slot in the five-minute demo, so the *intent* is recorded — but nothing is filmed.
- [ ] Every member's contribution log is written and evidence-linked — **reconciled 28 Oct 2026: 1 of 5.** `research/sprints/sprint-1/saleh-contribution.md` is filled from real commits on **7, 8, 14 and 15 Oct**. The other four — `mohammed`, `tasbeeh` and `shahad` in sprint-1, `fatema` in sprint-2 — are **empty templates** (headers and column titles, no rows), and `sprint-2/saleh-contribution.md` is empty as well.
- [ ] Slipped scope is explicitly recorded and re-planned (not silently dropped) — **reconciled 28 Oct 2026: recorded, but not as a sprint slip.** Three deferrals are on the record in [doc 09](09-RISKS-OPEN-QUESTIONS.md): **D28** (the Group M frame rebalance, deferred to the prototype submission), **Q11** (the B03 exam-date pickers deferred to F06) and **R25's Option 1** (wiring the two caps, kept as follow-on work). What is missing is the per-sprint line: *"Slipped scope recorded and re-planned"* is unchecked in **all three** `research/sprints/sprint-<N>/goal.md` files. The decision register is the stronger artefact — the sprint files should point at it rather than restate it.
- [x] The app builds clean on `main` with **zero warnings** and tests passing — **verified 28 Oct 2026 from CI, not from a local build.** `main` is **0 commits behind `develop`** (`git rev-list --count origin/main..origin/develop`), and its latest run — the #144 merge, run `40118660391` — concluded **success**, with `Test Suite 'All tests' passed` and **0 occurrences of `warning:`** in the 4,680-line job log. The four `error:` strings in that log are a workflow `echo`, the script's own grep pattern, and the Foundation symbol `readDataUpToLength:error:` — **none is a compiler error**. *Limit stated rather than hidden:* CI sets no warnings-as-errors flag, so "zero warnings" rests on the log containing none, not on the build refusing them.
- [ ] Sprint artefacts committed to `research/sprints/sprint-<N>/` — **reconciled 28 Oct 2026: the files are committed, the set is incomplete.** Present and tracked: `sprint-0/goal.md`; `sprint-1/goal.md` plus the four sprint-1 contribution files; `sprint-2/goal.md` plus two sprint-2 files. **Absent from every sprint: `board.png`, `review.mp4`/`review/`, and `retro.md`** — the same three artefacts that hold the two boxes above open.


---

## 9. The comprehension contract

**Corrected framing, the tutor has confirmed that using AI to write code is acceptable.** So this contract is *not* about proving you hand-wrote anything. It addresses the risk that remains:

> **The risk:** AI writes code fast. If nobody reads it, then in the VIVA a marker can say *"open your feature's view model and explain this function"*, and "the AI wrote it" fails a **must-pass** component. The tutor's permission removes the *authorship* problem. It does **not** remove the *understanding* requirement.

What the tutor **does** require: branches, meaningful commits, and regular pushes ([doc 12, Git Workflow](12-GIT-WORKFLOW.md)).

| # | Rule | Enforced by |
|---|---|---|
| 1 | **Disclose AI use on every PR**, which tool, for what. Permitted, but it must be stated. | PR template |
| 2 | **Read and review every generated line before it is committed.** Record what you corrected. | `research/reviews/` |
| 3 | **No PR is merged for code you cannot explain.** Every PR body carries a 3-sentence plain-English explanation of what the code does and why. | PR template |
| 4 | **Change something yourself each sprint**, a label, a bug, a layout, a validation rule. Not because hand-writing is required, but because **making a change is the fastest way to actually understand code**. | commit tagged `hand:` |
| 5 | **Weekly "explain it" drill (15 min):** one member opens *another* member's feature and explains it from the code, unprompted. | rotation, logged |
| 6 | **Record a 2-minute walkthrough of your own feature each sprint**, narrating what it does and how. | `research/sprints/sprint-N/` |
| 7 | **Maintain a one-page cheat sheet:** purpose · key files · data touched · hard parts · limitations. | `research/cheatsheets/<name>.md` |
| 8 | **Be able to name the trade-offs**, what you chose, what you rejected, and why. | cheat sheet + rehearsal |

**Why rules 7 and 8 matter most:** in the VIVA, "explain any part of the app" is really testing whether you know *where things live and why*. A cheat sheet per member turns that from a risk into an advantage.

---

## 10. Risks specific to the sprint component

| Risk | Mitigation |
|---|---|
| One member does most of the work; others have thin evidence | The §4 allocation table guarantees every member owns features in every sprint. The Monday stand-up asks each person for their own tasks |
| Contribution is real but undocumented | Contribution logs are due within 24 h and are part of the sprint's definition of done |
| End-of-sprint commit dumps look fabricated | Work in small commits daily; the review requires a live demo of your own work |
| A member can't explain their feature at review | Rules 2–6 of the comprehension contract catch this from sprint 1, not at the VIVA |
| Sprint dates assumed wrongly | Confirm both cadence and the demo date with the tutor in the first interview |
| AI writes the code, so contribution feels intangible | §2 defines exactly what legitimately counts, and the branch/commit workflow in [doc 12](12-GIT-WORKFLOW.md) turns it into timestamped, attributable evidence |
| **Commits go straight to `main`, or carry meaningless messages**, directly missing the tutor's stated requirement | `tools/commit.sh` refuses protected branches and rejects non-conventional messages · [doc 12](12-GIT-WORKFLOW.md) §3 golden rules · sprint review checks the branch list |
| **One member's branch history shows almost no commits** | Daily-push rule (golden rule 4); the `git log --author` check in [doc 12 §9.1](12-GIT-WORKFLOW.md) surfaces it before the review |

---

## 11. Final implementation sprint — 29 November to 5 December 2026

> **The implementation phase has started. 5 December 2026 is the submission deadline, not the start date.**
> This schedule supersedes nothing above; it adds the sprint that the work is now being delivered in.

| Date | Objective | Evidence due at the end of the day |
|---|---|---|
| **Sat 29 Nov** | Documentation synchronized and published; every member has an actionable backlog; each member **starts implementation today** | published documentation · each member's first commit on a `feat/Fxx-*` branch |
| **Sun 30 Nov** | All five actively implementing their **priority-1** items | one commit per file, daily contribution-log row |
| **Mon 1 – Tue 2 Dec** | Priority-1 complete; cross-feature integration begins | per-feature test output · integration notes |
| **Wed 3 Dec** | Testing, debugging, correction | test logs, defect list with fixes |
| **Thu 4 Dec** | Final verification, contribution evidence, demonstration preparation | screenshots, pass/fail walk-through, cheat-sheet updated |
| **Fri 5 Dec** | **Submission** | submitted artifact + contribution record |

**Priority order for the sprint (all features):** *implementation-critical behaviour* first —
authorization, persistence, validation and failure states — and **cosmetic prototype polish last**. A member who
runs out of time must have shipped a smaller correct thing, not a larger broken one.

**Per-member daily deliverables** live in each member handover and its entry point, which now carry the same
schedule and the same priority rule.

**What must not happen:** no reconstructed implementation of working code (`OWN-19`, `TASK-15`), no test weakened
to make a build green, no fabricated contribution evidence (`OWN-16`, `OWN-20`), and no commit, push or PR without
its own approval (`FC-20`).

**Assessment readiness:** each member must be able to explain their own code in the instructor's in-person
observation — the comprehension contract in §9 is unchanged, and a feature nobody can explain is not done.
