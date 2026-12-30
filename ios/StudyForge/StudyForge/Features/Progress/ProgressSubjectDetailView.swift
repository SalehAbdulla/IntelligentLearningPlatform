//
//  ProgressSubjectDetailView.swift
//  StudyForge
//
//  F07 G10a — one subject's slice of the plan (Figma 1142:2).
//
//  PORTED FROM `origin/feat/F07-progress-and-achievements` (4c8233ec) AND NOW REACHABLE by tapping a
//  subject row on the Plan tab, then rebuilt to the 23 December 2026 design: a percentage and
//  "4 of 10 sessions done", a bar split by session status, four labelled tiles, time studied, the
//  next and last sessions, the adherence note, and a route to the study plan.
//
//  WHAT IT SHOWS, AND WHY NOTHING ELSE
//  -----------------------------------
//  The numbers are the ones the snapshot already computes: percent, completed/total, the four status
//  counts, minutes studied, the next session, the last completed one. No new metric is derived here,
//  so the detail screen cannot disagree with the row that was tapped.
//
//  EVERY FIGURE HERE IS ADHERENCE. `SubjectProgress.percent` is sessions done / sessions planned, so
//  the screen says so in words. The mastery badges read quiz topics for exactly this reason, and the
//  note under the tiles is what stops the two being confused.
//
//  STATUS IS NEVER SHOWN BY COLOUR ALONE. The split bar carries no words, so the four tiles beneath
//  it name each bucket with its count — the bar is the picture of the four tiles, not a second,
//  wordless claim.
//
//  NO CLOCK IS READ. `nextSessionAt` and `lastCompletedAt` are computed by `ProgressCalculator` from
//  an injected `now`, so this view renders values instead of asking the device what time it is.
//
//  TUTOR REQUESTS (F07's student side of "Ask tutor" / "Book a session")
//  --------------------------------------------------------------------
//  There is no tutor backend yet. The two buttons below write to `TutorRequestStore`, which is a
//  local file, and the screen says so in the words the brief requires: a saved request is
//  "waiting for tutor", never "sent". The list is this subject's requests, newest first, and it is
//  read from the same store the sheet wrote to, so the two cannot disagree.
//

import SwiftUI

struct ProgressSubjectDetailView: View {

    let subject: SubjectProgress

    /// Held for the "Open study plan" row, which pushes the same `StudyPlanView` the dashboard's own
    /// plan card opens. The route is the dashboard's, not a second one invented here.
    let studyPlans: any StudyPlanStore

    /// Where this subject's tutor requests live.
    ///
    /// Defaulted so the dashboard's existing link needs no new wiring: with no tutor backend, the
    /// file store is the only honest destination. A test or a preview passes
    /// `InMemoryTutorRequestStore` and touches no disk.
    private let tutorRequests: any TutorRequestStore

    /// This subject's requests, newest first, as last loaded.
    @State private var loadedRequests: [TutorRequest] = []

    /// False until the first read answers. Without it the section would say "No requests yet" for
    /// the instant before the store replies — a claim the screen has not earned yet.
    @State private var hasLoadedRequests = false

    /// A load or delete failure. Local to this section: a failure to read requests must not hide
    /// the plan figures above it.
    @State private var requestError: AppError?

    /// The brief's confirmation, shown after a sheet saves. Cleared only by leaving the screen.
    @State private var savedNotice: String?

    /// Which sheet is open, or `nil` when none is.
    @State private var composeKind: TutorRequestKind?

    /// The request awaiting delete confirmation, or `nil` when nothing is being confirmed.
    @State private var requestPendingDeletion: TutorRequest?

    private let tileColumns = [GridItem(.adaptive(minimum: 140), spacing: Spacing.s3)]

