import AppKit
import DetoursProcess
import Foundation
import RemoteOperationSupport

/// Type-erased cancellable handle for a Task, so we can store tasks with different Success types.
struct AnyCancellableTask: Sendable {
    private let _cancel: @Sendable () -> Void
    init<T: Sendable>(_ task: Task<T, any Error>) {
        _cancel = { task.cancel() }
    }
    func cancel() { _cancel() }
}

/// Thread-safe one-shot flag for continuation resume guards.
final class OnceFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var fired = false

    /// Returns true exactly once; all subsequent calls return false.
    func tryFire() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard !fired else { return false }
        fired = true
        return true
    }
}

/// Thread-safe cancel flag for copyfile progress callbacks.
/// Uses NSLock instead of DispatchQueue.main.sync to avoid deadlocking
/// when the main actor is suspended at `await task.value` in runFileIO.
final class CancelFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var _cancelled = false
    var isCancelled: Bool {
        lock.lock()
        defer { lock.unlock() }
        return _cancelled
    }
    func cancel() {
        lock.lock()
        _cancelled = true
        lock.unlock()
    }
}

@MainActor
final class FileOperationQueue {
    static let shared = FileOperationQueue()

    struct QueuedOperation {
        let hostIDs: Set<UUID>
        let work: () async -> Void
    }

    /// Items an undo or redo put back on disk, and the directory holding them.
    struct RestoredItems {
        let locations: [Location]
        let destination: Location
    }

    private var restoreObservers: [UUID: (RestoredItems) -> Void] = [:]

    /// Windows subscribe here to reveal what a reversal restored. Forward
    /// operations reveal through their own caller, which knows the exact pane.
    /// See `resources/docs/architecture/operation-result-reveal.md`.
    func addRestoreObserver(_ observer: @escaping (RestoredItems) -> Void) -> UUID {
        let token = UUID()
        restoreObservers[token] = observer
        return token
    }

    func removeRestoreObserver(_ token: UUID) {
        restoreObservers.removeValue(forKey: token)
    }

    func announceRestored(_ locations: [Location]) {
        guard !restoreObservers.isEmpty else { return }
        var byDestination: [Location: [Location]] = [:]
        for location in locations {
            byDestination[location.deletingLastPathComponent(), default: []].append(location)
        }
        for (destination, restored) in byDestination {
            let items = RestoredItems(locations: restored, destination: destination)
            for observer in restoreObservers.values {
                observer(items)
            }
        }
    }

    func announceRestored(_ urls: [URL]) {
        announceRestored(urls.map(Location.local))
    }

    private init() {
        sshStateObserver = NotificationCenter.default.addObserver(
            forName: .sshConnectionStateDidChange,
            object: nil,
            queue: nil
        ) { [weak self] notification in
            guard let change = notification.object as? SSHConnectionStateChange else { return }
            Task { @MainActor [weak self, change] in
                self?.handleSSHConnectionStateChange(change)
            }
        }
    }

    var currentOperation: FileOperation?
    var onProgressUpdate: ((FileOperationProgress) -> Void)?
    var onOperationStart: ((FileOperation, Int) -> Void)?
    var onOperationFinish: ((FileOperation?, Error?) -> Void)?
    var onOperationPaused: ((String) -> Void)?
    var copyProgressCancellationProbeForTesting: (@Sendable (Int64) -> Bool)?
    #if DEBUG
    /// Test seam: holds the next copy open until the test lets it go.
    ///
    /// Tests that prove a quick operation can run while a bulk one is in
    /// flight used to copy a large file and race it, which is not a race they
    /// can win: on a cloning filesystem the copy finishes instantly, so under
    /// load the bulk operation was over before the test could look. Holding it
    /// open makes "still running" a fact rather than a hope. Fires once, so the
    /// quick operation the test then performs is not held as well.
    var heavyOperationGateForTesting: (@Sendable () async -> Void)?
    #endif
    #if DEBUG
    /// Test seam: forces every conflict resolution to this choice instead of the
    /// keep-both default, so Replace/Skip paths can be exercised without a dialog.
    var conflictChoiceOverrideForTesting: ConflictChoice?
    /// Test seam used after a Replace destination has been displaced but before
    /// the source move starts. This makes the rollback boundary deterministic.
    var moveReplacementCancellationProbeForTesting: (() -> Bool)?
    /// Forces the same rollback-safe sibling fallback used by mounted volumes
    /// that do not implement Finder Trash.
    var forceLocalDisplacementFallbackForTesting = false
    var missingTrashVolumeForTesting: String?
    var rarExtractionProbeForTesting: (@Sendable (RarExtractionStage, CancelFlag) throws -> Void)?
    #endif

