//
//  AppErrorStub.swift
//  tools/tests/f06
//
//  A two-member stand-in for the app's `AppError`, used ONLY by the Windows harness.
//
//  WHY IT IS NEEDED AT ALL
//  -----------------------
//  `StudyPlanStore` and `StudyPlanError` map failures onto `AppError`, and the real `AppError` pulls in
//  the AI, auth and profile error types — none of which belong to this feature. Stubbing the two
//  members the store actually uses lets the harness compile the REAL store protocol and the REAL
//  in-memory store, which is what makes persistence-level assertions possible on Windows at all.
//
//  Nothing in `ios/` sees this file: it lives under `tools/tests/f06` and is copied into a throwaway
//  build directory by `run.sh`.
//

import Foundation

enum AppError: Error, Equatable {
    case server(reference: String)

    static func from(_ error: any Error) -> AppError {
        if let appError = error as? AppError { return appError }
        return .server(reference: "stub")
    }
}
