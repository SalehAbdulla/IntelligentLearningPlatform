//
//  MediaStorageServiceTests.swift
//  StudyForgeTests
//
//  Tests for the cloud-media seam: the upload that closes D24's "a material cannot leave the
//  device" gap without a Blaze plan and without a new Swift package.
//
//  WHAT THIS FILE ACTUALLY PROTECTS
//  --------------------------------
//  An upload is the classic thing that "works" until the first refusal, so the assertions are
//  the four ways it fails in a demo: no configuration, an oversized file, a rate limit, and a
//  2xx with a body the app cannot read. Each maps to a different sentence in `AppError`, and a
//  seam that collapsed them into one would send the student to a retry loop.
//
//  HOW IT AVOIDS THE NETWORK
//  -------------------------
//  `CloudinaryMediaStorageService` takes its configuration and its `URLSession` by injection;
//  that seam exists for this file. `URLProtocol` intercepts the request, so no account is
//  needed, no socket is opened, and the suite is hermetic and fast.
//

import Foundation
import Synchronization
import Testing
@testable import StudyForge

// MARK: - The transport stub

/// Intercepts every request made through the stubbed session and answers with what the test chose.
///
/// The suite is `.serialized` because the handler is process-wide, which is the price of
/// intercepting `URLProtocol`, and a serialized suite is honest about it rather than pretending
/// the stub is per-test.
private final class MediaStubURLProtocol: URLProtocol {