    var pendingCount: Int { pending.count }

    /// True while any file work runs or waits its turn, including quick work and undo beside the queue.
    var hasUnfinishedWork: Bool { hasQueuedWork || quickOperationCount > 0 }
    var hasQueuedWork: Bool { isRunning || !pending.isEmpty }
    private(set) var isStoppingForQuit = false
    var quickOperationCount = 0

    var pending: [QueuedOperation] = []
    var isRunning = false
    var isCancelled = false
    var currentIOCancellable: AnyCancellableTask?
    var currentCancelFlag: CancelFlag?
    var currentProcess: Process?
    var remoteFileProviders: [UUID: any FileProvider] = [:]
    var remoteOperationEndpoints: [UUID: RemoteOperationCoordinator.Endpoint] = [:]
    var acceptedCoordinator: RemoteOperationCoordinator?
    var remoteOperationResults: [UUID: RemoteOperationStore.Snapshot] = [:] {
        didSet {
            NotificationCenter.default.post(name: .remoteOperationResultsChanged, object: nil)
            for (id, snapshot) in remoteOperationResults where oldValue[id] != snapshot {
                onRemoteResultUpdate?(remotePresentation(snapshot))
                let originals = Set(snapshot.items.compactMap { $0.result.intent.reverses?.operation })
                for original in originals {
                    if let saved = remoteOperationResults[original] { onRemoteResultUpdate?(remotePresentation(saved)) }
                }
            }
        }
    }
    var onRemoteResultUpdate: ((RemoteOperationPresentation) -> Void)?
    var activeRemoteResultIDs: Set<UUID> = []
    var currentRemoteResultID: UUID?
    var serverTransfer: ServerTransferProgress?
    var didRestoreRemoteResults = false
    var checkingRemoteResults = false {
        didSet { NotificationCenter.default.post(name: .remoteOperationResultsChanged, object: nil) }
    }
    var remoteRecoveryMessage: String? {
        didSet { NotificationCenter.default.post(name: .remoteOperationResultsChanged, object: nil) }
    }
    var remoteHostNames: [UUID: String] = [:]
    var pausedRemoteHosts: Set<UUID> = []
    var currentRemoteOperationHosts: Set<UUID> = []
    var currentRemoteOperationInterruptedHosts: Set<UUID> = []
    var operationPauseMessage: String?
    private var sshStateObserver: NSObjectProtocol?
    var lastProgressTime: CFAbsoluteTime = 0
    var pendingProgress: FileOperationProgress?
    var progressThrottleWorkItem: DispatchWorkItem?
    var lastFinishedOperation: FileOperation?
    var lastReceivedProgress: FileOperationProgress?

    // MARK: - Fast-lane coordination

    /// Destination paths reserved by an in-flight operation (heavy or fast lane).
    /// Every `uniqueXxxDestination` helper skips reserved paths to prevent name races.
    /// Keyed on `reservationKey`, which does not consult the disk, so the key taken
    /// before an item exists still matches the release taken after it does.
    var reservedDestinations: Set<String> = []

    /// Filesystem paths (standardized) that an active heavy operation is mutating.
    /// Fast-lane classification routes overlapping requests to the heavy lane.
    var activeProtectedPaths: Set<URL> = []

    /// Upper size limit (bytes) for a fast-lane copy/move/duplicate selection.
    static let fastLaneMaxBytes: Int64 = 10 * 1024 * 1024

    /// Upper item-count limit for a fast-lane operation.
    static let fastLaneMaxItems = 20

    // MARK: - Public API

