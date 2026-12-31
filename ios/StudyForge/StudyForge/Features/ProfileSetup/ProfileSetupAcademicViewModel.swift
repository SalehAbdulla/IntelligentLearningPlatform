//
//  ProfileSetupAcademicViewModel.swift
//  StudyForge
//
//  Presentation logic for B01 (`11_ProfileSetup_Academic_{M1}`, docs/03 §B, P0) — the
//  first step of the profile wizard.
//
//  WHY EVERY PROBLEM IS REPORTED AT ONCE
//  ------------------------------------
//  A wizard step that reports one missing field per tap makes the student discover the
//  form by iteration. `submit()` validates everything and returns the whole set, so the
//  four fields are corrected in one pass.
//
//  WHY IT DOES NOT NAVIGATE
//  ------------------------
//  On success this calls `onSaved` and stops. Where the student goes next is a routing
//  decision — B02/B03 follow, and B04 is the completion screen — and a screen that both
//  saves and decides its own successor is the reason navigation becomes untestable.
//  Same split as A06, which refreshes the session and lets `RootView` route.
//
//  WHY THE FORM IS THE SOURCE OF THE WRITE
//  --------------------------------------
//  The profile built here contains exactly the fields in `ProfileField` — see that file for
//  why the names live in one shared list rather than next to this screen. That is
//  not tidiness: the server's allowlist rejects the WHOLE update if it carries anything
//  else, so a field added "for later" would break saving entirely rather than be ignored.
//

import Foundation

@MainActor
@Observable
final class ProfileSetupAcademicViewModel {

    /// Which control a validation message belongs under.
    enum Field: Hashable {
        case university
        case major
        case year
        case courses

        /// The field's own name, for the "Still needed: …" sentence beside the pinned Continue.
        var shortTitle: String {
            switch self {
            case .university: L10n.profileAcademicUniversity.string
            case .major: L10n.profileAcademicMajor.string
            case .year: L10n.profileAcademicYear.string
            case .courses: L10n.profileAcademicCourses.string
            }
        }
    }

    /// B01 is step one of three: academic (B01) → learning style (B02) → study goals (B03).
    /// B04 is the completion screen, not a step. The numbering itself lives in
    /// `ProfileSetupStep`, so every step reports its position from one place.
    // MARK: Bound state

    /// `nil` means "nothing chosen yet", which is a different state from any real choice.
    /// Defaulting to the first university would make an untouched form look complete and
    /// would save a value the student never picked.
    var university: String?

    var major = ""

    var year: Int?

    /// Course ids rather than `CourseOption`s, because the id is what is stored and a
    /// reference to a catalogue entry would not survive the catalogue being replaced by
    /// the real one in F02.
    var selectedCourseIds: Set<String> = []

    // MARK: Derived state

    private(set) var isSubmitting = false
    private(set) var error: AppError?
    private(set) var fieldErrors: [Field: String] = [:]

    /// What the pickers choose from. Injected so tests can use a two-course catalogue and
    /// so C01 can supply the real one without touching this type.
    let catalogue: AcademicCatalogue

    private let profile: any ProfileService
    private let onSaved: (AcademicProfile) -> Void

    init(
        profile: any ProfileService,
        catalogue: AcademicCatalogue = SeededCourseCatalogueStore.starter,
        onSaved: @escaping (AcademicProfile) -> Void
    ) {
        self.profile = profile
        self.catalogue = catalogue
        self.onSaved = onSaved
    }

    // MARK: Live feedback

    var universityError: String? { fieldErrors[.university] }
    var majorError: String? { fieldErrors[.major] }
    var yearError: String? { fieldErrors[.year] }
    var coursesError: String? { fieldErrors[.courses] }

