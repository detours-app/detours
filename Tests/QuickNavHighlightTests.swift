import Foundation
import XCTest
@testable import Detours

final class QuickNavHighlightTests: XCTestCase {
    func testPathUnderlineRangesPreserveOriginalCharacters() {
        func check(_ query: String, _ name: String, _ path: String, _ marked: [String]) {
            let ranges = QuickNavPathHighlight.ranges(query: query, filename: name, path: path)
            XCTAssertEqual(ranges.map { (path as NSString).substring(with: $0) }, marked)
        }

        check("report", "Report", "/reports/Report", ["report", "Report"])
        check("rep", "Report.txt", "/tmp/Report.txt", ["Rep"])
        check("annual txt", "annual-report.txt", "/tmp/annual-report.txt", ["annual", "txt"])
        check("work report", "report.txt", "/work/report.txt", ["work", "report"])
        check("rpt", "Report.txt", "/tmp/Report.txt", ["R", "p", "t"])
        check("repo repo", "repo-repo.txt", "/repo/repo-repo.txt", ["repo", "repo", "repo"])
        check("cafe", "Café.txt", "/tmp/Café.txt", ["Café"])
        check("cafe", "Cafe\u{301}.txt", "/tmp/Cafe\u{301}.txt", ["Cafe\u{301}"])
        check("👩🏽‍💻", "a👩🏽‍💻b.txt", "/tmp/a👩🏽‍💻b.txt", ["👩🏽‍💻"])
        check("[x]*?", "[x]*?.txt", "/tmp/[x]*?.txt", ["[x]*?"])
        check("strasse", "Straße", "/tmp/Straße", ["Straße"])
        check(" abc \n", "ABC", "/tmp/ABC", ["ABC"])
        check("host", "report", "/tmp/report", [])
        check(" ", "report", "/tmp/report", [])
        check("zz yy", "zebra", "/tmp/zebra", [])
        XCTAssertEqual(QuickNavPathHighlight.tokens(in: "Café REPORT"), ["cafe", "report"])
    }
}
