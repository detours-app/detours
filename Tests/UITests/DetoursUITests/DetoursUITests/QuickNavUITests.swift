import CoreGraphics
import XCTest

final class QuickNavUITests: BaseUITest {
    private var field: XCUIElement { app.textFields["quickNavSearchField"] }
    private var panel: XCUIElement { app.windows.containing(.textField, identifier: "quickNavSearchField").firstMatch }

    func testArrowKeysMoveSelectedResultWithHardwareFlags() throws {
        openWithKeys()
        app.typeText("Folder")
        XCTAssertTrue(panel.staticTexts["FolderA"].waitForExistence(timeout: 5))
        XCTAssertTrue(panel.staticTexts["FolderB"].waitForExistence(timeout: 5))
        let firstPath = try XCTUnwrap(selectedResultPath())
        let hardwareFlags: [CGEventFlags] = [.maskNumericPad, [.maskNumericPad, .maskSecondaryFn], []]
        for flags in hardwareFlags {
            postArrowDownKeyEvent(modifiers: flags)
            let moved = waitForCondition { self.selectedResultPath() != firstPath }
            let diagnostic = try String(contentsOf: uiTestControlRootURL.appendingPathComponent(".detours-quick-nav-key.json"),
                                        encoding: .utf8)
            XCTAssertTrue(moved, "Down must select the next result with flags \(flags.rawValue): \(diagnostic)")
            XCTAssertNotNil(selectedResultPath())
            assertQuery("Folder")
            attachScreenshot("command-p-arrow-down-\(flags.rawValue)", of: panel)
            postArrowUpKeyEvent(modifiers: flags)
            XCTAssertTrue(waitForCondition { self.selectedResultPath() == firstPath },
                          "Up must restore the first result with flags \(flags.rawValue)")
        }
        pressKey(.escape)
        XCTAssertTrue(waitForCondition { !self.field.exists })
    }

