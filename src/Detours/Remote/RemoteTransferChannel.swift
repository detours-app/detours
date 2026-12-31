import Foundation
import RemoteOperationSupport

enum RemoteTransferError: LocalizedError, Equatable {
    case byteCountMismatch(expected: Int64, actual: Int64)
    case invalidHandshake
    case acceptedOperationRequired
    case processFailed(String)

    var errorDescription: String? {
        switch self {
        case .byteCountMismatch:
            return "The copy is incomplete. Check the destination before trying again."
        case .acceptedOperationRequired:
            return "Detours couldn’t start the copy. Reconnect to the server and try again."
        case .invalidHandshake:
            return "The server refused the copy. Reconnect and try again."
        case .processFailed(let detail):
            FileProblem.log(detail)
            return "Couldn’t confirm the copy. Check the destination before trying again."
        }
    }
}

enum RemoteTransferDirection: UInt8, Equatable, Sendable {
    case upload = 1
    case download = 2
}

enum RemoteTransferRoute: Equatable, Sendable {
    case rpc
    case transferChannel
}

struct RemoteTransferHandshake: Equatable, Sendable {
    let direction: RemoteTransferDirection
    let source: RemotePath
    let destination: RemotePath
    let byteCount: Int64

    func binaryEncoded() -> Data {
        var writer = RPCBinaryWriter()
        writer.writeUInt8(direction.rawValue)
        writer.writeData(source.bytes)
        writer.writeData(destination.bytes)
        writer.writeInt64(byteCount)
        return writer.data
    }

    init(direction: RemoteTransferDirection, source: RemotePath, destination: RemotePath, byteCount: Int64) {
        self.direction = direction
        self.source = source
        self.destination = destination
        self.byteCount = byteCount
    }

    init(binaryEncoded data: Data) throws {
        var reader = RPCBinaryReader(data: data)
        let directionByte = try reader.readUInt8()
        guard let direction = RemoteTransferDirection(rawValue: directionByte) else {
            throw RemoteTransferError.invalidHandshake
        }

        self.direction = direction
        self.source = RemotePath(bytes: try reader.readData())
        self.destination = RemotePath(bytes: try reader.readData())
        self.byteCount = try reader.readInt64()
        try reader.requireComplete()
    }
}

