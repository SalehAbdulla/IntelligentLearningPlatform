# 20, Batch 2 Audit and Specification

> Scope: seven account and profile screens plus the five-screen auth flow, rebuilt in place on page `6 · Screens (dark, default)`. Batch 1 is the visual baseline. No new feature or IA change was made. Product flags are recorded at the end.

## 1. Frames

| Screen | Frame ID | Status |
|---|---|---|
| Create account | `85:2` | Rebuilt in place |
| Verify your email | `85:27` | Rebuilt in place |
| Who are you? | `85:99` | Rebuilt in place, Student preselected, Tutor/Admin disabled |
| Your studies | `85:123` | Rebuilt in place |
| How do you study? | `85:157` | Rebuilt in place |
| Your study goals | `85:185` | Rebuilt in place |
| You're all set | `85:214` | Rebuilt in place |
| Log in | `85:44` | Rebuilt in the auth extension |
| Reset password | `85:67` | Rebuilt in the auth extension |
| Check your inbox | `85:85` | Rebuilt in the auth extension |

Screens outside Batch 2 remain untouched.

## 2. Decisions taken

| Decision | Choice | Reason |
|---|---|---|
| Role screen | Kept. Student preselected. Tutor and Admin unlock only after an institution code; the screen shows the applied state. | Removes the self-select privilege smell without deleting a screen. Removing the screen remains the recommended option for approval. |
| Grade scale | No preselection. A, B, C, D and Not sure. | A to D is unconfirmed for Bahrain. Starting neutral avoids biasing the answer. |
| Name | Optional "Preferred name" field added to Create account. | Home greets the user by name, but no Batch 2 screen collected one. |
| CTA position | Pinned at y 724, 342x56, radius 14. | Matches Batch 1 and removes mid-screen float. |
| Selection language | Accent border, tinted fill and selected radio dot. | No tick marks. State is carried by border, fill and radio shape. |
| Progress | Three segmented bars only on the three profile steps. Account creation and verification do not show "Step X of 3". | One model, no double counting. |

## 3. Audit summary

### Create account

| Issue | Severity | Fix |
|---|---|---|
| 28 pt margins, 334x54 CTA, radius 12, 28 pt title | Critical | 24 pt margins, 342x56 CTA, radius 14, 30 pt title |
| Back glyph sat 10 pt too far right and the title was flush with the hit area | Major | 20 pt optical chevron at an 8 pt leading inset, 44 pt hit, 8 pt gap |
| 2 of 3 strength segments but "Strong password" | Critical | Three filled segments and a label that matches the value |
| No show/hide, no password rule | Critical | Show toggle and "At least 8 characters" |
| Input border 1.98:1 | Critical | `#5B6B85`, 3.47:1 against `#0B1220` |
| No focus, error, filled or disabled states | Critical | Component variants added |
| Legal line orphaned "Policy." and links not distinct | Major | Two deliberate lines, underlined links |
| No Log in path | Major | Footer link |
| CTA ended at y 498 | Major | Pinned at y 724 |
| "No card required" unverified | Major | Flagged, copy retained for approval |

### Verify your email

| Issue | Severity | Fix |
|---|---|---|
| Unicode envelope glyph, not an outline icon | Major | Outline envelope on a 96 pt tile |
| Centred 24 pt title and 15 pt body | Major | Leading 30 pt title and 16 pt body |
| No back | Critical | Back to Create account |
| Red "Sign out" for changing email | Major | Neutral "Use a different email" |
| "I've verified - continue" | Minor | "I've verified my email" |
| Resend looked enabled while counting down | Critical | Disabled fill, border and muted label |
| Email not emphasised, "spam" not "spam folder" | Minor | Semibold email run and "spam folder" |
| Missing resend, link-sent and not-verified states | Critical | State model specified; default screen built |

### Who are you?

| Issue | Severity | Fix |
|---|---|---|
| Empty 40x40 icon squares | Major | Student, Tutor and Admin line icons |
| No visible default, CTA said "Continue as student" | Critical | Student selected with border, tint and radio dot |
| Subtitle contradicts selectable Tutor and Admin | Critical | Disabled cards with institution tag |
| Admin exposed in public sign-up | Critical | Disabled, invite only |
| 104 pt cards, no indicator | Major | 96 pt cards with radio indicators |
| No back or progress | Major | Back added; role sits before the three profile steps |
| Selection differed from How do you study? | Critical | One selection card pattern |
| No invite path | Major | "Have an invite code?" link |

### Your studies

| Issue | Severity | Fix |
|---|---|---|
| "Step 1 of 3" text only | Major | Three-segment progress header |
| University and Major looked like text fields | Major | Chevrons and picker styling |
| Year control 40 pt; selected pill 32 pt | Critical | 44 pt segmented control with accent fill |
| Chips 36 pt | Critical | 44 pt chips |
| Selected chips used fill only | Critical | Accent border and tint |
| BIS301 orphaned, no Add course | Major | Second row plus "Add course" chip |
| Two border styles, 1.44:1 and 1.98:1 | Critical | One border token at 3.47:1 |
| CTA ended at y 664 | Major | Pinned at y 724 |

### How do you study?

| Issue | Severity | Fix |
|---|---|---|
| Jargon: narration scripts, cloze deletions, drag-to-order, Kinesthetic | Major | Benefit-led copy and "Hands-on" |
| Step counter mixed with explanation | Major | Progress header plus explanation |
| Unselected radio read as disabled; selected was a plain dot | Critical | 20 pt ring, 24 pt selected radio, selection card |
| Uneven vertical padding | Major | 94 pt cards with centred content |
| Selected card had no border | Major | Accent border, tint and radio dot |
| Four cards plus CTA did not fit 375x667 | Critical | Scroll area with pinned footer; 375 behaviour specified |
| VARK framing over-claims | Major | Reframed as preferred formats; multi-select is an open question |

### Your study goals

| Issue | Severity | Fix |
|---|---|---|
| 26 pt translucent thumb | Critical | 44 pt accent thumb |
| No min or max labels | Major | 8 h and 20 h endpoint labels |
| Value far from thumb | Major | Large readout above the slider plus weekly presets |
| A preselected | Critical | No grade selected; Not sure option |
| A to D scale unconfirmed | Critical | Flagged |
| Exam dates looked like text input | Major | Calendar icon, optional label, helper |
| No multi-date pattern | Major | Added-dates list specified |
| No Skip | Major | "Skip for now" |
| CTA ended at y 664 | Major | Pinned at y 724 |

### You're all set

| Issue | Severity | Fix |
|---|---|---|
| White check on mint 1.92:1 | Critical | SF monogram on mint, 9.74:1 |
| Heavy 1.98:1 row borders | Major | Surface rows, no border, chevrons |
| Summary omitted studies, courses and exam dates | Critical | Seven complete rows |
| No edit affordance | Major | Chevron on every row |
| "Go to dashboard" vs Home | Major | "Go to Home" |
| No name source | Major | Preferred name added to Create account |
| Centred layout | Major | Leading 30 pt title |
| CTA ended at y 574 | Major | Pinned at y 724 |

### Cross-screen

| Issue | Severity | Fix |
|---|---|---|
| Template drift from Batch 1 | Critical | Batch 1 margins, CTA, radius and type restored |
| Back missing on Verify, Role and All set | Major | Back on all except final success |
| Back glyph position and size drifted | Major | Shared 20 pt optical chevron with a 44 pt hit area |
| Mixed leading and centred layouts | Major | Leading everywhere |
| Fragmented progress | Critical | Three segments only on profile steps |
| Two border styles, both below 3:1 | Critical | One 3.47:1 border token |
| Selection states differed | Critical | One selection card and chip pattern |
| CTAs floated | Critical | Pinned footer |
| Green, teal and red undefined | Major | Success, danger and privacy tokens |
| Targets below 44 pt | Critical | Year, chips, slider and radio corrected |
| Completion screen had no 375/RTL proof | Critical | 375x667 scroll and structural RTL frames added for completion |
| 8 pt grid drift | Major | 24 margins, 52 fields, 46 rows, 56 CTA |


## 4. Tokens and contrast

| Token | Hex | Usage | Contrast |
|---|---|---|---|
| `bg` | `#0B1220` | Screen base | - |
| `surface` | `#131C2E` | Inputs, cards, rows | - |
| `surfaceSelected` | `#0B2B4A` | Selected cards and chips | 1.30:1 vs bg, fill only |
| `border` | `#5B6B85` | Input and control boundary | 3.47:1 vs bg, 3.15:1 vs surface |
| `textPrimary` | `#F1F5F9` | Headlines, values | 17.09:1 |
| `textSecondary` | `#CBD5E1` | Body, labels | 12.61:1 |
| `textMuted` | `#94A3B8` | Helper, placeholder | 7.30:1; 6.85:1 on input |
| `accent` | `#0A84FF` | CTA, focus, selection | 5.13:1 vs bg |
| `onAccent` | `#0B1220` | CTA label | 5.13:1 |
| `success` | `#34D399` | Success fill | 9.74:1 vs bg |
| `onSuccess` | `#0B1220` | Monogram on success | 9.74:1 |
| `danger` | `#F87171` | Error text and border | 6.77:1 |
| `privacy` | `#2DD4BF` | Privacy only | 10.06:1 vs bg |

Rejected pairs: white on `#0A84FF` 3.65:1; white on `#34D399` 1.92:1; `#263149` border on `#0B1220` 1.44:1.

## 5. Changelog

