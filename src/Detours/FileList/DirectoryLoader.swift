import Foundation
import os.log

private let logger = Logger(subsystem: "com.detours", category: "directoryloader")

private final class DirectoryLoadRace: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<[LoadedFileEntry], any Error>?
    private var pendingResult: Result<[LoadedFileEntry], any Error>?
    private var tasks: [Task<Void, Never>] = []
    private var completed = false

    func install(_ continuation: CheckedContinuation<[LoadedFileEntry], any Error>) {
        lock.lock()
        if completed, let result = pendingResult {
            pendingResult = nil
            lock.unlock()
            continuation.resume(with: result)
        } else {
            self.continuation = continuation
            lock.unlock()
        }
    }

    func setTasks(_ tasks: [Task<Void, Never>]) {
        lock.lock()
        if !completed {
            self.tasks = tasks
            lock.unlock()
        } else {
            lock.unlock()
            tasks.forEach { $0.cancel() }
        }
    }

    func resolve(_ result: Result<[LoadedFileEntry], any Error>) {
        lock.lock()
        guard !completed else {
            lock.unlock()
            return
        }
        completed = true
        let continuation = self.continuation
        self.continuation = nil
        if continuation == nil {
            pendingResult = result
        }
        let tasks = self.tasks
        self.tasks.removeAll()
        lock.unlock()

        tasks.forEach { $0.cancel() }
        continuation?.resume(with: result)
    }
}

// MARK: - DirectoryLoadError

enum DirectoryLoadError: Error, Equatable {
    case timeout
    case cancelled
    case accessDenied
    case notFound
    case disconnected
    case other(String)
}

// MARK: - LoadedFileEntry

struct LoadedFileEntry: Sendable {
    let location: Location
    let url: URL
    let name: String
    let isDirectory: Bool
    let isPackage: Bool
    let isAliasFile: Bool
    let isSymbolicLink: Bool
    let isReadable: Bool
    let isHidden: Bool
    let fileSize: Int64?
    let contentModificationDate: Date
    let ubiquitousItemIsShared: Bool
    let ubiquitousSharedItemCurrentUserRole: URLUbiquitousSharedItemRole?
    let ubiquitousSharedItemOwnerNameComponents: PersonNameComponents?
    let ubiquitousItemDownloadingStatus: URLUbiquitousItemDownloadingStatus?
    let ubiquitousItemIsDownloading: Bool
    /// Display-only metadata produced by composed listings such as iCloud's
    /// synthetic Shared row. Provider listings leave these nil/false.
    let displaySharedRole: SharedItemRole?
    let isVirtualSharedFolder: Bool
    let displayICloudStatus: ICloudStatus?

    static func stableModificationDate(resourceDate: Date?, fileAttributeDate: Date?) -> Date {
        resourceDate ?? fileAttributeDate ?? .distantPast
    }

    private static func modificationDate(for url: URL, resourceValues: URLResourceValues?) -> Date {
        if let resourceDate = resourceValues?.contentModificationDate {
            return stableModificationDate(resourceDate: resourceDate, fileAttributeDate: nil)
        }
        let fileAttributes: [FileAttributeKey: Any]? = try? FileManager.default.attributesOfItem(
            atPath: url.path
        )
        let fileAttributeDate = fileAttributes?[FileAttributeKey.modificationDate] as? Date
        return stableModificationDate(
            resourceDate: nil,
            fileAttributeDate: fileAttributeDate
        )
    }

