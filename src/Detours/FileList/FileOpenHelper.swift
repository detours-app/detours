import AppKit

enum RemoteOpenConflictKind: Equatable, Sendable {
    case content
    case timestamp
    case contentAndTimestamp
}

enum RemoteOpenConflictChoice: Equatable, Sendable {
    case keepMine
    case keepRemote
    case cancel
}

struct RemoteOpenWithSession: Sendable {
    let remoteLocation: Location
    let localURL: URL
    let originalVersion: RemoteFileVersion
}

@MainActor
final class RemoteOpenWithCoordinator {
    static let shared = RemoteOpenWithCoordinator()

    private struct ActiveSession {
        var session: RemoteOpenWithSession
        let provider: any FileProvider
        let watcher: MultiDirectoryWatcher
        var isUploading = false
        var hasPendingUpload = false
    }

    private var activeSessions: [URL: ActiveSession] = [:]

    func open(location: Location, provider: any FileProvider, hostID: UUID, applicationURL: URL? = nil) {
        Task { @MainActor in
            do {
                let session = try await FileOpenHelper.prepareRemoteOpenWith(
                    location: location,
                    provider: provider,
                    hostID: hostID,
                    opener: { localURL in
                        if let applicationURL {
                            _ = try await NSWorkspace.shared.open([localURL], withApplicationAt: applicationURL,
                                                              configuration: NSWorkspace.OpenConfiguration())
                        } else if !NSWorkspace.shared.open(localURL) {
                            throw FileItemOpeningError.failedToOpen(localURL.lastPathComponent)
                        }
                    }
                )
                watch(session: session, provider: provider)
            } catch {
                FileOperationQueue.shared.presentError(error)
            }
        }
    }

    private func watch(session: RemoteOpenWithSession, provider: any FileProvider) {
        let watchedDirectory = session.localURL.deletingLastPathComponent()
        let watcher = MultiDirectoryWatcher { [weak self] changedURL in
            guard changedURL.standardizedFileURL == session.localURL.standardizedFileURL ||
                  changedURL.standardizedFileURL == watchedDirectory.standardizedFileURL ||
                  changedURL.deletingLastPathComponent().standardizedFileURL == watchedDirectory.standardizedFileURL else {
                return
            }
            Task { @MainActor in
                await self?.uploadIfNeeded(localURL: session.localURL)
            }
        }
        watcher.watch(watchedDirectory)
        activeSessions[session.localURL.standardizedFileURL] = ActiveSession(
            session: session,
            provider: provider,
            watcher: watcher
        )
    }

    private func uploadIfNeeded(localURL: URL) async {
        let key = localURL.standardizedFileURL
        guard var active = activeSessions[key] else { return }
        if active.isUploading {
            active.hasPendingUpload = true
            activeSessions[key] = active
            return
        }
        active.isUploading = true
        active.hasPendingUpload = false
        activeSessions[key] = active

        while let upload = activeSessions[key] {
            var refreshedSession: RemoteOpenWithSession?
            do {
                let choice = try await FileOpenHelper.finishRemoteOpenWith(
                    upload.session,
                    provider: upload.provider,
                    conflictResolver: { await FileOpenHelper.presentRemoteOpenConflict($0, fileName: localURL.lastPathComponent) }
                )
                if choice != .keepRemote && choice != .cancel {
                    let version = try await upload.provider.version(of: upload.session.remoteLocation)
                    refreshedSession = RemoteOpenWithSession(
                        remoteLocation: upload.session.remoteLocation,
                        localURL: upload.session.localURL,
                        originalVersion: version
                    )
                }
            } catch {
                FileOperationQueue.shared.presentError(error)
            }

            guard var latest = activeSessions[key] else { return }
            if let refreshedSession {
                latest.session = refreshedSession
            }
            if latest.hasPendingUpload {
                latest.hasPendingUpload = false
                activeSessions[key] = latest
                continue
            }
            latest.isUploading = false
            activeSessions[key] = latest
            return
        }
    }

    #if DEBUG
    func beginSessionForTesting(_ session: RemoteOpenWithSession, provider: any FileProvider) {
        watch(session: session, provider: provider)
    }

    func uploadIfNeededForTesting(localURL: URL) async {
        await uploadIfNeeded(localURL: localURL)
    }

    func endSessionForTesting(localURL: URL) {
        activeSessions.removeValue(forKey: localURL.standardizedFileURL)
    }
    #endif
}

/// Helper for opening files with the appropriate method.
/// Handles disk image files (DMG, ISO, sparsebundle) specially due to macOS Sequoia bug.
enum FileOpenHelper {
    /// File types that should use hdiutil instead of NSWorkspace.open
    static let diskImageExtensions: Set<String> = ["dmg", "iso", "sparsebundle", "sparseimage"]

    @MainActor
    static func openOrReport(_ url: URL) {
        guard !NSWorkspace.shared.open(url) else { return }
        FileOperationQueue.shared.presentError(localReadError(url) ?? FileItemOpeningError.failedToOpen(url.lastPathComponent))
    }

    static func localReadError(_ url: URL) -> FileItemOpeningError? {
        guard access(url.path, R_OK) != 0 else { return nil }
        let code = errno
        if code == EACCES || code == EPERM { return .permissionDenied(url.lastPathComponent) }
        if code == ENOENT || code == ENOTDIR,
           let target = try? FileManager.default.destinationOfSymbolicLink(atPath: url.path) {
            return .missingTarget(url.lastPathComponent, target)
        }
        return nil
    }

    static func isDiskImage(_ url: URL) -> Bool {
        let ext = url.pathExtension.lowercased()
        return diskImageExtensions.contains(ext)
    }