| Change | Fixes |
|---|---|
| 24 pt margins, 342x56 CTA, radius 14, 30 pt title | Template drift |
| 20 pt optical chevron at an 8 pt leading inset with a 44 pt hit | Off-standard position and tight title |
| Solid `#0B1220` plus glows | Batch 1 background mismatch |
| Optional preferred name | Missing name source for Home |
| Show/hide password and 8-character rule | Missing password affordances |
| Three equal strength segments, label tied to value | Meter and label contradiction |
| 3.47:1 input border and focus/error variants | Invisible borders and missing states |
| Legal links underlined and split over two deliberate lines | Orphan and unclear links |
| Log in footer link | No returning-user path |
| Outline envelope, leading layout, back | Visual and navigation mismatch |
| Email semibold and "spam folder" | Buried email and wording |
| "Use a different email" | Destructive sign-out label |
| Resend disabled state | Enabled-looking countdown |
| Student selected; Tutor/Admin locked until an institution code is applied | Invisible default and privilege exposure |
| 96 pt role cards with real icons and radio indicators | Empty placeholders |
| Three-segment progress header | Fragmented progress |
| Picker chevrons | Fields that looked like text inputs |
| 44 pt Year and chips; accent fill and border | Undersized and colour-only selection |
| Add course chip | Orphaned BIS301 and no add path |
| "How do you study?" and benefit copy | Jargon and VARK over-claim |
| Oversized 44 pt slider thumb | Inaccessible slider |
| No preselected grade; Not sure option | Biased answer and unconfirmed scale |
| Optional exam dates with calendar and helper | Empty-text-field affordance |
| Skip for now | No optional escape |
| SF monogram on mint | 1.92:1 success tick |
| Seven editable summary rows | Incomplete, non-editable summary |
| Go to Home | Dashboard/Home naming split |
| Reusable component set | One-off controls |
| Onboarding 1-3 advance only from Continue, Skip and Back (frame-level `ON_CLICK` removed) | A tap anywhere the artwork did not cover skipped a slide |
| Back arrow wired on Onboarding 2 and 3, 44 pt target, reaction on hit area and icon | A chevron that rendered and did nothing |
| Onboarding header row centred on y 72 | Back arrow 4 pt above the Skip label on the same row |
| "Moderation log" (`163:175`, and its Light twin `157:81`) footnote readable at the 28 pt margin, accent pill removed | A footnote painted accent-on-accent read as a blank blue action button |
| "Data Structures" course header rebuilt on the dark canvas: opaque `#0071e3` slab deleted, title/subtitle/tabs recoloured, active tab underlined `#0a84ff`, back arrow re-inked | A 190 pt colour slab that clashed with the gradient, hid the glows and left dark ink on a dark canvas |
| `DARK_24`'s Data Structures card wired to `DARK_25`; the course FAB wired to the upload picker; status bar added | A detail screen with no inbound link, a dead FAB and no status bar |
| Home: streak pill 36 -> 44 pt on the bell's centre (92) + 8 pt unread dot | The pill sat 16 pt above the bell and nothing signalled unread |
| Home: tiles 160/162 -> 165/165 at 24/201, each with a 20 pt icon and a duration; the orange one stays the only accent | Unequal tiles with no icon or time estimate, and two competing accent fills |
| Home: Today's plan gains a "1 of 3 done" counter, a 4 pt bar, a subject icon, a duration and an 18 pt status box per row | Three undifferentiated bullets that carried no progress and no action |
| Home: Continue card 76 -> 88 pt, resuming the deck (4 of 12 cards, 4 min left, 4 pt bar) | It repeated the tile's "18 cards due" instead of resuming the unfinished session |
| Home: quick grid 158 -> 165 pt at 24/201 (span 326 -> 342); content now ends at 680, not 596 | The grid was 8 pt narrower than the cards above it, leaving 146 pt of dead space above the nav |
| All five screens: 12 pt text floor (nav labels stay 11) and icon strokes normalised to 1 pt | 10-11 pt labels outside the nav, and stroke weights ranging 0.67-2.0 |
| Progress: baseline 394, day labels 400, subject rows 446/502/558, radar 618, Achievements/Export 682..726 | Both entries ran to 756, 14 pt behind the nav bar |
| Profile: rows 50 -> 48 pt at a 56 pt pitch from 452, last row ends 724 | The list ran to 750, 8 pt behind the nav bar |
| Progress rows rebuilt: 66 pt at 410/480/550, one 302 pt track each at +40, fills 72/48/60 % | The global pass's y-band reflow put one bar across a title, left one row without a bar and gave another two |
| Progress: tiles 104 -> 108 pt, arcs drawn from 64 %, 12/30 and 6.5/10 on a track ring, values 13 pt centred | Tiles ended at 356 against cards at 362; the rings were full circles with the value painted over the ring |
| Progress chart: bars centred 44..346, baseline 360, "Peak 80 min" over the peak bar, last column marked today | The chart sat 16 pt from the left and 40 pt from the right, and the caption pointed at empty space |
| Progress: Achievements / Export report as 163x44 secondary buttons at 28 and 199; radar a 52 pt feature card with a two-topic preview | They were inset text links, and the radar was an undifferentiated row |
| Home: plan card 128 -> 144 pt with 24 pt section rhythm, Continue track 200 -> 310 pt, completed row dimmed and struck | The last plan row was clipped, gaps ran 16/32/24, and the resume bar stopped at 60 % of the card |
| Home: 44 pt pill on the greeting's centre, matching bell container and dot, centred tiles with one outline icon style, Quiz/Plan -> Flashcards/Ask AI | Pill and bell sat on different centres, the bell had no container, tile icons mixed a fill with an outline, and two actions duplicated content above |
| Home plan ticks are real toggles: six booleans in `Prototype · Plan`, visibility bindings for the done/pending layers, and a 44x44 target pair per row | The status boxes were painted only - no reaction, no variable, so a tap did nothing |


## 6. Copy

| String | Flag |
|---|---|
| Create your account | Approved |
| Free to start. No card required. | `[UNVERIFIED]` product claim |
| Preferred name (optional) | New field for approval |
| At least 8 characters | Approved |
| By continuing, you agree to our Terms and Privacy Policy. | Legal review |
| Already have an account? Log in | Approved |
| Verify your email | Approved |
| We sent a verification link to you@university.edu. Open it to continue. Check your spam folder if it has not arrived. | Approved |
| I've verified my email | Approved |
| Resend link in 0:59 | Countdown state |
| Use a different email | Approved |
| Who are you? | Approved |
| Student accounts are open to everyone. Tutor and admin access is set up by your institution. | Approved |
| Institution access | Approved |
| Institution code / Applied | Approved |
| Tutor and admin access unlocked. | Approved |
| Your studies | Approved |
| This helps us organise your materials and plan your revision. | UK spelling |
| How do you study? | Reframed from learning styles |
| Pick the formats that work for you. You can change this later. | `[UNVERIFIED]` change-later claim |
| Diagrams and mind maps | Approved |
| Spoken quizzes and narrated summaries | Approved |
| Structured notes and fill-in-the-blank cards | Approved |
| Scenario quizzes and ordering tasks | Approved |
| Your study goals | Approved |
| What are you aiming for this semester? We'll tailor your revision schedules accordingly. | Approved |
| Study goals | Approved |
| Ace final exams | Approved |
| Daily consistent revision | Approved |
| Catch up on backlog | Approved |
| Custom goal (optional) | Approved |
| Add a custom goal | Approved |
| 12 hours per week | Sample value |
| Continue | Approved |
| Target grade | Removed from this screen |
| Exam dates (optional) | Removed from this screen |
| You're all set | Approved |
| Here's what we'll build your study plan around. | Approved |
| Go to Home | Approved |
| Not set / None added | Empty-state values |

## 7. 375, Large Text and RTL

375x667:
- Content scrolls above a pinned footer.
- Footer is 56 pt CTA plus 16 pt bottom padding, above the 34 pt home indicator.
- Four learning cards do not shrink below 88 pt; the fourth scrolls behind the footer.
- Title may wrap to two lines; subtitle follows in flow, not absolute positioning.
- Inputs stay 52 pt; keyboard pushes the footer above the keyboard.

Large Text:
- Headline and body use Dynamic Type styles, not fixed frames.
- Cards grow vertically; no truncation.
- CTA label remains one line or moves to 15 pt semibold at AX3 and above.
- Summary rows become two-line label/value blocks.
- Slider keeps a 24 pt thumb on a 4 pt track; the 8h, 12h and 20h presets remain the accessible alternative.

RTL flip list:
- Leading edge moves to the right; back moves to the right of the top bar.
- Progress fills right to left; segment order mirrors.
- Chevrons mirror. The radio dot does not.
- Slider fill runs right to left; minus stays on the left of plus in reading order.
- Year order mirrors; course chips keep their reading order.
- Email and password remain LTR but align right.
- Course codes such as CS201 stay LTR inside RTL text.
- Numerals: Western `12` unless Arabic-Indic is approved for the Arabic build.
- Grade letters may need localisation; do not assume A to D.
- Success, error and disabled icons do not mirror.


## 8. Components

Section: `BATCH 2 · FORM COMPONENTS`, node `1464:45`, x 6020, y 24500 on page 6.

| Component | Node | Variants |
|---|---|---|
| `B2 / Text Input` | `1464:73` | Default, Focus, Filled, Error, Disabled |
| `B2 / Selection Card` | `1464:102` | Default, Selected, Disabled |
| `B2 / Chip` | `1464:110` | Default, Selected |
| `B2 / Checkbox` | `1525:19` | Unchecked, Checked |
| `B2 / Goal Chip` | `1534:13` | Unselected, Selected |
| `B2 / Year Segmented` | `1575:146` | Selected 1, Selected 2, Selected 3, Selected 4 |
| `B2 / Course Chip` | `1575:153` | Unselected, Selected |
| `B2 / Password Strength` | `1464:126` | Weak, Okay, Strong |
| `B2 / Summary Row` | `1464:127` | Single |
| `B2 / Progress Header` | `1464:132` | Single, 3 segments |
| `B2 / Pinned Footer` | `1464:137` | Single |
| `Message Bubble / Inbound` | `2086:433` | Single, auto-layout, 260 wide - sender, message, time |
| `Message Bubble / Outbound` | `2086:438` | Single, auto-layout, 214 wide - sender, message, time and double tick |

The two bubble masters sit on the Design System page inside `01_DesignSystem` at (420, 2372) and (740, 2372), beside the components promoted from the screens. Each is one variant rather than a component set: a bubble is an instance whose **Sender / Message / Time** text is overridden per message, and because the frame is a vertical auto-layout the bubble hugs its content, so a two-line message grows instead of clipping. The timestamp and the read receipt live **inside** the component - that is the point of it: a chat message can no longer be drawn without them.

**Chat bubbles, synced 14 Nov 2026.** `DARK_144` and `DARK_146` are the same "Chemistry 101" conversation drawn twice, and they had drifted into different designs: 144 had timestamps and one double tick as **loose text nodes at the frame root**, 146 had neither; 144's inbound bubble was `#1E293B` and 146's `#0B1220`; 144's outbound was `#0B2B4A` with a "You" label, 146's was `#0A84FF` with its "You" label also painted `#0A84FF` (invisible). Both screens now draw every message from the two masters, as instances named `Bubble · Sara`, `Bubble · You`, `Bubble · Ali`, with the per-message text overridden - so the time row and the ticks are present on every bubble in both screens.