    init(url: URL, resourceValues values: URLResourceValues?) {
        let isSymbolicLink = values?.isSymbolicLink ?? false
        let isAliasFile = values?.isAliasFile ?? false
        let isDirectory: Bool = {
            if values?.isDirectory == true {
                return true
            }
            if isSymbolicLink || isAliasFile {
                var dir: ObjCBool = false
                if FileManager.default.fileExists(atPath: url.path, isDirectory: &dir) {
                    return dir.boolValue
                }
            }
            return false
        }()

        self.location = .local(url)
        self.url = url
        self.name = values?.localizedName ?? url.lastPathComponent
        self.isDirectory = isDirectory
        self.isPackage = values?.isPackage ?? false
        self.isAliasFile = isAliasFile
        self.isSymbolicLink = isSymbolicLink
        self.isReadable = values?.isReadable ?? true
        self.isHidden = values?.isHidden ?? url.lastPathComponent.hasPrefix(".")
        self.fileSize = isDirectory ? nil : values?.fileSize.map { Int64($0) }
        self.contentModificationDate = Self.modificationDate(for: url, resourceValues: values)
        self.ubiquitousItemIsShared = values?.ubiquitousItemIsShared ?? false
        self.ubiquitousSharedItemCurrentUserRole = values?.ubiquitousSharedItemCurrentUserRole
        self.ubiquitousSharedItemOwnerNameComponents = values?.ubiquitousSharedItemOwnerNameComponents
        self.ubiquitousItemDownloadingStatus = values?.ubiquitousItemDownloadingStatus
        self.ubiquitousItemIsDownloading = values?.ubiquitousItemIsDownloading ?? false
        self.displaySharedRole = nil
        self.isVirtualSharedFolder = false
        self.displayICloudStatus = nil
    }

    init(
        location: Location? = nil,
        url: URL,
        name: String,
        isDirectory: Bool,
        isPackage: Bool = false,
        isAliasFile: Bool = false,
        isSymbolicLink: Bool = false,
        isReadable: Bool = true,
        isHidden: Bool = false,
        fileSize: Int64? = nil,
        contentModificationDate: Date = Date(),
        ubiquitousItemIsShared: Bool = false,
        ubiquitousSharedItemCurrentUserRole: URLUbiquitousSharedItemRole? = nil,
        ubiquitousSharedItemOwnerNameComponents: PersonNameComponents? = nil,
        ubiquitousItemDownloadingStatus: URLUbiquitousItemDownloadingStatus? = nil,
        ubiquitousItemIsDownloading: Bool = false,
        displaySharedRole: SharedItemRole? = nil,
        isVirtualSharedFolder: Bool = false,
        displayICloudStatus: ICloudStatus? = nil
    ) {
        self.location = location ?? .local(url)
        self.url = url
        self.name = name
        self.isDirectory = isDirectory
        self.isPackage = isPackage
        self.isAliasFile = isAliasFile
        self.isSymbolicLink = isSymbolicLink
        self.isReadable = isReadable
        self.isHidden = isHidden
        self.fileSize = fileSize
        self.contentModificationDate = contentModificationDate
        self.ubiquitousItemIsShared = ubiquitousItemIsShared
        self.ubiquitousSharedItemCurrentUserRole = ubiquitousSharedItemCurrentUserRole
        self.ubiquitousSharedItemOwnerNameComponents = ubiquitousSharedItemOwnerNameComponents
        self.ubiquitousItemDownloadingStatus = ubiquitousItemDownloadingStatus
        self.ubiquitousItemIsDownloading = ubiquitousItemIsDownloading
        self.displaySharedRole = displaySharedRole
        self.isVirtualSharedFolder = isVirtualSharedFolder
        self.displayICloudStatus = displayICloudStatus
    }

    init(fileItem: FileItem) {
        self.init(
            location: fileItem.location,
            url: fileItem.url,
            name: fileItem.name,
            isDirectory: fileItem.isDirectory,
            isPackage: fileItem.isPackage,
            isAliasFile: fileItem.isAliasFile,
            isSymbolicLink: fileItem.isSymbolicLink,
            isReadable: fileItem.isReadable,
            isHidden: fileItem.isHiddenFile,
            fileSize: fileItem.size,
            contentModificationDate: fileItem.dateModified,
            displaySharedRole: fileItem.sharedRole,
            isVirtualSharedFolder: fileItem.isVirtualSharedFolder,
            displayICloudStatus: fileItem.iCloudStatus
        )
    }
}

// MARK: - DirectoryLoader

