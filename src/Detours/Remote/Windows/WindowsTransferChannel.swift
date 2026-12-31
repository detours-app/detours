import Foundation
import RemoteOperationSupport

enum WindowsTransferError: Error, Equatable, LocalizedError {
    case unsupportedLargeTransferWithoutSFTP(byteCount: Int64)
    case byteCountMismatch(expected: Int64, actual: Int64)
    case invalidBase64Payload
    case pathTooLong
    case downloadFailed
    case partialFileMissing
    case invalidAcceptedUpload
    case acceptedOperationRequired

    var errorDescription: String? {
        switch self {
        case .unsupportedLargeTransferWithoutSFTP:
            return "This server can’t copy files this large. Ask the administrator to enable SFTP."
        case .byteCountMismatch:
            return "The downloaded file has the wrong size. Check the file on the server before trying again."
        case .invalidBase64Payload:
            return "Detours couldn’t read the downloaded file. Download it again."
        case .pathTooLong:
            return WindowsFailure.longPathMessage
        case .downloadFailed:
            return "The download stopped. Check the connection and the space available on your Mac."
        case .partialFileMissing:
            return "Detours couldn’t find the downloaded file. Check the destination before trying again."
        case .acceptedOperationRequired:
            return "Detours couldn’t start the copy. Reconnect and try again."
        case .invalidAcceptedUpload:
            return "Couldn’t confirm the copy. Check the destination on the server before trying again."
        }
    }
}

protocol WindowsSFTPClient: Sendable {
    func isAvailable() async -> Bool
    func download(remotePath: String, to localURL: URL) async throws
    func upload(localURL: URL, remotePath: String) async throws
}

