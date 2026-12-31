import XCTest
@testable import Detours

final class SSHConnectionStateTests: XCTestCase {
    func testStateChangeNotificationPostsOnMainThread() async throws {
        let hostID = UUID()
        let connection = SSHConnection(configuration: SSHConnectionConfiguration(hostID: hostID, sshTarget: "devtest"))
        let expectation = expectation(description: "state change posted on main thread")
        let observer = NotificationCenter.default.addObserver(
            forName: .sshConnectionStateDidChange,
            object: nil,
            queue: nil
        ) { notification in
            guard let change = notification.object as? SSHConnectionStateChange,
                  change.hostID == hostID else {
                return
            }
            XCTAssertTrue(Thread.isMainThread)
            expectation.fulfill()
        }
        defer { NotificationCenter.default.removeObserver(observer) }

        await Task.detached {
            await connection.simulateConnectedForTesting()
        }.value

        await fulfillment(of: [expectation], timeout: 1)
    }

    func testCleanupOnlyRemovesMarkersOfDeadLaunches() async throws {
        let root = URL(fileURLWithPath: "/tmp/dt-" + UUID().uuidString.prefix(8))
        let directory = root.appendingPathComponent("1234567890abcdef")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: root) }
        let active = SSHControlSocket(directory: directory, target: "active")
        let stopped = SSHControlSocket(directory: directory, target: "stopped")
        try active.recordOwner()
        let child = Process()
        child.executableURL = URL(fileURLWithPath: "/usr/bin/true")
        try child.run()
        try stopped.recordOwner(pid: child.processIdentifier)
        child.waitUntilExit()
        let other = directory.appendingPathComponent("unrelated")
        try Data().write(to: other)
        await SSHControlSocket.closeAbandoned(in: root)
        let remaining = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        XCTAssertEqual(remaining.count, 2)
        XCTAssertTrue(remaining.contains("unrelated"))
        XCTAssertTrue(remaining.contains { $0.hasPrefix(".detours-\(getpid())-") })
    }

    func testSocketIsolationAcrossAliasesHostsAndLaunches() throws {
        let root = URL(fileURLWithPath: "/Users/example/.detours/ssh")
        let host = RemoteHost(displayName: "Dev", sshTarget: "devtest")
        let other = RemoteHost(displayName: "Other", sshTarget: "devtest")
        let directory = SSHControlSocket.directory(for: host, in: root)
        XCTAssertNotEqual(directory, SSHControlSocket.directory(for: other, in: root))
        let socket = SSHControlSocket(directory: directory, target: host.sshTarget)
        let path = try XCTUnwrap(socket.path())
        XCTAssertEqual(SSHControlSocket.option(directory, host.sshTarget), "ControlPath=" + path)
        XCTAssertNotEqual(path, SSHControlSocket(directory: directory, target: "web-server").path())
        XCTAssertNotEqual(path, socket.path(launchID: UUID()))
        XCTAssertLessThan(path.utf8.count + 17, 104)
        let long = root.appendingPathComponent(String(repeating: "é", count: 40))
        XCTAssertEqual(SSHControlSocket.option(long, host.sshTarget), "ControlPath=none")
        XCTAssertTrue(RemoteHomeDirectoryProbe(sshTarget: host.sshTarget).arguments().contains("ControlPath=none"))
    }

    func testControlPathDirectoryMode0700() async throws {
        let tempDir = try createTempDirectory()
        defer { cleanupTempDirectory(tempDir) }
        let controlDirectory = tempDir.appendingPathComponent("ssh", isDirectory: true)
        let connection = SSHConnection(
            configuration: SSHConnectionConfiguration(hostID: UUID(), sshTarget: "devtest"),
            controlDirectory: controlDirectory
        )

        try await connection.prepareControlDirectoryForTesting()

        let attributes = try FileManager.default.attributesOfItem(atPath: controlDirectory.path)
        let mode = try XCTUnwrap(attributes[.posixPermissions] as? NSNumber).intValue & 0o777
        XCTAssertEqual(mode, 0o700)
    }

    func testIdleDisconnectAfterFiveMinutes() async throws {
        let connection = SSHConnection(
            configuration: SSHConnectionConfiguration(hostID: UUID(), sshTarget: "devtest"),
            idleTimeout: 0.02
        )

        await connection.setActivePaneCount(1)
        await connection.simulateConnectedForTesting()
        try await Task.sleep(nanoseconds: 60_000_000)
        let stateWithActivePane = await connection.state
        XCTAssertEqual(stateWithActivePane, .connected)

        await connection.setActivePaneCount(0)
        try await Task.sleep(nanoseconds: 60_000_000)

        let idleState = await connection.state
        let disconnectedForIdle = await connection.isDisconnectedForIdleForTesting()
        XCTAssertEqual(idleState, .disconnected)
        XCTAssertTrue(disconnectedForIdle)
    }

    func testDisconnectAdvancesStreamGeneration() async {
        let connection = SSHConnection(configuration: SSHConnectionConfiguration(hostID: UUID(), sshTarget: "devtest"))

        await connection.simulateProcessForTesting()
        let before = await connection.streamGenerationForTesting()
        await connection.disconnect()
        let after = await connection.streamGenerationForTesting()

        XCTAssertGreaterThan(after, before)
    }

}
