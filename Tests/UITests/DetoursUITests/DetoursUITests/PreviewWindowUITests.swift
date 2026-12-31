import AppKit
import XCTest

/// Proves the preview Detours shows for files it renders itself is its own window, and that the
/// keys work in it. The arrow keys reaching the file rather than the list, and there being no way
/// out of the file on screen, are both regressions this covers.
final class PreviewWindowUITests: BaseUITest {
    private let firstName = "zzz-a.log"
    private let secondName = "zzz-b.log"

    private func body(_ marker: String) -> String {
        (0..<400).map { "\($0) \(marker) a log line with a fair amount of text on it" }.joined(separator: "\n")
    }

    private func windowTitles() -> [String] {
        app.windows.allElementsBoundByIndex.map { $0.title }
    }

    /// Markdown is rendered by Detours too, so it must land in the same window. If it reaches the
    /// system panel instead, it gets that panel's blank white page first.
    func testMarkdownPreviewAlsoOpensInTheDetoursWindow() throws {
        let name = "zzz-notes.md"
        let markdown = "# Notes\n\n" + (0..<200).map { "- point \($0) about something" }.joined(separator: "\n")
        try performFixtureMutation(action: "write", relativePath: name, contents: markdown)

        let outline = app.fileListOutlineView
        XCTAssertTrue(outline.existsOrWait(timeout: 5), "File list should be present")
        let row = outline.outlineRow(withStaticText: name)
        XCTAssertTrue(row.existsOrWait(timeout: 10), "\(name) should be listed")
        row.staticTexts[name].click()

        pressKey(.space)

        XCTAssertTrue(
            app.windows[name].existsOrWait(timeout: 15),
            "Markdown should open in the Detours preview window; windows were \(windowTitles())"
        )
        XCTAssertFalse(
            windowTitles().contains("Quick Look"),
            "Markdown must not go to the system panel; windows were \(windowTitles())"
        )
        XCTAssertTrue(
            app.windows[name].staticTexts["Notes"].existsOrWait(timeout: 15),
            "The installed preview must expose the heading rendered by markdown-it"
        )

        attachScreenshot("Verified Markdown preview", of: app.windows[name])

        pressKey(.escape)
    }

    func testHTMLPreviewOpensRenderedInTheDetoursWindow() throws {
        let name = "zzz-rendered.html"
        let marker = "Rendered HTML preview"
        let html = "<!doctype html><style>h1 { color: rgb(12, 34, 56); }</style><h1>\(marker)</h1><script>document.body.textContent = 'unsafe script ran'</script>"
        try performFixtureMutation(action: "write", relativePath: name, contents: html)

        let outline = app.fileListOutlineView
        XCTAssertTrue(outline.existsOrWait(timeout: 5), "File list should be present")
        let row = outline.outlineRow(withStaticText: name)
        XCTAssertTrue(row.existsOrWait(timeout: 10), "\(name) should be listed")
        row.staticTexts[name].click()

        pressKey(.space)

        let preview = app.windows[name]
        XCTAssertTrue(
            preview.existsOrWait(timeout: 15),
            "HTML should open in the Detours preview window; windows were \(windowTitles())"
        )
        XCTAssertFalse(windowTitles().contains("Quick Look"), "HTML must not go to the system preview panel")
        XCTAssertTrue(
            preview.staticTexts[marker].existsOrWait(timeout: 15),
            "The sanitized rendered document should be visible by default"
        )
        XCTAssertFalse(preview.staticTexts["unsafe script ran"].exists, "HTML scripts must not execute")

        pressKey(.escape)
    }

    /// Moving from a file Detours renders to an image must stay in the same window. Sending images
    /// to the system panel made the whole preview vanish and a different window appear in its place.
    func testMovingToAnImageStaysInTheSamePreviewWindow() throws {
        let logName = "zzz-p.log"
        let imageName = "zzz-q.png"
        try performFixtureMutation(action: "write", relativePath: logName, contents: body("ALPHA"))
        try writePNG(named: imageName)

        let outline = app.fileListOutlineView
        XCTAssertTrue(outline.existsOrWait(timeout: 5), "File list should be present")
        let row = outline.outlineRow(withStaticText: logName)
        XCTAssertTrue(row.existsOrWait(timeout: 10), "\(logName) should be listed")
        row.staticTexts[logName].click()

        pressKey(.space)
        XCTAssertTrue(app.windows[logName].existsOrWait(timeout: 15), "Preview should open for \(logName)")

        pressKey(.downArrow)

        XCTAssertTrue(
            app.windows[imageName].existsOrWait(timeout: 15),
            "The image should appear in the same preview window; windows were \(windowTitles())"
        )
        XCTAssertFalse(
            windowTitles().contains("Quick Look"),
            "An image must not hand over to the system panel; windows were \(windowTitles())"
        )

        pressKey(.escape)
    }

