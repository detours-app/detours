import Foundation
import RemoteOperationSupport
import XCTest
@testable import Detours

final class RemoteHostSessionLiveTests: XCTestCase {
    func testPersistentControlRequestHasTenSecondDeadline() async throws {
        let control = try makeControlDirectory()
        defer { try? FileManager.default.removeItem(at: control) }
        let connection = SSHConnection(configuration: .init(hostID: UUID(), sshTarget: "devtest", remoteCommand: "/bin/sleep 60"),
            controlDirectory: control)
        let client = SSHRemoteRPCClient(connection: connection)
        try await connection.connect()
        let started = ContinuousClock.now
        do {
            _ = try await client.send(.protocolVersion(1))
            XCTFail("Silent control peer returned a reply")
        } catch RemoteProcessWorkerError.timedOut {
            XCTAssertGreaterThanOrEqual(started.duration(to: .now), .seconds(10))
            XCTAssertLessThan(started.duration(to: .now), .seconds(12))
        } catch {
            await connection.disconnect()
            throw error
        }
        await connection.disconnect()
    }

    func testWindowsRequestCancellationKeepsVerifiedSessionUsable() async throws {
        let control = try makeControlDirectory()
        defer { try? FileManager.default.removeItem(at: control) }
        let channel = PowerShellChannel(hostID: UUID(), sshTarget: "detours-windows", controlDirectory: control)
        let session = RemoteHostSession(transport: WindowsHostSessionTransport(channel: channel), publish: { _, _ in })
        await channel.bind(session: session)
        let ready = try await session.ensureReady()
        let markerData = try await channel.run(PowerShellScript(source: "[System.IO.Path]::GetTempFileName()"), operation: "CancellationFixture")
        let marker = try JSONDecoder().decode(String.self, from: markerData)
        let remove = try PowerShellScript(source: "param($Arguments); [System.IO.File]::Delete($Arguments.path)", arguments: ["path": marker])
        let script = try PowerShellScript(source: """
            param($Arguments)
            [System.IO.File]::WriteAllText($Arguments.path, 'started')
            [System.Threading.Thread]::Sleep(30000)
            $true
            """, arguments: ["path": marker])
        let request = Task { try await channel.run(script, operation: "CancellableReadFixture") }
        do {
            let probe = try PowerShellScript(source: "param($Arguments); [System.IO.File]::ReadAllText($Arguments.path)", arguments: ["path": marker])
            let deadline = ContinuousClock.now.advanced(by: .seconds(10))
            var started = false
            while !started, ContinuousClock.now < deadline {
                let data = try await channel.runIndependent(probe, operation: "CancellationFixtureState")
                started = try JSONDecoder().decode(String.self, from: data) == "started"
            }
            XCTAssertTrue(started, "Remote execution must start before cancellation")
            let cancelledAt = ContinuousClock.now
            request.cancel()
            do { _ = try await request.value; XCTFail("Cancelled request succeeded") } catch is CancellationError {}
            XCTAssertLessThan(cancelledAt.duration(to: .now), .seconds(5))
            try await session.requireGeneration(ready.generation)
            let next = try await channel.run(PowerShellScript(source: "7"), operation: "AfterCancellation")
            XCTAssertEqual(try JSONDecoder().decode(Int.self, from: next), 7)
            _ = try await channel.runIndependent(remove, operation: "CancellationFixtureCleanup")
            await session.disconnect()
        } catch {
            request.cancel()
            _ = await request.result
            do {
                _ = try await channel.runIndependent(remove, operation: "CancellationFixtureCleanup")
            } catch { XCTFail("Cancellation fixture cleanup failed: \(error)") }
            await session.disconnect()
            throw error
        }
    }

    func testWindowsMeasuredRequestOutlivesControlDeadline() async throws {
        let control = try makeControlDirectory()
        defer { try? FileManager.default.removeItem(at: control) }
        let channel = PowerShellChannel(hostID: UUID(), sshTarget: "detours-windows", controlDirectory: control)
        do {
            let reply = try await channel.run(PowerShellScript(source: "[System.Threading.Thread]::Sleep(11000); 7"),
                operation: "MeasuredDeadlineFixture", progress: RemoteMeasuredProgress())
            XCTAssertEqual(try JSONDecoder().decode(Int.self, from: reply), 7)
            await channel.disconnect()
        } catch {
            await channel.disconnect()
            throw error
        }
    }

