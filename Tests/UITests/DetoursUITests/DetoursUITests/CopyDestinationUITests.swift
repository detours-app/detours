import XCTest

final class CopyDestinationUITests: BaseUITest {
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
