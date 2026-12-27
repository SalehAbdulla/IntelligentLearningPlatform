//
//  FollowUpQuestion.swift
//  StudyForge
//
//  F15, what a follow-up question is searched with.
//
//  "Why?" and "give me an example" name no topic, so retrieval on their own words finds nothing
//  (or noise) and the coach would refuse. Such a question is searched together with the last
//  question that DID name a topic. A question with a topic of its own is searched exactly as
//  typed, so changing the subject mid-conversation never drags the old passages along.
//

import Foundation

enum FollowUpQuestion {

    /// How many earlier turns the model sees, and how much of each. Enough to resolve "it" and
    /// "that", small enough not to crowd out the passages.
    static let historyTurns = 4
    static let historyCharacters = 400

    /// The text to retrieve with.
    static func retrievalQuery(for question: String, history: [CoachMessage]) -> String {
        guard !namesTopic(question),
              let topic = history.last(where: { $0.role == .student && namesTopic($0.text) })?.text
        else { return question }

        return topic
    }

    /// The recent turns, oldest first, as the prompt carries them.
    static func promptHistory(_ history: [CoachMessage]) -> [AICoachTurn] {
        history.suffix(historyTurns).map {
            AICoachTurn(isStudent: $0.role == .student, text: String($0.text.prefix(historyCharacters)))
        }
    }

    /// Whether anything is left once the conversational words are removed.
    static func namesTopic(_ question: String) -> Bool {
        HashingEmbedder.tokens(in: question).contains { !conversationalWords.contains($0) }
    }

    private static let conversationalWords: Set<String> = [
        "about", "again", "all", "also", "an", "another", "any", "are", "as", "be", "because", "better",
        "bit", "clarify", "continue", "could", "deeper", "describe", "detail", "details", "did", "do",
        "does", "else", "elaborate", "example", "examples", "expand", "explain", "further", "get",
        "give", "go", "happens", "he", "help", "how", "if", "important", "in", "is", "it", "just",
        "know", "less", "like", "ll", "make", "matter", "mean", "means", "me", "more", "my", "no",
        "of", "ok", "okay", "on", "one", "or", "please", "re", "really", "say", "shorter", "should",
        "show", "simple", "simpler", "simply", "so", "some", "sure", "tell", "thanks", "them",
        "there", "these", "they", "thing", "those", "to", "understand", "us", "ve", "very", "want",
        "way", "we", "what", "where", "who", "why", "will", "words", "would", "yes",
    ]
}
