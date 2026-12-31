import DetoursProcess
import Foundation

enum RemoteFileProviderError: Error, Equatable, LocalizedError {
    case expectedRemote(Location)
    case invalidResponse(String)
    case explanation(String)
    case notFound
    case permissionDenied

    static func denied(_ location: Location) -> Self {
        .explanation("You don’t have permission to open “\(location.lastPathComponent)”.")
    }

    var errorDescription: String? {
        switch self {
        case .expectedRemote:
            return "Choose a file or folder on the server."
        case .explanation(let message):
            return message
        case .invalidResponse(let message):
            FileProblem.log(message)
            if message == "Unsupported server kind." {
                return "Detours can’t connect to this type of server. Ask whether a network share is available."
            }
            return "Couldn’t check the result on the server. Reconnect and check the files before trying again."
        case .notFound:
            return "The file or folder no longer exists on the server. Refresh the folder and try again."
        case .permissionDenied:
            return "You don’t have permission to open this item."
        }
    }
}

protocol RemoteRPCClient: Sendable {
    func send(_ message: RPCMessage) async throws -> [Data]
}

actor SSHRemoteRPCClient: RemoteRPCClient {
    private struct PendingResponse {
        var assembler = RPCResponseAssembler()
        let continuation: CheckedContinuation<[Data], Error>
        var sender: Task<Void, Never>?
        var deadline: Task<Void, Never>?
        var progress: RemoteMeasuredProgress?
        var countsFindMatches = false
        var measured: UInt64 = 0
    }

    private let connection: SSHConnection
    private var nextRequestID: UInt64 = 1
    private var pendingResponses: [UInt64: PendingResponse] = [:]
    private var eventHandler: (@Sendable (RPCEnvelope) -> Void)?
    private var readerTask: Task<Void, Never>?
    private var readerGeneration: UInt64 = 0
    private var readerStreamGeneration: UInt64?
    private var failureHandler: (@Sendable (Error) async -> Void)?

    init(connection: SSHConnection) {
        self.connection = connection
    }

    deinit {
        readerTask?.cancel()
    }

    func setEventHandler(_ handler: @escaping @Sendable (RPCEnvelope) -> Void) async {
        await startReaderIfNeeded()
        eventHandler = handler
    }

    func setFailureHandler(_ handler: @escaping @Sendable (Error) async -> Void) {
        failureHandler = handler
    }

    func prepareForReconnect() {
        readerGeneration += 1
        readerTask?.cancel()
        readerTask = nil
        readerStreamGeneration = nil
        failAllResponses(CancellationError())
    }

    func send(_ message: RPCMessage) async throws -> [Data] {
        try Task.checkCancellation()
        let started = RemoteTimingLog.start()
        defer { RemoteTimingLog.mark("rpc", since: started, "type=\(message.messageType)") }
        let requestID = nextRequestID
        nextRequestID += 1

        let envelope = RPCEnvelope(
            id: requestID,
            kind: .request,
            messageType: message.messageType,
            sequence: 0,
            isFinal: true,
            payload: try message.binaryEncoded()
        )

        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                guard !Task.isCancelled else { continuation.resume(throwing: CancellationError()); return }
                let progress: RemoteMeasuredProgress?
                switch message {
                case .download, .find, .folderSize, .gitStatus: progress = RemoteMeasuredProgress()
                default: progress = nil
                }
                var pending = PendingResponse(continuation: continuation, progress: progress)
                if case .find = message { pending.countsFindMatches = true }
                pendingResponses[requestID] = pending
                let sender = Task {
                    do {
                        try Task.checkCancellation()
                        try await connection.send(envelope)
                        RemoteTimingLog.mark("rpc written", since: started, "type=\(message.messageType)")
                        await self.startReaderIfNeeded()
                        RemoteTimingLog.mark("rpc reader ready", since: started, "type=\(message.messageType)")
                    } catch {
                        self.failResponse(id: requestID, error: error)
                    }
                }
                pendingResponses[requestID]?.sender = sender
                pendingResponses[requestID]?.deadline = Task {
                    do {
                        if let progress {
                            while !Task.isCancelled {
                                try await Task.sleep(for: .milliseconds(250))
                                try progress.check()
                            }
                        } else {
                            try await Task.sleep(for: .seconds(10))
                            self.failResponse(id: requestID, error: RemoteProcessWorkerError.timedOut)
                        }
                    } catch is CancellationError {} catch { self.failResponse(id: requestID, error: error) }
                }
            }
        } onCancel: {
            Task { await self.failResponse(id: requestID, error: CancellationError()) }
        }
    }

    private func readResponses(generation: UInt64) async {
        defer {
            if readerGeneration == generation {
                readerTask = nil
                readerStreamGeneration = nil
            }
        }

        while !Task.isCancelled {
            do {
                let envelope = try await connection.receive()
                guard readerGeneration == generation else { return }
                receive(envelope)
            } catch {
                if readerGeneration == generation {
                    let reason = await connection.failureReason(for: error)
                    guard readerGeneration == generation else { return }
                    let failure = RemoteHostSessionError.failed(reason)
                    failAllResponses(failure)
                    await failureHandler?(failure)
                }
                return
            }
        }
    }

    private func startReaderIfNeeded() async {
        let streamGeneration = await connection.currentStreamGeneration()
        if readerTask != nil, readerStreamGeneration == streamGeneration {
            return
        }
        readerGeneration += 1
        let generation = readerGeneration
        readerTask?.cancel()
        readerStreamGeneration = streamGeneration
        readerTask = Task { [weak self] in
            await self?.readResponses(generation: generation)
        }
    }

    private func receive(_ envelope: RPCEnvelope) {
        if envelope.kind == .event {
            eventHandler?(envelope)
            return
        }

        guard var pending = pendingResponses[envelope.id] else { return }
        if envelope.kind == .error {
            completeResponse(id: envelope.id, result: .failure(Self.decodeError(envelope.payload)))
            return
        }

        if let progress = pending.progress, envelope.kind == .response {
            let measured: UInt64
            if pending.countsFindMatches {
                do { measured = UInt64(try RemoteFindCodec.decode(envelope.payload).count) } catch {
                    completeResponse(id: envelope.id, result: .failure(error))
                    return
                }
            } else { measured = UInt64(envelope.payload.count) }
            pending.measured += measured
            progress.record(pending.measured)
        }

        if let assembled = pending.assembler.receive(envelope) {
            completeResponse(id: envelope.id, result: .success(assembled.chunks))
        } else {
            pendingResponses[envelope.id] = pending
        }
    }

    private func completeResponse(id: UInt64, result: Result<[Data], Error>) {
        guard let response = pendingResponses.removeValue(forKey: id) else { return }
        response.deadline?.cancel()
        response.continuation.resume(with: result)
    }

    private func failResponse(id: UInt64, error: Error) {
        pendingResponses[id]?.sender?.cancel()
        completeResponse(id: id, result: .failure(error))
    }

    private func failAllResponses(_ error: Error) {
        let responses = pendingResponses
        pendingResponses.removeAll()
        for response in responses.values {
            response.deadline?.cancel()
            response.sender?.cancel()
            response.continuation.resume(throwing: error)
        }
    }

    static func decodeError(_ payload: Data) -> RemoteFileProviderError {
        var reader = RPCBinaryReader(data: payload)
        if let message = try? reader.readString(), !message.isEmpty {
            if message == "notFound" {
                return .notFound
            }
            if message == "permissionDenied" { return .permissionDenied }
            if message.contains("Error Domain=") {
                FileProblem.log(message)
                return .invalidResponse("The server couldn’t complete the file operation.")
            }
            return .invalidResponse(message)
        }
        return .invalidResponse("The remote server reported an error.")
    }

    #if DEBUG
    func simulateReaderForTesting(streamGeneration: UInt64) {
        readerTask = Task {
            do {
                try await Task.sleep(nanoseconds: 10_000_000_000)
            } catch {}
        }
        readerStreamGeneration = streamGeneration
    }

    func readerStateForTesting() -> (generation: UInt64, streamGeneration: UInt64?, hasReaderTask: Bool) {
        (readerGeneration, readerStreamGeneration, readerTask != nil)
    }
    #endif
}

