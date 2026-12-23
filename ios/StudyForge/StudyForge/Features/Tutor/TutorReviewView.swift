//
//  TutorReviewView.swift
//  StudyForge
//
//  The tutor's **Review** tab (D35): the cohort-wide AI review queue, grouped by course.
//
//  WHY A VIEW-LEVEL AGGREGATION
//  ----------------------------
//  `CourseStore` is per-course (`reviewItems(courseId:)`) and this pass is UI-only, so the list
//  is assembled by `TutorReviewLoader` — one concurrent read per course, grouped and filtered by
//  the pure `TutorReviewAggregation`. The shell owns the loader, so the tab and the tab-bar badge
//  read the same count.
//
//  Reached from:
//    · the tab bar (this view)                    — every course, chips + low-confidence filter
//    · Studio's hero "Review"                      — switches to this tab (D35)
//    · `CourseDetailView` → "Review queue"         — the per-course `ReviewQueueView`, unchanged
//

import SwiftUI

struct TutorReviewView: View {

    let container: AppContainer
    /// Shared with the shell and the badge. Reloaded on appear (a review decision elsewhere
    /// changes it).
    let loader: TutorReviewLoader

    /// `nil` = All courses. Set by the chip row.
    @State private var courseFilter: String?
    @State private var lowConfidenceOnly = false
    /// The course whose "Approve all" is being confirmed.
    @State private var pendingBulk: TutorReviewGroup?

    private var filtered: [TutorReviewGroup] {
        TutorReviewAggregation.filter(loader.groups, courseId: courseFilter, lowConfidenceOnly: lowConfidenceOnly)
    }

    /// True while the queue has loaded and nothing is waiting at all — the one state that hides
    /// the filter chips and centres the empty state vertically.
    private var isEmptyQueue: Bool { loader.hasLoaded && loader.groups.isEmpty }

