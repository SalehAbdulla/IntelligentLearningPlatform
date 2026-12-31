//
//  DemoStaffFixtures+Tutor.swift
//  StudyForge
//
//  The Tutor Studio demo profiles: Busy (Dr Ali Hassan's three courses, 5 pending reviews) and
//  Edge (100+ pending to exercise the 99+ badge, a long title, an Arabic title, an archived
//  course).
//

import Foundation

#if DEBUG
extension DemoStaffFixtures {

    // MARK: Tutor · Busy

    static func tutorBusy(now: Date) -> DemoStaffFixtureSet {
        let droot = "uid_demo_tutor"
        let courses = [
            Course(id: "demo_course_it8108", name: "IT8108 Programming", code: "IT8108",
                   tutorUid: droot, enrolmentMode: .code, colourIndex: 0,
                   enrolledUids: uids("it8108", count: 48),
                   publishedMaterials: [
                       PublishedMaterial(id: "demo_pub_1", materialId: "demo_mat_0",
                                         title: "Week 1 handout",
                                         publishedAt: now.addingTimeInterval(-86_400 * 7)),
                       PublishedMaterial(id: "demo_pub_2", materialId: "demo_mat_3",
                                         title: "Week 2 handout",
                                         publishedAt: now.addingTimeInterval(-86_400 * 3)),
                   ],
                   createdAt: now.addingTimeInterval(-86_400 * 30),
                   updatedAt: now.addingTimeInterval(-3_600)),
            Course(id: "demo_course_ds", name: "Data Structures", code: "CS204",
                   tutorUid: droot, enrolmentMode: .code, colourIndex: 1,
                   enrolledUids: uids("ds", count: 31),
                   publishedMaterials: [
                       PublishedMaterial(id: "demo_pub_3", materialId: "demo_mat_1",
                                         title: "Trees: lecture notes",
                                         publishedAt: now.addingTimeInterval(-86_400 * 5)),
                   ],
                   createdAt: now.addingTimeInterval(-86_400 * 20),
                   updatedAt: now.addingTimeInterval(-7_200)),
            Course(id: "demo_course_db", name: "Databases", code: "CS310",
                   tutorUid: droot, enrolmentMode: .code, colourIndex: 2,
                   enrolledUids: uids("db", count: 22),
                   createdAt: now.addingTimeInterval(-86_400 * 10),
                   updatedAt: now.addingTimeInterval(-10_800)),
            // One archived course (D35: the Courses tab's Archived segment needs something).
            Course(id: "demo_course_arch", name: "Web Foundations", code: "WF101",
                   tutorUid: droot, enrolmentMode: .code, colourIndex: 3,
                   enrolledUids: uids("wf", count: 12), isArchived: true,
                   createdAt: now.addingTimeInterval(-86_400 * 60),
                   updatedAt: now.addingTimeInterval(-86_400 * 30)),
        ]
        var enrollments: [Enrollment] = []
        for course in courses {
            for (i, uid) in course.enrolledUids.enumerated() {
                enrollments.append(Enrollment(courseId: course.id, uid: uid,
                                              studentName: "Student \(i + 1)",
                                              studentNumber: "2023\(String(format: "%04d", i + 1))",
                                              masteryPercent: (i * 7) % 100,
                                              lastActiveAt: now.addingTimeInterval(-Double(i % 14) * 86_400)))
            }
        }
        // 5 pending across TWO courses (the archived course carries none): one low-confidence
        // (< 0.7), mixed kinds (summary / flashcards / quiz) so the Review tab's chips and the
        // low-confidence filter both hide something.
        let reviewers = [courses[0], courses[0], courses[0], courses[1], courses[1]]
        var items: [ReviewItem] = []
        for i in 0..<5 {
            let course = reviewers[i]
            items.append(ReviewItem(id: "demo_review_\(i)", courseId: course.id,
                                    materialId: "demo_mat_\(i)", materialTitle: "Week \(i + 1) handout",
                                    kind: [.summary, .flashcards, .quiz][i % 3],
                                    draft: "Draft \(i + 1) awaiting tutor approval.",
                                    sourceSnippet: "The source paragraph the draft was grounded in.",
                                    confidence: i == 1 ? 0.55 : 0.82,
                                    createdAt: now.addingTimeInterval(-Double(i + 1) * 3_600)))
        }
        // F14-g — a tutor's composer picks a recipient from this roster. It includes the demo
        // STUDENT's own uid (`uid_preview`, "Saleh Abdulla") so "a specific user → Saleh Abdulla"
        // lands on the student `-seedDemo` launches as, plus a handful of enrolled students.
        var accounts: [PlatformUser] = [
            PlatformUser(
                id: UserSession.preview.id,
                displayName: UserSession.preview.displayName,
                email: UserSession.preview.email,
                role: .student
            ),
        ]
        for i in 0..<8 {
            accounts.append(PlatformUser(
                id: "tutor_student_\(i)",
                displayName: "Student \(i + 1)",
                email: "student\(i + 1)@studyforge.test",
                role: .student
            ))
        }
        // The four seeded demo accounts too (D-accounts: student@ / tutor@ / group@ / admin@ all
        // @studyforge.test) so a sender who types the account they know, e.g. `student@`, finds
        // the seeded student in the list — `student@studyforge.test` is "Saleh Abdulla".
        for account in DemoAccounts.all {
            accounts.append(PlatformUser(
                // The demo session's own uid — a "specific user" send matches on uid OR email.
                id: DemoAccounts.sessionUid(for: account),
                displayName: account.displayName,
                email: account.email,
                role: account.role
            ))
        }
        return .init(courses: courses, enrollments: enrollments, reviewItems: items, accounts: accounts)
    }

