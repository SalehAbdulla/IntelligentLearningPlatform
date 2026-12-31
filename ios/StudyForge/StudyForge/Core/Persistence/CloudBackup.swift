//
//  CloudBackup.swift
//  StudyForge
//
//  Copies the on-device files of the features that have no Firestore store of their own to
//  `users/{uid}/private/`, and reads them back on a new install. The rules let only the owner
//  read or write those documents.
//
//  This is a per-account backup, not sharing between students.
//

import Foundation
import FirebaseFirestore
import os

actor CloudBackup {

    static let files = [
        "materials.json", "folders.json", "groups.json", "coach.json",
        "notifications.json", "notification-prefs.json", "calendar-items.json",
        "subscriptions.json", "wallet.json", "saved-cards.json", "reward-coupons.json",
        "ai-config.json", "audit-log.json", "broadcasts.json", "directory.json",
        "recovery-cases.json", "reward-ratings.json", "security-events.json",
        "system-errors.json", "taxonomy.json", "tutor-requests.json"
    ]

    private static let ownerKey = "cloudBackup.ownerUid"

    /// Files that hold every account's rows in one document. Each is narrowed to the signed-in uid
    /// before it is uploaded.
    static let perAccountFiles = [
        "subscriptions.json", "wallet.json", "saved-cards.json", "reward-coupons.json"
    ]

    /// Characters per document. A document holds at most 1 MiB, so long files are split.
    private static let partLength = 200_000
    private static let log = Logger(subsystem: "com.studyforge.app", category: "cloud-backup")

    private let auth: any AuthService
    private let directory: URL
    private var uploaded: [String: Date] = [:]
    private var isRunning = false

    init(auth: any AuthService, directory: URL? = nil) {
        self.auth = auth
        self.directory = directory ?? FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
            .map { $0.appendingPathComponent("StudyForge", isDirectory: true) }
            ?? FileManager.default.temporaryDirectory
    }

    /// Uploads whatever changed, every few seconds, for as long as the app runs.
    func run() async {
        guard !isRunning else { return }
        isRunning = true
        while !Task.isCancelled {
            if let uid = auth.currentSession()?.id {
                await sync(uid: uid)
            }
            try? await Task.sleep(for: .seconds(5))
        }
    }

    /// The first account on an install restores and then uploads every file. A later account restores
    /// nothing — the device is its source of truth — and uploads only the four files that can be
    /// narrowed to it.
    private func sync(uid: String) async {
        if await restore(uid: uid) {
            upload(uid: uid, names: Self.files)
            return
        }
        // No owner recorded means the first restore never completed, so nothing is uploaded. An owner
        // recorded as somebody else is a later account.
        guard let owner = UserDefaults.standard.string(forKey: Self.ownerKey), owner != uid else {
            return
        }
        upload(uid: uid, names: Self.perAccountFiles)
    }

    /// On the first sync of an install the cloud copy wins over the device. Afterwards the device
    /// is the source of truth. Returns whether this device may restore for `uid`.
    @discardableResult
    func restore(uid: String) async -> Bool {
        // The files are shared by every account on the device, so only the first account that signs
        // in reads them back: to a later account they would be somebody else's data.
        if let owner = UserDefaults.standard.string(forKey: Self.ownerKey) {
            return owner == uid
        }
        do {
            for name in Self.files {
                guard let data = try await download(name, uid: uid) else { continue }
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try data.write(to: directory.appendingPathComponent(name), options: .atomic)
            }
        } catch {
            // Offline, or refused: upload nothing until the cloud copy has been read.
            Self.log.error("restore failed: \(error.localizedDescription)")
            return false
        }
        UserDefaults.standard.set(uid, forKey: Self.ownerKey)
        return true
    }

    private func upload(uid: String, names: [String]) {
        for name in names {
            let url = directory.appendingPathComponent(name)
            let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
            guard let changed = attributes?[.modificationDate] as? Date,
                  uploaded[Self.cacheKey(uid, name)] != changed,
                  let data = try? Data(contentsOf: url),
                  var json = String(data: data, encoding: .utf8) else { continue }

            if Self.perAccountFiles.contains(name) {
                // Nothing of this account's in the file, or unreadable: nothing to upload.
                guard let own = Self.ownRows(in: json, to: uid, file: name) else { continue }
                json = own
            }

            let parts = Self.split(json)
            let batch = Firestore.firestore().batch()
            for (index, part) in parts.enumerated() {
                batch.setData(
                    ["json": part, "parts": parts.count, "updatedAt": FieldValue.serverTimestamp()],
                    forDocument: document(Self.id(name, index), uid: uid))
            }
            // Queued by Firestore, so an offline save is sent later and never blocks the app.
            batch.commit { error in
                if let error { Self.log.error("upload failed: \(error.localizedDescription)") }
            }
            uploaded[Self.cacheKey(uid, name)] = changed
        }
    }

    private static func cacheKey(_ uid: String, _ name: String) -> String {
        "\(uid)/\(name)"
    }

    /// The JSON of `perAccountFiles` file `name`, holding only `uid`'s rows; nil when it holds none.
    ///
    /// The narrowing runs on the JSON tree, so the stores keep their own formats and decoders.
    static func ownRows(in text: String, to uid: String, file name: String) -> String? {
        guard let data = text.data(using: .utf8),
              let parsed = try? JSONSerialization.jsonObject(with: data),
              var root = parsed as? [String: Any] else {
            return nil
        }

        switch name {
        case "subscriptions.json":
            // {"subscriptions": {"<uid>": Subscription}, "receipts": [PaymentRecord]}
            let subscriptions = (root["subscriptions"] as? [String: Any])?
                .filter { $0.key == uid } ?? [String: Any]()
            // Every receipt the account owns, declined ones included.
            let receipts = (root["receipts"] as? [[String: Any]])?
                .filter { ($0["uid"] as? String) == uid } ?? [[String: Any]]()
            guard !subscriptions.isEmpty || !receipts.isEmpty else { return nil }
            if root["subscriptions"] != nil { root["subscriptions"] = subscriptions }
            if root["receipts"] != nil { root["receipts"] = receipts }

        case "wallet.json":
            // {"entries": [WalletEntry]}
            guard let entries = root["entries"] as? [[String: Any]] else { return nil }
            let own = entries.filter { ($0["uid"] as? String) == uid }
            guard !own.isEmpty else { return nil }
            root["entries"] = own

        case "saved-cards.json":
            // {"cards": {"<uid>": [SavedCard]}}
            guard let cards = root["cards"] as? [String: Any] else { return nil }
            let own = cards.filter { $0.key == uid }
            guard !own.isEmpty else { return nil }
            root["cards"] = own

        case "reward-coupons.json":
            // {"coupons": {"<uid>": [RewardCoupon]}}
            guard let coupons = root["coupons"] as? [String: Any] else { return nil }
            let own = coupons.filter { $0.key == uid }
            guard !own.isEmpty else { return nil }
            root["coupons"] = own

        default:
            return nil
        }

        guard let out = try? JSONSerialization.data(withJSONObject: root, options: [.sortedKeys]) else {
            return nil
        }
        return String(data: out, encoding: .utf8)
    }

    private func download(_ name: String, uid: String) async throws -> Data? {
        let first = try await document(name, uid: uid).getDocument()
        guard let count = first.data()?["parts"] as? Int,
              var json = first.data()?["json"] as? String else { return nil }
        for index in 1..<max(count, 1) {
            let next = try await document(Self.id(name, index), uid: uid).getDocument()
            guard let part = next.data()?["json"] as? String else { return nil }
            json += part
        }
        return Data(json.utf8)
    }

    private func document(_ id: String, uid: String) -> DocumentReference {
        Firestore.firestore().collection("users").document(uid).collection("private").document(id)
    }

    private static func id(_ name: String, _ index: Int) -> String {
        index == 0 ? name : "\(name)-\(index)"
    }

    static func split(_ text: String) -> [String] {
        var parts: [String] = []
        var rest = Substring(text)
        repeat {
            parts.append(String(rest.prefix(partLength)))
            rest = rest.dropFirst(partLength)
        } while !rest.isEmpty
        return parts
    }
}
