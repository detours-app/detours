import XCTest
@testable import Detours

final class NonUTF8FilenameTests: XCTestCase {
    func testMissingGitReplyIsNotACleanRepository() async throws {
        let host = UUID()
        let provider = RemoteFileProvider(
            hostID: host, rpcClient: NonUTF8RPCClient(responses: [[]]),
            transferChannel: RemoteTransferChannel(sshTarget: "devtest")
        )
        do {
            _ = try await provider.gitStatus(for: .remote(hostID: host, path: "/tmp"))
            XCTFail("Missing status was treated as a clean repository")
        } catch {
            XCTAssertTrue(error.localizedDescription.contains("Git status"))
        }
    }

    func testPreviewKeepsServerDate() async throws {
        let hostID = UUID()
        let date = Date(timeIntervalSince1970: 1600000000)
        let entry = RemoteFileEntry(
            path: RemotePath("/tmp/file"), name: Data("file".utf8), isDirectory: false,
            fileSize: 1, contentModificationDate: date
        )
        let provider = RemoteFileProvider(
            hostID: hostID,
            rpcClient: NonUTF8RPCClient(responses: [[RemoteFileProvider.encodeFileEntries([entry])], [Data([42])]]),
            transferChannel: RemoteTransferChannel(sshTarget: "devtest")
        )
        let file = try await provider.openForQuickLook(.remote(hostID: hostID, path: "/tmp/file"))
        defer { try? FileManager.default.removeItem(at: file) }
        let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
        XCTAssertEqual(attributes[.modificationDate] as? Date, date)
    }

    func testRenderUsesReplacementGlyph() async throws {
        let hostID = UUID()
        let rawName = Data([0x66, 0xff, 0x2e, 0x74, 0x78, 0x74])
        let rawPath = Data([0x2f, 0x74, 0x6d, 0x70, 0x2f]) + rawName
        let payload = RemoteFileProvider.encodeFileEntries([
            RemoteFileEntry(
                path: RemotePath(bytes: rawPath),
                name: rawName,
                isDirectory: false,
                fileSize: 4
            ),
        ])
        let provider = RemoteFileProvider(
            hostID: hostID,
            rpcClient: NonUTF8RPCClient(responses: [[payload]]),
            transferChannel: RemoteTransferChannel(sshTarget: "devtest")
        )

        let entries = try await provider.list(.remote(hostID: hostID, path: "/tmp"), showHidden: true)

        XCTAssertEqual(entries.first?.name, "f\u{fffd}.txt")
    }

    func testOperationsActOnRawBytes() async throws {
        let hostID = UUID()
        let rawName = Data([0x66, 0xff, 0x2e, 0x74, 0x78, 0x74])
        let rawPath = Data([0x2f, 0x74, 0x6d, 0x70, 0x2f]) + rawName
        let listPayload = RemoteFileProvider.encodeFileEntries([
            RemoteFileEntry(
                path: RemotePath(bytes: rawPath),
                name: rawName,
                isDirectory: false,
                fileSize: 4
            ),
        ])
        let renamePayload = RemoteFileProvider.encodePathList([RemotePath("/tmp/renamed.txt")])
        let client = NonUTF8RPCClient(responses: [[listPayload], [renamePayload]])
        let provider = RemoteFileProvider(
            hostID: hostID,
            rpcClient: client,
            transferChannel: RemoteTransferChannel(sshTarget: "devtest")
        )

        let entries = try await provider.list(.remote(hostID: hostID, path: "/tmp"), showHidden: true)
        _ = try await provider.rename(try XCTUnwrap(entries.first?.location), to: "renamed.txt")

        let messages = await client.sentMessages()
        XCTAssertEqual(
            messages,
            [
                .list(path: RemotePath("/tmp"), showHidden: true),
                .rename(item: RemotePath(bytes: rawPath), newName: Data("renamed.txt".utf8)),
            ]
        )
    }
}

private actor NonUTF8RPCClient: RemoteRPCClient {
    private var responses: [[Data]]
    private(set) var messages: [RPCMessage] = []

    init(responses: [[Data]]) {
        self.responses = responses
    }

    func send(_ message: RPCMessage) async throws -> [Data] {
        messages.append(message)
        guard !responses.isEmpty else { return [] }
        return responses.removeFirst()
    }

    func sentMessages() -> [RPCMessage] {
        messages
    }
}