Four defects on `DARK_146` were fixed in the same pass, each measured rather than guessed:

- **The blank blue bar** (`163:169`, 334x44 at (28, 484), `#0A84FF`) was never unlabelled - its label was painted `#0A84FF` on `#0A84FF`. It is deleted, and the information it carried ("Muted by Haetham · until 15:30") is folded into the muted notice above it rather than thrown away.
- **The muted notice** (`163:166`) is darkened from `#F87171` to `#B91C1C`, so white and `#FECACA` text is readable on it (2.4:1 became 6.1:1 and 4.8:1). It now holds three lines: title, what happened, and who/when.
- **The slow-mode countdown** (`163:155`/`163:156`) was a `#FBBF24` pill on an `#FBBF24` banner - invisible - with a 30 pt label that wrapped to "0:3 / 0". It is now a `#78350F` badge with `#FEF3C7` text in a 44x34 centred box.
- **An empty `Text` node** at (28, 64) (`163:149`) with no characters was removed.

The bubbles are taller than the old 46 pt rectangles because they carry the time row, so every block under them was restacked with a 14 pt gap: 144 keeps Sara -> tombstone -> You -> Ali, and 146 keeps Sara -> You -> Ali -> muted notice. Both input bars are untouched and still sit at y 764 with a 36 pt bottom margin; the typing indicator in 144 stays at y 732.

**What was deliberately not converted:** `DARK_143` and `DARK_145` draw the same conversation but show the **message under moderation** with an accent (`#0A84FF`) fill - a selection state, not a conversation bubble. Forcing them into `Message Bubble / Outbound` would add a "You" label and a read receipt to a message the moderator is removing. They need a third `Message Bubble / Selected` variant, which is not in this change; the two masters are ready for it.

`tools/figma-chat-bubble-components.js` builds and re-checks the masters; `tools/figma-chat-bubble-sync.js` converts the screens from an explicit per-screen block plan and reports the resulting geometry, gaps and input-bar clearance. Both are idempotent - the sync looks bubbles up by name and a second run moves nothing - and the sync refuses to run without the masters.

**Checkboxes, fixed 14 Nov 2026.** Reported as "the checkbox on the Sign out? dialog is a solid blue square". Measured, the cause was two separate faults:

- **The tick existed but could not be seen.** The master's check (`1525:18`) is a 12x9 vector at (5, 6) in the 22 pt box, stroked `#0B1220`. On a `#0A84FF` box that is 2.9:1 - dark navy on blue, which reads as a solid square at presentation size. The same vector had been copied into 13 hand-built `Checkbox checked` frames on the learning-style and study-goal chips and into the `B2 / Goal Chip` selected state, so **every ticked checkbox in the file** had the defect, not just the dialog. The checkout's 24 pt `Acknowledged checkbox` (two screens) and the eight 36 pt `Completed session` circles were the same pattern: a tick drawn straight onto a `#0A84FF` fill. Twenty-six ticks are white now (3.6:1 on `#0A84FF`; 6.5:1 on the light dialog's `#0062CC`); the sixteen **green** ticks - the benefit lists and the cancellation toast - were left green, because there green is the success colour, not a contrast bug.
- **The dialog was not using the component at all.** `DARK_141`'s checkbox (`85:2535`) was a 22x22 `#0A84FF` rectangle with **no children** - there was no check layer to show - and the Design System `Sheet/Dialog` component (`425:39`) carried the same blank square (`425:32`). Both are now instances of `State=Checked` (`2145:463` on the screen, `2145:466` in the component), at the same position and size, with the light dialog keeping its `#0062CC` through a fill override on `Box`. These are the file's first instances of `B2 / Checkbox`; the 13 chip copies remain static frames and are the next candidates for the same treatment.

The check is centred within half a point and fully inside its box (verified from `absoluteRenderBounds`, not assumed). `tools/figma-checkbox-signout-fix.js` applies and re-checks all of it, and a second run reports every check as already white.

**Why not a switch.** The report offered `B2 / Toggle Switch` as an alternative. "Keep offline copies" is an option applied *while signing out*, not a setting that persists afterwards, and the Settings screens already use the toggle for persisted preferences; swapping the control would change what it means. The checkbox was repaired instead, which is the first option in the report.

**The checkbox set is interactive since 14 Nov 2026.** Both variants carry `ON_CLICK -> CHANGE_TO` the other variant - on the frame, the box and, in the checked state, the check - which is the same action the study chips use (`1575:147 -> 1575:150`). The variants were grown from 22x22 to **44x44 with the 22 pt box centred** (11 pt of padding on every side), so an instance is a 44 pt tap target rather than a 22 pt one and `CHANGE_TO` cannot resize it mid-toggle. The box's offset inside an instance is (11, 11); the check's is (5, 6) within the box.

`Create your account` is the first screen instance: `Checkbox · Consent`, 44x44 at (13, 545), whose box lands exactly where the old 20x20 rectangle sat, at (24, 556). It replaced that rectangle **and** the literal "✓" character that was set as text, so the screen lost a glyph icon as well as gaining a working control. The two earlier instances - the sign-out dialog (`2145:463`) and the `Sheet/Dialog` component (`2145:466`) - inherited the new 44 pt size and were repositioned so their boxes did not move ((310, 398) and (282, 78)). Growing the set pushed the four component rows below it on the BATCH 2 board down by 26 pt; the rows no longer touch.

`tools/figma-signup-consent-toggle.js` applies and re-checks all of it - variant reactions, the 44 pt geometry, the box and check offsets, and that the box did not move off (24, 556) - and is idempotent.

## 8.1 Prototype wiring

Every back button has a 44x44 hit area at x 8, y 52 with a 20 pt optical chevron at 8 pt inside it. The reaction is on both the hit area and the icon so a tap on either works.

The three onboarding slides keep that rule with one measured difference: their chevron is a 24 pt glyph at x 26, so the 44x44 target is centred on the glyph (x 16, y 50) and the whole header row is centred on y 72 - chevron, Skip label, Skip target and back target all share that centre. Measured on 14 Nov 2026, before the fix, the chevron's centre was 68 and the Skip label's 70.5 in a row whose target centre was 72, so the arrow sat 2.5 pt above the label and 4 pt above the row.

Until 14 Nov 2026 each of the three slides (`84:24`, `84:42`, `84:69`) also carried an `ON_CLICK` reaction on the FRAME ITSELF rather than on a child, so a tap anywhere the artwork did not cover advanced a slide: reading a step or inspecting the UI jumped the prototype forward, and the trap competed with Continue and Skip. Those frame-level reactions are removed, and the slides now advance only from Continue, Skip, and - on the two later slides - the back arrow. The splash keeps its own frame-level `ON_CLICK` beside its 2 s timer, because tapping a launch splash to skip the animation is intended.

`tools/figma-onboarding-backwire.js` applies and re-checks all of it, and is idempotent: it clones the back control from `DARK_05_SignUp_Email` (`85:2`, the screen after onboarding) rather than restyling one, reports a screen that is already wired instead of duplicating the target, and fails loudly if a destination does not resolve or the glyph is not covered by its target.

**Onboarding 3 (`84:69`, "Your data stays yours"), fixed again 14 Nov 2026 - back arrow made deterministic.** Its chevron and its 44x44 target both carried the history action `BACK`, and a history pop is only right when the reader walked the chain. Presenting the slide directly (Play on the selected frame, or a marker opening the screen) starts with no history, so the arrow did nothing; and while `85:2`'s back arrow was still a fixed link to `84:69`, a reader who arrived that way and pressed back again popped the entry that had pushed Create account - "back" went FORWARD into the account screen, which is exactly the "incorrect/unrelated screen" report. `DARK_04` has **one predecessor**: all five inbound links are on `DARK_03`. Both entries are therefore a fixed `NAVIGATE -> 84:42` with `PUSH RIGHT 0.3 s EASE_IN_AND_OUT` - the same reaction `DARK_03` uses for `84:24` - so the arrow is right from every entry point and cannot land anywhere else. The 44x44 target at (16, 50) had the 24 pt chevron at (26, 60) fully inside it and was kept, not recreated. `tools/figma-onboarding-slide3-back.js` applies and re-checks it, enforces the 44x44 target, and reports both entries as already correct on a second run.

**Create your account (`85:2`), fixed 14 Nov 2026.** Four defects were measured on the screen itself; the fifth check, Log in, already passed:

- **The consent line was inert.** `Consent label` (`1488:80`, "I agree to the Terms and Privacy Policy.") already styles both phrases as underlined accent-coloured ranges, but the sentence is a *single text node* with no reaction and no hit area. A Figma reaction attaches to a node, never to a character range, so the sentence is left exactly as drawn and two transparent 44 pt targets are laid over the ranges - `Hit area · Terms` 50×44 at (131, 543) and `Hit area · Privacy Policy` 98×44 at (196, 543), positioned from the node's own font, size and letter spacing and verified against the 2× render (the words' ink runs 139.5-177 pt and 208-292 pt respectively). This also satisfies the "expanded touch target **or** underline" rule without restyling anything: the underline was already there.
- **The links had nowhere to go.** No Terms of Service and no Privacy Policy frame existed anywhere in the file, so wiring them would have meant pointing at nothing. Two sheets were added from `DARK_184`'s AI-disclaimer sheet - the file's own pattern, scrim, grabber, title, body, one 50 pt action - as `DARK_189_Terms_Sheet` and `DARK_190_Privacy_Sheet`, and every exit (scrim, `Close` button, `Close` label) is the `CLOSE` action. **They are opened as overlays, not navigations**, which is the point: a `NAVIGATE` destination would leave the sheet in the history and the now-dynamic back arrow would pop the reader back into the Terms sheet after closing it. Copy is labelled "Summary for this prototype" and is not presented as reviewed legal text - §6 still flags the line as awaiting legal review.
- **The back arrow was fixed, not dynamic.** The 44×44 `Back hit area` at (8, 52) and the chevron inside it both went to a fixed `NAVIGATE → 84:69`. That is only right for a reader who came through onboarding; `Create account` on `DARK_07` also lands here, and a fixed arrow would send that reader forward into slide 3. Both entries are now `BACK` (history pop), so the arrow returns to Log in or to the privacy slide according to where the reader actually came from.
- **A frame-level tap trap was removed.** The frame carried `ON_CLICK → 85:27`, so a tap anywhere the fields do not cover - the gaps around the consent sentence, the checkbox - jumped to verification. It is the same defect the onboarding slides had (above) and it is removed; the primary CTA keeps its own `ON_CLICK → 85:27`.

