import XCTest
@testable import Detours

final class ServerDeployerTests: XCTestCase {
    func testHashCompareSkipsRedeploy() async throws {
        let bundle = try makeBundledBinary()
        defer { cleanupTempDirectory(bundle.deletingLastPathComponent()) }

        let hash = try ServerDeployer.sha256Hex(of: bundle)
        let client = FakeServerDeploymentClient(binaryInfo: .valid, remoteHash: hash)
        let deployer = ServerDeployer(client: client, bundledBinaryURL: bundle)

        let result = try await deployer.deployIfNeeded()
        let snapshot = await client.snapshot()

        XCTAssertEqual(result, ServerDeploymentResult(deployed: false, reason: .alreadyCurrent))
        XCTAssertFalse(snapshot.didUpload)
        XCTAssertFalse(snapshot.didFinalize)
    }

    func testSilentRedeployOnHashMismatch() async throws {
        let bundle = try makeBundledBinary()
        defer { cleanupTempDirectory(bundle.deletingLastPathComponent()) }

        let client = FakeServerDeploymentClient(binaryInfo: .valid, remoteHash: "old-hash")
        let deployer = ServerDeployer(client: client, bundledBinaryURL: bundle)

        let result = try await deployer.deployIfNeeded()
        let snapshot = await client.snapshot()

        XCTAssertEqual(result, ServerDeploymentResult(deployed: true, reason: .hashMismatch))
        XCTAssertTrue(snapshot.didUpload)
        XCTAssertTrue(snapshot.didFinalize)
        XCTAssertEqual(snapshot.remoteHash, try ServerDeployer.sha256Hex(of: bundle))
    }

    func testRefusesNonX86_64() async throws {
        let bundle = try makeBundledBinary()
        defer { cleanupTempDirectory(bundle.deletingLastPathComponent()) }

        let client = FakeServerDeploymentClient(
            architecture: RemoteArchitecture(system: "Linux", machine: "aarch64"),
            binaryInfo: nil,
            remoteHash: nil
        )
        let deployer = ServerDeployer(client: client, bundledBinaryURL: bundle)

        do {
            _ = try await deployer.deployIfNeeded()
            XCTFail("Expected unsupported architecture")
        } catch let error as UnsupportedArchitectureError {
            let snapshot = await client.snapshot()

            XCTAssertEqual(error, UnsupportedArchitectureError(system: "Linux", machine: "aarch64"))
            XCTAssertFalse(snapshot.didUpload)
        }
    }

    func testSelectsLinuxX86Helper() async throws {
        let directory = try makeBundledBinaryDirectory()
        defer { cleanupTempDirectory(directory) }
        let client = FakeServerDeploymentClient(
            architecture: RemoteArchitecture(system: "Linux", machine: "x86_64"),
            binaryInfo: nil,
            remoteHash: nil
        )
        let deployer = ServerDeployer(client: client, bundledBinaryDirectoryURL: directory)

        _ = try await deployer.deployIfNeeded()
        let snapshot = await client.snapshot()

        XCTAssertEqual(snapshot.uploadedLocalFileName, "detours-server-x86_64-linux")
    }

    func testSelectsDarwinX86Helper() async throws {
        let directory = try makeBundledBinaryDirectory()
        defer { cleanupTempDirectory(directory) }
        let client = FakeServerDeploymentClient(
            architecture: RemoteArchitecture(system: "Darwin", machine: "x86_64"),
            binaryInfo: nil,
            remoteHash: nil
        )
        let deployer = ServerDeployer(client: client, bundledBinaryDirectoryURL: directory)

        _ = try await deployer.deployIfNeeded()
        let snapshot = await client.snapshot()

        XCTAssertEqual(snapshot.uploadedLocalFileName, "detours-server-x86_64-darwin")
    }

