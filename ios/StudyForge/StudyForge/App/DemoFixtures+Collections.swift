//
//  DemoFixtures+Collections.swift
//  StudyForge
//
//  The Busy profile's bookmark collections (F10) and shared folders (F08).
//  Same contract as DemoFixtures: pure values, deterministic `demo_` ids, dates relative to `now`.
//

import Foundation

#if DEBUG
extension DemoFixtures {

    // MARK: Bookmark collections (F10)

    static func busyCollections(now: Date) -> [BookmarkCollection] {
        [
            BookmarkCollection(
                id: id("col_trees"),
                name: "Trees revision",
                bookmarks: [
                    Bookmark(id: id("bm_trees_mat"), kind: .material, referenceId: id("mat_trees"),
                             title: "Data Structures: Trees", savedOffline: true,
                             savedAt: now.addingTimeInterval(-86_400)),
                    Bookmark(id: id("bm_trees_sum"), kind: .summary, referenceId: id("sum_trees"),
                             title: "Data Structures: Trees", savedAt: now.addingTimeInterval(-86_400)),
                    Bookmark(id: id("bm_trees_quiz"), kind: .quiz, referenceId: id("quiz_trees"),
                             title: "Trees quiz", savedAt: now.addingTimeInterval(-86_400)),
                ],
                createdAt: now.addingTimeInterval(-3 * 86_400),
                updatedAt: now.addingTimeInterval(-86_400),
                colorName: "blue",
                iconName: "book"
            ),
            BookmarkCollection(
                id: id("col_exam"),
                name: "Exam week",
                bookmarks: [
                    Bookmark(id: id("bm_exam_unix"), kind: .material, referenceId: id("mat_unix"),
                             title: "Unix Fundamentals", savedOffline: true,
                             savedAt: now.addingTimeInterval(-2 * 86_400))
                ],
                createdAt: now.addingTimeInterval(-7 * 86_400),
                updatedAt: now.addingTimeInterval(-2 * 86_400),
                colorName: "teal",
                iconName: "graduationcap"
            ),
        ]
    }

    // MARK: Shared folders (F08)

    static func busyFolders(now: Date, at: (Int, Int, Int) -> Date) -> [SharedFolder] {
        [
            SharedFolder(
                id: id("folder_it8108"),
                name: "IT8108 Revision",
                members: [
                    FolderMember(id: id("fm_owner"), name: "Sara Ali", permission: .edit,
                                 isOwner: true, uid: nil),
                    FolderMember(id: id("fm_member"), name: "Mohammed Hassan", permission: .comment,
                                 isOwner: false, uid: nil),
                ],
                items: [
                    FolderItem(id: id("fi_trees"), kind: .material, referenceId: id("mat_trees"),
                               title: "Data Structures: Trees", addedAt: now.addingTimeInterval(-86_400)),
                    FolderItem(id: id("fi_quiz"), kind: .quiz, referenceId: id("quiz_trees"),
                               title: "Trees quiz", addedAt: now.addingTimeInterval(-86_400)),
                    FolderItem(id: id("fi_sum"), kind: .summary, referenceId: id("sum_trees"),
                               title: "Data Structures: Trees", addedAt: now.addingTimeInterval(-86_400)),
                ],
                color: .blue,
                icon: .book,
                linkedCourseId: "it8108",
                visibility: .shared,
                createdAt: now.addingTimeInterval(-5 * 86_400),
                updatedAt: now.addingTimeInterval(-86_400)
            ),
            SharedFolder(
                id: id("folder_chem"),
                name: "Chemistry Lab",
                members: [
                    FolderMember(id: id("fm_chem_owner"), name: "Sara Ali", permission: .edit,
                                 isOwner: true, uid: nil),
                ],
                items: [
                    FolderItem(id: id("fi_chem"), kind: .material, referenceId: id("mat_chem_scan"),
                               title: "Chem lab notes", addedAt: now.addingTimeInterval(-3 * 86_400)),
                ],
                color: .teal,
                icon: .flask,
                visibility: .privateToOwner,
                createdAt: now.addingTimeInterval(-9 * 86_400),
                updatedAt: now.addingTimeInterval(-3 * 86_400)
            ),
        ]
    }
}
#endif
