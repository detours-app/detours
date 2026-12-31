import XCTest

final class CopyDestinationUITests: BaseUITest {
    func testMoveIntoNewFolderAfterTab() throws {
        let name = "move-" + UUID().uuidString + ".txt"
        let folder = "created-" + String(UUID().uuidString.prefix(8))
        try performFixtureMutation(action: "write", relativePath: name, contents: "move me")
        try navigatePaneToFixtureRoot(paneIndex: 1, pane: "right")
        let source = app.rightPaneOutlineView.outlineRow(withStaticText: name)
        XCTAssertTrue(source.waitForExistence(timeout: 5))
        source.staticTexts[name].click()

        let left = app.leftPaneOutlineView
        left.outlineRow(withStaticText: "FolderA").staticTexts["FolderA"].doubleClick()
        let marker = left.outlineRow(withStaticText: "alpha-file.txt")
        XCTAssertTrue(marker.waitForExistence(timeout: 5))
        marker.staticTexts["alpha-file.txt"].click()
        pressF7Key()
        XCTAssertTrue(waitForCondition(timeout: 5) {
            (try? self.requestRemotePaneState(pane: "left").firstResponderDescription) == "NSTextView"
        })
        app.typeText(folder)
        app.typeKey(.return, modifierFlags: [])
        let destination = uiTestRootURL.appendingPathComponent("FolderA/" + folder)
        XCTAssertTrue(waitForCondition(timeout: 5) {
            guard let state = try? self.requestRemotePaneState(pane: "left") else { return false }
            return state.selectedLocations.contains(destination.path) && state.focus == "fileList"
                && !state.refreshInFlight && !state.operationRunning
        })
        app.typeKey(.tab, modifierFlags: [])
        app.typeKey(XCUIKeyboardKey.F6, modifierFlags: [])
        let result = destination.appendingPathComponent(name)
        XCTAssertTrue(waitForCondition(timeout: 5) {
            guard let state = try? self.requestRemotePaneState(pane: "left") else { return false }
            return state.selectedLocations.contains(result.path) && !state.operationRunning
        })
        XCTAssertEqual(try Data(contentsOf: result), Data("move me".utf8))
        XCTAssertFalse(FileManager.default.fileExists(atPath: uiTestRootURL.appendingPathComponent(name).path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: uiTestRootURL.appendingPathComponent("FolderA/" + name).path))
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "F6 moved the file into the new folder"
        capture.lifetime = .keepAlways
        add(capture)
        try performFixtureMutation(action: "remove", relativePath: "FolderA/" + folder)
    }

    func testRepeatedCrossPaneCopyUsesSelectedFileParent() throws {
        try navigatePaneToFixtureRoot(paneIndex: 1, pane: "right")
        let right = app.rightPaneOutlineView
        let folder = right.outlineRow(withStaticText: "FolderA")
        XCTAssertTrue(folder.waitForExistence(timeout: 3))
        folder.disclosureTriangles.firstMatch.click()
        let target = right.outlineRow(withStaticText: "alpha-file.txt")
        XCTAssertTrue(target.waitForExistence(timeout: 3))
        target.staticTexts["alpha-file.txt"].click()

        for name in ["file1.txt", "file2.txt"] {
            let source = app.leftPaneOutlineView.outlineRow(withStaticText: name)
            XCTAssertTrue(source.waitForExistence(timeout: 3))
            source.staticTexts[name].click()
            pressF5Key()
            let expected = uiTestRootURL.appendingPathComponent("FolderA/\(name)")
            XCTAssertTrue(waitForCondition(timeout: 5) {
                guard let state = try? self.requestRemotePaneState(pane: "right") else { return false }
                return state.selectedLocations.contains(expected.path)
                    && !state.refreshInFlight && !state.operationRunning
                    && state.operationPendingCount == 0
            }, "Cross-pane copy must select its result inside FolderA: \(name)")
            XCTAssertEqual(try Data(contentsOf: expected), try Data(contentsOf: uiTestRootURL.appendingPathComponent(name)))
            XCTAssertFalse(app.dialogs.firstMatch.exists)
        }
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "Repeated copies stay in expanded FolderA"
        capture.lifetime = .keepAlways
        add(capture)
        try performFixtureMutation(action: "remove", relativePath: "FolderA/file1.txt")
        try performFixtureMutation(action: "remove", relativePath: "FolderA/file2.txt")
    }
}
