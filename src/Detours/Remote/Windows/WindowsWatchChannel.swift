import Foundation
import os.log

enum WindowsWatchChannelError: Error, Equatable, LocalizedError {
    case missingChannel
    case invalidFrame(String)
    case remoteError(String)

    var errorDescription: String? {
        switch self {
        case .missingChannel:
            return "Windows watch channel is not available."
        case .invalidFrame:
            return "The server sent an unexpected folder update."
        case .remoteError:
            return "Windows couldn’t watch this folder for changes. Refresh it to see the latest files."
        }
    }
}

/// Each watch has its own event stream and acknowledges heartbeats over the same SSH pipe.
actor WindowsWatchChannel {
    private struct Request: Encodable {
        let id: UInt64
        let command: String
        let watchID: UUID?
        let path: String?
    }

    private struct Response: Decodable {
        let type: String
        let id: UInt64?
        let watchID: UUID?
        let path: String?
        let error: String?
        let pid: Int?
    }

    private struct WatchEntry {
        let generation: UUID
        let transport: any PowerShellChannelTransport
        let readTask: Task<Void, Never>
        let onChange: @Sendable (Location) -> Void
        let location: Location
        let watcherPID: Int?
    }

    private struct Registration {
        let location: Location
        let nativePath: String
        let onChange: @Sendable (Location) -> Void
    }

    private let hostID: UUID
    private let transportFactory: @Sendable () -> any PowerShellChannelTransport
    private var watchers: [UUID: WatchEntry] = [:]
    private var registrations: [UUID: Registration] = [:]
    private var workerEpoch = UUID()
    private var pendingWorkers: [UUID: (generation: UUID, transport: any PowerShellChannelTransport)] = [:]
    private var recentEventTimestamps: [String: Date] = [:]
    private static let dedupWindow: TimeInterval = 0.5

    init(
        hostID: UUID,
        sshTarget: String,
        controlDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".detours/ssh", isDirectory: true),
        hostTrust: SSHHostTrust = SSHHostTrust()
    ) {
        self.hostID = hostID
        self.transportFactory = {
            PowerShellProcessTransport(
                sshTarget: sshTarget,
                controlDirectory: controlDirectory,
                hostTrust: hostTrust,
                executionMode: .persistent,
                responseTimeout: nil
            )
        }
    }

    init(hostID: UUID, transportFactory: @escaping @Sendable () -> any PowerShellChannelTransport) {
        self.hostID = hostID
        self.transportFactory = transportFactory
    }

    func watch(
        _ location: Location,
        nativePath: String,
        onChange: @escaping @Sendable (Location) -> Void
    ) async throws -> FileProviderWatch {
        let id = UUID()
        registrations[id] = Registration(location: location, nativePath: nativePath, onChange: onChange)
        do {
            try await startWatch(id: id)
            return FileProviderWatch(id: id, location: location)
        } catch {
            registrations.removeValue(forKey: id)
            throw error
        }
    }

    private func startWatch(id: UUID) async throws {
        guard let registration = registrations[id] else { throw CancellationError() }
        let generation = UUID()
        let epoch = workerEpoch
        let transport = transportFactory()
        pendingWorkers[id] = (generation, transport)
        defer {
            if pendingWorkers[id]?.generation == generation { pendingWorkers.removeValue(forKey: id) }
        }
        do {
            try await transport.start(dispatcherBase64: Self.dispatcherBase64)
            let request = Request(id: 1, command: "watch", watchID: id, path: registration.nativePath)
            try await transport.sendFrame(try RPCStreamHandler.encodeFrame(JSONEncoder.detoursWindows.encode(request)))
            let ackFrame = try await transport.readFrame()
            let ack = try JSONDecoder.detoursWindows.decode(Response.self, from: ackFrame)
            guard ack.type == "ack" else {
                throw WindowsWatchChannelError.remoteError(ack.error ?? "Windows watch was not acknowledged.")
            }
            try Task.checkCancellation()
            guard registrations[id] != nil, workerEpoch == epoch else { throw CancellationError() }
            let readTask = Task { [weak self] in
                guard let self else { return }
                await self.eventLoop(watchID: id, generation: generation, transport: transport)
            }
            watchers[id] = WatchEntry(
                generation: generation, transport: transport, readTask: readTask, onChange: registration.onChange,
                location: registration.location, watcherPID: ack.pid
            )
        } catch {
            await transport.stop()
            throw error
        }
    }

    func unwatch(_ watch: FileProviderWatch) async {
        registrations.removeValue(forKey: watch.id)
        guard let entry = watchers.removeValue(forKey: watch.id) else { return }
        forgetEvents(for: watch.id)
        entry.readTask.cancel()
        await entry.transport.stop()
    }

    func stop() async {
        registrations.removeAll()
        await invalidateWorkers()
    }

    func reregisterAfterReconnect() async throws {
        await invalidateWorkers()
        for id in Array(registrations.keys) {
            guard registrations[id] != nil else { continue }
            try await startWatch(id: id)
        }
    }

    #if DEBUG
    func workerPIDsForTesting() -> [Int] { watchers.values.compactMap(\.watcherPID) }
    #endif

    func invalidateWorkers() async {
        workerEpoch = UUID()
        let pending = Array(pendingWorkers.values)
        pendingWorkers.removeAll()
        let current = watchers
        watchers.removeAll()
        recentEventTimestamps.removeAll()
        for entry in current.values { entry.readTask.cancel() }
        await withTaskGroup(of: Void.self) { group in
            for entry in pending { group.addTask { await entry.transport.stop() } }
            for entry in current.values { group.addTask { await entry.transport.stop() } }
        }
    }

    private func eventLoop(watchID: UUID, generation: UUID, transport: any PowerShellChannelTransport) async {
        while !Task.isCancelled {
            do {
                let frame = try await transport.readFrame()
                guard watchers[watchID]?.generation == generation else { return }
                let response = try JSONDecoder.detoursWindows.decode(Response.self, from: frame)
                switch response.type {
                case "event":
                    deliverEvent(watchID: watchID, nativePath: response.path)
                case "heartbeat":
                    try await transport.sendFrame(Data(repeating: 0, count: 4))
                case "error":
                    handleWatchDropped(watchID)
                    return
                default:
                    continue
                }
            } catch {
                guard watchers[watchID]?.generation == generation else { return }
                handleWatchDropped(watchID)
                return
            }
        }
    }

    private func deliverEvent(watchID: UUID, nativePath: String?) {
        guard let entry = watchers[watchID], let nativePath else { return }
        let eventKey = "\(watchID.uuidString)|\(nativePath)"
        let now = Date()
        if let last = recentEventTimestamps[eventKey], now.timeIntervalSince(last) < Self.dedupWindow {
            return
        }
        recentEventTimestamps[eventKey] = now
        recentEventTimestamps = recentEventTimestamps.filter { now.timeIntervalSince($0.value) < Self.dedupWindow }
        let location = (try? WindowsPath.location(fromNative: nativePath, hostID: hostID)) ?? entry.location
        entry.onChange(location)
    }

    private func handleWatchDropped(_ watchID: UUID) {
        guard let entry = watchers.removeValue(forKey: watchID) else { return }
        forgetEvents(for: watchID)
        Task { await entry.transport.stop() }
        // Surface the drop as a change so the file list reloads and re-arms its watch rather
        // than leaving a stale record that blocks re-watching the directory.
        entry.onChange(entry.location)
    }

    private func forgetEvents(for watchID: UUID) {
        recentEventTimestamps = recentEventTimestamps.filter { !$0.key.hasPrefix("\(watchID.uuidString)|") }
    }

    static let dispatcherBase64 = dispatcherScript.utf16LittleEndianData.base64EncodedString()

    private static let dispatcherScript = PowerShellChannel.standardStreams + "\n" + #"""
    function Read-Exact([int]$Count) {
        $buffer = [byte[]]::new($Count)
        $offset = 0
        while ($offset -lt $Count) {
            $read = $stdinStream.Read($buffer, $offset, $Count - $offset)
            if ($read -le 0) {
                if ($offset -eq 0) { return $null }
                throw "Unexpected end of Windows watch request stream."
            }
            $offset += $read
        }
        return $buffer
    }

    function Write-Frame([string]$Json) {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Json)
        $len = [System.BitConverter]::GetBytes([uint32]$bytes.Length)
        if ([System.BitConverter]::IsLittleEndian) { [array]::Reverse($len) }
        $stdoutStream.Write($len, 0, 4)
        $stdoutStream.Write($bytes, 0, $bytes.Length)
        $stdoutStream.Flush()
    }

    $lengthBytes = Read-Exact 4
    if ($null -eq $lengthBytes) { return }
    if ([System.BitConverter]::IsLittleEndian) { [array]::Reverse($lengthBytes) }
    $length = [System.BitConverter]::ToUInt32($lengthBytes, 0)
    $payloadBytes = Read-Exact ([int]$length)
    $request = [System.Text.Encoding]::UTF8.GetString($payloadBytes) | ConvertFrom-Json
    $watchID = [string]$request.watchID
    $path = [string]$request.path

    try {
        $watcher = [System.IO.FileSystemWatcher]::new($path)
        $watcher.IncludeSubdirectories = $false
        $watcher.EnableRaisingEvents = $true
        foreach ($eventName in @('Changed', 'Created', 'Deleted', 'Renamed')) {
            Register-ObjectEvent -InputObject $watcher -EventName $eventName -SourceIdentifier "detours-$eventName" -MessageData $watchID | Out-Null
        }
        Write-Frame (@{ type = 'ack'; id = [uint64]$request.id; pid = $PID } | ConvertTo-Json -Compress)
    } catch {
        Write-Frame (@{ type = 'error'; id = [uint64]$request.id; error = $_.Exception.Message } | ConvertTo-Json -Compress)
        return
    }

    # Native reads see EOF even while PowerShell is waiting for file events.
    # A timeout also covers an orphaned SSH client whose pipe remains open.
    $ack = [DetoursStandardStreams]::Next($stdinStream, $true)
    $lastAck = [DateTime]::UtcNow
    $lastHeartbeat = [DateTime]::UtcNow
    while (([DateTime]::UtcNow - $lastAck).TotalSeconds -lt 30) {
        if ($ack.IsCompleted) {
            if ($ack.IsFaulted -or $ack.IsCanceled) { break }
            $lastAck = [DateTime]::UtcNow
            $ack = [DetoursStandardStreams]::Next($stdinStream, $true)
        }
        $eventRecord = Wait-Event -Timeout 1
        if ($null -ne $eventRecord) {
            $eventPath = $eventRecord.SourceEventArgs.FullPath
            Write-Frame (@{ type = 'event'; watchID = $watchID; path = [string]$eventPath } | ConvertTo-Json -Compress)
            Remove-Event -EventIdentifier $eventRecord.EventIdentifier -ErrorAction SilentlyContinue
        }
        if (([DateTime]::UtcNow - $lastHeartbeat).TotalSeconds -ge 10) {
            Write-Frame (@{ type = 'heartbeat' } | ConvertTo-Json -Compress)
            $lastHeartbeat = [DateTime]::UtcNow
        }
    }
    """#
}
