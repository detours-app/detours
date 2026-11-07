import AppKit
import XCTest

/// Captures what the preview window actually shows while a large file is opening, and attaches the
/// frames to the result so they can be looked at. Statistics from an earlier attempt at this proved
/// nothing; the point here is to see the white, not to measure it.
///
/// The file is deliberately large so the loading stage lasts long enough to be caught.
final class PreviewFlashCaptureUITests: BaseUITest {
    private let fixtureName = "zzz-huge.log"

    func testPDFOpeningShowsContentWithinOneSecond() throws {
        let name = "pdf-opening.pdf"
        let content = "1 0 1 rg 50 500 300 200 re f\nBT /F1 24 Tf 50 750 Td (PDF opening) Tj ET\n"
        let objects = [
            "<< /Type /Catalog /Pages 2 0 R >>",
            "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
            "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
            "<< /Length \(content.utf8.count) >>\nstream\n\(content)endstream"
        ]
        var document = "%PDF-1.4\n"
        var offsets: [Int] = [0]
        for (index, object) in objects.enumerated() {
            offsets.append(document.utf8.count)
            document += "\(index + 1) 0 obj\n\(object)\nendobj\n"
        }
        let crossReference = document.utf8.count
        document += "xref\n0 \(offsets.count)\n0000000000 65535 f \n"
        for offset in offsets.dropFirst() {
            document += String(format: "%010d 00000 n \n", offset)
        }
        document += "trailer\n<< /Size \(offsets.count) /Root 1 0 R >>\nstartxref\n\(crossReference)\n%%EOF\n"
        try performFixtureMutation(action: "write", relativePath: name, contents: document)
        let row = app.fileListOutlineView.outlineRow(withStaticText: name)
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.staticTexts[name].click()

        let started = Date()
        app.typeKey(.space, modifierFlags: [])
        var firstContent: TimeInterval?
        for index in 0..<12 {
            let screenshot = XCUIScreen.main.screenshot()
            let elapsed = Date().timeIntervalSince(started)
            let captureName = String(format: "pdf-opening-%02d-%.3fs", index, elapsed)
            try screenshot.pngRepresentation.write(
                to: uiTestControlRootURL.appendingPathComponent(captureName + ".png"), options: .atomic
            )
            attach(screenshot, named: captureName)
            if try screenshot.containsPDFContentMarker() {
                firstContent = elapsed
                break
            }
        }
        let latency = try XCTUnwrap(firstContent, "The PDF page must actually be painted")
        print(String(format: "PDF_FIRST_VISIBLE_CONTENT_SECONDS=%.3f", latency))
        try String(format: "%.3f\n", latency).write(
            to: uiTestControlRootURL.appendingPathComponent("pdf-opening-seconds.txt"),
            atomically: true, encoding: .utf8
        )
        XCTAssertLessThan(latency, 1, "PDF opening must show content within one second of Space")
        app.typeKey(.escape, modifierFlags: [])
    }

    /// The first preview of a session, on a small file. This is the case still reported as flashing,
    /// and it is over quickly, so the keypress is posted directly rather than through the typing
    /// call, which does not return until the app has finished reacting.
    func testCaptureTheVeryFirstPreviewOfASmallFile() throws {
        let small = "aaa-first-preview.md"
        let markdown = "# First\n\n" + (0..<40).map { "- point \($0)" }.joined(separator: "\n")
        try performFixtureMutation(action: "write", relativePath: small, contents: markdown)

        let outline = app.fileListOutlineView
        XCTAssertTrue(outline.existsOrWait(timeout: 5), "File list should be present")
        let row = outline.outlineRow(withStaticText: small)
        XCTAssertTrue(row.existsOrWait(timeout: 10), "\(small) should be listed")
        row.staticTexts[small].click()

        postSpaceKeyEvent()
        for index in 0..<5 {
            attach(XCUIScreen.main.screenshot(), named: String(format: "%02d-first-preview", index))
        }

        postEscapeKeyEvent()
    }

    func testCaptureWhatIsShownWhileALargeFileOpens() throws {
        let line = "2026-08-10 17:04:11.882 detours[4412:88213] request handled for session 8f21ac with a good deal of text"
        let body = (0..<20_000).map { "\($0) \(line)" }.joined(separator: "\n")
        try performFixtureMutation(action: "write", relativePath: fixtureName, contents: body, timeout: 60)

        let outline = app.fileListOutlineView
        XCTAssertTrue(outline.existsOrWait(timeout: 5), "File list should be present")
        let row = outline.outlineRow(withStaticText: fixtureName)
        XCTAssertTrue(row.existsOrWait(timeout: 20), "\(fixtureName) should be listed")
        row.staticTexts[fixtureName].click()

        attach(app.windows.firstMatch.screenshot(), named: "00-before-opening")

        pressKey(.space)

        for index in 0..<6 {
            let preview = app.windows.allElementsBoundByIndex.first { $0.title != "Detours" }
            guard let preview else { continue }
            attach(preview.screenshot(), named: String(format: "%02d-opening", index + 1))
        }

        // The original report was moving from one file to the next, which the frames above do not
        // cover: they only show the file opening.
        let second = "zzz-huge-2.log"
        try performFixtureMutation(action: "write", relativePath: second, contents: body, timeout: 60)
        Thread.sleep(forTimeInterval: 3)

        postArrowDownKeyEvent()
        for index in 0..<6 {
            let preview = app.windows.allElementsBoundByIndex.first { $0.title != "Detours" }
            guard let preview else { continue }
            attach(preview.screenshot(), named: String(format: "%02d-moving", index + 1))
        }

        postEscapeKeyEvent()
    }

    private func attach(_ screenshot: XCUIScreenshot, named name: String) {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

extension XCUIScreenshot {
    func containsPDFContentMarker() throws -> Bool {
        let bitmap = try XCTUnwrap(NSBitmapImageRep(data: pngRepresentation))
        var markedPixels = 0
        for y in stride(from: 0, to: bitmap.pixelsHigh, by: 4) {
            for x in stride(from: 0, to: bitmap.pixelsWide, by: 4) {
                guard let color = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB) else { continue }
                if color.redComponent > 0.8 && color.greenComponent < 0.4 && color.blueComponent > 0.8 {
                    markedPixels += 1
                    if markedPixels > 300 { return true }
                }
            }
        }
        return false
    }
}