Verified, not changed: **Log in** is wired twice over - the text (`1488:83`) and the 342×44 `Hit area · Log in` at (24, 780) both go to `85:44` with Push left.

`tools/figma-signup-legal-links.js` applies and re-checks all of it. It is idempotent (a second run re-uses the sheets and reports the targets and the back arrow as already correct rather than duplicating them) and it returns the measured geometry, the exit count on each sheet and any problem instead of a success message.

| From | Action | To | Transition |
|---|---|---|---|
| Splash `84:13` | After 2 s | Onboarding 1 `84:24` | Push left |
| Onboarding 1 `84:24` | Continue or Skip | Onboarding 2 `84:42` | Push left |
| Onboarding 2 `84:42` | Continue or Skip | Onboarding 3 `84:69` | Push left |
| Onboarding 3 `84:69` | Get started | Create account `85:2` | Push left |
| Onboarding 2 `84:42` | Back (added 14 Nov 2026) | Onboarding 1 `84:24` | Push right |
| Onboarding 3 `84:69` | Back (fixed 14 Nov 2026) | Onboarding 2 `84:42` - its only predecessor | Push right |
| Create account | Back | history - Log in `85:44` when the reader arrived from Log in, Privacy onboarding `84:69` when they came through onboarding (was a fixed link to `84:69`) | Pop |
| Create account | Terms (`Hit area · Terms`) | Terms sheet `DARK_189` | Open in overlay |
| Create account | Privacy Policy (`Hit area · Privacy Policy`) | Privacy sheet `DARK_190` | Open in overlay |
| Terms or Privacy sheet | Scrim, `Close` button or `Close` label | closes the sheet, back on Create account | Close overlay |
| Create account | Create account | Verify `85:27` | Push left |
| Create account | Log in | Log in `85:44` | Push left |
| Verify | Back | Create account `85:2` | Push right |
| Verify | I've verified my email | Who are you `85:99` | Push left |
| Verify | Use a different email | Create account `85:2` | Push right |
| Who are you | Back | Verify `85:27` | Push right |
| Who are you | Continue | Your studies `85:123` | Push left |
| Your studies | Back | Who are you `85:99` | Push right |
| Your studies | Continue | How do you study `85:157` | Push left |
| How do you study | Back | Your studies `85:123` | Push right |
| How do you study | Continue | Your study goals `85:185` | Push left |
| Your study goals | Back | How do you study `85:157` | Push right |
| Your study goals | Continue | You're all set `85:214` | Push left |
| You're all set | University, Studies or Courses row | Your studies `85:123` | Push right |
| You're all set | Study format row | How do you study `85:157` | Push right |
| You're all set | Weekly goal, Study goals or Custom goal row | Your study goals `85:185` | Push right |
| You're all set | Go to Home | Home `85:236` | Push left |

Resend is intentionally unwired because it is in the disabled countdown state.

## 9. Open questions

1. Is the role screen kept, or should everyone start as Student and roles arrive only by invite?
2. Is a university email required?
3. What grading scale is used in Bahrain? A to D, plus/minus, GPA or percentage?
4. Is the weekly hours range 0 to 40?
5. Is "You can change this later" true in Settings?
6. Is "Free to start. No card required" accurate?
7. Is "Open Mail" feasible without leaving the app?
8. Where should the preferred name appear, and can it be blank?
9. Should green and teal merge into one success token, or stay success and privacy?
10. Is Arabic in scope, or is the RTL list design-only?

## 9.1 Auth flow extension, screens 5 to 9

The five auth screens were rebuilt in place. Verify changed from an email-link status screen to a six-digit code screen; Check your inbox now carries the email-link status.

| Screen | Frame | Change |
|---|---|---|
| Create account | `85:2` | Consent checkbox, three-item password checklist, 56 pt fields, show/hide, Log in |
| Verify your email | `85:27` | Six 48x56 code boxes, focus ring, expiry helper and resend cooldown |
| Log in | `85:44` | Standard form, show/hide, Forgot password, Create account footer, no permanent error banner or Face ID |
| Reset password | `85:67` | Email-only request, inline helper, Back to log in; removed the duplicate inbox confirmation |
| Check your inbox | `85:85` | Outline envelope, highlighted email, spam helper, disabled resend countdown, Back to log in |

Token corrections against the supplied prompt:

| Prompt value | Value used | Reason |
|---|---|---|
| `#0B0F19` | `#0B1220` | Batch 1 actual background |
| `#131B2E` | `#131C2E` | Batch 1 actual surface |
| `#1E293B` | `#5B6B85` | Prompt border is about 1.4:1; 3.47:1 is required |
| `#F8FAFC` | `#F1F5F9` | Batch 1 actual primary text |
| `#94A3B8` | `#CBD5E1` secondary, `#94A3B8` helper | Batch 1 body text is `#CBD5E1` |
| `#007AFF` | `#0A84FF` | Batch 1 actual accent |
| `#10B981` | `#34D399` | Batch 1 actual success |

Auth fields use 56 pt height and 12 pt radius. The Batch 2 text-input component was updated to 56 pt as well.

Create account uses the `B2 / Checkbox` instance `Checkbox · Consent` (44x44, its 22 pt box centred), drawn checked, so the tick is a functional checkbox mark, not a decorative selection tick. Tapping anywhere in the 44 pt square toggles it: the component's variants carry `ON_CLICK -> CHANGE_TO` each other, so the instance swaps between `State=Checked` and `State=Unchecked` with no screen-level wiring. Until 14 Nov 2026 this was a 20x20 rectangle plus the literal character "✓" in a text layer, and neither had a reaction. The password checklist uses green status dots rather than ticks, following the no-tick instruction.

Verify uses six code boxes. The last box has the focus border to show the active position. Check your inbox uses an outline envelope and no tick.

Auth wiring:

| From | Action | To |
|---|---|---|
| Create account | Back | Onboarding 3 `84:69` |
| Create account | Create account | Verify `85:27` |
| Create account | Log in | Log in `85:44` |
| Verify | Back | Create account `85:2` |
| Verify | Verify email | Who are you `85:99` |
| Verify | Use a different email | Create account `85:2` |
| Log in | Back | Create account `85:2` |
| Log in | Log in | Home `85:236` |
| Log in | Forgot password | Reset password `85:67` |
| Log in | Create account | Create account `85:2` |
| Reset password | Back | Log in `85:44` |
| Reset password | Send reset link | Check your inbox `85:85` |
| Reset password | Back to log in | Log in `85:44` |
| Check your inbox | Back | Reset password `85:67` |
| Check your inbox | Back to log in | Log in `85:44` |
| Check your inbox | Use a different email | Reset password `85:67` |

Resend is disabled during the 0:59 cooldown on both Verify and Check your inbox, so it is not wired.

Open questions added by this scope:

1. Should social login, Apple or Google, be added in a later release?
2. Is the resend cooldown exactly 60 seconds?

## 9.2 Batch 3 profile refinements

| Screen | Frame | Change |
|---|---|---|
| Who are you? | `85:99` | Invite-code field shown in the applied state, Tutor and Admin unlocked with institution-access tags, Student still selected |
| Your studies | `85:123` | Course chips standardised to 106x44 with 12 pt gaps and equal columns |
| How do you study? | `85:157` | Multi-select: "Select all that apply", checkboxes, Visual and Reading selected |
| Your study goals | `85:185` | Goal chips, custom goal field, weekly presets and slider |
| You're all set | `85:214` | Auto-layout summary rows and verified Go to Home → `85:236` DARK_15 |

Who are you? is shown after a valid code has been applied. The field reads `UNI-2026`, the trailing label reads `Applied`, and the helper reads "Tutor and admin access unlocked." Student remains the selected role; Tutor and Admin are active but unselected, with radio rings.

This is deliberately a post-validation state, not a fake live Apply button.

Role state frames:

| State | Frame |
|---|---|
| Student selected | `85:99` |
| Tutor selected | `1499:309` |
| Admin selected | `1499:368` |
| Code cleared | `1499:250` |

Selection wiring:

| From | Tap | To |
|---|---|---|
| Student state | Tutor card | Tutor state `1499:309` |
| Student state | Admin card | Admin state `1499:368` |
| Tutor state | Student card | Student state `85:99` |
| Tutor state | Admin card | Admin state `1499:368` |
| Admin state | Student card | Student state `85:99` |
| Admin state | Tutor card | Tutor state `1499:309` |
| Applied states | Tap code field or Clear × | Code cleared `1499:250` |
| Code cleared | Apply | Student state `85:99` |

CTA labels update to Continue as student, Continue as tutor and Continue as admin. All three CTAs navigate to Your studies `85:123`.

Figma cannot accept live text entry. The invite field switches between applied and cleared states; it does not accept typed characters. Invalid-code feedback still needs a state.

Your studies keeps a two-row grid rather than a vertical stack. A vertical stack of four courses would end below the footer at y 724. The grid uses equal 106 pt chips and 12 pt gaps.

How do you study? is multi-select. The copy is "Select all that apply. You can change this later." Visual and Reading are selected to show the pattern.

Your study goals now uses three goal chips, a custom goal field and the 8h, 12h and 20h weekly presets. The slider remains for a custom weekly value. Target grade and exam dates are no longer on this screen; the final summary was updated to match.

Open questions added by Batch 3:

1. Does a valid invite code immediately route to an institutional setup path, or only unlock the role cards?
2. Should all four formats be selectable, or is there a maximum number of selections?
3. Should the weekly presets be 8, 12 and 20 hours, or different values?

## 9.3 Branching onboarding flows

The role card selection now branches into three paths. CTA labels are role-specific.

| Role | Role state | CTA | Destination |
|---|---|---|---|
| Student | `85:99` | Continue | Your studies `85:123` |
| Tutor | `1499:309` | Continue as tutor | Tutor setup `1505:46` |
| Admin | `1499:368` | Continue as admin | Admin setup `1505:88` |

Student path:

