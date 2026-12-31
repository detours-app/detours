import AppKit
import PDFKit
@preconcurrency import WebKit
import XCTest
@testable import Detours

@MainActor
final class DetoursPDFPreviewTests: XCTestCase {
    func testReturningToDocumentReusesItsPreparedPages() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let first = try makeDocument(in: directory)
        let second = try makeDocument(in: directory, name: "second.pdf")
        let preview = DetoursPDFPreviewView()
        try preview.load(first)
        let document = try XCTUnwrap(preview.pdfView.document)
        let view = preview.pdfView
        let page = try XCTUnwrap(document.page(at: 0))

        try preview.load(second)
        XCTAssertFalse(preview.pdfView === view)
        try preview.load(first)

        XCTAssertTrue(preview.pdfView === view)
        XCTAssertTrue(preview.pdfView.document === document)
        XCTAssertTrue(preview.pdfView.document?.page(at: 0) === page)
        XCTAssertTrue(try XCTUnwrap(page.string).contains("Blue annotation"))
    }

    func testHiddenDocumentIsReusedUntilPreviewCloses() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory)
        let preview = DetoursPDFPreviewView()
        try preview.load(source)
        let document = try XCTUnwrap(preview.pdfView.document)
        let view = preview.pdfView

        preview.clear(keepingRecentDocuments: true)
        XCTAssertNil(preview.pdfView.document)
        XCTAssertTrue(view.document === document)
        try preview.load(source)
        XCTAssertTrue(preview.pdfView.document === document)

        preview.clear()
        XCTAssertNil(view.document)
        try preview.load(source)
        XCTAssertFalse(preview.pdfView.document === document)
    }

    func testRecentDocumentsEvictTheLeastRecentlyViewed() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let urls = try (0..<4).map { try makeDocument(in: directory, name: "document-\($0).pdf") }
        let preview = DetoursPDFPreviewView()
        try preview.load(urls[0])
        let first = try XCTUnwrap(preview.pdfView.document)
        try preview.load(urls[1])
        let second = try XCTUnwrap(preview.pdfView.document)
        let secondView = preview.pdfView
        try preview.load(urls[2])
        try preview.load(urls[0])

        try preview.load(urls[3])
        XCTAssertNil(secondView.document)
        XCTAssertNil(secondView.superview?.superview)
        try preview.load(urls[0])
        XCTAssertTrue(preview.pdfView.document === first)
        try preview.load(urls[1])
        XCTAssertFalse(preview.pdfView.document === second)
    }

    func testChangedFileReloadsEvenWhenSizeAndModificationDateMatch() throws {
        for atomicReplacement in [false, true] {
            let directory = try createTempDirectory()
            defer { cleanupTempDirectory(directory) }
            let source = try makeDocument(in: directory)
            let replacement = try makeDocument(in: directory, name: "replacement.pdf", note: "Rose annotation")
            let modified = Date(timeIntervalSince1970: 1_000)
            var originalData = try Data(contentsOf: source)
            var newData = try Data(contentsOf: replacement)
            let length = max(originalData.count, newData.count)
            originalData.append(Data(repeating: 10, count: length - originalData.count))
            newData.append(Data(repeating: 10, count: length - newData.count))
            try originalData.write(to: source)
            try FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: source.path)
            XCTAssertEqual(originalData.count, newData.count)
            let preview = DetoursPDFPreviewView()
            try preview.load(source)
            let original = try XCTUnwrap(preview.pdfView.document)

            if atomicReplacement {
                try newData.write(to: source, options: .atomic)
            } else {
                let file = try FileHandle(forWritingTo: source)
                try file.write(contentsOf: newData)
                try file.close()
            }
            try FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: source.path)
            try preview.load(source)

            XCTAssertFalse(preview.pdfView.document === original)
            XCTAssertTrue(try XCTUnwrap(preview.pdfView.document?.page(at: 0)?.string).contains("Rose annotation"))
        }
    }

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

    func testFailedPreviewClearsOldContentAndKeepsArrowNavigation() async throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let valid = try makeDocument(in: directory)
        let preview = DetoursPreviewWindowController(theme: .dark, frameAutosaveName: UUID().uuidString)
        defer { preview.close(notifyingDelegate: false) }
        let delegate = RecordingPreviewDelegate()
        preview.previewDelegate = delegate
        let failures: [Error] = [
            FileItemOpeningError.permissionDenied("local.txt"),
            RemoteFileProviderError.invalidResponse("Permission denied on the server."),
            PowerShellChannelError.remoteError("WIN|5|locked-file.txt|Access denied")
        ]
        for error in failures {
            preview.update(previewURL: valid, title: valid.lastPathComponent, theme: .dark)
            XCTAssertNil(preview.failureForTesting)
            XCTAssertTrue(preview.showsLoadedContent)
            preview.beginLoading(title: "locked-file.txt")
            XCTAssertTrue(preview.showsLoadedContent)
            XCTAssertEqual(preview.window?.title, valid.lastPathComponent)
            try await Task.sleep(for: .seconds(DetoursPreviewWindowController.spinnerDelay + 0.25))
            XCTAssertTrue(preview.isShowingSpinner)
            XCTAssertFalse(preview.showsLoadedContent)
            XCTAssertEqual(preview.window?.title, "locked-file.txt")
            preview.showFailure(error.localizedDescription)
            XCTAssertEqual(preview.failureForTesting, error.localizedDescription)
            XCTAssertFalse(preview.isShowingSpinner)
            XCTAssertFalse(preview.showsLoadedContent)
            XCTAssertTrue(preview.handleKeyDown(try key(.down)))
        }
        XCTAssertEqual(delegate.moves, [true, true, true])
    }

    func testDamagedPDFKeepsPreviewAndArrowNavigation() async throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let valid = try makeDocument(in: directory)
        let damaged = try createTestFile(in: directory, name: "broken.pdf", content: "invalid")
        let preview = DetoursPreviewWindowController(theme: .dark, frameAutosaveName: UUID().uuidString)
        defer { preview.close(notifyingDelegate: false) }
        let delegate = RecordingPreviewDelegate()
        preview.previewDelegate = delegate
        preview.present(previewURL: valid, title: valid.lastPathComponent, theme: .dark)
        let window = try XCTUnwrap(preview.window)
        preview.update(previewURL: damaged, title: damaged.lastPathComponent, theme: .dark)
        let page = preview.loadingPreviewWebViewForTesting
        for _ in 0..<100 where preview.visiblePreviewWebViewForTesting !== page {
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertTrue(preview.visiblePreviewWebViewForTesting === page)
        let text = try await page.evaluateJavaScript("document.body.innerText") as? String
        XCTAssertTrue(try XCTUnwrap(text).contains("broken.pdf"))
        XCTAssertTrue(try XCTUnwrap(text).contains("This PDF is damaged or is not a PDF."))
        XCTAssertTrue(window.isVisible)
        XCTAssertTrue(preview.handleKeyDown(try key(.down)))
        XCTAssertEqual(delegate.moves, [true])
        preview.update(previewURL: valid, title: valid.lastPathComponent, theme: .dark)
        XCTAssertTrue(window === preview.window)
        XCTAssertTrue(window.firstResponder is PDFView)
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

    func testTabMovesArrowKeysBetweenFilesAndPDFPages() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory, pageCount: 3)
        let preview = DetoursPreviewWindowController(theme: .dark, frameAutosaveName: UUID().uuidString)
        defer { preview.close(notifyingDelegate: false) }
        let delegate = RecordingPreviewDelegate()
        preview.previewDelegate = delegate
        preview.present(previewURL: source, title: source.lastPathComponent, theme: .dark)
        let pdfView = try XCTUnwrap(preview.window?.firstResponder as? PDFView)
        let document = try XCTUnwrap(pdfView.document)
        func pageIndex() throws -> Int { document.index(for: try XCTUnwrap(pdfView.currentPage)) }

        XCTAssertTrue(preview.handleKeyDown(try key(.down)))
        XCTAssertEqual(delegate.moves, [true], "Before Tab, Down moves to the next file")
        XCTAssertEqual(try pageIndex(), 0)

        XCTAssertTrue(preview.handleKeyDown(try key(.tab)))
        XCTAssertTrue(preview.isNavigatingPDFPages)
        let thumbnails = try XCTUnwrap(pdfView.superview?.subviews.compactMap { $0 as? PDFThumbnailView }.first)
        let focused = try XCTUnwrap(preview.window?.firstResponder as? NSView)
        XCTAssertTrue(focused.isDescendant(of: thumbnails), "Tab moves keyboard focus to the page thumbnails")
        XCTAssertTrue(focused is NSCollectionView, "Focus is on the page list, so its selection shows as focused")
        let list = try XCTUnwrap(focused as? NSCollectionView)
        func itemFrame(_ index: Int) throws -> NSRect {
            try XCTUnwrap(list.layoutAttributesForItem(at: IndexPath(item: index, section: 0))?.frame)
        }
        let firstRing = try XCTUnwrap(preview.pageFocusRingFrameForTesting, "Focused thumbnails show the accent ring")
        XCTAssertTrue(firstRing.intersects(try itemFrame(0)))
        XCTAssertFalse(firstRing.intersects(try itemFrame(1)))

        XCTAssertTrue(preview.handleKeyDown(try key(.down)))
        XCTAssertTrue(preview.handleKeyDown(try key(.down)))
        XCTAssertEqual(try pageIndex(), 2)
        let lastRing = try XCTUnwrap(preview.pageFocusRingFrameForTesting)
        XCTAssertTrue(lastRing.intersects(try itemFrame(2)), "The ring follows the page being shown")
        XCTAssertFalse(lastRing.intersects(try itemFrame(1)))
        XCTAssertTrue(preview.handleKeyDown(try key(.down)))
        XCTAssertEqual(try pageIndex(), 2, "Down on the last page stays there")
        XCTAssertTrue(preview.handleKeyDown(try key(.up)))
        XCTAssertEqual(try pageIndex(), 1)
        XCTAssertEqual(delegate.moves, [true], "Page keys never move through files")

        XCTAssertTrue(preview.handleKeyDown(try key(.tab, modifiers: .shift)))
        XCTAssertFalse(preview.isNavigatingPDFPages)
        XCTAssertTrue(preview.window?.firstResponder === pdfView)
        XCTAssertNil(preview.pageFocusRingFrameForTesting, "The ring goes when the arrow keys return to files")
        XCTAssertTrue(preview.handleKeyDown(try key(.up)))
        XCTAssertEqual(delegate.moves, [true, false])
        XCTAssertEqual(try pageIndex(), 1)

        XCTAssertTrue(preview.handleKeyDown(try key(.tab)))
        XCTAssertTrue(preview.isNavigatingPDFPages)
        XCTAssertTrue(preview.handleKeyDown(try key(.tab)))
        XCTAssertFalse(preview.isNavigatingPDFPages, "Tab also returns to moving through files")
    }

    func testClickingAThumbnailTurnsArrowKeysToPages() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory, pageCount: 3)
        let preview = DetoursPreviewWindowController(theme: .dark, frameAutosaveName: UUID().uuidString)
        defer { preview.close(notifyingDelegate: false) }
        let delegate = RecordingPreviewDelegate()
        preview.previewDelegate = delegate
        preview.present(previewURL: source, title: source.lastPathComponent, theme: .dark)
        let window = try XCTUnwrap(preview.window)
        let pdfView = try XCTUnwrap(window.firstResponder as? PDFView)
        let document = try XCTUnwrap(pdfView.document)
        let thumbnails = try XCTUnwrap(pdfView.superview?.subviews.compactMap { $0 as? PDFThumbnailView }.first)
        let bounds = thumbnails.bounds
        let firstThumbnail = NSPoint(x: bounds.midX, y: thumbnails.isFlipped ? bounds.minY + 60 : bounds.maxY - 60)

        XCTAssertFalse(preview.isNavigatingPDFPages)

        try click(thumbnails, at: firstThumbnail)

        XCTAssertTrue(preview.isNavigatingPDFPages, "A click on a thumbnail gives the thumbnails keyboard focus")
        let focused = try XCTUnwrap(window.firstResponder as? NSView)
        XCTAssertTrue(focused.isDescendant(of: thumbnails))
        XCTAssertTrue(focused is NSCollectionView, "Focus is on the page list, so its selection shows as focused")
        XCTAssertNotNil(preview.pageFocusRingFrameForTesting, "A click on a thumbnail shows the accent ring")
        XCTAssertTrue(preview.handleKeyDown(try key(.down)))
        XCTAssertEqual(document.index(for: try XCTUnwrap(pdfView.currentPage)), 1)
        XCTAssertEqual(delegate.moves, [], "Arrow keys in the thumbnails never move through files")
    }

    func testChoosingAnotherFileReturnsArrowKeysToFiles() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory, pageCount: 3)
        let other = try makeDocument(in: directory, name: "other.pdf", pageCount: 3)
        let preview = DetoursPreviewWindowController(theme: .dark, frameAutosaveName: UUID().uuidString)
        defer { preview.close(notifyingDelegate: false) }
        let delegate = RecordingPreviewDelegate()
        preview.previewDelegate = delegate
        preview.present(previewURL: source, title: source.lastPathComponent, theme: .dark)
        XCTAssertTrue(preview.handleKeyDown(try key(.tab)))
        XCTAssertTrue(preview.isNavigatingPDFPages)

        preview.update(previewURL: other, title: other.lastPathComponent, theme: .dark)

        XCTAssertFalse(preview.isNavigatingPDFPages)
        XCTAssertNil(preview.pageFocusRingFrameForTesting, "Another file starts without the accent ring")
        XCTAssertTrue((preview.window?.firstResponder as? PDFView)?.document?.documentURL == other)
        XCTAssertTrue(preview.handleKeyDown(try key(.down)))
        XCTAssertEqual(delegate.moves, [true])
    }

    func testReturningToCachedPDFRestoresPageNavigationOnlyAfterTab() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory, pageCount: 3)
        let other = try makeDocument(in: directory, name: "other.pdf")
        let preview = DetoursPreviewWindowController(theme: .dark, frameAutosaveName: UUID().uuidString)
        defer { preview.close(notifyingDelegate: false) }
        preview.present(previewURL: source, title: source.lastPathComponent, theme: .dark)
        let original = try XCTUnwrap(preview.window?.firstResponder as? PDFView)
        let document = try XCTUnwrap(original.document)
        XCTAssertTrue(preview.handleKeyDown(try key(.tab)))
        XCTAssertTrue(preview.handleKeyDown(try key(.down)))
        XCTAssertTrue(original.currentPage === document.page(at: 1))
        XCTAssertNotNil(preview.pageFocusRingFrameForTesting)

        preview.update(previewURL: other, title: other.lastPathComponent, theme: .dark)
        XCTAssertTrue(preview.handleKeyDown(try key(.tab)))
        XCTAssertTrue(preview.isNavigatingPDFPages)
        preview.update(previewURL: source, title: source.lastPathComponent, theme: .dark)
        XCTAssertTrue(preview.window?.firstResponder === original)
        XCTAssertTrue(original.currentPage === document.page(at: 0))
        XCTAssertFalse(preview.isNavigatingPDFPages)
        XCTAssertNil(preview.pageFocusRingFrameForTesting)

        XCTAssertTrue(preview.handleKeyDown(try key(.tab, modifiers: .shift)))
        let list = try XCTUnwrap(preview.window?.firstResponder as? NSCollectionView)
        XCTAssertTrue(preview.handleKeyDown(try key(.down)))
        XCTAssertTrue(original.currentPage === document.page(at: 1))
        let ring = try XCTUnwrap(preview.pageFocusRingFrameForTesting)
        let second = try XCTUnwrap(list.layoutAttributesForItem(at: IndexPath(item: 1, section: 0)))
        XCTAssertTrue(ring.intersects(second.frame))
    }

    func testTabLeavesSinglePagePDFMovingThroughFiles() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = try makeDocument(in: directory, pageCount: 1)
        let preview = DetoursPreviewWindowController(theme: .dark, frameAutosaveName: UUID().uuidString)
        defer { preview.close(notifyingDelegate: false) }
        let delegate = RecordingPreviewDelegate()
        preview.previewDelegate = delegate
        preview.present(previewURL: source, title: source.lastPathComponent, theme: .dark)

        XCTAssertFalse(preview.handleKeyDown(try key(.tab)), "A single page has no thumbnails to move to")
        XCTAssertFalse(preview.isNavigatingPDFPages)
        XCTAssertTrue(preview.handleKeyDown(try key(.down)))
        XCTAssertEqual(delegate.moves, [true])
    }

    private enum Key: UInt16 {
        case tab = 48
        case down = 125
        case up = 126
    }

    private func key(_ key: Key, modifiers: NSEvent.ModifierFlags = []) throws -> NSEvent {
        try XCTUnwrap(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0, windowNumber: 0,
            context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: key.rawValue
        ))
    }

    /// Delivers a mouse click through the application, so event monitors see it as they do in the
    /// app. The test app is never active, so the window treats the press as one that only activates
    /// it, and the clicked view never receives it. The release is queued before the press, because
    /// views that track the mouse wait for it inside their press handling.
    private func click(_ view: NSView, at point: NSPoint) throws {
        let window = try XCTUnwrap(view.window)
        let location = view.convert(point, to: nil)
        func event(_ type: NSEvent.EventType) throws -> NSEvent {
            try XCTUnwrap(NSEvent.mouseEvent(
                with: type, location: location, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
            ))
        }
        NSApp.postEvent(try event(.leftMouseUp), atStart: false)
        NSApp.sendEvent(try event(.leftMouseDown))
    }

    private func makeDocument(in directory: URL, name: String = "annotated.pdf",
                              note contents: String = "Blue annotation", pageCount: Int = 2) throws -> URL {
        let document = PDFDocument()
        let first = PDFPage()
        first.setBounds(NSRect(x: 0, y: 0, width: 612, height: 792), for: .mediaBox)
        let note = PDFAnnotation(
            bounds: NSRect(x: 80, y: 100, width: 250, height: 30), forType: .freeText, withProperties: nil
        )
        note.contents = contents
        note.fontColor = .blue
        first.addAnnotation(note)
        let link = PDFAnnotation(
            bounds: NSRect(x: 80, y: 200, width: 250, height: 30), forType: .link, withProperties: nil
        )
        link.url = URL(string: "https://example.com")
        first.addAnnotation(link)
        document.insert(first, at: 0)
        for index in 1..<max(pageCount, 1) {
            let page = PDFPage()
            page.setBounds(NSRect(x: 0, y: 0, width: 612, height: 792), for: .mediaBox)
            document.insert(page, at: index)
        }
        let source = directory.appendingPathComponent(name)
        XCTAssertTrue(document.write(to: source))
        return source
    }
}

@MainActor
private final class RecordingPreviewDelegate: DetoursPreviewWindowDelegate {
    private(set) var moves: [Bool] = []

    func previewWindowDidRequestClose() {}
    func previewWindowDidRequestMoveSelection(down: Bool) { moves.append(down) }
    func previewWindowDidRequestWrapToggle() {}
    func previewWindowDidRequestSystemPreview() {}
}
