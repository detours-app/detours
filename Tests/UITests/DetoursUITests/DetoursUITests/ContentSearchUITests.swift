import XCTest

final class ContentSearchUITests: BaseUITest {
    private var field: XCUIElement { app.textFields["contentSearchField"] }
    private var panel: XCUIElement { app.windows.containing(.textField, identifier: "contentSearchField").firstMatch }
    private var result: XCUIElement { panel.descendants(matching: .any).matching(identifier: "contentSearchResult").firstMatch }

    private func open() {
        pressCharKey("f", modifiers: [.command, .shift])
        XCTAssertTrue(field.waitForExistence(timeout: 5))
    }

    private func search() {
        app.typeText("target")
        XCTAssertTrue(result.waitForExistence(timeout: 5))
    }

    private func launchRemote(_ state: String) {
        app.terminate()
        app.launchEnvironment["DETOURS_UI_TEST_REMOTE"] = state
        app.launch()
        if state == "disconnected" {
            XCTAssertTrue(app.leftPaneOutlineView.waitForExistence(timeout: 5))
        } else {
            XCTAssertTrue(waitForRow(named: "FolderB", timeout: 5))
        }
    }

    func testLocalSearchOpensRevealsAndRestores() throws {
        open()
        search()
        let first = result.label
        pressCharKey("c", modifiers: .command)
        XCTAssertTrue(panel.staticTexts["Path copied"].waitForExistence(timeout: 3))
        pressKey(.escape)
        XCTAssertTrue(waitForCondition { !self.field.exists })
        open()
        XCTAssertEqual(field.value as? String, "target")
        XCTAssertEqual(result.label, first)
        let second = panel.descendants(matching: .any).matching(identifier: "contentSearchResult").element(boundBy: 1)
        XCTAssertTrue(second.waitForExistence(timeout: 3))
        let name = second.label.contains("unique-in-B.txt") ? "unique-in-B.txt" : "zz-target.txt"
        second.click()
        XCTAssertTrue(field.exists)
        second.doubleClick()
        XCTAssertTrue(waitForCondition { !self.field.exists })
        app.activate()
        open()
        pressKey(.rightArrow)
        pressCharKey("c", modifiers: .command)
        XCTAssertTrue(panel.staticTexts["Path copied"].waitForExistence(timeout: 3))
        pressCharKey("a", modifiers: .command)
        pressCharKey("v", modifiers: .command)
        XCTAssertTrue(waitForCondition { (self.field.value as? String)?.hasSuffix("/" + name) == true })
        outlineRow(named: "FolderB").coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.5)).doubleClick()
        XCTAssertTrue(waitForRow(named: "unique-in-B.txt", timeout: 4))
        XCTAssertTrue(field.exists)
        open()
        XCTAssertTrue(panel.staticTexts["In FolderB"].waitForExistence(timeout: 3))
        search()
        pressKey(.return, modifiers: .command)
        XCTAssertTrue(waitForCondition { self.selectedRowName() == "unique-in-B.txt" })
        open()
        XCTAssertTrue(result.waitForExistence(timeout: 3))
        pressKey(.return)
        XCTAssertTrue(waitForCondition { !self.field.exists })
        app.activate()
    }

    func testRemoteSearchRevealsAndOffersReconnect() throws {
        launchRemote("connected")
        for appearance in ["light", "dark"] {
            try applyAppearanceSettings(theme: appearance, fontSize: 13, density: "compact")
            open()
            XCTAssertTrue(panel.staticTexts["contentSearchHost"].waitForExistence(timeout: 3))
            if appearance == "light" { search() }
            XCTAssertTrue(result.waitForExistence(timeout: 3))
            let window = app.windows["Detours"].firstMatch
            XCTAssertGreaterThanOrEqual(panel.frame.minY, window.frame.minY + 12, "Panel \(panel.frame), window \(window.frame)")
            attachScreenshot("find-in-files-" + appearance, of: panel)
            if appearance == "light" { pressKey(.escape) }
        }
        if !result.label.contains("unique-in-B.txt") {
            let second = panel.descendants(matching: .any).matching(identifier: "contentSearchResult").element(boundBy: 1)
            XCTAssertTrue(second.waitForExistence(timeout: 3))
            pressKey(.downArrow)
            pressKey(.downArrow)
        }
        pressKey(.return, modifiers: .command)
        XCTAssertTrue(waitForCondition { self.selectedRowName() == "unique-in-B.txt" })
        pressKey(.leftArrow, modifiers: .command)
        XCTAssertTrue(waitForCondition { self.selectedRowName() == "FolderB" })
        XCTAssertEqual(try requestRemotePaneState().displayedLocation, "/")
        pressKey(.rightArrow, modifiers: .command)
        XCTAssertTrue(waitForRow(named: "unique-in-B.txt", timeout: 4))
        XCTAssertEqual(try requestRemotePaneState().displayedLocation, "/FolderB")
        try verifyStreamingAndRemoteKeys()
        launchRemote("disconnected")
        if try !requestRemotePaneState().activePane { pressKey(.tab) }
        let pending = try requestRemotePaneState()
        XCTAssertTrue(pending.activePane)
        XCTAssertEqual(pending.displayedLocation, "/", pending.tabLocations.description)
        open()
        XCTAssertTrue(panel.staticTexts["contentSearchHost"].exists, panel.debugDescription)
        XCTAssertTrue(panel.buttons["Reconnect to UITest Server"].waitForExistence(timeout: 3))
        XCTAssertFalse(result.exists)
    }

    private func verifyStreamingAndRemoteKeys() throws {
        app.launchEnvironment["DETOURS_UI_TEST_REMOTE_BOTH_PANES"] = "1"
        launchRemote("connected")
        let hold = uiTestControlRootURL.appendingPathComponent("hold-content-results")
        try Data().write(to: hold)
        defer { try? FileManager.default.removeItem(at: hold) }
        open()
        search()
        let filename = result.label.contains("unique-in-B.txt") ? "unique-in-B.txt" : "zz-target.txt"
        let status = panel.staticTexts["contentSearchStatus"]
        XCTAssertTrue(waitForCondition { (status.value as? String ?? status.label).contains("so far") })
        pressCharKey("c", modifiers: .command)
        XCTAssertTrue(panel.staticTexts["Path copied"].waitForExistence(timeout: 3))
        for (pane, x) in [(app.leftPaneOutlineView, 0.08), (app.rightPaneOutlineView, 0.90)] {
            let row = pane.outlineRows.containing(.staticText, identifier: "FolderB").firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 3))
            row.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.5)).doubleClick()
            XCTAssertTrue(pane.staticTexts["unique-in-B.txt"].waitForExistence(timeout: 3))
            XCTAssertTrue(result.exists)
        }
        field.click()
        pressKey(.return, modifiers: .command)
        XCTAssertTrue(waitForCondition { !self.field.exists })
        let destination = app.rightPaneOutlineView.outlineRows.containing(.staticText, identifier: filename).firstMatch
        XCTAssertTrue(waitForCondition { destination.exists && destination.isSelected })
        app.launchEnvironment["DETOURS_UI_TEST_REMOTE_BOTH_PANES"] = nil
    }

    func testQuickOpenRowAndFolderMenuStartSearch() throws {
        for action in ["return", "click", "shortcut"] {
            openQuickNavForKeyboardInput()
            app.typeText("target")
            let row = app.buttons["quickNavContentSearch"]
            XCTAssertTrue(row.waitForExistence(timeout: 4))
            if action == "click" {
                row.click()
            } else if action == "shortcut" {
                open()
            } else {
                for _ in 0..<10 {
                    if app.staticTexts["↵ Search inside files"].exists { break }
                    pressKey(.downArrow)
                }
                XCTAssertTrue(app.staticTexts["↵ Search inside files"].exists)
                pressKey(.return)
            }
            XCTAssertTrue(result.waitForExistence(timeout: 5))
            XCTAssertEqual(field.value as? String, "target")
            pressKey(.escape)
        }
        for remote in [false, true] {
            if remote { launchRemote("connected") }
            outlineRow(named: "FolderB").staticTexts["FolderB"].rightClick()
            app.menuItems["findInsideFolder:"].click()
            XCTAssertTrue(field.waitForExistence(timeout: 3))
            XCTAssertTrue(panel.staticTexts["In FolderB"].exists)
            search()
            XCTAssertTrue(result.label.contains("unique-in-B.txt"))
            pressKey(.escape)
        }
    }
}