`85:123` Your studies -> `85:157` How do you study -> `85:185` Study goals -> `85:214` You're all set.

Tutor path:

`1505:46` Tutor setup -> `85:2541` Create course -> `85:2574` Course roster -> `815:153` Student progress.

Tutor hub actions:

| Action | Destination |
|---|---|
| Create a subject | Create course `85:2541` |
| Manage courses | Course roster `85:2574` |
| Review students | Student progress `815:153` |
| Create your first subject | Create course `85:2541` |
| Skip setup | Tutor home `85:1948` |

Admin path:

`1505:88` Admin setup -> `85:2881` Admin console -> `85:2927` Users and roles -> `85:2970` User detail.

Admin hub actions:

| Action | Destination |
|---|---|
| User roles | Users and roles `85:2927` |
| Licences and invites | Admin console `85:2881` |
| Open admin console | Admin console `85:2881` |
| Skip setup | Admin console `85:2881` |

The two new hubs use the Batch 1 palette: `#0B1220` background, `#131C2E` surface, `#5B6B85` border, `#F1F5F9` and `#CBD5E1` text and `#0A84FF` accent.

Design consistency gap: the existing downstream tutor screens (`85:2541`, `85:2574`, `815:153`) and admin screens (`85:2881`, `85:2927`, `85:2970`) are legacy-styled. They were not rebuilt in this pass. The branch entry is consistent; the downstream screens are not yet.

Admin organisation name, domain and seats are on the hub itself. There is no separate licence-management screen, so Licences and invites routes to the admin console.

Open questions from this scope:

1. Should the existing tutor and admin downstream screens be restyled into the Batch 1 system?
2. Is a dedicated organisation-details screen needed, or is the hub form enough?
3. Is a dedicated licence and invite screen needed?
4. Should Tutor and Admin land on a dashboard instead of a setup hub after onboarding?

## 9.4 Your studies refinements

Frame `85:123`.

| Change | Detail |
|---|---|
| University and Major | 342x56 horizontal auto-layout frames, `SPACE_BETWEEN` / vertical centre, 16 pt horizontal padding, 17 pt value, 8x16 right disclosure |
| Course chips | 106x44; each chip has an always-visible Unselected frame plus a Selected overlay bound to its own boolean; Year 2–4 retain `B2 / Course Chip` instances |
| Add course | 144x44 horizontal auto-layout frame, transparent 1% fill for hit-testing, 1.5 pt accent outline, 12 pt left padding, 6 pt icon gap, 16 pt right padding; opens the Add custom course sheet, not the core app |
| Year | 342x44 `B2 / Year Segmented` instance; 81x44 exact hit zones switch to the matching Year 1–4 state screen |
| Progress | Three equal 110 pt segments with 6 pt gaps |
| CTA | 342x56 at y 724 |

Two prompt values were not adopted because they fail accessibility:

1. The prompt asks for 36 pt chips. The screen keeps 44 pt chips. Fitts's law and the 44 pt touch-target rule take priority.
2. The prompt asks for white text on `#0A84FF`. White on that blue is 3.65:1 and fails AA. The selected year keeps `#0B1220` text at 5.13:1.

Both picker rows are true auto-layout containers: horizontal, fixed 342x56, `SPACE_BETWEEN` on the main axis, `CENTER` on the cross axis, 16 pt left and right padding. The 17 pt value and 8x16 disclosure therefore share the same centreline; no manual y-nudge is used.

The Add course chip is a 144x44 auto-layout frame with a 1% background only for hit-testing, a 1.5 pt accent outline, 12 pt left padding, 6 pt icon gap and 16 pt right padding. It reads as an action rather than another course and opens the Add custom course sheet. The frame, Plus glyph and Label all carry the same overlay reaction, so no child can fall through to the old core-app route.

Year state screens live in section `1578:312`:

| State | Frame |
|---|---|
| Year 1 | `85:123` (base) |
| Year 2 | `1578:313` |
| Year 3 | `1578:372` |
| Year 4 | `1578:431` |

Each state is 390x844 and contains the same screen content with the matching `B2 / Year Segmented` variant. Four exact 81x44 hit zones sit over the four pills; each non-active pill navigates to its state frame. The active pill has no reaction because it is already the current state. The zones do not overlap each other, the course chips, or the footer.

`85:123` no longer uses component `CHANGE_TO` actions for course chips. Each chip is a pair of static state layers: an Unselected base frame that stays visible, with a Selected overlay at the same position whose visibility is bound to that course's own boolean. There is no transparent hit rectangle above a chip, and one chip cannot block its neighbour.

### 9.4.1 Add custom course flow

Section `1663:135`, x 9850, y 1750.

Tapping `+ Add course` no longer leaves onboarding for the core `Your courses` screen. It opens a 390x844 bottom-sheet overlay over the current Year state:

| Year | Empty overlay | Focused overlay |
|---|---|---|
| Year 1 | `1673:207` | `1663:397` |
| Year 2 | `1673:222` | `1663:417` |
| Year 3 | `1673:237` | `1663:437` |
| Year 4 | `1673:252` | `1663:457` |

The overlay contains:

- A 72% scrim that closes the sheet on tap.
- A 390x484 sheet at y 360, `#131C2E`, 24 pt top corners, drag handle.
- Title "Add custom course".
- An empty 342x56 course-name field with a 1 pt `#5B6B85` border and the placeholder "e.g. BUS204". The initial Add button is visibly disabled (surface fill, secondary label).
- Tapping the field or its placeholder `SWAP`s the current overlay to the focused sheet for the same year.
- The focused sheet shows `BUS204`, a caret and a 2 pt `#0A84FF` border; its primary "Add course" button is `#0A84FF` with a dark `#0B1220` label.
- A 342x44 "Cancel" action in both sheets; Cancel and the scrim both use `CLOSE`.

Figma prototypes cannot accept live keyboard input or pass an arbitrary runtime string into a frame. The empty → focused pair is therefore the prototype's typing/focus simulation: the focused sheet is the typed state, and `BUS204` is the demonstrated value.

### Variable-driven chip swap

The post-add result now happens on the onboarding screen itself, not on a separate post-add frame.

Collection `Prototype · Your studies` contains two boolean variables:

| Variable | Default | Bound to |
|---|---|---|
| `BUS204 added` | `false` | visibility of a hidden selected `BUS204` chip at x 142, y 584 on all four Year states |
| `Add course visible` | `true` | visibility of the Add course chip on all four Year states |

The hidden chip and the Add course chip share the same grid position. Their visibility is complementary, so only one is shown.

Focused Add runs four actions in order:

1. `SET_VARIABLE` `BUS204 added` = `true`.
2. `SET_VARIABLE` `BUS204 selected` = `true`.
3. `SET_VARIABLE` `Add course visible` = `false`.
4. `CLOSE`.

The overlay closes and the user is returned to the exact screen that launched it: `85:123` for Year 1, or the matching Year state. The new selected `BUS204` chip is now visible at x 142, y 584; Add course is hidden. Year selection, Back, course-chip toggles and Continue to `85:157` remain intact.

Cancel and the scrim only `CLOSE`; they do not change either variable, so the user returns to the onboarding screen with no chip added.

A production build would bind the real course-name input and append the chip to the data model. The variable swap is the prototype's representation of that result; it does not capture arbitrary typed text.

No separate 375x667 or RTL frame was added for this screen. The existing behaviour specification in section 7 applies.

### 9.4.2 Independent chip state layers

`85:123` no longer uses full-frame A/B states or component `CHANGE_TO` actions. A full-frame matrix for five independent chips would require 32 screens, so each chip owns two state layers at the same position instead.

| Course | Variable | Default |
|---|---|---|
| CS201 | `CS201 selected` | `true` |
| CS202 | `CS202 selected` | `false` |
| MATH201 | `MATH201 selected` | `false` |
| BIS301 | `BIS301 selected` | `true` |
| BUS204 | `BUS204 selected` | `false` |

Each chip is built as:

- An Unselected base frame that is always visible.
- A Selected overlay frame at the same x/y, whose visibility is bound to that course's boolean.
- The Selected overlay sits above the base, so one state is visible at a time.
- Base and overlay use the same 106x44 geometry, `#131C2E` unselected surface / `#5B6B85` 1 pt border and `#0B2B4A` selected surface / `#0A84FF` 2 pt border.

Each chip has its own pair of actions:

- Tapping the Unselected base sets `Course selected` = `true`.
- Tapping the Selected overlay sets `Course selected` = `false`.
- The action is attached to the frame, Surface and Label, so the whole chip is a single click target.

Because every chip has its own boolean, any combination is valid. The verified mixed state shows CS201/BIS301 off, CS202/MATH201 on and BUS204 on.

BUS204 is wrapped in a container bound to `BUS204 added`, hidden by default. Focused Add sets:

1. `BUS204 added` = `true`
2. `BUS204 selected` = `true`
3. `Add course visible` = `false`
4. `CLOSE`

BUS204 then appears selected. Tapping its Selected overlay sets `BUS204 selected` false and reveals its Unselected base.

The `B2 / Course Chip` component set remains available for the Year 2–4 screens.

## 9.5 How do you study refinements

Frame `85:157`.

| Change | Detail |
|---|---|
| Selection model | Multi-select |
| Helper copy | "Select all that apply. You can change this later." |
| Cards | 342x94, 16 pt radius, 16 pt internal padding, centred 36 pt icon plate |
| Selected state | `#0B2B4A` surface, `#0A84FF` 2 pt border, subtle blue glow |
| Checkbox | 22x22, 6 pt radius, accent fill, white check |
| Unselected state | `#131C2E` surface, `#5B6B85` 1 pt border, empty checkbox |
| Selected examples | Visual and Reading and writing |
| CTA | Continue at y 724 -> Study goals `85:185` |

The selected cards do not use a bright blue fill behind white text. They use the tinted surface, so primary text remains `#F1F5F9` at 10.11:1 on `#0B2B4A`. The check itself is `#0B1220` on `#0A84FF` at 5.13:1.

Reusable checkbox: `B2 / Checkbox`, node `1525:19`, with Unchecked and Checked variants. The four study cards use static checkbox frames inside their card-state layers. Their ticks were `#0B1220` on a `#0A84FF` box until 14 Nov 2026 and are now white (see below); they are still static frames rather than instances of the master.

### 9.5.1 Independent study-card state layers

Each card has two pre-linked state layers at the same position:

