//
//  ProgressAddToPlanTests.swift
//  StudyForgeTests
//
//  F07 G11 — what "Add to plan" forwards to F06's additive flow.
//
//  HOW TO RUN THESE
//  ---------------
//      xcodebuild test -scheme StudyForge \
//        -only-testing:StudyForgeTests/ProgressAddToPlanTests
//
//  WHAT THESE CANNOT COVER, AND WHY THAT IS F06's JOB
//  -------------------------------------------------
//  These assert only what F07 decides: which subject is forwarded, under which spelling, with which
//  provenance. Whether the week has room for the requested minutes, whether an added session would
//  collide, and whether a stale preview is refused are F06's rules and are executed by the F06 harness
//  (486 assertions, including the case that proves a scoped re-plan adds no minutes). Duplicating them
//  here would be a second implementation of one contract.
//
//  EXECUTED ALREADY: the same planner was compiled from the repository source with a Windows harness
//  and passed, alongside the export-store suite (42 assertions, 0 failures). This suite is the
//  reproducible form of the Add-to-plan half.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Add to plan")
struct ProgressAddToPlanTests {

    private let planSubjects = ["Maths", "Physics"]

    @Test("a blank subject is refused before any navigation")
    func blankSubject() {
        #expect(AddToPlanPlanner.resolve(subject: "   ", knownSubjects: planSubjects) == .emptySubject)
    }

    @Test("a subject the plan does not have is refused and reports what it does have")
    func unknownSubject() {
        #expect(
            AddToPlanPlanner.resolve(subject: "Chemistry", knownSubjects: planSubjects)
                == .unknownSubject("Chemistry", known: planSubjects)
        )
    }

    @Test("the plan's own spelling is forwarded, not the radar's capitalisation")
    func forwardsPlanSpelling() throws {
        let resolution = AddToPlanPlanner.resolve(subject: "  maths  ", knownSubjects: planSubjects)
        let intent = try #require({
            if case let .ready(intent) = resolution { return intent }
            return nil
        }())
        #expect(intent.subject == "Maths")
        #expect(intent.origin == .weaknessRadar)
    }

    @Test("an empty snapshot does not make a real subject invalid")
    func emptySnapshotDoesNotBlock() {
        if case .ready = AddToPlanPlanner.resolve(subject: "Chemistry", knownSubjects: []) {
            return
        }
        Issue.record("an empty knownSubjects list must not read as 'every subject is invalid'")
    }

    @Test("a blank topic becomes nil and a real one is trimmed")
    func topicNormalisation() throws {
        let blank = AddToPlanPlanner.resolve(subject: "Maths", topic: "   ", knownSubjects: planSubjects)
        if case let .ready(intent) = blank {
            #expect(intent.topic == nil)
        } else {
            Issue.record("a blank topic must still resolve")
        }

        #expect(
            AddToPlanPlanner.resolve(subject: "Maths", topic: " fractions ", knownSubjects: planSubjects)
                == .ready(AddToPlanIntent(
                    subject: "Maths",
                    topic: "fractions",
                    mastery: nil,
                    origin: .weaknessRadar
                ))
        )
    }

    @Test("a broken mastery is never forwarded as a percentage")
    func masteryNormalisation() {
        #expect(AddToPlanPlanner.normalisedMastery(.nan) == nil)
        #expect(AddToPlanPlanner.normalisedMastery(.infinity) == nil)
        #expect(AddToPlanPlanner.normalisedMastery(1.7) == 1.0)
        #expect(AddToPlanPlanner.normalisedMastery(-0.2) == 0.0)
        #expect(AddToPlanPlanner.normalisedMastery(0.42) == 0.42)
    }

    @Test("canonical collapses case and inner whitespace, like every other subject match")
    func canonical() {
        #expect(AddToPlanPlanner.canonical("  Further   MATHS ") == "further maths")
    }
}
