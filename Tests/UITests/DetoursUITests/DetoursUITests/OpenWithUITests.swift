import AppKit
import XCTest

final class OpenWithUITests: BaseUITest {
    private let editorPath = "/Applications/Redmargin.app"

    private struct Source: Decodable {
        let name: String
        let path: String
        let hostID: UUID?
        let isDirectory: Bool
    }

    private struct Record: Decodable {
        let application: String
        let sources: [Source]
        let urls: [String]
        let route: String
    }

    override func configureLaunchEnvironment(_ environment: inout [String: String]) {
        environment["DETOURS_UI_TEST_RECORD_OPENS"] = "1"
    }

    func testMultipleDocumentsUseMenuAndOtherPicker() throws {
        try applyAppearanceSettings(theme: "light", fontSize: 13, density: "compact")
        selectRow(named: "file1.txt")
        XCUIElement.perform(withKeyModifiers: .command) { self.outlineRow(named: "file2.txt").staticTexts["file2.txt"].click() }
        XCTAssertEqual(try requestRemotePaneState().selectedLocations.count, 2)
        try openSubmenu(on: "file1.txt")
        capture("multiple-documents-menu")
        try chooseEditor(named: "TextEdit")
        try assertLocalRecord(count: 1, names: ["file1.txt", "file2.txt"], application: "/System/Applications/TextEdit.app")

        try openOther(on: "file1.txt", message: "Choose an application to open 2 items")
        capture("multiple-documents-picker")
        app.windows.buttons["Cancel"].firstMatch.click()
        XCTAssertEqual(try records().count, 1)
        try openOther(on: "file1.txt", message: "Choose an application to open 2 items")
        try chooseApplication(at: editorPath)
        try assertLocalRecord(count: 2, names: ["file1.txt", "file2.txt"])
    }

    func testLocalFolderUsesMenuAndOtherPicker() throws {
        selectRow(named: "FolderA")
        try openSubmenu(on: "FolderA")
        capture("local-folder-menu")
        try chooseEditor()
        try assertLocalRecord(count: 1, names: ["FolderA"])
        XCTAssertEqual(try requestRemotePaneState().displayedLocation, uiTestRootURL.path)
        XCTAssertTrue(try XCTUnwrap(records().last).sources[0].isDirectory)
        try openOther(on: "FolderA", message: "Choose an application to open \"FolderA\"")
        capture("local-folder-picker")
        try chooseApplication(at: editorPath)
        try assertLocalRecord(count: 2, names: ["FolderA"])

        XCUIElement.perform(withKeyModifiers: .command) {
            self.outlineRow(named: "FolderB").staticTexts["FolderB"].click()
            self.outlineRow(named: "file1.txt").staticTexts["file1.txt"].click()
        }
        try openOther(on: "FolderA", message: "Choose an application to open 3 items")
        try chooseApplication(at: editorPath)
        try assertLocalRecord(count: 3, names: ["FolderA", "FolderB", "file1.txt"])
        relaunchWithoutOpeningRecorder()
        selectRow(named: "FolderA")
        pressKey(.return)
        XCTAssertTrue(waitForRow(named: "SubfolderA1", timeout: 3), "Ordinary Open should enter the folder")
    }

