import AppKit
import Quartz
import WebKit
import XCTest
@testable import Detours

extension FileListResponderTests {
    func testLocalPreviewArrowsAcrossSystemPanel() async throws {
        try await checkPreviewArrows(remote: false)
    }

    func testRemotePreviewArrowsAcrossSystemPanel() async throws {
        try await checkPreviewArrows(remote: true)
    }

    func testQuickRemoteFileReplacesSystemPanelWithoutSpinner() async throws {
        try await checkPreviewArrows(remote: true, slow: false)
    }

    private func checkPreviewArrows(remote: Bool, slow: Bool = true) async throws {
        let folder = try createTempDirectory()
        defer { cleanupTempDirectory(folder) }
        let names = ["code.py", "data.bin", "Letter.docx"]
        let list = FileListViewController()
        let window = NSWindow(contentViewController: list)
        let panel = try XCTUnwrap(QLPreviewPanel.shared())
        // An SSH test has no main app window to supply Quick Look's responder chain.
        list.beginPreviewPanelControl(panel)
        defer {
            list.closePreviewsForDeactivation()
            list.endPreviewPanelControl(panel)
            window.orderOut(nil)
        }
        list.quickLookPreviewGenerator = ArrowPreviewGenerator(folder: folder, slow: slow)
        if remote {
            let host = RemoteHost(displayName: "Test", sshTarget: "test")
            let files = names.map { name in
                LoadedFileEntry(location: .remote(hostID: host.id, path: "/docs/" + name),
                                url: URL(fileURLWithPath: "/docs/" + name), name: name,
                                isDirectory: false, fileSize: 12)
            }
            let provider = FileListRemoteProvider(hostID: host.id, listings: ["/docs": files])
            list.loadRemoteDirectory(host: host, path: "/docs", provider: provider)
        } else {
            for name in names { _ = try createTestFile(in: folder, name: name, content: name) }
            list.loadDirectory(folder)
        }
        let loaded = await waitForRowCount(3, in: list.tableView)
        XCTAssertTrue(loaded)
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(list.tableView)
        list.tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
        for _ in 0..<50 where panel.isVisible { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertFalse(panel.isVisible)
        list.toggleQuickLook()
        try await checkDocument(list, name: names[0])
        for down in [true, false] {
            let arrow = makeFunctionKeyEvent(keyCode: down ? 125 : 126,
                                             functionKey: down ? NSDownArrowFunctionKey : NSUpArrowFunctionKey)
            let preview = try XCTUnwrap(list.detoursPreviewWindow)
            XCTAssertTrue(preview.handleKeyDown(arrow))
            await list.remoteQuickLookTask?.value
            await list.quickLookGenerationTask?.value
            try await Task.sleep(for: .milliseconds(100))
            XCTAssertTrue(panel.isVisible)
            XCTAssertEqual(list.quickLookPreviewTitlesForTesting, ["data.bin"])
            let key = try XCTUnwrap(NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [.function, .numericPad], timestamp: 0,
                windowNumber: panel.windowNumber, context: nil, characters: arrow.characters ?? "",
                charactersIgnoringModifiers: arrow.charactersIgnoringModifiers ?? "", isARepeat: false,
                keyCode: arrow.keyCode
            ))
            NSApp.sendEvent(key)
            XCTAssertEqual(list.tableView.selectedRow, down ? 2 : 0)
            if down {
                if slow { await list.quickLookPanelDelay?.value }
                XCTAssertEqual(preview.isShowingSpinner, slow)
            }
            try await checkDocument(list, name: names[down ? 2 : 0])
            for _ in 0..<100 where panel.isVisible { try await Task.sleep(for: .milliseconds(20)) }
            XCTAssertFalse(panel.isVisible, names[down ? 2 : 0])
        }
    }

    private func checkDocument(_ list: FileListViewController, name: String) async throws {
        await list.remoteQuickLookTask?.value
        await list.quickLookGenerationTask?.value
        let preview = try XCTUnwrap(list.detoursPreviewWindow)
        for _ in 0..<100 where !preview.showsLoadedContent {
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertTrue(preview.isPresented)
        XCTAssertTrue(preview.showsLoadedContent)
        XCTAssertEqual(preview.window?.title, name)
        let text = try await preview.visiblePreviewWebViewForTesting.evaluateJavaScript("document.body.innerText")
        XCTAssertEqual(text as? String, name)
    }
}

private final class ArrowPreviewGenerator: DetoursPreviewGenerating {
    let folder: URL
    let delay: TimeInterval

    @MainActor
    init(folder: URL, slow: Bool) {
        self.folder = folder
        delay = DetoursPreviewWindowController.spinnerDelay + (slow ? 0.25 : -0.25)
    }

    func previewURL(for request: DetoursPreviewRequest) async throws -> URL {
        guard request.displayName != "data.bin" else { return request.sourceURL }
        if request.displayName == "Letter.docx" { try await Task.sleep(for: .seconds(delay)) }
        let html = folder.appendingPathComponent("." + request.displayName + ".html")
        try Data(contentsOf: request.sourceURL).write(to: html)
        return html
    }
}
