import XCTest
@testable import Detours

@MainActor
final class QuickNavHistoryTests: XCTestCase {
    func testHistoryKeepsTwentyDeduplicatedQueriesPerContext() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let storage = directory.appendingPathComponent("quick-nav-history.json")
        let store = QuickNavHistoryStore(storageURL: storage)
        var host = RemoteHost(displayName: "First host", sshTarget: "one")
        let otherHost = RemoteHost(displayName: "Second host", sshTarget: "two")
        for index in 0..<25 {
            store.record("  local \(index) \n", in: .local)
            store.record("host \(index)", in: .remote(host.id))
            store.record("other \(index)", in: .remote(otherHost.id))
        }
        XCTAssertEqual(store.queries(in: .local), (5..<25).reversed().map { "local \($0)" })
        XCTAssertEqual(store.queries(in: .remote(host.id)), (5..<25).reversed().map { "host \($0)" })
        XCTAssertEqual(store.queries(in: .remote(otherHost.id)), (5..<25).reversed().map { "other \($0)" })
        store.record("Café", in: .local)
        store.record("CAFE\u{301}", in: .local)
        store.record("\n \t", in: .local)
        XCTAssertEqual(store.queries(in: .local).count, 20)
        XCTAssertEqual(store.queries(in: .local).first, "CAFE\u{301}")
        XCTAssertFalse(store.queries(in: .local).contains("Café"))

        host.displayName = "Renamed host"
        XCTAssertEqual(store.queries(in: .remote(host.id)).first, "host 24")
        let restored = QuickNavHistoryStore(storageURL: storage)
        XCTAssertEqual(restored.queries(in: .local), store.queries(in: .local))
        XCTAssertEqual(restored.queries(in: .remote(host.id)), store.queries(in: .remote(host.id)))
        XCTAssertEqual(restored.queries(in: .remote(otherHost.id)), store.queries(in: .remote(otherHost.id)))
        restored.pruneUnknownRemoteHosts(knownHostIDs: [host.id])
        let pruned = QuickNavHistoryStore(storageURL: storage)
        XCTAssertTrue(pruned.queries(in: .remote(otherHost.id)).isEmpty)
        XCTAssertEqual(pruned.queries(in: .remote(host.id)).count, 20)
        XCTAssertEqual(pruned.queries(in: .local), restored.queries(in: .local))

        let unreadable = Data("not valid JSON".utf8)
        try unreadable.write(to: storage)
        let recovered = QuickNavHistoryStore(storageURL: storage)
        XCTAssertTrue(recovered.queries(in: .local).isEmpty)
        let backups = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        XCTAssertEqual(backups.count, 1)
        let backup = try XCTUnwrap(backups.first)
        XCTAssertTrue(backup.lastPathComponent.hasPrefix("quick-nav-history.json.unreadable-"))
        XCTAssertEqual(try Data(contentsOf: backup), unreadable)
        recovered.record("new search", in: .local)
        XCTAssertEqual(try Data(contentsOf: backup), unreadable)
        XCTAssertEqual(QuickNavHistoryStore(storageURL: storage).queries(in: .local), ["new search"])
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil).count, 2)
    }
}
