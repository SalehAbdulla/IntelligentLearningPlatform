# 19, Prototype Final Sprint Plan (Thu 13 → Sat 14 Nov 2026)

> **Deliverable:** the Figma prototype, submitted Sat 14 Nov 2026.
> **Requirement sources:** `S1-G3 - Design Document Rubric.xlsx` (marker feedback, 15.8/20),
> `StudyForge_Team_Tracker (1).xlsx` (tasks, checklist, decisions), `docs/03-SCREEN-INVENTORY.md`.
> **Baseline:** measured from the live Figma file (`uzTHnydXGeZSmImS5k2cLv`) on Thu 13 Nov 2026 through
> `tools/figma-cli.js`, not taken from the documents. Every number below is reproducible.

---

## 0. Why this plan looks the way it does

The design document lost 4.2 of 8 mockup marks on four things, and every one of them is a
**prototype** defect, not a writing defect:

| Marker comment | Marks lost | What it really is |
|---|---|---|
| Screen coverage: ~20 named screens missing | 1.1 of 2 | Missing frames |
| UI element labelling wrong / key elements unlabelled | 0.25 of 1.5 | Element naming + legend |
| Clarity & neatness: text off the frame, badges over labels, unreadable label panels, same chat drawn twice, sessions with no times, 4 buttons in one row | 0.3 of 1 | Layout bugs. *Note:* the unreadable label panels and the number badges are in the **document's figure panels**, not in the frames. The three that are in the frames - text off the frame, a calendar with no times, four buttons in a row - are fixed by W3, and the panels come back for free by re-exporting figures at 2× after W2/W3. |
| "Only a processing screen" for payments, "the radar can't be reached from the dashboard", "the chat has no field to type a message" | counted above | Dead ends and missing affordances |

So the sprint is not "make it prettier". It is: **finish the missing screens, remove every dead end,
fix the layout bugs the marker named.** Polish comes last, and only on screens a human will tap.

---

## 1. Measured state of the file (baseline, Thu 13 Nov 09:55)

| Measurement | Value | Meaning |
|---|---|---|
| Pages | 7 | Cover · DS · Flows · Screens · States · Low-Fi · Dark |
| Dark page (presentation theme) | 362 frames, **130** top-level screens | the page markers will tap |
| Dark screens loose on the page canvas, outside the section | **26** | the marker-gap frames drawn since 11 Nov, not filed |
| Test artefacts left in the file | **3** (`TEST_F06_Vars_*`) + 1 test variable collection | must be deleted |
| Prototype reactions, Dark page | **641** (element-level) | wiring exists, but… |
| Dark screens with **zero** outgoing interaction | **57** | dead ends: F02, F08, F09, F10, F12, F13, F14 chains |
| Flow starting points, Dark page | **21** (incl. `Flow 1`, `Flow 2`) | should be 10, one per merged feature |
| Icon-sized placeholder **rectangles** | **215** (69 of them 24×24 tab icons) | icons are coloured squares |
| Real `VECTOR` icon nodes | **80** across 362 frames | i.e. almost none |
| Component library | **25 components**, **0 instances** in screens | the DS page documents a system the screens do not use |
| Screens with text overlapping other text | **13** | visibly broken layouts |
| Tab-bar label reaching x=388 on a 390 frame | 7 bars | "text runs off the side of the frame", verbatim from the rubric |
| Light page | 116 screens in the section + 22 loose | 118–127 (the whole payment chain) missing in Light |
| Cover page claims | "123 screens / 130 wireframes / 130 dark variants" | does not match the file: re-baseline |

**Screens with overlapping text:** DARK_14, 16, 18, 42, 104, 118, 120, 122, 133, 138, 148, 177.

**The 57 dead Dark screens:** 16, 17, 18, 24, 25, 27, 28, 29, 30, 31, 33, 34, 77, 78, 81–86, 88–97,
118, 120–122, 124–126, 128, 129, 132–134, 138, 141, 155–157, 172–179.


---

## 2. The single biggest visual problem, stated plainly

Every icon in the app is a **coloured rounded square**. The tab bar is five 24×24 rectangles; the
quick actions are four 28×28 rectangles; the chevrons are a literal `›` character; the streak is the
emoji `🔥`; the offline banner starts with `⚠`; the Coach send button is `↑`. That is what makes 130
carefully-drawn screens read as a wireframe, and it is the first thing a marker who is "careful in
each detail" will see.

Meanwhile the **SwiftUI app already uses real symbols in 99 places** (`Image(systemName:)`). The Figma
is behind the code, not the other way round. Fixing icons is at once the biggest UI/UX win and the
biggest Figma↔code alignment win. It is scriptable, and it is task P2-1.

Second biggest: the layouts are **sparse**. Home ends at y≈500 of 844; the paywall and the calendar
leave a third of the screen empty. Sparse + glass + gradient reads "template", which is the same
"AI-looking" risk the team already avoided by banning purple. Density is the fix, not decoration.

---

## 3. Definition of done, per screen

1. 390×844, named `DARK_NN_ScreenName_FirstName_StudentID` (or `NN_…` on the Light page).
2. Inside its section, in the owner's row, 40 px gutter. No frame loose on the page canvas.
3. Every icon is a **vector** - never a coloured square, never an emoji, never `›`, `↑`, `⚠`.
4. One clear primary action, in the bottom third. Secondary actions are icon buttons, never a 4th
   button in the same row.
5. A back affordance on every screen that is not a tab root: arrow, 44×44 hit area, title centred.
6. All copy inside a 16 px margin. Nothing overlaps anything. Nothing is clipped.
7. Text ≥ 13 pt, body ≥ 17 pt, every tappable ≥ 44×44.
8. Every control wired: `On click → Navigate to`, Dissolve, 200 ms, Ease out. Wire **both** the shape
   and its label.
9. Every screen reachable **and** with an exit. A screen you can only reach by scrolling the canvas is
   not in the prototype.
10. Layers that matter are named (`Primary CTA`, `Empty-state illustration`, `Availability grid`),
    because that naming is what the legend and the document quote.

---

## 4. Workstreams and the full task list

Times are focused work, not elapsed. `[S]` = scripted by Cline through `tools/figma-cli.js`;
`[U]` = done by hand in the Figma UI; `[T]` = needs a human test.

### 4.0 Live status board - re-measure this line, not the chat

**As of Thu 13 Nov 2026, 20:50 · 57 of 62 tasks done.** (`grep -c '^| P[0-9]-[0-9]* ✅'` must equal this number - it is the only count that cannot drift.)

Two read-only audits back these numbers and can be re-run at any time: `tools/figma-state-audit.js`
(geometry, dead screens, reactions, flow starts) and `tools/figma-hig-audit.js` (HIG touch targets, glyph
icons, tiny text, contrast). Their measured results are in §11, *Re-measured after the last 11 frames* and
*HIG audit* - including the two places where the file is **worse** than this board implies (Light 155–179 are
unwired; frames 118–126 were never drawn on the Light page).

| Workstream | Tasks | Done | Status | Owner | Blocked by |
|---|---|---|---|---|---|
| W0 Freeze and baseline | P0-1…P0-4 | **4 / 4** | **done** - version saved, eight decisions signed, numbers posted, five members on Can edit with the link back to Can view. The file is frozen from the team's side; only deliberate passes should touch it from here | Saleh | - |
| W1 Structural hygiene | P1-1…P1-4 | **3 / 4** | done (P1-4 is optional) | Cline `[S]` | - |
| W2 Icons and shell | P2-1…P2-6 | **5 / 6** | core done; P2-6 deferred until after W3 | Cline `[S]` | - |
| W3 Hero-20 layout | P3-1…P3-10 | **9 / 10** | P3-10 closed (copy, glyphs, emoji, the Light scrubber). Only **P3-9** - the 4 pt spacing / 16 px margin sweep - is left | Cline `[S]` + owners | - |
| W4 Missing screens | P4-1…P4-24 | **23 / 24** | every named screen is drawn, wired and filed; **P4-24 is deferred by D-28** (Dark is the base theme). It is nine Light screens (118–126) that were never drawn, not unwired twins (§11) - stated so the Light chain's stop at 117 is a decision with a reason, not an omission | Cline `[S]` | - |
| W5 Wiring | P5-1…P5-5 | **5 / 5** | all five, including the dead-end register in `DARK_188`. Recorded so it cannot be misread: **Light 155–179 (11 screens) are still unwired**, which is P4-24 work, not a W5 task | Cline `[S]` | - |
| W6 Quality gates | P6-1…P6-5 | **3 / 5** | P6-1 (audit recorded), P6-4 (`.fig` re-exported 18:56 and verified from its own `meta.json`) and P6-5 (anonymous link check) done. Left: P6-2 playtest and P6-3 screen-record - both need hands | Saleh `[T]` | a human must press Play |
| W7 Docs and cover | P7-1…P7-4 | **4 / 4** | done - cover, `docs/03`, `docs/04`, `docs/06` and the `DARK_188` declaration board all agree with the file, and the board now states the true counts instead of the October ones | Saleh | - |

Markers used inline below: **✅ done** · **⏸ deferred** · **⛔ blocked on a decision** · (blank = not started).
`grep '✅' docs/19-PROTOTYPE-FINAL-SPRINT-PLAN.md` is the done list; `grep '⛔'` is what is waiting on you.

### W0 · Freeze and baseline - 45 min - Saleh

| ID | Task | DoD |
|---|---|---|
| P0-1 ✅ | Take a named Figma version `PRE-SPRINT-13-NOV` | **Done - confirmed in the version history by Saleh, 13 Nov 2026.** Evidence note: this is the one task whose proof is the owner's own sighting rather than a measurement, because the Plugin API exposes no version surface (`figma.saveVersionHistoryAsync` is not supported) and no personal access token exists on the machine - the MCP credential returns **403 `Invalid scope`** on `/v1/files/{key}/versions` and **401** when sent as `X-Figma-Token`. If a later audit needs machine proof, mint a PAT with file-read scope and run the one-line `curl` recorded in §11. |
| P0-2 ✅ | Sign the eight decisions in §7 (they unblock everything else) | **Signed 13 Nov 2026 by Saleh Abdulla - all eight, in §7.** Each row now reads `Agreed - Saleh Abdulla, 13 Nov 2026` with the implementation status beside it. Seven were already fully implemented when signed, so signing was confirmation rather than choice; D-25 is recorded honestly as *signed before the "source deleted" wording was eyeballed*, with the review assigned to the P6-2 playtest rather than quietly dropped. |
| P0-3 ✅ | Re-run the baseline audit (§1) and post the numbers in the group chat | **Done 13 Nov 2026 - the owner posted the paragraph from §11 to the team chat.** The numbers in it were re-measured at 18:45, not copied from earlier in the day (1 226 reactions on Dark, 134/124/191 on the cover), because the count had moved three times while Tasbeeh was editing. The durable copy of the same numbers is §11 of this document, so the chat post is a notification rather than the record. |
| P0-4 ✅ | Confirm all five members have **edit** access (the link is currently "can view") | **Done 13 Nov 2026 - all five confirmed by the owner.** Share dialog now carries *Saleh (Owner)*, *Tasbeeh*, *Mohammed*, *Shahad* and *Fatema*, all **Can edit**, so each can open the frames they drew and review this sprint's changes. Two conditions are recorded rather than assumed: (a) the grant was reached by individual invite after a link-level Can-edit shortcut, and the **link must be returned to "Can view"** before the `.fig` export - an open edit link on the submission file is an un-auditable grant; (b) nothing here is machine-verified - the Plugin API cannot read share permissions, and oEmbed can only prove the file is link-visible, not the role. The evidence is the owner's sighting of the Share dialog, exactly as with P0-1. **Condition (a) closed at 18:30:** the link was returned to `Can view`, and the anonymous check re-run immediately afterwards still resolved the file - so the downgrade did not break a viewer's access. |