    var body: some View {
        GeometryReader { proxy in
            // The area the empty state may centre in: between the status-bar fade (top safe
            // area) and the tab bar (bottom safe-area inset — the shell hangs `SFTabBar` off a
            // `safeAreaInset(.bottom)`), NOT the full screen. `proxy.size.height` is the full
            // offer including both insets, so subtract them.
            let availableHeight = proxy.size.height - proxy.safeAreaInsets.top - proxy.safeAreaInsets.bottom

            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    if let error = loader.error {
                        SFErrorBanner(error: error, onRecover: { Task { await loader.load() } })
                    }

                    // The filter chips only make sense when there is something to filter: hidden
                    // when the queue is empty, so the empty state is the first (and only) element.
                    if !loader.groups.isEmpty {
                        filterBar
                    }

                    content
                }
                .padding(.horizontal, Layout.screenMargin)
                .padding(.top, isEmptyQueue ? 0 : Layout.rootTopInset)
                .padding(.bottom, Spacing.s6)
                .frame(maxWidth: Layout.maxContentWidth, alignment: isEmptyQueue ? .center : .leading)
                .frame(maxWidth: .infinity)
                // With an empty queue the column fills the space above the tab bar so the
                // SFEmptyState is centred there vertically, not pinned top-left and not
                // centred across the bar.
                .frame(minHeight: isEmptyQueue ? max(availableHeight, 0) : nil,
                       alignment: isEmptyQueue ? .center : .top)
            }
            .background(ColorTokens.surface)
        }
        .background(ColorTokens.surface)
        // The tab bar already names this screen ("Review") — no large title. Review has no
        // toolbar actions, so the bar is hidden and the filter chips are the first thing under
        // the fade; the name stays set for VoiceOver and a pushed screen's back button.
        .sfRootScreenTitleHidden(L10n.tabReview.string)
        .sfTopScrollEdge()
        .task { await loader.load() }
        .confirmationDialog(
            bulkConfirmTitle,
            isPresented: Binding(get: { pendingBulk != nil }, set: { if !$0 { pendingBulk = nil } }),
            titleVisibility: .visible
        ) {
            Button(L10n.tutorBulkApprove.string) {
                guard let group = pendingBulk else { return }
                pendingBulk = nil
                Task { await loader.approveAll(in: group) }
            }
            Button(L10n.commonCancel.string, role: .cancel) { pendingBulk = nil }
        } message: {
            Text(bulkConfirmMessage)
        }
    }

    /// The confirm title names the count, and says so when any of them is low confidence.
    private var bulkConfirmTitle: String {
        guard let group = pendingBulk else { return "" }
        let lowCount = group.items.filter(\.isLowConfidence).count
        if lowCount > 0 {
            return L10n.tutorReviewBulkConfirmLow.string(group.pendingCount, lowCount)
        }
        return L10n.tutorReviewBulkConfirmCount.string(group.pendingCount)
    }

    /// The confirm body names the COURSE the bulk approval applies to, then the existing hint.
    private var bulkConfirmMessage: String {
        guard let group = pendingBulk else { return "" }
        return "\(group.course.name) — \(L10n.tutorBulkApproveConfirmBody.string)"
    }

    // MARK: Filter bar

    /// ONE horizontal chip row: All, one chip per course with pending items, then a
    /// "Low confidence" TOGGLE chip (triangle icon) in the same row. Starts at offset 0, leading
    /// margin aligned to the cards above (the shared `SFHScroll`). The old full-width
    /// "Low confidence only" radio row is gone.
    private var filterBar: some View {
        SFHScroll {
            filterChip(title: L10n.tutorReviewAll.string, selected: courseFilter == nil) {
                courseFilter = nil
            }
            ForEach(loader.groups) { group in
                filterChip(title: "\(group.course.name) (\(group.pendingCount))",
                           selected: courseFilter == group.course.id) {
                    courseFilter = group.course.id
                }
            }
            lowConfidenceChip
        }
    }

    private var lowConfidenceChip: some View {
        Button {
            lowConfidenceOnly.toggle()
        } label: {
            HStack(spacing: Spacing.s1) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.sfCaption)
                    .accessibilityHidden(true)
                Text(L10n.tutorLowConfidenceBadge.string)
                    .font(.sfFootnote.weight(.semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(lowConfidenceOnly ? ColorTokens.warningText : ColorTokens.textSecondary)
            .padding(.horizontal, Spacing.s4)
            .frame(minHeight: 44)
            .background(lowConfidenceOnly ? ColorTokens.warning.opacity(0.18) : ColorTokens.surfaceVariant, in: .capsule)
            .sfHairline(radius: Radius.full)
        }
        .buttonStyle(.sfPress)
        .accessibilityLabel(L10n.tutorLowConfidenceBadge.string)
        .accessibilityAddTraits(lowConfidenceOnly ? [.isButton, .isSelected] : [.isButton])
    }

    private func filterChip(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(selected ? ColorTokens.onPrimaryContainer : ColorTokens.textSecondary)
                .lineLimit(1)
                .padding(.horizontal, Spacing.s4)
                .frame(minHeight: 44)
                .background(selected ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant, in: .capsule)
                .sfHairline(radius: Radius.full)
        }
        .buttonStyle(.sfPress)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : [.isButton])
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        if loader.isLoading && !loader.hasLoaded {
            loadingState
        } else if loader.groups.isEmpty {
            allReviewedState
        } else if filtered.isEmpty {
            filterEmptyState
        } else {
            ForEach(filtered) { group in
                section(group)
            }
        }
    }

    private var loadingState: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            ForEach(0..<3, id: \.self) { _ in
                RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                    .fill(ColorTokens.surfaceVariant)
                    .frame(height: 76)
                    .redacted(reason: .placeholder)
            }
        }
        .accessibilityHidden(true)
    }

    /// Nothing is waiting at all — the shared `SFEmptyState`, centred in the available space
    /// (the filter chips are hidden in this state: see `isEmptyQueue`).
    private var allReviewedState: some View {
        SFEmptyState(
            systemImage: "checkmark.circle.fill",
            title: L10n.tutorAllReviewedTitle.string,
            message: L10n.tutorReviewEmptyBody.string
        )
    }

    /// Items exist, but the course chip or the low-confidence toggle hid them.
    private var filterEmptyState: some View {
        SFEmptyState(
            systemImage: "line.3.horizontal.decrease.circle",
            title: L10n.tutorReviewEmptyTitle.string,
            message: L10n.tutorFilterHidItems.string
        )
    }

    /// Course name · "3 pending" · trailing "Approve all" (not "Approve all shown").
    private func section(_ group: TutorReviewGroup) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            SFSectionHeader(title: group.course.name) {
                Text(L10n.tutorReviewPendingCount.string(group.pendingCount))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)

                Button {
                    pendingBulk = group
                } label: {
                    Text(L10n.tutorReviewApproveAll.string)
                        .font(.sfFootnote.weight(.semibold))
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minHeight: Layout.minTouchTarget)
                }
                .buttonStyle(.sfPress)
                .accessibilityLabel("\(L10n.tutorReviewApproveAll.string) — \(group.course.name)")
            }

            SFGroupedCard {
                ForEach(Array(group.items.enumerated()), id: \.element.id) { index, item in
                    if index > 0 { SFGroupedDivider() }
                    NavigationLink {
                        ReviewDetailView(container: container, item: item)
                    } label: {
                        row(item)
                    }
                    .buttonStyle(.sfPress)
                }
            }
        }
    }

    /// One item: a 36 pt tinted kind square, the MATERIAL title as the title, and
    /// "Summary · 82% confidence" as the caption; a low-confidence item gets a compact
    /// triangle + "Low" chip and its percentage tinted in the warning colour. No trailing
    /// confidence column — the chevron only.
    private func row(_ item: ReviewItem) -> some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: item.kind.symbolName)
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(ColorTokens.primary)
                .frame(width: 36, height: 36)
                .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.materialTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)

                HStack(spacing: Spacing.s1) {
                    Text(kindName(item))
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                    Text("·")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                    Text(confidenceLabel(item))
                        .font(.sfCaption)
                        .foregroundStyle(item.isLowConfidence ? ColorTokens.warningText : ColorTokens.textSecondary)
                        .monospacedDigit()

                    if item.isLowConfidence {
                        HStack(spacing: 2) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 9, weight: .semibold))
                                .accessibilityHidden(true)
                            Text(L10n.tutorLowConfidenceShort.string)
                                .font(.sfCaption.weight(.semibold))
                        }
                        .foregroundStyle(ColorTokens.warningText)
                        .padding(.horizontal, Spacing.s1)
                        .padding(.vertical, 1)
                        .background(ColorTokens.warning.opacity(0.16), in: .capsule)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            }

            Spacer(minLength: Spacing.s2)

            Image(systemName: "chevron.right")
                .font(.sfCaption.weight(.semibold))
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Spacing.s4)
        .padding(.vertical, 14)
        .frame(minHeight: 52)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func confidenceLabel(_ item: ReviewItem) -> String {
        L10n.tutorConfidenceValue.string(item.confidencePercent)
    }

    private func kindName(_ item: ReviewItem) -> String {
        switch item.kind {
        case .summary: L10n.summaryTitle.string
        case .flashcards: L10n.deckTitle.string
        case .quiz: L10n.quizTitle.string
        }
    }
}

