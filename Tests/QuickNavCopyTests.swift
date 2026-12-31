import AppKit
import XCTest
@testable import Detours

@MainActor
final class QuickNavCopyTests: XCTestCase {
    func testCommandCopyPreservesSelectedTextCopy() {
        let history = QuickNavHistoryStore(storageURL: nil)
        let session = QuickNavSessionState(context: .local, history: history)
        session.editQuery("report")
        session.updateRows([.local(url: URL(fileURLWithPath: "/sample/report"), score: 0, isDirectory: false)],
            generation: session.generation)
        var writes: [String] = []
        func copy(_ modifiers: NSEvent.ModifierFlags = .command, selection: NSRange = .init(location: 2, length: 0),
                  composing: Bool = false, succeeds: Bool = true) -> Bool {
            session.copySelectedPath(modifiers: modifiers, fieldSelection: selection, isComposing: composing) {
                writes.append($0)
                return succeeds
            }
        }
        XCTAssertFalse(copy(selection: .init(location: 0, length: 2)))
        XCTAssertFalse(copy(composing: true))
        XCTAssertFalse(copy([.command, .shift]))
        XCTAssertFalse(copy([.command, .option]))
        XCTAssertFalse(copy(.control))
        XCTAssertTrue(writes.isEmpty)
        XCTAssertTrue(copy())
        XCTAssertEqual(writes, ["/sample/report"])
        XCTAssertEqual(session.statusMessage, "Path copied")
        XCTAssertEqual(session.query, "report")
        XCTAssertTrue(history.queries(in: .local).isEmpty)
        XCTAssertTrue(copy(succeeds: false))
        XCTAssertEqual(session.statusMessage, "Couldn’t copy the path to “report”. Select it and try again.")
        session.select(session.rows[0].location)
        XCTAssertNil(session.statusMessage)
        session.enterHistory(fieldSelection: .init(location: 2, length: 0))
        XCTAssertFalse(copy())
        session.cancelHistory()
        session.editQuery("absent")
        XCTAssertFalse(copy())
        XCTAssertNil(session.statusMessage)
        XCTAssertEqual(writes.count, 2)
    }

    func testCopiedPathIsAbsoluteAndUnquoted() {
        let session = QuickNavSessionState(context: .local, history: QuickNavHistoryStore(storageURL: nil))
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("a folder/it's a report.txt")
        let local = QuickNavResult.local(url: url, score: 0, isDirectory: false)
        XCTAssertTrue(local.subtitle.hasPrefix("~/"))
        let host = RemoteHost(displayName: "Some host", sshTarget: "sample")
        let rows = [local] + ["/home/user/a folder/it's a report.txt", "/C:/Users/some user/report.txt"].map {
            QuickNavResult.remote(location: .remote(hostID: host.id, path: $0), host: host,
                isConnected: true, score: 0, isDirectory: false)
        }
        session.updateRows(rows, generation: session.generation)
        for row in rows {
            session.select(row.location)
            var copied: String?
            XCTAssertTrue(session.copySelectedPath(modifiers: .command, fieldSelection: .init(location: 0, length: 0),
                isComposing: false) { copied = $0; return true })
            XCTAssertEqual(copied, row.location.path)
            XCTAssertFalse(copied?.hasPrefix("~") == true)
            XCTAssertFalse(copied?.hasPrefix("'") == true)
            XCTAssertFalse(copied?.contains(host.displayName) == true)
        }
    }
}