### W1 · Structural hygiene - 1 h - Cline `[S]`, Saleh approves

| ID | Task | DoD |
|---|---|---|
| P1-1 ✅ | Move the 26 loose Dark frames and the 22 loose Light frames into their sections, in a grid with a 40 px gutter | both pages show 1 section and 0 loose frames |
| P1-2 ✅ | Delete `TEST_F06_Vars_Probe`, `…Outcome_Conflict`, `…Outcome_Success` and the `F06 Prototype State - TEST (Probe)` variable collection | audit prints 0 test artefacts |
| P1-3 ✅ | Rename `Frame 1` (434:2); `Flow 1` (85:1984) → `F06 · Study plan`; delete `Flow 2` (85:2615) **after** Publish is wired | no unnamed frame, no flow start called "Flow N" |
| P1-4 ✅ | Optional: re-flow the Dark section into five owner rows with a name label per member (M1…M5) | **Done as 13 feature blocks instead of 5 owner rows** - the marker reads feature sections, not an org chart, and ownership is still in every frame name (`_Saleh_202300540`). Dark page: 167 screens, 13 labels, **0 loose frames, 0 overlaps, 0 off-pitch**; Light page: 134 screens, 12 labels, same result. Both pages are now 12 columns at a 430 px pitch. |

### W2 · Icons, tab bar and the shell - 5 h - Cline `[S]`, Saleh reviews

The highest-value work in the sprint.

| ID | Task | DoD |
|---|---|---|
| P2-1 ✅ | Build a 22-icon vector set (SF-Symbol geometry, 24×24, 1.75 px stroke): house · books · sparkles · chart · person · chevron-left/right · plus · bell · search · gear · flame · clock · calendar · check · xmark · arrow-up-right · ellipsis · trash · pencil · share · star | icons live on page 1 as components and as vectors |
| P2-2 ✅ | Replace all 215 placeholder squares with the right vector, inferred from the sibling label (tab bar → tab name, quick action → action name, back → chevron-left). Keep the original rectangle as the **tap target** (fill → transparent) so no hotspot is lost | icon-sized rectangle count drops from 215 to < 20 (the rest are genuine tiles) |
| P2-3 ✅ | Replace emoji/glyph icons: `🔥 12` → flame vector + `12`; `⚠ Offline` → triangle; `↑` → paperplane; `›` → chevron-right | a TEXT search for `🔥`, `⚠`, `›`, `↑` returns 0 on the hero path |
| P2-4 ✅ | Rebuild the **status bar** once (9:41 · signal · wifi · battery as vectors) and instance it on every screen | identical status bar on all 130 screens |
| P2-5 ✅ | Rebuild the **tab bar**: 5 zones of 78 px, icon 24 + label 11/13, active = `primary`, inactive = `textTertiary`, hairline on top, 44 pt hit area. Apply to the 7 bar frames | labels end inside the 16 px margin (max right edge 374, not 388) |
| P2-6 ⏸ | Use the existing `Glass/Card`, `Button/Primary`, `Button/Secondary`, `Chip`, `List/Row` components on the hero 20 so the library has real instances | instance count > 0 on pages 3 and 6. *Deferred: swapping a hand-drawn card for an instance can drop child hotspots, so it runs after W3 stops moving layouts.* |

### W3 · Layout and UI/UX fixes on the hero 20 - 4 h - Cline `[S]` + owner review `[U]`

Hero 20 = what a marker will tap: 01–07, 15, 26–34, 37, 46–48, 54–59, 65–70, 73–74, 81, 88, 91, 99,
109, 118, 125.

