//
//  FolderKind.swift
//  StudyForge
//
//  F08 — what a shared record IS: an ordinary folder, or a course.
//
//  WHY A COURSE IS A FOLDER AND NOT A NEW TYPE
//  ------------------------------------------
//  A course needs exactly what a folder already has: an owner, members with permissions, a
//  Public/Private visibility, an icon and a colour. `SharedFolder` carries all of it, and
//  `backend/firestore.rules` already models it (`folders/{id}`: read for a member, create by the
//  signed-in owner, update/delete by that owner). The tutor-owned `Course` (`Core/Tutor/`, F11) is a
//  different thing — it belongs to M2's lane and its rules admit a student only when their uid is in
//  `enrolledUids`, so a "public course" could not be expressed there without a rules change. This kind
//  lets a course ride on the folder the rules already enforce.
//
//  WHY THE DEFAULT IS `.folder`
//  ---------------------------
//  Every folder that exists today is an ordinary folder, and every one written by an earlier build has
//  no `kind` field at all. `.folder` is therefore the only safe default: it changes nothing for a
//  record that predates this, and `SharedFolder.init(from:)` reads the field with `decodeIfPresent` so
//  an old file still loads.
//

import Foundation

/// What a shared record is: an ordinary folder, or a course.
enum FolderKind: String, Sendable, CaseIterable, Codable, Identifiable {

    /// An ordinary shared folder — the only kind that existed before this field.
    case folder

    /// A course: a folder created by a tutor or an admin, which can offer a "Create study group".
    case course

    var id: String { rawValue }

    /// The kind a record with none stored decodes to — what every folder was before this existed.
    static let `default`: FolderKind = .folder

    /// The symbol a list row and a detail header draw for this kind.
    ///
    /// A symbol rather than a word, so the two kinds are tellable apart at a glance without adding a
    /// second line of copy to every row.
    var symbolName: String {
        switch self {
        case .folder: "folder"
        case .course: "graduationcap"
        }
    }
}