struct RemoteFileEntry: Equatable, Sendable {
    let path: RemotePath
    let name: Data
    let isDirectory: Bool
    let isPackage: Bool
    let isAliasFile: Bool
    let isSymbolicLink: Bool
    let isReadable: Bool
    let isHidden: Bool
    let fileSize: Int64?
    let contentModificationDate: Date

    init(
        path: RemotePath,
        name: Data,
        isDirectory: Bool,
        isPackage: Bool = false,
        isAliasFile: Bool = false,
        isSymbolicLink: Bool = false,
        isReadable: Bool = true,
        isHidden: Bool = false,
        fileSize: Int64? = nil,
        contentModificationDate: Date = Date()
    ) {
        self.path = path
        self.name = name
        self.isDirectory = isDirectory
        self.isPackage = isPackage
        self.isAliasFile = isAliasFile
        self.isSymbolicLink = isSymbolicLink
        self.isReadable = isReadable
        self.isHidden = isHidden
        self.fileSize = fileSize
        self.contentModificationDate = contentModificationDate
    }

    func loadedEntry(hostID: UUID) -> LoadedFileEntry {
        let pathString = path.lossyDisplayString
        return LoadedFileEntry(
            location: .remote(hostID: hostID, path: pathString),
            // `isDirectory` matters far more than it looks: without it, building
            // a file URL stats the path to find out, and a remote path such as
            // /home/... sends that stat through the local automounter, which
            // costs about twelve milliseconds every time. Supplying it keeps the
            // conversion in memory, where a path that exists on another machine
            // belongs. Always false, so every URL built from a remote path
            // compares equal to every other built the same way.
            url: URL(fileURLWithPath: pathString, isDirectory: false),
            // Remote names are byte-exact on the wire; decoding for display is intentionally lossy.
            // swiftlint:disable:next optional_data_string_conversion
            name: String(decoding: name, as: UTF8.self),
            isDirectory: isDirectory,
            isPackage: isPackage,
            isAliasFile: isAliasFile,
            isSymbolicLink: isSymbolicLink,
            isReadable: isReadable,
            isHidden: isHidden,
            fileSize: fileSize,
            contentModificationDate: contentModificationDate
        )
    }
}