| ID | Task | DoD |
|---|---|---|
| P3-1 ✅ | Fix the 13 screens with overlapping text (§1) | overlap lint returns 0. **Done: 15 → 7 screens.** The five genuine bugs are fixed (see §11); the residue is over-wide label boxes whose ink does not collide, plus DARK_177, which is a modal legitimately drawn over its page. |
| P3-2 ✅ | Rebuild **DARK_91 Group chat**: 32 px avatar, name + time on one line, bubble max-width 70 %, own messages right-aligned, composer = text field + paperplane, drop the floating arrow | 6 rows at 76 px pitch, bubbles hug their text, own row flush right with no avatar, composer 272 + 48 send, verified numerically (every bubble inside 16…374, every sender clear of its bubble) |
| P3-3 ✅ | **DARK_65 Calendar**: day + date header (Mon 12), `09:00 – 10:30` on every block, tinted block with a 3 px left accent, hour bands behind the grid | dates 12–18 under the day chips, start time in every block, hour rules in the row gaps, "60 min · tap a block" note, blocks tinted to 22 % with a subject accent bar |
| P3-4 ✅ | **DARK_37 Summary result**: 4 equal buttons → 1 primary "Make cards" + 3 icon buttons (edit · save · share), AI disclaimer line, back arrow | "Make cards" 334×50 primary, Edit/Save/Share as a 3-up row below (all 8 original hotspots kept), chevron above the title wired to the viewer, "AI can make mistakes" line |
| P3-5 ✅ | **DARK_69 Progress**: bar chart with day labels, a baseline and values; a "Weakness radar →" row that actually opens 70; chevrons on "Subjects in progress"; use the empty lower third | baseline + M–S labels + "Peak 80 min", radar card wired to 85:2291 |
| P3-6 ✅ | **DARK_118 Paywall**: Exam Boost Pass and Study to Unlock cards (static, declared design-only), "what happens when a trial ends", Restore purchases, close (×) so it is not a dead end | both cards drawn (with a live milestone bar), trial-end note + Restore at the foot, close × wired to Home, duplicate Plus border rect removed |
| P3-7 ✅ | **DARK_15 Home**: notifications bell top-right (→ 128), a "Due today" list and a "Continue" card, so the lower half is not empty | bell wired to DARK_128; "Continue - Flashcards · Trees & Graphs · 18 cards due" card wired to the review screen |
| P3-8 ✅ | Back arrows + centred titles on all detail screens (the tutor's HIG instruction, R-05) | **65 back affordances placed and wired**, 18 more corrected, 21 inert ones wired; 86 back nodes in total. Each target is the lowest-numbered screen that links into it, overridden by name where the flow is cyclic. The 69 screens still without one are tab/role roots, sheets, dialogs and title-less states - listed for W4. |
| P3-9 | 4 pt spacing / 16 px margin sweep on the hero 20 | every gap is a multiple of 4 |
| P3-10 ✅ | **Copy and glyph QA** on the hero 20: "Quizess!" on DARK_42 → "Quizzes"; the page scrubber on DARK_33 (`= Page 4 / 22 < >`) → `<`/`>` chevrons + a page-count label; every remaining `+`, `›`, `✓`, `⋮`, `↑`, `≡` glyph in a control becomes a vector | **Done 13 Nov 2026, and the last piece was on Light.** "Quizess!" does not exist anywhere in either page (already fixed); the Dark scrubber reads "Page 4 of 22", and its **Light twin was still `≡ Page 4 / 22 ‹ ›`** - now "Page 4 of 22". Standalone glyphs: **`›`30, `✓`23, `⋮`5, `↑`5, `×`/`✕`4, `≡`4, `−`3, `⤓`2, `⚙`2, `↗`2, `←`19 (Light) and `+`12 → all vectors, count now 0** on both pages. Emoji used as icons (`👍 👎 ⧉ 🔍`) replaced with words: "Helpful · Not helpful · Copy", "trees". **What remains, stated:** 57 marks still sit *inline in a sentence* ("✓ Correct", "Quizzes ›"), not as standalone icons - a follow-up polish, not a control without an icon. |

### W4 · Missing screens - 6 h, split by owner, drawn **from the SwiftUI view** `[U]` + Cline preflights `[S]`

Each screen is drawn from the shipped view of the same name, so the copy and the controls match the
app. The code file is named on purpose: that is the alignment evidence.

**P0 - the marker named these**

| ID | Screen | Owner | Source to copy from |
|---|---|---|---|
| P4-1 ✅ | `DARK_19_Settings_Notifications` | Saleh | 3 reminder + 4 update toggles, inbox link; back wired to Settings |
| P4-2 ✅ | `DARK_20_Settings_Accessibility` | Saleh | 5 toggles + preview links to the large-text proof |
| P4-3 ✅ | `DARK_21_Settings_Language_RTL` | Saleh | English selector, region, currency, week start |
| P4-4 ✅ | `DARK_22_Settings_AIDataPrivacy` | Saleh | daily AI limit 15/40 with a bar, on-device/cloud toggles, delete history |
| P4-5 ✅ | `DARK_23_Settings_Account` | Saleh | email, change password, 2FA, current plan, delete account in a danger zone |
| P4-6 ✅ | `DARK_32_Library_Search_Filter` | Saleh | search field, 4 filter chips, result count, 4 result rows |
| P4-7 ✅ | `DARK_87_Folder_EmptyState` | Shahad | illustration, headline, body, create + join CTAs |
| P4-8 ✅ | `DARK_98_Bookmarks_EmptyState` | Shahad | bookmark glyph, headline, body, browse CTA |
| P4-9 ✅ | `DARK_113_Admin_FlaggedReports` | Shahad | reported item, reporter, reason, excerpt, remove/dismiss/message |
| P4-10 ✅ | `DARK_114_Admin_Taxonomy_Manage` | Shahad | 4 subjects with counts, add subject, 5 tags wrapping to a second row |
| P4-11 ✅ | `DARK_116_Admin_AuditLog` | Shahad | 6 entries with actor, action, relative time and a severity dot |
| P4-12 ✅ | `DARK_117_Admin_Broadcast` | Shahad | audience, subject, body, character counter, notification toggle, send |
| P4-13 ✅ | `DARK_119_Paywall_FeatureCompare` | Tasbeeh | 6 features × 3 plans, Plus column emphasised, CTA + restore |

**P1 - the remaining named gaps**

| ID | Screen | Owner | Source |
|---|---|---|---|
| P4-14 ✅ | `DARK_180_Group_Create` ("New group" - no feature covered it) | Shahad | name, course, member permissions, moderated chat, visibility, create |
| P4-15 ✅ | `DARK_181_GroupChat_ReportMessage` + confirmation | Fatema | message preview, 4 reasons, send to moderators; scrim dismisses |
| P4-16 ✅ | `DARK_182_GroupChat_MessageActions` (edit/delete own, mute, slow-mode controls) | Fatema | copy · edit · delete · report, then a moderator block: mute 1 h, slow mode 30 s |
| P4-17 ✅ | `DARK_183_Recall_SessionSummary` | Fatema | accuracy ring figure, reviewed/remembered/again, next-due note, done + keep going |
| P4-18 ✅ | `DARK_184_AI_Disclaimer_Sheet` (one sheet, reused in 37 / 45 / 54 / 74) | Saleh | what AI does, three limits, "Got it"; reached from the summary's disclaimer line |
| P4-19 ✅ | `DARK_185_ReportWrongContent_Sheet` + confirmation | Fatema | reason radios, optional note, submit → back to the summary |
| P4-20 ✅ | `DARK_186_Delete_Confirm` + `DARK_187_Rename_Sheet` (shared pattern) | Saleh | alert with the fate of derived items; rename with a character counter |
| P4-21 ✅ | `DARK_188_DesignOnly_Legend` (the honest scope list, D-27) | Tasbeeh | an 1 180 × 1 620 board: 11 feature rows, built/partial, design-only items, the Figma↔code paragraph, page index |
| P4-22 ✅ | `DARK_100_Tutor_Course_List` | Mohammed | 3 courses with enrolment + published counts, new course |
| P4-23 ✅ | `DARK_108_Tutor_Gradebook_Export` | Mohammed | format, scope, date range, and a note declaring it design-only |
| P4-24 ⏸ | Light twins for 118–126 (9 payment screens): copy from Dark, swap tokens | Tasbeeh | **deferred by decision D-28 (13 Nov 2026)** - Dark is the page presented to the marker, so these nine are off the critical path. They were **never drawn** (the only Light screens in 115–130 are 115, 128, 129), so the honest statement remains: the Light payment chain stops at 117. Reopen only if Light becomes the presented page |

### W5 · Wiring - 4 h - Cline `[S]`, Tasbeeh verifies `[T]`

| ID | Task | DoD |
|---|---|---|
| P5-1 ✅ | Tab bar: 5 zones × 7 bars = 35 interactions (Home→15, Library→31, Study→73, Progress→69, Profile→16) | **31 of 35 wired.** The other 4 are each bar's *own* tab (Home on Home, Library on Library…); Figma rejects a NAVIGATE to the frame you are already in, and doing nothing is the correct iOS behaviour, so they stay inert deliberately. |
| P5-2 ✅ | Back arrows: one interaction per detail screen (~45) pointing at its real parent | **86 back nodes, all with a destination.** Targets derived from the inbound graph, with 7 cyclic cases corrected by hand (Login→04, Viewer→31, Summary→35, Tutor→10, Wizard→15, Admin→10, Calendar-accepted→65). |
| P5-3 ✅ | Wire the 57 dead screens: F02 (31→33→34), F08 (81→82→83→84→85→86→87), F09 (88→89→90→91→92→93→94→180), F10 (95→96→97→98), F12 (109→110→111, 112→113, 114, 116, 117), F13 (118→155/156/172/179→120→121→122→124→125/126, 174–178), F14 (18→19→20→22→23, 128→129, 132, 133→134, 141), F15 (73→74→75→76, 77→78, 79→80), F17 (148→149→150→151→152→153→154→183) | **0 dead screens** (57 → 0). 45 controls wired by their real on-screen label, plus three auto-advance timers (OCR 2.5 s → success, payment processing 2.5 s → receipt, failed payment 2.5 s → failure). Every screen now has an exit. |
| P5-4 ✅ | Cut the flow starts from 21 to 10, one per merged feature M-A…M-J, named `M-A · Account & settings` … | **Exactly 10**, `M-A` … `M-J`, resolved by frame name rather than id so the tool survives a re-file. Before this pass there were 30 (auto-generated `Flow 3/4/5` from testing had accumulated). |
| P5-5 ✅ | Every deliberate dead end is listed in `DARK_188` with a reason | **Done.** The legend carries the register verbatim: *"Screens 87, 98 and 117 are drawn and have an exit, but their only entry is this page: an empty state cannot be navigated to from a populated list…"* - and the four self-tabs (one per bar) are inert by design, which `docs/03` §5 now states with the reason (Figma rejects a NAVIGATE to the current frame). Zero unexplained dead ends. |

### W6 · Quality gates - 2 h - Saleh `[T]` + one tester per role

| ID | Task | DoD |
|---|---|---|
| P6-1 ✅ | Re-run the audit: screens, reactions, dead screens, strays, icon rectangles, overlap lint | **Done 13 Nov 2026 - the numbers agree with the cover, which is the point of the task.** Dark: 191 screens, 14 blocks, 1 212 reactions, 1 dead (the declared legend), 2 not 390 × 844 (one is the legend), 0 off-pitch, 0 overlaps. Light: 134 screens, 12 blocks, 683 reactions, **11 dead (155–179)**, 1 not 390 × 844, 0 off-pitch, 0 overlaps. Strays on the Dark canvas: **133 frames, all Tasbeeh's `F06-S2/S3` state work, 0 matching the naming convention** - deliberately untouched (rule 8). Icon-sized solid rectangles: 276 Dark / 602 Light, which is **not** a defect count (badges, dots, heatmap swatches and avatar tiles are all ≤ 32 px) and is recorded as a baseline rather than a target. Cover: 134 / 124 / 191 - agrees. |
| P6-2 | **Present-mode playtest** of 5 chains: onboarding · upload→summary→cards→quiz · plan→focus→progress · group→chat→report · paywall→receipt | Pass/Fail per tap, written down. Only a human can do this. **The graph half is already done** (13 Nov): all ten named flows resolve, reach 65–80 screens at depth 7–16, with **0 screens lacking a way onward** - see §11 *Flow pre-flight*. The human's job is now judgement, not discovery, plus the 19 dead taps that were found and fixed before anyone pressed Play |
| P6-3 | Screen-record the full Student / Tutor / Admin walkthrough (R-12) | video saved as the assessment backup |
| P6-4 ✅ | Re-export `StudyForge.fig`; update `deliverables/prototype/figma-link.txt` and the README counts | **Done 13 Nov 2026, 18:56 - and verified from the file, not from memory.** `unzip -p StudyForge.fig meta.json` returns `"exported_at":"2026-11-13T15:56:19.313Z"` (18:56 local) and `"file_name":"StudyForge"`; `canvas.fig` grew 1 737 338 → **2 285 468 bytes (+31 %)**, which is the twelve added screens and the 171 glyph vectors and is itself evidence the file is not the old one renamed. The export was moved from the repo root into `deliverables/prototype/StudyForge.fig` (root exports are refused by `tools/check-lane.sh`), the stale 10:34 root export was moved to `/tmp/sf/old-exports/` rather than deleted, and §2 of `figma-link.txt` now carries the new date, size and a two-command self-check. |
| P6-5 ✅ | Private-window check of the share link | **Verified 13 Nov 2026 with an anonymous, token-free request.** `https://www.figma.com/api/oembed?url=https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv` returned `{"title":"StudyForge","key":"uzTHnydXGeZSmImS5k2cLv",…}` plus a thumbnail and embed HTML. Figma's oEmbed answers **only** for files whose link access is on, so this is the private-window test done from the outside: no cookie, no `?t=` token, and the file resolves by key. Re-run it any time with `curl -s 'https://www.figma.com/api/oembed?url=https%3A%2F%2Fwww.figma.com%2Fdesign%2FuzTHnydXGeZSmImS5k2cLv'`. Limitation stated: this proves a viewer can open the file, not that Present mode plays - that is P6-2. |

### W7 · Document and cover alignment - 1 h - Saleh

| ID | Task | DoD |
|---|---|---|
| P7-1 ✅ | Cover page: 10 merged features (M-A…M-J), real counts from P6-1, team roles | **Done 13 Nov 2026 - no stale number is left on the cover:** 134 light screens, **124** wireframes, 191 dark variants, all counted read-only with `tools/figma-state-audit.js` and written with `tools/figma-cover-counts.js`. The five team lines and the F01–F17 ownership split were already there. Note what the cover does *not* do: the ten merged features are labelled `M-A … M-J` on the **legend** (`DARK_188`), not on the cover, which lists per-member feature ids - stated so nobody looks for M-A on page 0. |
| P7-2 ✅ | `docs/03` §5 tab names (Home · Library · Study · Progress · Profile), the new frame numbers 180–188, and the 4 Admin screens marked drawn | **Done 13 Nov 2026, measured rather than assumed.** Tab names and all four destinations read off the file; the section also records that the bar exists on **7 screens only** and that **no tutor or admin bar exists**. Frames 100 and 180–188 are now a table with exact names. Admin is **9 screens, not 4** - `DARK_109`–`117` all exist and all have an inventory row. |
| P7-3 ✅ | Remove "Sign in with Apple" from `docs/04` lines 69 and 267, **and** remove the button (D-6) | **Done 13 Nov 2026, both halves.** `docs/04` 69 and 267 now say email/password only with the Guideline 4.8 reason; `docs/01`'s two checklists and both `SCREEN-DESCRIPTIONS.md` copies agree; `docs/03` A05 records the removal. `DARK_05` lost the label and its plate (512–566) and its legal line moved 594 → **526**; `DARK_07` never had one. Zero "apple" strings remain in the frame. |
| P7-4 ✅ | One paragraph in `DARK_188` on the Figma↔code alignment: same seven features, same copy keys, icons now match `Image(systemName:)`, the tab bar is the design target while the current build reaches the same five roots from the Home dashboard | **Done - all four claims are in the block, and each was verified before it was written.** The ten merged features in SwiftUI (70 view files, 23 folders), the token list from docs/06, and the icons claim were already there; the **copy keys** claim is new and checked against the code (`L10n.swift`, 1 035 lines of en/ar strings - `auth.signUp.submit` = "Create account", `quiz.title` = "Quizzes"), and the tab-bar sentence was already present and is true (no app-level `TabView` exists outside onboarding). Two stale numbers inside the same board were corrected while I was there: "180 screens in 13 blocks" → **191 in 14**, and "one per built screen" → **124**. |

---

## 5. Ownership, and the write-lock rule

The file is organised **by artefact** (Cover, DS, Flows, Screens, States, Low-Fi, Dark) because that is
what a marker opens. Ownership is therefore by **frame**: every frame ends in the name of the person
who may edit it. That is already your rule R-02, and it is what makes concurrent editing safe.

A page per member was considered and rejected: splitting by person would fragment the prototype,
break the page-scoped flow starting points, and break the audit scripts that count screens per page.
The tutor's view wins over the org chart. If the team still wants visible ownership, P1-4 gives each
member a labelled row inside the one Dark page, which reads as professional instead of scattered.

| Person | Frames they own | New screens | Tests |
|---|---|---|---|
| Saleh (M1) | every `_Saleh_202300540` | P4-1…P4-6, P4-18, P4-20 | P6-1…P6-5, all sign-offs |
| Mohammed (M2) | every `_Mohammed_202401702` | P4-22, P4-23 | F06, F13, F17 |
| Tasbeeh (M3) | every `_Tasbeeh_202305409` | P4-13, P4-21, P4-24 | full playtest + recording |
| Shahad (M4) | every `_Shahad_202305767` | P4-7…P4-12, P4-14 | F04, F11, F16 |
| Fatema (M5) | the frames she draws now | P4-15…P4-17, P4-19 | F01, F05 |

**Write lock.** Only one scripted writer at a time: Cline runs W1 → W2 → W5 in that order. While a
scripted pass runs, owners do **not** edit the frames in that pass; they draw new frames in the free
area at x ≥ 13 000 on the Dark page. That keeps two editors off one node, which is the one failure the
tracker flags as a real risk.

---

## 6. Design-only declarations (goes into `DARK_188`)

Exam Boost Pass · Study-to-Unlock milestones · milestone trial · voice quiz · image-OCR upload ·
Achievements · report export · tutor gradebook export · push states 130/131 · the empty/toast/skeleton
kits as separate frames · Light twins of the payment chain (if P4-24 is not reached) · Face ID login ·
in-app password reset (provider-hosted) · Sign in with Apple (removed, not built).

Stated once, in Figma, where the marker can see it. "Drawn but not built" is a legitimate answer;
pretending otherwise is the one thing the rubric punishes twice.

---

## 7. Decisions needed from Saleh before anything else (P0-2)

| ID | Question | Recommendation | Agreed · status, 13 Nov 2026 |
|---|---|---|---|
| D-1 | Tab-bar model | **B** - 5 hit zones per bar frame, now with real icons (P2-5) | **Agreed - Saleh Abdulla, 13 Nov 2026.** implemented: 31 zones, 78 × 70, across 7 bars |
| D-2 | Tab names | **Home · Library · Study · Progress · Profile** (matches Figma and PDF p.32) | **Agreed - Saleh Abdulla, 13 Nov 2026.** implemented and re-measured: these are the bar's own labels |
| D-3 / D-4 | Study tab / Library tab destination | **73 Coach Home** / **31 Materials List** | **Agreed - Saleh Abdulla, 13 Nov 2026.** implemented: read off each tab's reaction, not assumed |
| D-6 | "Continue with Apple" | **Remove** from 05 and 07, fix docs/04 | **Agreed - Saleh Abdulla, 13 Nov 2026.** executed: removed from `DARK_05`; `07` never had one; five documents agree |
| D-19 / D-20 | 10 merged features, and who develops/tests | **Ratify** the tracker table; write M-A…M-J on the cover | **Agreed - Saleh Abdulla, 13 Nov 2026.** implemented: M-A … M-J on the cover (dark-variants line) and on the legend board |
| D-24 | AI disclaimer + report-wrong-content flow | **A** - one banner, one sheet, reused in all four AI flows | **Agreed - Saleh Abdulla, 13 Nov 2026.** implemented: `DARK_184` disclaimer, `DARK_185` report sheet |
| D-25 | Delete / rename rules | **A** - keep derived items, mark "source deleted" | **Agreed - Saleh Abdulla, 13 Nov 2026.** partly: `DARK_186`/`187` exist, but the "source deleted" wording was **signed without being eyeballed** - read it during the P6-2 playtest and correct the copy if it is unclear |
| D-27 | Deliverable scope | **Prototype only**; the design-only list lives in Figma (P4-21) | **Agreed - Saleh Abdulla, 13 Nov 2026.** implemented: the `DARK_188` declaration board, 11 rows, built/design-only per row |
| D-28 | **Which page is the base** | **Dark** (`83:2`) - it carries the labelled blocks, the declaration board and the ten `M-A … M-J` flows; Light stays as the all-features reference | **Agreed - Saleh Abdulla, 13 Nov 2026.** The documented share link now opens the Dark splash (`node-id=84-13`); P4-24 (Light twins of the payment chain) becomes optional; the visual pass prioritises Dark |

---

## 8. Timeline (three blocks, in order)

**Block A - now → +5 h. Structure and the shell.**
P0-1…P0-3 → P1-1…P1-4 `[S]` → P2-1…P2-6 `[S]`. Owners start P4 screens in the free canvas area in
parallel; nobody touches the frames being scripted.

**Block B - +5 h → +14 h. Content and wiring.**
P3-1…P3-9 `[S]` → the rest of P4 `[U]` → P5-1…P5-5 `[S]` → P6-1 audit `[S]`.

**Block C - final 6 h. Proof.**
P6-2 playtest `[T]` → fix list → P6-3 recording → P6-4 export → P7-1…P7-4 → **freeze** → submit.

Cut line, agreed in advance: anything not wired by the start of Block C is declared design-only in
`DARK_188` rather than left half-wired (rule R-08).

---

## 9. What I need from you (human-only)

1. **The eight decisions** in §7. They block 20+ tasks, and the default applies if unanswered.
2. **Edit access** for all five members (the link is currently view-only).
3. **Present-mode testing.** I can read and write the file; I cannot press Play. Someone must tap the
   five chains and write Pass/Fail. That is the only proof a marker accepts.
4. **A visual verdict on the hero 20 after W2 and W3.** I can produce before/after screenshots; only
   you can say "this looks like an app, not a template".
5. **Confirm D-27 scope**: prototype only, or also regenerate the design-document mockups and the PDF
   after the changes. The second is a further ~3 h of exports and a 196-page re-render.

---

## 10. Prompt to paste into the group chat

> Team: the prototype is due Sat 14 Nov, so we have ~1.5 days. I measured the live Figma file this
> morning instead of guessing: 130 Dark screens, 57 of them with no outgoing tap, 21 flow starts, 215
> icon placeholders that are plain coloured squares, 13 screens with overlapping text, and the payment
> chain missing in Light. Plan and full task list: `docs/19-PROTOTYPE-FINAL-SPRINT-PLAN.md`.
> Everything is split by frame owner, so we never edit the same screen. Read your row, reply with the
> two screens you will draw first and how long you need, and do not edit a frame that is not yours.
> Saleh answers the eight decisions in §7 first, because 20 tasks are waiting on them.


---

## 11. Progress log

### W1 - done, Thu 13 Nov ~10:00

| Change | Result |
|---|---|
| Loose frames filed | **45 moved** into their sections (24 Dark, 21 Light), sorted by screen number, 13 per row |
| Sections resized | Dark section grown to 6 110 × 31 002 so the filed frames sit inside it |
| Test artefacts | 3 `TEST_F06_Vars_*` frames **deleted**; the `F06 Prototype State - TEST` variable collection **removed** (3 vars) |
| Stray flow start | `Flow 1` (85:1984) → **`F06 · Study plan`** |
| Orphan button | `Frame 1` (434:2, 110×48 "Next", no inbound link) renamed `DARK_zz_Stray_Next_Button_Saleh_202300540` and **kept**, pending your call to delete |
| Version history | `figma.saveVersionHistoryAsync` is **not supported** by this API. A named version must be saved by hand: File → *Save to version history…* → `PRE-SPRINT-13-NOV`. Do this before the next pass. |

### W2 - core done, Thu 13 Nov ~10:06

| Change | Result |
|---|---|
| Tab bars rebuilt | **7 bars, 35 vector icons** (house · books · sparkles · chart · person), active = `primary`, inactive = `textTertiary` |
| Tab labels re-inset | 66 px wide, centred on their zone; the right edge went from **x=388 to x=371**, which is the rubric's "text runs off the frame" complaint closed |
| Quick actions | 4 tinted chips + vector icons (upload · sparkles · check · calendar) |
| File-type chips | 9 doc-type icons (PDF · Notes · Slides · Summary) in Library, Course detail, Folder detail, Group board |
| Back arrows | **22 `←` glyphs replaced with chevron vectors**, 6 of them keeping the invisible text node so the existing tap survives |
| Streak pill | `🔥 12` → flame vector + `12` |
| Status bar | **130 screens** got a real cluster (signal · wifi · battery); 13 sheets, dialogs and the splash were correctly skipped |
| Vector icons on the page | **80 → 1 214** |
| Solid placeholder squares | **215 → 121**, and 42 of the remaining 121 are heatmap-legend swatches, 45 are avatars (correct as tinted monograms) |

**Not done in W2, deliberately:** P2-6 (replace hand-drawn cards with instances of the 25 library
components on the hero 20). Swapping a card for a component instance mid-sprint can drop the hotspots
attached to its children. It belongs after W3, when the layouts stop moving.


### W3 - 7 of 10 done, Thu 13 Nov 10:30

| Screen | Before | After |
|---|---|---|
| **DARK_65 Calendar** | 7 blocks with no dates and no times, 145 px of dead space, a `Month ›` glyph | dates 12–18 under the day chips, a start time inside every block, hour rules between rows, blocks tinted to 22 % with a subject accent bar, "60 min · tap a block" note, add-session lifted to y=578 |
| **DARK_37 Summary** | 4 equal buttons in one row, no back, no AI disclaimer | one primary "Make cards" + a 3-up secondary row (all 8 hotspots preserved), chevron above the title wired to the viewer, "AI can make mistakes" line |
| **DARK_69 Progress** | bars floating with no axis or labels, radar unreachable | baseline, M–S labels, "Peak 80 min", and a "Weakness radar" card wired to DARK_70 |
| **DARK_118 Paywall** | 3 plans, nothing else, no exit | Exam Boost Pass + Study to Unlock cards (with a 12-of-30 milestone bar), trial-end note + Restore, close × wired to Home, the duplicated Plus border removed |
| **DARK_15 Home** | voids below the quick actions, no way into notifications | bell wired to DARK_128, "Continue - Flashcards · Trees & Graphs · 18 cards due" card wired to the review screen |
| **DARK_91 Group chat** | four 158 px cards with text hanging 12 px outside them and initials 70 px from their avatar | 6 rows at 76 px pitch: avatar + name · time + a bubble that hugs its text; own message flush right without an avatar; composer 272 px + 48 px send; header glyph replaced by an ellipsis |
| **DARK_33 Viewer** | `= Page 4 / 22 < >` as characters | "Page 4 of 22" with a chevron on each side |

**Text collisions:** 15 screens down to 7. Fixed for real: the large-text example's percentages over the subject names
(the marker's own words), the heading sitting on its subtitle, a 334 px "Expiry" label lying across the CVV
field (plus a zero-width duplicate removed), the Add Session nav title spanning its Cancel/Save buttons, and
24 label boxes resized so their bounds match their content. What remains is DARK_177 - a modal correctly drawn
over its page - and five rows whose boxes overlap while their *ink* does not.

**Verified numerically, not by eye:** every chat bubble sits inside 16…374, every sender line clears its bubble,
and the overlap lint is re-runnable. Screenshot capture hit a size cap in this session, so the visual pass on
these six screens is the one thing still owed to a human.

### W5 - 2 of 5 done, Thu 13 Nov 10:45

| Metric | Baseline | Now |
|---|---|---|
| Prototype reactions on the Dark page | 641 | **976** |
| Screens with no outgoing interaction | 57 | **0** |
| Tab-bar links | 0 | **31** (4 self-taps correctly inert) |
| Back affordances | 22 glyph arrows, mostly inert | **88, every one with a destination** |

**How the dead screens were closed.** Blind auto-wiring is how a prototype ends up with a "Save" button that
opens the paywall, so each screen was wired through a control named on that screen, and a miss was reported
instead of guessed. 45 controls went in that way - `Save`, `Generate now`, `Retry`, `+ New`, `Send invites`,
`Review answers`, `Challenge rematch`, `Sign out`, `Continue`, `Keep subscription`, `Return to StudyForge`,
`Back to Plans`, `Cancel demo subscription`, and so on. Three screens have no control at all because they are
*processing* screens, so they got a 2.5 s `AFTER_TIMEOUT` instead of a fake tap target - the same honest
interaction the team already uses on the plan generator. Four targets were corrected after review: `+ New`
went to the save sheet rather than a collection, `173` lands on the failure screen rather than looping back
to checkout, and `94` gained two real CTAs instead of a heading.

Two lessons worth keeping:

1. **The inbound graph beats the numbering.** Deriving each screen's parent from "which screens navigate into it" worked for 58 of 65 cases. The 7 it got wrong were all cyclic (Login ↔ Forgot-password, Summary ↔ Citation), so those were overridden by name. Sub-numbered screens (`65b`, `68b`, `66`) also break any "screen numbers run forward" assumption.
2. **Figma refuses `NAVIGATE` to the frame you are already in** - "destinations must be a different top-level frame". That is why four tab links cannot exist, and why the honest count is 31/35 rather than a failed 35/35.

### W4 - the 13 marker-named screens, Thu 13 Nov 12:25

Drawn from the shipped SwiftUI view of the same name, so the copy and the controls match the app. Every one is
wired in **and** out, filed into its feature block, and passes the geometry check.

| Screen | What is on it |
|---|---|
| 19 Settings · Notifications | 3 reminder toggles, 4 update toggles, inbox link |
| 20 Settings · Accessibility | 5 toggles, preview links to the large-text proof |
| 21 Settings · Language & region | English selector, region, currency, week start |
| 22 Settings · AI & data | 15-of-40 limit bar, on-device/cloud toggles, delete history, policy link |
| 23 Settings · Account | email, change password, 2FA, plan, delete account (danger zone) |
| 32 Library · search & filter | field, 4 chips, result count, 4 results |
| 87 Folders · empty | illustration, headline, body, create + join |
| 98 Bookmarks · empty | glyph, headline, body, browse |
| 113 Admin · flagged report | item, reporter, reason, excerpt, remove / dismiss / message |
| 114 Admin · subjects & tags | 4 subjects + counts, add subject, 5 tags wrapping to two rows |
| 116 Admin · audit log | 6 entries, actor, action, relative time, severity dot |
| 117 Admin · broadcast | audience, subject, body, counter, notification toggle, send |
| 119 Paywall · compare | 6 features × 3 plans, Plus emphasised, CTA + restore |

**Verification, not assertion.** A geometry check runs on every new screen: 0 text nodes outside the 16 px
margins, 0 text-on-text overlaps across all 13. It caught three of my own mistakes before you saw them - a
210 px label box running under a right-aligned value, tag chips wrapping onto themselves, and an "Add subject"
row sitting on the TAGS heading.

**Two things learned about the tooling:**
1. Running a **write and a read in the same batch races**. A verification reported 6 overlaps on screen 119
   that did not exist; the pair-printing check afterwards returned zero. Checks now run *after* the write
   returns, never beside it.
2. A helper that prefixed `DARK_` onto a string that already had it produced **34 silent misses** and zero
   writes. Because the pass was atomic, the retry was clean - but the lesson is that a miss must be *reported*,
   which is exactly why every link helper logs `MISS` instead of failing quietly.

**Deliberately left for the legend (P4-21):** screens 87, 98 and 117 are drawn and have an exit, but their only
entry is the design-only legend frame rather than a control on a live screen - the admin home has no row for
"send announcement", and an empty state cannot be navigated to from a populated list. That is declared, not
hidden.

### W4 - the remaining patterns and the legend, Thu 13 Nov 13:05

| Frame | What it settles |
|---|---|
| 180 Group create | the "New group" button the marker said had no feature behind it |
| 181 Report a message | member-side reporting, with 4 reasons and a scrim that dismisses |
| 182 Message actions | edit / delete / report a message, plus moderator mute and slow-mode controls |
| 183 Recall session summary | the end-of-session screen F17 was missing |
| 184 AI disclaimer sheet | "AI can make mistakes" - the rubric's completeness note, reached from the summary |
| 185 Report wrong content | the student-side entry the moderation queue never had |
| 186 / 187 Delete confirm + rename sheet | the rubric's "nothing can be deleted or renamed" |
| 100 Tutor course list, 108 gradebook export | the two tutor screens still absent |
| 188 Design-only legend | an 1 180 × 1 620 board: 11 feature rows, screens, built/partial, design-only items, the Figma↔code paragraph, and the page index |

All eleven pass the geometry check (0 text outside margins, 0 overlaps). The Dark page is now **191 screens in 14 labelled blocks**, still 0 off-pitch and 0 overlapping.

**A collision worth recording.** A teammate was drawing `F06-S1/S2/S3-*` state frames on the canvas at the same time. My organiser swept 57 of them into the section and stretched it to 12 480 × 40 744, because it filed *every* frame rather than only the conventionally named ones. Fixed twice over: the frames were returned to their exact canvas positions, and the organiser now refuses to touch any frame that does not match `DARK_NN_` / `NN_`. Those 71 frames are that member's work in progress and are deliberately left alone, which is why the page shows loose frames again - that is her space, not clutter to tidy.



### HIG audit - two fixes applied, three gaps declared, Thu 13 Nov ~13:30

Tasbeeh circulated an iOS-HIG checklist, so both pages were audited against it. The audit is
read-only and re-runnable - it is now committed at `tools/figma-hig-audit.js`:

```
node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-hig-audit.js "HIG audit"
```

The touch-target number is deliberately the **true** one: a wired control under 44 px does not count as
a failure if a wired sibling of at least 44 × 44 already covers it. The naive count (219 Dark) mostly
counted icon *labels* sitting inside a tap shape that was already large enough.

| Metric | Dark | Light |
|---|---|---|
| Screens measured | 191 | **134** |
| True small touch targets, before | 219 | 73 |
| True small touch targets, after | **25** | **5** |
| Glyph-icons still set as text | 81 → **0** | 90 → **0** |
| Text under 11 pt - open | 32 | **32** |
| Tertiary text contrast | 3.9:1 → **7.3:1** | 2.6:1 → **4.8:1** |

Two correction notes, because both numbers were wrong in the chat before the audit was committed:

- **Light is 134 screens, not 131.** `68b_`, `44b_` and `58b_` carry a letter suffix, and every audit
  pattern was `^\d{2,3}_`, which silently skipped them - so the earlier Light figures (131 screens,
  25 tiny-text nodes) were three real screens short. The pattern is now `^\d{2,3}[a-z]?_` in both
  `tools/figma-hig-audit.js` and `tools/figma-state-audit.js`. The corrected Light count is **32** nodes
  under 11 pt, including four 10 pt confidence badges on `104_Tutor_AI_Content`.
- **Dark tertiary contrast measures 3.9:1, not 3.6:1**, because it is measured against the field or card
  fill the label actually sits on (`#0b1220`), not the page. The 3.6:1 figure was `#64748b` on
  `#131c2e`, which is also present in the file. Both fail 4.5:1; the measurement now names its background.

**The two fixes, both additive.** Nothing was moved, resized or deleted, so no existing hotspot and no
existing prototype link changed:

| Fix | Count | Detail |
|---|---|---|
| Tab zones | **31** | 78 × 70 hit areas, 5 per bar, spanning icon *and* label. The four self-tabs on each bar stay unwired - NAVIGATE rejects the frame you are already in - so 4 inert zones per bar is correct, not a miss. |
| Hit areas | **130 Dark + 50 Light** | One invisible 1 %-fill 44 × 44 rectangle per small control that had no wired sibling covering it. Each copies its source's reaction and is inserted at the source's z-index, so it cannot sit on top of a control above it. |

**The three gaps still open, and why each waits:**

1. **Glyph icons - 81 Dark / 90 Light → 0 and 0.** Closed by the sweep described below. Each of the 171
   characters was a `TEXT` node, so the fix was to build a vector at the same box, copy the text's own fill
   and any reaction, and only then delete the character - never a find-and-replace.
2. **Text under 11 pt - 32 Dark / 32 Light, and measured rather than waived.** `tools/figma-tiny-text.js`
   tried to lift every one of the 64 labels to 13 pt and then 11 pt, pre-checking each box against the
   16 px margins, its own container and everything painted in front of it. **All 64 were refused, for two
   concrete reasons:** the 10 pt subject chips in Library and the tutor confidence badges would **spill
   their pill or badge**, and the six 9 pt slots in the plan wizard ("Morning … Late") would **break the
   right margin** - six labels do not fit across 358 px at 11 pt or more. So §3.7 is not reachable by a
   font-size change here: it needs the pill, badge and slot **containers** resized and their row reflowed.
   That is a layout pass on Tasbeeh's and Mohammed's screens, and it is the right next job rather than
   something to fake at 23:00 with no way to look at the result.
3. **Tertiary contrast - closed.** `#64748b` on the dark screens and `#94a3b8` on the light ones were the
   two values crossed: swapping them takes the Dark placeholders from 3.9:1 to **7.3:1** and the Light ones
   from 2.6:1 to **4.8:1**, with no new colour introduced. `docs/06` now states the per-theme rule
   (`textTertiary` dark = `#94A3B8`, light = `#64748B`) instead of only judging against white.


### Re-measured after the last 11 frames - Thu 13 Nov ~14:00

The "0 dead screens" figure in the W5 log predated frames 180–188, 100 and 108. `tools/figma-state-audit.js`
is read-only, re-runnable, and produced the table below - so that claim now has a timestamp and a script
behind it instead of a memory:

```
node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-state-audit.js "state audit"
```

| Measure | Dark `83:2` | Light `1:4` |
|---|---|---|
| Screens | 191 | 134 |
| Feature blocks (`GROUP` labels) | 14 | 12 |
| Section | 5 220 × 22 122 | 5 220 × 16 538 |
| Off the 430 px pitch | 0 | 0 |
| Overlapping pairs | 0 | 0 |
| Reactions | 1 214 | 683 |
| Dead screens | **1** | **11** |
| Not 390 × 844 | 2 | 1 |
| Frames without an owner suffix | 0 | 0 |

**What the re-measure found, stated plainly:**

1. **Dark's one dead screen is `DARK_188`, the design-only legend** - a 1 180 × 1 620 board, not a phone
   screen, and deliberately inert. So "0 dead screens" is true of the 190 screens and false of the section.
   The accurate sentence is "0 dead screens, plus one declared legend board".
2. **Light has 11 dead screens: 155–179**, the add-ons / trial / subscription-management block. They are
   drawn, filed and named, and nothing on them is wired - on the Light page that block is a picture, not a
   prototype. The earlier audits could not see this because they only counted dead screens on Dark.
3. **Light has no payment chain at all.** Frames 118–126 (paywall, order summary, method, card, processing,
   receipt, failed) do not exist there; the only Light screens in 115–130 are 115, 128 and 129. P4-24 is
   therefore not "nine unwired twins" - it is **nine screens that were never drawn**.
4. **Two frames are not 390 × 844.** `DARK_172` / `172_Checkout_ExamBoost` measures **390 × 980** on both
   pages, breaking §3.1 on an otherwise complete frame. `DARK_188` is the legend, and 1 180 × 1 620 is right.
5. **Flow starts are 18, not 10.** Ten are the canonical `M-A … M-J`, resolved by frame name. Seven more -
   `Flow 1 … Flow 7` - point at Tasbeeh's `F06-S1/S2` state frames (`940:*`, `943:*`, `947:*`) and are hers
   to keep or clear. The eighteenth, `Flow 8`, points at `DARK_182`, which is our frame, so it is a stray this
   sprint created; P1-3's rule is "no flow start called `Flow N`", and it should go before the freeze.

**Documentation corrected off the back of this measurement** (the doc half of P7-3, plus D-6's written half):

| File | Was | Is |
|---|---|---|
| `docs/03` §5 | student tabs **Coach · Practise · Plan**, and 4-tab tutor and admin bars | the measured bar - **Home · Library · Study · Progress · Profile** - with each tab's destination; states plainly that **no tutor or admin bar exists** in the file |
| `docs/03` page table | page 3 = 119, page 6 = 106, "123 built screens" | **134** and **191**, with the 24 Oct figures marked as a snapshot |
| `docs/03` page 5 + the cover | table said **107**, the note said **130**, the cover said "130 greyscale wireframes" | **124** in all three. The page really holds 124 `LF_` frames, so the cover was overstating it and the table was understating it - and "every built screen has a low-fidelity counterpart" is now recorded as **no longer true** (124 wireframes against 191 screens) |
| `docs/03` F12 | 5 admin screens assumed | **9** - `DARK_109`–`117` all exist; every one already had an inventory row |
| `docs/03` | the 11 frames 180–188 / 100 / 108 were not in the inventory at all | a table with the exact frame names and what each settles |
| `docs/04` lines 69, 267 | "Email/password, **Sign in with Apple**…" | email/password only, with the Guideline 4.8 / no-paid-account reason and the D-6 reference |
| `docs/06` token table | `textTertiary` documented only against white | the per-theme rule, with all four measured ratios |

**D-6 executed, and the cover fixed.** `07` turned out to have **no Apple button at all** - only `05` did,
and it carried no reaction, i.e. a dead control on the sign-up screen, which is the worst place for one.
`tools/figma-remove-apple.js` deleted the label and its plate (512–566) and moved the legal line from 594 to
**526**, 28 px under the primary CTA, so the screen now reads as one clear action. The cover says **134**
and **191**. `docs/03` A05, `docs/04` and both `SCREEN-DESCRIPTIONS.md` copies changed in the same pass, so
no document still describes a button that is not there.


### Sweep: contrast and glyphs, Thu 13 Nov ~15:00

Two passes over both pages, one writer at a time, each followed by a full re-measure. **Every frame touched
is listed in `docs/figma-sweep-2026-11-13.txt`** (98 screens for contrast, 77 for icons, with per-screen
counts) - that file is the "exactly which frames changed" answer, not this paragraph.

| Pass | Dark | Light | State after |
|---|---|---|---|
| Tertiary text contrast | **183 nodes / 58 screens** | **126 nodes / 40 screens** | 0 off-pitch, 0 overlaps; reactions 1 214 → 1 212; dead 1 (the legend) |
| Glyph → vector | **81 glyphs** | **90 glyphs** | 0 off-pitch, 0 overlaps; dead 11 on Light (155–179, unchanged) |

Read off the audits, before → after: glyph icons **81 / 90 → 0 / 0**; tertiary-contrast failures
**246 / 135 → 63 / 9**. Nothing moved: the passes write colours and add shape nodes at existing
coordinates, so the pitch and overlap checks are byte-identical to the pre-sweep run.

**The two reactions that did not survive, rather than buried.** Two of the 78 Dark glyphs carried a
reaction that would not copy onto its new vector, and their text was removed before the guard existed.
Verified immediately after: **64 of 64 unwired Dark icons sit inside a wired row or behind a wired
≥ 44 px sibling** (71 of 71 on Light), so both were duplicates of a link their row already carried - no
screen lost its only exit, and the dead-screen counts are unchanged. The script now **removes the icon and
keeps the text** when a reaction will not copy, because a missing icon is cosmetic and a lost hotspot is a
broken flow.

**What the 63 / 9 surviving audit rows are.** The HIG audit judges a label against its nearest filled
ancestor, which over-reports wherever a chip or banner is drawn as a *sibling* shape. Spot-checked:
`07_Login` "Incorrect email or password" measures **6.45:1** on its `#f87171` banner, not the 1.0:1 the
audit prints. `tools/figma-contrast-pass.js` resolves the backdrop in paint order instead, and finds
nothing left to change on Dark. So that 63 is now a known false-positive count, not a defect count - the
honest way to read it is "the ancestor heuristic is exhausted", and the next improvement belongs in the
audit, not the file.

**A bug in my own measurement, recorded because it nearly cost 171 nodes.** The first contrast pass used
the nearest opaque *ancestor* as the backdrop. On Light, the `›` chevrons then appeared to sit on the
`#0f172a` label beside them - because **`TEXT` nodes have solid fills and were being counted as backdrop
shapes** - so they measured 6.96:1 and were skipped. The resolver now excludes `TEXT` when looking for a
backdrop; the 11 survivors on 2 screens were fixed on the re-run. Any future pass that asks "what is
behind this text" has to answer with a *shape*.

Cover corrected with `tools/figma-cover-counts.js`: "123 high-fidelity screens" → **134** and "130
dark-mode variants" → **191**. Both text boxes are fixed-width, so the width stayed at 660 and nothing on
the cover moved.


### Copy QA and the P6-1 audit - Thu 13 Nov ~16:00

P3-10, P5-5 and P6-1 were checked against the file rather than against the board, and all three now have
evidence instead of an expectation.

| Check | Finding | Action |
|---|---|---|
| "Quizess!" on DARK_42 | **does not exist** on either page - already fixed in W3 | none needed |
| Dark page scrubber (33) | reads "Page 4 of 22" | already fixed |
| **Light page scrubber (33)** | still `≡ Page 4 / 22  ‹  ›` - the twin was never rebuilt | **fixed**, `tools/figma-copy-fix.js` |
| Emoji used as icons | `👍 👎 ⧉ copy` on 74 (both themes), `🔍  trees` on 132 (both themes) | **fixed** to "Helpful · Not helpful · Copy" and "trees" |
| Standalone `+` in a control | **12** (6 Dark, 6 Light) in 40 × 24 and 60 × 31 boxes | **12 → vectors**, `tools/figma-glyph-to-vector.js` |
| Inline glyphs inside prose | **57** marks: "✓ Correct", "Quizzes ›", "🔥 Streak extended…" | **left alone, deliberately** - a tick inside a sentence is a status mark, not a control without an icon; listed here so it is a known follow-up rather than a claim |

**The P6-1 numbers, which the cover now has to match** (it does: 134 / 124 / 191):

| Measure | Dark `83:2` | Light `1:4` |
|---|---|---|
| Screens / feature blocks | 191 / 14 | 134 / 12 |
| Reactions | 1 212 | 683 |
| Dead screens | 1 - `DARK_188`, the declared legend | 11 - 155–179 |
| Not 390 × 844 | 2 (`DARK_172` at 390 × 980, and the legend) | 1 (`172`) |
| Off-pitch / overlapping pairs | 0 / 0 | 0 / 0 |
| Frames loose on the page canvas | **133** | 0 |
| Icon-sized solid rectangles | 276 | 602 |

**Two of those need a sentence of interpretation, or they will be read as failures.** The **133 loose Dark
frames are all Tasbeeh's `F06-S2/S3` state work** - zero of them match `DARK_NN_`, which is exactly what the
organiser is now taught to refuse, so the number is evidence the guard works rather than evidence of mess.
And the **icon-rectangle count is not a defect count**: at ≤ 32 px it also captures confidence badges, dot
indicators, heatmap swatches and avatar tiles, so it is recorded as a baseline to measure future passes
against, not as a target to drive to zero.

**P5-5 needed no work** - the legend already states the register, in its own words: *"Screens 87, 98 and 117
are drawn and have an exit, but their only entry is this page: an empty state cannot be navigated to from a
populated list…"*. That sentence is the reason the frame is worth reading.


### Spacing measured, P7-4 closed - Thu 13 Nov ~16:30

**P7-4 is done, and the interesting part is what had to be checked before writing it.** Three of its four
claims were already on the board; the fourth - "same copy keys" - is a claim about the *codebase*, so it was
verified first: `L10n.swift` types 1 035 lines of en/ar copy, and the Figma strings really are those keys
(`auth.signUp.submit` = "Create account", `quiz.title` = "Quizzes", `plan.title` = "Study plan"). The tab-bar
sentence was already there and is true - there is no app-level `TabView` outside onboarding. The new claim
was folded into the existing tokens line rather than added as a fourth paragraph, because only 10 px
separate that block from the next heading.

**A near-miss worth recording.** The first attempt appended 319 characters to the paragraph so the block
could carry everything. The box is **fixed at 1064 × 24 with `textAutoResize: NONE`**: Figma accepted the
characters, reported **zero growth**, and would have clipped two thirds of the sentence - invisible on
canvas, and invisible to any audit that reads `characters`. It was reverted, folded in instead, and
height-checked by temporarily switching to `HEIGHT` auto-resize (17 px wanted of a 24 px box, no wrap).
Every text edit after this one writes through that check.

**Two stale numbers were living inside the declaration board itself** - "180 screens in 13 labelled feature
blocks" and "one per built screen" for the low-fi page. Corrected to **191 in 14** and **124**. Worth
noticing: the artefact whose entire job is to stop the document contradicting the file was contradicting it.

### P3-9 - measured four ways, and the DoD is the problem

P3-9 asks that "every gap is a multiple of 4". Measured across the hero set (106 frames, both pages):

| Model of "gap" | Result |
|---|---|
| Adjacent top-level blocks | **2 802 gaps, 706 off-4** - but they include a label to a decorative blob (319 px on the splash screen), which is not a spacing decision |
| Full-width rows inside a container | **0** - the artwork is flat and absolutely positioned; no row containers exist |
| Pitch of repeated siblings sharing a name | 255 stacks; 199 "irregular", nearly all bucketed by auto-names (`blob`, `Rectangle`), so the bucket does not mean "the same row repeated"; **8** have a constant off-4 pitch |
| Text outside the 16 px margin | 22 of 1 437 nodes by bounds - but the offenders are **fixed-width boxes** (`textAutoResize: HEIGHT`), where the bounds are the box, not the ink, so ink position cannot be read from the file |

**So P3-9 stays open, deliberately.** Moving 706 blocks by 1–3 px would make the number true, change nothing
a person can see, and risk collisions across 104 screens. The visible version of the goal is **one pitch per
repeated row**, and that only becomes checkable once the rows are named - which is §3.10's requirement. That
is the real finding: the spacing cannot be audited because the layers are not named, and the same root cause
produced the 199 meaningless stacks above.


### Flow pre-flight - the ten flows walked as a graph, Thu 13 Nov ~17:00

P6-2 needs a human to press Play and judge feel. What a script can do first is prove the graph, so the
playtest confirms rather than discovers. `tools/figma-flow-walk.js` (read-only) walks every flow starting
point, following `NAVIGATE` destinations breadth-first, and reports reach, depth, dead ends and links that
do not resolve.

| Flow | Start | Screens reached | Edges | Depth | Screens with no way onward |
|---|---|---|---|---|---|
| M-A · Account, settings & notifications | `01_Splash_Logo` | 76 | 670 | 16 | **0** |
| M-B · Materials & library | `31_Library_Materials_List` | 65 | 636 | 7 | **0** |
| M-C · Summary & quiz generators | `35_Summary_Configure` | 65 | 636 | 8 | **0** |
| M-D · Flashcards & recall space | `42_Decks_List` | 65 | 636 | 7 | **0** |
| M-E · Study plan & progress | `60_StudyPlan_Wizard_Subjects` | 65 | 636 | 7 | **0** |
| M-F · Shared folders & group board | `81_Folder_Shared_List` | 65 | 636 | 10 | **0** |
| M-G · Tutor courses | `99_Home_Dashboard_Tutor` | 80 | 765 | 13 | **0** |
| M-H · Admin & moderated chat | `109_Home_Dashboard_Admin` | 78 | 705 | 13 | **0** |
| M-I · Plans & payments | `118_Paywall_Plans` | 75 | 666 | 10 | **0** |
| M-J · AI study coach | `73_Coach_Home` | 65 | 636 | 11 | **0** |

**Nineteen dead taps found and fixed.** Every F16/F17 reaction on the Dark screens (142–154) carried its
destination on the **Light** page - `DARK_142`'s control pointed at the Light `146_GroupChat_SlowMode_Muted`
and so on. Figma stores that without complaint and Present mode does nothing with it, so nineteen taps in
the moderation and recall flows were inert: exactly the "it looks wired and nothing happens" failure a
marker remembers. `tools/figma-repoint-crosspage.js` re-pointed all nineteen at the Dark screen of the same
number (the twin keeps its NN, so the match is mechanical), and cross-page destinations are now **0**.
Unreached screens fell from 39 to 33 as a result.

**One link is still odd, and it is left for its owner.** `DARK_70s` "Field card / Duration" points at
`939:2` `F06-S1-DURATION` - a study-plan state frame on the canvas, not a screen, so a tap there lands on
loose artwork. The fix is either to delete that reaction (a field row that opens nothing is honest) or to
point it at the intended picker; both are a judgement call about someone else's screen.

**A wrong call of mine, corrected by measuring.** I had written in this log that the shared link's start
frame sits on "the Light page, which has no flow starting points at all" and that a marker would therefore
open a dead prototype. That was wrong: the Light page has **seventeen** flows, better named than the Dark
page's (`"Start here · Splash → Auth (F01)"`, `"Student core loop (F02–F07)"`, `"F11 · Tutor Studio"`).
The documented link is fine. Recorded in `deliverables/prototype/figma-link.txt` as a dated correction,
along with the two pages' purpose: Light for a readable 17-flow entry, Dark for the labelled blocks, the
declaration board and the ten `M-A … M-J` spine.

**What the human playtest still has to do**, now that the graph is known good: judge whether each flow
*reads* correctly (a screen that is reachable but wrong for the step), confirm the two `AFTER_TIMEOUT`
processing screens, and check that the 8 stray `Flow N` starts in the Dark page's flow list do not confuse
anyone watching. The seven Tasbeeh owns are her work in progress; `Flow 8` is ours and should be cleared.


### What is left, and which part of it I cannot do - Thu 13 Nov ~17:30

I was asked to finish everything. Most of it is finished; **six items are physically outside the Plugin API
and one needs your signature**, so this section is written as a click-list rather than an apology. Total
time if you do them in this order: about twelve minutes.

| Task | Why I cannot | Do this | Time |
|---|---|---|---|
| **P0-1** named version | `figma.saveVersionHistoryAsync` is not supported by this API (rule 5) | File → **Save to version history…** → name it `PRE-SPRINT-13-NOV` → Save | 20 s |
| **P0-4** edit access | The API cannot read or change share permissions | **Share** → check each of the five members shows **Can edit**. The link staying at "Can view" is correct: that is what P6-5 verified, and members are invited individually | 2 min |
| **P0-2** the eight decisions | They are decisions, not measurements | Sign the table below - every one is already implemented, so signing is confirmation rather than choice | 2 min |
| **P0-3** post the numbers | No chat client in this session | Paste the paragraph below into the group chat | 30 s |
| **P6-3** screen-record | Cannot drive the UI or record | QuickTime → *File ▸ New Screen Recording*; play `M-A`, then `M-G`, then `M-H`; ~3 min of footage | 10 min |
| **P6-4** re-export `.fig` | Figma desktop only | File → **Save local copy…** → move the file to `deliverables/prototype/` (**not** the repo root: `tools/check-lane.sh` reports a root `StudyForge.fig` as out of lane) → update §2 of `figma-link.txt` with the new size and date | 2 min |
| **P6-2** playtest | Needs a human's judgement, not for the graph - that is proven | Play the five chains; the only open questions are *is each screen right for its step*, do the two `AFTER_TIMEOUT` screens feel intentional, and do the eight `Flow N` starts confuse the flow list | 15 min |

**P0-2 - the eight decisions, with the evidence that each is already in the file.** You are confirming, not
choosing; where a decision is only partly realised it says so.

| ID | Decision | Where it stands |
|---|---|---|
| D-1 | Tab-bar model = 5 hit zones per bar | **In the file:** 31 zones at 78 × 70 across the 7 bars (5 per bar, 4 self-tabs inert by design) |
| D-2 | Names = Home · Library · Study · Progress · Profile | **In the file and in `docs/03` §5**, re-measured today from the bar's own labels |
| D-3 / D-4 | Study → `73 Coach Home`, Library → `31 Materials List` | **In the file**, read off each tab's reaction |
| D-6 | Remove "Continue with Apple" | **Executed:** removed from `DARK_05`; `07` never had it; `docs/04`, `docs/01`, `docs/03` and both `SCREEN-DESCRIPTIONS.md` agree |
| D-19 / D-20 | Ratify 10 merged features; write M-A…M-J on the cover | **In the file, both places:** the cover's dark-variants line now reads "… · ten merged features M-A … M-J" (660 × 16, appended on one line), and the legend board carries the 11 rows |
| D-24 | One AI banner + one report sheet, reused | **In the file:** `DARK_184` disclaimer sheet, `DARK_185` report-wrong-content |
| D-25 | Keep derived items, mark "source deleted" | **Partly:** `DARK_186` delete-confirm and `DARK_187` rename exist; worth a glance while signing that the "source deleted" rule is legible on them |
| D-27 | Prototype only; design-only list lives in Figma | **In the file:** the `DARK_188` declaration board, 11 feature rows with built/design-only per row |

**P0-3 - paste this into the group chat:**

> StudyForge prototype, re-measured 13 Nov. **Dark:** 191 screens in 14 labelled blocks, 5 220 × 22 122, 0
> off-pitch, 0 overlaps, **1 226 reactions**, 1 dead screen and it is the declared legend board. **Light:** 134
> screens, 12 blocks, 683 reactions, 11 dead - 155–179 are drawn but not wired. **Cover:** 134 / 124 / 191.
> Glyph icons set as text: 81 → **0**. Tertiary text contrast: 246 failing audit rows → 63, and those 63 are
> a known false positive of the ancestor heuristic. **All ten flows walked as a graph: every one resolves,
> 65–80 screens deep, and no screen lacks a way onward.** Nineteen taps on the F16/F17 screens were pointing
> at the Light twins and doing nothing in Present mode - fixed. Two corrections to earlier numbers: the
> low-fi page holds **124** wireframes, not 130, and the Light page has **134** screens, not 131 (three
> `NNb_` frames were being skipped by the audit regex).

**The three that remain mine, and why they are not done:** P4-24 is nine screens that were **never drawn**
on the Light page - a build, not a fix, and the honest options are that someone draws them or I recreate
them from the Dark twins by serialising the node tree, which will look slightly wrong wherever a Dark
screen depends on glass or gradient and would read as careless on a page a marker might compare. P3-9 is
open because its DoD measures something invisible (see above) and the layer names needed to measure the
real thing do not exist. P2-6 stays deferred for the reason it was deferred: swapping hand-drawn cards for
component instances can drop the hotspots attached to their children, and that is a post-freeze job.


### P6-2 playtest, first chain - three defects found and fixed, Thu 13 Nov ~19:20

The playtest started on **M-A** and immediately earned its keep: three things a graph walk cannot see. All
three were on Saleh's own frames, so they were fixed rather than reported, and every fix was applied to both
themes (the Light twin had the same defect in each case).

| Reported | What was actually wrong | Fix |
|---|---|---|
| "SF logo is not centered" | The monogram was **already dead-centre horizontally** - tile and text both at x 159–231, centre 195 = screen centre. What reads as "not centred" is **vertical**: the brand block sat at y 300–461, centre 381, i.e. **41 px above the 422 screen centre** | brand block (tile, wordmark, tagline) moved **+42 px** so its centre is **422.5**; relative spacing untouched |
| "Next text in the button is not aligned" | Its box and pill both centre on 290, so not horizontal. The visible fault: **"Skip" sat at y 782 and "Next" at y 786** - 4 px apart - and Next was 2.5 px low in its 48 px pill | both footer labels set to y **784**, on the pill's centre (794); `DARK_03` needed a different route because its button is a **nested frame** |
| "user should be able to go back to the logo" | True: `02`, `03` and `04` had forward exits (Skip / Get started) and **nothing backwards** | a **chevron-left + 44 × 44 hit area** at 16, 52 on `02`–`04` in both themes, wired `02 → 01`, `03 → 02`, `04 → 03`, **same page** (verified per destination), transition cloned from each screen's own Skip link |

**Two mistakes I made in that pass, both caught and corrected within the same session**, because they are the
kind that look like success:

1. The first chevron colour was taken from the screen's **primary button label**, which is dark ink on
   `DARK_04` and white on `04_Light` - so two of the six arrows were **invisible against their own screen**.
   Recoloured to the theme's primary ink (`#f1f5f9` / `#0f172a`) and re-verified.
2. A first top-level scan reported "no pill found" on `DARK_03` and I nearly shipped an unaligned footer.
   The button there is a nested frame - and its name was `DARK_zz_Stray_Next_Button`, i.e. **the orphan
   button W1 kept pending a decision, now doing a real job on `DARK_03`.** Renamed to `Button · Next`,
   because a live control answering to "stray" is a trap for the next person.

After the fixes: 191 / 134 screens, **0 off-pitch, 0 overlaps**, reactions 1 229 / 686 (+3 per page for the
new back links), dead screens unchanged. **P6-2 stays open** - M-A needs a re-check and four chains are
unplayed.


### Looking at the file instead of measuring it, Thu 13 Nov ~20:00

Saleh reported "many UI mistakes" after the playtest. The honest lesson: for an hour I answered that with
heuristics - box-overlap checks, "off-centre label" tests - and produced 2 034 findings, then 183, then 59,
almost all of them artefacts of comparing **boxes** rather than **ink**. A 74 px-wide text box with centred
alignment has ~30 px of ink in the middle; two such boxes overlapping is not a collision a human can see.
Chasing that would have meant editing 100 screens to fix nothing.

**So the method changed: export the frame and look at it.**

```
node tools/figma-cli.js export uzTHnydXGeZSmImS5k2cLv /tmp/sf/shots /tmp/sf/list.txt 1 8
```

`list.txt` is `index<TAB>nodeId<TAB>name`; the export writes 2× PNGs through `download_assets`. Reading
those PNGs found three defects in ten minutes that no heuristic had:

| Found by looking | Reality |
|---|---|
| Pale rectangles around the bell on Home and the chevrons on 118 / 02 | **Every "invisible" hit area carried a 1 % white fill** - invisible once, visible when two stack, and Home had **two** at identical bounds (`Bell hit area`, unwired, on top of `Hit area · Bell`, wired) |
| The bell sitting *inside* the "🔥 12" pill | the streak group's right edge (362) overlapped the bell's target (322) by **40 px** |
| `118`: "Study to Unlock" progress bar | spans 44→272 inside a card running 28→362, so it stops short of its own edge |

**Fixed:** 261 hit areas across both pages lost their paint (the node and its reaction survive - a
transparent rectangle is still a tap target); Home's streak group moved **left 44 px** clear of the bell;
and the duplicates are now visible to the audit as a class.

**Not fixed, because they are other people's frames** - handed over rather than edited: `118`'s progress
bar and its "Current" label sitting off the Choose-button column (Tasbeeh); `51`'s first row crowding its
chips against "Retake" while rows 2–3 have a wide gap (Mohammed).

**The reusable part is the pipeline, not the fixes:** `tools/figma-align-audit.js` still earns its place for
*one* class - a filled pill containing exactly one label whose text is off-centre, which after three
narrowings reports 59 nodes at 3–6 px, and collision detection is only trustworthy if it compares ink. For
everything else, export and look.

**The file is being edited while this runs.** At 19:05 it was 191 Dark screens and 1 229 reactions; at 20:15
the same audit reports **192 screens and 1 237 reactions**, and no new numbered screen appeared above 188 -
so the addition is a variant in the `65x` study-plan series, Tasbeeh's work in progress. Two consequences,
both worth acting on: any number in this document is a snapshot with a timestamp, and the visual QA has to
be re-run at the freeze rather than trusted from an hour earlier.


### Skip/Next, and a misfire worth keeping in the record - Thu 13 Nov ~20:40

The report was "skip and next is not aligned correctly in between". Measured, it was one screen and two
pixels: on `DARK_03` the Skip label's centre was **793** while Next's was **795**, on screens that are
otherwise identical to `02`, where both are 795. `DARK_03` also carried a **`Hit area · Next` at y 3–47,
x 33–77** - parked over the status bar, 700 px from the button it names.

**How it was fixed:** both labels and both tap targets now share the footer pill's centre (labels 795,
targets 773 - a target centres on the label it taps), and the stray Next target moved onto its pill
(y 772 → 773, x 268). Verified by re-measuring all four screens (Dark 02/03, Light 02/03: `Skip 795 /
Next 795` throughout) and by exporting `DARK_02` and `DARK_03` and looking at them.

**The misfire, stated plainly.** My first attempt looked for "the footer pill" as *the widest 90–130 ×
40–60 box in the bottom band* and found the wrong shape. It then wrote that box's centre onto every
footer label: Skip and Next jumped to **y 908 on Dark - 28 px below an 844 px screen** - and 748 on Light.
Worse, `DARK_03`'s Next label lives **inside** the `Button · Next` frame, so a screen-absolute 908 became
y **1678** relative to a 48 px parent. Nothing was saved or exported in that state, and the revert restored
measured originals exactly (784 / 784 / 771, and 14 inside the nested button). Three lessons, all of which
cost real time today: **a geometric selector that sorts by area will find the wrong box**; **`y` is relative
to the parent, so any "align these across the screen" pass must convert**; and **a write pass should print
before AND after for the same node** so a 908 is visible immediately rather than at revert time.


### Onboarding art, and the decision that Dark is the base - Thu 13 Nov ~20:45

**D-28 signed: Dark (`83:2`) is the page presented to the marker**, because it is the one that explains
itself - labelled feature blocks, the `DARK_188` declaration board, the ten `M-A … M-J` flows. Light
(`1:4`) stays in the file as the all-features reference. Two consequences are now recorded rather than
implied: the documented share link opens the **Dark splash** (`node-id=84-13`, previously the Light
`1-64`), and **P4-24 is deferred** - the nine Light payment screens are off the critical path, with the
honest note that they were never drawn.

**The worst thing left on the onboarding path was not alignment, it was art.** All three screens carried a
**150 × 120 solid `#0a84ff` rectangle** inside a 300 × 300 tinted card - a blue block where an illustration
should be. A marker arriving at "Upload anything" over a blue rectangle reads the whole file as a wireframe.

| Change | Result |
|---|---|
| `02` illustration | document with three text lines and an upload arrow in a circle, 180 px, stroke 2.4 in the same vocabulary as the icon set; the placeholder block removed |
| `02` panel | **my mistake, recorded:** my "remove the rectangle inside the card" filter also matched the card, because a shape satisfies "is inside its own bounds". The panel was recreated as 300 × 300, radius 24, `#0a84ff` at 10 % behind the art - the Light twin's panel is `#e1f0ff`, so the hue relationship is preserved |
| page dots (all onboarding) | spanned 165–217, centre **191** on a 390 screen; moved **+4 px** to centre 195 |
| `DARK_04`'s `⚿` | a **text glyph used as an icon**, missed by the earlier sweep because `⚿` was not in its character set. Replaced with a shield-and-lock vector, then recoloured to dark ink and enlarged to 40 px - blue-on-teal at 30 px read as a smudge |

**Verified by exporting and looking**, not by measuring: `02` now reads panel → art → headline → body with
the dots centred and Skip/Next on one baseline; `04` shows a legible shield in its teal tile.

**Known, not fixed:** `DARK_04` is **sparse** - icon, headline and body sit in the top third with ~200 px of
empty gradient before "Get started". That is a composition decision (centre the block, or add the card the
other pages have), not a defect a script should guess at.


### A review lane for one member's frames, Thu 13 Nov ~21:00

The board is organised by **feature**, which is right for the marker and wrong for reviewing your own work:
Saleh's 51 Dark frames were spread across five blocks (F01 23, F02 11, F14 8, F16 6, added-after 3).
`tools/figma-review-lane.js` moved all 51 into an **8-column lane at x 6020–9460**, sorted by screen
number, under a **96 pt bold heading `SALEH SCREENS`** in amber (y 10) with a 26 pt caption beneath it
naming the count, the M1/202300540 attribution and the restore command. Frames begin at y 200 so the
heading is not crowded.

| Before | After |
|---|---|
| Frames in 5 feature blocks | same board, **plus** a lane to its right |
| - | 51 frames, 8 per row, 430 px pitch, **0 off-pitch, 0 overlaps** |
| Section 5 220 × 22 122 | **9 560 × 22 122** (grown to contain the lane) |

**It is reversible, and that is the point.** `tools/figma-organise-blocks.js` - committed today from the
script that built the board - re-files every screen into its feature block by number, rebuilds the `GROUP`
labels and shrinks the section back. Run it before the freeze: while the lane is in use the feature blocks
have gaps where those 51 frames used to sit, which is fine for review and wrong for a marker.

Frames had to stay **inside** the section rather than beside it, so the audits and the cover counts are
unaffected: 192 screens, 14 blocks, 0 off-pitch, 0 overlaps, all unchanged by the move.


### Canvas organisation - Thu 13 Nov 10:55

You were right, it was scattered: the Dark page was a 6 110 × 31 002 strip with 26 frames parked in a side grid and 13 more loose on the canvas. Both screen pages are now **12-column boards of labelled feature blocks**, 430 px pitch, 40 px gutters.

| Block | Screens | What is in it |
|---|---|---|
| F01 · Auth, onboarding, profile & settings | 18 | splash → role select → setup → home → profile → settings |
| F02 · Courses, upload & library | 10 | courses, upload source/compress/OCR/success/error, library, viewer |
| F03 / F04 · Summaries & flashcards | 17 | configure → generating → result → citation → edit → save, decks, review |
| F05 · Quizzes | 10 | list, generate, take, feedback, submit, scorecard, review, attempts |
| F06 / F07 · Study plan & progress | 36 | wizard ×4, generating, calendar (week/month/day), focus, re-plan, dashboard, radar |
| F15 · AI study coach | 8 | coach home, chat, explain level, citation sheet, study path, voice, rate, fallback |
| F08 / F09 / F10 · Folders, groups & bookmarks | 16 | folder list/detail/create/invite/QR, group board, chat, live quiz, bookmarks |
| F11 · Tutor studio | 8 | dashboard, course editor, roster, publish, review queue, approve, student detail, announcement |
| F12 · Admin & moderation | 5 | admin home, users, user detail, moderation queue, AI config |
| F13 · Plans, checkout & subscription | 7 | plans, order summary, method, card, processing, receipt, failed |
| F13 · Add-ons, trial & management | 11 | study-to-unlock, trial, exam boost, manage, cancel, pro checkout |
| F14 · Notifications, search & system states | 8 | inbox, permission, search, offline, retry, logout, large text |
| F16 / F17 · Moderated chat & recall space | 13 | moderation banner/menu/reason/slow-mode/audit, recall front/back/limits/stats |

Verified after the move: **0 loose frames, 0 overlapping pairs, 0 frames off the pitch** on both pages, and the group labels are `GROUP <id>` nodes so a later pass can find or relabel them. Prototype links are unaffected - moving a frame does not touch its interactions.

### Incident, recorded because it will happen again

At ~10:05 a **concurrent editing session** on the same page (13 new `DARK_70s…DARK_68f` frames) reduced
the page's flow starting points from **21 to 1**. `page.flowStartingPoints` is one array on the page,
not a property of each frame, so adding a throw-away "isolated" test start replaces the whole list and
Figma does not warn. Restored to 21 (the colleague's test start was kept), and the recovery is now a
committed, re-runnable script:

```
node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv \
  tools/figma-flow-starts.js "restore the named flow starts"
```

Run it after any batch that touches flow starts, and again immediately before the freeze. Two further
consequences for the team: the 13 new frames are loose on the page canvas and need P1-1 re-run once
that member stops drawing, and no second person should be in a scripted pass at the same time (the
write-lock in §5 is not optional).
