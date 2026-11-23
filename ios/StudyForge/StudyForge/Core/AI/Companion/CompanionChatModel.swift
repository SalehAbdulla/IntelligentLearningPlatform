import Foundation

@MainActor
@Observable
final class CompanionChatModel {

    static let draftMaxCharacters = 500

    private(set) var thread: CoachThread
    private(set) var isThinking = false
    private(set) var rerenderingId: String? = nil
    private(set) var error: AppError? = nil
    private(set) var ratedIds: Set<String> = []
    private(set) var savedIds: Set<String> = []
    private(set) var latestAnswerId: String? = nil
    private(set) var droppedCount = 0
    var draft = ""
    var level: AnswerLevel = .standard

    let engine: CompanionEngine
    private let store: any CoachStore
    private let notes: any CompanionNoteStore

    init(thread: CoachThread, engine: CompanionEngine, store: any CoachStore, notes: any CompanionNoteStore) {
        self.thread = thread
        self.engine = engine
        self.store = store
        self.notes = notes
    }

    var messages: [CoachMessage] { thread.messages }
    var title: String { thread.title.isEmpty ? CompanionCopy.homeTitle : thread.title }
    var isGrounded: Bool { thread.latestAnswer?.isGrounded ?? false }
    var canSend: Bool { !isThinking && !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var needsFallbackChoice: Bool { engine.needsFallbackChoice }

    func limitDraft() {
        if draft.count > Self.draftMaxCharacters { draft = String(draft.prefix(Self.draftMaxCharacters)) }
    }

    func question(before message: CoachMessage) -> String? {
        guard let index = thread.messages.firstIndex(where: { $0.id == message.id }) else { return nil }
        return thread.messages[..<index].last { $0.role == .student }?.text
    }

    func send(_ text: String? = nil) async {
        let question = (text ?? draft).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isThinking else { return }
        draft = ""
        error = nil
        isThinking = true
        defer { isThinking = false }

        thread.append(CoachMessage(role: .student, text: question, level: level, isGrounded: true))
        let reply = await answer(question, level: level)
        thread.append(reply)
        latestAnswerId = reply.id
        await persist()
    }

    func rerender(_ message: CoachMessage, at newLevel: AnswerLevel) async {
        guard message.role == .coach, let question = question(before: message), rerenderingId == nil else { return }
        level = newLevel
        rerenderingId = message.id
        defer { rerenderingId = nil }

        let reply = await answer(question, level: newLevel)
        if let index = thread.messages.firstIndex(where: { $0.id == message.id }) {
            thread.messages[index] = reply
            latestAnswerId = reply.id
            await persist()
        }
    }

    func rateHelpful(_ message: CoachMessage) async {
        await submitRating(message, rating: 5, reasons: [], comment: nil)
    }

    func submitRating(_ message: CoachMessage, rating: Int, reasons: [FeedbackReason], comment: String?) async {
        let trimmed = comment?.trimmingCharacters(in: .whitespacesAndNewlines)
        let feedback = AnswerFeedback(
            threadId: thread.id,
            messageId: message.id,
            rating: rating,
            reasons: reasons,
            comment: trimmed?.isEmpty == true ? nil : trimmed
        )
        do {
            try await store.record(feedback)
            ratedIds.insert(message.id)
        } catch {
            self.error = AppError.from(error)
        }
    }

    func saveNote(_ message: CoachMessage) async {
        guard message.role == .coach, message.isGrounded, !savedIds.contains(message.id) else { return }
        let note = CompanionNote(
            question: question(before: message) ?? thread.title,
            answer: message.text,
            citations: message.citations,
            level: message.level
        )
        do {
            try await notes.save(note)
            savedIds.insert(message.id)
        } catch {
            self.error = AppError.from(error)
        }
    }

    func choose(_ choice: CompanionEngineChoice) {
        engine.choose(choice)
    }

    private func answer(_ question: String, level: AnswerLevel) async -> CoachMessage {
        do {
            let result = try await engine.ask(question, scope: thread.scope, level: level)
            droppedCount = result.droppedSentences
            guard result.isGrounded else {
                return CoachMessage(role: .coach, text: CompanionCopy.noSource, level: level, engineTier: result.engineTier, isGrounded: false)
            }
            return CoachMessage(
                role: .coach,
                text: result.text,
                level: level,
                citations: result.citations,
                engineTier: result.isOffline ? CompanionCopy.offlineTier : result.engineTier,
                isGrounded: true
            )
        } catch {
            self.error = AppError.from(error)
            return CoachMessage(role: .coach, text: CompanionCopy.answerFailed, level: level, isGrounded: false)
        }
    }

    private func persist() async {
        do {
            try await store.upsert(thread)
        } catch {
            self.error = AppError.from(error)
        }
    }
}
