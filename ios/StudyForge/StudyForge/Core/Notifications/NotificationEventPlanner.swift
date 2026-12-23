//
//  NotificationEventPlanner.swift
//  StudyForge
//
//  F14-a — turns what the student actually has (a quiz waiting, a streak, a group session)
//  into the inbox notifications the four `NotificationKind`s describe.
//
//  WHY THIS IS A PURE FUNCTION, LIKE THE REMINDER PLANNER
//  -----------------------------------------------------
//  "Which events should the inbox show right now?" is a question with a right answer, and it
//  should not need a store, a clock or a screen to ask. `NotificationReminderPlanner` already
//  proved that shape for study reminders; this is the same idea for the OTHER kinds. Every
//  case has a stable id derived from the thing it is about, so a re-sync replaces rather than
//  duplicates (the same idempotence the reminder planner relies on).
//
//  WHAT IS AND IS NOT AN EVENT
//  ---------------------------
//  Only facts the app already knows without a server are turned into events:
//
//    · quizDue        a quiz the student generated and has not attempted yet
//    · achievement    a 7-day multiple of their study streak
//    · groupActivity  a study group with a session starting in the next 24 hours
//
//  Deliberately NOT here: a tutor's review decision and any server push. Both need a backend
//  function that this build does not have (see docs/21 §3's "what done does not include");
//  inventing a local stand-in for them would be a notification that lies.
//

import Foundation

/// Builds the event notifications the student's own content implies, honouring their choices.
enum NotificationEventPlanner {

    /// How soon a group session needs to be to earn a notification.
    static let groupSessionWindow: TimeInterval = 24 * 60 * 60

    /// A streak this long (a 7-day multiple) is worth an achievement notice.
    static let achievementStreakStep = 7

    /// The events the student's state implies right now.
    ///
    /// - Parameters:
    ///   - quizzes: the student's quizzes; an unattempted one is a "due" event.
    ///   - groups: the student's study groups; a session inside `groupSessionWindow` is activity.
    ///   - streakDays: the current streak (from `ProgressCalculator`), for the achievement event.
    ///   - preferences: what the student has agreed to be told about.
    ///   - now: injected so a test can stand at a fixed moment.
    static func events(
        quizzes: [Quiz],
        groups: [StudyGroup],
        streakDays: Int,
        preferences: NotificationPreferences,
        now: Date = .now
    ) -> [StudyNotification] {
        var result: [StudyNotification] = []

        // 1. A quiz you have not taken yet — "quiz due".
        if preferences.quizDue {
            for quiz in quizzes where quiz.latestAttempt == nil {
                result.append(StudyNotification(
                    id: "quizdue-\(quiz.id)",
                    kind: .quizDue,
                    title: quiz.title,
                    body: L10n.notificationQuizDueBody.string,
                    target: .quiz,
                    createdAt: max(quiz.createdAt, now.addingTimeInterval(-1))
                ))
            }
        }

        // 2. A group session inside the next 24 hours — "group activity".
        if preferences.groupActivity {
            for group in groups {
                guard let next = group.nextSessionAt,
                      next > now, next <= now.addingTimeInterval(groupSessionWindow) else { continue }
                result.append(StudyNotification(
                    id: "groupactivity-\(group.id)",
                    kind: .groupActivity,
                    title: group.name,
                    body: L10n.notificationGroupActivityBody.string,
                    target: .group,
                    createdAt: max(group.updatedAt, now.addingTimeInterval(-1))
                ))
            }
        }

        // 3. A 7-day streak milestone — "achievement". Not muteable (see NotificationKind).
        if streakDays > 0, streakDays % achievementStreakStep == 0 {
            result.append(StudyNotification(
                id: "achievement-streak-\(streakDays)",
                kind: .achievement,
                title: L10n.notificationAchievementTitle.string,
                body: L10n.notificationAchievementBody.string(streakDays),
                target: .progress,
                createdAt: now
            ))
        }

        return result
    }
}
