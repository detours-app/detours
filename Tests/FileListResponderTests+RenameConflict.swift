import AppKit
import XCTest
@testable import Detours

extension FileListResponderTests {
    func testRejectedRenameKeepsEditorAfterRealSheet() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let source = try createTestFile(in: temp, name: "original.txt")
        _ = try createTestFile(in: temp, name: "taken.txt")
        let main = MainWindowController()
        let window = try XCTUnwrap(main.window)
        defer { window.close() }
        let pane = main.splitViewController.activePane
        pane.navigate(to: temp)
        let controller = try XCTUnwrap(pane.selectedTab?.fileListViewController)
        await controller.dataSource.currentLoadTask?.value
        let activation = Notification(name: NSWindow.didBecomeKeyNotification, object: window)
        main.windowDidBecomeKey(activation)
        XCTAssertTrue(controller.selectItem(at: source))
        controller.renameSelection()
        let field = try XCTUnwrap(inlineRenameField(in: controller.tableView))
        for name in ["a/b", "", "taken.txt"] {
            let editor = try XCTUnwrap(field.currentEditor() as? NSTextView)
            editor.string = name
            editor.didChangeText()
            XCTAssertTrue(controller.renameController.control(field, textView: editor,
                                                               doCommandBy: #selector(NSResponder.insertNewline(_:))))
            let sheet = try XCTUnwrap(window.attachedSheet)
            window.endSheet(sheet, returnCode: .alertFirstButtonReturn)
            main.windowDidBecomeKey(activation)
            try await Task.sleep(for: .milliseconds(100))
            XCTAssertTrue(inlineRenameField(in: controller.tableView) === field)
            let restored = try XCTUnwrap(field.currentEditor() as? NSTextView)
            XCTAssertTrue(window.firstResponder === restored)
            XCTAssertEqual(restored.string, name)
            restored.insertText("corrected", replacementRange: restored.selectedRange())
            XCTAssertEqual(restored.string, name.hasSuffix(".txt") ? "corrected.txt" : "corrected")
        }
        controller.renameController.cancelRename()
    }

    func testWindowReactivationPreservesRenameAndFilterFocus() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let source = try createTestFile(in: temp, name: "original.txt")
        let main = MainWindowController()
        let window = try XCTUnwrap(main.window)
        defer { window.close() }
        let pane = main.splitViewController.activePane
        pane.navigate(to: temp)
        let list = try XCTUnwrap(pane.selectedTab?.fileListViewController)
        await list.dataSource.currentLoadTask?.value
        func reactivate() {
            window.resignKey()
            window.becomeKey()
        }
        reactivate()
        XCTAssertTrue(list.selectItem(at: source))
        list.renameSelection()
        let field = try XCTUnwrap(inlineRenameField(in: list.tableView))
        let editor = try XCTUnwrap(field.currentEditor())
        editor.string = "draft"
        reactivate()
        XCTAssertTrue(field.currentEditor() === editor)
        XCTAssertTrue(window.firstResponder === editor)
        XCTAssertEqual(editor.string, "draft")
        list.renameController.cancelRename()
        list.showFilterBar()
        let search = try XCTUnwrap(list.filterBar.searchField.currentEditor())
        search.string = "orig"
        reactivate()
        XCTAssertTrue(window.firstResponder === search)
        XCTAssertEqual(search.string, "orig")
        list.hideFilterBar()
        window.makeFirstResponder(nil)
        reactivate()
        XCTAssertTrue(window.firstResponder === list.tableView)
    }

    func testNewFolderRenameToTakenNameAlertsAndKeepsEditing() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let existing = try createTestFolder(in: temp, name: "Vollmachten")
        let viewController = FileListViewController()
        viewController.loadViewIfNeeded()
        await loadDirectoryAndWaitAsync(temp, in: viewController)

        var presentedNames: [String] = []
        var completions: [@MainActor () -> Void] = []
        viewController.renameController.nameConflictPresenter = { name, _, _, completion in
            presentedNames.append(name)
            completions.append(completion)
        }

        // Loading selects the first row; a selected folder would receive the
        // new folder inside it, and the conflict is with a sibling.
        viewController.tableView.deselectAll(nil)
        XCTAssertTrue(viewController.handleKeyDown(
            makeFunctionKeyEvent(keyCode: 98, functionKey: NSF7FunctionKey)
        ))
        let newFolder = temp.appendingPathComponent("Folder")
        let folderCreated = await waitForFile(at: newFolder, exists: true)
        XCTAssertTrue(folderCreated)
        let editorDeadline = Date().addingTimeInterval(2)
        while inlineRenameField(in: viewController.tableView) == nil, Date() < editorDeadline {
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        let field = try XCTUnwrap(inlineRenameField(in: viewController.tableView))
        field.stringValue = "Vollmachten"

        // Enter on a taken name names the conflict and keeps the editor open.
        viewController.renameController.commitRename()
        XCTAssertEqual(presentedNames, ["Vollmachten"])
        XCTAssertEqual(inlineRenameFieldCount(in: viewController.tableView), 1)

        // Focus loss while the alert is up must not re-enter the commit.
        viewController.renameController.controlTextDidEndEditing(
            Notification(name: NSControl.textDidEndEditingNotification)
        )
        XCTAssertEqual(presentedNames.count, 1)
        try XCTUnwrap(completions.first)()
        XCTAssertEqual(inlineRenameFieldCount(in: viewController.tableView), 1)

        // A click-away with the taken name still in the field alerts again and
        // leaves the editor in place instead of wedging over the row.
        viewController.renameController.controlTextDidEndEditing(
            Notification(name: NSControl.textDidEndEditingNotification)
        )
        XCTAssertEqual(presentedNames, ["Vollmachten", "Vollmachten"])
        try XCTUnwrap(completions.last)()
        XCTAssertEqual(inlineRenameFieldCount(in: viewController.tableView), 1)
        XCTAssertTrue(FileManager.default.fileExists(atPath: newFolder.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: existing.path))

        // Escape still discards the new folder.
        viewController.renameController.cancelRename()
        let folderRemoved = await waitForFile(at: newFolder, exists: false)
        XCTAssertTrue(folderRemoved)
        XCTAssertEqual(inlineRenameFieldCount(in: viewController.tableView), 0)
        XCTAssertTrue(FileManager.default.fileExists(atPath: existing.path))
    }
}
