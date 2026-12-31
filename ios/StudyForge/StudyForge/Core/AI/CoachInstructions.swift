//
//  CoachInstructions.swift
//  StudyForge
//
//  F15, the grounding rules every engine is given, so an answer obeys the same ones wherever it is
//  written.
//

enum CoachInstructions {

    /// The coach is grounded by construction: the only knowledge it is given is the passages.
    ///
    /// The citation line is the one that matters — the model is told to cite only ids it was
    /// handed, and `answer(_:)` then drops anything else, so an invented citation cannot survive.
    static func text(depth: String, language: OutputLanguage) -> String {
        """
        Answer the student's question using ONLY the passages provided. \
        Never introduce outside knowledge. If the passages do not answer the question, say so \
        plainly and return an empty citedChunkIds. \
        In citedChunkIds, list only the bracketed ids that were given to you. \
        If a conversation so far is included, use it only to understand what the question refers \
        to, never as a source of facts. \
        Explain at this depth: \(depth). \
        Write in \(language.rawValue).
        """
    }
}
