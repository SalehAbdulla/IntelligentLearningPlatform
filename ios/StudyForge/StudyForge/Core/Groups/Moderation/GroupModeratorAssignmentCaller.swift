import Foundation
import CryptoKit
import FirebaseFunctions

/// Result of server-side group creation and moderator assignment.
struct GroupModeratorAssignment: Equatable, Sendable {
    let groupId: String
    let moderatorUid: String
    let name: String
    let subject: String
    let inviteCode: String
    let coverSeed: Int
}

/// Stable identity for one signed-in owner's logical group per normalized subject.
enum GroupLogicalIdentity {
    static func groupID(ownerUid: String, subject: String) -> String {
        let canonicalSubject = subject
            .precomposedStringWithCanonicalMapping
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        let digest = SHA256.hash(data: Data("\(ownerUid)\0\(canonicalSubject)".utf8))
        let hex = digest.map { String(format: "%02x", $0) }.joined()
        return "g_\(hex)"
    }
}

enum GroupModeratorAssignmentError: Error, Equatable {
    case unavailable
    case noSystemModerator
    case invalidResponse
    case conflict
    case rejected
}

/// Creates a Firestore group and assigns exactly one system moderator behind a Callable.
protocol GroupModeratorAssignmentCaller: Sendable {
    func createGroup(
        id: String,
        name: String,
        subject: String,
        inviteCode: String,
        ownerUid: String,
        ownerName: String,
        coverSeed: Int
    ) async throws -> GroupModeratorAssignment
}

struct FirebaseGroupModeratorAssignmentCaller: GroupModeratorAssignmentCaller {
    func createGroup(
        id: String,
        name: String,
        subject: String,
        inviteCode: String,
        ownerUid: String,
        ownerName: String,
        coverSeed: Int
    ) async throws -> GroupModeratorAssignment {
        do {
            let result = try await Functions.functions(region: "us-central1")
                .httpsCallable("createStudyGroupWithModerator")
                .call([
                    "groupId": id,
                    "name": name,
                    "subject": subject,
                    "inviteCode": inviteCode,
                    "ownerUid": ownerUid,
                    "ownerName": ownerName,
                    "coverSeed": coverSeed,
                ])

            guard let data = result.data as? [String: Any],
                  let groupId = data["groupId"] as? String,
                  let moderatorUid = data["moderatorUid"] as? String,
                let name = data["name"] as? String,
                let subject = data["subject"] as? String,
                let inviteCode = data["inviteCode"] as? String,
                let coverSeed = data["coverSeed"] as? Int,
                  !groupId.isEmpty,
                  !moderatorUid.isEmpty else {
                throw GroupModeratorAssignmentError.invalidResponse
            }

            return GroupModeratorAssignment(
                groupId: groupId,
                moderatorUid: moderatorUid,
                name: name,
                subject: subject,
                inviteCode: inviteCode,
                coverSeed: coverSeed
            )
        } catch let error as NSError {
            if error.domain == FunctionsErrorDomain {
                let message = error.localizedDescription.lowercased()
                switch error.code {
                case FunctionsErrorCode.failedPrecondition.rawValue:
                    if message.contains("conflict") || message.contains("multiple valid moderator") {
                        throw GroupModeratorAssignmentError.conflict
                    }
                    if message.contains("no system admin") || message.contains("no eligible moderator") {
                        throw GroupModeratorAssignmentError.noSystemModerator
                    }
                    throw GroupModeratorAssignmentError.rejected
                case FunctionsErrorCode.permissionDenied.rawValue,
                     FunctionsErrorCode.invalidArgument.rawValue,
                     FunctionsErrorCode.alreadyExists.rawValue:
                    throw GroupModeratorAssignmentError.rejected
                case FunctionsErrorCode.unavailable.rawValue,
                     FunctionsErrorCode.deadlineExceeded.rawValue:
                    throw GroupModeratorAssignmentError.unavailable
                default:
                    break
                }
            }
            throw GroupModeratorAssignmentError.unavailable
        }
    }
}

actor InMemoryGroupModeratorAssignmentCaller: GroupModeratorAssignmentCaller {
    private(set) var assigned: [String: GroupModeratorAssignment] = [:]
    private(set) var attemptedGroupIDs: [String] = []
    private var loseNextResponseAfterCommit = false

    func simulateResponseLossAfterNextCommit() {
        loseNextResponseAfterCommit = true
    }

    func createGroup(
        id: String,
        name: String,
        subject: String,
        inviteCode: String,
        ownerUid: String,
        ownerName: String,
        coverSeed: Int
    ) async throws -> GroupModeratorAssignment {
        attemptedGroupIDs.append(id)
        let assignment = assigned[id] ?? GroupModeratorAssignment(
            groupId: id,
            moderatorUid: "admin-test",
            name: name,
            subject: subject,
            inviteCode: inviteCode,
            coverSeed: coverSeed
        )
        assigned[id] = assignment
        if loseNextResponseAfterCommit {
            loseNextResponseAfterCommit = false
            throw GroupModeratorAssignmentError.unavailable
        }
        return assignment
    }
}