    /// A real image. The runner cannot write into the guarded root, so the file is made in the
    /// runner's own temporary directory and imported by the app.
    private func writePNG(named name: String) throws {
        let staged = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        let image = NSImage(size: NSSize(width: 400, height: 300))
        image.lockFocus()
        NSColor.systemTeal.setFill()
        NSRect(x: 0, y: 0, width: 400, height: 300).fill()
        image.unlockFocus()
        let tiff = try XCTUnwrap(image.tiffRepresentation)
        let rep = try XCTUnwrap(NSBitmapImageRep(data: tiff))
        let png = try XCTUnwrap(rep.representation(using: .png, properties: [:]))
        try png.write(to: staged)
        try performFixtureMutation(action: "importFile", relativePath: name, contents: staged.path)
    }

    /// Clicking a page thumbnail hands the arrow keys to the pages, as Tab does. A thumbnail never
    /// takes focus itself, so without that the click changed nothing and Down left the document.
    func testClickingAPDFThumbnailTurnsPagesInsteadOfFiles() throws {
        let pdfName = "zzz-r.pdf"
        let nextName = "zzz-s.log"
        try writePDF(named: pdfName)
        try performFixtureMutation(action: "write", relativePath: nextName, contents: body("NEXT"))

        let outline = app.fileListOutlineView
        XCTAssertTrue(outline.existsOrWait(timeout: 5), "File list should be present")
        let row = outline.outlineRow(withStaticText: pdfName)
        XCTAssertTrue(row.existsOrWait(timeout: 10), "\(pdfName) should be listed")
        row.staticTexts[pdfName].click()
        pressKey(.space)

        let preview = app.windows[pdfName]
        XCTAssertTrue(preview.existsOrWait(timeout: 15), "The PDF should open; windows were \(windowTitles())")
        assertPage(.first, in: preview, after: "opening")

        // The thumbnail strip is 110 points wide on the window's left edge, below the titlebar.
        // PDFKit does not expose it to accessibility by identifier, so it is clicked by position.
        let topLeft = preview.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
        topLeft.withOffset(CGVector(dx: 55, dy: 100)).click()
        pressKey(.downArrow)
        assertPage(.second, in: preview, after: "first Down")
        pressKey(.downArrow)
        assertPage(.third, in: preview, after: "second Down")

        XCTAssertFalse(
            app.windows[nextName].existsOrWait(timeout: 3),
            "After a thumbnail click, Down must turn pages, not move to \(nextName)"
        )
        XCTAssertTrue(preview.exists, "The PDF stays in the preview; windows were \(windowTitles())")
        pressKey(.upArrow)
        assertPage(.second, in: preview, after: "Up")

        preview.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5)).click()
        pressKey(.downArrow)

        XCTAssertTrue(
            app.windows[nextName].existsOrWait(timeout: 15),
            "After a click on the page, Down moves to \(nextName); windows were \(windowTitles())"
        )

        pressKey(.escape)
    }

    private enum SamplePage: Int, CaseIterable {
        case first = 1, second, third

        var color: NSColor {
            switch self {
            case .first: return .red
            case .second: return .green
            case .third: return .blue
            }
        }
    }

    /// Sample the page above its label, away from the thumbnail strip and window chrome.
    private func assertPage(_ page: SamplePage, in preview: XCUIElement, after action: String) {
        var sample = "no sample"
        let visible = waitForCondition(timeout: 5) {
            guard preview.exists,
                  let bitmap = NSBitmapImageRep(data: preview.screenshot().pngRepresentation),
                  let pixel = bitmap.colorAt(x: bitmap.pixelsWide * 3 / 5, y: bitmap.pixelsHigh / 3)?
                    .usingColorSpace(.sRGB) else { return false }
            var channels = [pixel.redComponent, pixel.greenComponent, pixel.blueComponent]
            sample = channels.description
            // Color conversion can mix in other channels. Each page has a distinct dominant color.
            let primary = channels.remove(at: page.rawValue - 1)
            return primary > 0.6 && primary - (channels.max() ?? 0) > 0.4
        }
        if preview.exists {
            attachScreenshot("PDF after \(action)", of: preview)
        }
        print("PDF after \(action) sampled RGB \(sample)")
        XCTAssertTrue(visible, "Expected page \(page.rawValue) after \(action), sampled RGB \(sample)")
    }

    private func writePDF(named name: String) throws {
        let staged = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        var mediaBox = CGRect(x: 0, y: 0, width: 612, height: 792)
        let context = try XCTUnwrap(CGContext(staged as CFURL, mediaBox: &mediaBox, nil))
        for page in SamplePage.allCases {
            context.beginPDFPage(nil)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
            page.color.setFill()
            mediaBox.fill()
            let label = NSAttributedString(
                string: "Page \(page.rawValue)",
                attributes: [.font: NSFont.boldSystemFont(ofSize: 96), .foregroundColor: NSColor.black]
            )
            label.draw(at: NSPoint(x: 120, y: 360))
            NSGraphicsContext.restoreGraphicsState()
            context.endPDFPage()
        }
        context.closePDF()
        try performFixtureMutation(action: "importFile", relativePath: name, contents: staged.path)
    }

    func testPreviewWindowOpensAndArrowKeysMoveThroughFiles() throws {
        try performFixtureMutation(action: "write", relativePath: firstName, contents: body("ALPHA"))
        try performFixtureMutation(action: "write", relativePath: secondName, contents: body("BRAVO"))

        let outline = app.fileListOutlineView
        XCTAssertTrue(outline.existsOrWait(timeout: 5), "File list should be present")
        let firstRow = outline.outlineRow(withStaticText: firstName)
        XCTAssertTrue(firstRow.existsOrWait(timeout: 10), "\(firstName) should be listed")
        firstRow.staticTexts[firstName].click()

        pressKey(.space)

        let firstPreview = app.windows[firstName]
        XCTAssertTrue(
            firstPreview.existsOrWait(timeout: 15),
            "A Detours preview window should open for \(firstName); windows were \(windowTitles())"
        )
        // The system panel titles its window "Quick Look". Seeing that means the preview went to the
        // panel that paints a blank white page first, which is the whole reason this window exists.
        XCTAssertFalse(windowTitles().contains("Quick Look"), "The system preview panel must not be used here")

        let selectionBefore = (try? requestRemotePaneState(pane: "left"))?.selectedLocations ?? []
        pressKey(.downArrow)
        let selectionAfter = (try? requestRemotePaneState(pane: "left"))?.selectedLocations ?? []
        // Separates the two ways this can fail: the key never reaching the list, or the list moving
        // while the preview stays behind.
        print("PREVIEWKEY selectionBefore=\(selectionBefore) selectionAfter=\(selectionAfter)")
        print("PREVIEWKEY windowsAfterDown=\(windowTitles())")

        let secondPreview = app.windows[secondName]
        XCTAssertTrue(
            secondPreview.existsOrWait(timeout: 15),
            "Down should move the preview to \(secondName); windows were \(windowTitles())"
        )

        pressKey(.upArrow)
        XCTAssertTrue(
            app.windows[firstName].existsOrWait(timeout: 15),
            "Up should move the preview back to \(firstName); windows were \(windowTitles())"
        )

        pressKey(.escape)
        XCTAssertTrue(
            app.windows[firstName].doesNotExistOrWait(timeout: 10),
            "Escape should close the preview; windows were \(windowTitles())"
        )
    }
}

