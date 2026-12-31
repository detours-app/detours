import AppKit
import PDFKit
import WebKit
import XCTest
@testable import Detours

@MainActor
final class PreviewFindTests: XCTestCase {
    func testPDFScrollIncludesContextWithinPage() {
        let page = CGRect(x: 0, y: 0, width: 600, height: 800)
        let match = CGRect(x: 72, y: 500, width: 64, height: 12)
        let context = PreviewMatches.pdfContext(for: match, page: page)
        XCTAssertTrue(context.contains(match))
        XCTAssertGreaterThanOrEqual(context.maxY - match.maxY, 3 * match.height)
        let top = match.offsetBy(dx: 0, dy: 285)
        XCTAssertEqual(PreviewMatches.pdfContext(for: top, page: page).maxY, page.maxY)
    }

    func testScanHasNoText() throws {
        let pdf = PDFView()
        let document = PDFDocument()
        document.insert(PDFPage(), at: 0)
        pdf.document = document
        let find = PreviewFind()
        find.display(web: nil, pdf: pdf)
        find.show("sample", focus: false)
        XCTAssertEqual(find.status, "No text to search")
    }

    func testOrderAndWrapping() {
        XCTAssertEqual(PreviewMatches.ranges(in: "cafe\u{301}", phrase: "Café", document: false), [NSRange(location: 0, length: 5)])
        XCTAssertEqual(PreviewMatches.ranges(in: "a\n  b", phrase: "a b", document: true), [NSRange(location: 0, length: 5)])
        let text = "Café . café . CAFE"
        XCTAssertEqual(PreviewMatches.ranges(in: text, phrase: "café", document: false).map(\.location), [0, 7])
        XCTAssertEqual(PreviewMatches.ranges(in: text, phrase: ".", document: false).map(\.location), [5, 12])
        XCTAssertEqual(PreviewMatches.index(0, step: -1, count: 3), 2)
        XCTAssertEqual(PreviewMatches.index(2, step: 1, count: 3), 0)
        XCTAssertTrue(PreviewMatches.ranges(in: "", phrase: "scan", document: true).isEmpty)
    }

    func testDocumentsAndSourceViews() async throws {
        let folder = try createTempDirectory()
        defer { cleanupTempDirectory(folder) }
        let assets = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("resources/PreviewAssets")
        let generator = DetoursPreviewGenerator(cacheRoot: folder.appendingPathComponent("cache"), assetRoot: assets)
        let theme = ThemeManager.shared.currentTheme
        let controller = DetoursPreviewWindowController(theme: theme, frameAutosaveName: "")
        defer { controller.close(notifyingDelegate: false) }
        let samples = [
            ("sample.txt", "notice period\n" + String(repeating: "text\n", count: 5000) + "Notice Period"),
            ("sample.swift", "// Notice period\n// notice period"),
            ("sample.md", "# Notice period\n\nnotice period"),
            ("sample.html", "<p>Notice period</p><p>notice period</p>"),
            ("sample.csv", "Name,Value\na,notice period\nb,Notice period"),
            ("note.docx", ""), ("kündung.pdf", "")
        ]
        for (name, body) in samples {
            let source = body.isEmpty ? ContentExamples.folder.appendingPathComponent("files/" + name) : folder.appendingPathComponent(name)
            if !body.isEmpty { try body.write(to: source, atomically: true, encoding: .utf8) }
            let url = try await generator.previewURL(for: .init(sourceURL: source, displayName: name, theme: theme, fontSize: 13, context: .local))
            controller.find.hide()
            controller.find.display(web: nil, pdf: nil)
            controller.present(previewURL: url, title: name, theme: theme)
            controller.find.show("notice period", focus: false)
            try await check(controller.find, expected: body.isEmpty ? 1 : 2, name: name)
            if ["html", "md"].contains(source.pathExtension) {
                let web = controller.visiblePreviewWebViewForTesting
                controller.find.hide()
                _ = try await web.evaluateJavaScript("document.querySelector('input[id$=\"-source\"]').click(); true")
                controller.find.show("notice period", focus: false)
                try await check(controller.find, expected: 2, name: name + " source")
            }
        }
    }

    private func check(_ find: PreviewFind, expected: Int, name: String) async throws {
        for _ in 0..<150 where find.count != expected { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(find.count, expected, name)
        XCTAssertEqual(find.current, 0, name)
        find.previous()
        XCTAssertEqual(find.current, expected - 1, name)
        find.next()
        XCTAssertEqual(find.current, 0, name)
    }
}
