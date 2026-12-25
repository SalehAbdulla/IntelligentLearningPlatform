//
//  TutorDashboardView.swift
//  StudyForge
//
//  J01 + J02, `99_Home_Dashboard_Tutor_{M2}` and `100_Tutor_Course_List_{M2}`
//  (docs/03 §J, P0/P1). The cohort KPI row, the pending-review badge, the create action and
//  the tutor's courses.
//
//  WHY THE REVIEW QUEUE IS REACHED THROUGH A COURSE
//  ------------------------------------------------
//  `reviewQueue/{itemId}` carries a `courseId` and the rules scope it to a tutor's courses, so
//  the queue is inherently per-course. The dashboard's badge therefore REPORTS the total (it is
//  cohort-wide information) and the course is what you open to work the queue, rather than a
//  combined screen the data model does not describe.
//

import SwiftUI

// Accessibility: each metric card and roster row reads as one element, the decorative glyph is hidden, and
// the section list is a container of labelled rows.

struct TutorDashboardView: View {

    let container: AppContainer

    /// The app-level destinations the card shell keeps one tap away (`RoleShellView`).
    ///
    /// Empty by default, so every existing preview, test and call site renders exactly what it
    /// did before this parameter existed. `TutorShellView` is the only caller that passes any.
    private let studyTools: [StudyTool]

    /// Switch to the Profile tab (the header avatar). D35: one route to Profile — the tab.
    private let onProfile: () -> Void
    /// Switch to the Review tab (the hero "Review" button).
    private let onReview: () -> Void
    /// Switch to the Courses tab ("See all" under the recent-courses carousel).
    private let onShowAllCourses: () -> Void

    @State private var viewModel: TutorDashboardViewModel

    /// Pushed destinations as a state value, not `NavigationLink`s inside the `List`.
    ///
    /// WHY: several `NavigationLink(destination:)` controls inside one `List` (hero, header,
    /// carousel cards, the rows) made SwiftUI activate the FIRST link on its own — the dashboard
    /// opened and immediately pushed the review queue, then a course. A button that sets a
    /// `@State` and one `.navigationDestination(item:)` for the screen is the same push without
    /// that behaviour.
    @State private var destination: Destination?

    /// The "Get started" card's destination — a `StudyTool` pushed by a Button, not a
    /// `NavigationLink(value:)` (which would add the List's own chevron beside the row's).
    @State private var toolDestination: StudyTool?

    private enum Destination: Hashable {
        case editor
        case course(id: String)
    }

