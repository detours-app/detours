import DetoursProcess
import XCTest
@testable import Detours

final class ContentSearchSessionTests: XCTestCase {
    @MainActor
    func testSkippedFilesCountEachReasonOnce() {
        let session = ContentSearchSession(root: .local(ContentExamples.folder), host: nil, provider: LocalFileProvider.shared, hidden: false)
        session.phrase = "sample"
        session.begin()
        session.receive((1...11).map { .init(location: nil, event: .init(reason: .unreadable, searched: $0)) })
        XCTAssertEqual(session.skipSummary, "Skipped 11 files (unreadable)")
        session.receive([.init(location: nil, event: .init(reason: .tooLarge, searched: 12))])
        XCTAssertEqual(session.skipSummary, "Skipped 12 files (1 too large, 11 unreadable)")
    }

    @MainActor
    func testRapidEditsCancelAndIgnoreLateRows() async throws {
        let root = Location.local(ContentExamples.folder)
        let session = ContentSearchSession(root: root, host: nil, provider: LocalFileProvider.shared, hidden: false)
        var queries: [String] = []
        var streams: [FolderSearchStream.Continuation] = []
        session.stream = { _, request in
            queries.append(request.query)
            let pair = FolderSearchStream.makeStream()
            streams.append(pair.continuation)
            return pair.stream
        }
        for phrase in ["f", "fi", "fil", "file"] { session.phrase = phrase }
        for _ in 0..<200 where streams.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(queries, ["file"])
        let first = try XCTUnwrap(streams.first)
        let data = Data(#"{"path":"L2E=","count":1,"position":"line 1","snippet":"file","start":0,"length":4}"#.utf8)
        let match = try JSONDecoder().decode(ContentMatch.self, from: data)
        let event = FolderSearchEvent(location: root.appendingPathComponent("one"), event: .init(match: match, searched: 1))
        first.yield([event])
        for _ in 0..<100 where session.rows.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        session.arrow(1)
        XCTAssertTrue(session.resultsActive)
        XCTAssertEqual(session.selection, 0)
        session.arrow(-1)
        XCTAssertFalse(session.resultsActive)
        session.phrase = "files"
        session.search()
        for _ in 0..<100 where streams.count < 2 { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(queries, ["file", "files"])
        guard case .terminated = first.yield([event]) else { return XCTFail("Previous search still active") }
        XCTAssertEqual(session.rows.count, 1)
        session.phrase = "files edited"
        session.search()
        for _ in 0..<100 where streams.count < 3 { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(session.rows.count, 1)
        streams.last?.yield([.init(location: nil, event: .init(searched: 1))])
        for _ in 0..<100 where !session.rows.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(session.rows.isEmpty)
        session.phrase = "interrupted"
        session.search()
        session.stop()
        XCTAssertEqual(session.action, .search)
        session.phrase = ""
        XCTAssertFalse(session.running)
        XCTAssertNil(session.lastQuery)
    }

    @MainActor
    func testReturnActionAndRestoredSession() throws {
        let root = Location.local(ContentExamples.folder)
        let session = ContentSearchSession(root: root, host: nil, provider: LocalFileProvider.shared, hidden: false)
        XCTAssertNil(session.action)
        session.phrase = "notice"
        XCTAssertEqual(session.action, .search)
        session.begin()
        XCTAssertNil(session.action)
        session.finish()
        XCTAssertEqual(session.action, .search)
        let data = Data(#"{"path":"L2E=","count":2,"position":"line 1","snippet":"notice","start":0,"length":6}"#.utf8)
        let match = try JSONDecoder().decode(ContentMatch.self, from: data)
        func event(_ name: String) -> FolderSearchEvent {
            .init(location: root.appendingPathComponent(name), event: .init(match: match, searched: 3))
        }
        session.begin()
        session.receive([event("one"), event("two")])
        XCTAssertEqual(session.action, .open)
        XCTAssertEqual(session.selected?.id.lastPathComponent, "one")
        session.move(1)
        session.receive([event("three")])
        XCTAssertEqual(session.selected?.id.lastPathComponent, "two")
        session.stop()
        session.restore(hidden: false, connected: true)
        XCTAssertEqual(session.status, "Search stopped early. Press Command-R to search again.")
        XCTAssertEqual(session.action, .open)
        session.phrase = "period"
        XCTAssertEqual(session.action, .search)
        session.begin()
        session.receive([event("one"), event("two")])
        session.move(1)
        session.receive([.init(location: nil, event: .init(reason: .tooLarge, searched: 5)),
                         .init(location: nil, event: .init(searched: 6, limited: true))])
        session.finish()
        session.restore(hidden: false, connected: true)
        XCTAssertTrue(session.status.hasPrefix("Showing the first"))
        XCTAssertEqual(session.skipSummary, "Skipped 1 file (too large)")
        XCTAssertEqual(session.selected?.id.lastPathComponent, "two")
        session.restore(hidden: true, connected: true)
        XCTAssertTrue(session.rows.isEmpty)
        XCTAssertEqual(session.phrase, "period")
        XCTAssertEqual(session.action, .search)

        let host = RemoteHost(displayName: "vm", sshTarget: "vm", kind: .windows)
        let drives = Location.remote(hostID: host.id, path: "/")
        let folder = drives.appendingPathComponent("C:")
        let remote = ContentSearchSession(root: folder, host: host, provider: LocalFileProvider.shared, hidden: false)
        remote.setConnected(false)
        XCTAssertEqual(remote.status, "Not connected")
        remote.setConnected(true)
        remote.phrase = "notice"
        remote.begin()
        remote.receive([.init(location: folder.appendingPathComponent("file"), event: .init(match: match, searched: 1))])
        XCTAssertEqual(remote.action, .open)
        remote.setConnected(false)
        XCTAssertFalse(remote.running)
        XCTAssertEqual(remote.rows.count, 1)
        XCTAssertEqual(remote.action, .reconnect)
        XCTAssertEqual(remote.status, "Connection lost. Reconnect to finish searching.")
        remote.setConnected(true)
        XCTAssertEqual(remote.action, .open)
        remote.begin()
        remote.receive([.init(location: folder.appendingPathComponent("file"), event: .init(match: match, searched: 1))])
        remote.finish()
        remote.setConnected(false)
        XCTAssertEqual(remote.status, "Connection lost. Reconnect to search again.")
        XCTAssertEqual(remote.rows.count, 1)
        XCTAssertEqual(remote.action, .reconnect)
        remote.setConnected(true)
        remote.begin()
        remote.finish()
        remote.setConnected(false)
        XCTAssertEqual(remote.status, "Connection lost. Reconnect to search again.")
        XCTAssertFalse(ContentSearchSession.enabled(root: drives, shared: false, windows: true))
        XCTAssertFalse(ContentSearchSession.enabled(root: root, shared: true, windows: false))
        XCTAssertTrue(ContentSearchSession.enabled(root: folder, shared: false, windows: true))
    }
}
