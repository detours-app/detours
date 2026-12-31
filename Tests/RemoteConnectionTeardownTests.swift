import XCTest
@testable import Detours

/// Verifies that quitting tears down remote connections so SSH control masters (and the
/// remote watcher processes multiplexed over them) do not linger after the app exits.
final class RemoteConnectionTeardownTests: XCTestCase {
    func testQuitClosesEachTrackedSocketEvenAfterSessionRemoval() async {
        actor Recorder {
            var closed: [SSHControlSocket] = []
            func record(_ socket: SSHControlSocket) { closed.append(socket) }
        }
        let registry = RemoteConnectionRegistry()
        let recorder = Recorder()
        let directory = FileManager.default.temporaryDirectory
        let sockets = ["web-server", "devtest"].map { SSHControlSocket(directory: directory, target: $0) }
        for socket in sockets + sockets { await registry.trackControlSocket(socket) }
        await registry.disconnectAll { await recorder.record($0) }
        await registry.disconnectAll { await recorder.record($0) }
        let closed = await recorder.closed
        XCTAssertEqual(closed.count, 2)
        XCTAssertEqual(Set(closed), Set(sockets))
    }

    func testRegisterReplacementDisconnectsOldConnectionOnly() async throws {
        let oldTransport = RecordingTeardownTransport()
        let newTransport = RecordingTeardownTransport()
        let registry = RemoteConnectionRegistry()
        let hostID = UUID()
        await registry.register(PowerShellChannel(transport: oldTransport, hostID: nil), for: hostID)

        await registry.register(PowerShellChannel(transport: newTransport, hostID: nil), for: hostID)

        let oldStoppedAfterReplacement = await oldTransport.didStop
        let oldClosedAfterReplacement = await oldTransport.didCloseControlConnection
        let newStoppedAfterReplacement = await newTransport.didStop
        let newClosedAfterReplacement = await newTransport.didCloseControlConnection
        XCTAssertTrue(oldStoppedAfterReplacement)
        XCTAssertTrue(oldClosedAfterReplacement)
        XCTAssertFalse(newStoppedAfterReplacement)
        XCTAssertFalse(newClosedAfterReplacement)

        await oldTransport.reset()
        await registry.disconnectAll()

        let oldClosedDuringFinalTeardown = await oldTransport.didCloseControlConnection
        let newStoppedDuringFinalTeardown = await newTransport.didStop
        let newClosedDuringFinalTeardown = await newTransport.didCloseControlConnection
        XCTAssertFalse(oldClosedDuringFinalTeardown)
        XCTAssertTrue(newStoppedDuringFinalTeardown)
        XCTAssertTrue(newClosedDuringFinalTeardown)
    }

    func testDisconnectAllClosesWindowsControlConnection() async throws {
        let transport = RecordingTeardownTransport()
        let channel = PowerShellChannel(transport: transport, hostID: nil)
        let registry = RemoteConnectionRegistry()
        await registry.register(channel, for: UUID())

        await registry.disconnectAll()

        let stopped = await transport.didStop
        let closed = await transport.didCloseControlConnection
        XCTAssertTrue(stopped, "Disconnect must stop the channel transport")
        XCTAssertTrue(
            closed,
            "Disconnect must close the shared SSH control master so watcher sessions do not linger after quit"
        )
    }

    func testDisconnectAllAfterClearIsNoOp() async throws {
        let transport = RecordingTeardownTransport()
        let channel = PowerShellChannel(transport: transport, hostID: nil)
        let registry = RemoteConnectionRegistry()
        await registry.register(channel, for: UUID())
        await registry.disconnectAll()
        await transport.reset()

        // The first sweep cleared the registry, so a second one must not touch the
        // already-closed transport.
        await registry.disconnectAll()

        let closedAgain = await transport.didCloseControlConnection
        XCTAssertFalse(closedAgain, "After the registry is cleared, a second disconnectAll is a no-op")
    }

    func testDisconnectAllRunsOnDisconnectHook() async throws {
        let transport = RecordingTeardownTransport()
        let channel = PowerShellChannel(transport: transport, hostID: nil)
        let registry = RemoteConnectionRegistry()
        let hook = OnDisconnectFlag()
        await registry.register(channel, onDisconnect: { await hook.markCalled() }, for: UUID())

        await registry.disconnectAll()

        let called = await hook.called
        XCTAssertTrue(called, "disconnectAll must run the onDisconnect hook so watch channels tear down on quit")
    }

    @MainActor
    func testUITestInterruptionStopsWindowsResourcesAndPublishesFailure() async throws {
        RemoteConnectionStateStore.shared.clearForTesting()
        defer { RemoteConnectionStateStore.shared.clearForTesting() }
        let transport = RecordingTeardownTransport()
        let hostID = UUID()
        let channel = PowerShellChannel(transport: transport, hostID: hostID)
        let registry = RemoteConnectionRegistry()
        let hook = OnDisconnectFlag()
        await registry.register(channel, onDisconnect: { await hook.markCalled() }, for: hostID)

        let handled = await registry.interruptWindowsConnectionsForUITest()
        let stopped = await transport.didStop
        let closed = await transport.didCloseControlConnection
        let hookCalled = await hook.called

        XCTAssertTrue(handled)
        XCTAssertTrue(stopped)
        XCTAssertTrue(closed)
        XCTAssertTrue(hookCalled)
        guard case .failed = RemoteConnectionStateStore.shared.state(for: hostID) else {
            return XCTFail("Windows interruption must publish the failed state used by the reconnect banner")
        }
    }
}

private actor OnDisconnectFlag {
    private(set) var called = false
    func markCalled() { called = true }
}

private actor RecordingTeardownTransport: PowerShellChannelTransport {
    private(set) var didStop = false
    private(set) var didCloseControlConnection = false

    func start(dispatcherBase64: String) async throws {}
    func sendFrame(_ frame: Data) async throws {}
    func readFrame() async throws -> Data { Data() }
    func stop() async { didStop = true }
    func closeControlConnection() async { didCloseControlConnection = true }
    func reset() { didStop = false; didCloseControlConnection = false }
}
