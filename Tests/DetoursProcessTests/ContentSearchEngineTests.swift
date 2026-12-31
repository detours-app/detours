import XCTest
import DetoursProcess

final class ContentSearchEngineTests: XCTestCase {
    func testOfficeMatchCanArriveBeforePDFReaderIsReady() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("resources/fixtures/content-search/files")
        let gate = DispatchGroup()
        gate.enter()
        let deadline = ContinuousClock.now.advanced(by: .seconds(5))
        var matches = [String]()
        let request = ContentSearchRequest(root: Data(root.path.utf8), query: "notice period", includeHidden: false)
        try ContentSearchEngine.search(request, pdfReady: { gate.wait(timeout: .now()) == .success }, emit: { event in
            if let match = event.match {
                let name = ((String(data: match.path, encoding: .utf8) ?? "") as NSString).lastPathComponent
                matches.append(name)
                if name == "note.docx" { gate.leave() }
            }
            return ContinuousClock.now < deadline
        })
        let office = try XCTUnwrap(matches.firstIndex(of: "note.docx"))
        let pdf = try XCTUnwrap(matches.firstIndex(of: "kündung.pdf"))
        XCTAssertLessThan(office, pdf)
        XCTAssertEqual(matches.filter { $0 == "kündung.pdf" }.count, 1)
    }

    func testLinkedRoot() throws {
        let fm = FileManager.default
        let base = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let folder = base.appendingPathComponent("real")
        let alias = base.appendingPathComponent("current")
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: base) }
        try Data("needle".utf8).write(to: folder.appendingPathComponent("note"))
        try fm.createSymbolicLink(at: alias, withDestinationURL: folder)
        try fm.createSymbolicLink(at: folder.appendingPathComponent("nested"), withDestinationURL: folder)
        var matches = [Data]()
        try ContentSearchEngine.search(.init(root: Data(alias.path.utf8), query: "needle", includeHidden: false)) { event in
            if let match = event.match { matches.append(match.path) }
            return matches.count < 2
        }
        XCTAssertEqual(matches, [Data(alias.appendingPathComponent("note").path.utf8)])
    }

    func testWalkSkipsAndStops() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".app")
        try fm.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? fm.removeItem(at: root) }
        func write(_ name: String, _ text: String = "needle") throws {
            let url = root.appendingPathComponent(name)
            try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(text.utf8).write(to: url)
        }
        for name in [".git", "node_modules", "a.app", "b.framework", "c.bundle", "d.photoslibrary", "e.sparsebundle"] {
            try write(name + "/excluded")
        }
        try write(".hidden")
        try write("nested/open")
        try fm.createSymbolicLink(at: root.appendingPathComponent("link"), withDestinationURL: root.appendingPathComponent("nested/open"))
        try fm.createSymbolicLink(at: root.appendingPathComponent("cycle"), withDestinationURL: root)
        try write("locked/file")
        try write("denied")
        for name in ["locked", "denied"] {
            try fm.setAttributes([.posixPermissions: 0], ofItemAtPath: root.appendingPathComponent(name).path)
        }
        defer { try? fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.appendingPathComponent("locked").path) }
        func run(hidden: Bool = false) throws -> [ContentSearchEvent] {
            var events = [ContentSearchEvent]()
            try ContentSearchEngine.search(.init(root: Data(root.path.utf8), query: " NEEDLE ", includeHidden: hidden)) {
                events.append($0)
                return true
            }
            return events
        }
        let events = try run()
        XCTAssertEqual(events.filter { $0.match != nil }.count, 1)
        XCTAssertEqual(events.filter { $0.reason == .unreadable }.count, 2)
        XCTAssertEqual(try run(hidden: true).filter { $0.match != nil }.count, 2)
        try write("large/big", String(repeating: "z", count: 4 << 20) + "needle")
        var cancelled = [ContentSearchEvent]()
        try ContentSearchEngine.search(.init(root: Data(root.appendingPathComponent("large").path.utf8), query: "needle", includeHidden: false)) {
            cancelled.append($0)
            return false
        }
        XCTAssertEqual(cancelled, [.init(searched: 0)])
        for index in 0...1000 { try write("limit/\(index)") }
        let limited = try run()
        XCTAssertEqual(limited.filter { $0.match != nil }.count, 1000)
        XCTAssertEqual(limited.last?.limited, true)
        XCTAssertThrowsError(try ContentSearchEngine.search(.init(root: Data(root.appendingPathComponent("missing").path.utf8), query: "x", includeHidden: false)) { _ in true })
    }
}

extension ContentSearchEngineTests {
    func testFixtureFolderGivesExpectedMatches() throws {
        let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("resources/fixtures/content-search")
        let data = try Data(contentsOf: fixture.appendingPathComponent("expected.json"))
        let queries = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: [String: [Any]]])
        for (phrase, expected) in queries {
            var found = Set<String>()
            let root = Data(fixture.appendingPathComponent("files").path.utf8)
            try ContentSearchEngine.search(.init(root: root, query: phrase, includeHidden: false)) { event in
                XCTAssertNil(event.reason)
                guard let item = event.match else { return true }
                let file = (String(data: item.path, encoding: .utf8) ?? "") as NSString
                let name = file.lastPathComponent
                XCTAssertTrue(found.insert(name).inserted)
                XCTAssertEqual(item.count, expected[name]?.first as? Int, name)
                XCTAssertEqual(item.position, expected[name]?.last as? String, name)
                XCTAssertLessThanOrEqual(item.snippet.count, 200)
                XCTAssertFalse(item.snippet.first?.isWhitespace == true)
                let marked = (item.snippet as NSString).substring(with: NSRange(location: item.start, length: item.length))
                XCTAssertFalse(marked.isEmpty)
                XCTAssertTrue(phrase.lowercased().hasPrefix(marked.lowercased()))
                if phrase.count > 200 { XCTAssertTrue(item.snippet.hasSuffix("…")) }
                return true
            }
            XCTAssertEqual(found, Set(expected.keys))
        }
    }
}