    init(
        container: AppContainer,
        studyTools: [StudyTool] = [],
        onProfile: @escaping () -> Void = {},
        onReview: @escaping () -> Void = {},
        onShowAllCourses: @escaping () -> Void = {}
    ) {
        self.container = container
        self.studyTools = studyTools
        self.onProfile = onProfile
        self.onReview = onReview
        self.onShowAllCourses = onShowAllCourses
        _viewModel = State(initialValue: TutorDashboardViewModel(
            uid: container.session?.id ?? "",
            store: container.courses
        ))
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if viewModel.isEmpty {
                emptyState
            } else {
                content
            }
        }
        .background(ColorTokens.surface)
        // The title lives in the content (`SFDashboardHeader`), not the navigation bar: the bar
        // stays empty so the large title and the avatar sit on the same line as everywhere else.
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
    }

    /// The gap from a section header to its content on Studio: 10 pt (the card rhythm the
    /// brief asks for). Section to section is 24 pt (`Spacing.s6`). `SFHScroll` now adds no
    /// vertical padding of its own, so these are the real, uncompensated gaps.
    private static let headerToContent: CGFloat = 10

    /// The screen's one header: greeting + first name, and the trailing avatar button.
    ///
    /// The avatar is a plain `Button` (setting `destination = .profile`) rather than a
    /// `NavigationLink`: inside this screen's `List` a link made the list add its own disclosure
    /// chevron after the avatar and pull the avatar toward the title — the stray ">" that was
    /// showing at the trailing edge.
    private var header: some View {
        SFDashboardHeader(
            title: "\(Greeting.phrase(for: Calendar.current.component(.hour, from: .now))) \(firstName)",
            trailing: {
                // F14-b: the tutor's Studio header gets the same bell the student Home carries, so
                // a tutor can reach the Notifications hub (inbox · preferences · scheduled) from
                // the shell rather than nowhere. The 44 pt target and the shared unread badge are
                // the same component the student bell uses.
                // F14-b (revised 25 Dec 2026): the bell opens the inbox directly — the hub's
                // other two rows (preferences, scheduled reminders) now live on Profile.
                SFNotificationBell(
                    destination: AnyView(NotificationsInboxView(container: container)),
                    badge: container.notificationBadge
                )
            },
            avatar: (name: container.session?.displayName ?? "", action: onProfile)
        )
    }

    /// The greeting name: the display name's first word after any leading honorific, so
    /// "Dr Ali Hassan" greets "Hello, Ali" (see `DisplayName`).
    private var firstName: String {
        DisplayName.greetingName(from: container.session?.displayName ?? "")
    }

    // MARK: Content

    /// The dashboard body is a **`List`**, and that is a constraint, not a style.
    ///
    /// J02 asks for an "archive swipe action" on the course cards, and SwiftUI only honours
    /// `.swipeActions` on rows inside a `List`. The alternative is `swipeActionsContainer()`,
    /// an **iOS 27** API, which this file used behind `#available(iOS 27.0, *)`. That guard is
    /// right for *runtime* availability and wrong for *compile* time: the symbol does not exist
    /// in the iOS 26 SDK, so the project stopped building on the stable Xcode a marker would
    /// use, to gain one gesture. `60dbfe0` removed the call, but left `.swipeActions` behind,
    /// where a `ScrollView` ignores it silently, so the archive looked implemented and did
    /// nothing.
    ///
    /// A `List` with `.swipeActions` has worked since **iOS 15**, so this needs no preview SDK.
    /// The cost is that every block is now a row and has to say what the old `VStack` gave it
    /// for free, see `dashboardRow`.
    @ViewBuilder
    private var content: some View {
        courseList
    }

    /// The whole dashboard as rows of ONE `List`, so that the course rows can carry J02's swipe.
    ///
    /// Order, top to bottom: header → hero → stat tiles → "Your courses" carousel → the course
    /// rows (with the archive swipe) → "Study tools" chips → the DEBUG Development disclosure.
    private var courseList: some View {
        List {
            dashboardRow(gapAbove: Spacing.s3) { header }

            dashboardRow(gapAbove: Spacing.s6) { hero }

            if !viewModel.isLoading, !viewModel.isEmpty {
                dashboardRow(gapAbove: Spacing.s6) { statTiles }
            }

            if !viewModel.courses.isEmpty {
                dashboardRow(gapAbove: Spacing.s6) { coursesSectionHeader }
                // `SFHScroll` no longer adds a hidden 4 pt, so the gap is exactly what the
                // row says: 10 pt header to content.
                dashboardRow(gapAbove: Self.headerToContent) { coursesCarousel }
            }

            // The full course list (with the archive swipe) lives in the Courses tab now; Studio
            // keeps only the recent-courses carousel above and a "See all" that switches tabs.

            // The study destinations, as one grouped card. The chip row that used to sit above
            // it was the same three destinations a second time — removed. Titled "Get started"
            // with no courses (next steps) and "Study tools" when there are courses (the same
            // rows, no longer a "getting started" claim).
            if !studyTools.isEmpty {
                // Exactly the 24 pt section-to-section gap (`Spacing.s6`); `SFHScroll` above
                // adds nothing of its own any more.
                dashboardRow(gapAbove: Spacing.s6) { studyToolsCard }
            }

            #if DEBUG
            dashboardRow(gapAbove: Spacing.s6) { developmentCard }
            #endif
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        // Bottom clearance: the List already clears the home indicator (safe area); on top of it
        // the shell's floating-bar clearance (bar + centre lift + gutter, published as
        // `floatingBarClearance`), never less than 24 pt. Without the environment value a List's
        // own content margin would win over the shell's and the last row — the Study tools card,
        // or the expanded Development card — would sit under the bar.
        .contentMargins(.bottom, max(Spacing.s6, floatingBarClearance), for: .scrollContent)
        // The status-bar fade, same as the student Home: content scrolls under the clock.
        .sfTopScrollEdge()
        // One destination for the screen: the buttons above set `destination` and the editor /
        // course detail are pushed inside Studio's own stack. Review and Profile are TAB
        // switches (D35) — the hero's Review calls `onReview`, the avatar calls `onProfile`.
        .navigationDestination(item: $destination) { destination in
            switch destination {
            case .editor:
                CourseEditorView(container: container, course: nil)
            case .course(let id):
                CourseDetailView(container: container, courseId: id)
            }
        }
        // The "Get started" rows' destination — the same screen the shell's
        // `navigationDestination(for: StudyTool.self)` shows for a chip.
        .navigationDestination(item: $toolDestination) { tool in
            StudyToolDestinationView(tool: tool, container: container)
        }
    }

    /// One dashboard block, as a `List` row.
    ///
    /// A `List` row arrives with chrome the old `ScrollView` never drew, a separator, a row
    /// background, the list's own insets, and with no vertical rhythm between rows at all.
    /// This puts the design back. `gapAbove` is the `VStack(spacing:)` the blocks used to sit in,
    /// and the two frames reproduce the old centring: the content column is capped at
    /// `Layout.maxContentWidth` and then centred inside the full width of the row.
    private func dashboardRow<Content: View>(
        gapAbove: CGFloat,
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .padding(.horizontal, Layout.screenMargin)
            .padding(.top, gapAbove)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
            .listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }


    // MARK: Hero

    /// One hero per screen, in three states:
    ///   · no courses            → "Create your first course" with the accent CTA
    ///   · courses + pending     → "N items need your review" with a Review action
    ///   · courses, all reviewed → a compact "All reviewed" state with Create as secondary
    @ViewBuilder
    private var hero: some View {
        if viewModel.courses.isEmpty {
            heroCard {
                // Icon and title on one row, body below, then the CTA — the "it is an action"
                // reading of an empty state, not a centred illustration. 12 pt between the title
                // row and the body (was 8; +4).
                VStack(alignment: .leading, spacing: Spacing.s3) {
                    HStack(spacing: Spacing.s3) {
                        Image(systemName: "rectangle.stack.badge.plus")
                            .font(.sfTitleM)
                            .foregroundStyle(ColorTokens.primary)
                            .accessibilityHidden(true)
                        Text(L10n.tutorHeroNoCoursesTitle.string)
                            .font(.sfBodyEmph)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text(viewModel.noCoursesBody)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button {
                    destination = .editor
                } label: {
                    SFPrimaryCTA(title: viewModel.createCourseTitle)
                }
                .buttonStyle(.sfPress)
                .accessibilityLabel(viewModel.createCourseTitle)
            }
        } else if viewModel.pendingReviewCount > 0 {
            heroCard {
                heroHeadline(
                    systemImage: "checkmark.seal",
                    tint: ColorTokens.primary,
                    title: L10n.tutorHeroReviewsTitle.string(viewModel.pendingReviewCount),
                    body: L10n.tutorHeroReviewsBody.string
                )
                Button {
                    // D35: the Review tab (cohort-wide) is the queue now; the per-course
                    // ReviewQueueView stays reachable from CourseDetailView.
                    onReview()
                } label: {
                    SFPrimaryCTA(title: L10n.tutorHeroReviewAction.string)
                }
                .buttonStyle(.sfPress)
                .accessibilityLabel(L10n.tutorHeroReviewAction.string)
            }
        } else {
            heroCard {
                heroHeadline(
                    systemImage: "checkmark.seal.fill",
                    tint: ColorTokens.success,
                    title: L10n.tutorHeroAllReviewedTitle.string,
                    body: L10n.tutorHeroAllReviewedBody.string
                )
                Button {
                    destination = .editor
                } label: {
                    SFSecondaryButton(title: viewModel.createCourseTitle)
                }
                .buttonStyle(.sfPress)
            }
        }
    }

    private func heroHeadline(systemImage: String, tint: Color, title: String, body: String) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            Image(systemName: systemImage)
                .font(.sfTitleM)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            // 8 pt between title and body (was 4; +4) — same gap as the no-courses hero.
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(body)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// The one card treatment shared by the three hero states.
    private func heroCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s5)
        .background(Gradients.heroBrand, in: .rect(cornerRadius: Radius.xl, style: .continuous))
        .sfHairline(radius: Radius.xl)
        .shadow(
            color: .black.opacity(Elevation.hero.opacity),
            radius: Elevation.hero.radius,
            y: Elevation.hero.y
        )
    }

    // MARK: Stat tiles

    /// Three equal-height tiles: Courses, Students, Pending reviews. One column at AX sizes so
    /// the numbers stay readable rather than squeezing into three slivers.
    private var statTiles: some View {
        let columns = dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.flexible(), spacing: Spacing.s3)]
            : [GridItem(.flexible(), spacing: Spacing.s3),
               GridItem(.flexible(), spacing: Spacing.s3),
               GridItem(.flexible(), spacing: Spacing.s3)]

        // Three identical tiles — glyph, number, one-line label — so the numbers share one
        // baseline. Courses counts ACTIVE courses only (archived are on the Courses tab);
        // Students is the cohort snapshot's figure; the third is "To review".
        return LazyVGrid(columns: columns, spacing: Spacing.s3) {
            SFTile(value: "\(viewModel.activeCourses.count)", label: L10n.tutorKpiCourses.string,
                   systemImage: "rectangle.stack",
                   singleLineLabel: true)
            SFTile(value: "\(viewModel.cohort.students)", label: viewModel.studentsLabel,
                   systemImage: "person.2",
                   singleLineLabel: true)
            SFTile(value: "\(viewModel.pendingReviewCount)", label: L10n.tutorKpiToReview.string,
                   systemImage: "checkmark.seal",
                   tint: viewModel.pendingReviewCount > 0 ? ColorTokens.warningText : nil,
                   singleLineLabel: true)
        }
    }

    // MARK: Your courses (carousel)

    /// "Recent courses" — max five cards; "See all" switches to the Courses tab (D35).
    private var coursesSectionHeader: some View {
        SFSectionHeader(title: L10n.tutorRecentCoursesHeading.string) {
            Button(action: onShowAllCourses) {
                Text(L10n.homeSeeAll.string)
                    .font(.sfFootnote.weight(.semibold))
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget)
            }
            .buttonStyle(.sfPress)
            .accessibilityLabel(L10n.homeSeeAll.string)
        }
    }

    /// The five most recent courses (the order `courses(tutorUid:)` returns — most recently
    /// updated first); the full list lives in the Courses tab.
    private var recentCourses: [Course] { Array(viewModel.courses.prefix(5)) }

    private var coursesCarousel: some View {
        SFHScroll {
            ForEach(recentCourses) { course in
                Button {
                    destination = .course(id: course.id)
                } label: {
                    courseCarouselCard(course)
                }
                .buttonStyle(.sfPress)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(course.name)
                .accessibilityValue("\(viewModel.enrolmentLabel(course)), \(viewModel.materialLabel(course))")
            }
        }
        // The peeking card bleeds to the screen edge (the page itself does not scroll sideways).
        .scrollClipDisabled()
    }

    /// A ~260 × 120 glanceable course card: title (2 lines max), student count, material count
    /// and a small status line. The next card peeks ~24 pt at the trailing edge.
    ///
    /// The blue dot that sat in the corner had no meaning (it just repeated the cover colour) —
    /// removed. A caption-size status says the one thing the card is about: "Archived" for an
    /// archived course; active cards carry no chip, because "Open" is the default.
    private func courseCarouselCard(_ course: Course) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text(course.name)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            Text("\(viewModel.enrolmentLabel(course)) · \(viewModel.materialLabel(course))")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .lineLimit(1)

            if course.isArchived {
                Text(viewModel.archivedBadge)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .lineLimit(1)
            }
        }
        .padding(Spacing.s3)
        .frame(width: 260, height: 120, alignment: .topLeading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .sfHairline(radius: Radius.l)
    }

    // MARK: Study tools (one grouped card)

    /// The Library / Study / Progress destinations as ONE grouped card of rows — the chip row
    /// that used to sit above it repeated the same three destinations and is gone. The section
    /// title is "Get Started" with no courses (these are the next steps) and "Study Tools" once
    /// the tutor has courses (the same rows, no longer a getting-started claim).
    private var studyToolsCard: some View {
        VStack(alignment: .leading, spacing: Self.headerToContent) {
            SFSectionHeader(title: viewModel.courses.isEmpty
                            ? L10n.tutorGetStartedHeading.string
                            : L10n.tutorStudyToolsHeading.string)

            SFGroupedCard {
                ForEach(Array(studyTools.enumerated()), id: \.element) { index, tool in
                    // The 16 pt leading inset hairline, same as the Profile Teaching card
                    // (`SFDetailGroupDivider`) rather than the 56 pt icon-row divider.
                    if index > 0 { SFDetailGroupDivider() }
                    // A Button, not a NavigationLink(value:): inside a List a link row gets the
                    // system's own disclosure chevron on top of the row's own, so the row showed
                    // two ">"s. The Button sets `toolDestination` and one destination below
                    // pushes the same `StudyToolDestinationView` the shell's link would.
                    Button {
                        toolDestination = tool
                    } label: {
                        SFGroupedRowLabel(title: tool.title, systemImage: tool.systemImage,
                                          subtitle: subtitle(for: tool))
                    }
                    .buttonStyle(.sfPress)
                }
            }
        }
    }

    /// The one-line secondary line under each study destination. Only the three tools that
    /// exist; a tool without copy shows just its title.
    private func subtitle(for tool: StudyTool) -> String? {
        switch tool {
        case .library: L10n.tutorToolLibrarySubtitle.string
        case .study: L10n.tutorToolStudySubtitle.string
        case .progress: L10n.tutorToolProgressSubtitle.string
        }
    }

    #if DEBUG
    /// The collapsed developer disclosure (profile picker + demo-data status), mirroring Home's.
    private var developmentCard: some View {
        SFDevelopmentCard(container: container)
    }
    #endif

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// The floating bar's reserved bottom height, set by `TutorShellView`. Zero in previews.
    @Environment(\.floatingBarClearance) private var floatingBarClearance

    /// The no-courses state is the same designed screen as any other: the header, the hero
    /// ("Create your first course") and the study tools — not a paragraph.
    private var emptyState: some View {
        courseList
    }
}

