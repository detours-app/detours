import XCTest
import DetoursProcess
@testable import Detours

enum ContentExamples {
    static let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("resources/fixtures/content-search")
    static let bundle = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        .appendingPathComponent(".build/app/Detours.app/Contents/Resources/Servers")

    static func compare(_ search: (String) async throws -> [ContentSearchEvent]) async throws {
        let data = try Data(contentsOf: folder.appendingPathComponent("expected.json"))
        let queries = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: [String: [Any]]])
        for (query, expected) in queries {
            let events = try await search(query)
            XCTAssertTrue(events.compactMap(\.reason).isEmpty)
            let matches = events.compactMap(\.match)
            XCTAssertEqual(matches.count, expected.count)
            for match in matches {
                let name = (RemotePath(bytes: match.path).lossyDisplayString as NSString).lastPathComponent
                XCTAssertEqual(match.count, expected[name]?.first as? Int, name)
                XCTAssertEqual(match.position, expected[name]?.last as? String, name)
                XCTAssertLessThanOrEqual(match.snippet.count, 200)
                let range = try XCTUnwrap(Range(NSRange(location: match.start, length: match.length), in: match.snippet))
                XCTAssertTrue(query.lowercased().hasPrefix(match.snippet[range].lowercased()))
            }
        }
    }
}

final class ContentSearchHostTests: XCTestCase {
    private func run(_ tool: String, _ arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/" + tool)
        process.arguments = arguments
        let output = Pipe()
        process.standardOutput = output
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw CocoaError(.fileReadUnknown) }
        return (String(data: data, encoding: .utf8) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func timeConnection(_ host: String, sandbox: String, bundle: URL, label: String) async throws {
        let target = sandbox + "/" + label
        let client = SSHServerDeploymentClient(sshTarget: host)
        let deployer = ServerDeployer(client: client, bundledBinaryDirectoryURL: bundle, installDirectory: target)
        for attempt in ["first", "repeat"] {
            let id = UUID()
            let start = ContinuousClock.now
            _ = try await deployer.deployIfNeeded(includeReaders: false)
            let connection = SSHConnection(configuration: .init(hostID: id, sshTarget: host, remoteCommand: target + "/detours-server"))
            let rpc = SSHRemoteRPCClient(connection: connection)
            try await connection.connect()
            do {
                _ = try await rpc.send(.list(path: RemotePath(sandbox), showHidden: false))
                print("RESULT \(label) \(attempt) to listing \(start.duration(to: .now))")
                if label == "readers" { await deployer.prepareReaders() }
                await connection.disconnect()
            } catch {
                await connection.disconnect()
                throw error
            }
        }
    }

    func testMacAndLinuxHostsMatchFixtureAndStop() async throws {
        for host in ["wraith", "devtest"] {
            let sandbox = try run("ssh", [host, "mktemp -d /tmp/detours-search.XXXXXXXX"])
            guard sandbox.range(of: #"^/tmp/detours-search\.[a-zA-Z0-9]{8}$"#, options: .regularExpression) != nil else {
                throw CocoaError(.fileWriteInvalidFileName)
            }
            defer {
                do {
                    let entries = try run("ssh", [host, "find \(sandbox) -depth -type f -print"])
                    for path in entries.split(separator: "\n") {
                        guard path.hasPrefix(sandbox + "/"), !path.contains("'"), !path.contains("/../") else { throw CocoaError(.fileWriteInvalidFileName) }
                    }
                    _ = try run("ssh", [host, "find \(sandbox) -depth -type f -exec unlink {} \\; && find \(sandbox) -depth -type d -exec rmdir {} \\; && test ! -e \(sandbox)"])
                } catch { XCTFail("Search fixture cleanup failed \(error)") }
            }
            if host == "devtest" {
                let baseline = try createTempDirectory()
                defer { cleanupTempDirectory(baseline) }
                let helper = "detours-server-x86_64-linux"
                try FileManager.default.copyItem(at: ContentExamples.bundle.appendingPathComponent(helper), to: baseline.appendingPathComponent(helper))
                try await timeConnection(host, sandbox: sandbox, bundle: baseline, label: "baseline")
                try await timeConnection(host, sandbox: sandbox, bundle: ContentExamples.bundle, label: "readers")
            }
            let client = SSHServerDeploymentClient(sshTarget: host)
            let tools = sandbox + "/tools"
            let deployer = ServerDeployer(client: client, bundledBinaryDirectoryURL: ContentExamples.bundle, installDirectory: tools)
            _ = try await deployer.deployIfNeeded()
            _ = try run("scp", ["-qr", ContentExamples.folder.appendingPathComponent("files").path, host + ":" + sandbox + "/files"])
            let directory = try createTempDirectory()
            defer { cleanupTempDirectory(directory) }
            let sample = ContentExamples.folder.appendingPathComponent("files/kündung.pdf")
            for index in 1...200 {
                try FileManager.default.copyItem(at: sample, to: directory.appendingPathComponent("page-\(index).pdf"))
            }
            _ = try run("scp", ["-qr", directory.path, host + ":" + sandbox + "/stop"])
            let cancelRoot = Data((sandbox + "/stop").utf8)
            let images = host == "devtest" ? ["debian:12-slim", "ubuntu:22.04", "rockylinux:9-minimal"] : ["macOS"]
            for image in images {
                let command = host == "devtest"
                    ? "docker run --rm --network none --user $(id -u):$(id -g) -i --name \((sandbox as NSString).lastPathComponent) -v \(sandbox):\(sandbox) \(image) \(tools)/detours-server"
                    : tools + "/detours-server"
                let channel = RemoteSearchChannel(sshTarget: host, remoteCommand: command)
                let root = Data((sandbox + "/files").utf8)
                try await ContentExamples.compare { query in
                    var events = [ContentSearchEvent]()
                    for try await batch in channel.contents(.init(root: root, query: query, includeHidden: false)) { events += batch }
                    return events
                }
                let task = Task {
                    for try await events in channel.contents(.init(root: cancelRoot, query: "notice period", includeHidden: false)) {
                        XCTAssertLessThan(events.last?.searched ?? 200, 200)
                        withUnsafeCurrentTask { $0?.cancel() }
                    }
                }
                _ = await task.result
                let deadline = ContinuousClock.now.advanced(by: .seconds(5))
                var running = ""
                repeat {
                    running = try run("ssh", [host, "pgrep -f '\(tools)/[d]etours-server|\(tools)/[p]dftotext' || true"])
                    if running.isEmpty { break }
                    try await Task.sleep(for: .milliseconds(100))
                } while ContinuousClock.now < deadline
                XCTAssertTrue(running.isEmpty)
                print("RESULT matched fixtures and stopped on \(image)")
            }
        }
    }
}