    func registerRemoteFileProvider(_ provider: any FileProvider, for hostID: UUID, displayName: String? = nil,
                                    operationEndpoint: RemoteOperationCoordinator.Endpoint? = nil) {
        remoteFileProviders[hostID] = provider
        remoteHostNames[hostID] = displayName ?? RemoteHostStore.shared.host(id: hostID)?.displayName
        if let operationEndpoint { remoteOperationEndpoints[hostID] = operationEndpoint }
    }

    func unregisterRemoteFileProvider(for hostID: UUID) {
        remoteFileProviders.removeValue(forKey: hostID)
        remoteOperationEndpoints.removeValue(forKey: hostID)
        remoteHostNames.removeValue(forKey: hostID)
        pausedRemoteHosts.remove(hostID)
    }

    @discardableResult
    func copy(items: [URL], to destination: URL, undoManager: UndoManager? = nil) async throws -> [URL] {
        let copied = try await copy(items: items.map(Location.local), to: .local(destination), undoManager: undoManager)
        return copied.map(\.url)
    }

    @discardableResult
    func copy(items rawItems: [Location], to destination: Location, undoManager: UndoManager? = nil) async throws -> [Location] {
        // Counted from the request on, because deciding which way it goes takes time too.
        quickOperationCount += 1
        defer { quickOperationCount -= 1 }
        return try await OperationUndoManager.tracking(undoManager) {
            let items = Self.withoutContainedItems(rawItems)
            if await isFastLaneCandidate(sources: items, destination: destination),
               let sourceURLs = localURLs(from: items),
               case .local(let destinationURL) = destination {
                return try await performFastCopy(items: sourceURLs, to: destinationURL, undoManager: undoManager).map(Location.local)
            }

            guard let sourceURLs = localURLs(from: items), case .local(let destinationURL) = destination else {
                let hostIDs = remoteHostIDs(from: items, destination: destination)
                return try await enqueue(remoteHosts: hostIDs) {
                    return try await self.performRemoteCopy(items: items, to: destination, undoManager: undoManager)
                }
            }
            return try await enqueue {
                try await self.performCopy(items: sourceURLs, to: destinationURL, undoManager: undoManager).map(Location.local)
            }
        }
    }

    func isWindowsDestination(_ destination: Location) -> Bool {
        guard case .remote(let hostID, _) = destination else { return false }
        return remoteFileProviders[hostID] is WindowsRemoteProvider
    }

    @discardableResult
    func move(items: [URL], to destination: URL, undoManager: UndoManager? = nil) async throws -> [URL] {
        let moved = try await move(items: items.map(Location.local), to: .local(destination), undoManager: undoManager)
        return moved.map(\.url)
    }

    @discardableResult
    func move(items rawItems: [Location], to destination: Location, undoManager: UndoManager? = nil) async throws -> [Location] {
        quickOperationCount += 1
        defer { quickOperationCount -= 1 }
        return try await OperationUndoManager.tracking(undoManager) {
            let items = Self.withoutContainedItems(rawItems)
            if await isFastLaneCandidate(sources: items, destination: destination),
               let sourceURLs = localURLs(from: items),
               case .local(let destinationURL) = destination {
                return try await performFastMove(items: sourceURLs, to: destinationURL, undoManager: undoManager).map(Location.local)
            }

            guard let sourceURLs = localURLs(from: items), case .local(let destinationURL) = destination else {
                let hostIDs = remoteHostIDs(from: items, destination: destination)
                return try await enqueue(remoteHosts: hostIDs) {
                    return try await self.performRemoteMove(items: items, to: destination, undoManager: undoManager)
                }
            }
            return try await enqueue {
                try await self.performMove(items: sourceURLs, to: destinationURL, undoManager: undoManager).map(Location.local)
            }
        }
    }

    func delete(items: [URL], undoManager: UndoManager? = nil) async throws {
        try await delete(items: items.map(Location.local), undoManager: undoManager)
    }

    func delete(items rawItems: [Location], undoManager: UndoManager? = nil) async throws {
        quickOperationCount += 1
        defer { quickOperationCount -= 1 }
        try await OperationUndoManager.tracking(undoManager) {
            let items = Self.withoutContainedItems(rawItems)
            if await isFastLaneDeleteCandidate(items),
               let urls = localURLs(from: items) {
                try await performFastDelete(items: urls, undoManager: undoManager)
                return
            }

            guard let urls = localURLs(from: items) else {
                let hostIDs = remoteHostIDs(from: items)
                try await enqueue(remoteHosts: hostIDs) {
                    try await self.performRemoteDelete(items: items, undoManager: undoManager)
                }
                return
            }
            try await enqueue {
                try await self.performDelete(items: urls, undoManager: undoManager)
            }
        }
    }