    func testRemoteFolderUsesNativeEditorFolderURL() throws {
        app.terminate()
        app.launchEnvironment["DETOURS_UI_TEST_REMOTE"] = "connected"
        app.launch()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(waitForControlSeamReady())
        XCTAssertTrue(waitForRow(named: "FolderB", timeout: 5))
        try applyAppearanceSettings(theme: "dark", fontSize: 13, density: "compact")
        selectRow(named: "FolderB")
        let before = try requestRemotePaneState().displayedLocation
        try openSubmenu(on: "FolderB")
        capture("remote-folder-menu")
        try chooseEditor()
        XCTAssertTrue(waitForCondition { (try? self.records().count) == 1 })
        let record = try XCTUnwrap(records().last)
        XCTAssertEqual(record.application, editorPath)
        XCTAssertEqual(record.route, "nativeRemote")
        XCTAssertEqual(record.sources.count, 1)
        let source = try XCTUnwrap(record.sources.first)
        XCTAssertTrue(source.isDirectory)
        XCTAssertNotNil(source.hostID)
        let native = try XCTUnwrap(URLComponents(string: try XCTUnwrap(record.urls.first)))
        let query = Dictionary(uniqueKeysWithValues: (native.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        XCTAssertEqual(native.scheme, "redmargin")
        XCTAssertEqual(query["kind"], "folder")
        XCTAssertEqual(query["path"], source.path)
        XCTAssertEqual(query["host"], "uitest@localhost")
        XCTAssertEqual(try requestRemotePaneState().displayedLocation, before)
        try openOther(on: "FolderB", message: "Choose an application to open \"FolderB\"")
        try chooseApplication(at: "/System/Applications/TextEdit.app")
        let error = app.staticTexts.matching(NSPredicate(
            format: "value CONTAINS %@ OR label CONTAINS %@", "Remote folders require", "Remote folders require"
        )).firstMatch
        let errorShown = error.waitForExistence(timeout: 3)
        let openingRecords = try records()
        XCTAssertTrue(errorShown, "Remote folder error; applications=\(openingRecords.map(\.application));"
            + " text=\(app.windows.staticTexts.allElementsBoundByIndex.map { $0.value as? String ?? $0.label })")
        capture("remote-folder-unsupported-application")
        pressKey(.return)
        XCTAssertTrue(error.doesNotExistOrWait(timeout: 3))
        XCTAssertEqual(try records().count, 1)
        XCTAssertEqual(try requestRemotePaneState().displayedLocation, before)
        relaunchWithoutOpeningRecorder()
        selectRow(named: "FolderB")
        pressKey(.return)
        XCTAssertTrue(waitForRow(named: "SubfolderB1", timeout: 3))
    }

    private func openSubmenu(on name: String) throws {
        outlineRow(named: name).staticTexts[name].rightClick()
        let item = app.menuItems["Open With"]
        XCTAssertTrue(item.waitForExistence(timeout: 2))
        XCTAssertTrue(item.isEnabled)
        item.hover()
        XCTAssertTrue(app.menuItems["Other..."].waitForExistence(timeout: 2))
    }

    private func relaunchWithoutOpeningRecorder() {
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "DETOURS_UI_TEST_RECORD_OPENS")
        app.launch()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(waitForControlSeamReady())
    }

    private func chooseEditor(named name: String = "Redmargin") throws {
        let submenu = app.menus.containing(.menuItem, identifier: "Other...").firstMatch
        let editor = submenu.menuItems.matching(NSPredicate(format: "title BEGINSWITH[c] %@", name)).firstMatch
        XCTAssertTrue(editor.waitForExistence(timeout: 2), "The installed application should be listed: \(name)")
        XCTAssertTrue(editor.isEnabled)
        editor.hover()
        capture("highlighted-application-menu")
        editor.click()
    }

    private func openOther(on name: String, message: String) throws {
        try openSubmenu(on: name)
        app.menuItems["Other..."].click()
        XCTAssertTrue(app.staticTexts[message].waitForExistence(timeout: 3), "The native picker should describe the original selection")
    }

    private func chooseApplication(at path: String) throws {
        pressCharKey("g", modifiers: [.command, .shift])
        let sheet = app.sheets.firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 2), "Go to Folder should be ready")
        let field = sheet.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 2), "Go to Folder needs its path field: \(sheet.debugDescription)")
        field.click()
        pressCharKey("a", modifiers: .command)
        app.typeText(path)
        pressKey(.return)
        let open = app.windows.buttons["Open"].firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 3))
        XCTAssertTrue(waitForCondition { open.isEnabled })
        open.click()
    }

    private func records() throws -> [Record] {
        let url = uiTestControlRootURL.appendingPathComponent(".detours-open-with-history.json")
        if !FileManager.default.fileExists(atPath: url.path) { return [] }
        return try JSONDecoder().decode([Record].self, from: Data(contentsOf: url))
    }

    private func assertLocalRecord(count: Int, names: [String], application: String? = nil) throws {
        let dispatched = waitForCondition { (try? self.records().count) == count }
        let recordedCount = try records().count
        XCTAssertTrue(dispatched, "Open With count \(count); recorded=\(recordedCount);"
            + " windows=\(app.windows.allElementsBoundByIndex.map(\.title))")
        let record = try XCTUnwrap(records().last)
        XCTAssertEqual(record.route, "local")
        XCTAssertEqual(record.application, application ?? editorPath)
        XCTAssertEqual(record.sources.map(\.name), names)
        XCTAssertEqual(record.sources.map(\.path), names.map { uiTestRootURL.appendingPathComponent($0).path })
        XCTAssertEqual(record.urls.compactMap { URL(string: $0)?.path }, record.sources.map(\.path))
        XCTAssertTrue(record.sources.allSatisfy { $0.hostID == nil })
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
