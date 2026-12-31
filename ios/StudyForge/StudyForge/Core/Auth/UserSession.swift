//
//  UserSession.swift
//  StudyForge
//
//  The authenticated user's identity and capabilities.
//
//  Roles come from Firebase Auth custom claims so that authorisation is enforced
//  SERVER-SIDE in Firestore/Storage rules — the client never decides access.
//  See docs/05-DATA-MODEL-SECURITY.md §5.
//

import Foundation

/// The four StudyForge roles (docs/00-MASTER-PLAN.md §7).
///
/// Note: *Study Group Member* is deliberately **not** a role. It is a capability
/// layered on top of `student`, expressed through `groupIds` and per-folder
/// permissions — one human, one account, many contexts.
enum AppRole: String, Codable, Sendable, CaseIterable {
    case student
    case tutor
    case admin

    /// The user-facing role name, from the catalogue so it follows the app's language.
    var displayName: String {
        switch self {
        case .student: L10n.sessionRoleStudent.string
        case .tutor: L10n.sessionRoleTutor.string
        case .admin: L10n.sessionRoleAdmin.string
        }
    }

    /// The plural the audience picker uses ("Students", "Tutors", "Admins") — a role audience is
    /// a group of people, not one account, so the singular name there reads wrong.
    var pluralDisplayName: String {
        switch self {
        case .student: L10n.sessionRoleStudents.string
        case .tutor: L10n.sessionRoleTutors.string
        case .admin: L10n.sessionRoleAdmins.string
        }
    }
}

/// The user's subscription tier, mirrored from the `plan` custom claim.
/// Entitlements are written server-side by the Tap Payments webhook — never by the client.
enum SubscriptionPlan: String, Codable, Sendable, CaseIterable {
    case free
    case plus
    case pro

    /// The user-facing plan name, from the catalogue so it follows the app's language.
    var displayName: String {
        switch self {
        case .free: L10n.sessionPlanFree.string
        case .plus: L10n.sessionPlanPlus.string
        case .pro: L10n.sessionPlanPro.string
        }
    }

    /// Free cloud AI generations per day. On-device generation is unlimited and free
    /// (docs/04-TECH-ARCHITECTURE-COST.md §4).
    var monthlyAIGenerationLimit: Int {
        switch self {
        case .free: 15
        case .plus: 100
        case .pro: .max
        }
    }
}

/// A resolved user session.
struct UserSession: Identifiable, Sendable, Equatable {
    let id: String              // Firebase Auth uid
    let displayName: String
    let role: AppRole
    let plan: SubscriptionPlan
    /// Group memberships, used to grant collaborative access.
    let groupIds: [String]

    /// The address the account was registered with.
    ///
    /// Carried on the session because A06 must SHOW it: a mistyped address is the most
    /// common reason a verification email never arrives, and it is invisible unless the
    /// screen echoes what it actually sent to. Defaults to `""` so a session built for a
    /// preview does not have to invent one.
    let email: String

    /// Whether the provider has verified the user controls their email address.
    ///
    /// Read from the ID token's standard `email_verified` claim. The **default is
    /// `false`**, matching the fail-closed rule the rest of this file follows: if the
    /// claim is missing or unparseable, the app treats the user as unverified and shows
    /// A06. That direction is safe because it is recoverable — a genuinely verified user
    /// taps "I've verified" and is let through — whereas defaulting to `true` would let an
    /// unverified account straight past the one check F01 exists to enforce.
    let isEmailVerified: Bool

    init(
        id: String,
        displayName: String,
        role: AppRole,
        plan: SubscriptionPlan,
        groupIds: [String],
        email: String = "",
        isEmailVerified: Bool = false
    ) {
        self.id = id
        self.displayName = displayName
        self.role = role
        self.plan = plan
        self.groupIds = groupIds
        self.email = email
        self.isEmailVerified = isEmailVerified
    }

    /// True when this user can reach the tutor content studio.
    var isTutor: Bool { role == .tutor || role == .admin }

    /// True when this user participates in at least one study group.
    var isStudyGroupMember: Bool { !groupIds.isEmpty }

    /// The developer's own account, and deliberately so.
    ///
    /// B05 (`15_Home_Dashboard_Student`) greets `Saleh` by name and B06 (`16_Profile_View`)
    /// heads with `Saleh Abdulla` / `202300540@student.polytechnic.bh`, so every signed-in
    /// preview and the `-seedDemo` launch use the account those frames were drawn for. A
    /// placeholder name would make a layout review about a fictional student instead of about
    /// whether the screen matches the drawing.
    static let preview = UserSession(
        id: "uid_preview",
        displayName: "Saleh Abdulla",
        role: .student,
        plan: .free,
        groupIds: ["g_1042"],
        email: "202300540@student.polytechnic.bh",
        // Verified, so previews of the signed-in screens do not all show A06.
        isEmailVerified: true
    )

    #if DEBUG
    /// The session a `-seedRole` launch fabricates, one per role.
    ///
    /// WHY THREE SESSIONS AND NOT ONE ROLE FLAG
    /// ---------------------------------------
    /// A role is not a switch on one identity: it decides which SHELL mounts
    /// (`RoleShellView`), which surfaces exist, and which claims the Firestore rules would
    /// honour. So a tutor demo has to be a tutor session, not a student session with a
    /// different tab bar. Same person throughout, because the point of a role demo is to see
    /// what changes for a user, not to pretend three people exist.
    ///
    /// DEBUG-only: this FABRICATES a session, and a shipping build must never do that.
    static func demo(role: AppRole) -> UserSession {
        switch role {
        case .student:
            Self.preview
        case .tutor:
            // The demo tutor carries an honorific, which is the case the greeting must strip
            // ("Hello, Ali", not "Hello, Dr") — see `DisplayName`.
            //
            // A STAFF email and the `.free` plan (D36): a tutor is an approved provider, not a
            // customer — the paywall and the plan chip are student-only, and the tutor's Profile no
            // longer shows a plan. `free` is what a provisioned tutor claim would carry anyway.
            UserSession(
                id: "uid_demo_tutor",
                displayName: "Dr Ali Hassan",
                role: .tutor,
                plan: .free,
                groupIds: [],
                email: "ali.hassan@polytechnic.bh",
                isEmailVerified: true
            )
        case .admin:
            UserSession(
                id: "uid_demo_admin",
                displayName: "Saleh Abdulla",
                role: .admin,
                plan: .free,
                groupIds: [],
                email: "admin@polytechnic.bh",
                isEmailVerified: true
            )
        }
    }
    #endif
}