    /// DANGER: Permanently deletes files with NO recovery.
    /// This method should ONLY be called after explicit user confirmation via a dialog.
    /// NEVER call this from undo handlers, cleanup code, or any automated flow.
    /// Use `delete(items:undoManager:)` instead for trash with undo support.
    func deleteImmediately(items: [URL]) async throws {
        try await deleteImmediately(items: items.map(Location.local))
    }

    /// DANGER: Permanently deletes files with NO recovery.
    /// This method should ONLY be called after explicit user confirmation via a dialog.
    /// NEVER call this from undo handlers, cleanup code, or any automated flow.
    /// Use `delete(items:undoManager:)` instead for trash with undo support.
    func deleteImmediately(items rawItems: [Location]) async throws {
        let items = Self.withoutContainedItems(rawItems)
        // Log every call for debugging - permanent deletion should be rare
        for item in items {
            print("⚠️ PERMANENT DELETE (no recovery): \(item.path)")
        }

        guard let urls = localURLs(from: items) else {
            let hostIDs = remoteHostIDs(from: items)
            try await enqueue(remoteHosts: hostIDs) {
                try await self.performRemoteDeleteImmediately(items: items)
            }
            return
        }

        try await enqueue {
            try await self.performDeleteImmediately(items: urls)
        }
    }

    func rename(item: URL, to newName: String) async throws -> URL {
        try await rename(item: .local(item), to: newName).url
    }

    func rename(item: Location, to newName: String, undoManager: UndoManager? = nil) async throws -> Location {
        return try await OperationUndoManager.tracking(undoManager) {
            guard case .local(let itemURL) = item else {
                return try await enqueue(remoteHosts: [Self.operationHostID(item)]) {
                    try await self.performAcceptedRename(item, name: newName, undoManager: undoManager)
                }
            }

            let destination = itemURL.deletingLastPathComponent().appendingPathComponent(newName)
            let renamed: URL
            if conflictsWithActiveHeavyOperation(sources: [itemURL], destination: destination) {
                renamed = try await enqueue { try await self.performRename(item: itemURL, to: newName) }
            } else {
                renamed = try await performFastRename(item: itemURL, to: newName)
            }
            if let undoManager {
                registerMoveUndo([(renamed, itemURL)], using: undoManager)
                undoManager.setActionName("Rename")
            }
            return .local(renamed)
        }
    }

