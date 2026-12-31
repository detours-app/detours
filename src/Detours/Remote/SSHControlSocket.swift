import CryptoKit
import Foundation
import os

struct SSHControlSocket: Hashable, Sendable {
    private static let launch = UUID()
    let directory: URL
    let target: String

    static func directory(for host: RemoteHost, in root: URL) -> URL {
        root.appendingPathComponent(RemoteHost.shortCacheToken(for: host.id, length: 16), isDirectory: true)
    }

    // OpenSSH resolves aliases before expanding %C, losing the choice of identity file.
    func path(launchID: UUID = launch) -> String? {
        let digest = SHA256.hash(data: Data((launchID.uuidString + target).utf8))
        let name = digest.prefix(12).map { String(format: "%02x", $0) }.joined()
        let path = directory.appendingPathComponent(name).path
        // OpenSSH appends a dot and 16 temporary characters before binding on macOS.
        return path.utf8.count + 17 < 104 ? path : nil
    }

    static func option(_ directory: URL, _ target: String) -> String {
        let socket = Self(directory: directory, target: target)
        return "ControlPath=" + (socket.path()?.replacingOccurrences(of: "%", with: "%%") ?? "none")
    }

    func recordOwner(pid: pid_t = getpid()) throws {
        guard let path = path() else { return }
        let owner = directory.appendingPathComponent(".detours-\(pid)-" + URL(fileURLWithPath: path).lastPathComponent)
        let fd = open(owner.path, O_CREAT | O_EXCL | O_WRONLY | O_NOFOLLOW | O_CLOEXEC, 0o600)
        if fd >= 0 { Darwin.close(fd) } else if errno != EEXIST { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
    }

    private static func owned(_ url: URL, type: mode_t) -> Bool {
        var info = stat()
        return lstat(url.path, &info) == 0 && info.st_uid == getuid() && info.st_mode & S_IFMT == type &&
            (type == S_IFSOCK || info.st_mode & 0o022 == 0) && (type != S_IFREG || (info.st_size == 0 && info.st_nlink == 1))
    }

    static func closeAbandoned(in root: URL) async {
        guard owned(root, type: S_IFDIR) else { return }
        do {
            for folder in try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
                where folder.lastPathComponent.wholeMatch(of: #/[a-f0-9]{16}/#) != nil && owned(folder, type: S_IFDIR) {
                for marker in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) {
                    guard let match = marker.lastPathComponent.wholeMatch(of: #/\.detours-([0-9]+)-([a-f0-9]{24})/#),
                          let pid = pid_t(match.1), pid > 1, owned(marker, type: S_IFREG),
                          kill(pid, 0) == -1, errno == ESRCH else { continue }
                    let socket = folder.appendingPathComponent(String(match.2))
                    if owned(socket, type: S_IFSOCK) {
                        await closeAbandonedConnection(socket)
                    }
                    var info = stat()
                    guard lstat(socket.path, &info) == -1, errno == ENOENT else { continue }
                    if unlink(marker.path) == 0 { _ = rmdir(folder.path) }
                }
            }
        } catch {
            Logger().error("Could not inspect previous Detours connections: \(error.localizedDescription, privacy: .private)")
        }
    }

    private static func closeAbandonedConnection(_ socket: URL) async {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments = ["-F", "/dev/null", "-S", socket.path, "-O", "exit", "localhost"]
        let worker = RemoteProcessWorker(process: process)
        do {
            try await worker.perform {
                try $0.start()
                $0.closeInput()
                guard try $0.waitForExit(timeout: .seconds(2)) == 0 else { throw CocoaError(.fileReadUnknown) }
            }
        } catch {
            Logger().error("Unable to close a previous Detours connection: \(error.localizedDescription, privacy: .private)")
        }
    }

    func close() async {
        guard let path = path(), FileManager.default.fileExists(atPath: path) else { return }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments = ["-o", Self.option(directory, target), "-O", "exit", target]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        await withCheckedContinuation { continuation in
            process.terminationHandler = { child in
                if child.terminationStatus != 0 && FileManager.default.fileExists(atPath: path) {
                    Logger().error("Unable to close SSH control socket, exit \(child.terminationStatus)")
                }
                continuation.resume()
            }
            do { try process.run() } catch {
                Logger().error("Unable to close SSH control socket: \(error.localizedDescription)")
                continuation.resume()
            }
        }
    }
}