- An Unselected base frame that stays visible: `#131C2E` surface, `#5B6B85` 1 pt border, empty checkbox.
- A Selected overlay frame bound to the card's boolean: `#0B2B4A` surface, `#0A84FF` 2 pt border, subtle blue glow, checked checkbox.
- The Selected overlay sits above the base, so exactly one card state is visible.

| Card | Variable | Default |
|---|---|---|
| Visual | `Visual selected` | `true` |
| Verbal | `Verbal selected` | `false` |
| Reading and writing | `Reading selected` | `true` |
| Hands-on | `Hands-on selected` | `false` |

Each card has its own pair of actions:

- Tapping anywhere on the Unselected base sets its variable to `true`.
- Tapping anywhere on the Selected overlay sets its variable to `false`.
- The `SET_VARIABLE` action is attached to the card frame and all of its descendants, so the icon, title, body and checkbox are all part of the same click target.

Each card is independent, so any combination of the four is valid. The verified mixed state was Visual off, Verbal on, Reading off, Hands-on on. Default was then restored to Visual + Reading on.

No full-screen 16-state matrix and no component-variant `CHANGE_TO` actions are used for these cards. The existing `B2 / Checkbox` component remains available, but the card state layers carry their own checked/empty checkbox visuals.

Not built: separate 375x667 or RTL frames, and VoiceOver grouping. The 375/RTL rules in section 7 apply.

## 9.6 Study goals refinements

Frame `85:185`.

| Change | Detail |
|---|---|
| Header | "Your study goals" at 30 pt, subtitle at 16 pt |
| Goal chips | Three full-width 342x44 chips, 8 pt radius, 16 pt internal padding, 12 pt gaps |
| Goal states | Tinted `#0B2B4A`, `#0A84FF` 2 pt border, checkbox; unselected `#131C2E` with `#5B6B85` |
| Selected goals | Ace final exams, Daily consistent revision |
| Unselected goal | Catch up on backlog |
| Custom goal | 56 pt field, `#131C2E` surface, `#5B6B85` border, "Add a custom goal" |
| Weekly time | 8h, 12h and 20h presets backed by three full states; slider fill, thumb and value follow the active state |
| CTA | Continue at y 724 -> You're all set `85:214` |

Target grade and exam dates were removed from this screen. The final summary rows 6 and 7 now read:

- Study goals: Ace final exams, Daily revision
- Custom goal: None

This is an IA change approved by the new goals brief. If target grade and exam dates are still required for planning, they need a return to this screen or a separate step.

Reusable goal chip: `B2 / Goal Chip`, node `1534:13`, with Unselected and Selected variants. The three screen chips use static state layers instead of component actions.

### 9.6.1 Independent goal-chip state layers

Each goal is a 342x44 frame pair:

- Unselected base always visible: `#131C2E`, `#5B6B85` 1 pt, empty checkbox.
- Selected overlay bound to its boolean: `#0B2B4A`, `#0A84FF` 2 pt, checked checkbox.
- The selected overlay sits above the base; the chip frame and every descendant carry the toggle action.

| Goal | Variable | Default |
|---|---|---|
| Ace final exams | `Ace selected` | `true` |
| Daily consistent revision | `Daily selected` | `true` |
| Catch up on backlog | `Catch selected` | `false` |

Tapping the unselected base sets its variable true; tapping the selected overlay sets it false. The three goals are independent, so any combination is valid. Verified mixed state: Ace off, Daily on, Catch on; defaults restored.

### 9.6.2 Weekly time full-state swap

The weekly controls use three full 390x844 states in section `1732:127`:

| State | Frame | Track fill | Thumb x | Value |
|---|---|---|---|---|
| 8h | `1732:128` | 0 px (0%) | 12 | "8 hours per week" |
| 12h | `85:185` | 114 px (33.3%) | 126 | "12 hours per week" |
| 20h | `1732:216` | 342 px (100%) | 354 | "20 hours per week" |

The scale runs from 8h at the left endpoint to 20h at the right endpoint; 12h sits exactly one-third along the track. The track and fill are 4 pt high at y 615. The thumb is 24x24, radius 12, at y 605; its centre and the track centre share y 617. The endpoint labels at y 633 read "8 h" and "20 h".

Each state contains static 46x44 weekly pills:

- Selected: `#0A84FF` fill, no stroke, 13 pt dark `#0B1220` label.
- Unselected: `#131C2E`, `#5B6B85` 1 pt, 13 pt secondary label.

Pill interactions use `SWAP`:

- State 8h: 12h → `85:185`, 20h → `1732:216`.
- State 12h: 8h → `1732:128`, 20h → `1732:216`.
- State 20h: 8h → `1732:128`, 12h → `85:185`.
- The selected pill in each state has no action because it is already active.

The slider fill and thumb are also anchored per state. Tapping either the thumb or the blue fill cycles 8h → 12h → 20h → 8h, with the corresponding `SWAP` action. The hour counter and fill/thumb position therefore stay synchronized.

The three states are full clones, but the goal-chip state layers in each remain bound to the same goal variables, so goal selections survive changing the weekly state. The old variable-bound weekly pill and value layers were removed; the weekly booleans remain unused, and no static or overlapping weekly layers remain.

This is a state-frame slider, not a native drag gesture. Tapping the thumb or fill advances the state.

Not built: separate 375x667 or RTL frames, and VoiceOver list semantics. The 375/RTL rules in section 7 apply.

## 9.7 You're all set refinements

Frame `85:214`.

### Summary rows

Each of the seven rows is now a real horizontal auto-layout frame:

- 342x48, 12 pt radius, `#131C2E` surface.
- 16 pt left/right padding, `SPACE_BETWEEN`, counter-axis `CENTER`.
- Label column 80 pt; right value group 215 pt; value 195 pt at 12.5 pt, right-aligned.
- 12x12 chevron after an 8 pt gap, vertically centered with the value.
- Rows sit at y 340, 392, 444, 496, 548, 600 and 652 with 4 pt gaps; the last row ends at 700, leaving the specified 24 pt before the CTA at 724.
- All seven row destinations are preserved: rows 1–3 to Your studies `85:123`, row 4 to How do you study `85:157`, rows 5–7 to Your study goals `85:185`.
- Actions are attached to the row frame and all descendants, so labels, values and chevrons are one tap target.

### Header and CTA

- Mint `#34D399` 72 pt avatar with dark `SF` monogram.
- Title "You're all set" at 30 pt bold, subtitle at 16 pt secondary.
- "Go to Home" is 342x56, 14 pt radius, `#0A84FF`.
- CTA destination verified as `85:236` `DARK_15_Home_Dashboard_Student_Saleh_202300540`.

### Variants

- 375x667 scroll variant `1753:198` in section `1753:197`: full frame resized to 375x667 with `overflowDirection=VERTICAL` and `clipsContent=true`; content is shifted 7.5 pt left so the 342 pt rows keep 16.5 pt margins. All seven rows and the CTA are reachable by vertical scrolling.
- Structural RTL mirror `1753:254`: status icons and avatar mirrored, header right-aligned, row groups reversed so values lead and labels sit on the right, chevrons lead and are rotated 180 degrees. This is a layout proof only; the copy remains English and Arabic localization is not populated.

### Accessibility

Figma has no native VoiceOver output. The design intent is a structured key-value pair per row, announced as e.g. "University: Bahrain Polytechnic". The row layer names and order encode that structure for implementation; VoiceOver grouping and values must be applied in SwiftUI.

## 9.8 Home dashboard liquid-glass navigation

Frame `DARK_15` `85:236`.

**One component, twelve screens.** The bottom bar is a single instance of `B2 / Floating Bottom Nav` (`1828:298`, page `1 · Design System`), a component set with five variants driven by its `Active` property. The instance is 358x82 at x 16, y 742: 16 pt side margins on the 390 pt frame and a 20 pt gap below it (bottom edge 824). Before this pass each nav screen carried its own hand-built bar and they had drifted - DARK_15's panel was 358x53 at y 758 while the others were full-width 390x82 at y 762, with inactive icons in three different colours.

**Master construction.** The variant frame is transparent; the glass is a rectangle child, `Glass surface · 358x82 · 24 pt radius`, with a vertical gradient from `#1E293B` at 75% (top) to `#0F172A` at 85% (bottom), background blur radius 25, the two dark drop shadows and the 1 pt white-at-20% inner shadow. Two cheaper constructions were built, measured in a 2x export and rejected: an individual-side stroke (`strokeTopWeight`) draws the top side as a straight chord *across* the 24 pt corners, and a white inner shadow applied to a *frame* paints a 1 pt rectangular band across the full 358 pt width, ignoring the radius. A rectangle child inside a transparent frame renders like the original `85:273` and is correct.

**Rim light.** `Top refraction edge · 358 · follows 24 pt radius` is a 1 pt vector at white 25% whose path runs from (0.5, 24) through both 24 pt top arcs and the 310 pt flat top. Its stroke is centred on a path inset 0.5 pt, so it occupies exactly x 0–358 and y 0–24 and cannot leave the pill. The five tab columns are 71.6 pt wide (five 78 pt zones cannot fit 358 pt without overlap; 71.6 pt still clears the 44x44 minimum), with 24x24 icons at y 22 and 66x13 labels at y 50, Inter Semi Bold 11 pt, centred.

Active icon and label are `#0A84FF`; the other four are `#CBD5E1` at 60%.

| Screen | Frame | Variant |
|---|---|---|
| Home | `85:236` | `Active=Home` |
| Profile | `85:285` | `Active=Profile` |
| Courses list | `85:394` | `Active=Home` |
| Library | `85:565` | `Active=Library` |
| Decks list | `85:800` | `Active=Study` |
| Progress dashboard | `85:2237` | `Active=Progress` |
| Weakness radar | `85:2291` | `Active=Progress` |
| Coach home | `85:2336` | `Active=Study` |
| Subject details | `1142:2` | `Active=Progress` |
| Achievements | `1152:2` | `Active=Progress` |
| Export report | `1159:2` | `Active=Progress` |
| Export report (prototype) | `1159:96` | `Active=Progress` |

**Prototype links.** The master cannot carry them: Figma rejects a NAVIGATE action whose destination is on another page, and the set lives on page 1 while the screens are on page 6. Each instance therefore wires its four inactive tabs on the zone, the icon and the label - 12 links per screen - and the active tab has no self-link. Destinations are unchanged: Home `85:236`, Library `85:565`, Study `85:2336`, Progress `85:2237`, Profile `85:285`.

