import Foundation

public struct OperationItemID: Codable, Hashable, Sendable {
    public let operation: UUID
    public let item: UUID

    public init(operation: UUID, item: UUID) {
        self.operation = operation
        self.item = item
    }
}

public struct OperationAccount: Codable, Hashable, Sendable {
    public let hostIdentity: String
    public let accountIdentity: String

    public init(hostIdentity: String, accountIdentity: String) {
        self.hostIdentity = hostIdentity
        self.accountIdentity = accountIdentity
    }
}

public struct OperationLocation: Codable, Hashable, Sendable {
    public enum Path: Codable, Hashable, Sendable {
        case unix(Data)
        case windows(String)
    }

    public let account: OperationAccount
    public let path: Path

    public init(account: OperationAccount, path: Path) {
        self.account = account
        self.path = path
    }
}

public struct OperationObjectIdentity: Codable, Hashable, Sendable {
    public let volume: Data
    public let object: Data

    public init(volume: Data, object: Data) {
        self.volume = volume
        self.object = object
    }
}

public struct OperationObservation: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case file, directory, symbolicLink
    }

    public let identity: OperationObjectIdentity
    public let kind: Kind
    public let version: Data
    public let byteCount: UInt64
    public let sha256: String?
    public let linkTarget: Data?
    public let contentVersion: Data?

    public init(
        identity: OperationObjectIdentity, kind: Kind, version: Data,
        byteCount: UInt64, sha256: String?, linkTarget: Data?, contentVersion: Data? = nil
    ) {
        self.identity = identity
        self.kind = kind
        self.version = version
        self.byteCount = byteCount
        self.sha256 = sha256
        self.linkTarget = linkTarget
        self.contentVersion = contentVersion
    }
}

public enum OperationLookup<Value: Sendable>: Sendable {
    case found(Value)
    case missing
    case denied
    case disconnected
    case unsupported
}

extension OperationLookup: Equatable where Value: Equatable {}
extension OperationLookup: Codable where Value: Codable {}

public struct OperationIntent: Codable, Equatable, Sendable {
    public enum Action: String, Codable, Sendable {
        case copy, move, rename, trash, restore, createFolder
        case archiveCreate, archiveExtract, editorUpload, permanentDelete, undo
    }

    public enum Conflict: Codable, Equatable, Sendable {
        case createNew
        case replace(OperationObservation)
        case mergeDirectory(OperationObservation)
        case skip
    }

    public let id: OperationItemID
    public let action: Action
    public let sources: [OperationLocation]
    public let destination: OperationLocation?
    public let sourceObservations: [OperationObservation]
    public let conflict: Conflict
    public let children: [OperationItemID]
    public let reverses: OperationItemID?
    public let archiveFormat: String?
    public let archiveEncrypted: Bool?
    public let payloadProof: OperationContentProof?
    public let sourceManifest: OperationManifest?
    public let treeProof: OperationContentProof?

    public init(
        id: OperationItemID, action: Action, sources: [OperationLocation],
        destination: OperationLocation?, sourceObservations: [OperationObservation],
        conflict: Conflict, children: [OperationItemID] = [],
        reverses: OperationItemID? = nil, archiveFormat: String? = nil, archiveEncrypted: Bool? = nil,
        payloadProof: OperationContentProof? = nil, sourceManifest: OperationManifest? = nil,
        treeProof: OperationContentProof? = nil
    ) {
        self.id = id
        self.action = action
        self.sources = sources
        self.destination = destination
        self.sourceObservations = sourceObservations
        self.conflict = conflict
        self.children = children
        self.reverses = reverses
        self.archiveFormat = archiveFormat
        self.archiveEncrypted = archiveEncrypted
        self.payloadProof = payloadProof
        self.sourceManifest = sourceManifest
        self.treeProof = treeProof
    }

    /// Read the timestamp from the same observation that proved the bytes.
    public var copiedFileDate: Date? {
        guard action == .copy, sources.count == 1, let observation = sourceObservations.first,
              observation.kind == .file, let bytes = observation.contentVersion else { return nil }
        switch sources[0].path {
        case .windows:
            guard bytes.count == 20 else { return nil }
            let ticks = bytes.withUnsafeBytes { Int64(littleEndian: $0.loadUnaligned(as: Int64.self)) }
            guard ticks >= 0 else { return nil }
            return Date(timeIntervalSince1970: Double(ticks - 116_444_736_000_000_000) / 10_000_000)
        case .unix:
            guard let raw = String(data: bytes, encoding: .utf8) else { return nil }
            let fields = raw.split(separator: ":")
            guard fields.count == 6, let seconds = Int64(fields[1]), let nanos = UInt32(fields[2]), nanos < 1_000_000_000 else { return nil }
            return Date(timeIntervalSince1970: Double(seconds) + Double(nanos) / 1_000_000_000)
        }
    }

    public func canonicalData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self)
    }
}
