import Foundation
import OSLog

/// Keeps the latest feed and thread pages on disk, so a cold start can show them before the site answers.
/// Entries belong to one account; callers clear the store when the account changes.
@MainActor
final class PersistentResponseStore {
    struct Entry: Codable, Sendable {
        let kind: String
        let path: String
        let owner: Int?
        let date: Date
        let fileID: UUID
    }

    private let directory: URL
    private var index: [String: Entry]
    private let queue = DispatchQueue(label: "PersistentResponseStore", qos: .utility)
    private let maximumCount: Int
    private let lifetime: TimeInterval
    private nonisolated static let log = Logger(subsystem: "iNod", category: "SiteResponses")

    init(directory: URL = URL.cachesDirectory.appending(path: "SiteResponses", directoryHint: .isDirectory), maximumCount: Int = 200, lifetime: TimeInterval = 7 * 24 * 3600) {
        self.directory = directory
        self.maximumCount = max(0, maximumCount)
        self.lifetime = lifetime
        index = [:]
        if !UserDefaults.standard.bool(forKey: Self.invalidIndexKey(directory)),
           let saved = try? Data(contentsOf: directory.appending(path: "index.json")),
           let entries = try? JSONDecoder().decode([String: Entry].self, from: saved) {
            index = entries
        }
        // A discarded index or an interrupted replacement can leave files with no readers.
        let referenced = Set(index.values.map { $0.fileID.uuidString })
        queue.async {
            guard let files = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else { return }
            for file in files {
                let name = file.lastPathComponent
                guard !referenced.contains(name),
                      UUID(uuidString: name) != nil || (name.count == 64 && name.allSatisfy(\.isHexDigit)) else { continue }
                Self.delete(file)
            }
        }
    }

    func data(kind: String, path: String, owner: Int?, now: Date = .now) -> Data? {
        guard let entry = index["\(kind)|\(path)"], entry.owner == owner else { return nil }
        let age = now.timeIntervalSince(entry.date)
        guard age >= 0, age < lifetime else { return nil }
        return try? Data(contentsOf: directory.appending(path: entry.fileID.uuidString))
    }

    func insert(_ data: Data, kind: String, path: String, owner: Int?) {
        // A replacement must never read the old file while the new bytes are still queued.
        let key = "\(kind)|\(path)"
        let entry = Entry(kind: kind, path: path, owner: owner, date: .now, fileID: UUID())
        var obsolete = [UUID]()
        if let old = index.updateValue(entry, forKey: key) { obsolete.append(old.fileID) }
        while index.count > maximumCount, let oldest = index.min(by: { $0.value.date < $1.value.date }) {
            index[oldest.key] = nil
            obsolete.append(oldest.value.fileID)
        }
        persist(removing: obsolete, writing: index[key].map { ($0.fileID, data) })
    }

    func removeAll() {
        remove { _ in true }
    }

    @discardableResult
    func remove(where shouldRemove: (Entry) -> Bool) -> Bool {
        let removed = index.filter { shouldRemove($0.value) }
        guard !removed.isEmpty else { return false }
        for key in removed.keys { index[key] = nil }
        persist(removing: removed.values.map(\.fileID))
        return true
    }

    func finishPendingWrites() async {
        await withCheckedContinuation { continuation in
            queue.async { continuation.resume() }
        }
    }

    private func persist(removing obsolete: [UUID], writing newFile: (UUID, Data)? = nil) {
        let directory = directory, snapshot = index
        queue.async {
            do {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                if let (id, data) = newFile {
                    try data.write(to: directory.appending(path: id.uuidString), options: .atomic)
                }
                let encoded = try JSONEncoder().encode(snapshot)
                try encoded.write(to: directory.appending(path: "index.json"), options: .atomic)
                UserDefaults.standard.removeObject(forKey: Self.invalidIndexKey(directory))
            } catch {
                // The cache directory can reject both the index update and deletion. Never reopen its old index.
                UserDefaults.standard.set(true, forKey: Self.invalidIndexKey(directory))
                Self.log.error("Could not save cached pages: \(error.localizedDescription)")
            }
            for id in obsolete { Self.delete(directory.appending(path: id.uuidString)) }
        }
    }

    nonisolated private static func delete(_ file: URL) {
        do {
            try FileManager.default.removeItem(at: file)
        } catch CocoaError.fileNoSuchFile {
            return
        } catch {
            log.error("Could not delete cached page: \(error.localizedDescription)")
        }
    }

    nonisolated private static func invalidIndexKey(_ directory: URL) -> String {
        let path = directory.standardizedFileURL.path
        let caches = URL.cachesDirectory.standardizedFileURL.path + "/"
        let key = path.hasPrefix(caches) ? String(path.dropFirst(caches.count)) : path
        return "SiteResponses.invalidIndex.\(key)"
    }
}