actor WindowsTransferChannel {
    private let powerShellChannel: PowerShellChannel
    private let sftpClient: any WindowsSFTPClient
    private let fallbackThreshold: Int64
    private var sftpAvailability: Bool?

    init(
        sshTarget: String,
        powerShellChannel: PowerShellChannel,
        controlDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".detours/ssh", isDirectory: true),
        hostTrust: SSHHostTrust = SSHHostTrust(),
        fallbackThreshold: Int64 = RemoteTransferChannel.rpcThresholdBytes
    ) {
        self.powerShellChannel = powerShellChannel
        self.sftpClient = ProcessWindowsSFTPClient(
            sshTarget: sshTarget,
            controlDirectory: controlDirectory,
            hostTrust: hostTrust,
            powerShellChannel: powerShellChannel
        )
        self.fallbackThreshold = fallbackThreshold
    }

    init(
        powerShellChannel: PowerShellChannel,
        sftpClient: any WindowsSFTPClient,
        fallbackThreshold: Int64 = RemoteTransferChannel.rpcThresholdBytes
    ) {
        self.powerShellChannel = powerShellChannel
        self.sftpClient = sftpClient
        self.fallbackThreshold = fallbackThreshold
    }

    func download(remotePath: String, expectedByteCount: Int64, to localURL: URL) async throws {
        let lifetime = try await powerShellChannel.acquireLifetime(.reader)
        defer { lifetime?.release() }
        let generation = try await powerShellChannel.readyForAuxiliaryRequest()
        if await sftpAvailable() {
            do {
                try await downloadViaSFTP(remotePath: remotePath, expectedByteCount: expectedByteCount, to: localURL)
            } catch WindowsTransferError.pathTooLong where expectedByteCount <= fallbackThreshold {
                try await downloadViaPowerShell(remotePath: remotePath, expectedByteCount: expectedByteCount, to: localURL)
            } catch RemoteTransferError.processFailed {
                try Task.checkCancellation()
                try await powerShellChannel.validateAuxiliaryRequest(generation: generation)
                // Windows OpenSSH can reject long paths even when SFTP is available.
                if remotePath.utf16.count >= 248, expectedByteCount <= fallbackThreshold {
                    try await downloadViaPowerShell(remotePath: remotePath, expectedByteCount: expectedByteCount, to: localURL)
                    try await powerShellChannel.validateAuxiliaryRequest(generation: generation)
                    return
                }
                // SFTP omits the Windows error code. Probe read access without repeating the download.
                let source = PowerShellScript.prelude(operationBody: """
                param($Arguments)
                if ($Arguments.path.Length -ge 248) { $Arguments.path = '\\\\?\\' + $Arguments.path }
                [IO.File]::OpenRead($Arguments.path).Dispose()
                $true
                """)
                let probe = try PowerShellScript(source: source, arguments: PathArguments(path: remotePath))
                _ = try await powerShellChannel.run(probe, operation: "CheckReadAccess")
                throw WindowsTransferError.downloadFailed
            }
        } else {
            try Task.checkCancellation()
            try await powerShellChannel.validateAuxiliaryRequest(generation: generation)
            guard expectedByteCount <= fallbackThreshold else {
                throw WindowsTransferError.unsupportedLargeTransferWithoutSFTP(byteCount: expectedByteCount)
            }
            try await downloadViaPowerShell(remotePath: remotePath, expectedByteCount: expectedByteCount, to: localURL)
        }
        try await powerShellChannel.validateAuxiliaryRequest(generation: generation)
    }

    private func downloadViaSFTP(remotePath: String, expectedByteCount: Int64, to localURL: URL) async throws {
        // Stream into a .detours-partial temp, verify, then atomically swap into place, so an
        // interrupted or size-mismatched download never leaves a truncated file at the
        // destination.
        let partial = makePartial(for: localURL)
        try prepareDestinationDirectory(localURL)
        do {
            try await sftpClient.download(remotePath: remotePath, to: partial)
            try verifyByteCount(partial, expected: expectedByteCount)
            try finalizePartial(partial, to: localURL)
        } catch {
            try? FileManager.default.removeItem(at: partial)
            throw error
        }
    }

    func stageSearchTool(_ source: URL, destination: String) async throws {
        let generation = try await powerShellChannel.readyForAuxiliaryRequest()
        try await sftpClient.upload(localURL: source, remotePath: destination)
        try await powerShellChannel.validateAuxiliaryRequest(generation: generation)
    }

    func upload(localURL: URL, remotePath: String, byteCount: Int64) async throws {
        throw WindowsTransferError.acceptedOperationRequired
    }

    /// Reports whether the host can serve the SFTP subsystem, once per channel. The result is a
    /// dependency control: a caller selects the bounded PowerShell fallback only on an explicit
    /// unavailable result before any payload moves, never after a transfer error.
    func sftpAvailable() async -> Bool {
        if let sftpAvailability { return sftpAvailability }
        let available = await sftpClient.isAvailable()
        sftpAvailability = available
        return available
    }

    func prepareAcceptedUpload(localURL: URL, identity: OperationRequestIdentity, sftpAvailable: Bool) async throws -> OperationReceipt {
        let lifetime = try await powerShellChannel.acquireLifetime(.operation)
        defer { lifetime?.release() }
        let generation = try await powerShellChannel.readyForAuxiliaryRequest()
        if !sftpAvailable {
            let values = try localURL.resourceValues(forKeys: [.fileSizeKey])
            guard let size = values.fileSize else { throw WindowsTransferError.invalidAcceptedUpload }
            guard size <= fallbackThreshold else {
                throw WindowsTransferError.unsupportedLargeTransferWithoutSFTP(byteCount: Int64(size))
            }
            let contents = try Data(contentsOf: localURL)
            guard contents.count <= fallbackThreshold else {
                throw WindowsTransferError.unsupportedLargeTransferWithoutSFTP(byteCount: Int64(contents.count))
            }
            return try await acceptedReceipt(WindowsOperationArguments(.prepareUpload(identity: identity, contents: contents)), identity: identity)
        }
        let allocation = try await acceptedReceipt(.init(ingress: .prepareIngress(identity)), identity: identity)
        if [.terminal, .readyToCommit, .payloadReceived].contains(allocation.phase) { return allocation }
        guard allocation.phase == .preparing, let payload = allocation.preparedPayload,
              payload.location.account == identity.account, case .windows(let ingress) = payload.location.path else {
            throw WindowsTransferError.invalidAcceptedUpload
        }
        try await sftpClient.upload(localURL: localURL, remotePath: ingress)
        try await powerShellChannel.validateAuxiliaryRequest(generation: generation)
        ServerTransferProgress.finish?()
        return try await acceptedReceipt(.init(ingress: .sealIngress(identity)), identity: identity)
    }

    private func acceptedReceipt(_ arguments: WindowsOperationArguments, identity: OperationRequestIdentity) async throws -> OperationReceipt {
        let reply = try OperationReply.decode(await powerShellChannel.runOperation(arguments, operation: "AcceptedUpload"))
        guard case .receipt(let receipt) = reply, receipt.id == identity.id, receipt.account == identity.account,
              receipt.epoch == identity.epoch, receipt.intentDigest == identity.intentDigest else {
            throw WindowsTransferError.invalidAcceptedUpload
        }
        return receipt
    }

    private func downloadViaPowerShell(remotePath: String, expectedByteCount: Int64, to localURL: URL) async throws {
        let script = try PowerShellScript(source: Self.downloadScript, arguments: PathArguments(path: remotePath))
        let data = try await powerShellChannel.run(script, operation: "DownloadFallback")
        let encoded = try JSONDecoder.detoursWindows.decode(String.self, from: data)
        guard let payload = Data(base64Encoded: encoded) else {
            throw WindowsTransferError.invalidBase64Payload
        }
        guard Int64(payload.count) == expectedByteCount else {
            throw WindowsTransferError.byteCountMismatch(expected: expectedByteCount, actual: Int64(payload.count))
        }

        let partial = makePartial(for: localURL)
        try prepareDestinationDirectory(localURL)
        do {
            try payload.write(to: partial, options: .atomic)
            try finalizePartial(partial, to: localURL)
        } catch {
            try? FileManager.default.removeItem(at: partial)
            throw error
        }
    }

    private func prepareDestinationDirectory(_ finalURL: URL) throws {
        try FileManager.default.createDirectory(at: finalURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    }

    private func makePartial(for destination: URL) -> URL {
        destination.deletingLastPathComponent().appendingPathComponent(".detours-partial-\(UUID().uuidString)")
    }

    /// Move a verified partial into place. The guard is on the partial temp, not the final
    /// destination, so a stale file from an earlier interrupted attempt never blocks a retry:
    /// an interruption leaves no file at the destination, so the rename succeeds next time.
    private func finalizePartial(_ partial: URL, to localURL: URL) throws {
        guard FileManager.default.fileExists(atPath: partial.path) else {
            throw WindowsTransferError.partialFileMissing
        }
        try FileManager.default.moveItem(at: partial, to: localURL)
    }

    private func verifyByteCount(_ localURL: URL, expected: Int64) throws {
        let values = try localURL.resourceValues(forKeys: [.fileSizeKey])
        let actual = Int64(values.fileSize ?? 0)
        guard actual == expected else {
            throw WindowsTransferError.byteCountMismatch(expected: expected, actual: actual)
        }
    }
}

