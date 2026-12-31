import XCTest
@testable import Detours

@MainActor
final class QuickNavSearchStateTests: XCTestCase {
    func testPanelPositionInShortAndTallWindows() {
        let panel = NSSize(width: 600, height: 579)
        let screen = NSRect(x: 0, y: 0, width: 1920, height: 1056)
        func origin(_ height: CGFloat, y: CGFloat = 100) -> NSPoint {
            let window = NSRect(x: 320, y: y, width: 1280, height: height)
            return FloatingSearchPanel.origin(for: panel, in: window, visibleFrame: screen)
        }
        XCTAssertEqual(origin(680), NSPoint(x: 660, y: 189))
        XCTAssertEqual(origin(900), NSPoint(x: 660, y: 350.5))
        XCTAssertEqual(origin(680, y: 420).y + panel.height, screen.maxY)
    }

    func testContentSearchRowSelection() {
        let session = QuickNavSessionState(context: .local, history: QuickNavHistoryStore(storageURL: nil))
        session.editQuery("needle")
        XCTAssertFalse(session.showsContent)
        session.contentFolder = "Projects"
        XCTAssertTrue(session.showsContent)
        let row = QuickNavResult.local(url: URL(fileURLWithPath: "/sample"), score: 1, isDirectory: true)
        session.updateRows([row], generation: session.generation)
        session.moveSelection(by: 1)
        XCTAssertTrue(session.contentSelected)
        XCTAssertNil(session.selectedResult)
        session.enterHistory(fieldSelection: NSRange(location: 0, length: 0))
        XCTAssertFalse(session.showsContent)
        session.cancelHistory()
        XCTAssertTrue(session.contentSelected)
        session.moveSelection(by: -1)
        XCTAssertEqual(session.selectedResult, row)
        session.editQuery("  ")
        XCTAssertFalse(session.showsContent)
        session.editQuery("phrase")
        XCTAssertFalse(session.contentSelected)
        session.searchFinished()
        XCTAssertTrue(session.contentSelected)
        session.updateRows([row], generation: session.generation)
        XCTAssertTrue(session.contentSelected)
        XCTAssertNil(session.selectedLocation)
        session.moveSelection(by: -1)
        XCTAssertEqual(session.selectedResult, row)
    }

    func testStreamedBatchesPreserveOrderAndSelectedLocation() {
        func row(_ name: String, score: Double = 0) -> QuickNavResult {
            .local(url: URL(fileURLWithPath: "/sample/\(name)", isDirectory: true), score: score, isDirectory: true)
        }
        let session = QuickNavSessionState(context: .local, history: QuickNavHistoryStore(storageURL: nil))
        session.editQuery("rep")
        let generation = session.generation
        let first = row("report-one")
        let second = row("report-two")
        let exact = row("rep")
        session.updateRows([second, first, first], generation: generation)
        XCTAssertEqual(session.rows, [second, first])
        session.updateRows([exact, second, first], generation: generation)
        XCTAssertEqual(session.rows, [exact, second, first])
        XCTAssertEqual(session.selectedLocation, exact.location)
        session.moveSelection(by: 1)
        XCTAssertEqual(session.selectedLocation, second.location)
        let stronger = row("rep", score: 100)
        let late = row("rep-late", score: 500)
        session.updateRows([late, first, second, stronger, first], generation: generation)
        XCTAssertEqual(session.rows, [stronger, second, first, late])
        XCTAssertEqual(session.selectedLocation, second.location)
        session.updateRows([stronger, first, late], generation: generation)
        XCTAssertNil(session.selectedLocation)
        XCTAssertNil(session.selectedResult)

        session.editQuery("cap")
        let original = (0..<50).map { row(String(format: "cap-%02d", $0)) }
        session.updateRows(original, generation: session.generation)
        session.select(original[49].location)
        let arrivals = (50..<80).map { row("cap-\($0)", score: 100) }
        session.updateRows(arrivals + original, generation: session.generation)
        XCTAssertEqual(session.rows, original)
        XCTAssertEqual(session.selectedLocation, original[49].location)
        session.updateRows([first], generation: generation)
        XCTAssertEqual(session.rows, original)
        session.moveSelection(by: 1)
        XCTAssertEqual(session.selectedLocation, original[49].location)
        XCTAssertEqual(session.query, "cap")
        session.editQuery("new")
        session.updateRows(original, generation: session.generation - 1)
        XCTAssertTrue(session.rows.isEmpty)
        XCTAssertNil(session.selectedResult)
        let supplied = row("source-supplied-name")
        session.updateRows([supplied], generation: session.generation)
        XCTAssertEqual(session.rows, [supplied], "The panel must not filter or rank the search engine's results")
    }
}