/// Remote files are downloaded before they can be previewed. They must still use the same
/// Detours-owned window as local generated previews; routing the downloaded file back through
/// QLPreviewPanel reintroduced that panel's blank white page on every remote selection.
final class RemotePreviewWindowUITests: BaseUITest {
    override func configureLaunchEnvironment(_ environment: inout [String: String]) {
        environment["DETOURS_UI_TEST_REMOTE"] = "connected"
    }

    func testRemoteTextPreviewsStayInTheDetoursWindow() throws {
        let outline = app.leftPaneOutlineView
        let first = outline.outlineRow(withStaticText: "file1.txt")
        XCTAssertTrue(first.waitForExistence(timeout: 10), "Remote fixture should list file1.txt")
        first.staticTexts["file1.txt"].click()

        pressKey(.space)

        XCTAssertTrue(
            app.windows["file1.txt"].existsOrWait(timeout: 15),
            "The downloaded remote text file should open in the Detours preview window"
        )
        XCTAssertFalse(app.windows["Quick Look"].exists, "Remote text must not use QLPreviewPanel")

        pressKey(.downArrow)

        XCTAssertTrue(
            app.windows["file2.txt"].existsOrWait(timeout: 15),
            "Moving between remote files should update the same Detours preview window"
        )
        XCTAssertFalse(app.windows["Quick Look"].exists, "Remote navigation must not raise QLPreviewPanel")

        pressKey(.escape)
    }
}