**Checks.** `tools/figma-nav-audit.js` re-runs the master contract and all twelve instances (latest run: `screens=12 instances=12 failures=0`); `tools/figma-nav-edge.js` re-checks that every rim light stays inside its pill (latest run: `pills=12 offenders=0`).

The Continue card and scroll clearance are covered in section 9.10. The greeting, streak pill and card modules are unchanged and retain the inherited dark tokens.

## 9.9 Prototype flow and native-library audit

- `iOS and iPadOS 27` is attached to the file as a community library; no additional native control had to be rebuilt for this pass.
- Splash `84:13` now advances to Value Prop `84:24` after 2 s and also responds to a tap.
- Student-path audit covers 12 screens from Splash through Home and resolves 30 unique destinations with zero missing frames.
- Bottom nav targets verified:
  - Library `85:565` `DARK_31_Library_Materials_List`
  - Study `85:2336` `DARK_73_Coach_Home`
  - Progress `85:2237` `DARK_69_Progress_Dashboard`
  - Profile `85:285` `DARK_16_Profile_View`
  - Home is the current frame and has no self-navigation action.
- All twelve nav screens now use one instance of `B2 / Floating Bottom Nav` (section 9.8), each bound to its own variant, with those five destinations wired on the instance, so the spine cannot drift screen by screen.
- `DARK_16`'s five settings rows are now full-width tap targets. The 334 pt card, the label, the chevron and an added `Hit area · <row>` rectangle (358x50 at x 16, so it reaches 12 pt past the card on each side) all carry the same `On click` navigate action: Profile details to `85:339` `DARK_17_Profile_Edit`, Notifications to `936:1158` `DARK_19_Settings_Notifications`, Accessibility to `936:1210` `DARK_20_Settings_Accessibility`, Language to `936:1258` `DARK_21_Settings_Language`, Subscription to `359:246` `DARK_174_Subscription_Manage_Monthly`. The pairings are the ones `DARK_18`'s Settings screen already uses, so the two screens cannot disagree; `tools/figma-profile-rows.js` re-checks all twenty links (latest run: `rows=5 failures=0`).
- `DARK_17` Edit profile exits only through its header, so both actions are wired: Cancel `85:347` and Save `85:349` navigate to `85:285` `DARK_16_Profile_View` with a 0.3 s `PUSH/TOP` on ease-in-out, which slides the editor down as the Profile comes in. Cancel had no reaction and no hit area before; it now has a 104x44 target at x 16 (up to the centred title) beside Save's 60x44, and all four nodes carry the same action. `tools/figma-profile-edit-actions.js` re-checks them (`actions=2 failures=0`). Figma stores no field values, so Save is the navigation only; persisting the edits is the SwiftUI side's job.
- Home quick actions, notification bell, Continue card and Go to Home are wired.
- No unnamed default layers remain in the page audit.

The `.fig` deliverable still needs a final manual export from Figma after the last visual review.

## 9.10 Home dashboard scroll and spacing

The Home content is wrapped in `contentArea` `1786:2`:

- 390x742, `overflowDirection=VERTICAL`, `clipsContent=true`.
- Continue card at y 596, 76 pt high, ending at 672.
- 96 pt transparent `Bottom scroll clearance 96` spacer at y 672.
- Floating nav begins at y 742; the initial gap from Continue to nav is 70 pt, and at the scroll limit the card can clear the nav by 96 pt.
- Module rhythm:
  - Today's plan ends 284; stat cards start 300 (16 pt).
  - Stat cards end 364; Quick actions start 380 (16 pt).
  - Quick actions end 576; Continue starts 596 (20 pt).

The nav remains fixed outside `contentArea` as one instance of `B2 / Floating Bottom Nav` at y 742 (section 9.8); the scroll viewport ends at the nav top, so cards are never clipped behind the glass bar. The rim light stays inside the pill, and nothing is drawn between the scroll viewport and the glass, so no full-width rule can be exposed at any scroll position.

## 9.11 Prototype QA sweep

Run 14 November 2026 over the seven screens that carry the flows. "Clicking" is verified as wiring: every interaction in this file is an `ON_CLICK` reaction or a variable swap, so a node only works if its action and destination resolve. `tools/figma-flow-audit.js` holds 139 assertions and the run finished with **0 failures**; the nav, edge, profile-row and editor-action checks were run alongside it.

**What passed.** The onboarding chain is unbroken - Your studies `85:123` → How do you study `85:157` → Your study goals `85:185` → You're all set `85:214` → Home `DARK_15` - and every step is reached through its Primary CTA. The five course chips, four study-method cards and three goal chips each wire both state layers to one boolean (unselected sets true, selected sets false), so the swap works in both directions. Year pills 2/3/4 reach their state frames and Year 1 returns from each; Year 1 on the Year 1 frame is a deliberate no-op, like the active tab. Presets 8 h and 20 h and the slider thumb reach `DARK_13b`/`DARK_13c`. On Home, Upload, Summarise, Quiz and Plan are wired on card, surface, label *and* icon, the bell opens `DARK_128`, the Continue card opens `DARK_46`, and the nav carries 12 links on each of its 12 screens with the rim light inside every pill. All 131 NAVIGATE destinations on the audited screens resolve.

**Notifications screen (`DARK_19`).** Its seven switches were static drawings - one track and one knob per row, no reactions, no state. They are now instances of `B2 / Toggle Switch` (`1913:391`, page 1): `State=Off` is a 48x28 track at `#1E293B` with the 24 pt thumb at x 2; `State=On` is the same geometry at `#0A84FF` with the thumb at x 22. Each row holds two instances - Off underneath, On above with its visibility bound to a boolean in the `Prototype · Notifications` collection - plus two stacked 334x52 hit areas: the lower always visible and sets `true`, the upper bound to the same boolean and sets `false`, so one click anywhere on the row flips it either way. The instances carry no visual overrides; the only instance-level differences are the layer name and that visibility binding.

The first pass had a colour bug worth recording: rows that started ON kept their blue track as the *base* layer, so switching them off showed a blue track with the thumb on the left. Re-basing every row on the component fixed it, because the base is now always `State=Off` and blue exists only in `State=On`. Initial values still match the drawing (five on, two off). The inbox row opens `DARK_128` from its card, label and chevron, and the back arrow uses a history-aware `BACK`, so it returns to Home, to this Notifications screen or to `DARK_129` depending on the entry point. Every settings and subscription sub-screen uses the same `BACK`, so no sub-screen hard-jumps to a fixed parent.

The inbox's own back arrow used to jump to `DARK_15` regardless of where the student came from. `DARK_128` is entered from Home's bell, from this Notifications screen and from `DARK_129`, so no fixed destination is right for all three: both back nodes now use `BACK` and return along the real stack.

**Accessibility screen (`DARK_20`).** The same switch defect was present here, and worse: two rows were ON with a blue base track, so any state change showed the wrong colour. All five switches are now `B2 / Toggle Switch` instances with their own booleans in a `Prototype · Accessibility` collection and the same two-hit pattern, which makes the neutral track the only possible Off appearance. Its stray chevron - an 18x18 disclosure arrow at y 575 with no row behind it - is deleted, the "Large text example" row now opens `DARK_138`, and the back arrow uses a history-aware `BACK`. That back arrow was also dead in presentation: its 44x44 hit area painted nothing, and Figma does not hit-test a layer with no fill, so taps fell straight through. Every hotspot in the file was then audited for the same fault and 309 fill-less ones (back arrows, the bell, depth chips, row hit areas) were given a 1% white fill, the treatment the nav's tab zones already used: imperceptible at 100%, but enough paint to be hit-testable. `tools/figma-flow-audit.js` now fails if any hotspot paints nothing.

`DARK_138` is the Progress dashboard rendered at AX3, which is why the preview opens on a screen titled "Progress": it is the M11 large-text artifact, not a second accessibility screen. Its back arrow originally jumped to `DARK_18` Settings, and the first fix pointed it strictly at `DARK_20`; that still looped, because Accessibility's own back is a history `BACK`, so Preview -> Accessibility (strict link) -> Progress (history pop) -> Preview. Both of the preview's back nodes now use `BACK` too, so the chain pops cleanly: Accessibility -> Preview -> Back -> Accessibility -> Back -> Profile.

**Language and region (`DARK_21`).** Region, Currency and Week starts open a 334 pt dropdown anchored 8 pt beneath the row, through a boolean in a `Prototype · Language` collection, with three options and the current value in `#0A84FF`; every option and the panel body set the boolean false, so choosing or tapping away closes the menu. The dropdowns overlay the rows beneath rather than pushing them, which keeps every row where it was in the default frame. The redundant blue "English" pill is gone: the app ships in one language, so the row reads as information now, and its disclosure chevron went with the pill, along with the boolean and the hotspots that only existed to open it. That pulled the note up to 8 pt under the row and closed the gap before REGION to 20 pt, which lifts the whole lower half of the screen by 72 pt. The "English layout" row has no disclosure arrow either: it is a preview statement, not a destination. The back target is a painted 44x44 hotspot carrying a history-aware `BACK`.

**Group chat (`DARK_144`).** The thread had sender names and body copy but no metadata. Sara, your message and Ali now carry an 11 pt `#94A3B8` timestamp in the bubble corner, and the outbound bubble adds a double blue read receipt drawn as a 1.6 pt round-capped vector in `#0A84FF`. Inbound surfaces moved from `#0B1220` to the specified `#1E293B`; the outbound bubble uses the dark blue accent `#0B2B4A` rather than full primary blue, because an `#0A84FF` tick and an `#94A3B8` timestamp on an `#0A84FF` fill would sit at about 1.6:1 and effectively disappear. The brief allows either accent. Each bubble is now an auto-layout frame of sender, message and a `Meta` row (Sara and Ali at 260x75, yours at 214x95) whose right-aligned `Meta` row holds the 11 pt timestamp and, on your bubble only, the two-tick receipt; the receipts are `#0A84FF` strokes inside a container with no fill, because a painted container turned them into two marks on a white chip. The moderator notice shifted down 24 pt to keep the rhythm. A "Haetham is typing" line with three staggered-opacity dots sits 17 pt above the input bar; the dots are static, because Figma cannot loop an animation on its own, so a live pulse needs a Smart Animate pair driven in presentation.