// MARK: - Previews

/// A tutor container seeded from a staff fixture profile — the same builder the offline demo
/// uses, so the previews and `-demoStaffProfile` can never diverge.
@MainActor
private func tutorPreviewContainer(_ profile: DemoStaffProfile) -> AppContainer {
    AppContainer.demoOfflineStaff(profile)
}

/// A tutor container whose session's display name is overridden — for the honorific and
/// one-word greeting previews.
@MainActor
private func tutorPreviewContainer(named displayName: String) -> AppContainer {
    let session = UserSession(id: "uid_demo_tutor", displayName: displayName, role: .tutor,
                              plan: .free, groupIds: [], email: "ali.hassan@polytechnic.bh",
                              isEmailVerified: true)
    let set = DemoStaffFixtures.set(for: .tutorBusy)
    return AppContainer.previewing(
        session: session,
        courses: InMemoryCourseStore(courses: set.courses, enrollments: set.enrollments,
                                     reviewItems: set.reviewItems)
    )
}

#Preview("Tutor: honorific name (Dr Ali Hassan → Hello, Ali)") {
    NavigationStack {
        TutorDashboardView(container: tutorPreviewContainer(named: "Dr Ali Hassan"),
                           studyTools: RoleShell.tutorTabs.studyTools)
    }
}