// MARK: - Previews

@MainActor
private func reviewPreview(_ profile: DemoStaffProfile) -> (AppContainer, TutorReviewLoader) {
    let container = AppContainer.demoOfflineStaff(profile)
    return (container, TutorReviewLoader(uid: "uid_demo_tutor", store: container.courses))
}

#Preview("Review: busy (two courses, one low confidence)") {
    let (container, loader) = reviewPreview(.tutorBusy)
    NavigationStack { TutorReviewView(container: container, loader: loader) }
}

#Preview("Review: nothing to review (empty)") {
    let (container, loader) = reviewPreview(.tutorEmpty)
    NavigationStack { TutorReviewView(container: container, loader: loader) }
}

#Preview("Review: edge (99+ pending)") {
    let (container, loader) = reviewPreview(.tutorEdge)
    NavigationStack { TutorReviewView(container: container, loader: loader) }
}

#Preview("Review: AX3") {
    let (container, loader) = reviewPreview(.tutorEdge)
    NavigationStack { TutorReviewView(container: container, loader: loader) }
        .dynamicTypeSize(.accessibility3)
}

#Preview("Review: iPhone SE") {
    let (container, loader) = reviewPreview(.tutorBusy)
    NavigationStack { TutorReviewView(container: container, loader: loader) }
        .previewDevice("iPhone SE (3rd generation)")
}