    private static let handler = Mutex<
        (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))?
    >(nil)

    /// Every request the service sent, in order, so a test can assert that a refused upload
    /// never reached the network at all.
    private static let requests = Mutex<[URLRequest]>([])

    static func set(_ newValue: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))?) {
        handler.withLock { $0 = newValue }
        requests.withLock { $0 = [] }
    }

    static var sent: [URLRequest] { requests.withLock { $0 } }

    static func respond(to request: URLRequest) throws -> (HTTPURLResponse, Data) {
        requests.withLock { $0.append(request) }
        guard let handler = handler.withLock({ $0 }) else {
            throw URLError(.unsupportedURL)
        }
        return try handler(request)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        do {
            let (response, data) = try Self.respond(to: request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

// MARK: - Helpers

@Suite("Media storage", .serialized)
struct MediaStorageServiceTests {

    /// A configured service pointed at the stub transport.
    private func stubbedService(
        cloud: String = "acme",
        preset: String = "studyforge_unsigned"
    ) -> (CloudinaryMediaStorageService, URLSession) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MediaStubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        let service = CloudinaryMediaStorageService(
            configuration: MediaCloudConfiguration(
                cloudName: cloud,
                uploadPreset: preset,
                baseURL: URL(string: "https://api.cloudinary.com/v1_1")!
            ),
            session: session
        )
        return (service, session)
    }

    /// A successful provider response, shaped exactly as the live one.
    private static let successBody = Data("""
    {
      "public_id": "studyforge/lecture-4-ab12cd34",
      "secure_url": "https://res.cloudinary.com/acme/raw/upload/v1/studyforge/lecture-4-ab12cd34",
      "bytes": 2048
    }
    """.utf8)

    private static func response(_ status: Int) -> HTTPURLResponse {
        HTTPURLResponse(
            url: URL(string: "https://api.cloudinary.com/v1_1/acme/raw/upload")!,
            statusCode: status,
            httpVersion: "HTTP/1.1",
            headerFields: nil
        )!
    }

    // MARK: Configuration

    @Test("The upload endpoint is built from the cloud name and the file kind")
    func uploadURLUsesKind() throws {
        let configuration = MediaCloudConfiguration(
            cloudName: "acme",
            uploadPreset: "preset",
            baseURL: URL(string: "https://api.cloudinary.com/v1_1")!
        )

        #expect(
            configuration.uploadURL(for: .document)?.absoluteString
                == "https://api.cloudinary.com/v1_1/acme/raw/upload"
        )
        #expect(
            configuration.uploadURL(for: .image)?.absoluteString
                == "https://api.cloudinary.com/v1_1/acme/image/upload"
        )
    }

    @Test("A blank preset means unconfigured, not configured-with-an-empty-header")
    func blankPresetIsUnconfigured() {
        #expect(
            MediaCloudConfiguration(cloudName: "acme", uploadPreset: "   ").isConfigured == false
        )
        #expect(MediaCloudConfiguration(cloudName: nil, uploadPreset: "p").isConfigured == false)
        #expect(MediaCloudConfiguration(cloudName: "acme", uploadPreset: "p").isConfigured)
    }

    // MARK: Upload

    @Test("A successful upload returns the provider's path, URL and size")
    func uploadReturnsStoredMedia() async throws {
        let (service, _) = stubbedService()
        MediaStubURLProtocol.set { _ in (Self.response(200), Self.successBody) }

        let stored = try await service.upload(
            Data("PDF bytes".utf8),
            fileName: "Lecture 4.pdf",
            kind: .document
        )

        #expect(stored.path == "studyforge/lecture-4-ab12cd34")
        #expect(stored.url.absoluteString.hasPrefix("https://res.cloudinary.com/acme/raw/upload"))
        #expect(stored.byteCount == 2048)
    }

    @Test("The request is a multipart POST to the raw endpoint")
    func uploadSendsMultipartPost() async throws {
        let (service, _) = stubbedService()
        MediaStubURLProtocol.set { _ in (Self.response(200), Self.successBody) }

        _ = try await service.upload(Data("x".utf8), fileName: "notes.pdf", kind: .document)

        let request = try #require(MediaStubURLProtocol.sent.first)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.absoluteString == "https://api.cloudinary.com/v1_1/acme/raw/upload")
        let contentType = try #require(request.value(forHTTPHeaderField: "Content-Type"))
        #expect(contentType.hasPrefix("multipart/form-data; boundary=studyforge-"))
    }

    @Test("The body carries the preset, a generated public id and the file part")
    func bodyCarriesPresetAndFile() {
        let body = CloudinaryMediaStorageService.body(
            boundary: "BOUNDARY",
            preset: "studyforge_unsigned",
            publicID: "studyforge/lecture-4-ab12cd34",
            fileName: "Lecture 4.pdf",
            mimeType: "application/pdf",
            data: Data("PDF".utf8)
        )
        let text = String(decoding: body, as: UTF8.self)

        #expect(text.contains("name=\"upload_preset\"\r\n\r\nstudyforge_unsigned\r\n"))
        #expect(text.contains("name=\"public_id\"\r\n\r\nstudyforge/lecture-4-ab12cd34\r\n"))
        #expect(text.contains("filename=\"Lecture 4.pdf\""))
        #expect(text.contains("Content-Type: application/pdf"))
        // CRLF, not LF: a bare newline makes the provider answer 400.
        #expect(text.hasSuffix("\r\n--BOUNDARY--\r\n"))
    }

    @Test("A public id is unique per upload, filesystem-safe and keeps the name readable")
    func publicIDIsUniqueAndSafe() {
        let first = CloudinaryMediaStorageService.publicID(for: "Lecture 4 - Normalisation.pdf")
        let second = CloudinaryMediaStorageService.publicID(for: "Lecture 4 - Normalisation.pdf")

        #expect(first != second)
        #expect(first.hasPrefix("studyforge/lecture-4---normalisation-"))
        #expect(first.contains(" ") == false)
        #expect(first.hasSuffix(".pdf") == false)
    }

    @Test("MIME types follow the kind, so a PDF is not sent as octet-stream")
    func mimeTypeFollowsKind() {
        #expect(CloudinaryMediaStorageService.mimeType(for: "a.pdf", kind: .document) == "application/pdf")
        #expect(
            CloudinaryMediaStorageService.mimeType(for: "a.txt", kind: .document)
                == "application/octet-stream"
        )
        #expect(CloudinaryMediaStorageService.mimeType(for: "a.png", kind: .image) == "image/png")
        #expect(CloudinaryMediaStorageService.mimeType(for: "a.jpg", kind: .image) == "image/jpeg")
    }

    // MARK: Refusals

    @Test("An unconfigured build refuses before it opens a socket")
    func unconfiguredRefuses() async throws {
        let (service, _) = stubbedService(cloud: "", preset: "")
        MediaStubURLProtocol.set { _ in (Self.response(200), Self.successBody) }

        await #expect(throws: MediaStorageError.notConfigured) {
            _ = try await service.upload(Data("x".utf8), fileName: "a.pdf", kind: .document)
        }
        #expect(MediaStubURLProtocol.sent.isEmpty)
    }

    @Test("A file over the limit is refused before it is sent")
    func oversizeRefuses() async throws {
        let (service, _) = stubbedService()
        MediaStubURLProtocol.set { _ in (Self.response(200), Self.successBody) }
        let tooMuch = Data(repeating: 0, count: MediaUploadLimits.maxBytes + 1)

        let error = await #expect(throws: MediaStorageError.self) {
            _ = try await service.upload(tooMuch, fileName: "huge.pdf", kind: .document)
        }
        #expect(
            error
                == .fileTooLarge(bytes: MediaUploadLimits.maxBytes + 1, limit: MediaUploadLimits.maxBytes)
        )
        #expect(MediaStubURLProtocol.sent.isEmpty)
    }

    @Test("A rate limit keeps its status and the provider's own message")
    func rateLimitKeepsStatus() async throws {
        let (service, _) = stubbedService()
        let refusal = Data("{\"error\":{\"message\":\"Rate limit exceeded\"}}".utf8)
        MediaStubURLProtocol.set { _ in (Self.response(429), refusal) }

        let error = await #expect(throws: MediaStorageError.self) {
            _ = try await service.upload(Data("x".utf8), fileName: "a.pdf", kind: .document)
        }
        #expect(error == .rejected(status: 429, providerMessage: "Rate limit exceeded"))
        #expect(error?.asAppError == .server(reference: "media-upload-429"))
    }

    @Test("A 2xx with no URL is a malformed response, not a silent empty link")
    func successWithoutURLIsMalformed() async throws {
        let (service, _) = stubbedService()
        MediaStubURLProtocol.set { _ in (Self.response(200), Data("{}".utf8)) }

        let error = await #expect(throws: MediaStorageError.self) {
            _ = try await service.upload(Data("x".utf8), fileName: "a.pdf", kind: .document)
        }
        #expect(error == .malformedResponse)
    }

    @Test("A transport failure stays a URLError so AppError maps it to offline")
    func transportFailureStaysURLError() async throws {
        let (service, _) = stubbedService()
        MediaStubURLProtocol.set { _ in throw URLError(.notConnectedToInternet) }

        let thrown = await #expect(throws: (any Error).self) {
            _ = try await service.upload(Data("x".utf8), fileName: "a.pdf", kind: .document)
        }
        let error = try #require(thrown)
        #expect(AppError.from(error) == .offline)
    }

    // MARK: The in-memory double

    @Test("The in-memory service records what it was asked to store")
    func inMemoryRecordsUploads() async throws {
        let service = InMemoryMediaStorageService()

        _ = try await service.upload(Data("hello".utf8), fileName: "notes.pdf", kind: .document)

        #expect(service.uploads.count == 1)
        #expect(service.uploads.first?.fileName == "notes.pdf")
        #expect(service.uploads.first?.kind == .document)
        #expect(service.uploads.first?.byteCount == 5)
    }

    @Test("The in-memory service can report unconfigured, like a build with no preset")
    func inMemoryCanBeUnconfigured() async throws {
        let service = InMemoryMediaStorageService(isConfigured: false)

        await #expect(throws: MediaStorageError.notConfigured) {
            _ = try await service.upload(Data("x".utf8), fileName: "a.pdf", kind: .document)
        }
        #expect(service.uploads.isEmpty)
    }

    @Test("The in-memory service can be told to fail, for a screen's error path")
    func inMemoryCanFail() async throws {
        let service = InMemoryMediaStorageService(
            failure: .rejected(status: 500, providerMessage: nil)
        )

        await #expect(throws: MediaStorageError.rejected(status: 500, providerMessage: nil)) {
            _ = try await service.upload(Data("x".utf8), fileName: "a.pdf", kind: .document)
        }
    }
}
