import XCTest

/// Searches inside files on two real servers through the panel. The run ID must begin with search-live-.
/// web-server is the clip's sample server. detours-windows needs sample files in detours-accept.
final class ContentSearchLiveUITests: BaseUITest {
    private var field: XCUIElement { app.textFields["contentSearchField"] }
    private var panel: XCUIElement { app.windows.containing(.textField, identifier: "contentSearchField").firstMatch }
    private var results: XCUIElementQuery { panel.descendants(matching: .any).matching(identifier: "contentSearchResult") }
    private var status: String {
        let text = panel.staticTexts["contentSearchStatus"]
        return text.value as? String ?? text.label
    }

    override func setUpWithError() throws {
        try super.setUpWithError()
        guard uiTestControlRootURL.path.contains("/search-live-") else {
            throw XCTSkip("Needs a run named search-live- and both sample servers")
        }
    }

    func testLinuxServerSearchSurvivesALostConnection() throws {
        try connect(to: "web-server", home: "/home/")
        try quickOpen("taskflow")
        XCTAssertTrue(waitForCondition(timeout: 10) { (try? self.location())?.hasSuffix("/taskflow") == true })

        search("notice period")
        XCTAssertTrue(waitForCondition(timeout: 20) { self.status.hasPrefix("3 matching files ·") }, status)
        let found = results.allElementsBoundByIndex.map(\.label)
        for (name, position) in [("Hosting agreement.pdf", "page 2"), ("Support contract.docx", "1 match"), ("Renewals.xlsx", "sheet Suppliers")] {
            XCTAssertTrue(found.contains { $0.contains(name) && $0.contains(position) }, "\(name) in \(found)")
        }
        attachScreenshot("live-linux", of: panel)
        let first = found.first ?? ""
        pressKey(.return)
        XCTAssertTrue(waitForCondition(timeout: 10) { (try? self.location())?.hasSuffix("/taskflow/docs") == true })
        XCTAssertTrue(waitForCondition(timeout: 10) {
            ((try? self.requestRemotePaneState())?.selectedLocations ?? []).contains { first.contains(($0 as NSString).lastPathComponent) }
        }, "The found file should be selected")

        // A new folder tells the script beside this run to cut the connection 12 seconds later, for 25 seconds.
        pressF7Key()
        XCTAssertTrue(waitForCondition { (try? self.requestRemotePaneState().firstResponderDescription) == "NSTextView" })
        pressKey(.return)
        search("notice period")
        XCTAssertTrue(waitForCondition(timeout: 20) { self.status.hasPrefix("3 matching files ·") }, status)
        let reconnect = panel.buttons["Reconnect"]
        XCTAssertTrue(reconnect.waitForExistence(timeout: 60), "A lost connection should offer to reconnect. \(status)")
        XCTAssertEqual(results.count, 3, "The results should remain")
        attachScreenshot("live-disconnected", of: panel)
        Thread.sleep(forTimeInterval: 27)
        if reconnect.exists { reconnect.click() }
        XCTAssertTrue(reconnect.waitForNonExistence(timeout: 30), status)
        field.click()
        pressCharKey("r", modifiers: .command)
        XCTAssertTrue(waitForCondition(timeout: 30) { self.status.hasPrefix("3 matching files ·") }, status)
    }

    func testWindowsServerSearchFromHome() throws {
        try connect(to: "detours-windows", home: "/C:/Users/")
        search("notice period")
        XCTAssertTrue(waitForCondition(timeout: 50) { self.status.contains("matching files ·") }, status)
        attachScreenshot("live-windows", of: panel)
        print("LIVE Windows status \(status)")
        XCTAssertTrue(status.hasPrefix("17 matching files ·"), status)
        pressKey(.return)
        XCTAssertTrue(waitForCondition(timeout: 15) { (try? self.location())?.contains("/detours-accept/found") == true })
    }

    private func connect(to server: String, home: String) throws {
        try applyAppearanceSettings(theme: "dark", fontSize: 13, density: "comfortable")
        app.leftPaneOutlineView.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).click()
        pressCharKey("k", modifiers: .command)
        XCTAssertTrue(app.sheets.firstMatch.waitForExistence(timeout: 5))
        app.typeText(server)
        pressKey(.return)
        // Both keys were compared with the servers' own before this run.
        let trust = app.sheets.buttons["Trust Server"].firstMatch
        if trust.waitForExistence(timeout: 6) { trust.click() }
        XCTAssertTrue(waitForCondition(timeout: 30) { (try? self.location())?.hasPrefix(home) == true })
    }

    private func quickOpen(_ name: String) throws {
        pressCharKey("p", modifiers: .command)
        app.typeText(name)
        XCTAssertTrue(app.staticTexts["quickNavResultPath"].firstMatch.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        pressKey(.return)
    }

    private func search(_ phrase: String) {
        pressCharKey("f", modifiers: [.command, .shift])
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        pressCharKey("a", modifiers: .command)
        app.typeText(phrase)
        pressKey(.return)
        XCTAssertTrue(results.firstMatch.waitForExistence(timeout: 40), status)
    }

    private func location() throws -> String? {
        try requestRemotePaneState().displayedLocation
    }
}
