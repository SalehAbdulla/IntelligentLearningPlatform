//
//  MediaStorageService.swift
//  StudyForge
//
//  The seam that lets a material's SOURCE FILE leave the device, and the reason it exists now.
//
//  WHY THIS FILE EXISTS
//  --------------------
//  D24 (docs/09) kept raw materials on the phone because Cloud Storage for Firebase is gated
//  behind the Blaze plan and this team's billing setup fails outright (`OR_BACR2_59`). That
//  decision was correct at the time and it has one accepted cost written into it: a material
//  does not roam between a student's own devices, and a shared folder cannot show a group
//  member the PDF it is discussing.
//
//  A media host reachable over plain HTTPS closes that gap without a billing account and
//  without a new Swift package. That matters twice over here: `tools/check-lane.sh` makes
//  `*.xcodeproj` forbidden to every member, so adding `FirebaseStorage` is not a change the
//  team can make at all, while an upload over `URLSession` is a file in a lane somebody owns.
//  See `CloudinaryMediaStorageService` for the adapter and `MediaCloudConfiguration` for where
//  its identifiers come from.
//
//  WHAT THIS PROTOCOL IS, AND IS NOT
//  ---------------------------------
//  It stores BYTES and returns a PATH. It is not a material repository: `MaterialStore` still
//  owns the record, the extracted text and the hash. Keeping those apart is what lets the
//  record sync through Firestore while the bytes live somewhere cheaper, and it is why this
//  protocol has no notion of a course, a tag or an owner.
//
//  The `path` it returns is exactly what docs/05 §3 calls `storagePath` on a material
//  document, so the Firestore side needs no translation layer to accept it.
//

import Foundation

/// What kind of source file is being stored.
///
/// Providers do not treat all bytes alike: Cloudinary applies different transformations,
/// limits and delivery URLs to images than to "raw" files such as a PDF, which is why the
/// distinction is in the protocol rather than hidden inside one adapter.
enum MediaKind: String, Sendable, CaseIterable {

    /// A document, the library's main input: a lecture PDF, a handout, an exported slide deck.
    case document

    /// A bitmap: a photo of a whiteboard, a page scan, a screenshot.
    case image

    /// The provider's own word for this kind, held here so callers never spell it.
    var resourceType: String {
        switch self {
        case .document: "raw"
        case .image: "image"
        }
    }
}

/// The result of a successful upload.
///
/// Deliberately three fields and no more: a path to persist, a URL to open, and a size to show
/// back to the student so an import can prove what it actually sent.
struct StoredMedia: Sendable, Equatable {

    /// The provider's identifier for the stored object.
    ///
    /// This is the value that belongs in `materials/{id}.storagePath` (docs/05 §3). It is
    /// opaque on purpose: a caller must never parse it to learn where the file lives.
    let path: String

    /// Where the file can be read from. HTTPS, so it needs no SDK and no authentication to
    /// open in the app's own viewer.
    let url: URL

    /// How many bytes were stored, so the import summary can report the real figure.
    let byteCount: Int
}

/// Stores a source file and returns where it went.
///
/// `Sendable` so it can be held by an `@Observable` view model on the main actor and called
/// from a background task without a hop back for isolation. Async because every real
/// implementation is a network round trip.
protocol MediaStorageService: Sendable {

    /// Whether the app has the identifiers this service needs.
    ///
    /// A configuration state, never a crash, for the same reason `AICloudConfiguration` has
    /// one: an unconfigured build must still launch, and the screen that needs the cloud must
    /// be able to say *why* it cannot use it rather than failing at the tap.
    var isConfigured: Bool { get }

    /// Uploads one file.
    ///
    /// - Parameters:
    ///   - data: the bytes. Already compressed by the caller, this layer does not resize.
    ///   - fileName: the original name, sent so a human can recognise the object in the
    ///     provider's console. It is NOT the path, ignore it when computing one.
    ///   - kind: whether the bytes are a document or an image.
    /// - Returns: the stored object's path, URL and size.
    /// - Throws: `MediaStorageError`, or a `URLError` for a transport failure, which
    ///   `AppError.from` already maps to the app's offline and timeout copy.
    func upload(_ data: Data, fileName: String, kind: MediaKind) async throws -> StoredMedia

    /// Reads a stored object back.
    ///
    /// This is the half of the contract that makes the cloud copy worth having: without it a
    /// `storagePath` proves only that bytes were SENT somewhere, and a student who reinstalled has
    /// an archive nobody can open. The app reads the extracted text locally by default, so this is
    /// only needed when the original file itself is wanted.
    ///
    /// - Parameter storedPath: the provider's identifier, exactly as `StoredMedia.path` returned it.
    ///   Opaque: a caller must never parse it, and must never build a URL from it.
    /// - Throws: `MediaStorageError.notConfigured` when the build has no cloud name;
    ///   `MediaStorageError.rejected` when the provider refuses (a `401` here means the account
    ///   forbids delivery of this file type, which is a configuration fault, not a missing file);
    ///   `URLError` for a transport failure, which `AppError.from` already maps to the offline copy.
    func fetch(_ storedPath: String, kind: MediaKind) async throws -> Data
}

/// How large a source file may be before it is refused.
///
/// One constant rather than a literal at the call site: the number is a property of the
/// storage provider's plan, and it is the kind of limit a vendor changes on its own schedule.
/// 10 MB is the free tier's per-file ceiling for raw assets, and it is comfortably above the
/// compressed lecture handouts the library is built for.
enum MediaUploadLimits {

    /// The largest file the app will send.
    static let maxBytes = 10 * 1024 * 1024

    /// The same ceiling, phrased for the student.
    static var displayLimit: String { "10 MB" }
}

/// Failures from the media layer, in the app's own vocabulary.
enum MediaStorageError: Error, Equatable {

    /// The build has no cloud name or no upload preset, so nothing can be sent.
    ///
    /// A configuration state, not the student's mistake, which is why it maps to a reference
    /// rather than to an instruction to try again.
    case notConfigured

    /// The file is larger than `MediaUploadLimits.maxBytes`.
    ///
    /// Carries both numbers so the copy can be specific, and so a test can assert the limit
    /// that was actually applied rather than a message.
    case fileTooLarge(bytes: Int, limit: Int)

    /// The provider answered, and the answer was a refusal.
    ///
    /// The status is kept because it is the only thing that separates "your key is wrong"
    /// (401) from "you have used today's allowance" (429) from "the provider is down" (5xx),
    /// and those three call for three different sentences.
    case rejected(status: Int, providerMessage: String?)

    /// The provider answered 2xx with a body this app cannot read.
    case malformedResponse

    /// Maps to the app's single user-facing error type.
    var asAppError: AppError {
        switch self {
        case .notConfigured:
            // Our defect, not the student's: the storage host was never configured for this
            // build. `.server` carries the reference a demo can quote out loud.
            .server(reference: "media-not-configured")
        case .fileTooLarge:
            .materialUnreadable(reason: L10n.mediaErrorTooLarge.string)
        case .rejected(let status, _):
            .server(reference: "media-upload-\(status)")
        case .malformedResponse:
            .server(reference: "media-malformed-response")
        }
    }
}
