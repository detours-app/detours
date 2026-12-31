import Darwin
import os
import Foundation

actor PowerShellChannel: RemoteConnectionHandle {
    private struct Request: Encodable {
        let id: UInt64
        let operation: String
        let script: String
        let cacheProtocol: Bool
        let persistent: Bool
        let argumentsJSON: String
    }

    private struct Response: Decodable {
        let id: UInt64
        let ok: Bool
        let resultJSON: String?
        let error: String?
        let retire: Bool?
    }

    // A worker owns its FIFO, process and protocol cache. Only this actor mutates them.
    private final class Worker {
        let transport: any PowerShellChannelTransport
        var started = false
        var loadedProtocol = false
        var busy = false
        var waiters: [(id: UUID, continuation: CheckedContinuation<Void, Error>)] = []

        init(_ transport: any PowerShellChannelTransport) { self.transport = transport }
    }

    private let progressFactory: (@Sendable () -> any PowerShellChannelTransport)?
    private var progressWorkers: [UUID: Worker] = [:]
    #if DEBUG
    private(set) var processStarts = 0
    private(set) var progressRequests = 0
    #endif
    private let operations: Worker
    private let browsing: Worker?
    private var transport: any PowerShellChannelTransport { operations.transport }
    private var isStarted: Bool { operations.started || browsing?.started == true }
    private let independentTransportFactory: (@Sendable () -> any PowerShellChannelTransport)?
    private var independentTransports: [UUID: any PowerShellChannelTransport] = [:]
    private var independentTasks: [UUID: Task<Data, Error>] = [:]
    private let hostID: UUID?
    private let idleTimeout: TimeInterval
    private var nextRequestID: UInt64 = 1
    private var activePaneCount = 0
    private var inFlightOperationCount = 0
    private var idleDisconnectTask: Task<Void, Never>?
    private weak var session: RemoteHostSession?
    private var sessionManaged = false
    private var sessionGeneration: UInt64?
    private var sessionFailure: (@Sendable (UInt64, SSHConnectionFailureReason) async -> Void)?

    private var state: SSHConnectionState = .disconnected {
        didSet { publishStateChange(from: oldValue, to: state) }
    }

    init(
        hostID: UUID,
        sshTarget: String,
        controlDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".detours/ssh", isDirectory: true),
        hostTrust: SSHHostTrust = SSHHostTrust(),
        idleTimeout: TimeInterval = 5 * 60
    ) {
        self.hostID = hostID
        self.idleTimeout = idleTimeout
        progressFactory = {
            PowerShellProcessTransport(sshTarget: sshTarget, controlDirectory: controlDirectory, hostTrust: hostTrust)
        }
        independentTransportFactory = {
            PowerShellProcessTransport(sshTarget: sshTarget, controlDirectory: controlDirectory,
                hostTrust: hostTrust, executionMode: .oneShot)
        }
        operations = Worker(PowerShellProcessTransport(sshTarget: sshTarget, controlDirectory: controlDirectory, hostTrust: hostTrust))
        browsing = Worker(PowerShellProcessTransport(sshTarget: sshTarget, controlDirectory: controlDirectory, hostTrust: hostTrust))
    }

    init(transport: any PowerShellChannelTransport, hostID: UUID? = nil, idleTimeout: TimeInterval = 5 * 60,
         independentTransportFactory: (@Sendable () -> any PowerShellChannelTransport)? = nil) {
        operations = Worker(transport)
        browsing = nil
        self.progressFactory = independentTransportFactory
        self.independentTransportFactory = independentTransportFactory
        self.hostID = hostID
        self.idleTimeout = idleTimeout
    }

    func run(_ script: PowerShellScript, operation: String, progress: RemoteMeasuredProgress? = nil) async throws -> Data {
        guard operation == "List" || operation == "DriveList" else {
            return try await performRequest(script, operation: operation, progress: progress)
        }
        try Task.checkCancellation()
        // Leave the FIFO slot with the reader until its frame has drained. A newer
        // listing can reuse that process without ever seeing the old reply.
        let replies = AsyncThrowingStream<Data, Error> { continuation in
            let task = Task {
                do {
                    let data = try await self.performRequest(script, operation: operation, progress: progress)
                    continuation.yield(data)
                    continuation.finish()
                } catch { continuation.finish(throwing: error) }
            }
            continuation.onTermination = { reason in
                guard case .cancelled = reason else { return }
                Task {
                    do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
                    task.cancel()
                }
            }
        }
        for try await data in replies {
            try Task.checkCancellation()
            return data
        }
        throw CancellationError()
    }

    private func performRequest(_ script: PowerShellScript, operation: String, progress: RemoteMeasuredProgress?) async throws -> Data {
        if sessionManaged {
            guard let session else { throw RemoteHostSessionError.retired }
            let lifetime = try await session.acquireLifetime(.reader)
            defer { lifetime.release() }
            let ready = try await session.ensureReady()
            let reply = try await runRequest(script, operation: operation, generation: ready.generation, progress: progress)
            try Task.checkCancellation()
            try await session.requireGeneration(ready.generation)
            return reply
        }
        return try await runRequest(script, operation: operation, generation: nil, progress: progress)
    }

    func progressReading(_ script: PowerShellScript, operation: String, monitor: UUID) async throws -> Data {
        guard let progressFactory else { throw PowerShellChannelError.invalidResponse("No progress transport") }
        let worker = progressWorkers[monitor] ?? Worker(progressFactory())
        progressWorkers[monitor] = worker
        try Task.checkCancellation()
        if !worker.started {
            try await worker.transport.start(dispatcherBase64: Self.dispatcherBase64)
            worker.started = true
            #if DEBUG
            processStarts += 1
            #endif
        }
        #if DEBUG
        progressRequests += 1
        #endif
        return try await exchange(script, operation: operation, through: worker.transport, worker: worker,
                                  cacheProtocol: script.source == WindowsOperationScripts.protocolScript)
    }

    func stopProgress(_ monitor: UUID) async {
        if let worker = progressWorkers.removeValue(forKey: monitor) { await stop(worker) }
    }

    func runIndependent(_ script: PowerShellScript, operation: String) async throws -> Data {
        guard let independentTransportFactory else {
            throw PowerShellChannelError.invalidResponse("Independent control transport is unavailable")
        }
        let lifetime = try await acquireLifetime(.reader)
        defer { lifetime?.release() }
        let generation = try await readyForAuxiliaryRequest()
        let independent = independentTransportFactory()
        #if DEBUG
        processStarts += 1
        #endif
        let id = UUID()
        independentTransports[id] = independent
        let task = Task {
            try await self.performIndependentRequest(script, operation: operation, through: independent, generation: generation)
        }
        independentTasks[id] = task
        defer {
            independentTransports.removeValue(forKey: id)
            independentTasks.removeValue(forKey: id)
        }
        return try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            task.cancel()
        }
    }

    private func performIndependentRequest(_ script: PowerShellScript, operation: String,
                                           through independent: any PowerShellChannelTransport, generation: UInt64?) async throws -> Data {
        do {
            try await validateAuxiliaryRequest(generation: generation)
            try await independent.start(dispatcherBase64: Self.dispatcherBase64)
            try await validateAuxiliaryRequest(generation: generation)
            let reply = try await exchange(script, operation: operation, through: independent)
            await independent.stop()
            try await validateAuxiliaryRequest(generation: generation)
            return reply
        } catch {
            await independent.stop()
            throw error
        }
    }

    func performAuxiliaryWorker<Value: Sendable>(
        _ worker: RemoteProcessWorker,
        kind: RemoteSessionLifetimeKind,
        body: @escaping @Sendable (RemoteProcessWorker) throws -> Value
    ) async throws -> Value {
        if sessionManaged {
            guard let session else { throw RemoteHostSessionError.retired }
            return try await session.performOwnedWorker(worker, kind: kind, body: body)
        }
        return try await worker.perform(body)
    }

    private func stopIndependentTransports() async {
        for task in independentTasks.values { task.cancel() }
        let active = Array(independentTransports.values)
        for transport in active { await transport.stop() }
    }

    func bind(session: RemoteHostSession) {
        self.session = session
        sessionManaged = true
        cancelIdleDisconnect()
    }

    func acquireLifetime(_ kind: RemoteSessionLifetimeKind) async throws -> RemoteSessionLifetime? {
        guard sessionManaged else { return nil }
        guard let session else { throw RemoteHostSessionError.retired }
        return try await session.acquireLifetime(kind)
    }

    func readyForAuxiliaryRequest() async throws -> UInt64? {
        guard sessionManaged else { return nil }
        guard let session else { throw RemoteHostSessionError.retired }
        return try await session.ensureReady().generation
    }

    func validateAuxiliaryRequest(generation: UInt64?) async throws {
        try Task.checkCancellation()
        guard sessionManaged else { return }
        guard let session, let generation else { throw RemoteHostSessionError.retired }
        try await session.requireGeneration(generation)
    }

    func startSessionGeneration(_ generation: UInt64, onFailure: @escaping @Sendable (UInt64, SSHConnectionFailureReason) async -> Void) {
        sessionGeneration = generation
        sessionFailure = onFailure
    }

    func handshakeRequest(_ script: PowerShellScript, generation: UInt64) async throws -> Data {
        try await runRequest(script, operation: "OperationHandshake", generation: generation)
    }

    func retireSessionGeneration(_ generation: UInt64) async {
        guard sessionGeneration == generation else { return }
        sessionGeneration = nil
        sessionFailure = nil
        await stopWorkers()
        await stopIndependentTransports()
        await transport.closeControlConnection()
    }

    private func runRequest(_ script: PowerShellScript, operation: String, generation: UInt64?, progress: RemoteMeasuredProgress? = nil) async throws -> Data {
        let isProtocol = script.source == WindowsOperationScripts.protocolScript
        let worker = isProtocol ? operations : (browsing ?? operations)
        try await acquireRequestSlot(worker)
        beginInFlightOperation()
        defer {
            endInFlightOperation()
            releaseRequestSlot(worker)
        }
        do {
            try Task.checkCancellation()
            if sessionManaged, generation == nil || generation != sessionGeneration { throw RemoteHostSessionError.obsoleteGeneration }
            if worker.started && !worker.transport.isRunning { await stop(worker) }
            if !worker.started {
                try await worker.transport.start(dispatcherBase64: Self.dispatcherBase64)
                worker.started = true
                #if DEBUG
                processStarts += 1
                #endif
            }
            if sessionManaged, generation != sessionGeneration { throw RemoteHostSessionError.obsoleteGeneration }
            let reply = try await exchange(script, operation: operation, through: worker.transport,
                                           progress: progress, worker: worker, cacheProtocol: isProtocol)
            if sessionManaged, generation != sessionGeneration { throw RemoteHostSessionError.obsoleteGeneration }
            return reply
        } catch {
            await stop(worker)
            if error is CancellationError || Task.isCancelled { throw CancellationError() }
            if case PowerShellChannelError.remoteError = error { throw error }
            if sessionManaged {
                if let generation, generation == sessionGeneration {
                    await sessionFailure?(generation, RemoteHostSession.reason(for: error))
                }
                throw error
            }
            await retireAfterProtocolFailure(reason: .transport(error.localizedDescription))
            throw error
        }
    }

    private func stop(_ worker: Worker) async {
        worker.started = false
        worker.loadedProtocol = false
        await worker.transport.stop()
    }

    private func stopOperations() async { await stop(operations) }

    private func stopWorkers() async {
        for id in Array(progressWorkers.keys) { await stopProgress(id) }
        async let endOperations: Void = stopOperations()
        if let browsing { await stop(browsing) }
        await endOperations
    }

    private func exchange(_ script: PowerShellScript, operation: String,
                          through transport: any PowerShellChannelTransport, progress: RemoteMeasuredProgress? = nil,
                          worker: Worker? = nil, cacheProtocol: Bool = false) async throws -> Data {
        try Task.checkCancellation()
        let requestID = nextRequestID
        nextRequestID += 1

        let request = Request(
            id: requestID,
            operation: operation,
            script: cacheProtocol && worker?.loadedProtocol == true ? "" : script.sourceBase64UTF16LE,
            cacheProtocol: cacheProtocol,
            persistent: worker != nil,
            argumentsJSON: script.argumentsJSON
        )
        let payload = try JSONEncoder.detoursWindows.encode(request)
        let responsePayload: Data
        if let progress {
            try await transport.sendFrame(try RPCStreamHandler.encodeFrame(payload), progress: progress)
            try Task.checkCancellation()
            responsePayload = try await transport.readFrame(progress: progress)
        } else {
            try await transport.sendFrame(try RPCStreamHandler.encodeFrame(payload))
            try Task.checkCancellation()
            responsePayload = try await transport.readFrame()
        }
        let response = try JSONDecoder.detoursWindows.decode(Response.self, from: responsePayload)
        guard response.id == requestID else {
            throw PowerShellChannelError.responseIDMismatch(expected: requestID, actual: response.id)
        }
        // A complete framed reply means the host connection is live, even if the operation it
        // carried failed.
        if !sessionManaged { transition(to: .connected) }
        guard response.ok else {
            let detail = response.error ?? "PowerShell operation failed."
            Logger(subsystem: "com.detours", category: "windows").error("Windows \(operation) failed: \(detail, privacy: .private)")
            throw PowerShellChannelError.remoteError(detail)
        }
        if let worker {
            if response.retire == true { await stop(worker) } else if cacheProtocol { worker.loadedProtocol = true }
        }
        return Data((response.resultJSON ?? "null").utf8)
    }

    func setActivePaneCount(_ count: Int) async {
        activePaneCount = max(0, count)
        scheduleIdleDisconnectIfNeeded()
    }

    func forceReconnect() async throws {
        // Clear state before the teardown await so a concurrent request cannot observe a
        // stale "started" flag while the transport is stopping.
        cancelIdleDisconnect()
        transition(to: .connecting)
        await stopWorkers()
        // Verify reachability with a trivial request so a successful manual reconnect
        // publishes .connected and resumes any paused queue operation.
        _ = try await run(PowerShellScript(source: "$true"), operation: "ReconnectCheck")
    }

    func disconnect() async {
        activePaneCount = 0
        inFlightOperationCount = 0
        cancelIdleDisconnect()
        await stopWorkers()
        // Close the shared control master so the host's watch and transfer sessions
        // multiplexed over it do not linger after the channel goes away (e.g. on app quit).
        await stopIndependentTransports()
        await transport.closeControlConnection()
        transition(to: .disconnected)
    }

    /// Exercises the same channel teardown and failed-state publication as an unexpected
    /// transport loss. This is reached only through the runtime-gated UI-test command seam.
    func interruptForUITest() async {
        cancelIdleDisconnect()
        await stopWorkers()
        await stopIndependentTransports()
        await transport.closeControlConnection()
        transition(to: .failed(reason: .transport("UI test connection dropped")))
        if let generation = sessionGeneration {
            await sessionFailure?(generation, .transport("UI test connection dropped"))
        }
    }

    #if DEBUG
    func isStartedForTesting() -> Bool {
        isStarted
    }

    func inFlightOperationCountForTesting() -> Int {
        inFlightOperationCount
    }

    func simulateConnectedForTesting() {
        transition(to: .connected)
    }
    #endif

    private func beginInFlightOperation() {
        inFlightOperationCount += 1
        cancelIdleDisconnect()
    }

    private func endInFlightOperation() {
        inFlightOperationCount = max(0, inFlightOperationCount - 1)
        scheduleIdleDisconnectIfNeeded()
    }

    private var hasIdleBlockers: Bool {
        activePaneCount > 0 || inFlightOperationCount > 0
    }

    private func scheduleIdleDisconnectIfNeeded() {
        cancelIdleDisconnect()
        guard !sessionManaged, isStarted, !hasIdleBlockers else { return }
        let timeout = idleTimeout
        idleDisconnectTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
            } catch {
                return
            }
            await self?.disconnectForIdleIfStillInactive()
        }
    }

    private func cancelIdleDisconnect() {
        idleDisconnectTask?.cancel()
        idleDisconnectTask = nil
    }

    private func disconnectForIdleIfStillInactive() async {
        guard isStarted, !hasIdleBlockers else { return }
        idleDisconnectTask = nil
        // Idle teardown is silent: the connection logically still exists (the next request
        // transparently reconnects), so it is not surfaced as a drop.
        await stopWorkers()
    }

    private func transition(to newState: SSHConnectionState) {
        guard state != newState else { return }
        state = newState
    }

    private func publishStateChange(from oldState: SSHConnectionState, to newState: SSHConnectionState) {
        guard !sessionManaged, let hostID else { return }
        Task { @MainActor in
            RemoteConnectionStateStore.shared.setState(newState, for: hostID, oldState: oldState)
        }
    }

    func pendingRequestCountForTesting() -> Int { operations.waiters.count + (browsing?.waiters.count ?? 0) }

    /// FIFO mutex over the shared transport: each request fully completes its send and read
    /// before the next begins. Ownership passes directly to the next waiter on release.
    private func acquireRequestSlot(_ worker: Worker) async throws {
        try Task.checkCancellation()
        if !worker.busy {
            worker.busy = true
            return
        }
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                worker.waiters.append((id, continuation))
            }
        } onCancel: {
            Task { await self.cancelRequestWaiter(id) }
        }
    }

    private func cancelRequestWaiter(_ id: UUID) {
        for worker in [operations, browsing].compactMap({ $0 }) {
            if let index = worker.waiters.firstIndex(where: { $0.id == id }) {
                worker.waiters.remove(at: index).continuation.resume(throwing: CancellationError())
                return
            }
        }
    }

    private func releaseRequestSlot(_ worker: Worker) {
        if worker.waiters.isEmpty {
            worker.busy = false
        } else {
            worker.waiters.removeFirst().continuation.resume()
        }
    }

    private func retireAfterProtocolFailure(reason: SSHConnectionFailureReason) async {
        cancelIdleDisconnect()
        transition(to: .failed(reason: reason))
    }

}
