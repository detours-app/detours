import DetoursProcess
import XCTest
@testable import Detours

@MainActor
final class ContentSearchTimingTests: XCTestCase {
    func testFirstRow() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let local = env["DETOURS_TIMING_LOCAL"] else { throw XCTSkip("Requires the isolated search samples") }
        let remote = try XCTUnwrap(env["DETOURS_TIMING_REMOTE"])
        let hosts = try XCTUnwrap(env["DETOURS_TIMING_HOSTS"])
        try await measureRows(.local(URL(fileURLWithPath: local)), nil, LocalFileProvider.shared)
        for target in hosts.components(separatedBy: ",") {
            let host = RemoteHost(displayName: target, sshTarget: target)
            let control = URL(fileURLWithPath: local).deletingLastPathComponent().appendingPathComponent("sockets")
            let connection = SSHConnection(configuration: .init(hostID: host.id, sshTarget: target), controlDirectory: control)
            let raw = SSHRemoteRPCClient(connection: connection)
            let client = RemoteSessionRPCClient(connection: connection, client: raw)
            let session = RemoteHostSession(transport: client) { _, _ in }
            let watcher = RemoteWatcherClient(hostID: host.id, rpcClient: client, session: session)
            await client.bind(session: session, watcher: watcher)
            let channel = RemoteSearchChannel(sshTarget: target, remoteCommand: remote + "/measure",
                controlDirectory: control, session: session, trace: { Self.stamp($0) })
            let provider = RemoteFileProvider(hostID: host.id, rpcClient: client,
                transferChannel: RemoteTransferChannel(sshTarget: target, controlDirectory: control, session: session),
                watcherClient: watcher, searchChannel: channel)
            _ = try await session.ensureReady()
            let root = Location.remote(hostID: host.id, path: remote + "/sample")
            _ = try await provider.list(root, showHidden: false)
            let socket = SSHControlSocket(directory: control, target: target)
            let path = try XCTUnwrap(socket.path())
            XCTAssertTrue(FileManager.default.fileExists(atPath: path))
            let ping = Process()
            ping.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
            ping.arguments = ["-S", path, target, "true"]
            Self.stamp(target + " ping")
            try ping.run()
            ping.waitUntilExit()
            Self.stamp("pong")
            XCTAssertEqual(ping.terminationStatus, 0)
            let deployer = ServerDeployer(client: SSHServerDeploymentClient(sshTarget: target),
                bundledBinaryDirectoryURL: URL(fileURLWithPath: local).deletingLastPathComponent().appendingPathComponent("tools"),
                installDirectory: remote + "/tools")
            await channel.prepareReaders(deployer)
            try await measureRows(root, host, provider)
            await session.disconnect()
            await socket.close()
        }
    }

    nonisolated private static func stamp(_ label: String) {
        print("MARK \(String(format: "%.6f", Date().timeIntervalSince1970)) \(label)")
    }

    private func measureRows(_ root: Location, _ host: RemoteHost?, _ provider: any FileProvider) async throws {
        for index in 1...4 {
            let session = ContentSearchSession(root: root, host: host, provider: provider, hidden: false)
            session.stream = { source, request in
                Self.stamp("stream")
                return source.searchContents(request)
            }
            Self.stamp("\(host?.displayName ?? "local") \(index)")
            session.phrase = "notice period"
            let deadline = ContinuousClock.now.advanced(by: .seconds(10))
            while session.rows.isEmpty && session.error == nil && ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(1))
            }
            Self.stamp("row \(session.rows.first?.id.lastPathComponent ?? "missing")")
            while session.running && ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(2)) }
            Self.stamp("complete")
            XCTAssertNil(session.error)
            XCTAssertEqual(Set(session.rows.map { $0.id.lastPathComponent }),
                           ["Hosting agreement.pdf", "Renewals.xlsx", "Support contract.docx"], session.status)
        }
    }
}
