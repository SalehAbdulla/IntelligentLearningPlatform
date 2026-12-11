//
//  CloudinaryMediaStorageService.swift
//  StudyForge
//
//  The media host adapter: one `multipart/form-data` POST over `URLSession`.
//
//  WHY A REST CALL AND NOT AN SDK
//  ------------------------------
//  The same reason tier 1 is a REST call (see `GeminiCloudProvider`): adding a Swift package
//  for this would mean editing `StudyForge.xcodeproj`, and `tools/check-lane.sh` refuses that
//  file to every member including the owner. A `URLSession` upload needs no package, no
//  project change, and it works in the Simulator, which is where the demo runs.
//
//  WHY AN UNSIGNED PRESET
//  ----------------------
//  A signed upload needs the API secret on the device, and that secret can delete every asset
//  in the account. `MediaCloudConfiguration`'s header sets out the trade in full: the client
//  holds only an unsigned preset, which can add assets and nothing else.
//
//  WHAT IT SENDS
//  -------------
//    * `upload_preset`  the identifier from configuration, which is where the folder and the
//                       allowed formats are actually enforced;
//    * `public_id`      a generated identifier, so two students uploading `lecture4.pdf` never
//                       collide and an overwrite is impossible;
//    * `file`           the bytes, with the original filename preserved for humans.
//
//  The `public_id` the provider echoes back is what this service returns as `StoredMedia.path`,
//  because that is the one value that stays valid if the provider's delivery host ever changes.
//

import Foundation

/// Uploads source files to the media host.
///
/// `final` and immutable, so `Sendable` holds without a lock: the only state is the injected
/// configuration and session, and both are `Sendable` themselves.
final class CloudinaryMediaStorageService: MediaStorageService {

    private let configuration: MediaCloudConfiguration
    private let session: URLSession

    /// Injected rather than reached for, so a test can point this at a stub transport and
    /// assert on the request without a network.
    init(configuration: MediaCloudConfiguration = .shared, session: URLSession = .shared) {
        self.configuration = configuration
        self.session = session
    }

    /// Configured exactly when both identifiers are present.
    var isConfigured: Bool { configuration.isConfigured }

