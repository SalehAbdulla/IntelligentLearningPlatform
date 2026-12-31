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

    /// F14-g — the message, clamped to `messageLimit` characters (a tweet-style counter). The
    /// setter trims the overflow, so the field can never hold more than the limit no matter how
    /// the text arrived (typing, paste, dictation).
    var message: String = "" {
        didSet {
            if message.count > Self.messageLimit {
                message = String(message.prefix(Self.messageLimit))
            }
        }
    }

    /// The maximum length of a notification message — 300 characters, shown as a live counter.
    static let messageLimit = 300

    /// Characters left (decrements as you type, never negative).
    var messageRemaining: Int { max(0, Self.messageLimit - message.count) }

    /// "287/300" — the live counter beside the message field.
    var messageCounter: String { "\(message.count)/\(Self.messageLimit)" }

    /// F14-g — the search text for the "a specific user" picker. Empty = every roster user. When
    /// the roster is long, typing a name or email narrows the user options (see `userOptions`).
    var userQuery = ""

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

    /// The users the sender may address, narrowed by `userQuery` (case-insensitive, on the
    /// display name or the email). Empty query = every roster user. One place, so the picker and
    /// the tests agree.
    ///
    /// WHY THE QUERY IS SPLIT INTO TOKENS
    /// ----------------------------------
    /// A sender types what they remember — a first name, part of an address, `student@`. Matching
    /// the whole string verbatim meant `student@` found nothing when the address was
    /// `student1@studyforge.test` (the `1` sits between), so the list looked dead. Every
    /// alphanumeric token of the query must now appear somewhere in the name or the email
    /// (`student@` → token `student` → matches `student1@…`), and it re-filters on every keystroke
    /// because `userQuery` is bound straight to the field.
    var userOptions: [StaffAudience] {
        let needle = userQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let tokens = needle
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
            .filter { !$0.isEmpty }
        return roster
            .filter { user in
                guard StaffAudience.user(uid: user.id, name: user.displayName, email: user.email).isAllowed(for: senderRole) else {
                    return false
                }
                guard !tokens.isEmpty else { return true }
                let haystack = (user.displayName + " " + user.email).lowercased()
                return tokens.allSatisfy { haystack.contains($0) }
            }
            .map { StaffAudience.user(uid: $0.id, name: $0.displayName, email: $0.email) }
    }

    /// F14-g — how many user rows the picker draws at once. A roster can be 10,000 accounts, and
    /// drawing all of them under the search field would make the screen unusable; it shows
    /// `userPageSize` and a "Show more" grows it by the same step. Narrowing by typing is the way
    /// to get to anyone at scale.
    static let userPageSize = 8

    /// How many user rows the picker is currently showing (grows via `showMoreUsers`).
    private(set) var userPageLimit = userPageSize

    /// The user rows the picker actually draws: the first `userPageLimit` matches (one page).
    var visibleUserOptions: [StaffAudience] { Array(userOptions.prefix(userPageLimit)) }

    /// How many users match the current search (may be far more than are drawn).
    var matchingUserCount: Int { userOptions.count }

    /// How many more matching users there are beyond what is drawn.
    var moreUsersCount: Int { max(0, userOptions.count - visibleUserOptions.count) }

    /// "Show more" — reveal the next page of matches.
    func showMoreUsers() { userPageLimit += Self.userPageSize }

    /// When the query changes the page resets, so typing narrows from the top instead of staying
    /// scrolled into a page the new search no longer matches.
    func setUserQuery(_ text: String) {
        userQuery = text
        userPageLimit = Self.userPageSize
    }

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
        options.append(contentsOf: userOptions)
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

    // MARK: Send confirmation

    /// The "are you sure" dialog's title — naming the audience, so the dialog is not generic.
    var confirmTitle: String {
        guard let audience = selectedAudience else { return L10n.staffConfirmTitle.string }
        return L10n.staffConfirmTitleFor.string(audience.title)
    }

    /// The dialog's body: exactly what will be sent and to whom — the recipient, the title and
    /// the message. A send is one-way (a notification lands in other people's inboxes), so the
    /// confirmation shows the whole thing before it goes.
    var confirmMessage: String {
        let to = recipientSummary ?? L10n.staffNeedAudience.string
        return L10n.staffConfirmBody.string(to, title.trimmingCharacters(in: .whitespacesAndNewlines),
                                             message.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    /// The confirm button's label ("Send") and the cancel.
    var confirmActionTitle: String { L10n.staffSendButton.string }
    var confirmCancelTitle: String { L10n.commonCancel.string }

    // MARK: Loading

    func load() async {
        error = nil
        roster = (try? await directory.users()) ?? []
        groups = (try? await groupStore.all()) ?? []
    }

    // MARK: Actions

    /// One tap on an audience row picks it; tapping the **already-picked** row again un-picks it
    /// (so a mis-tap can be undone). The identity is `StaffAudience.key`, the same the picker
    /// compares, so "was this the selected one?" is one rule.
    func toggle(_ option: StaffAudience) {
        if selectedAudience?.key == option.key {
            selectedAudience = nil
        } else {
            selectedAudience = option
        }
    }

    func send() async {
        guard let audience = selectedAudience, canSend else { return }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let announcement = StaffAnnouncement(
            audience: audience,
            title: trimmedTitle,
            message: trimmedMessage,
            target: nil,
            senderName: senderName
        )
        do {
            try await store.add(announcement)
            sentConfirmation = L10n.staffSent.string(recipientCount(for: audience), audience.title)
            title = ""
            message = ""
            selectedAudience = nil
        } catch {
            self.error = AppError.from(error).message
        }
    }

    func clearConfirmation() {
        sentConfirmation = nil
    }
}