actor RemoteTransferChannel {
    static let rpcThresholdBytes: Int64 = 1_048_576

    private let sshTarget: String
    private let remoteCommand: String
    private let controlDirectory: URL
    private let hostTrust: SSHHostTrust
    private let processFactory: @Sendable () -> Process
    private let session: RemoteHostSession?

    init(
        sshTarget: String,
        remoteCommand: String = "~/.detours-server/detours-server",
        controlDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".detours/ssh", isDirectory: true),
        hostTrust: SSHHostTrust = SSHHostTrust(),
        session: RemoteHostSession? = nil,
        processFactory: @escaping @Sendable () -> Process = { Process() }
    ) {
        self.sshTarget = sshTarget
        self.remoteCommand = remoteCommand
        self.controlDirectory = controlDirectory
        self.hostTrust = hostTrust
        self.processFactory = processFactory
        self.session = session
        _ = BrokenPipe.ignored
    }

    static func route(forByteCount byteCount: Int64) -> RemoteTransferRoute {
        byteCount > rpcThresholdBytes ? .transferChannel : .rpc
    }

    func makeHandshake(
        direction: RemoteTransferDirection,
        source: RemotePath,
        destination: RemotePath,
        byteCount: Int64
    ) -> RemoteTransferHandshake {
        RemoteTransferHandshake(
            direction: direction,
            source: source,
            destination: destination,
            byteCount: byteCount
        )
    }

    func download(source: RemotePath, expectedByteCount: Int64, to destination: URL) async throws {
        let process = processFactory()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments = sshArguments()
        let worker = RemoteProcessWorker(process: process)
        let hostTrust = self.hostTrust
        let handshake = makeHandshake(
            direction: .download, source: source,
            destination: RemotePath(destination.path), byteCount: expectedByteCount
        )
        let progress = RemoteMeasuredProgress()
        let body: @Sendable (RemoteProcessWorker) throws -> Void = { worker in
            try hostTrust.prepareKnownHostsFile()
            try worker.start()
            try worker.write(RPCStreamHandler.encodeFrame(handshake.binaryEncoded()))
            worker.closeInput()
            try Self.receiveDownload(worker: worker, expectedByteCount: expectedByteCount, destination: destination, progress: progress)
        }
        if let session {
            try await session.performOwnedWorker(worker, kind: .reader, body: body)
        } else {
            try await worker.perform(body)
        }
    }

    private static func receiveDownload(worker: RemoteProcessWorker, expectedByteCount: Int64, destination: URL, progress: RemoteMeasuredProgress) throws {
        try receiveDownloadBytes(
            expectedByteCount: expectedByteCount,
            destination: destination,
            progress: progress,
            source: DownloadByteSource(
                read: { try worker.read(maximumBytes: $0, timeout: .seconds(30)) },
                readOneExtraByte: { try worker.read(maximumBytes: 1, timeout: .seconds(10)) },
                waitForExit: { try worker.waitForExit() },
                processFailure: {
                    worker.finishDiagnostics()
                    return RemoteTransferError.processFailed(worker.diagnostics)
                }
            )
        )
    }

    /// Writes exactly `expectedByteCount` bytes from `source` into a private partial beside
    /// `destination`, then publishes it without replacing an existing file. The byte source is a
    /// dependency control so tests drive the production loop rather than a copy of it.
    static func receiveDownloadBytes(
        expectedByteCount: Int64,
        destination: URL,
        progress: RemoteMeasuredProgress? = nil,
        source: DownloadByteSource
    ) throws {
        let partial = destination.deletingLastPathComponent()
            .appendingPathComponent(".detours-partial-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard FileManager.default.createFile(atPath: partial.path, contents: nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        var written: Int64 = 0
        do {
            let handle = try FileHandle(forWritingTo: partial)
            defer { try? handle.close() }
            while written < expectedByteCount {
                let remaining = Int(min(64 * 1024, expectedByteCount - written))
                let chunk = try source.read(remaining)
                guard !chunk.isEmpty else { break }
                try handle.write(contentsOf: chunk)
                written += Int64(chunk.count)
                progress?.record(UInt64(written))
            }
            let extra = try source.readOneExtraByte()
            guard extra.isEmpty else {
                throw RemoteTransferError.byteCountMismatch(expected: expectedByteCount, actual: written + Int64(extra.count))
            }
            guard try source.waitForExit() == 0 else {
                throw source.processFailure()
            }
            guard written == expectedByteCount else {
                throw RemoteTransferError.byteCountMismatch(expected: expectedByteCount, actual: written)
            }
            try Self.movePartial(partial, to: destination)
        } catch {
            try? FileManager.default.removeItem(at: partial)
            throw error
        }
    }

    struct DownloadByteSource {
        var read: (_ maximumBytes: Int) throws -> Data
        var readOneExtraByte: () throws -> Data
        var waitForExit: () throws -> Int32
        var processFailure: () -> Error
    }

    func upload(source localURL: URL, destination: RemotePath, byteCount: Int64) async throws {
        throw RemoteTransferError.acceptedOperationRequired
    }

    func prepareAcceptedUpload(source: URL, identity: OperationRequestIdentity, rpcClient: any RemoteRPCClient) async throws -> OperationReceipt {
        let process = processFactory()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments = sshArguments()
        let worker = RemoteProcessWorker(process: process)
        let hostTrust = self.hostTrust
        let body: @Sendable () async throws -> OperationReceipt = {
            try hostTrust.prepareKnownHostsFile()
            return try await Self.performAcceptedUpload(source: source, identity: identity, rpcClient: rpcClient, worker: worker)
        }
        if let session { return try await session.withOwnedWorker(worker, kind: .operation, body: body) }
        return try await body()
    }

    static func performAcceptedUpload(source: URL, identity: OperationRequestIdentity,
                                      rpcClient: any RemoteRPCClient, worker: RemoteProcessWorker) async throws -> OperationReceipt {
        let progress = RemoteMeasuredProgress()
        let monitor = Task {
            do {
                while !Task.isCancelled {
                    try await Task.sleep(for: .seconds(1))
                    let chunks = try await rpcClient.send(.operation(.status(identity)))
                    guard chunks.count == 1, let data = chunks.first,
                          case .status(let snapshot) = try OperationReply.decode(data),
                          snapshot.id == identity.id, snapshot.account == identity.account,
                          snapshot.epoch == identity.epoch, snapshot.intentDigest == identity.intentDigest else {
                        throw RemoteFileProviderError.invalidResponse("Unverified upload progress")
                    }
                    if let measured = snapshot.receipt?.measuredBytes { progress.record(measured) }
                }
            } catch {
                if !Task.isCancelled { progress.fail(error); worker.requestStop() }
            }
        }
        defer { monitor.cancel() }
        do {
            try await worker.perform { try $0.start() }
            let response = try await withThrowingTaskGroup(of: Data?.self) { group in
                group.addTask {
                    try await worker.perform { worker in
                        let handshake = Data([3]) + (try OperationStreamHandshake(identity: identity).encoded())
                        try worker.write(RPCStreamHandler.encodeFrame(handshake))
                        let input = try FileHandle(forReadingFrom: source)
                        defer { try? input.close() }
                        while let chunk = try input.read(upToCount: 64 * 1024), !chunk.isEmpty {
                            try worker.write(chunk, timeout: .seconds(30), progress: progress)
                        }
                        worker.closeInput()
                    }
                    return nil
                }
                group.addTask {
                    try await worker.perform { try $0.readFrame(progress: progress) }
                }
                var response: Data?
                for try await result in group { if let result { response = result } }
                guard let response else { throw RemoteTransferError.invalidHandshake }
                return response
            }
            let status = try await worker.perform { try $0.waitForExit() }
            guard status == 0 else {
                worker.finishDiagnostics()
                throw RemoteTransferError.processFailed(worker.diagnostics)
            }
            guard case .receipt(let receipt) = try OperationReply.decode(response),
                  receipt.id == identity.id, receipt.account == identity.account,
                  receipt.epoch == identity.epoch, receipt.intentDigest == identity.intentDigest else {
                throw RemoteTransferError.invalidHandshake
            }
            return receipt
        } catch {
            try Task.checkCancellation()
            try progress.check()
            throw error
        }
    }

    #if DEBUG
    func sshArgumentsForTesting() -> [String] {
        sshArguments()
    }
    #endif

    private func sshArguments() -> [String] {
        [
            "-o", "ControlMaster=auto",
            "-o", "ControlPersist=no",
            "-o", SSHControlSocket.option(controlDirectory, sshTarget),
        ] + hostTrust.sshArguments + [
            sshTarget,
            remoteCommand,
            "--transfer",
        ]
    }

    static func partialURL(for destination: URL) -> URL {
        destination.deletingLastPathComponent()
            .appendingPathComponent(destination.lastPathComponent + ".detours-partial")
    }

    private static func movePartial(_ partial: URL, to destination: URL) throws {
        guard !FileManager.default.fileExists(atPath: destination.path) else {
            throw CocoaError(.fileWriteFileExists)
        }
        try FileManager.default.moveItem(at: partial, to: destination)
    }

}