    // MARK: Tutor · Edge

    static func tutorEdge(now: Date) -> DemoStaffFixtureSet {
        let droot = "uid_demo_tutor"
        let longTitle = String(repeating: "Advanced Topics in ", count: 3) + "Programming"
        let arabic = "مقدمة في الخوارزميات"
        let courses = [
            Course(id: "demo_course_long", name: longTitle, code: "CS999", tutorUid: droot,
                   colourIndex: 0, enrolledUids: uids("long", count: 3),
                   createdAt: now.addingTimeInterval(-86_400)),
            Course(id: "demo_course_ar", name: arabic, code: "CS100", tutorUid: droot,
                   colourIndex: 1, enrolledUids: uids("ar", count: 2),
                   createdAt: now.addingTimeInterval(-86_400)),
            Course(id: "demo_course_arch", name: "Archived Seminar", code: "CS000", tutorUid: droot,
                   colourIndex: 2, enrolledUids: [], isArchived: true,
                   createdAt: now.addingTimeInterval(-86_400)),
        ]
        let enrollments = courses.enumerated().flatMap { ci, course in
            course.enrolledUids.enumerated().map { i, uid in
                Enrollment(courseId: course.id, uid: uid, studentName: "Student \(i + 1)",
                           studentNumber: "2024\(String(format: "%04d", ci * 10 + i + 1))",
                           masteryPercent: (ci * 20 + i * 9) % 100,
                           lastActiveAt: now.addingTimeInterval(-Double(i) * 86_400))
            }
        }
        let items = (0..<104).map { i in
            ReviewItem(id: "demo_review_e_\(i)", courseId: courses[i % 2].id,
                       materialId: "demo_mat_e_\(i)", materialTitle: "Item \(i + 1)",
                       kind: [.summary, .flashcards, .quiz][i % 3],
                       draft: "Draft awaiting review.", sourceSnippet: "Source excerpt.",
                       confidence: 0.5, createdAt: now.addingTimeInterval(-Double(i) * 60))
        }
        return .init(courses: courses, enrollments: enrollments, reviewItems: items)
    }
}
#endif