    /// The message a field shows *right now*: the submit-time error once a save was attempted,
    /// otherwise — while that answer is still missing — the same "Choose your university." line
    /// live. Without this a disabled Continue left the screen silent about which field was
    /// empty (the report after the review: "it doesn't tell me where I didn't write").
    var liveUniversityError: String? { universityError ?? (missingFields.contains(.university) ? L10n.profileAcademicErrorUniversity.string : nil) }
    var liveMajorError: String? { majorError ?? (missingFields.contains(.major) ? L10n.profileAcademicErrorMajor.string : nil) }
    var liveYearError: String? { yearError ?? (missingFields.contains(.year) ? L10n.profileAcademicErrorYear.string : nil) }
    var liveCoursesError: String? { coursesError ?? (missingFields.contains(.courses) ? L10n.profileAcademicErrorCourses.string : nil) }

    /// The wizard position. The numbering lives in `ProfileSetupStep`, shared with B02 —
    /// see that file for why the total is the design's 3 rather than the number of steps
    /// built so far.
    var stepLabel: String { ProfileSetupStep.academic.label }

    /// Selected courses: the catalogue's, in catalogue order, then any the student typed, in
    /// alphabetical order.
    ///
    /// Two students who picked the same courses must produce the same array, or the write
    /// is not idempotent and every read has to sort before comparing. The chips are drawn
    /// from this, so the display and the stored value agree.
    ///
    /// A typed course is NOT dropped: it is how a student anywhere gets their own course list
    /// into a product that has no institutional catalogue of its own. Its name is its id.
    var selectedCourses: [CourseOption] {
        let known = catalogue.courses.filter { selectedCourseIds.contains($0.id) }
        let custom = selectedCourseIds
            .filter { catalogue.course(for: $0) == nil }
            .sorted()
            .map { CourseOption(id: $0, name: $0) }
        return known + custom
    }

    var isSubmitEnabled: Bool { !isSubmitting }

    /// Continue stays disabled until the four required answers exist — so the student never
    /// taps a button only to be told what was missing. Distinct from `isSubmitEnabled`, which
    /// is only about a request already being in flight.
    var canContinue: Bool { missingFields.isEmpty }

