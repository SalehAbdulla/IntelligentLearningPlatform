//
//  SFDevelopmentCard.swift
//  StudyForge
//
//  DEBUG only — the collapsed "Development" disclosure the dashboards (and eventually Home) share:
//  Firebase source line, the design-system / AI-spike links, the demo-profile picker, a
//  "Demo data active · N items" indicator and a Clear button.
//
//  It is the same content as Home's private `developmentCard`; extracting it means the Tutor and
//  Admin dashboards get the picker without copying it, and the developer strings stay in one place
//  (they are deliberately not localised — they never ship to a user).
//

#if DEBUG
import SwiftUI

struct SFDevelopmentCard: View {
    let container: AppContainer

    /// Optional: when set, the card draws a "Switch account" row inside it (the demo account
    /// switcher sheet). Profile passes this so the developer switcher lives in the Development
    /// card like the other debug tools, instead of a separate row on the screen. DEBUG only by
    /// the card's own `#if DEBUG` — nothing ships.
    var onSwitchAccount: (() -> Void)? = nil

    @State private var isExpanded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Preview-only: open the card expanded so a preview can show its content. Never set by the
    /// app (collapsed by default).
    init(container: AppContainer, previewExpanded: Bool = false, onSwitchAccount: (() -> Void)? = nil) {
        self.container = container
        self.onSwitchAccount = onSwitchAccount
        _isExpanded = State(initialValue: previewExpanded)
    }

    /// The UserDefaults key the staff-profile picker writes and the app's container closure reads
    /// at launch (DEBUG only) — see `StudyForgeApp`.
    static let staffProfileKey = "debug.staffDemoProfile"
    static let staffDefaults = UserDefaults.standard

    private var staffStatusLine: String {
        if let raw = Self.staffDefaults.string(forKey: Self.staffProfileKey),
           let profile = DemoStaffProfile(rawValue: raw) {
            return "Staff demo: \(profile.title)"
        }
        return "Staff demo: none (live container)"
    }

    var body: some View {
        // One grouped card: the header row and (when expanded) the content share the card's edge
        // and the same full content width as the header above it — no inner indentation, no
        // narrower inner card. A `Button` header rather than a `DisclosureGroup`, whose expanded
        // content is inset relative to its label.
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(Motion.respecting(Motion.snappy, reduceMotion: reduceMotion)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: Spacing.s2) {
                    Text("Development")
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textSecondary)
                    Spacer(minLength: Spacing.s2)
                    Image(systemName: "chevron.right")
                        .font(.sfCaption.weight(.semibold))
                        .foregroundStyle(ColorTokens.textTertiary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Spacing.s4)
                .padding(.vertical, Spacing.s3)
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.sfPress)
            .accessibilityLabel("Development")
            .accessibilityValue(isExpanded ? "expanded" : "collapsed")
            .accessibilityAddTraits(.isButton)

            if isExpanded {
                SFGroupedDivider()

                VStack(alignment: .leading, spacing: Spacing.s3) {
                    // Answers "which Firebase am I actually talking to?" without a debugger.
                Text("\(container.firebaseSource.displayName) · \(container.environment.displayName)")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)

                NavigationLink("Design system gallery") { DesignSystemGallery() }
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget)

                NavigationLink("AI spike") { AISpikeView() }
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget)

                if let onSwitchAccount {
                    Button("Switch account", action: onSwitchAccount)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                        .accessibilityLabel("Switch account, developer tool")
                }

                Divider()

                Text(container.demo.isActive
                     ? "Demo data active · \(container.demo.activeCount) items"
                     : "No demo data")
                    .font(.sfFootnote)
                    .foregroundStyle(container.demo.isActive ? ColorTokens.success : ColorTokens.textSecondary)

                Text(container.demo.statusLine)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)

                // On a real Firebase project the seeded documents are refused by the rules, so the
                // buttons can only say "unavailable". The profiles are still one command away: the
                // offline hatch swaps the whole container for in-memory fixtures.
                if container.firebaseSource == .realProject {
                    Text("To see a profile on this device, relaunch with:\nxcrun simctl launch booted com.studyforge.app -demoProfile busy")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .textSelection(.enabled)
                }

                HStack(spacing: Spacing.s2) {
                    ForEach(DemoProfile.allCases) { profile in
                        Button(profile.title) {
                            Task { await container.demo.seed(profile, in: container) }
                        }
                        .font(.sfCaption)
                        .buttonStyle(.bordered)
                        .tint(container.demo.activeProfile == profile
                              ? ColorTokens.primary : ColorTokens.textSecondary)
                        .frame(minHeight: Layout.minTouchTarget)
                    }
                }

                Button("Clear demo data", role: .destructive) {
                    Task { await container.demo.clear(in: container) }
                }
                .font(.sfCaption)
                .frame(minHeight: Layout.minTouchTarget)

                // Staff demo profiles: the tutor/admin dashboards are offline containers (a real
                // project's rules refuse the seeded documents), so the picker stores the choice
                // and the next launch reads it — the app cannot rebuild its container in place.
                Divider()

                Text(staffStatusLine)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: Spacing.s2)],
                          alignment: .leading, spacing: Spacing.s2) {
                    ForEach(DemoStaffProfile.allCases) { profile in
                        Button(profile.title) {
                            Self.staffDefaults.set(profile.rawValue, forKey: Self.staffProfileKey)
                            // Trying to apply: the next launch builds this profile's container.
                            Task { @MainActor in
                                NotificationCenter.default.post(name: .studyForgeDemoDataChanged, object: nil)
                            }
                        }
                        .font(.sfCaption)
                        .buttonStyle(.bordered)
                        .frame(minHeight: Layout.minTouchTarget)
                    }
                }

                Text("Profile changes apply on next launch.")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)

                if Self.staffDefaults.string(forKey: Self.staffProfileKey) != nil {
                    Button("Use live container (clear staff demo)", role: .destructive) {
                        Self.staffDefaults.removeObject(forKey: Self.staffProfileKey)
                    }
                    .font(.sfCaption)
                    .frame(minHeight: Layout.minTouchTarget)
                }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.s4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .sfHairline(radius: Radius.l)
        .sfElevation(.card)
    }
}

#Preview("Development: collapsed") {
    NavigationStack {
        ScrollView {
            SFDevelopmentCard(container: .previewing())
                .padding(.horizontal, Layout.screenMargin)
                .padding(.top, Spacing.s3)
        }
        .background(ColorTokens.surface)
    }
    .preferredColorScheme(.dark)
}

#Preview("Development: expanded") {
    NavigationStack {
        ScrollView {
            SFDevelopmentCard(container: .previewing(), previewExpanded: true)
                .padding(.horizontal, Layout.screenMargin)
                .padding(.top, Spacing.s3)
                .padding(.bottom, Spacing.s6)
        }
        .background(ColorTokens.surface)
    }
    .preferredColorScheme(.dark)
}
#endif