    /// Opens a file with the appropriate method.
    /// Uses hdiutil for disk images (workaround for macOS Sequoia bug where NSWorkspace.open doesn't mount DMGs)
    @MainActor
    @discardableResult
    static func open(_ url: URL) -> Bool {
        if isDiskImage(url) {
            mountDiskImage(url)
            return true
        } else {
            return NSWorkspace.shared.open(url)
        }
    }

    /// Opens a disk image and returns the mount point URL, or nil if mounting failed.
    /// The caller can use this to navigate to the mounted volume.
    static func openAndMount(_ url: URL) async -> URL? {
        guard isDiskImage(url) else {
            await MainActor.run { openOrReport(url) }
            return nil
        }
        return await mountDiskImageAndGetPath(url)
    }

    static func prepareRemoteOpenWith(
        location: Location,
        provider: any FileProvider,
        hostID: UUID,
        opener: @MainActor (URL) async throws -> Void = {
            guard NSWorkspace.shared.open($0) else { throw FileItemOpeningError.failedToOpen($0.lastPathComponent) }
        }
    ) async throws -> RemoteOpenWithSession {
        let localURL = try RemoteFileCache.makeSessionFile(hostID: hostID, remotePath: location.path)
        let version = try await provider.version(of: location)
        try await provider.download(location, to: localURL)
        try await opener(localURL)
        return RemoteOpenWithSession(remoteLocation: location, localURL: localURL, originalVersion: version)
    }

    static func finishRemoteOpenWith(
        _ session: RemoteOpenWithSession,
        provider: any FileProvider,
        conflictResolver: @escaping @MainActor (RemoteOpenConflictKind) async -> RemoteOpenConflictChoice
    ) async throws -> RemoteOpenConflictChoice? {
        try await FileOperationQueue.shared.saveRemoteEditor(session, provider: provider, conflictResolver: conflictResolver)
    }

    static func conflictKind(original: RemoteFileVersion, current: RemoteFileVersion) -> RemoteOpenConflictKind? {
        let contentChanged = original.sha256 != current.sha256
        let timestampChanged = original.modificationDate != current.modificationDate

        switch (contentChanged, timestampChanged) {
        case (true, true):
            return .contentAndTimestamp
        case (true, false):
            return .content
        case (false, true):
            return .timestamp
        case (false, false):
            return nil
        }
    }

    @MainActor
    static func presentRemoteOpenConflict(_ kind: RemoteOpenConflictKind, fileName: String) async -> RemoteOpenConflictChoice {
        let alert = NSAlert()
        alert.messageText = "“\(fileName)” changed on the server while you were editing it."
        alert.informativeText = "Keep Mine replaces the server copy. Keep Server Copy leaves it unchanged. Cancel lets you decide later."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Keep Mine")
        alert.addButton(withTitle: "Keep Server Copy")
        alert.addDefaultCancelButton()

        switch alert.runDismissibleModal(onReturn: .cancel) {
        case .alertFirstButtonReturn:
            return .keepMine
        case .alertSecondButtonReturn:
            return .keepRemote
        default:
            return .cancel
        }
    }

    /// Mounts a disk image using hdiutil (fire-and-forget, no navigation)
    @MainActor
    static func mountDiskImage(_ url: URL) {
        Task.detached {
            _ = await mountDiskImageAndGetPath(url)
        }
    }

    /// Mounts a disk image and returns the mount point path.
    /// Parses hdiutil plist output to find the mounted volume.
    /// Blocks until mount completes (including any password prompt for encrypted images).
    private static func mountDiskImageAndGetPath(_ url: URL) async -> URL? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
        process.arguments = ["attach", url.path, "-plist"]

        let pipe = Pipe()
        process.standardOutput = pipe
        let diagnostics = Pipe()
        process.standardError = diagnostics
        process.environment = ProcessInfo.processInfo.environment.merging(["LC_ALL": "C"]) { _, value in value }
        do {
            try process.run()
        } catch {
            FileProblem.log(String(reflecting: error))
            await FileOperationQueue.shared.presentError(FileItemOpeningError.diskImage(url.lastPathComponent, "Try opening it in Disk Utility."))
            return nil
        }
        let stderr = Task.detached { diagnostics.fileHandleForReading.readDataToEndOfFile() }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let message = (String(data: await stderr.value, encoding: .utf8) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if process.terminationStatus == 0, let point = parseMountPoint(from: data) { return point }
        if let error = diskImageFailure(url, status: process.terminationStatus, message: message) {
            await FileOperationQueue.shared.presentError(error)
        }
        return nil
    }

    static func diskImageFailure(_ url: URL, status: Int32, message: String) -> FileItemOpeningError? {
        FileProblem.log(message)
        let reason = message.components(separatedBy: "attach failed - ").last ?? message
        let lower = reason.lowercased()
        if status == 128 || lower.contains("cancelled") || lower.contains("canceled") { return nil }
        if lower.contains("not recognized") || lower.contains("not recognised") || lower.contains("no mountable file systems") {
            return .diskImage(url.lastPathComponent, "It may be damaged or in a format this Mac can’t read. Try another copy.")
        }
        return .diskImage(url.lastPathComponent, "Try opening it in Disk Utility.")
    }

    private static func parseMountPoint(from data: Data) -> URL? {
        guard let plist = try? PropertyListSerialization.propertyList(
            from: data, options: [], format: nil
        ) as? [String: Any],
              let entities = plist["system-entities"] as? [[String: Any]] else {
            return nil
        }

        // Find the entry with a mount-point (skip the disk image itself)
        for entity in entities {
            if let mountPoint = entity["mount-point"] as? String {
                return URL(fileURLWithPath: mountPoint)
            }
        }
        return nil
    }
}