    /// Which required answers are still missing, in the order they appear on screen.
    ///
    /// The disabled Continue used to hide *what* was missing — tapping it did nothing and the
    /// screen never said which field was empty. This drives a visible "Still needed: …" line
    /// above the button and a marker on each missing field, so the disabled state explains
    /// itself instead of looking broken.
    var missingFields: [Field] {
        var missing: [Field] = []
        if university?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false {
            missing.append(.university)
        }
        if major.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            missing.append(.major)
        }
        if year == nil {
            missing.append(.year)
        }
        if selectedCourseIds.isEmpty {
            missing.append(.courses)
        }
        return missing
    }

    /// "Still needed: Major or programme, Year of study" — the one sentence beside the pinned
    /// Continue saying what is left. `nil` once the form is complete.
    var missingSummary: String? {
        let names = missingFields.map(\.shortTitle)
        guard !names.isEmpty else { return nil }
        return L10n.profileAcademicStillNeeded.string(names.joined(separator: ", "))
    }

    /// The courses offered as quick-picks. Empty until the university and the programme are
    /// chosen, so the list a student sees is about THEIR programme rather than every course in
    /// the starter catalogue — the review's "suggest only after university and programme".
    var suggestedCourses: [CourseOption] {
        guard university?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false,
              !major.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
        return catalogue.courses
    }

    /// "IT8108 · <name>" — a course CODE shown with its name when both exist, rather than a
    /// bare code beside a name. An internal placeholder id (`c_101`, `cs201`) is not a code a
    /// student would recognise, so it is not printed; and `IT8108` has no title yet (docs/09
    /// Q10: offered by its code, never by an invented name) so it stays the code alone.
    func courseTitle(_ course: CourseOption) -> String {
        guard course.id != course.name, Self.looksLikeCourseCode(course.id) else {
            return course.name
        }
        return "\(course.id) · \(course.name)"
    }

    /// A course code is short, capitalised and alphanumeric (`IT8108`, `CS201`); the internal
    /// placeholder ids (`c_101`, `x_1`) have an underscore and are not printed.
    static func looksLikeCourseCode(_ id: String) -> Bool {
        !id.contains("_") && id.count >= 4 && id.count <= 12
            && id.allSatisfy { $0.isLetter || $0.isNumber }
    }

    /// Whether the student picked the "Other" row (so the free-text field shows), even before
    /// they have typed anything. Kept as state rather than derived, because "Other" tapped with
    /// an empty field and "nothing tapped yet" both have `university == nil`.
    var wantsOtherUniversity = false

    /// Whether the university answer is one the catalogue offered, rather than "Other" free
    /// text. The review asked for a two-row picker plus "Other" instead of a field that
    /// happens to have chips under it.
    var isUniversityOther: Bool {
        guard let university, !university.isEmpty else { return wantsOtherUniversity }
        return !catalogue.universities.contains(university)
    }

    /// Picks a catalogue institution, clearing the "Other" path.
    func selectUniversity(_ name: String) {
        university = name
        wantsOtherUniversity = false
        didEdit(.university)
    }

    /// Picks "Other": the free-text field appears, and a catalogue pick is cleared so the two
    /// answers cannot disagree.
    func selectOtherUniversity() {
        wantsOtherUniversity = true
        if let university, catalogue.universities.contains(university) { self.university = nil }
        didEdit(.university)
    }

    func isSelected(_ course: CourseOption) -> Bool {
        selectedCourseIds.contains(course.id)
    }

    // MARK: Actions

    /// Clears a field's error as soon as the student edits it, so the message does not
    /// outlive the mistake. Only that field — the others may still be wrong.
    func didEdit(_ field: Field) {
        guard fieldErrors[field] != nil else { return }
        fieldErrors[field] = nil
    }

    func toggle(_ course: CourseOption) {
        if selectedCourseIds.contains(course.id) {
            selectedCourseIds.remove(course.id)
        } else {
            selectedCourseIds.insert(course.id)
        }
        didEdit(.courses)
    }

    /// Adds a subject the catalogue does not know: how a student anywhere builds their own
    /// course list. The typed name IS the stored id: with no institutional catalogue to key
    /// against, the student's own words are the source of truth. A name that matches a known
    /// course selects that course instead, so a near-duplicate is not created.
    func addCustomCourse(_ raw: String) {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }

        if let known = catalogue.courses.first(where: {
            $0.name.caseInsensitiveCompare(name) == .orderedSame
        }) {
            selectedCourseIds.insert(known.id)
        } else {
            selectedCourseIds.insert(name)
        }
        didEdit(.courses)
    }

    func submit() async {
        // Guards a second tap while the first is still in flight. The button is disabled
        // too, but a screen that relies only on that is one state update away from a
        // double write.
        guard !isSubmitting else { return }

        error = nil
        fieldErrors = [:]

        guard let draft = validatedProfile() else { return }

        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await profile.saveAcademicProfile(draft)
            onSaved(draft)
        } catch {
            // The typed values stay in place: the student's input is not the problem, and
            // clearing the form on a network failure would be its own bug report.
            self.error = AppError.from(error)
        }
    }

    // MARK: Validation

    /// Validates everything and returns the write to perform, or `nil` after filling in
    /// `fieldErrors`. Every problem is collected rather than returning at the first one —
    /// see the note at the top of this file.
    private func validatedProfile() -> AcademicProfile? {
        var problems: [Field: String] = [:]

        let chosenUniversity = university?.trimmingCharacters(in: .whitespacesAndNewlines)
        if chosenUniversity?.isEmpty != false {
            problems[.university] = L10n.profileAcademicErrorUniversity.string
        }

        let trimmedMajor = major.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedMajor.isEmpty {
            problems[.major] = L10n.profileAcademicErrorMajor.string
        }

        if year == nil {
            problems[.year] = L10n.profileAcademicErrorYear.string
        }

        if selectedCourseIds.isEmpty {
            problems[.courses] = L10n.profileAcademicErrorCourses.string
        }

        guard problems.isEmpty, let chosenUniversity, let year else {
            fieldErrors = problems
            return nil
        }

        return AcademicProfile(
            university: chosenUniversity,
            major: trimmedMajor,
            year: year,
            courseIds: selectedCourses.map(\.id)
        )
    }
}