    func validateSinglePathComponent(_ name: String) throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              trimmed != ".",
              trimmed != "..",
              name.rangeOfCharacter(from: CharacterSet(charactersIn: ":/\0")) == nil else {
            throw FileOperationError.invalidName
        }
    }

    func duplicate(items: [URL], undoManager: UndoManager? = nil) async throws -> [URL] {
        quickOperationCount += 1
        defer { quickOperationCount -= 1 }
        return try await OperationUndoManager.tracking(undoManager) {
            if !conflictsWithActiveHeavyOperation(sources: items, destination: nil),
               await isSmallTransferCandidate(items: items) {
                return try await performFastDuplicate(items: items, undoManager: undoManager)
            }
            return try await enqueue {
                try await self.performDuplicate(items: items, undoManager: undoManager)
            }
        }
    }

    func createFolder(in directory: URL, name: String, undoManager: UndoManager? = nil) async throws -> URL {
        return try await OperationUndoManager.tracking(undoManager) {
            try validateSinglePathComponent(name)
            if !conflictsWithActiveHeavyOperation(sources: [directory], destination: nil) {
                return try await performFastCreateFolder(in: directory, name: name, undoManager: undoManager)
            }
            return try await enqueue {
                try await self.performCreateFolder(in: directory, name: name, undoManager: undoManager)
            }
        }
    }

    @discardableResult
    func createFolder(in directory: Location, name: String, undoManager: UndoManager? = nil) async throws -> Location {
        if isWindowsDestination(directory) { try WindowsPath.validateName(name) }
        try validateSinglePathComponent(name)
        if case .local(let directoryURL) = directory {
            return .local(try await createFolder(in: directoryURL, name: name, undoManager: undoManager))
        }

        return try await OperationUndoManager.tracking(undoManager) {
            return try await enqueue(remoteHosts: remoteHostIDs(from: [directory])) {
                try await self.performProviderCreateFolder(in: directory, name: name, undoManager: undoManager)
            }
        }
    }

    func createFile(in directory: URL, name: String, content: Data = Data(), undoManager: UndoManager? = nil) async throws -> URL {
        return try await OperationUndoManager.tracking(undoManager) {
            try validateSinglePathComponent(name)
            if !conflictsWithActiveHeavyOperation(sources: [directory], destination: nil) {
                return try await performFastCreateFile(in: directory, name: name, content: content, undoManager: undoManager)
            }
            return try await enqueue {
                try await self.performCreateFile(in: directory, name: name, content: content, undoManager: undoManager)
            }
        }
    }

    @discardableResult
    func createFile(in directory: Location, name: String, content: Data = Data(), undoManager: UndoManager? = nil) async throws -> Location {
        if isWindowsDestination(directory) { try WindowsPath.validateName(name) }
        try validateSinglePathComponent(name)
        if case .local(let directoryURL) = directory {
            return .local(try await createFile(in: directoryURL, name: name, content: content, undoManager: undoManager))
        }

        return try await OperationUndoManager.tracking(undoManager) {
            return try await enqueue(remoteHosts: remoteHostIDs(from: [directory])) {
                try await self.performProviderCreateFile(in: directory, name: name, content: content, undoManager: undoManager)
            }
        }
    }

    func duplicateStructure(source: URL, destination: URL, yearSubstitution: (String, String)?) async throws -> URL {
        try await enqueue {
            try await self.performDuplicateStructure(source: source, destination: destination, yearSubstitution: yearSubstitution)
        }
    }

    @discardableResult
    func archive(items: [URL], format: ArchiveFormat, archiveName: String, password: String?,
                 protection: ZipProtection = .strong) async throws -> URL {
        try await archive(items: items.map(Location.local), format: format, archiveName: archiveName, password: password, protection: protection).url
    }

    @discardableResult
    func archive(items: [Location], format: ArchiveFormat, archiveName: String, password: String?,
                 protection: ZipProtection = .strong, undoManager: UndoManager? = nil) async throws -> Location {
        return try await OperationUndoManager.tracking(undoManager) {
            guard let itemURLs = localURLs(from: items) else {
                if let password { try ArchivePasswordValidation.validate(password, format: format) }
                let hostIDs = remoteHostIDs(from: items)
                return try await enqueue(remoteHosts: hostIDs) {
                    try await self.performProviderArchive(
                        items: items,
                        format: format,
                        archiveName: archiveName,
                        password: password,
                        undoManager: undoManager
                    )
                }
            }
            return try await enqueue { () async throws -> Location in
                let archive: URL
                do {
                    archive = try await self.performArchive(items: itemURLs, format: format, archiveName: archiveName,
                                                            password: password, protection: protection)
                } catch FileOperationError.archiveProcessFailed(let detail) {
                    throw FileOperationError.archiveCreationFailed(FileProblem.archive(detail, creating: true, name: archiveName))
                }
                if let undoManager {
                    self.registerTrash([archive], using: undoManager, change: "archive")
                    undoManager.setActionName("Create Archive")
                }
                return .local(archive)
            }
        }
    }

    @discardableResult
    func extract(
        archive: URL,
        password: String? = nil,
        undoManager: UndoManager? = nil
    ) async throws -> URL {
        try await extract(
            archive: .local(archive),
            password: password,
            undoManager: undoManager
        ).url
    }

    @discardableResult
    func extract(
        archive: Location,
        password: String? = nil,
        undoManager: UndoManager? = nil,
        onRarParts: (([Location]) -> Void)? = nil
    ) async throws -> Location {
        return try await OperationUndoManager.tracking(undoManager) {
            guard case .local(let archiveURL) = archive else {
                let hostIDs = remoteHostIDs(from: [archive])
                return try await enqueue(remoteHosts: hostIDs) {
                    do {
                        return try await self.performProviderExtract(archive: archive, password: password,
                            undoManager: undoManager, onRarParts: onRarParts)
                    } catch {
                        throw Self.extractionError(error, archive: URL(fileURLWithPath: archive.path))
                    }
                }
            }
            return try await enqueue { () async throws -> Location in
                do {
                    let extracted = try await self.performExtract(archive: archiveURL, password: password,
                        undoManager: undoManager, onRarParts: onRarParts)
                    return .local(extracted)
                } catch {
                    throw Self.extractionError(error, archive: archiveURL)
                }
            }
        }
    }

    static func extractionError(_ error: Error, archive: URL) -> Error {
        if ArchiveFormat.detect(from: archive) == .rar { return RarExtractionDiagnostics.map(error) }
        guard case FileOperationError.extractionDiagnostic(let message) = error else { return error }
        let diagnostic = message.lowercased()
        let damage = [
            "end-of-central-directory", "cannot open the file as", "can not open the file as",
            "is not archive", "is not an archive", "unrecognized archive format", "not in gzip format",
            "unexpected end of archive", "truncated archive", "damaged archive", "headers error",
            "not a bzip2 file", "file format not recognized", "not a zip file", "not a valid archive"
        ]
        FileProblem.log(message)
        guard damage.contains(where: { diagnostic.contains($0) }) else {
            return FileOperationError.archiveExtractionFailed(FileProblem.archive(message, creating: false, name: archive.lastPathComponent))
        }
        return FileOperationError.archiveExtractionFailed("“\(archive.lastPathComponent)” is damaged or is not an archive.")
    }

    func carryOnAfterStop() {
        isStoppingForQuit = false
    }

    /// Stops the running operation and turns down the waiting ones, so each can clean up after itself.
    func stopForQuit() {
        isStoppingForQuit = true
        cancelCurrentOperation()
    }

    func cancelCurrentOperation() {
        isCancelled = true
        currentCancelFlag?.cancel()
        currentProcess?.terminate()
        currentIOCancellable?.cancel()
    }

    func presentError(_ error: Error) {
        if isRunningTests {
            // A blocking modal here would deadlock a headless test run: the test sits on the
            // main actor awaiting the very work whose failure this reports. Surface it to the
            // log instead of presenting UI, mirroring resolveConflict's test guard.
            FileProblem.log(String(reflecting: error))
            return
        }

        if let operationError = error as? FileOperationError {
            switch operationError {
            case .cancelled, .archivePasswordRequired:
                // Cancellation is silent; a required archive password is handled by the caller.
                return
            case let .partialFailure(_, failed):
                presentPartialFailure(failed)
                return
            default:
                break
            }
        }

        let presentation = Self.errorPresentation(for: error)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = presentation.title
        alert.informativeText = presentation.body
        alert.addButton(withTitle: "OK")
        alert.runErrorModal()
    }

    private func presentPartialFailure(_ failed: [(URL, Error)]) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        let messages = failed.map { url, error in
            let text = Self.errorPresentation(for: error).title
            return text.contains(url.lastPathComponent) ? text : "“\(url.lastPathComponent)” - \(text)"
        }
        if messages.count == 1 {
            alert.messageText = messages[0]
            alert.addButton(withTitle: "OK")
            alert.runErrorModal()
            return
        }
        alert.messageText = "Detours couldn’t finish changing \(failed.count) items."
        alert.informativeText = messages.first ?? ""
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Show Details")
        if alert.runErrorModal() == .alertSecondButtonReturn {
            let detail = NSAlert()
            detail.messageText = "Files to check before trying again"
            detail.informativeText = messages.joined(separator: "\n")
            detail.addButton(withTitle: "OK")
            detail.runErrorModal()
        }
    }

    static func errorPresentation(for error: Error) -> (title: String, body: String) {
        if case FileOperationError.unknown(let inner) = error { return errorPresentation(for: inner) }
        if let batch = error as? RemoteBatchFailure {
            return (batch.presentation.summary, batch.failureReason ?? "")
        }
        if let invalid = error as? WindowsNameError {
            return (invalid.localizedDescription, invalid.recoverySuggestion ?? "")
        }
        return (FileProblem.message(error, changing: true), "")
    }
}