    func upload(_ data: Data, fileName: String, kind: MediaKind) async throws -> StoredMedia {
        guard configuration.isConfigured,
              let preset = configuration.uploadPreset?.trimmingCharacters(in: .whitespacesAndNewlines),
              let url = configuration.uploadURL(for: kind)
        else {
            throw MediaStorageError.notConfigured
        }

        // Refused HERE rather than after a 60-second upload: a 40 MB scan would waste the
        // student's data allowance and the provider's quota before failing anyway.
        guard data.count <= MediaUploadLimits.maxBytes else {
            throw MediaStorageError.fileTooLarge(bytes: data.count, limit: MediaUploadLimits.maxBytes)
        }

        let boundary = "studyforge-\(UUID().uuidString)"
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(
            "multipart/form-data; boundary=\(boundary)",
            forHTTPHeaderField: "Content-Type"
        )
        request.httpBody = Self.body(
            boundary: boundary,
            preset: preset,
            publicID: Self.publicID(for: fileName),
            fileName: fileName,
            mimeType: Self.mimeType(for: fileName, kind: kind),
            data: data
        )

        // A transport failure is deliberately NOT caught and re-wrapped: `URLError` already
        // maps to the offline and timeout copy in `AppError.from`, and inventing a media-specific
        // case for it would lose that.
        let (body, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0

        guard (200...299).contains(status) else {
            throw MediaStorageError.rejected(
                status: status,
                providerMessage: Self.errorMessage(from: body)
            )
        }
        return try Self.storedMedia(from: body)
    }

    // MARK: - Reading

    func fetch(_ storedPath: String, kind: MediaKind) async throws -> Data {
        guard configuration.isConfigured,
              let url = configuration.deliveryURL(for: storedPath, kind: kind)
        else {
            throw MediaStorageError.notConfigured
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        // The object is immutable once uploaded — its path carries a UUID — so a cached copy is
        // always correct and re-downloading a lecture PDF on every open would be a data cost with no
        // benefit.
        request.cachePolicy = .returnCacheDataElseLoad

        let (body, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0

        guard (200...299).contains(status) else {
            throw MediaStorageError.rejected(
                status: status,
                providerMessage: Self.errorMessage(from: body)
            )
        }

        // A 200 with no bytes is not a success: it would decode as an empty document and look like a
        // corrupt file to the student. The provider returns this shape when a delivery rule blocks
        // the content type, so it is worth naming rather than passing on.
        guard !body.isEmpty else {
            throw MediaStorageError.rejected(status: status, providerMessage: "the object was empty")
        }

        return body
    }

    // MARK: - Request

    /// `{base-name}-{short uuid}`, so the provider console is readable AND collisions are
    /// impossible. The identifier is generated here rather than left to the provider because a
    /// student re-importing the same lecture must not silently overwrite their first copy.
    static func publicID(for fileName: String) -> String {
        let base = fileName
            .split(separator: ".")
            .dropLast()
            .joined(separator: "-")
            .lowercased()
        let cleaned = base.map { character -> Character in
            character.isLetter || character.isNumber ? character : "-"
        }
        let trimmed = String(cleaned).trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        let stem = trimmed.isEmpty ? "material" : String(trimmed.prefix(48))
        let suffix = UUID().uuidString.prefix(8).lowercased()
        return "studyforge/\(stem)-\(suffix)"
    }

    /// The MIME type sent with the bytes. PDFs are the common case; anything else is sent as
    /// opaque binary, which is what the provider's `raw` resource type expects.
    static func mimeType(for fileName: String, kind: MediaKind) -> String {
        let lowered = fileName.lowercased()
        switch kind {
        case .image:
            if lowered.hasSuffix(".png") { return "image/png" }
            if lowered.hasSuffix(".heic") { return "image/heic" }
            return "image/jpeg"
        case .document:
            return lowered.hasSuffix(".pdf") ? "application/pdf" : "application/octet-stream"
        }
    }

    /// One `multipart/form-data` body: the two text fields first, then the file part, then the
    /// closing boundary. Line endings MUST be CRLF, a bare LF makes the provider answer 400.
    static func body(
        boundary: String,
        preset: String,
        publicID: String,
        fileName: String,
        mimeType: String,
        data: Data
    ) -> Data {
        var body = Data()
        func append(_ text: String) { body.append(Data(text.utf8)) }

        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"upload_preset\"\r\n\r\n\(preset)\r\n")
        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"public_id\"\r\n\r\n\(publicID)\r\n")
        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n")
        append("Content-Type: \(mimeType)\r\n\r\n")
        body.append(data)
        append("\r\n--\(boundary)--\r\n")
        return body
    }

    // MARK: - Response

    /// What the provider returns for a successful upload. Only the three fields this app
    /// persists are decoded: a wider mirror of their payload would rot the day they add a field
    /// and would tempt a caller into reading something it should not.
    private struct UploadResponse: Decodable {
        let publicID: String
        let secureURL: String
        let bytes: Int

        enum CodingKeys: String, CodingKey {
            case publicID = "public_id"
            case secureURL = "secure_url"
            case bytes
        }
    }

    private struct ErrorEnvelope: Decodable {
        struct Inner: Decodable { let message: String }
        let error: Inner
    }

    /// Turns a 2xx body into the app's own value, or refuses it.
    ///
    /// A 2xx with no URL is treated as `malformedResponse` rather than as a success with an
    /// empty link: the caller's next step is to open that URL, so a silent empty string would
    /// fail later, in a screen, with no explanation.
    static func storedMedia(from body: Data) throws -> StoredMedia {
        guard let payload = try? JSONDecoder().decode(UploadResponse.self, from: body),
              let url = URL(string: payload.secureURL),
              !payload.publicID.isEmpty
        else {
            throw MediaStorageError.malformedResponse
        }
        return StoredMedia(path: payload.publicID, url: url, byteCount: payload.bytes)
    }

    /// The provider's own sentence about a refusal, when it sent one.
    ///
    /// Kept for diagnostics only, it is never shown to a student, whose copy comes from
    /// `MediaStorageError.asAppError` instead.
    static func errorMessage(from body: Data) -> String? {
        (try? JSONDecoder().decode(ErrorEnvelope.self, from: body))?.error.message
    }
}