    func testRefusesDarwinArm64ForThisRelease() async throws {
        let directory = try makeBundledBinaryDirectory()
        defer { cleanupTempDirectory(directory) }
        let client = FakeServerDeploymentClient(
            architecture: RemoteArchitecture(system: "Darwin", machine: "arm64"),
            binaryInfo: nil,
            remoteHash: nil
        )
        let deployer = ServerDeployer(client: client, bundledBinaryDirectoryURL: directory)

        do {
            _ = try await deployer.deployIfNeeded()
            XCTFail("Expected unsupported architecture")
        } catch let error as UnsupportedArchitectureError {
            let snapshot = await client.snapshot()

            XCTAssertEqual(error, UnsupportedArchitectureError(system: "Darwin", machine: "arm64"))
            XCTAssertTrue(error.localizedDescription.contains("x86_64 macOS"))
            XCTAssertFalse(snapshot.didUpload)
        }
    }

    func testRefusesWrongOwner() async throws {
        let bundle = try makeBundledBinary()
        defer { cleanupTempDirectory(bundle.deletingLastPathComponent()) }

        let client = FakeServerDeploymentClient(
            binaryInfo: RemoteBinaryInfo(owner: "root", mode: 0o700, isRegularFile: true),
            remoteHash: "old-hash"
        )
        let deployer = ServerDeployer(client: client, bundledBinaryURL: bundle)

        do {
            _ = try await deployer.deployIfNeeded()
            XCTFail("Expected wrong owner refusal")
        } catch let error as ServerDeployerError {
            let snapshot = await client.snapshot()

            XCTAssertEqual(
                error,
                .insecureInstalledBinary(.wrongOwner(expected: "marco", actual: "root"))
            )
            XCTAssertFalse(snapshot.didUpload)
        }
    }

    func testRefusesGroupOrWorldWritable() async throws {
        let bundle = try makeBundledBinary()
        defer { cleanupTempDirectory(bundle.deletingLastPathComponent()) }

        let client = FakeServerDeploymentClient(
            binaryInfo: RemoteBinaryInfo(owner: "marco", mode: 0o722, isRegularFile: true),
            remoteHash: "old-hash"
        )
        let deployer = ServerDeployer(client: client, bundledBinaryURL: bundle)

        do {
            _ = try await deployer.deployIfNeeded()
            XCTFail("Expected writable permission refusal")
        } catch let error as ServerDeployerError {
            let snapshot = await client.snapshot()

            XCTAssertEqual(error, .insecureInstalledBinary(.groupOrWorldWritable(mode: 0o722)))
            XCTAssertFalse(snapshot.didUpload)
        }
    }

    private func makeBundledBinary(content: String = "detours-server") throws -> URL {
        let temp = try createTempDirectory()
        return try createTestFile(in: temp, name: "detours-server", content: content)
    }

    private func makeBundledBinaryDirectory() throws -> URL {
        let temp = try createTempDirectory()
        _ = try createTestFile(in: temp, name: "detours-server-x86_64-linux", content: "linux")
        _ = try createTestFile(in: temp, name: "detours-server-x86_64-darwin", content: "darwin")
        return temp
    }
}

