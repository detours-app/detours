import XCTest

/// Opens Detours the way a person does, without the test folders that switch session restore off.
final class SessionRestoreUITests: XCTestCase {
    private let app = DetoursUITestApp.make()

    func testTabsSelectionAndExpandedFolderReturnAfterQuitting() throws {
        let control = ProcessInfo.processInfo.environment["DETOURS_QUALIFICATION_UI_CONTROL_ROOT"] ?? ""
        guard control.contains("/restore-") else {
            throw XCTSkip("This check changes the saved workspace, so it needs a run named restore-")
        }
        continueAfterFailure = false
        app.launch()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 10))

        let left = app.outlines.matching(identifier: "fileListOutlineView").element(boundBy: 0)
        left.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).click()
        app.typeKey("t", modifierFlags: .command)
        app.buttons.matching(identifier: "homeButton").firstMatch.click()
        open("Projects", in: left)
        open("acme-corp", in: left)
        row("invoices", in: left).click()
        app.typeKey(.rightArrow, modifierFlags: [])
        row("Meeting-Notes.md", in: left).click()
        let before = snapshot("Before quitting", of: left)

        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 10), "Detours should quit")
        app.launch()
        XCTAssertTrue(row("Meeting-Notes.md", in: left).waitForExistence(timeout: 10), "The tab should reopen")
        XCTAssertTrue(waitForRows(before.rows, in: left), "The expanded folder should reopen")
        let after = snapshot("After opening again", of: left)

        XCTAssertEqual(after.rows, before.rows)
        XCTAssertEqual(after.selected, before.selected)
        XCTAssertEqual(before.selected, ["Meeting-Notes.md"])
        app.typeKey("w", modifierFlags: .command)
        app.typeKey("q", modifierFlags: .command)
    }

    private func row(_ name: String, in outline: XCUIElement) -> XCUIElement {
        outline.outlineRow(withStaticText: name).staticTexts[name]
    }

    private func open(_ name: String, in outline: XCUIElement) {
        XCTAssertTrue(row(name, in: outline).waitForExistence(timeout: 10), "\(name) should be listed")
        row(name, in: outline).doubleClick()
    }

    private func names(in outline: XCUIElement, selectedOnly: Bool = false) -> [String] {
        outline.outlineRows.allElementsBoundByIndex
            .filter { !selectedOnly || $0.isSelected }
            .compactMap { $0.staticTexts.firstMatch.value as? String }
    }

    private func waitForRows(_ expected: [String], in outline: XCUIElement) -> Bool {
        let deadline = Date().addingTimeInterval(10)
        while Date() < deadline {
            if names(in: outline) == expected { return true }
        }
        return false
    }

    private func snapshot(_ title: String, of outline: XCUIElement) -> (rows: [String], selected: [String]) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = title
        picture.lifetime = .keepAlways
        add(picture)
        return (names(in: outline), names(in: outline, selectedOnly: true))
    }
}
