//
//  SummaryFirestoreMapper.swift
//  StudyForge
//
//  `summaries/{id}` ⇄ `Summary` — the second collection of the D34 pattern.
//
//  WHY SUMMARIES ARE THE RIGHT SECOND COLLECTION
//  ---------------------------------------------
//  The sign-up screen makes one promise about the cloud: *only summaries sync*. Materials stay on the
//  device that imported them unless the student opts into storage, but a summary the student chose to
//  keep is the thing they expect to find on their iPad after generating it on their phone. `summaries`
//  is also the one AI collection whose rules already exist owner-scoped
//  (`backend/firestore.rules` §"AI artefacts"), so this is a store the server will accept today.
//
//  WHY THE PROVENANCE IS FLATTENED
//  -------------------------------
//  `AIProvenance` is a value object with three fields. Writing it as a nested map would be tidier in
//  Swift and worse everywhere else: the security rule cannot cheaply assert on a nested key, an index
//  on `provenance.materialId` is a second schema to maintain, and "which summaries came from this
//  material" is a query the material viewer will want. So `materialId`, `pageNumbers` and `confidence`
//  are top-level fields, and the domain type is rebuilt on read.
//
//  WHY NO FIREBASE IMPORT
//  ----------------------
//  Same reason as `MaterialFirestoreMapper`: the test target links no Firebase product (docs/04 §8,
//  D23), so a mapper that touched `Timestamp` could not be tested at all. Dates are
//  `timeIntervalSince1970` Doubles, which also survive a round trip through the Admin SDK.
//

import Foundation

/// Field names for `summaries/{id}`.
///
/// A namespace rather than scattered literals, so the store, the rules tests and these tests all
/// assert against one spelling. Every name matches docs/05 §3.
enum SummaryDocumentLayout {

    static let collection = "summaries"

    static let ownerUid = "ownerUid"
    static let title = "title"

    /// The settings the summary was produced with, so a re-open can restate them honestly.
    static let length = "length"
    static let style = "style"
    static let language = "language"

    static let tldr = "tldr"
    static let keyPoints = "keyPoints"

    /// An array of maps: `[{ term, definition }]`. Two parallel arrays would let a term and its
    /// definition drift out of step after a reorder, which is the one thing a glossary must not do.
    static let glossary = "glossary"
    static let glossaryTerm = "term"
    static let glossaryDefinition = "definition"

    /// Flattened `AIProvenance`. See the file header.
    static let materialId = "materialId"
    static let pageNumbers = "pageNumbers"
    static let confidence = "confidence"

    static let tier = "tier"
    static let createdAt = "createdAt"
}

/// The mapping between a `Summary` and its Firestore document.
///
/// An empty enum because it is a namespace: every member lives in
/// `SummaryFirestoreMapper+Mapping.swift`, and nothing here is ever instantiated.
enum SummaryFirestoreMapper {}
