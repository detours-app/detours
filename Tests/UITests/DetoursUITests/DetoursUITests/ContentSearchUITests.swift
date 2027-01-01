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

    /// Reads documents beside the results, steps through the matches and closes one layer at a time.
    func testPreviewBesideResultsFindsMatchesAndClosesInLayers() throws {
        let counts = ["Harbour one.txt": 2, "Harbour two.txt": 1]
        for remote in [false, true] {
            // Each launch restores the sample folder, so the documents follow it.
            if remote { launchRemote("connected") }
            try performFixtureMutation(action: "write", relativePath: "Harbour one.txt",
                                       contents: "The harbour light is on.\nA second harbour light is off.\nNothing else here.\n")
            try performFixtureMutation(action: "write", relativePath: "Harbour two.txt", contents: "One harbour light.\n")
            open()
            pressCharKey("a", modifiers: .command)
            app.typeText("harbour light")
            let rows = panel.descendants(matching: .any).matching(identifier: "contentSearchResult")
            XCTAssertTrue(waitForCondition(timeout: 10) { rows.count == 2 })
            let names = try (0..<2).map { index in
                try XCTUnwrap(counts.keys.first { rows.element(boundBy: index).label.contains($0) })
            }
            let place = panel.frame

            pressKey(.downArrow)
            pressCharKey(" ")
            let first = preview(names[0])
            XCTAssertTrue(first.waitForExistence(timeout: 10))
            XCTAssertGreaterThanOrEqual(first.frame.minX, panel.frame.maxX, "The preview covers the results")
            let total = try XCTUnwrap(counts[names[0]])
            XCTAssertTrue(shows("1 of \(total)", in: first))
            attachScreenshot("search-preview-\(remote ? "server" : "mac")", of: nil)

            pressKey(.downArrow)
            let second = preview(names[1])
            XCTAssertTrue(second.waitForExistence(timeout: 10))
            let others = try XCTUnwrap(counts[names[1]])
            XCTAssertTrue(shows("1 of \(others)", in: second))
            if names[0] == "Harbour one.txt" { pressKey(.upArrow) }
            let two = preview("Harbour one.txt")
            XCTAssertTrue(two.waitForExistence(timeout: 10))
            XCTAssertTrue(shows("1 of 2", in: two))
            pressCharKey("g", modifiers: .command)
            XCTAssertTrue(shows("2 of 2", in: two))
            pressCharKey("g", modifiers: .command)
            XCTAssertTrue(shows("1 of 2", in: two), "Next must wrap to the first match")
            pressCharKey("g", modifiers: [.command, .shift])
            XCTAssertTrue(shows("2 of 2", in: two), "Previous must wrap to the last match")
            app.menuBars.menuBarItems["Edit"].click()
            XCTAssertTrue(app.menuItems["Find Previous"].isEnabled)
            app.menuItems["Find Next"].click()
            XCTAssertTrue(shows("1 of 2", in: two))

            pressCharKey("f", modifiers: .command)
            app.typeText("no such words")
            XCTAssertTrue(shows("No matches", in: two))
            pressCharKey("a", modifiers: .command)
            app.typeText("One harbour")
            pressCharKey("f", modifiers: [.command, .shift])
            XCTAssertTrue(two.waitForNonExistence(timeout: 5))
            XCTAssertEqual(field.value as? String, "One harbour")
            XCTAssertTrue(waitForCondition(timeout: 10) { rows.count == 1 && rows.firstMatch.label.contains("Harbour two.txt") })
            XCTAssertEqual(panel.frame, place, "The panel must return to its place")

            pressKey(.downArrow)
            pressCharKey(" ")
            let last = preview("Harbour two.txt")
            XCTAssertTrue(last.waitForExistence(timeout: 10))
            pressKey(.escape)
            XCTAssertTrue(last.waitForNonExistence(timeout: 5))
            XCTAssertTrue(field.exists, "The first Escape closes only the preview")
            XCTAssertEqual(panel.frame, place)
            pressKey(.escape)
            XCTAssertTrue(waitForCondition { !self.field.exists })
        }
    }

    func testEmptySearchNoMatchesAndReturnOnAServer() throws {
        launchRemote("connected")
        try performFixtureMutation(action: "write", relativePath: "FolderB/Harbour three.txt", contents: "One harbour light.\n")
        outlineRow(named: "FolderB").staticTexts["FolderB"].rightClick()
        app.menuItems["findInsideFolder:"].click()
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        app.typeText("harbour light")
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        pressCharKey("a", modifiers: .command)
        pressKey(.delete)
        XCTAssertTrue(waitForCondition { !self.result.exists }, "An empty search must clear the list")
        app.typeText("no such words")
        XCTAssertTrue(shows("No matching files in FolderB", in: panel))
        pressCharKey("a", modifiers: .command)
        app.typeText("harbour light")
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        pressKey(.downArrow)
        pressKey(.return)
        XCTAssertTrue(waitForCondition { !self.field.exists })
        let editor = XCUIApplication(bundleIdentifier: "com.apple.TextEdit")
        let document = editor.windows.matching(NSPredicate(format: "title BEGINSWITH %@", "Harbour three")).firstMatch
        XCTAssertTrue(document.waitForExistence(timeout: 15), "Return must open the server file")
        attachScreenshot("search-return-server", of: nil)
        editor.terminate()
        app.activate()
    }

    private func preview(_ name: String) -> XCUIElement {
        app.windows.matching(NSPredicate(format: "title == %@", name)).firstMatch
    }

    private func shows(_ text: String, in window: XCUIElement) -> Bool {
        window.staticTexts.matching(NSPredicate(format: "label == %@ OR value == %@", text, text))
            .firstMatch.waitForExistence(timeout: 5)
    }
}