final class ProcessWindowsSFTPClient: WindowsSFTPClient, @unchecked Sendable {
    #if DEBUG
    var bandwidthLimitForTesting: Int?
    #endif
    private let sshTarget: String
    private let controlDirectory: URL
    private let hostTrust: SSHHostTrust
    private let processFactory: @Sendable () -> Process
    private let powerShellChannel: PowerShellChannel

    init(
        sshTarget: String,
        controlDirectory: URL,
        hostTrust: SSHHostTrust,
        powerShellChannel: PowerShellChannel,
        processFactory: @escaping @Sendable () -> Process = { Process() }
    ) {
        self.sshTarget = sshTarget
        self.controlDirectory = controlDirectory
        self.hostTrust = hostTrust
        self.powerShellChannel = powerShellChannel
        self.processFactory = processFactory
    }

    // Windows OpenSSH rejects extended paths. Ask Windows for the existing short
    // name of the same file, including the already allocated upload ingress.
    private func transferPath(_ path: String) async throws -> String {
        guard path.utf16.count >= 248 else { return path }
        let source = PowerShellScript.prelude(operationBody: #"""
        param($Arguments)
        if (-not ('DetoursShortPath' -as [type])) {
            Add-Type -TypeDefinition @'
        using System.Runtime.InteropServices;
        public static class DetoursShortPath {
            [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
            public static extern uint GetShortPathName(string path, System.Text.StringBuilder result, uint size);
        }
        '@
        }
        $buffer = [Text.StringBuilder]::new(32768)
        $count = [DetoursShortPath]::GetShortPathName('\\?\' + $Arguments.path, $buffer, $buffer.Capacity)
        if ($count -eq 0) { throw [ComponentModel.Win32Exception]::new([Runtime.InteropServices.Marshal]::GetLastWin32Error()) }
        $result = $buffer.ToString()
        if ($result.StartsWith('\\?\')) { $result = $result.Substring(4) }
        $result
        """#)
        let script = try PowerShellScript(source: source, arguments: ["path": path])
        let data = try await powerShellChannel.run(script, operation: "TransferPath")
        return try Self.checkedTransferPath(JSONDecoder.detoursWindows.decode(String.self, from: data))
    }

    static func checkedTransferPath(_ path: String) throws -> String {
        guard path.utf16.count < 260 else { throw WindowsTransferError.pathTooLong }
        return path
    }

    func download(remotePath: String, to localURL: URL) async throws {
        let remotePath = try await transferPath(remotePath)
        try await runBatch(commands: [
            "get \(Self.quote(Self.sftpPath(fromNativePath: remotePath))) \(Self.quote(localURL.path))",
        ]) {
            do {
                let attributes = try FileManager.default.attributesOfItem(atPath: localURL.path)
                guard let size = attributes[.size] as? NSNumber else { throw CocoaError(.fileReadUnknown) }
                return size.int64Value
            } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
                return 0
            }
        }
    }

    func upload(localURL: URL, remotePath: String) async throws {
        let remotePath = try await transferPath(remotePath)
        let script = try PowerShellScript(source: PowerShellScript.prelude(operationBody: """
            param($Arguments)
            try { ([System.IO.FileInfo]::new($Arguments.path)).Length }
            catch [System.IO.FileNotFoundException] { [long]0 }
            catch [System.IO.DirectoryNotFoundException] { [long]0 }
            """), arguments: ["path": remotePath])
        let channel = powerShellChannel
        let monitorID = UUID()
        do {
            try await runBatch(commands: [
                "put \(Self.quote(localURL.path)) \(Self.quote(Self.sftpPath(fromNativePath: remotePath)))",
            ]) {
                let data = try await channel.progressReading(script, operation: "TransferProgress", monitor: monitorID)
                return try JSONDecoder.detoursWindows.decode(Int64.self, from: data)
            }
        } catch {
            await channel.stopProgress(monitorID)
            throw error
        }
        await channel.stopProgress(monitorID)
    }

    func isAvailable() async -> Bool {
        do {
            _ = try await powerShellChannel.readyForAuxiliaryRequest()
            try hostTrust.prepareKnownHostsFile()
            let process = processFactory()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/sftp")
            process.arguments = [
                "-b", "-",
                "-o", "ControlMaster=auto",
                "-o", "ControlPersist=no",
                "-o", SSHControlSocket.option(controlDirectory, sshTarget),
            ] + hostTrust.sshArguments + [sshTarget]
            let worker = RemoteProcessWorker(process: process)
            try await powerShellChannel.performAuxiliaryWorker(worker, kind: .reader) { worker in
                try worker.start()
                try worker.write(Data("pwd\n".utf8))
                worker.closeInput()
                guard try worker.waitForExit() == 0 else {
                    worker.finishDiagnostics()
                    throw RemoteTransferError.processFailed(worker.diagnostics)
                }
            }
            return true
        } catch {
            return false
        }
    }

    private func runBatch(commands: [String], measure: @escaping @Sendable () async throws -> Int64) async throws {
        _ = try await powerShellChannel.readyForAuxiliaryRequest()
        try hostTrust.prepareKnownHostsFile()
        let process = processFactory()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/sftp")
        process.arguments = [
            "-b", "-",
            "-o", "ControlMaster=auto",
            "-o", "ControlPersist=no",
            "-o", SSHControlSocket.option(controlDirectory, sshTarget),
        ] + hostTrust.sshArguments + [sshTarget]
        #if DEBUG
        if let bandwidthLimitForTesting {
            process.arguments?.insert(contentsOf: ["-l", String(bandwidthLimitForTesting)], at: 0)
        }
        #endif
        let worker = RemoteProcessWorker(process: process)
        let progress = RemoteMeasuredProgress()
        let monitor = Task {
            do {
                while !Task.isCancelled {
                    try await Task.sleep(for: .seconds(1))
                    let bytes = try await measure()
                    guard bytes >= 0 else { throw CocoaError(.fileReadUnknown) }
                    progress.record(UInt64(bytes))
                }
            } catch {
                if !Task.isCancelled { progress.fail(error); worker.requestStop() }
            }
        }
        let batch = Data((commands.joined(separator: "\n") + "\n").utf8)
        do {
            try await powerShellChannel.performAuxiliaryWorker(worker, kind: .reader) { worker in
                try worker.start()
                try worker.write(batch)
                worker.closeInput()
                while true {
                    try progress.check()
                    do {
                        if try worker.read(maximumBytes: 4096, timeout: .milliseconds(250)).isEmpty { break }
                    } catch RemoteProcessWorkerError.timedOut {
                        try progress.check()
                    }
                }
                guard try worker.waitForExit() == 0 else {
                    worker.finishDiagnostics()
                    throw RemoteTransferError.processFailed(worker.diagnostics)
                }
            }
            monitor.cancel()
            await monitor.value
        } catch {
            monitor.cancel()
            await monitor.value
            try Task.checkCancellation()
            try progress.check()
            throw error
        }
    }

    private static func quote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    static func sftpPath(fromNativePath nativePath: String) -> String {
        let normalized = nativePath.replacingOccurrences(of: "\\", with: "/")
        guard normalized.count >= 2 else { return normalized }
        let driveSeparator = normalized.index(after: normalized.startIndex)
        guard normalized[driveSeparator] == ":" else { return normalized }
        return "/" + normalized
    }
}

private extension WindowsTransferChannel {
    static let downloadScript = PowerShellScript.prelude(
        operationBody: """
        param($Arguments)
        if ($Arguments.path.Length -ge 248) { $Arguments.path = '\\\\?\\' + $Arguments.path }
        [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($Arguments.path))
        """
    )

}
