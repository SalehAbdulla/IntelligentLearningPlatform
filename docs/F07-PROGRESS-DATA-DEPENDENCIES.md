# F07 Progress: data needed from other features

> **Status:** handover note, 15 Dec 2026, written against `origin/develop` `aca22b59`. Nothing here is built or approved.
> **Owner:** M3 Tasbeeh (F07) · **Readers:** M4 Shahad (F09), M5 Fatema (F17), M2 Mohammed (F03).

## Purpose

Progress (`Core/Progress/`, `Features/Progress/`) derives every number from artefacts already on the device — decks and
their SM-2 state, quiz attempts, completed plan sessions, imports — through `ProgressCalculator`. Three rows the design
needs cannot be derived, because no feature keeps the record they would read; so they say **"Not available"** and wait
for data rather than for Progress. This note names those three records, what already exists, and what is missing.

## Shahad (F09) — per-student contribution events

**Proposal:** [`research/testing/F07-F13-contribution-and-rewards-proposal.md`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/blob/docs/F07-F13-contribution-rewards-proposal/research/testing/F07-F13-contribution-and-rewards-proposal.md)
— on branch `docs/F07-F13-contribution-rewards-proposal`, **not on `develop`**, status *Proposed - not built*. It
defines the points table (quiz +10, quiz ≥ 70 % +5, flashcard session +5, approved summary +20, a rating of 4★ or more
+5, daily cap 50 with the overflow lost), rating rules R1–R6 with the quorum
`N = min(max(3, ceil(0.30 × otherMembers)), otherMembers)`, and `ratingQuorumFraction = 0.30` as the one named constant.

**Exists:** `Core/Groups/StudyGroup.swift` — `StudyGroup` (members, messages, resources, `nextSessionAt`) and
`GroupMember` (`id`, `name`, `isOwner`, `isOnline`) — and `GroupStore` (`all`, `group(id:)`, `add`, `delete`,
`group(withInviteCode:)`), which rewrites a whole group. There is **no points, rating or contribution type** anywhere
in `ios/StudyForge`.

**Missing:** the event record — proposed `ContributionEvent` with proposed fields `kind`, `points`, `date`, `groupId`,
`memberId`; a read-only seam, proposed `ContributionEventStore.events(groupId:)`; and a stable account id on
`GroupMember`, because today's `id` is a local UUID and the duplicate guard matches by the display name
(`contains(memberNamed:)`), so "per student" currently means "per display name". The progress card that would read this
is designed in proposal §1 and is **not built** — nothing in `Features/Progress/` renders it.

## Fatema (F17) — a log of active recall sessions

**Exists:** `Core/Recall/RecallQueue.swift` (`RecallQueue`, `RecallQueueItem`, `RecallQueueBuilder.build`) and
`RecallSettings.swift` (`RecallSettings` ceilings, `RecallLearning` steps). The builder is pure: it assembles a queue,
returns it, and nothing remembers the sitting. There is **no store protocol in `Core/Recall/`**, `Features/Recall/` does
not exist, and the only trace of a review is the card's SM-2 state (`reps`, `interval`, `dueAt`) — so how many cards came
back and how long the sitting took **cannot be reconstructed** from the app.

**Missing:** one record per sitting — proposed `RecallSession` (proposed fields `date`, `cardsReviewed`, `minutes`)
and a read seam, proposed `RecallSessionStore.sessions()`, so Progress reads a protocol, not F17's internals.

## Mohammed (F03) — a log of summaries created and opened

**Exists:** `Core/Summaries/Summary.swift` carries `createdAt` and `materialId` beside its title, body and provenance;
`SummaryStore` offers `all`, `add`, `delete(id:)`, `summary(id:)`. **"Created" is real today; "opened" is not** — no
`openedAt`, `lastOpenedAt`, `viewedAt` or `viewCount` exists anywhere in the app (searched, not assumed).

**Missing:** the opened half. One append-only log serves both numbers — proposed `SummaryEvent` with proposed fields
`kind` (`created` | `opened`), `date`, `summaryId` — read through a proposed `SummaryEventStore.events()`. An
`openedAt` on `Summary` would answer "opened once", never "opened this week", which is the number Progress needs.

## Tasbeeh (F07) — what Progress adds when each store exists

One field, one calculator function, one view model value, one L10n key and tests **per source**; each field optional, so
an absent store reads "Not available" rather than `0` — the `P02-B3` anti-rule that `topicMastery` already follows.

| From | Snapshot field | Calculator function | View model value | L10n key | Tests |
|---|---|---|---|---|---|
| F09 | `contributionPoints` (proposed) | `contributionStatistics(_:)` (proposed) | `contributionPointsLabel` (proposed) | `progress.contributionPoints` (proposed) | extend `ProgressCalculatorTests` |
| F17 | `recallCardsReviewed` (proposed) | `recallStatistics(_:)` (proposed) | `recallCardsLabel` (proposed) | `progress.recallCardsReviewed` (proposed) | new `ProgressRecallTests` (proposed) |
| F03 | `summariesOpened` (proposed) | `summaryStatistics(_:)` (proposed) | `summariesOpenedLabel` (proposed) | `progress.summariesOpened` (proposed) | new `ProgressSummariesTests` (proposed) |

Each key is added twice — a `case` in `Core/Localisation/L10n.swift` and a line in `Localizable.strings` — with
`python3 tools/check-strings.py` still passing. Tests follow the existing suites and count only what the stores return.

## How to hand it over

- Define the protocol **in your own module**: read-only, `Sendable`, `async throws`, returning plain values — the same
  shape as `SummaryStore` and `GroupStore`. You supply the log; Progress supplies the reader.
- **No Progress code is needed from you.** F07 injects it in `AppContainer`, fakes it in its tests, never writes into your
  store; `AppContainer.swift` and `Localizable.strings` are **SHARED** in `tools/check-lane.sh` (rebase first, 1–2 lines).
- Contracts: `docs/21-CROSS-FEATURE-CONTRACTS.md` (`C-04`, `C-05`, `C-06`) — the recall streak stays a separate counter.

## Not in scope

Server-side enforcement — the daily cap, the rating quorum, reward codes W1–W4 (single use, 30-day expiry, no combining)
— and the Firestore rules behind them. Each needs **Blaze + Cloud Functions** and is a recorded dependency in proposal
§6 D2, not work in this note. Also out: the nightly aggregation job, realtime presence, and any number F07 would infer.
