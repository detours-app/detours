import AppKit
import PDFKit
import XCTest
@testable import Detours

@MainActor
final class DetoursPDFPreviewTests: XCTestCase {
    func testPDFOpeningDoesNotStartWebViewers() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory)
        let preview = DetoursPreviewWindowController(theme: .dark, frameAutosaveName: UUID().uuidString)
        defer { preview.close(notifyingDelegate: false) }

        XCTAssertFalse(preview.hasPreparedWebViews)
        preview.present(previewURL: source, title: source.lastPathComponent, theme: .dark)

        XCTAssertTrue(preview.showsLoadedContent)
        XCTAssertFalse(preview.hasPreparedWebViews)
        preview.update(previewURL: source, title: source.lastPathComponent, theme: .light)
        XCTAssertFalse(preview.hasPreparedWebViews)
    }

    func testPDFReceivesKeyboardFocusWhenPresented() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory)
        let preview = DetoursPreviewWindowController(theme: .dark, frameAutosaveName: UUID().uuidString)
        defer { preview.close(notifyingDelegate: false) }

        preview.present(previewURL: source, title: source.lastPathComponent, theme: .dark)

        let focused = try XCTUnwrap(preview.window?.firstResponder as? PDFView)
        XCTAssertEqual(focused.document?.documentURL, source)
        let first = try XCTUnwrap(focused.document?.page(at: 0))
        XCTAssertGreaterThanOrEqual(focused.convert(focused.bounds, to: first).maxY, first.bounds(for: .cropBox).maxY)
    }

    func testUnseenPagesArePreparedWhenNavigatedTo() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory)
        let document = try XCTUnwrap(PDFDocument(url: source))
        let first = try XCTUnwrap(document.page(at: 0))
        for index in 2..<100 {
            document.insert(try XCTUnwrap(first.copy() as? PDFPage), at: index)
        }
        XCTAssertTrue(document.write(to: source))
        let original = try Data(contentsOf: source)
        let preview = DetoursPDFPreviewView()
        preview.frame = NSRect(x: 0, y: 0, width: 900, height: 700)

        try preview.load(source)

        let loaded = try XCTUnwrap(preview.pdfView.document)
        let last = try XCTUnwrap(loaded.page(at: 99))
        XCTAssertEqual(last.annotations.count, 2, "Opening must leave unseen annotation content unprocessed")
        preview.pdfView.go(to: last)
        let displayed = try XCTUnwrap(loaded.page(at: 99))
        XCTAssertEqual(displayed.annotations.count, 1)
        XCTAssertTrue(try XCTUnwrap(displayed.string).contains("Blue annotation"))
        XCTAssertEqual(preview.pdfView.currentPage, displayed)
        XCTAssertEqual(try Data(contentsOf: source), original)
    }

    func testLoadingRetainsAnnotationsWithoutChangingSource() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory)
        let original = try Data(contentsOf: source)
        let preview = DetoursPDFPreviewView()

        try preview.load(source)

        let page = try XCTUnwrap(preview.pdfView.document?.page(at: 0))
        XCTAssertTrue(try XCTUnwrap(page.string).contains("Blue annotation"))
        XCTAssertEqual(page.annotations.count, 1)
        XCTAssertEqual(page.annotations.first?.url, URL(string: "https://example.com"))
        XCTAssertEqual(PDFDocument(url: source)?.page(at: 0)?.annotations.count, 2)
        XCTAssertEqual(try Data(contentsOf: source), original)
    }

    func testAnnotatedPageRetainsRotationCropAndTextPosition() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory)
        let document = try XCTUnwrap(PDFDocument(url: source))
        let originalPage = try XCTUnwrap(document.page(at: 0))
        let media = NSRect(x: 20, y: 30, width: 612, height: 792)
        let crop = NSRect(x: 40, y: 50, width: 500, height: 700)
        originalPage.setBounds(media, for: .mediaBox)
        originalPage.setBounds(crop, for: .cropBox)
        originalPage.rotation = 90
        XCTAssertTrue(document.write(to: source))
        let preview = DetoursPDFPreviewView()

        try preview.load(source)

        let page = try XCTUnwrap(preview.pdfView.document?.page(at: 0))
        XCTAssertEqual(page.rotation, 90)
        XCTAssertEqual(page.bounds(for: .mediaBox), media)
        XCTAssertEqual(page.bounds(for: .cropBox), crop)
        let text = try XCTUnwrap(page.string) as NSString
        let range = text.range(of: "Blue annotation")
        XCTAssertNotEqual(range.location, NSNotFound)
        let selection = try XCTUnwrap(page.selection(for: range))
        XCTAssertTrue(selection.bounds(for: page).intersects(NSRect(x: 80, y: 100, width: 250, height: 30)))
    }

    func testThumbnailsFollowPageSelection() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory)
        let preview = DetoursPDFPreviewView()
        preview.frame = NSRect(x: 0, y: 0, width: 900, height: 700)
        try preview.load(source)
        let second = try XCTUnwrap(preview.pdfView.document?.page(at: 1))

        preview.pdfView.go(to: second)

        XCTAssertTrue(preview.pdfView.currentPage === second)
        XCTAssertTrue(preview.thumbnails.pdfView === preview.pdfView)
        XCTAssertFalse(preview.thumbnails.isHidden)
    }

    func testReplacingDocumentDropsOldPagesAndHidesSinglePageThumbnails() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory)
        let replacement = directory.appendingPathComponent("replacement.pdf")
        let document = PDFDocument()
        document.insert(PDFPage(), at: 0)
        XCTAssertTrue(document.write(to: replacement))
        let preview = DetoursPDFPreviewView()
        try preview.load(source)

        try preview.load(replacement)

        XCTAssertEqual(preview.pdfView.document?.pageCount, 1)
        XCTAssertTrue(preview.thumbnails.isHidden)
        XCTAssertEqual(preview.pdfView.document?.documentURL, replacement)
    }

    func testClearReleasesDocument() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory)
        let preview = DetoursPDFPreviewView()
        try preview.load(source)

        preview.clear()

        XCTAssertNil(preview.pdfView.document)
    }

    func testUnreadablePDFThrowsWithoutReplacingCurrentDocument() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory)
        let invalid = try createTestFile(in: directory, name: "invalid.pdf", content: "invalid")
        let preview = DetoursPDFPreviewView()
        try preview.load(source)
        let current = preview.pdfView.document

        XCTAssertThrowsError(try preview.load(invalid))

        XCTAssertTrue(preview.pdfView.document === current)
    }

    private func makeDocument(in directory: URL) throws -> URL {
        let document = PDFDocument()
        let first = PDFPage()
        first.setBounds(NSRect(x: 0, y: 0, width: 612, height: 792), for: .mediaBox)
        let note = PDFAnnotation(
            bounds: NSRect(x: 80, y: 100, width: 250, height: 30), forType: .freeText, withProperties: nil
        )
        note.contents = "Blue annotation"
        note.fontColor = .blue
        first.addAnnotation(note)
        let link = PDFAnnotation(
            bounds: NSRect(x: 80, y: 200, width: 250, height: 30), forType: .link, withProperties: nil
        )
        link.url = URL(string: "https://example.com")
        first.addAnnotation(link)
        document.insert(first, at: 0)
        document.insert(PDFPage(), at: 1)
        let source = directory.appendingPathComponent("annotated.pdf")
        XCTAssertTrue(document.write(to: source))
        return source
    }
}
