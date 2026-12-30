//
//  FirestoreCourseStore.swift
//  StudyForge
//
//  F11 — Firestore-backed tutor course, roster, review queue and announcement store.
//

import Foundation
@preconcurrency import FirebaseFirestore

/// Firestore implementation of the F11 CourseStore seam.
actor FirestoreCourseStore: CourseStore {

    private var db: Firestore { Firestore.firestore() }

    init() {}

    func courses(tutorUid: String) async throws -> [Course] {
        do {
            let snapshot = try await db.collection("courses")
                .whereField("tutorUid", isEqualTo: tutorUid)
                .getDocuments()

            return snapshot.documents.compactMap {
                TutorFirestoreMapper.course(from: $0.data(), id: $0.documentID)
            }.sorted { $0.updatedAt > $1.updatedAt }
        } catch {
            throw TutorError.storageFailed
        }
    }

    func course(id: String) async throws -> Course? {
        do {
            let document = try await db.collection("courses").document(id).getDocument()
            guard document.exists else { return nil }
            return TutorFirestoreMapper.course(from: document.data() ?? [:], id: document.documentID)
        } catch {
            throw TutorError.storageFailed
        }
    }

    func upsert(_ course: Course) async throws {
        do {
            try await db.collection("courses").document(course.id).setData(
                TutorFirestoreMapper.courseDocument(course),
                merge: true
            )
        } catch {
            throw TutorError.storageFailed
        }
    }

    func deleteCourse(id: String) async throws {
        do {
            let batch = db.batch()
            batch.deleteDocument(db.collection("courses").document(id))

            async let enrollments = db.collection("enrollments")
                .whereField("courseId", isEqualTo: id).getDocuments()
            async let reviewItems = db.collection("reviewQueue")
                .whereField("courseId", isEqualTo: id).getDocuments()
            async let announcements = db.collection("announcements")
                .whereField("courseId", isEqualTo: id).getDocuments()

            let (enrollmentDocs, reviewDocs, announcementDocs) = try await (
                enrollments,
                reviewItems,
                announcements
            )

            for document in enrollmentDocs.documents {
                batch.deleteDocument(document.reference)
            }
            for document in reviewDocs.documents {
                batch.deleteDocument(document.reference)
            }
            for document in announcementDocs.documents {
                batch.deleteDocument(document.reference)
            }

            try await batch.commit()
        } catch {
            throw TutorError.storageFailed
        }
    }

    func enrollments(courseId: String) async throws -> [Enrollment] {
        do {
            let snapshot = try await db.collection("enrollments")
                .whereField("courseId", isEqualTo: courseId)
                .getDocuments()

            return snapshot.documents.compactMap {
                TutorFirestoreMapper.enrollment(from: $0.data(), id: $0.documentID)
            }.sorted {
                ($0.lastActiveAt ?? .distantPast) > ($1.lastActiveAt ?? .distantPast)
            }
        } catch {
            throw TutorError.storageFailed
        }
    }

    func upsert(_ enrollment: Enrollment) async throws {
        do {
            try await db.collection("enrollments").document(enrollment.id).setData(
                TutorFirestoreMapper.enrollmentDocument(enrollment),
                merge: true
            )
        } catch {
            throw TutorError.storageFailed
        }
    }

    func reviewItems(courseId: String) async throws -> [ReviewItem] {
        do {
            let snapshot = try await db.collection("reviewQueue")
                .whereField("courseId", isEqualTo: courseId)
                .getDocuments()

            return snapshot.documents.compactMap {
                TutorFirestoreMapper.reviewItem(from: $0.data(), id: $0.documentID)
            }.sorted { $0.createdAt > $1.createdAt }
        } catch {
            throw TutorError.storageFailed
        }
    }

    func upsert(_ item: ReviewItem) async throws {
        do {
            try await db.collection("reviewQueue").document(item.id).setData(
                TutorFirestoreMapper.reviewItemDocument(item),
                merge: true
            )
        } catch {
            throw TutorError.storageFailed
        }
    }

    func approveReviewItems(_ items: [ReviewItem]) async throws {
        do {
            let batchLimit = 400
            var batch = db.batch()
            var operations = 0
            for item in items {
                batch.setData(
                    TutorFirestoreMapper.reviewItemDocument(item),
                    forDocument: db.collection("reviewQueue").document(item.id),
                    merge: true
                )
                operations += 1
                if operations == batchLimit {
                    try await batch.commit()
                    batch = db.batch()
                    operations = 0
                }
            }
            if operations > 0 { try await batch.commit() }
        } catch {
            throw TutorError.storageFailed
        }
    }

    func announcements(courseId: String) async throws -> [Announcement] {
        do {
            let snapshot = try await db.collection("announcements")
                .whereField("courseId", isEqualTo: courseId)
                .getDocuments()

            return snapshot.documents.compactMap {
                TutorFirestoreMapper.announcement(from: $0.data(), id: $0.documentID)
            }.sorted { $0.createdAt > $1.createdAt }
        } catch {
            throw TutorError.storageFailed
        }
    }

    func upsert(_ announcement: Announcement) async throws {
        do {
            try await db.collection("announcements").document(announcement.id).setData(
                TutorFirestoreMapper.announcementDocument(announcement),
                merge: true
            )
        } catch {
            throw TutorError.storageFailed
        }
    }
}