#Preview("Tutor: one-word name (Ali → Hello, Ali)") {
    NavigationStack {
        TutorDashboardView(container: tutorPreviewContainer(named: "Ali"),
                           studyTools: RoleShell.tutorTabs.studyTools)
    }
}

#Preview("Tutor: no courses") {
    NavigationStack {
        TutorDashboardView(container: tutorPreviewContainer(.tutorEmpty),
                           studyTools: RoleShell.tutorTabs.studyTools)
    }
}

#Preview("Tutor: busy") {
    NavigationStack {
        TutorDashboardView(container: tutorPreviewContainer(.tutorBusy),
                           studyTools: RoleShell.tutorTabs.studyTools)
    }
}

#Preview("Tutor: edge cases") {
    NavigationStack {
        TutorDashboardView(container: tutorPreviewContainer(.tutorEdge),
                           studyTools: RoleShell.tutorTabs.studyTools)
    }
}

#Preview("Tutor: AX3") {
    NavigationStack {
        TutorDashboardView(container: tutorPreviewContainer(.tutorBusy),
                           studyTools: RoleShell.tutorTabs.studyTools)
    }
    .dynamicTypeSize(.accessibility3)
}

#Preview("Tutor: iPhone SE") {
    NavigationStack {
        TutorDashboardView(container: tutorPreviewContainer(.tutorBusy),
                           studyTools: RoleShell.tutorTabs.studyTools)
    }
    .previewDevice("iPhone SE (3rd generation)")
}
