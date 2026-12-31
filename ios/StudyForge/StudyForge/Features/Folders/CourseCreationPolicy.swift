//
//  CourseCreationPolicy.swift
//  StudyForge
//
//  F08 — who may create a COURSE.
//
//  A course is a `SharedFolder` with `kind == .course` (see `FolderKind`), and it is a TEACHING record:
//  whoever makes one is claiming a cohort they will share it with. So the rule is the one the app
//  already uses for every tutor surface — `AppRole.isTutor`, which is `role == .tutor || role == .admin`
//  — written out here as a pure function so the button, the view model and the tests cannot disagree
//  about it.
//
//  WHY THE ROLE IS PASSED IN, NOT LOOKED UP
//  ----------------------------------------
//  `AppRole` lives on `UserSession` in `Core/Auth/` (M1's lane). A feature-local policy must not reach
//  for the signed-in session by itself: taking the role as a parameter keeps this decision a pure
//  function — testable with no auth service, no Firebase project and no container — and keeps the
//  screen's knowledge of the session to the one line that passes it in.
//
//  AND WHY IT IS CHECKED TWICE
//  ---------------------------
//  Hiding a button is presentation, not authorisation. The view model calls this again before it writes
//  (see `FolderListViewModel.create(ownerName:)`), so a course cannot be made through the model by a
//  caller that skipped the UI.
//

import Foundation

/// The one place that decides whether a role may create a course.
enum CourseCreationPolicy {

    /// Whether `role` may create a course: a tutor, or an admin.
    ///
    /// An admin is included because `AppRole.isTutor` includes one — the same semantics
    /// `firestore.rules`' `isTutor()` uses — so the screen and the rules agree about who teaches.
    /// A student is refused, which is the whole point of the rule.
    static func canCreate(role: AppRole) -> Bool {
        role == .tutor || role == .admin
    }
}
