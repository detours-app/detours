import XCTest
@testable import Detours

@MainActor
final class RemoteHostTests: XCTestCase {
    override func tearDown() async throws {
        FrecencyStore.shared.clearAll()
        try await super.tearDown()
    }

    func testCacheDirSanitisation() {
        let host = RemoteHost(
            displayName: "prod; rm -rf /",
            sshTarget: "marco@dev && touch /tmp/nope"
        )
        let cacheName = host.cacheDirectoryName
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789-")

        XCTAssertTrue(cacheName.unicodeScalars.allSatisfy { allowed.contains($0) })
        XCTAssertFalse(cacheName.contains("prod"))
        XCTAssertFalse(cacheName.contains("marco"))
        XCTAssertFalse(cacheName.contains(";"))
        XCTAssertFalse(cacheName.contains("&"))
        XCTAssertFalse(cacheName.contains("/"))
    }

    func testCacheFileNameIsTheNameOnTheServer() {
        for name in ["Harbour three.txt", "Café & Co; März.pdf", ".env", "a -- b.txt", "back\\slash.txt", "colon: here.txt", "-n"] {
            XCTAssertEqual(RemoteHost.cacheFileName(remotePath: "/home/anna/" + name), name)
        }
        XCTAssertEqual(RemoteHost.cacheFileName(remotePath: "/C:/Users/anna/Annual report.docx"), "Annual report.docx")
    }

    func testCacheFileNameStaysInItsFolder() {
        for path in ["", "/", "/tmp/..", "/tmp/.", "/tmp/nul\0name"] {
            XCTAssertEqual(RemoteHost.cacheFileName(remotePath: path), "remote-file")
        }
        XCTAssertEqual(RemoteHost.cacheFileName(remotePath: "/tmp/../../evil; touch nope.txt"), "evil; touch nope.txt")
        XCTAssertFalse(RemoteHost.cacheFileName(remotePath: "/tmp/a/\u{0301}b.txt").utf8.contains(UInt8(ascii: "/")))
    }

    func testFrecencyAnchorsOnHostID() throws {
        let hostID = UUID()
        let remoteLocation = Location.remote(hostID: hostID, path: "/work/detours")
        let originalHost = RemoteHost(id: hostID, displayName: "Dev VM", sshTarget: "devtest")
        let renamedHost = RemoteHost(id: hostID, displayName: "Scratch VM", sshTarget: "devtest")

        FrecencyStore.shared.recordVisit(remoteLocation)

        var result = try XCTUnwrap(
            FrecencyStore.shared.frecencyLocationMatches(
                for: "Dev",
                remoteHosts: [originalHost],
                connectedHostIDs: [hostID]
            ).first
        )
        XCTAssertEqual(result.location, remoteLocation)
        XCTAssertEqual(result.hostLabel, "Dev VM")

        result = try XCTUnwrap(
            FrecencyStore.shared.frecencyLocationMatches(
                for: "Scratch",
                remoteHosts: [renamedHost],
                connectedHostIDs: [hostID]
            ).first
        )
        XCTAssertEqual(result.location, remoteLocation)
        XCTAssertEqual(result.hostLabel, "Scratch VM")
    }
}
