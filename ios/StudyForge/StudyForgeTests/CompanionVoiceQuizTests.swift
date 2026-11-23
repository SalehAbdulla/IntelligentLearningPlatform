import Foundation
import Testing
@testable import StudyForge

@Suite("Study companion voice quiz (F15)")
@MainActor
struct CompanionVoiceQuizTests {

    @Test("The voice quiz speaks, marks answers and understands commands")
    func voiceQuiz() async {
        let question = QuizQuestion(
            id: "q1",
            stem: "What restores balance in an AVL tree?",
            options: ["Rotations", "Hashing", "Sorting", "Merging"],
            correctOptionIndex: 0,
            explanation: "",
            topic: "Balancing",
            provenance: AIProvenance(materialId: "trees", pageNumbers: [12], confidence: .high)
        )
        let second = QuizQuestion(id: "q2", stem: "Which search uses a queue?", options: ["BFS"], correctOptionIndex: 0, explanation: "", topic: "Graphs",
                                  provenance: AIProvenance(materialId: "graphs", pageNumbers: [], confidence: .high))
        var spoken: [String] = []
        let model = CompanionVoiceQuizModel(
            quizzes: InMemoryQuizStore(seededWith: [Quiz(title: "Q", questionType: .mixed, questions: [question, second])]),
            speak: { spoken.append($0) }
        )

        await model.load()
        #expect(model.items.count == 2)
        model.start()
        #expect(spoken.last == question.stem)

        model.handle(VoiceCommand.parse("repeat"))
        #expect(spoken.last == question.stem)

        model.transcript = "rotations"
        model.submit()
        #expect(model.phase == .feedback(.full))
        #expect(spoken.last == CompanionCopy.voiceCorrect)

        model.handle(VoiceCommand.parse("Next."))
        #expect(model.current?.id == "q2")
        model.handle(.answer("DFS"))
        #expect(model.phase == .feedback(.zero))

        model.handle(VoiceCommand.parse("stop"))
        #expect(model.phase == .finished)
        #expect(model.score == 1)
    }
}