struct RemotePathListResponse: Equatable, Sendable {
    let paths: [RemotePath]
}

/// A single name-search hit: a byte-exact remote path plus whether it is a directory.
/// The wire shape (count, then per-match length-prefixed path bytes + is-directory bool)
/// is mirrored byte-for-byte by the server's FindOperations encoder.
struct RemoteFindMatch: Equatable, Sendable {
    let path: RemotePath
    let isDirectory: Bool
}

enum RemoteFindCodec {
    static func encode(_ matches: [RemoteFindMatch]) -> Data {
        var writer = RPCBinaryWriter()
        writer.writeUInt32(UInt32(matches.count))
        for match in matches {
            writer.writeData(match.path.bytes)
            writer.writeBool(match.isDirectory)
        }
        return writer.data
    }

    static func decode(_ data: Data) throws -> [RemoteFindMatch] {
        var reader = RPCBinaryReader(data: data)
        let count = try reader.readBoundedCount(minimumBytesPerElement: 5)
        var matches: [RemoteFindMatch] = []
        matches.reserveCapacity(count)
        for _ in 0..<count {
            let path = RemotePath(bytes: try reader.readData())
            let isDirectory = try reader.readBool()
            matches.append(RemoteFindMatch(path: path, isDirectory: isDirectory))
        }
        try reader.requireComplete()
        return matches
    }
}