actor DirectoryLoader {
    static let shared = DirectoryLoader()
    typealias EnumerationHook = @Sendable () throws -> Void

    private static let baseResourceKeys: [URLResourceKey] = [
        .isDirectoryKey,
        .isPackageKey,
        .isAliasFileKey,
        .isSymbolicLinkKey,
        .isHiddenKey,
        .fileSizeKey,
        .contentModificationDateKey,
    ]

    private static let localResourceKeys: [URLResourceKey] = [
        .localizedNameKey,
    ]

    private static let iCloudResourceKeys: [URLResourceKey] = [
        .ubiquitousItemIsSharedKey,
        .ubiquitousSharedItemCurrentUserRoleKey,
        .ubiquitousSharedItemOwnerNameComponentsKey,
        .ubiquitousItemDownloadingStatusKey,
        .ubiquitousItemIsDownloadingKey,
    ]

    /// Returns appropriate resource keys based on volume type.
    /// Network volumes get minimal keys (no localizedName, no iCloud).
    /// iCloud paths get iCloud-specific keys.
    /// Local volumes get localizedName for display names.
    static func resourceKeys(for url: URL) -> [URLResourceKey] {
        if VolumeMonitor.isNetworkVolume(url) {
            return baseResourceKeys
        }

        let mobileDocsPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Mobile Documents").path
        if url.path.isPath(atOrBelow: mobileDocsPath) {
            return baseResourceKeys + localResourceKeys + iCloudResourceKeys
        }
        return baseResourceKeys + localResourceKeys
    }

    private let operationQueue: OperationQueue
    private let enumerationHook: EnumerationHook?

    init(enumerationHook: EnumerationHook? = nil) {
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 4
        queue.qualityOfService = .userInitiated
        self.operationQueue = queue
        self.enumerationHook = enumerationHook
    }

    func loadDirectory(
        _ url: URL,
        showHidden: Bool,
        timeout: Duration = .seconds(15)
    ) async throws -> [LoadedFileEntry] {
        try Task.checkCancellation()
        let race = DirectoryLoadRace()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                race.install(continuation)
                let enumerationTask = Task {
                    do {
                        let entries = try await self.enumerateDirectory(url, showHidden: showHidden)
                        race.resolve(.success(entries))
                    } catch {
                        race.resolve(.failure(error))
                    }
                }
                let timeoutTask = Task {
                    do {
                        try await Task.sleep(for: timeout)
                        race.resolve(.failure(DirectoryLoadError.timeout))
                    } catch {
                        // The other side of the race completed first.
                    }
                }
                race.setTasks([enumerationTask, timeoutTask])
            }
        } onCancel: {
            race.resolve(.failure(DirectoryLoadError.cancelled))
        }
    }

    func loadChildren(
        _ url: URL,
        showHidden: Bool,
        timeout: Duration = .seconds(15)
    ) async throws -> [LoadedFileEntry] {
        try await loadDirectory(url, showHidden: showHidden, timeout: timeout)
    }

    /// Query Spotlight for files/folders that are shared via iCloud.
    /// This surfaces owner shares that may not appear as top-level CloudDocs children.
    func loadSpotlightSharedItems(showHidden: Bool) async throws -> [LoadedFileEntry] {
        try await withCheckedThrowingContinuation { continuation in
            let keys = Set(Self.baseResourceKeys + Self.localResourceKeys + Self.iCloudResourceKeys)
            operationQueue.addOperation {
                do {
                    let process = Process()
                    process.executableURL = URL(fileURLWithPath: "/usr/bin/mdfind")
                    process.arguments = ["kMDItemIsShared == 1"]

                    let outputPipe = Pipe()
                    process.standardOutput = outputPipe
                    process.standardError = FileHandle.nullDevice

                    try process.run()
                    process.waitUntilExit()

                    guard process.terminationStatus == 0 else {
                        continuation.resume(returning: [])
                        return
                    }

                    let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
                    guard let output = String(data: outputData, encoding: .utf8) else {
                        continuation.resume(returning: [])
                        return
                    }

                    var entries: [LoadedFileEntry] = []
                    var seenPaths: Set<String> = []

                    for rawLine in output.split(whereSeparator: \.isNewline) {
                        let path = String(rawLine).trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !path.isEmpty else { continue }

                        let url = URL(fileURLWithPath: path).standardizedFileURL
                        if !showHidden, url.lastPathComponent.hasPrefix(".") {
                            continue
                        }

                        let values = try? url.resourceValues(forKeys: keys)
                        guard values?.ubiquitousItemIsShared == true else {
                            continue
                        }

                        let dedupeKey = url.resolvingSymlinksInPath()
                            .standardizedFileURL
                            .path
                            .precomposedStringWithCanonicalMapping
                        guard seenPaths.insert(dedupeKey).inserted else {
                            continue
                        }

                        entries.append(LoadedFileEntry(url: url, resourceValues: values))
                    }

                    logger.info("Spotlight shared items found \(entries.count) entries")
                    continuation.resume(returning: entries)
                } catch {
                    continuation.resume(throwing: DirectoryLoadError.other(FileProblem.message(error, action: "show shared files")))
                }
            }
        }
    }

    private func enumerateDirectory(
        _ url: URL,
        showHidden: Bool
    ) async throws -> [LoadedFileEntry] {
        try await withCheckedThrowingContinuation { continuation in
            let keys = Self.resourceKeys(for: url)
            let enumerationHook = self.enumerationHook
            operationQueue.addOperation {
                do {
                    try enumerationHook?()
                    if Task.isCancelled {
                        throw DirectoryLoadError.cancelled
                    }

                    var options: FileManager.DirectoryEnumerationOptions = []
                    if !showHidden {
                        options.insert(.skipsHiddenFiles)
                    }

                    let contents = try FileManager.default.contentsOfDirectory(
                        at: url,
                        includingPropertiesForKeys: keys,
                        options: options
                    )

                    // Always clear the NSURL resource value cache before reading.
                    // The process-level cache can hold stale sizes when files are
                    // modified between directory loads (e.g. a copy that finishes
                    // after the first FSEvents-triggered reload).
                    // Use NSURL directly to ensure cache is cleared at the
                    // reference level, not just on a Swift URL struct copy.
                    let entries = contents.map { fileURL -> LoadedFileEntry in
                        (fileURL as NSURL).removeAllCachedResourceValues()
                        let values = try? fileURL.resourceValues(forKeys: Set(keys))
                        return LoadedFileEntry(url: fileURL, resourceValues: values)
                    }

                    if Task.isCancelled {
                        throw DirectoryLoadError.cancelled
                    }
                    continuation.resume(returning: entries)
                } catch let error as DirectoryLoadError {
                    continuation.resume(throwing: error)
                } catch let error as NSError {
                    let isNetwork = VolumeMonitor.isNetworkVolume(url)
                    if error.domain == NSCocoaErrorDomain {
                        switch error.code {
                        case NSFileReadNoPermissionError:
                            continuation.resume(throwing: DirectoryLoadError.accessDenied)
                        case NSFileReadNoSuchFileError, NSFileNoSuchFileError:
                            continuation.resume(throwing: isNetwork ? DirectoryLoadError.disconnected : DirectoryLoadError.notFound)
                        default:
                            continuation.resume(throwing: DirectoryLoadError.other(FileProblem.message(error, action: "open", name: url.lastPathComponent)))
                        }
                    } else if error.domain == NSPOSIXErrorDomain {
                        switch error.code {
                        case 1: // EPERM
                            continuation.resume(throwing: DirectoryLoadError.accessDenied)
                        case 13: // EACCES
                            continuation.resume(throwing: DirectoryLoadError.accessDenied)
                        case 2: // ENOENT
                            continuation.resume(throwing: isNetwork ? DirectoryLoadError.disconnected : DirectoryLoadError.notFound)
                        default:
                            continuation.resume(throwing: DirectoryLoadError.other(FileProblem.message(error, action: "open", name: url.lastPathComponent)))
                        }
                    } else {
                        continuation.resume(throwing: DirectoryLoadError.other(FileProblem.message(error, action: "open", name: url.lastPathComponent)))
                    }
                }
            }
        }
    }

    /// Returns true if the URL resides on a removable/external volume
    /// (e.g. SD card, USB drive). Used to decide whether to clear the
    /// NSURL resource value cache before reading file metadata.
    nonisolated static func isRemovableVolume(_ url: URL) -> Bool {
        do {
            let values = try url.resourceValues(forKeys: [
                .volumeIsRemovableKey,
                .volumeIsEjectableKey,
                .volumeIsInternalKey,
            ])
            if values.volumeIsRemovable == true || values.volumeIsEjectable == true {
                return true
            }
            if values.volumeIsInternal == false {
                return true
            }
            return false
        } catch {
            return false
        }
    }
}