    func testControlRUsesQueryAndEscapeRestoresDraft() throws {
        openWithKeys()
        app.typeText("FolderA")
        assertQuery("FolderA")
        pressKey(.escape)
        XCTAssertTrue(waitForCondition { !self.field.exists })

        openWithKeys()
        pressCharKey("r", modifiers: .control)
        assertQuery("")
        XCTAssertTrue(panel.staticTexts["FolderA"].waitForExistence(timeout: 3))
        app.typeText("folder")
        pressKey(.upArrow)
        pressKey(.downArrow)
        assertQuery("folder")
        pressKey(.return)
        assertQuery("FolderA")
        XCTAssertTrue(panel.exists, "Using a query should leave Quick Open open")
        XCTAssertTrue(rowExists(named: "FolderB"), "Using history must not navigate the pane")

        replaceQuery("FolderB")
        XCTAssertTrue(panel.staticTexts["FolderB"].waitForExistence(timeout: 5))
        pressKey(.downArrow)
        let selectedBefore = try XCTUnwrap(selectedResultPath(), "A destination should remain selected")
        pressKey(.leftArrow, modifiers: .command)
        pressKey(.rightArrow, modifiers: .shift)
        pressCharKey("r", modifiers: .control)
        try assertEditorSelection(phase: "history-entry", query: "FolderB", location: 0, length: 1)
        assertQuery("")
        app.typeText("no-such-previous-query")
        XCTAssertTrue(panel.staticTexts["No previous searches match “no-such-previous-query”"].waitForExistence(timeout: 3))
        pressCharKey("r", modifiers: .control)
        assertQuery("no-such-previous-query")
        pressKey(.escape)
        assertQuery("FolderB")
        XCTAssertEqual(selectedResultPath(), selectedBefore)
        try assertEditorSelection(phase: "restored", query: "FolderB", location: 0, length: 1)
        pressCharKey("x", modifiers: .shift)
        assertQuery("XolderB")
        pressKey(.escape)
        XCTAssertTrue(waitForCondition { !self.field.exists })

        app.terminate()
        app.launch()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 5))
        openWithKeys()
        pressCharKey("r", modifiers: .control)
        XCTAssertTrue(panel.staticTexts["XolderB"].waitForExistence(timeout: 3), "Query history should survive restart")
        pressKey(.escape)
        pressKey(.escape)
    }

    func testCommandCCopiesPathAndSelectedSearchText() throws {
        openWithKeys()
        app.typeText("unique-in-B")
        XCTAssertTrue(panel.staticTexts["unique-in-B.txt"].waitForExistence(timeout: 5))
        pressKey(.rightArrow)
        pressCharKey("c", modifiers: .command)
        assertQuery("unique-in-B")
        XCTAssertTrue(panel.staticTexts["Path copied"].waitForExistence(timeout: 3))
        pressCharKey("a", modifiers: .command)
        pressCharKey("v", modifiers: .command)
        assertQuery(uiTestRootURL.appendingPathComponent("FolderB/unique-in-B.txt").path)
        XCTAssertTrue(panel.exists)

        replaceQuery("FolderB")
        XCTAssertTrue(panel.staticTexts["FolderB"].waitForExistence(timeout: 5))
        pressCharKey("a", modifiers: .command)
        pressCharKey("c", modifiers: .command)
        app.typeText("replacement")
        pressCharKey("a", modifiers: .command)
        pressCharKey("v", modifiers: .command)
        assertQuery("FolderB")
        pressCharKey("r", modifiers: .control)
        replaceQuery("history text")
        pressCharKey("a", modifiers: .command)
        pressCharKey("c", modifiers: .command)
        app.typeText("other")
        pressCharKey("a", modifiers: .command)
        pressCharKey("v", modifiers: .command)
        assertQuery("history text")
        pressKey(.escape)
        pressKey(.escape)
    }

    func testPanelHasPathUnderlinesWithoutScopeHeaderOrTabCompletion() throws {
        for remote in [false, true] {
            if remote {
                app.terminate()
                app.launchEnvironment["DETOURS_UI_TEST_REMOTE"] = "connected"
                app.launch()
                XCTAssertTrue(waitForRow(named: "FolderA", timeout: 5))
            }
            for appearance in ["light", "dark"] {
                try applyAppearanceSettings(theme: appearance, fontSize: 13, density: "compact")
                openWithKeys()
                XCTAssertFalse(app.staticTexts["quickNavScopeHeader"].exists)
                app.typeText("folder")
                XCTAssertTrue(panel.staticTexts["FolderB"].waitForExistence(timeout: 5))
                XCTAssertTrue(panel.staticTexts.matching(identifier: "quickNavResultPath").count >= 2)
                XCTAssertEqual(!panel.staticTexts.matching(identifier: "quickNavHostBadge").allElementsBoundByIndex.isEmpty, remote)
                XCTAssertTrue(panel.staticTexts["⌘C copy path"].exists)
                XCTAssertTrue(panel.staticTexts["⌃R search history"].exists)
                XCTAssertTrue(panel.staticTexts["Esc close"].exists)
                XCTAssertFalse(panel.staticTexts["⇥ autocomplete"].exists)
                attachScreenshot("command-p-\(remote ? "remote" : "local")-\(appearance)", of: panel)
                pressKey(.tab)
                assertQuery("folder")
                field.click()
                pressKey(.escape)
                XCTAssertTrue(waitForCondition { !self.field.exists })
            }
        }
    }

    private func openWithKeys() {
        pressCharKey("p", modifiers: .command)
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Command-P should focus its query field")
        XCTAssertTrue(field.isHittable)
    }

    private func replaceQuery(_ query: String) {
        pressCharKey("a", modifiers: .command)
        app.typeText(query)
        assertQuery(query)
    }

    private func assertQuery(_ query: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(waitForCondition { self.field.value as? String == query },
                      "Expected query \(query), got \(field.value as? String ?? "missing")", file: file, line: line)
    }

    private func selectedResultPath() -> String? {
        let rows = panel.descendants(matching: .any).matching(identifier: "quickNavResultRow").allElementsBoundByIndex
        guard let path = rows.first(where: { $0.isSelected })?.staticTexts["quickNavResultPath"],
              path.exists else { return nil }
        return path.label.isEmpty ? path.value as? String : path.label
    }

    private func assertEditorSelection(phase: String, query: String, location: Int, length: Int) throws {
        let data = try Data(contentsOf: uiTestControlRootURL.appendingPathComponent(".detours-quick-nav-editor.json"))
        let state = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(state["phase"] as? String, phase)
        XCTAssertEqual(state["query"] as? String, query)
        XCTAssertEqual(state["location"] as? Int, location)
        XCTAssertEqual(state["length"] as? Int, length)
    }
}
