import Foundation

struct ServerTransferProgress: Sendable {
    @TaskLocal static var finish: (@Sendable () -> Void)?
    @TaskLocal static var report: (@Sendable (UInt64) -> Void)?
    let operation: UUID
    let name: String
    let total: UInt64
    let verb: String
    var bytes: UInt64 = 0
    var finishing = false

    var fraction: Double { total == 0 ? 0 : Double(min(bytes, total)) / Double(total) }

    var summary: String {
        if finishing { return "Finishing \(name)" }
        guard total > 0 else { return "\(verb) \(name)" }
        let current = ByteCountFormatter.string(fromByteCount: Int64(clamping: min(bytes, total)), countStyle: .file)
        let size = ByteCountFormatter.string(fromByteCount: Int64(clamping: total), countStyle: .file)
        return "\(verb) \(name), \(current) of \(size)"
    }

    func tracking<T: Sendable>(_ body: @Sendable () async throws -> T) async throws -> T {
        let publish: @Sendable (UInt64) -> Void = { count in
            var value = self
            value.bytes = count
            Task { @MainActor [value] in FileOperationQueue.shared.showServerTransfer(value) }
        }
        publish(0)
        let seal: @Sendable () -> Void = {
            var value = self
            value.finishing = true
            Task { @MainActor [value] in FileOperationQueue.shared.showServerTransfer(value) }
        }
        return try await Self.$finish.withValue(seal) {
            try await Self.$report.withValue(publish) { try await body() }
        }
    }
}

final class RemoteMeasuredProgress: @unchecked Sendable {
    enum Source: Hashable { case sent, remote }
    private let lock = NSLock()
    private var measuredBytes: [Source: UInt64] = [:]
    private var advanced: ContinuousClock.Instant
    private var failure: Error?
    private let timeout: Duration
    private let report = ServerTransferProgress.report
    private var lastReport: ContinuousClock.Instant?

    init(startedAt: ContinuousClock.Instant = .now, timeout: Duration = .seconds(30)) {
        advanced = startedAt
        self.timeout = timeout
    }

    func record(_ bytes: UInt64, at now: ContinuousClock.Instant = .now, source: Source = .remote) {
        lock.withLock {
            guard bytes > measuredBytes[source, default: 0] else { return }
            measuredBytes[source] = bytes
            advanced = now
            if lastReport.map({ $0.duration(to: now) >= .milliseconds(100) }) ?? true {
                lastReport = now
                report?(bytes)
            }
        }
    }

    func fail(_ error: Error) { lock.withLock { failure = error } }

    func check(at now: ContinuousClock.Instant = .now) throws {
        try lock.withLock {
            if let failure { throw failure }
            if advanced.duration(to: now) >= timeout { throw RemoteProcessWorkerError.timedOut }
        }
    }
}
