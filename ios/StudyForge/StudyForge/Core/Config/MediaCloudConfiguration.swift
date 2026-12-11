//
//  MediaCloudConfiguration.swift
//  StudyForge
//
//  Where the media host's identifiers come from, and why the SECRET is deliberately not one.
//
//  WHY THIS FILE EXISTS
//  --------------------
//  `MediaStorageService` needs two values to upload: which cloud to talk to, and which upload
//  preset to send under. Compiling them into source is the mistake `AICloudConfiguration`
//  exists to avoid, so they are read at runtime by exactly the same rule, environment first,
//  then `Info.plist`, and a blank value counts as absent.
//
//  WHY THERE IS NO API SECRET HERE
//  -------------------------------
//  A Cloudinary API secret can DELETE and OVERWRITE every asset in the account. Shipping one
//  inside an iOS binary is not a shortcut, it is a published key: a repackaged app hands it
//  out. The client therefore uses an **unsigned upload preset**, which is the mechanism the
//  provider documents for exactly this case, and it can only ADD assets:
//
//    * the preset fixes the folder and the allowed formats on the provider's side;
//    * a screenshot of `Info.plist` leaks nothing that can destroy data;
//    * deletion stays a server-side job, which is where docs/05's retention rule already lives.
//
//  That is a real trade and it is stated rather than hidden: an unsigned preset can be abused
//  by anyone who extracts it, so it is rate-limited and scoped on the provider's side, and the
//  app never treats a stored object as trusted input. The same trade is recorded for tier 1's
//  Gemini key in `GeminiCloudProvider`'s header.
//
//  HOW TO SET IT
//  -------------
//  1. Scheme → Run → Arguments → Environment Variables (gitignored `xcuserdata/`), preferred:
//         CLOUDINARY_CLOUD_NAME   = your-cloud
//         CLOUDINARY_UPLOAD_PRESET = studyforge_unsigned
//  2. or the same two keys in `Info.plist`, for a launch that did not come from Xcode.
//
//  With neither set, `isConfigured` is false, the service throws `.notConfigured`, and the UI
//  explains it instead of hanging on a spinner.
//

import Foundation

/// Runtime configuration for the media host.
///
/// `Sendable` so the service can hold one and stay `Sendable` under strict concurrency, and a
/// value type so a test constructs one directly instead of touching the environment.
struct MediaCloudConfiguration: Sendable {

    /// Process-wide configuration. A `static let` on a `Sendable` value is race-free.
    static let shared = MediaCloudConfiguration()

    /// The account's cloud name, the first path component of every upload URL.
    let cloudName: String?

    /// The unsigned preset the upload is sent under. Never a secret, see the file header.
    let uploadPreset: String?

    /// The provider's API root, held here so a test can point the service at a stub server.
    let baseURL: URL

    init(
        cloudName: String? = MediaCloudConfiguration.readValue(for: "CLOUDINARY_CLOUD_NAME"),
        uploadPreset: String? = MediaCloudConfiguration.readValue(for: "CLOUDINARY_UPLOAD_PRESET"),
        baseURL: URL = URL(string: "https://api.cloudinary.com/v1_1")!
    ) {
        self.cloudName = cloudName
        self.uploadPreset = uploadPreset
        self.baseURL = baseURL
    }

    /// Whether both identifiers are present and non-blank.
    ///
    /// Both, because either one missing means every upload fails with a 401 or a 400, and a
    /// service that claimed to be configured and then failed on every call would send the
    /// student to a retry loop instead of explaining the build.
    var isConfigured: Bool {
        !trimmed(cloudName).isEmpty && !trimmed(uploadPreset).isEmpty
    }

    /// The upload endpoint for a kind of file, or `nil` when no cloud name is set.
    ///
    /// Shape: `{baseURL}/{cloud}/{resourceType}/upload`, e.g.
    /// `https://api.cloudinary.com/v1_1/acme/raw/upload`.
    func uploadURL(for kind: MediaKind) -> URL? {
        let name = trimmed(cloudName)
        guard !name.isEmpty else { return nil }
        return baseURL
            .appendingPathComponent(name)
            .appendingPathComponent(kind.resourceType)
            .appendingPathComponent("upload")
    }

    /// The delivery endpoint for a stored object, or `nil` when no cloud name is set.
    ///
    /// Shape: `https://res.cloudinary.com/{cloud}/{resourceType}/upload/{path}` — note the DIFFERENT
    /// host from `uploadURL`: uploads go to `api.cloudinary.com`, reads come from `res.cloudinary.com`.
    /// A caller never builds this: `storagePath` is opaque by contract, and the one place that knows
    /// how to turn it into a URL is here.
    func deliveryURL(for storedPath: String, kind: MediaKind) -> URL? {
        let name = trimmed(cloudName)
        let path = trimmed(storedPath)
        guard !name.isEmpty, !path.isEmpty else { return nil }

        return Self.deliveryBaseURL
            .appendingPathComponent(name)
            .appendingPathComponent(kind.resourceType)
            .appendingPathComponent("upload")
            .appendingPathComponent(path)
    }

    /// Where delivered assets are served from. A constant rather than configuration: the provider
    /// fixes this host, and making it tunable would invite a build that points at the wrong CDN.
    static let deliveryBaseURL = URL(string: "https://res.cloudinary.com")!

    /// Environment first (local and gitignored), then `Info.plist` (survives a non-Xcode launch).
    ///
    /// The same precedence as `AICloudConfiguration.readValue`, on purpose: one rule for
    /// runtime keys means a developer learns it once.
    private static func readValue(for key: String) -> String? {
        if let fromEnvironment = ProcessInfo.processInfo.environment[key],
           !fromEnvironment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return fromEnvironment
        }
        if let fromBundle = Bundle.main.object(forInfoDictionaryKey: key) as? String,
           !fromBundle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return fromBundle
        }
        return nil
    }

    /// A value with surrounding whitespace removed, or `""` when it is absent.
    private func trimmed(_ value: String?) -> String {
        (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
