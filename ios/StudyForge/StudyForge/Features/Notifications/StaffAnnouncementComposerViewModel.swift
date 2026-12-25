//
//  StaffAnnouncementComposerViewModel.swift
//  StudyForge
//
//  F14-g — presentation logic for the staff composer: pick an audience (a user, a group, a role or
//  everyone), write a title and message, choose where the row taps through to, send.
//
//  WHY THE OPTIONS ARE BUILT HERE, BY SENDER ROLE
//  -----------------------------------------------
//  A tutor's remit is their groups, so their picker must not offer "Admins" or "Everyone" — and a
//  test must be able to check that without a UI. `audienceOptions` is the single place that rule
//  is applied (`StaffAudience.isAllowed(for:)` is the rule itself).
//

import Foundation

@MainActor
@Observable
final class StaffAnnouncementComposerViewModel {

    // MARK: Bound state

    var selectedAudience: StaffAudience?
    var title = ""
    var message = ""
    /// `nil` = the row opens nothing (a plain notice).
    var target: NotificationTarget?

    // MARK: Output

    private(set) var roster: [PlatformUser] = []
    private(set) var groups: [StudyGroup] = []
    private(set) var error: String?
    /// The confirmation line after a send. Cleared by `clearConfirmation`.
    private(set) var sentConfirmation: String?

    private let store: any StaffAnnouncementStore
    private let directory: any AdminDirectoryStore
    private let groupStore: any GroupStore

    /// The sender's role — decides which audiences are offered.
    let senderRole: AppRole
    /// The sender's display name, written on the announcement so the row says who it is from.
    let senderName: String

    init(
        store: any StaffAnnouncementStore,
        directory: any AdminDirectoryStore,
        groupStore: any GroupStore,
        senderRole: AppRole,
        senderName: String
    ) {
        self.store = store
        self.directory = directory
        self.groupStore = groupStore
        self.senderRole = senderRole
        self.senderName = senderName
    }

    // MARK: Derived

    /// The audiences this sender may address: role options first, then the roster (users), then
    /// the groups. Each option passed through `StaffAudience.isAllowed(for:)`.
    var audienceOptions: [StaffAudience] {
        var options: [StaffAudience] = []
        for role in AppRole.allCases {
            let audience = StaffAudience.role(role)
            if audience.isAllowed(for: senderRole) { options.append(audience) }
        }
        if StaffAudience.everyone.isAllowed(for: senderRole) {
            options.append(.everyone)
        }
        for user in roster {
            let audience = StaffAudience.user(uid: user.id, name: user.displayName)
            if audience.isAllowed(for: senderRole) { options.append(audience) }
        }
        for group in groups {
            let audience = StaffAudience.group(id: group.id, name: group.name)
            if audience.isAllowed(for: senderRole) { options.append(audience) }
        }
        return options
    }

    /// Whether both the audience and the words are there.
    var canSend: Bool {
        selectedAudience != nil
            && !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// The single line shown above the Send button explaining what is still missing.
    var stillNeeded: String? {
        if selectedAudience == nil { return L10n.staffNeedAudience.string }
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return L10n.staffNeedTitle.string
        }
        if message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return L10n.staffNeedMessage.string
        }
        return nil
    }

    /// How many accounts an audience selects, derived from the same roster the rest of the admin
    /// surfaces read (never typed by the sender).
    func recipientCount(for audience: StaffAudience) -> Int {
        switch audience {
        case .user: 1
        case .group(let id, _):
            groups.first(where: { $0.id == id })?.members.count ?? 0
        case .role(let role):
            roster.filter { $0.role == role }.count
        case .everyone:
            roster.count
        }
    }

    var selectedRecipientCount: Int {
        guard let selectedAudience else { return 0 }
        return recipientCount(for: selectedAudience)
    }

    /// "Sending to N <audience>" — the confirmation line before the send.
    var recipientSummary: String? {
        guard let selectedAudience else { return nil }
        return L10n.staffRecipients.string(selectedRecipientCount, selectedAudience.title)
    }

    // MARK: Loading

    func load() async {
        error = nil
        roster = (try? await directory.users()) ?? []
        groups = (try? await groupStore.all()) ?? []
    }

    // MARK: Actions

    func send() async {
        guard let audience = selectedAudience, canSend else { return }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let announcement = StaffAnnouncement(
            audience: audience,
            title: trimmedTitle,
            message: trimmedMessage,
            target: target,
            senderName: senderName
        )
        do {
            try await store.add(announcement)
            sentConfirmation = L10n.staffSent.string(recipientCount(for: audience), audience.title)
            title = ""
            message = ""
            selectedAudience = nil
            target = nil
        } catch {
            self.error = AppError.from(error).message
        }
    }

    func clearConfirmation() {
        sentConfirmation = nil
    }
}