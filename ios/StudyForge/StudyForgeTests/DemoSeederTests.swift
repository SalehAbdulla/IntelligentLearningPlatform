//
//  DemoSeederTests.swift
//  StudyForgeTests
//
//  Pins the two properties the Developer section depends on:
//    1. seeding twice does not duplicate anything (deterministic `demo_` ids), and
//    2. clearing removes ONLY demo-marked items — a real material a student imported survives.
//

import XCTest
@testable import StudyForge

#if DEBUG
@MainActor
final class DemoSeederTests: XCTestCase {

    private func makeContainer() -> AppContainer {
        let session = UserSession(
            id: "uid_student", displayName: "Sara Ali", role: .student, plan: .free,
            groupIds: [], email: "sara@studyforge.test"
        )
        let container = AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedIn(session), latency: .zero),
            profile: MockProfileService(latency: .zero)
        )
        container.session = session
        return container
    }

    func testBusyHasAPlanWithSessionsToday() {
        let fixtures = DemoFixtures.busy(now: .now)
        let plan = try? XCTUnwrap(fixtures.plan)
        XCTAssertNotNil(plan, "The Busy profile must carry a plan")
        XCTAssertEqual(plan?.sessions.filter { Calendar.current.isDateInToday($0.scheduledAt) }.count, 3,
                       "Busy has three sessions today")
        XCTAssertEqual(fixtures.notifications.filter { !$0.isRead }.count, 2, "two unread → bell badge 2")
        XCTAssertFalse(fixtures.decks.isEmpty)
        XCTAssertFalse(fixtures.quizzes.isEmpty)
    }

    func testSeedingTwiceIsIdempotent() async throws {
        let container = makeContainer()
        let seeder = DemoSeeder(container: container)

        let first = try await seeder.seed(.busy)
        let afterFirst = try await container.materials.all().count
        let decksAfterFirst = try await container.decks.all().count

        let second = try await seeder.seed(.busy)
        let afterSecond = try await container.materials.all().count
        let decksAfterSecond = try await container.decks.all().count

        XCTAssertEqual(afterFirst, afterSecond, "Seeding twice must not duplicate materials")
        XCTAssertEqual(decksAfterFirst, decksAfterSecond, "Seeding twice must not duplicate decks")
        XCTAssertEqual(first.seeded, second.seeded)
        XCTAssertGreaterThan(afterFirst, 0)
    }

    func testClearRemovesOnlyDemoItems() async throws {
        let container = makeContainer()

        // A real material the student imported — NOT demo-marked.
        let real = Material(title: "My own notes", source: .text, text: "Real student content.")
        try await container.materials.add(real)

        let seeder = DemoSeeder(container: container)
        _ = try await seeder.seed(.busy)

        let combined = try await container.materials.all().count
        XCTAssertTrue(combined > 1)

        // Clear the demo data.
        _ = try await seeder.clear()

        // The demo items are gone…
        let afterClear = try await container.materials.all()
        XCTAssertTrue(
            afterClear.allSatisfy { !$0.id.hasPrefix("demo_") },
            "Clear must remove every demo_ material"
        )
        // …and the student's own material survived.
        let survivors = afterClear
        XCTAssertEqual(survivors.map(\.id), [real.id], "Clear must leave the student's own material intact")
    }

    func testRealProjectRefusesSeed() async throws {
        // The demo world cannot be written to a real Firebase project: its security rules deny the
        // seeded documents, so a seed there would fail half way. Refuse up front instead.
        let student = UserSession(
            id: "uid_student", displayName: "Sara Ali", role: .student, plan: .free,
            groupIds: [], email: "sara@studyforge.test"
        )
        let container = AppContainer(
            environment: .dev,
            firebaseSource: .realProject,
            auth: MockAuthService(initialState: .signedIn(student), latency: .zero),
            profile: MockProfileService(latency: .zero)
        )
        container.session = student

        let result = try await DemoSeeder(container: container).seed(.busy)
        XCTAssertEqual(result.seeded, 0)
        XCTAssertTrue(result.message.contains("unavailable"), "The reason must be stated, not silent")
    }

    func testNonStudentCannotSeed() async throws {
        let tutor = UserSession(
            id: "uid_tutor", displayName: "Mohammed", role: .tutor, plan: .free,
            groupIds: [], email: "m@studyforge.test"
        )
        let container = AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedIn(tutor), latency: .zero),
            profile: MockProfileService(latency: .zero)
        )
        container.session = tutor

        let result = try await DemoSeeder(container: container).seed(.busy)
        XCTAssertEqual(result.seeded, 0, "A tutor account must not be seeded with a student's demo world")
    }
}
#endif