**Roster header and footer (`DARK_102`).** The back chevron was centred at y 74 while the "CS201 roster" title was centred at y 97.5, so the header read as an icon with a stray label dropped beneath it. Both now live in a `Header · roster` horizontal auto-layout (334 pt at 28,52, 8 pt gap, counter-axis centred): the tap target is a real 44x44 frame with the 20 pt chevron inset 12 pt on both axes, the title fills the remaining 282 pt and is centred against the target, and the header closes with 24 pt into the search bar, which moved up 12 pt. The empty 1%-white "Back" text layer that overlapped the title is gone, and both surviving targets still carry the same `BACK` action. The footer was worse: "Write announcement" sat at x 51 while "Publish material" sat at 28, so the outline button ran 23 pt past the 362 pt margin and its label rode 5 pt high. Both now sit in a `Footer actions` vertical auto-layout at 28,530 with a 14 pt gap, each a 334x50 frame with its background pinned to 0,0 and its 15 pt label centred on both axes. A sweep of all 171 screens found no other `Btn_` background off the 28 pt margin or past the right edge.

**Material tiles (`DARK_31`, `DARK_25`).** The Library rows already had file-type glyphs, but each one was filled with the exact hex of its own container (`#0071E3` on `#0071E3`, `#F43F5E` on `#F43F5E`), so the icons were invisible and the rows read as flat colour squares. Every tile is now a 32 pt container at radius 8 holding an 18 pt glyph box inset 7 pt on both axes, with the artwork centred to 0.0 pt: cached rows use `#34D399` at 16% with a `#34D399` glyph (6.6:1) and the not-yet-downloaded slides row uses `#263149` with a `#94A3B8` glyph (5.1:1). The document and presentation glyphs carry cut-out text bars, which needed the `EVENODD` winding rule: the file stored them as `NONZERO`, so the bars filled solid and the page read as a blank rectangle. The rectangles also carried a 0.16 layer opacity that multiplied with the new tint and left the green at 2.6%, so the layer opacity is reset to 1. `DARK_25` had the original flat squares with no glyph at all on its four material rows, so those got the same treatment in the neutral style, since that screen models no download state. Exported pixels confirm the bars are holes rather than paint.

**Chat thread (`DARK_74`).** The back arrow was a fixed jump to `DARK_73`; it now uses `BACK`, so the thread returns wherever it was opened from. The three depth chips previously navigated to `DARK_75_Coach_ExplainLevel_Toggle` instead of changing state in place. They are now exclusive in-place chips driven by three booleans in a `Prototype · Chat depth` collection: each hit sets its own boolean true and the other two false in one click, and a blue pill with a white label (visibility-bound to the same boolean) marks the active level. The first build drew those pills under the 45%-opaque track, which dimmed the blue to a muted 19,71,127; lifting them above the track restored the full `#0A84FF`. The follow-up composer moved up 12 pt so its bar ends at 810, the 34 pt safe-area inset, and an orphaned arrow icon left behind by the older composer was removed. Removing the chip navigation leaves `DARK_75` unreachable, and the answer text still does not change with depth, because Figma cannot swap body copy without state frames.

**Study Companion (`DARK_73`).** The four "Try asking" prompts were 50 pt full-width rows with `›` chevrons, so they read as menu destinations rather than suggestions. They are now content-hugging pill chips (36 pt tall, 18 pt radius, `#131C2E` with an 8% white hairline, Inter Semi Bold 14) under the "Try asking" label; each chip and its label still push to `DARK_74_Coach_Chat_Conversation`, so a suggestion still starts the conversation, it just no longer looks like a settings row. The composer moved from y 520 to y 672, anchored 16 pt above the floating nav, with the 46 pt send button inside the field instead of hanging past the margin and the placeholder shortened to clear it. The send glyph was a 12x14 path stroked in `#0B1220`, which rasterised half a point high and left 16/17 pt horizontal against 15/16 pt vertical padding; it is now a symmetric 14x14 arrow with a 2 pt white stroke and round caps and joins, so its 16x16 stroke box sits on the button centre with 15 pt on all four sides and reads as a standard send glyph instead of a dark cut-out. The "On-device AI not available? See options" helper row is gone: it was a menu-styled link on a chat screen. That row was the only entry to `DARK_80_Coach_OnDeviceUnavailable_Fallback`, which is now unreachable and should be re-exposed from Settings if the team still wants it.

**Dead ends found and fixed.**

- The three settings sub-screens hard-wired Back to `DARK_18`, a hub nothing links into from the front, so Back from Profile landed on a screen the student never opened. Those six nodes are now a history-aware `BACK` action, which returns to Profile or to Settings depending on where the sub-screen was opened.
- `Hit area · Share link` (`988:54`) carried a variable-mode action but no paint, so the hotspot was click-through. It now has the standard 1% white fill and its action works.
- `tools/figma-paint-hotspots.js` re-runs the click-through sweep idempotently: screens built by scripts kept arriving with reaction layers that painted nothing, and those never fire.
- `DARK_174` had no exit: its header Back and both action rows were unwired. Back and "Return to StudyForge" are now `BACK`; "Cancel demo subscription" reaches `DARK_177`.
- `DARK_177` (cancel confirm) had both action rows unwired: confirming now reaches `DARK_178`, returning uses `BACK`.
- `DARK_178` (cancelled) had "Return to StudyForge" unwired; it is now `BACK`, and "Back to Plans" also wires its control frame, not only its label.
- `DARK_174`'s Cancel hit area sat at y 588, 96 pt above its button, because the screen frame is a vertical auto-layout frame and the hit area was not positioned absolutely. It is now 334x52 at x 28, y 684.

**Naming correction.** The brief names the editor `DARK_23`. In this file `DARK_23` is `Settings_Account`; the editor is `DARK_17_Profile_Edit` (`85:339`), whose header reads "Edit profile" and holds Cancel/Save. The Profile "Profile details" row points at `DARK_17`.

**Remaining gap.** `DARK_18_Settings_Main` is a settings index that nothing links into and that has no Back of its own, so it cannot be reached in the prototype; its rows are wired, but the hub needs an entry point (or a Back) before it can be demoed.

Re-run the sweep with:

```
node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-flow-audit.js "flow audit"
node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-nav-audit.js "nav audit"
node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-nav-edge.js "nav edge"
node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-profile-rows.js "rows"
node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-profile-edit-actions.js "edit actions"
```

## 10. Known limitations

- Screens are rebuilt as static layers, not instances of the component set. The component set exists for Log in, Reset password and Check your inbox, but the seven screens are not auto-layout instances yet.
- The component variants are arranged manually, not with auto layout.
- No separate 375x667, Large Text or RTL frames were added for most Batch 2/3 screens. The completion screen now has a 375x667 scroll variant and a structural RTL mirror; the other screens still rely on section 7.
- The new tutor and admin setup hubs use Batch 1 tokens, but the existing downstream tutor and admin screens are legacy-styled. The branching is functional; full visual parity downstream is not complete.
- Only the default screen states plus the four Your studies Year states are drawn. Error, keyboard, resend-available, link-sent and not-verified screen states are specified but not drawn as frames.
- The floating nav is specified at y 742 (20 pt above the bottom edge), 20 pt higher than the full-width bars it replaced. Two legacy screens still lay content into that band: DARK_16's Subscription row ends at 750 (8 pt under the glass) and DARK_72's Cancel action ends at 760 (18 pt under, including 1 pt of its label). Neither hides its text, but both should be re-spaced above 742 when those screens are next touched; `tools/figma-nav-audit.js` reports them as warnings.
- Figma cannot hold the nav's prototype links in the master, because a NAVIGATE action is rejected when its destination is on another page; they live on each instance instead (12 per screen). A new nav screen must therefore wire its four inactive tabs when it is added.
- `DARK_25`'s course tab row (Decks, Quizzes, Plans, Members) is presentational: no screens exist for those four views, so only Materials has content and the row carries no reactions. The Materials FAB opens the upload picker (`85:471`), and the card on `DARK_24` opens this screen; `tools/figma-course-detail-overhaul.js` re-checks the header, the back target and the FAB.
- **Type floor.** 12 pt is the floor everywhere except the five floating-nav labels, which the nav spec pins at 11 pt (Inter Semi Bold, 66x13 boxes). That is the single documented exception, and `tools/figma-global-home.js` enforces it.
- **Staged margin migration.** Home now sits on a 24 pt margin (cards 24..366), matching the bell target that already ended at 366. Library, Study, Progress and Profile still use the older 28 pt margin (cards 28..362); each is uniform within its own screen today and moves to 24 in its own pass, so no screen is left half-migrated. Before/after evidence for this pass lives in `deliverables/prototype/redesign-proof/`.
- **Home plan toggles are row-level only.** Each tick flips that row between its pending and done layers through the `Prototype · Plan` booleans, but the "1 of 3 done" counter and the 4 pt bar are still static text and a fixed rect: completing a second item does not move them. Wiring the counter would need three counter variants and bar widths bound to the same booleans, which is a separate pass.
- The success animation and Reduce Motion fallback are specified but not built.
- `DARK_147`'s download glyph (19x19 at 342,70) is the only export affordance on the "Moderation log" screen and carries no reaction: the file has no export destination for it, so export is not demonstrable in the prototype. The element under the log is the footnote "Append-only - nothing here can be rewritten", not an action (§5, 14 Nov 2026); `tools/figma-moderation-note.js` re-checks that it stays a readable footnote on both themes.
- Navigation buttons, back buttons, Log in, Use a different email, Skip for now, role-card selection, clear/apply code and all seven summary edit rows are wired. Year selection is wired through four state frames; `85:123` gives each of the five course chips its own Selected/Unselected state layers and boolean, while Year 2–4 retain `B2 / Course Chip` instances; Add course opens an empty sheet, swaps to a focused BUS204 sheet on field tap, then sets the `BUS204 added` / `BUS204 selected` / `Add course visible` variables and closes back to the launching screen. The four study methods and three study goals use independent per-card state layers; the weekly control uses three full states with reciprocal pill and slider fill/thumb swaps. Show password remains a static design state; the consent checkbox is now an interactive `B2 / Checkbox` instance and was removed from this list on 14 Nov 2026. Figma cannot accept typed text, so the invite code swaps between applied and cleared frames and the Add course field swaps between empty and focused frames.