private enum TutorFirestoreMapper {

    static func dateValue(_ value: Any?) -> Date {
        if let interval = value as? TimeInterval { return Date(timeIntervalSince1970: interval) }
        if let timestamp = value as? Timestamp { return timestamp.dateValue() }
        return .distantPast
    }

    static func optionalDateValue(_ value: Any?) -> Date? {
        if let interval = value as? TimeInterval { return Date(timeIntervalSince1970: interval) }
        if let timestamp = value as? Timestamp { return timestamp.dateValue() }
        return nil
    }

    static func course(from data: [String: Any], id: String) -> Course? {
        guard let name = data["name"] as? String,
              let code = data["code"] as? String,
              let tutorUid = data["tutorUid"] as? String,
              let termStart = data["termStart"] as? TimeInterval,
              let termEnd = data["termEnd"] as? TimeInterval,
              let enrolmentRaw = data["enrolmentMode"] as? String,
              let enrolmentMode = EnrolmentMode(rawValue: enrolmentRaw) else {
            return nil
        }

        let publishedMaterials = (data["publishedMaterials"] as? [[String: Any]] ?? []).compactMap {
            publishedMaterial(from: $0)
        }

        return Course(
            id: id,
            name: name,
            code: code,
            tutorUid: tutorUid,
            termStart: Date(timeIntervalSince1970: termStart),
            termEnd: Date(timeIntervalSince1970: termEnd),
            enrolmentMode: enrolmentMode,
            colourIndex: data["colourIndex"] as? Int ?? 0,
            enrolledUids: data["enrolledUids"] as? [String] ?? [],
            publishedMaterials: publishedMaterials,
            isArchived: data["isArchived"] as? Bool ?? false,
            createdAt: dateValue(data["createdAt"]),
            updatedAt: dateValue(data["updatedAt"])
        )
    }

    static func courseDocument(_ course: Course) -> [String: Any] {
        [
            "name": course.name,
            "code": course.code,
            "tutorUid": course.tutorUid,
            "termStart": course.termStart.timeIntervalSince1970,
            "termEnd": course.termEnd.timeIntervalSince1970,
            "enrolmentMode": course.enrolmentMode.rawValue,
            "colourIndex": course.colourIndex,
            "enrolledUids": course.enrolledUids,
            "publishedMaterials": course.publishedMaterials.map(publishedMaterialDocument),
            "isArchived": course.isArchived,
            "createdAt": course.createdAt.timeIntervalSince1970,
            "updatedAt": course.updatedAt.timeIntervalSince1970,
        ]
    }

    static func publishedMaterial(from data: [String: Any]) -> PublishedMaterial? {
        guard let id = data["id"] as? String,
              let materialId = data["materialId"] as? String,
              let title = data["title"] as? String else { return nil }
        return PublishedMaterial(
            id: id,
            materialId: materialId,
            title: title,
            publishedAt: dateValue(data["publishedAt"]),
            notifiesStudents: data["notifiesStudents"] as? Bool ?? true
        )
    }

    static func publishedMaterialDocument(_ material: PublishedMaterial) -> [String: Any] {
        [
            "id": material.id,
            "materialId": material.materialId,
            "title": material.title,
            "publishedAt": material.publishedAt.timeIntervalSince1970,
            "notifiesStudents": material.notifiesStudents,
        ]
    }

