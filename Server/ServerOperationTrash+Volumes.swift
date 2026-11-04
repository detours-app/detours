import Foundation
import RemoteOperationSupport
#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

extension ServerOperationTrash {
    struct StorageError: Error, CustomStringConvertible {
        let description: String
    }

    var homeTrash: Data { Data(homeDirectory.appendingPathComponent(".local/share/Trash").path.utf8) }

    func trashRoot(for source: OperationDirectory) throws -> Data {
        try source.requireCurrentPath()
        var existing = homeTrash
        while true {
            do {
                if try OperationDirectory(path: existing).identity.volume == source.identity.volume { return homeTrash }
                break
            } catch OperationFilesystemError.system(let code) where code == ENOENT {
                existing = Self.parent(existing)
            }
        }
        let top = try volumeRoot(source.path)
        let shared = top + Data("/.Trash".utf8)
        let user = shared + Data("/\(getuid())".utf8)
        if try sharedTrashIsUsable(shared), sharedUserIsUsable(user, shared: shared) { return user }
        return top + Data("/.Trash-\(getuid())".utf8)
    }

    func validateTrashRoot(_ root: Data, original: OperationLocation) throws {
        if root == homeTrash { return }
        guard case .unix(let originalPath) = original.path else { throw OperationFilesystemError.invalidPath }
        let top = try volumeRoot(Self.parent(originalPath))
        if root == top + Data("/.Trash-\(getuid())".utf8) { return }
        let shared = top + Data("/.Trash".utf8)
        guard root == shared + Data("/\(getuid())".utf8), try sharedTrashIsUsable(shared) else {
            throw OperationFilesystemError.invalidPath
        }
    }

    func ensureDirectories(_ root: Data) throws {
        do {
            if root == homeTrash {
                try FileManager.default.createDirectory(at: homeDirectory.appendingPathComponent(".local/share"),
                                                        withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            }
            for path in [root, root + Data("/files".utf8), root + Data("/info".utf8)] {
                let result = try Self.withPath(path) { mkdir($0, 0o700) }
                guard result == 0 || errno == EEXIST else { throw OperationFilesystemError.system(errno) }
                try OperationDirectory(path: path).requirePrivate()
            }
        } catch {
            throw StorageError(description: "The remote Trash folder could not be used. It must be writable and private to your account. \(error)")
        }
    }

    func recordedReservation(id: OperationItemID, original: OperationLocation,
                             paths: [OperationLocation]?) throws -> Reservation {
        guard let paths, paths.count == 2,
              case .unix(let item) = paths[0].path,
              case .unix(let info) = paths[1].path else { throw OperationContractError.invalidReceipt }
        let name = "\(id.operation)-\(id.item)"
        guard item == Self.parent(Self.parent(item)) + Data("/files/\(name)".utf8),
              info == Self.parent(Self.parent(item)) + Data("/info/\(name).trashinfo".utf8) else {
            throw OperationContractError.invalidReceipt
        }
        return Reservation(original: original, item: paths[0], information: paths[1])
    }

    private func volumeRoot(_ directory: Data) throws -> Data {
        var current = try canonicalPath(directory)
        let volume = try OperationDirectory(path: current).identity.volume
        while current != Data("/".utf8) {
            let parent = Self.parent(current)
            if try OperationDirectory(path: parent).identity.volume != volume { break }
            current = parent
        }
        return current
    }

    func metadataPath(_ original: OperationLocation, root: Data) throws -> Data {
        guard case .unix(let bytes) = original.path else { throw OperationFilesystemError.invalidPath }
        if root == homeTrash { return bytes }
        let parent = try canonicalPath(Self.parent(bytes))
        let top = try volumeRoot(parent)
        guard let slash = bytes.lastIndex(of: 47) else { throw OperationFilesystemError.invalidPath }
        let canonical = parent + (parent.last == 47 ? Data() : Data([47])) + bytes.suffix(from: slash + 1)
        let prefix = top == Data("/".utf8) ? top : top + Data("/".utf8)
        guard canonical.starts(with: prefix) else { throw OperationFilesystemError.invalidPath }
        return Data(canonical.dropFirst(prefix.count))
    }

    private func canonicalPath(_ path: Data) throws -> Data {
        try Self.withPath(path) { pointer -> Data in
            guard let resolved = realpath(pointer, nil) else { throw OperationFilesystemError.system(errno) }
            defer { free(resolved) }
            return Data(bytes: resolved, count: strlen(resolved))
        }
    }

    private func sharedTrashIsUsable(_ path: Data) throws -> Bool {
        var info = stat()
        let result = try Self.withPath(path) { lstat($0, &info) }
        if result != 0 {
            if [ENOENT, EACCES, EPERM].contains(errno) { return false }
            throw OperationFilesystemError.system(errno)
        }
        return info.st_mode & mode_t(S_IFMT) == mode_t(S_IFDIR) && info.st_mode & 0o1000 != 0
    }

    private func sharedUserIsUsable(_ user: Data, shared: Data) -> Bool {
        do {
            try OperationDirectory(path: user).requirePrivate()
            return Self.writable(user)
        } catch OperationFilesystemError.system(let code) where code == ENOENT {
            return Self.writable(shared)
        } catch {
            return false
        }
    }

    static func parent(_ path: Data) -> Data {
        guard let slash = path.lastIndex(of: 47), slash > path.startIndex else { return Data("/".utf8) }
        return Data(path.prefix(upTo: slash))
    }

    private static func writable(_ path: Data) -> Bool {
        (try? withPath(path) { access($0, W_OK) == 0 }) == true
    }

    private static func withPath<Value>(_ path: Data, body: (UnsafePointer<CChar>) throws -> Value) throws -> Value {
        guard !path.isEmpty, !path.contains(0) else { throw OperationFilesystemError.invalidPath }
        return try (path.map { CChar(bitPattern: $0) } + [0]).withUnsafeBufferPointer { buffer in
            guard let pointer = buffer.baseAddress else { throw OperationFilesystemError.invalidPath }
            return try body(pointer)
        }
    }
}
