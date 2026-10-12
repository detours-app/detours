import Foundation
import XCTest
import DetoursProcess

final class QuickNavMatchingTests: XCTestCase {
    func testMatchTiersAndPathUnderlineRanges() throws {
        func check(_ query: String, _ name: String, _ path: String, _ tier: QuickNavMatcher.Tier, _ marked: [String]) throws {
            let match = try XCTUnwrap(QuickNavMatcher.match(query: query, filename: name, path: path))
            XCTAssertEqual(match.tier, tier)
            XCTAssertEqual(match.pathRanges.map { (path as NSString).substring(with: $0) }, marked)
        }

        try check("report", "Report", "/reports/Report", .exactName, ["report", "Report"])
        try check("rep", "Report.txt", "/tmp/Report.txt", .namePrefix, ["Rep"])
        try check("annual txt", "annual-report.txt", "/tmp/annual-report.txt", .nameTokens, ["annual", "txt"])
        try check("work report", "report.txt", "/work/report.txt", .pathTokens, ["work", "report"])
        try check("rpt", "Report.txt", "/tmp/Report.txt", .shortenedName, ["R", "p", "t"])
        try check("repo repo", "repo-repo.txt", "/repo/repo-repo.txt", .nameTokens, ["repo", "repo", "repo"])
        try check("cafe", "Café.txt", "/tmp/Café.txt", .namePrefix, ["Café"])
        try check("cafe", "Cafe\u{301}.txt", "/tmp/Cafe\u{301}.txt", .namePrefix, ["Cafe\u{301}"])
        try check("👩🏽‍💻", "a👩🏽‍💻b.txt", "/tmp/a👩🏽‍💻b.txt", .nameTokens, ["👩🏽‍💻"])
        try check("[x]*?", "[x]*?.txt", "/tmp/[x]*?.txt", .namePrefix, ["[x]*?"])
        try check("strasse", "Straße", "/tmp/Straße", .exactName, ["Straße"])
        try check(" abc \n", "ABC", "/tmp/ABC", .exactName, ["ABC"])
        XCTAssertNil(QuickNavMatcher.match(query: "host", filename: "report", path: "/tmp/report"))
        XCTAssertNil(QuickNavMatcher.match(query: " ", filename: "report", path: "/tmp/report"))
        XCTAssertNil(QuickNavMatcher.match(query: "zz yy", filename: "zebra", path: "/tmp/zebra"))
        XCTAssertEqual(QuickNavMatcher.tokens(in: "Café REPORT"), ["cafe", "report"])
    }
}
