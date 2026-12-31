import Foundation
import os.log

@MainActor
final class QuickNavHistoryStore {
    enum Context: Equatable {
        case local
        case remote(UUID)
    }

    static let shared: QuickNavHistoryStore = {
        guard let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            preconditionFailure("Application Support directory is unavailable")
        }
        return QuickNavHistoryStore(storageURL: support.appendingPathComponent("Detours/quick-nav-history.json"))
    }()

    private struct Document: Codable {
        var version = 1
        var local: [String] = []
        var remote: [String: [String]] = [:]
    }

    private enum StorageError: Error { case unsupportedVersion(Int) }
    private let logger = Logger(subsystem: "com.detours", category: "quick-nav-history")
    private let storageURL: URL?
    private var document = Document()
    private var canSave = true

    init(storageURL: URL?) {
        self.storageURL = storageURL
        load()
    }

    func queries(in context: Context) -> [String] {
        switch context {
        case .local: document.local
        case .remote(let hostID): document.remote[hostID.uuidString] ?? []
        }
    }

    func record(_ query: String, in context: Context) {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        let identity = QuickNavPathHighlight.folded(query)
        let queries = [query] + queries(in: context).filter { QuickNavPathHighlight.folded($0) != identity }
        switch context {
        case .local: document.local = Array(queries.prefix(20))
        case .remote(let hostID): document.remote[hostID.uuidString] = Array(queries.prefix(20))
        }
        save()
    }

    func pruneUnknownRemoteHosts(knownHostIDs: Set<UUID>) {
        let knownKeys = Set(knownHostIDs.map(\.uuidString))
        let before = document.remote.count
        document.remote = document.remote.filter { knownKeys.contains($0.key) }
        if before != document.remote.count { save() }
    }

    private func load() {
        guard let storageURL, FileManager.default.fileExists(atPath: storageURL.path) else { return }
        do {
            let loaded = try JSONDecoder().decode(Document.self, from: Data(contentsOf: storageURL))
            guard loaded.version == 1 else { throw StorageError.unsupportedVersion(loaded.version) }
            document = loaded
            document.local = Self.normalized(loaded.local)
            document.remote = loaded.remote.mapValues(Self.normalized)
        } catch {
            let backup = storageURL.appendingPathExtension("unreadable-\(Int(Date().timeIntervalSince1970))-\(UUID().uuidString)")
            do {
                try FileManager.default.moveItem(at: storageURL, to: backup)
                logger.error("Unreadable query history at \(storageURL.path, privacy: .private) moved to \(backup.path, privacy: .private): \(error.localizedDescription, privacy: .private)")
            } catch {
                canSave = false
                logger.error("Could not move unreadable query history from \(storageURL.path, privacy: .private) to \(backup.path, privacy: .private); refusing to overwrite it: \(error.localizedDescription, privacy: .private)")
            }
        }
    }

    private func save() {
        guard let storageURL else { return }
        guard canSave else {
            logger.error("Query history cannot be saved without overwriting unreadable history at \(storageURL.path, privacy: .private)")
            return
        }
        do {
            try FileManager.default.createDirectory(at: storageURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(document).write(to: storageURL, options: .atomic)
        } catch {
            logger.error("Could not save query history at \(storageURL.path, privacy: .private): \(error.localizedDescription, privacy: .private)")
        }
    }

    private static func normalized(_ queries: [String]) -> [String] {
        var seen = Set<String>()
        return Array(queries.compactMap { query in
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, seen.insert(QuickNavPathHighlight.folded(trimmed)).inserted else { return nil }
            return trimmed
        }.prefix(20))
    }
}
