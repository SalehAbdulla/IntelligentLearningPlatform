//
//  ClozeText.swift
//  StudyForge
//

import Foundation

struct ClozeText: Equatable, Sendable {

    static let blank = "_____"

    let before: String
    let after: String

    init?(prompt: String) {
        let pattern = #"_{2,}|\[\s*(?:\.{3}|…|blank)\s*\]|\(\s*(?:\.{3}|…|blank)\s*\)"#
        guard let range = prompt.range(of: pattern, options: [.regularExpression, .caseInsensitive]) else {
            return nil
        }
        before = String(prompt[..<range.lowerBound])
        after = String(prompt[range.upperBound...])
    }

    func filled(with answer: String) -> String {
        before + answer + after
    }
}