private actor FakeServerDeploymentClient: ServerDeploymentClient {
    var architecture: RemoteArchitecture
    var username: String
    var binaryInfo: RemoteBinaryInfo?
    var remoteHash: String?
    var partialExists = false
    var didUpload = false
    var didFinalize = false
    var uploadedLocalFileName: String?
    var calls: [String] = []

    struct Snapshot {
        let remoteHash: String?
        let partialExists: Bool
        let didUpload: Bool
        let didFinalize: Bool
        let uploadedLocalFileName: String?
        let calls: [String]
    }

    init(
        architecture: RemoteArchitecture = RemoteArchitecture(system: "Linux", machine: "x86_64"),
        username: String = "marco",
        binaryInfo: RemoteBinaryInfo?,
        remoteHash: String?
    ) {
        self.architecture = architecture
        self.username = username
        self.binaryInfo = binaryInfo
        self.remoteHash = remoteHash
    }

    func architecture() async throws -> RemoteArchitecture {
        calls.append("architecture")
        return architecture
    }

    func currentUsername() async throws -> String {
        calls.append("currentUsername")
        return username
    }

    func installedBinaryInfo(at path: String) async throws -> RemoteBinaryInfo? {
        calls.append("info:\(path)")
        return binaryInfo
    }

    func installedBinaryHash(at path: String) async throws -> String? {
        calls.append("hash:\(path)")
        return remoteHash
    }

    func prepareInstallDirectory(_ path: String) async throws {
        calls.append("prepare:\(path)")
    }

    func removePartialBinary(at path: String) async throws {
        calls.append("remove:\(path)")
        partialExists = false
    }

    func uploadBinary(localFile: URL, remotePath: String) async throws {
        calls.append("upload:\(remotePath)")
        remoteHash = try ServerDeployer.sha256Hex(of: localFile)
        partialExists = true
        didUpload = true
        uploadedLocalFileName = localFile.lastPathComponent
    }

    func finalizeBinary(tempPath: String, finalPath: String) async throws {
        calls.append("finalize:\(tempPath)->\(finalPath)")
        partialExists = false
        binaryInfo = .valid
        didFinalize = true
    }

    func snapshot() -> Snapshot {
        Snapshot(
            remoteHash: remoteHash,
            partialExists: partialExists,
            didUpload: didUpload,
            didFinalize: didFinalize,
            uploadedLocalFileName: uploadedLocalFileName,
            calls: calls
        )
    }
}

private extension RemoteBinaryInfo {
    static let valid = RemoteBinaryInfo(owner: "marco", mode: 0o700, isRegularFile: true)
}

extension ServerDeployerTests {
    func testPlacesPDFReaderAndTables() async throws {
        let bundle = try makeBundledBinaryDirectory()
        defer { cleanupTempDirectory(bundle) }
        let tools = ["pdftotext", "poppler-data.zip"]
        for tool in tools { _ = try createTestFile(in: bundle, name: tool, content: tool) }
        let host = SearchToolHost()
        let deployer = ServerDeployer(client: host, bundledBinaryDirectoryURL: bundle)
        _ = try await deployer.deployIfNeeded()
        let first = await host.uploads
        XCTAssertEqual(Set(first), Set(tools + ["detours-server-x86_64-linux"]))
        _ = try await deployer.deployIfNeeded()
        let second = await host.uploads
        XCTAssertEqual(first, second)
        try Data("changed".utf8).write(to: bundle.appendingPathComponent("pdftotext"))
        _ = try await deployer.deployIfNeeded()
        let changed = await host.uploads
        XCTAssertEqual(changed, first + ["pdftotext"])
        await host.refuse("pdftotext")
        try Data("retry".utf8).write(to: bundle.appendingPathComponent("poppler-data.zip"))
        let connected = try await deployer.deployIfNeeded()
        XCTAssertFalse(connected.deployed)
        let last = await host.uploads
        XCTAssertEqual(last, changed + ["poppler-data.zip"])
    }
}

private actor SearchToolHost: ServerDeploymentClient {
    var hashes = [String: String]()
    var uploads = [String]()
    var unsafeName: String?

    func refuse(_ name: String) { unsafeName = name }
    func architecture() -> RemoteArchitecture { .init(system: "Linux", machine: "x86_64") }
    func currentUsername() -> String { "marco" }
    func installedBinaryInfo(at path: String) -> RemoteBinaryInfo? {
        guard hashes[path] != nil else { return nil }
        if let unsafeName, path.hasSuffix(unsafeName) { return .init(owner: "marco", mode: 0o777, isRegularFile: true) }
        return .valid
    }
    func installedBinaryHash(at path: String) -> String? { hashes[path] }
    func prepareInstallDirectory(_ path: String) {}
    func removePartialBinary(at path: String) { hashes[path] = nil }
    func uploadBinary(localFile: URL, remotePath: String) throws {
        uploads.append(localFile.lastPathComponent)
        if unsafeName != nil { throw CocoaError(.fileWriteNoPermission) }
        hashes[remotePath] = try ServerDeployer.sha256Hex(of: localFile)
    }
    func finalizeBinary(tempPath: String, finalPath: String) { hashes[finalPath] = hashes.removeValue(forKey: tempPath) }
}