    init(
        subject: SubjectProgress,
        studyPlans: any StudyPlanStore,
        tutorRequests: any TutorRequestStore = FileTutorRequestStore()
    ) {
        self.subject = subject
        self.studyPlans = studyPlans
        self.tutorRequests = tutorRequests
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s5) {
                header

                if subject.hasSessions {
                    Text(L10n.progressSubjectDoneOfTotal.string(
                        subject.completedSessions,
                        subject.totalSessions
                    ))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                    StatusSplitBar(subject: subject)

                    statusTiles

                    factsCard

                    Text(L10n.progressSubjectAdherenceNote.string)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    // Board "Progress, empty": no bar and no percentage, because there is nothing to
                    // fill and a 0% would read as "planned, not done".
                    //
                    // NO FACTS CARD EITHER. It would print "0m" studied for a subject that never had
                    // a session — a measured-looking figure for something that was never measured.
                    Text(L10n.progressNoSessions.string)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                tutorRequestsSection

                openStudyPlanRow

                Spacer(minLength: 0)
            }
            .padding(Spacing.s5)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface.ignoresSafeArea())
        .navigationTitle(subject.subject)
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadTutorRequests() }
        .sheet(item: $composeKind) { kind in
            TutorRequestComposeSheet(
                store: tutorRequests,
                subject: subject.subject,
                kind: kind,
                onSaved: {
                    savedNotice = L10n.progressTutorRequestSaved.string
                    Task { await loadTutorRequests() }
                }
            )
        }
        .confirmationDialog(
            L10n.progressTutorRequestDeleteTitle.string,
            isPresented: isConfirmingDeletion,
            titleVisibility: .visible,
            presenting: requestPendingDeletion
        ) { request in
            Button(L10n.commonDelete.string, role: .destructive) {
                Task { await deleteTutorRequest(request) }
            }
            Button(L10n.commonCancel.string, role: .cancel) {}
        } message: { _ in
            Text(L10n.progressTutorRequestDeleteBody.string)
        }
    }

    /// True while a delete is awaiting confirmation. Its setter clears the pending request, so
    /// dismissing the dialog by tapping outside it leaves no stale subject behind the next one.
    private var isConfirmingDeletion: Binding<Bool> {
        Binding(
            get: { requestPendingDeletion != nil },
            set: { isPresented in
                if !isPresented { requestPendingDeletion = nil }
            }
        )
    }

    // MARK: Header

    /// The subject's name and its percentage — or the note, never a zero it did not earn.
    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
            Text(subject.subject)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: Spacing.s2)

            if subject.hasSessions {
                Text(L10n.progressMasteryValue.string(subject.percent))
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.primary)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Status tiles

    /// Done / Skipped / Missed / Upcoming, each with its count — the legend for the split bar, and the
    /// reason the bar's colours are never read on their own.
    private var statusTiles: some View {
        LazyVGrid(columns: tileColumns, spacing: Spacing.s3) {
            tile(L10n.progressPlanDone.string, subject.doneSessions, ColorTokens.success)
            tile(L10n.progressPlanSkipped.string, subject.skippedSessions, ColorTokens.textTertiary)
            tile(L10n.progressPlanMissed.string, subject.missedSessions, ColorTokens.warning)
            tile(L10n.progressPlanUpcoming.string, subject.upcomingSessions, ColorTokens.primary)
        }
    }

    private func tile(_ label: String, _ count: Int, _ tint: Color) -> some View {
        HStack(spacing: Spacing.s2) {
            Circle()
                .fill(tint)
                .frame(width: Spacing.s2, height: Spacing.s2)
                .accessibilityHidden(true)

            Text(label)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)

            Spacer(minLength: Spacing.s2)

            Text(count.formatted())
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .combine)
    }

    // MARK: Facts

    /// Time studied and the two session dates. A date row is omitted rather than printed empty when
    /// the plan holds no such session.
    private var factsCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            row(
                label: L10n.progressSubjectTimeStudied.string,
                value: StudyDuration.text(fromMinutes: subject.minutesStudied)
            )

            if let next = subject.nextSessionAt {
                row(label: L10n.progressSubjectNextSession.string, value: dateText(next))
            }

            if let last = subject.lastCompletedAt {
                row(label: L10n.progressSubjectLastCompleted.string, value: dateText(last))
            }
        }
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    private func row(label: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
            Text(label)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textSecondary)

            Spacer(minLength: Spacing.s2)

            Text(value)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Tutor requests

    /// The student's own requests for this subject: the two ways to raise one, the confirmation
    /// after a save, and the list. No status here claims delivery — see `TutorRequest`.
    private var tutorRequestsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s2) {
                Image(systemName: "bubble.left.and.text.bubble.right")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)

                Text(L10n.progressTutorRequestsHeading.string)
                    .font(.sfTitleS)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            if let savedNotice {
                Label(savedNotice, systemImage: "checkmark.circle.fill")
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
            }

            if let requestError {
                SFErrorBanner(error: requestError, onRecover: { Task { await loadTutorRequests() } })
            }

            Button { composeKind = .question } label: {
                actionRowLabel(L10n.progressTutorAsk.string, systemImage: "questionmark.bubble")
            }
            .buttonStyle(.plain)

            Button { composeKind = .session } label: {
                actionRowLabel(L10n.progressTutorBookSession.string, systemImage: "calendar.badge.plus")
            }
            .buttonStyle(.plain)

            if hasLoadedRequests {
                if loadedRequests.isEmpty {
                    Text(L10n.progressTutorRequestsEmpty.string)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(spacing: Spacing.s2) {
                        ForEach(loadedRequests) { request in
                            tutorRequestRow(request)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One of the two ways to raise a request. The glyph and the chevron are decorative; the
    /// whole row is the 44 pt target.
    private func actionRowLabel(_ title: String, systemImage: String) -> some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: systemImage)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)

            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: Spacing.s2)

            Image(systemName: "chevron.forward")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .contentShape(Rectangle())
    }

    /// One saved request. The text block is a single accessible statement (kind, status, words,
    /// dates); the delete button is a separate stop, so a VoiceOver user can remove it without
    /// activating the row.
    private func tutorRequestRow(_ request: TutorRequest) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                    Text(kindName(request.kind))
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)

                    Spacer(minLength: Spacing.s2)

                    // The status, in WORDS. There is no backend, so this is the only true thing
                    // that can be said about a request that was written and nothing else.
                    Text(L10n.progressTutorRequestWaiting.string)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                }

                if !request.trimmedMessage.isEmpty {
                    Text(request.trimmedMessage)
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let preferred = request.preferredDate {
                    Text(L10n.progressTutorRequestPreferred.string(dateText(preferred)))
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(L10n.progressTutorRequestCreated.string(dateText(request.createdAt)))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)

            Button {
                requestPendingDeletion = request
            } label: {
                Image(systemName: "trash")
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.error)
                    .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.progressTutorRequestDelete.string)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
    }

    private func kindName(_ kind: TutorRequestKind) -> String {
        switch kind {
        case .question: L10n.progressTutorRequestKindQuestion.string
        case .session: L10n.progressTutorRequestKindSession.string
        }
    }

    // MARK: Tutor requests — storage

    /// Loads this subject's requests. A failure is shown in this section rather than thrown away,
    /// because a list that silently stays empty would read as "nothing saved".
    private func loadTutorRequests() async {
        do {
            loadedRequests = try await tutorRequests.requests(for: subject.subject)
            requestError = nil
            hasLoadedRequests = true
        } catch {
            requestError = AppError.from(error)
        }
    }

    /// Deletes after confirmation and re-reads, so the list is what the store holds rather than a
    /// guess about what a successful delete did.
    private func deleteTutorRequest(_ request: TutorRequest) async {
        do {
            try await tutorRequests.delete(id: request.id)
            requestError = nil
            await loadTutorRequests()
        } catch {
            requestError = AppError.from(error)
        }
    }

    /// The dashboard's own route to the plan, so the student can act on what this screen states.
    private var openStudyPlanRow: some View {
        NavigationLink {
            StudyPlanView(store: studyPlans)
        } label: {
            HStack(spacing: Spacing.s2) {
                Text(L10n.progressOpenStudyPlan.string)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)

                Spacer(minLength: Spacing.s2)

                Image(systemName: "chevron.forward")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// A session date, in the reader's own locale and calendar.
    ///
    /// Locale-aware on purpose: this is a date shown to a student, not a byte-stable field of an
    /// exported document, so it uses the system formatter rather than `ProgressExportBuilder.day`.
    private func dateText(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }
}

// MARK: - The split bar

/// One bar divided into the plan's four session statuses, in proportion, on one track.
///
/// Private to F07 on purpose — it is ONE screen's graphic, not a design-system component, exactly
/// like the plan card's `PlanRing`. It carries no words, which is why the four tiles under it must
/// stay: the bar is the picture of those four labelled counts, never the only statement of them.
private struct StatusSplitBar: View {

    let subject: SubjectProgress

    /// Never zero: the caller only draws this for a subject with sessions.
    private var total: Double { Double(max(1, subject.totalSessions)) }

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                segment(subject.doneSessions, ColorTokens.success, in: proxy.size.width)
                segment(subject.skippedSessions, ColorTokens.textTertiary, in: proxy.size.width)
                segment(subject.missedSessions, ColorTokens.warning, in: proxy.size.width)
                segment(subject.upcomingSessions, ColorTokens.primary, in: proxy.size.width)
            }
            .clipShape(Capsule())
        }
        .frame(height: Spacing.s3)
        .accessibilityHidden(true)
    }

    /// A width in proportion to the count. The four counts sum to `totalSessions`, so the four
    /// widths sum to the track — a bucket with no sessions takes no room, and the bar is never
    /// stretched to fill a gap the plan does not have.
    private func segment(_ count: Int, _ tint: Color, in width: CGFloat) -> some View {
        Rectangle()
            .fill(tint)
            .frame(width: width * CGFloat(Double(count) / total))
    }
}

