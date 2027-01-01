import CryptoKit
import Foundation

enum RemoteHostKind: String, Codable, Equatable, Sendable {
    case unix
    case windows
}

struct RemoteHost: Codable, Equatable, Hashable, Identifiable, Sendable {
    let id: UUID
    var displayName: String
    var sshTarget: String
    var knownHostKeyFingerprint: String?
    var lastConnected: Date?
    var kind: RemoteHostKind?

    init(
        id: UUID = UUID(),
        displayName: String,
        sshTarget: String,
        knownHostKeyFingerprint: String? = nil,
        lastConnected: Date? = nil,
        kind: RemoteHostKind? = nil
    ) {
        self.id = id
        self.displayName = displayName
        self.sshTarget = sshTarget
        self.knownHostKeyFingerprint = knownHostKeyFingerprint
        self.lastConnected = lastConnected
        self.kind = kind
    }

    var cacheDirectoryName: String {
        Self.cacheDirectoryName(hostID: id, sshTarget: sshTarget)
    }

    static func cacheDirectoryName(hostID: UUID) -> String {
        "remote-\(shortCacheToken(for: hostID, length: 8))"
    }

    static func cacheDirectoryName(hostID: UUID, sshTarget: String) -> String {
        let digest = SHA256.hash(data: Data(sshTarget.utf8))
            .prefix(8)
            .map { String(format: "%02x", $0) }
            .joined()
        return "remote-\(shortCacheToken(for: hostID, length: 8))-\(digest)"
    }

    /// The file's own name, because apps show it in their windows. Splitting on the slash byte keeps
    /// the copy inside its private folder even if a combining character follows the slash.
    static func cacheFileName(remotePath: String) -> String {
        let name = remotePath.utf8.split(separator: UInt8(ascii: "/")).last.flatMap { String(Substring($0)) } ?? ""
        return ["", ".", ".."].contains(name) || name.utf8.contains(0) ? "remote-file" : name
    }

    static func shortCacheToken(for id: UUID, length: Int) -> String {
        String(id.uuidString.replacingOccurrences(of: "-", with: "").prefix(length)).lowercased()
    }
}