    func testDisconnectStopsWaitingPersistentReader() async throws {
        let control = try makeControlDirectory()
        defer { try? FileManager.default.removeItem(at: control) }
        let deployer = ServerDeployer(client: SSHServerDeploymentClient(sshTarget: "devtest"),
            bundledBinaryDirectoryURL: URL(fileURLWithPath: "resources/Servers"))
        _ = try await deployer.deployIfNeeded()
        let connection = SSHConnection(configuration: .init(hostID: UUID(), sshTarget: "devtest"), controlDirectory: control)
        try await connection.connect()
        let entered = expectation(description: "Persistent reader started")
        let reader = Task {
            entered.fulfill()
            return try await connection.receive()
        }
        await fulfillment(of: [entered], timeout: 1)
        let readDeadline = ContinuousClock.now.advanced(by: .seconds(1))
        while !(await connection.hasPendingReaderForTesting()), ContinuousClock.now < readDeadline {
            try await Task.sleep(for: .milliseconds(2))
        }
        let pending = await connection.hasPendingReaderForTesting()
        XCTAssertTrue(pending, "Expected an actual blocked pipe reader")
        let started = ContinuousClock.now
        await connection.disconnect()
        do { _ = try await reader.value; XCTFail("Disconnected reader returned a stale frame") } catch {}
        XCTAssertLessThan(started.duration(to: .now), .seconds(5))
        let state = await connection.state
        XCTAssertEqual(state, .disconnected)
    }

    func testSSHAuthenticationRejectionStopsWithoutRetryBudget() async throws {
        let control = try makeControlDirectory()
        defer { try? FileManager.default.removeItem(at: control) }
        let host = UUID()
        let connection = SSHConnection(configuration: .init(hostID: host, sshTarget: "detours-readiness-no-account@devtest"), controlDirectory: control)
        let raw = SSHRemoteRPCClient(connection: connection)
        let client = RemoteSessionRPCClient(connection: connection, client: raw)
        let watcher = RemoteWatcherClient(hostID: host, rpcClient: client)
        let session = RemoteHostSession(transport: client, publish: { _, _ in })
        await client.bind(session: session, watcher: watcher)
        let clock = ContinuousClock()
        let start = clock.now
        do {
            _ = try await session.ensureReady()
            XCTFail("Nonexistent SSH account became ready")
        } catch RemoteHostSessionError.failed(.authentication(_)) {
            XCTAssertLessThan(start.duration(to: clock.now), .seconds(10))
        } catch {
            await session.disconnect()
            throw error
        }
        await session.disconnect()
    }

