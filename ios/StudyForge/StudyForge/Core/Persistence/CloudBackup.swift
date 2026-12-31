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
            if let uid = auth.currentSession()?.id, await restore(uid: uid) {
                upload(uid: uid)
            }
            try? await Task.sleep(for: .seconds(5))
        }
    }

    /// On the first sync of an install the cloud copy wins over the device. Afterwards the device
    /// is the source of truth. Returns whether this device may upload for `uid`.
    @discardableResult
    func restore(uid: String) async -> Bool {
        // The files are shared by every account on the device, so only the first account that
        // signs in is backed up. This keeps one student's files out of another's cloud.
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

    private func upload(uid: String) {
        for name in Self.files {
            let url = directory.appendingPathComponent(name)
            let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
            guard let changed = attributes?[.modificationDate] as? Date,
                  uploaded[name] != changed,
                  let data = try? Data(contentsOf: url),
                  let json = String(data: data, encoding: .utf8) else { continue }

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
            uploaded[name] = changed
        }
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
