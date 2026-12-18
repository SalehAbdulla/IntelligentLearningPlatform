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

    @State private var isExpanded = false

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
        DisclosureGroup(isExpanded: $isExpanded) {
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
            .padding(.top, Spacing.s2)
        } label: {
            Text("Development")
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .padding(Spacing.s4)
        .sfElevation(.card)
    }
}
#endif