    func testUnixPersistentSessionNegotiatesAndListsAfterReconnect() async throws {
        let control = try makeControlDirectory()
        defer { try? FileManager.default.removeItem(at: control) }
        let target = "devtest"
        let registry = RemoteConnectionRegistry(controlDirectory: control)
        let host = RemoteHost(displayName: "Unix session fixture", sshTarget: target, kind: .unix)
        let resources = try await registry.resources(for: host)
        let session = resources.session
        let provider = resources.provider
        let cached = try await registry.resources(for: host)
        XCTAssertTrue(cached.session === session)
        let bound = await MainActor.run { FileOperationQueue.shared.remoteFileProviders[host.id] != nil }
        XCTAssertTrue(bound, "Production assembly must register its operation provider")
        do {
            let first = try await session.ensureReady()
            let location = Location.remote(hostID: host.id, path: "/etc")
            let watch = try await provider.watch(location) { _ in }
            let entries = try await provider.list(location, showHidden: false)
            XCTAssertTrue(entries.contains { $0.name == "hosts" })
            try await session.forceReconnect()
            let second = try await session.ensureReady()
            XCTAssertGreaterThan(second.generation, first.generation)
            XCTAssertEqual(second.handshake, first.handshake)
            let refreshed = try await provider.list(location, showHidden: false)
            XCTAssertTrue(refreshed.contains { $0.name == "hosts" })
            let search = RemoteSearchChannel(sshTarget: target, controlDirectory: control, session: session)
            var matches: [RemoteFindMatch] = []
            for try await batch in search.search(query: Data("hosts".utf8), cap: 1) {
                matches.append(contentsOf: batch)
            }
            XCTAssertFalse(matches.isEmpty, "Search did not find a visible hosts entry")
            let size = try XCTUnwrap(refreshed.first { $0.name == "hosts" }?.fileSize)
            let lookup = try await provider.operationRequest(.lookup(.init(account: second.handshake.account, path: .unix(Data("/etc/hosts".utf8)))))
            guard case .lookup(.found(let observation)) = lookup else { throw RemoteHostSessionError.invalidHandshake }
            XCTAssertEqual(observation.byteCount, UInt64(size))
            let transfer = RemoteTransferChannel(sshTarget: target, controlDirectory: control, session: session)
            let downloaded = control.appendingPathComponent("hosts-copy")
            try await transfer.download(source: RemotePath("/etc/hosts"), expectedByteCount: size, to: downloaded)
            let contents = try Data(contentsOf: downloaded)
            XCTAssertEqual(Int64(contents.count), size)
            XCTAssertFalse(contents.isEmpty)
            do {
                try await transfer.download(source: RemotePath("/etc/hosts"), expectedByteCount: size, to: downloaded)
                XCTFail("Download replaced an existing destination")
            } catch let error as CocoaError {
                XCTAssertEqual(error.code, .fileWriteFileExists)
            }
            XCTAssertEqual(try Data(contentsOf: downloaded), contents)
            let remaining = try FileManager.default.contentsOfDirectory(atPath: control.path)
            XCTAssertFalse(remaining.contains { $0.hasPrefix(".detours-partial-") })
            await provider.unwatch(watch)
            await registry.unregister(hostID: host.id)
            let cleared = await MainActor.run { FileOperationQueue.shared.remoteFileProviders[host.id] == nil }
            XCTAssertTrue(cleared, "Teardown must remove its operation provider")
        } catch {
            await registry.unregister(hostID: host.id)
            throw error
        }
    }

    func testWindowsSessionNegotiatesAndListsAfterReconnect() async throws {
        let control = try makeControlDirectory()
        defer { try? FileManager.default.removeItem(at: control) }
        let registry = RemoteConnectionRegistry(controlDirectory: control)
        let host = RemoteHost(displayName: "Windows session fixture", sshTarget: "detours-windows", kind: .windows)
        let resources = try await registry.resources(for: host)
        let session = resources.session
        let provider = resources.provider
        let cached = try await registry.resources(for: host)
        XCTAssertTrue(cached.session === session)
        let bound = await MainActor.run { FileOperationQueue.shared.remoteFileProviders[host.id] != nil }
        XCTAssertTrue(bound, "Production assembly must register its operation provider")
        do {
            let first = try await session.ensureReady()
            let home = resources.homePath
            let location = Location.remote(hostID: host.id, path: home)
            let watch = try await provider.watch(location) { _ in }
            _ = try await provider.list(location, showHidden: false)
            try await session.forceReconnect()
            let second = try await session.ensureReady()
            XCTAssertGreaterThan(second.generation, first.generation)
            XCTAssertEqual(second.handshake, first.handshake)
            _ = try await provider.list(location, showHidden: false)
            await provider.unwatch(watch)
            await registry.unregister(hostID: host.id)
            let cleared = await MainActor.run { FileOperationQueue.shared.remoteFileProviders[host.id] == nil }
            XCTAssertTrue(cleared, "Teardown must remove its operation provider")
        } catch {
            await registry.unregister(hostID: host.id)
            throw error
        }
    }

    private func makeControlDirectory() throws -> URL {
        let directory = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".detours/rs-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        return directory
    }
}
