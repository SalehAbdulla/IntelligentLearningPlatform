//
//  GroupCopy.swift
//  StudyForge
//
//  F09's feature-local copy table.
//
//  WHY THIS EXISTS
//  ---------------
//  `Core/Localisation/L10n.swift` and `Resources/*/Localizable.strings` belong to M1's lane. The
//  restyle adds one word the shared catalogue has no key for — a quiz's question count, shown under a
//  quiz's title in the host's start-quiz picker — so it lives here, read from the feature's own
//  `Groups.strings`. This is the same arrangement `FolderCopy` (F08), `SummaryCopy` (F03) and
//  `BookmarkCopy` (F10) already use, and M1 can fold it into `L10n` later.
//

import Foundation

/// F09's feature-local copy, resolved from the `Groups` table in the main bundle.
enum GroupCopy {

    static func text(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Groups")
    }

    /// "12 questions" — the question count beside a quiz in the host's start-quiz picker.
    static func questionCount(_ count: Int) -> String {
        String(format: text("group.quiz.questions"), count)
    }

    // MARK: Board restyle (F09)

    /// "Exam countdown" — the board's exam card overline (the view uppercases it).
    static var examCountdownLabel: String { text("group.examCountdown") }

    /// "No exam date yet" — the exam card's line when no date is set.
    static var noExamDate: String { text("group.noExamDate") }

    /// "Set date" — the exam card's action when no date is set.
    static var setDate: String { text("group.setDate") }

    /// "Edit exam date" — the pencil button's accessibility label.
    static var editExam: String { text("group.editExam") }

    /// "Exam or subject name" — the exam sheet's field label.
    ///
    /// Separate from `examCountdownLabel` on purpose: the sheet's TITLE names the feature, the field's
    /// label names the thing being typed. They were one borrowed key, which is why the field used to ask
    /// "When are your exams?" of a name.
    static var examNameLabel: String { text("group.examNameLabel") }

    /// "e.g. Database revision" — the exam sheet's field placeholder.
    static var examNamePlaceholder: String { text("group.examNamePlaceholder") }

    /// "1 of 3 done" — the study plan's progress line.
    static func planProgress(done: Int, total: Int) -> String {
        String(format: text("group.plan.progress"), done, total)
    }

    /// "Add task" — the planner's add button.
    static var addTask: String { text("group.addTask") }

    /// "Pin new" — the pinned-resources header action.
    static var pinNew: String { text("group.pinNew") }

    /// "Pinned by Sara Ali" — a pinned resource's one-line subtitle.
    static func pinnedBy(_ name: String) -> String {
        String(format: text("group.pinnedBy"), name)
    }

    /// "Unread messages" — the chat button's unread dot.
    static var unreadMessages: String { text("group.unreadMessages") }

    // MARK: Group options, delete and leave

    /// "Group options" — the board's menu button.
    static var options: String { text("group.options") }

    /// "Delete group" — the owner's menu action.
    static var deleteGroup: String { text("group.deleteGroup") }

    /// "Delete this group?" — the confirmation's title.
    static var deleteConfirmTitle: String { text("group.deleteConfirmTitle") }

    /// The confirmation's body: what a delete takes with it.
    static var deleteConfirmBody: String { text("group.deleteConfirmBody") }

    /// "Leave group" — a member's menu action.
    static var leaveGroup: String { text("group.leaveGroup") }

    /// "Leave this group?" — the confirmation's title.
    static var leaveConfirmTitle: String { text("group.leaveConfirmTitle") }

    /// The confirmation's body: what leaving does and does not do.
    static var leaveConfirmBody: String { text("group.leaveConfirmBody") }

    /// The notice an owner gets instead of leaving.
    static var leaveBlockedTitle: String { text("group.leaveBlockedTitle") }

    /// Why the owner cannot leave.
    static var leaveBlockedBody: String { text("group.leaveBlockedBody") }

    /// "Remove from group" — the remove control on a shared item.
    static var unshare: String { text("group.unshare") }

    // MARK: Appearance (owner)

    /// "Edit group" — the owner's menu item, and the sheet's title.
    static var editGroup: String { text("group.editGroup") }

    /// "Icon" — the icon grid's heading.
    static var iconHeading: String { text("group.iconHeading") }

    /// "Colour" — the swatch row's heading.
    static var colourHeading: String { text("group.colourHeading") }

    /// The name of a palette colour, for a swatch's accessibility label.
    static func colorLabel(_ name: String) -> String { text("group.color.\(name)") }

    /// The name of a choosable icon, for its accessibility label.
    static func iconLabel(_ key: String) -> String { text("group.icon.\(key)") }

    // MARK: A group deleted under a member's feet

    /// "Group deleted" — the title of the notice a member gets when the owner deletes the group.
    static var groupDeletedTitle: String { text("group.deletedTitle") }

    /// "This group was deleted by its owner" — why their board was popped back to the list.
    static var groupDeletedMessage: String { text("group.deletedMessage") }

    // MARK: Streak

    /// "3-day streak" — the board header's streak chip. `%1$d` carries the day count, so "1-day
    /// streak" is the singular form without a second key.
    static func streakDays(_ days: Int) -> String {
        String(format: text("group.streak.days"), days)
    }

    /// "Chat today to start a streak" — the chip's hint when the streak is zero.
    static var streakNone: String { text("group.streak.none") }

    // MARK: Plan limits

    /// "Private groups used: 1 of 3" — the group list's accounting line.
    static func groupsUsed(ownedCount: Int, limit: Int) -> String {
        String(format: text("group.groupsUsed"), ownedCount, limit)
    }

    /// "5 of 7 members" — the board header, while the owner's ceiling is known.
    static func membersOfLimit(_ count: Int, limit: Int) -> String {
        String(format: text("group.membersOfLimit"), count, limit)
    }

    /// Why a new group was refused: this plan's ceiling, reached.
    static func groupsLimit(limit: Int, plan: String) -> String {
        String(format: text("group.limitCreate"), plan, limit)
    }

    /// Why a join was refused: the group is full on the OWNER's plan.
    static func membersLimit(limit: Int, plan: String) -> String {
        String(format: text("group.limitJoin"), limit, plan)
    }

    /// "+2" — the members stack's overflow badge.
    static func moreMembers(_ count: Int) -> String {
        String(format: text("group.members.more"), count)
    }

    // MARK: Exam countdown phrases

    /// "Today" — the exam is today.
    static var countdownToday: String { text("group.countdown.today") }

    /// "1 day" — one whole calendar day ahead.
    static var countdownOneDay: String { text("group.countdown.day") }

    /// "3 days" — `days` whole calendar days ahead.
    static func countdownDays(_ days: Int) -> String {
        String(format: text("group.countdown.days"), days)
    }

    /// "1 day ago" — one whole calendar day past.
    static var countdownOneDayAgo: String { text("group.countdown.dayAgo") }

    /// "3 days ago" — `days` whole calendar days past.
    static func countdownDaysAgo(_ days: Int) -> String {
        String(format: text("group.countdown.daysAgo"), days)
    }
}