actor RemoteFileProvider: FileProvider {
    let hostID: UUID

    let rpcClient: RemoteRPCClient
    let transferChannel: RemoteTransferChannel
    private let watcherClient: RemoteWatcherClient?
    private let searchChannel: RemoteSearchChannel?
    private var watchers: [FileProviderWatch: UUID] = [:]
    var rawPaths: [Location: RemotePath] = [:]

    init(
        hostID: UUID,
        rpcClient: RemoteRPCClient,
        transferChannel: RemoteTransferChannel,
        watcherClient: RemoteWatcherClient? = nil,
        searchChannel: RemoteSearchChannel? = nil
    ) {
        self.hostID = hostID
        self.rpcClient = rpcClient
        self.transferChannel = transferChannel
        self.watcherClient = watcherClient
        self.searchChannel = searchChannel
    }

    nonisolated func searchContents(_ request: FolderSearchRequest) -> FolderSearchStream {
        FolderSearchStream { continuation in
            let task = Task {
                do {
                    guard let searchChannel else { throw FileProviderError.unsupportedOperation("Find in Files") }
                    let path = try await remotePath(from: request.root)
                    let wire = ContentSearchRequest(root: path.bytes, query: request.query, includeHidden: request.includeHidden)
                    for try await batch in searchChannel.contents(wire) {
                        try Task.checkCancellation()
                        let events = batch.map(request.event)
                        await rememberPaths(events)
                        continuation.yield(events)
                    }
                    continuation.finish()
                } catch { continuation.finish(throwing: error) }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func rememberPaths(_ events: [FolderSearchEvent]) {
        for event in events {
            if let location = event.location, let path = event.event.match?.path {
                rawPaths[location] = RemotePath(bytes: path)
            }
        }
    }

    nonisolated func find(query: String, cap: Int) -> AsyncThrowingStream<[FoundItem], Error> {
        let hostID = self.hostID
        let rpcClient = self.rpcClient

        // Preferred path: a dedicated, killable search process that streams matches as they are found
        // and never blocks the persistent connection.
        if let searchChannel {
            return AsyncThrowingStream { continuation in
                let task = Task {
                    do {
                        for try await batch in searchChannel.search(query: Data(query.utf8), cap: Int64(cap)) {
                            try Task.checkCancellation()
                            continuation.yield(batch.map { match in
                                FoundItem(
                                    location: .remote(hostID: hostID, path: match.path.lossyDisplayString),
                                    isDirectory: match.isDirectory
                                )
                            })
                        }
                        continuation.finish()
                    } catch {
                        continuation.finish(throwing: error)
                    }
                }
                continuation.onTermination = { _ in task.cancel() }
            }
        }

        // Fallback (e.g. tests without a search channel): one-shot find over the shared RPC connection.
        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let chunks = try await rpcClient.send(.find(query: Data(query.utf8), cap: Int64(cap)))
                    for chunk in chunks {
                        let items = try RemoteFindCodec.decode(chunk).map { match in
                            FoundItem(
                                location: .remote(hostID: hostID, path: match.path.lossyDisplayString),
                                isDirectory: match.isDirectory
                            )
                        }
                        if !items.isEmpty {
                            continuation.yield(items)
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    func list(_ location: Location, showHidden: Bool) async throws -> [LoadedFileEntry] {
        let started = RemoteTimingLog.start()
        RemoteTimingLog.mark("list enter provider")
        var entries: [LoadedFileEntry] = []
        for try await chunk in listChunks(location, showHidden: showHidden) {
            entries.append(contentsOf: chunk)
        }
        RemoteTimingLog.mark("list leave provider", since: started, "entries=\(entries.count)")
        return entries
    }

    func listChunks(_ location: Location, showHidden: Bool) -> AsyncThrowingStream<[LoadedFileEntry], Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    let started = RemoteTimingLog.start()
                    let chunks = try await rpcClient.send(.list(path: remotePath(from: location), showHidden: showHidden))
                    RemoteTimingLog.mark("list rpc returned", since: started)
                    for chunk in chunks {
                        let entries = try Self.decodeFileEntries(chunk).map { entry in
                            self.loadedEntry(entry)
                        }
                        continuation.yield(entries)
                    }
                    RemoteTimingLog.mark("list decoded", since: started)
                    continuation.finish()
                } catch RemoteFileProviderError.permissionDenied {
                    continuation.finish(throwing: RemoteFileProviderError.denied(location))
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    func stat(_ location: Location) async throws -> LoadedFileEntry {
        let chunks: [Data]
        do {
            chunks = try await rpcClient.send(.stat(path: remotePath(from: location)))
        } catch RemoteFileProviderError.permissionDenied {
            throw RemoteFileProviderError.denied(location)
        }
        guard chunks.count == 1, let entry = try Self.decodeFileEntries(chunks[0]).first else {
            throw RemoteFileProviderError.invalidResponse("stat")
        }
        return loadedEntry(entry)
    }

    func copy(_ sources: [Location], to destination: Location) async throws -> [Location] {
        let message = RPCMessage.copy(
            sources: try sources.map(remotePath(from:)),
            destination: try remotePath(from: destination),
            maximumRPCBytes: RemoteTransferChannel.rpcThresholdBytes
        )
        return try decodeLocations(from: try await rpcClient.send(message))
    }

    func move(_ sources: [Location], to destination: Location) async throws -> [Location] {
        try decodeLocations(
            from: try await rpcClient.send(
                .move(sources: try sources.map(remotePath(from:)), destination: remotePath(from: destination))
            )
        )
    }

    func delete(_ items: [Location]) async throws {
        _ = try await rpcClient.send(.delete(items: try items.map(remotePath(from:))))
    }

    func trash(_ items: [Location]) async throws -> [TrashedItem] {
        let paths = try decodePathList(from: try await rpcClient.send(.trash(items: try items.map(remotePath(from:)))))
        return zip(items, paths).map { item, trashPath in
            TrashedItem(originalLocation: item, trashLocation: .remote(hostID: hostID, path: trashPath.lossyDisplayString))
        }
    }

    func restoreFromTrash(_ items: [TrashedItem]) async throws -> [Location] {
        try decodeLocations(
            from: try await rpcClient.send(.restoreFromTrash(items: items.map { remotePath(fromTrash: $0) }))
        )
    }

    func rename(_ item: Location, to newName: String) async throws -> Location {
        let paths = try decodePathList(
            from: try await rpcClient.send(.rename(item: remotePath(from: item), newName: Data(newName.utf8)))
        )
        guard let path = paths.first else {
            throw RemoteFileProviderError.invalidResponse("rename")
        }
        return .remote(hostID: hostID, path: path.lossyDisplayString)
    }

    func archiveCreate(_ items: [Location], format: ArchiveFormat, archiveName: String, password: String?) async throws -> Location {
        let paths = try decodePathList(
            from: try await rpcClient.send(
                .archiveCreate(
                    items: try items.map(remotePath(from:)),
                    format: format.rawValue,
                    archiveName: Data(archiveName.utf8),
                    password: password
                )
            )
        )
        guard let path = paths.first else {
            throw RemoteFileProviderError.invalidResponse("archiveCreate")
        }
        return .remote(hostID: hostID, path: path.lossyDisplayString)
    }

    func archiveExtract(_ archive: Location, password: String?) async throws -> Location {
        do {
            let paths = try decodePathList(
                from: try await rpcClient.send(.archiveExtract(archive: remotePath(from: archive), password: password))
            )
            guard let path = paths.first else {
                throw RemoteFileProviderError.invalidResponse("archiveExtract")
            }
            return .remote(hostID: hostID, path: path.lossyDisplayString)
        } catch RemoteFileProviderError.invalidResponse(let message)
            where message.contains("wrongPassword") {
            throw FileOperationError.archivePasswordRequired
        }
    }

    func createDirectory(at location: Location, withIntermediateDirectories: Bool) async throws {
        if withIntermediateDirectories {
            var current = Location.remote(hostID: hostID, path: "/")
            let components = try remotePath(from: location).lossyDisplayString
                .split(separator: "/")
                .map(String.init)
            for component in components {
                current = current.appendingPathComponent(component)
                do {
                    _ = try await rpcClient.send(.mkDir(path: remotePath(from: current)))
                } catch {
                    _ = try await stat(current)
                }
            }
            return
        }

        _ = try await rpcClient.send(.mkDir(path: remotePath(from: location)))
    }

    func watch(_ location: Location, onChange: @escaping @Sendable (Location) -> Void) async throws -> FileProviderWatch {
        if let watcherClient {
            return try await watcherClient.watch(location, onChange: onChange)
        }

        throw FileProviderError.unsupportedOperation("Remote watcher events require a watcher client")
    }

    func unwatch(_ watch: FileProviderWatch) async {
        if let watcherClient {
            await watcherClient.unwatch(watch)
            return
        }

        guard let remoteToken = watchers.removeValue(forKey: watch) else { return }
        _ = try? await rpcClient.send(.unwatch(token: remoteToken))
    }

    func gitStatus(for directory: Location) async throws -> [Location: GitStatus] {
        let chunks = try await rpcClient.send(.gitStatus(directory: remotePath(from: directory)))
        guard let payload = chunks.first else { throw RemoteFileProviderError.invalidResponse("Git status is unavailable.") }
        return try Self.decodeGitStatuses(payload, hostID: hostID)
    }

    func folderSize(for location: Location) async throws -> Int64 {
        let chunks = try await rpcClient.send(.folderSize(path: remotePath(from: location)))
        guard chunks.count == 1 else {
            throw RemoteFileProviderError.invalidResponse("folderSize")
        }
        var reader = RPCBinaryReader(data: chunks[0])
        let size = try reader.readInt64()
        try reader.requireComplete()
        return size
    }

    func readSymlink(_ location: Location) async throws -> Location {
        let paths = try decodePathList(from: try await rpcClient.send(.readSymlink(path: remotePath(from: location))))
        guard let path = paths.first else {
            throw RemoteFileProviderError.invalidResponse("readSymlink")
        }
        return .remote(hostID: hostID, path: path.lossyDisplayString)
    }

    func createSymbolicLink(at location: Location, targetPath: String) async throws {
        _ = try await rpcClient.send(
            .symlink(path: remotePath(from: location), targetPath: RemotePath(targetPath))
        )
    }

    func openForQuickLook(_ location: Location) async throws -> URL {
        let entry = try await stat(location)
        guard let size = entry.fileSize else {
            throw FileProviderError.unsupportedOperation("quick look directory")
        }
        guard size <= RemoteFileCache.quickLookMaximumBytes else {
            throw FileProviderError.unsupportedOperation("Remote Quick Look supports files up to 100 MB")
        }
        let destination = try RemoteFileCache.makeSessionFile(hostID: hostID, remotePath: remotePath(from: location).lossyDisplayString)
        try await download(location, to: destination, knownByteCount: size)
        try FileManager.default.setAttributes([.modificationDate: entry.contentModificationDate], ofItemAtPath: destination.path)
        return destination
    }

    func download(_ location: Location, to localURL: URL) async throws {
        let entry = try await stat(location)
        do {
            try await download(location, to: localURL, knownByteCount: entry.fileSize ?? 0)
        } catch RemoteFileProviderError.permissionDenied {
            throw RemoteFileProviderError.denied(location)
        } catch RemoteTransferError.processFailed(let detail) where detail.contains("detours-server: permissionDenied") {
            throw RemoteFileProviderError.denied(location)
        }
        try FileManager.default.setAttributes([.modificationDate: entry.contentModificationDate], ofItemAtPath: localURL.path)
    }

    private func download(_ location: Location, to localURL: URL, knownByteCount byteCount: Int64) async throws {
        let path = try remotePath(from: location)
        if transferRoute(forByteCount: byteCount) == .transferChannel {
            try await transferChannel.download(source: path, expectedByteCount: byteCount, to: localURL)
            return
        }

        let chunks = try await rpcClient.send(.download(path: path, maximumRPCBytes: RemoteTransferChannel.rpcThresholdBytes))
        guard chunks.count == 1 else {
            throw RemoteFileProviderError.invalidResponse("download")
        }
        try FileManager.default.createDirectory(at: localURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let partial = RemoteTransferChannel.partialURL(for: localURL)
        try? FileManager.default.removeItem(at: partial)
        guard !FileManager.default.fileExists(atPath: localURL.path) else {
            throw CocoaError(.fileWriteFileExists)
        }
        do {
            try chunks[0].write(to: partial, options: .atomic)
            try FileManager.default.moveItem(at: partial, to: localURL)
        } catch {
            try? FileManager.default.removeItem(at: partial)
            throw error
        }
    }

    func upload(_ localURL: URL, to location: Location) async throws {
        let values = try localURL.resourceValues(forKeys: [.fileSizeKey])
        let byteCount = Int64(values.fileSize ?? 0)
        if transferRoute(forByteCount: byteCount) == .transferChannel {
            try await transferChannel.upload(source: localURL, destination: remotePath(from: location), byteCount: byteCount)
            return
        }

        let data = try Data(contentsOf: localURL)
        _ = try await rpcClient.send(
            .upload(
                path: remotePath(from: location),
                contents: data,
                expectedByteCount: byteCount,
                maximumRPCBytes: RemoteTransferChannel.rpcThresholdBytes
            )
        )
    }

    func version(of location: Location) async throws -> RemoteFileVersion {
        let chunks = try await rpcClient.send(.fileVersion(path: remotePath(from: location)))
        guard chunks.count == 1 else {
            throw RemoteFileProviderError.invalidResponse("fileVersion")
        }
        var reader = RPCBinaryReader(data: chunks[0])
        let sha256 = try reader.readString()
        let mtimeMilliseconds = try reader.readInt64()
        try reader.requireComplete()
        return RemoteFileVersion(
            sha256: sha256,
            modificationDate: Date(timeIntervalSince1970: TimeInterval(mtimeMilliseconds) / 1_000)
        )
    }

    func transferRoute(forByteCount byteCount: Int64) -> RemoteTransferRoute {
        RemoteTransferChannel.route(forByteCount: byteCount)
    }
}

extension RPCMessage {
    var messageType: String {
        switch self {
        case .operation: return "Operation"
        case .protocolVersion: return "ProtocolVersion"
        case .list: return "List"
        case .stat: return "Stat"
        case .copy: return "Copy"
        case .move: return "Move"
        case .rename: return "Rename"
        case .delete: return "Delete"
        case .trash: return "Trash"
        case .restoreFromTrash: return "RestoreFromTrash"
        case .mkDir: return "MkDir"
        case .symlink: return "Symlink"
        case .readSymlink: return "ReadSymlink"
        case .folderSize: return "FolderSize"
        case .gitStatus: return "GitStatus"
        case .archiveCreate: return "ArchiveCreate"
        case .archiveExtract: return "ArchiveExtract"
        case .fileVersion: return "FileVersion"
        case .download: return "Download"
        case .upload: return "Upload"
        case .watch: return "Watch"
        case .unwatch: return "Unwatch"
        case .watchEvent: return "WatchEvent"
        case .searchContents: return "SearchContents"
        case .find: return "Find"
        }
    }
}