    static func enrollment(from data: [String: Any], id: String) -> Enrollment? {
        guard let courseId = data["courseId"] as? String,
              let uid = data["uid"] as? String,
              let studentName = data["studentName"] as? String,
              let studentNumber = data["studentNumber"] as? String,
              let statusRaw = data["status"] as? String,
              let status = EnrollmentStatus(rawValue: statusRaw) else { return nil }

        return Enrollment(
            courseId: courseId,
            uid: uid,
            studentName: studentName,
            studentNumber: studentNumber,
            masteryPercent: data["masteryPercent"] as? Int ?? 0,
            lastActiveAt: optionalDateValue(data["lastActiveAt"]),
            status: status
        )
    }

    static func enrollmentDocument(_ enrollment: Enrollment) -> [String: Any] {
        var document: [String: Any] = [
            "courseId": enrollment.courseId,
            "uid": enrollment.uid,
            "studentName": enrollment.studentName,
            "studentNumber": enrollment.studentNumber,
            "masteryPercent": enrollment.masteryPercent,
            "status": enrollment.status.rawValue,
        ]
        if let lastActiveAt = enrollment.lastActiveAt {
            document["lastActiveAt"] = lastActiveAt.timeIntervalSince1970
        } else {
            document["lastActiveAt"] = NSNull()
        }
        return document
    }

    static func reviewItem(from data: [String: Any], id: String) -> ReviewItem? {
        guard let courseId = data["courseId"] as? String,
              let materialId = data["materialId"] as? String,
              let materialTitle = data["materialTitle"] as? String,
              let kindRaw = data["kind"] as? String,
              let kind = ReviewKind(rawValue: kindRaw),
              let draft = data["draft"] as? String,
              let sourceSnippet = data["sourceSnippet"] as? String,
              let confidence = data["confidence"] as? Double,
              let statusRaw = data["status"] as? String,
              let status = ReviewStatus(rawValue: statusRaw) else { return nil }

        return ReviewItem(
            id: id,
            courseId: courseId,
            materialId: materialId,
            materialTitle: materialTitle,
            kind: kind,
            draft: draft,
            sourceSnippet: sourceSnippet,
            confidence: confidence,
            status: status,
            reason: data["reason"] as? String,
            approvedText: data["approvedText"] as? String,
            decidedAt: optionalDateValue(data["decidedAt"]),
            createdAt: dateValue(data["createdAt"])
        )
    }

    static func reviewItemDocument(_ item: ReviewItem) -> [String: Any] {
        var document: [String: Any] = [
            "courseId": item.courseId,
            "materialId": item.materialId,
            "materialTitle": item.materialTitle,
            "kind": item.kind.rawValue,
            "draft": item.draft,
            "sourceSnippet": item.sourceSnippet,
            "confidence": item.confidence,
            "status": item.status.rawValue,
            "createdAt": item.createdAt.timeIntervalSince1970,
        ]
        document["reason"] = item.reason ?? NSNull()
        document["approvedText"] = item.approvedText ?? NSNull()
        if let decidedAt = item.decidedAt {
            document["decidedAt"] = decidedAt.timeIntervalSince1970
        } else {
            document["decidedAt"] = NSNull()
        }
        return document
    }

    static func announcement(from data: [String: Any], id: String) -> Announcement? {
        guard let courseId = data["courseId"] as? String,
              let authorUid = data["authorUid"] as? String,
              let audienceRaw = data["audience"] as? String,
              let audience = AnnouncementAudience(rawValue: audienceRaw),
              let title = data["title"] as? String,
              let body = data["body"] as? String else { return nil }

        return Announcement(
            id: id,
            courseId: courseId,
            authorUid: authorUid,
            audience: audience,
            title: title,
            body: body,
            scheduledFor: optionalDateValue(data["scheduledFor"]),
            sentAt: optionalDateValue(data["sentAt"]),
            createdAt: dateValue(data["createdAt"])
        )
    }

    static func announcementDocument(_ announcement: Announcement) -> [String: Any] {
        var document: [String: Any] = [
            "courseId": announcement.courseId,
            "authorUid": announcement.authorUid,
            "audience": announcement.audience.rawValue,
            "title": announcement.title,
            "body": announcement.body,
            "visibility": announcement.visibility,
            "createdAt": announcement.createdAt.timeIntervalSince1970,
        ]
        document["scheduledFor"] = announcement.scheduledFor?.timeIntervalSince1970 ?? NSNull()
        document["sentAt"] = announcement.sentAt?.timeIntervalSince1970 ?? NSNull()
        return document
    }
}
