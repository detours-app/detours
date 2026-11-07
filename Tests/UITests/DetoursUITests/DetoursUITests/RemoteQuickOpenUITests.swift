import XCTest

final class RemoteQuickOpenUITests: BaseUITest {
    func testLocalPanelIsReadyWithoutScopeHeader() throws {
        openQuickNav()
        let field = app.textFields["quickNavSearchField"]
        XCTAssertFalse(app.staticTexts["quickNavScopeHeader"].exists)
        app.typeText("FolderB")
        XCTAssertTrue(waitForCondition { field.value as? String == "FolderB" })
        let panel = app.windows.containing(.textField, identifier: "quickNavSearchField").firstMatch
        XCTAssertTrue(panel.staticTexts["FolderB"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["quickNavScopeHeader"].exists)
        pressKey(.escape)
    }
}

final class MultiFileOpenUITests: BaseUITest {
    override func configureLaunchEnvironment(_ environment: inout [String: String]) {
        environment["DETOURS_UI_TEST_RECORD_OPENS"] = "1"
    }

    func testEnterAndCommandOpenDispatchAllSelectedFiles() throws {
        try runQualificationRepetitions(group: "opening") { _ in
            try self.runMultiFileOpenCycle()
        }
    }

    private func runMultiFileOpenCycle() throws {
        let outline = app.leftPaneOutlineView
        let first = outline.outlineRow(withStaticText: "file1.txt").staticTexts["file1.txt"]
        let second = outline.outlineRow(withStaticText: "file2.txt").staticTexts["file2.txt"]
        XCTAssertTrue(first.waitForExistence(timeout: 2))
        XCTAssertTrue(second.waitForExistence(timeout: 2))

        first.click()
        XCUIElement.perform(withKeyModifiers: .command) { second.click() }

        resetOpenedItemsHistory()
        pressKey(.return)
        XCTAssertTrue(waitForCondition { self.openedItemsHistory() == ["file1.txt", "file2.txt"] })

        resetOpenedItemsHistory()
        pressCharKey("o", modifiers: .command)
        XCTAssertTrue(waitForCondition { self.openedItemsHistory() == ["file1.txt", "file2.txt"] })
    }
}

/// Crosses the production SSH/helper boundary on Foundry. The local UI-test root remains in the
/// right pane so these tests can distinguish the pane captured at connection start.
final class RealRemoteFileOperationsUITests: BaseUITest {
    private var remoteDirectoryName = ""
    private var sshTarget = ""
    private var remoteHomePath: String?
    private var remoteSentinelID = ""
    private var remoteOutsideNamesBefore: Set<String> = []

    override func setUpWithError() throws {
        continueAfterFailure = false
        // Live remote UI coverage belongs to the runs that declare a remote target
        // context. A local-root run must not reach for a real host over SSH.
        let liveContexts = ["LINUX_TARGET", "INTEL_MAC_TARGET", "WINDOWS_TARGET"]
        if let context = ProcessInfo.processInfo.environment["DETOURS_QUALIFICATION_REAL_REMOTE_CONTEXT"]?
            .trimmingCharacters(in: .whitespacesAndNewlines),
            !context.isEmpty,
            !liveContexts.contains(context) {
            throw XCTSkip("Live remote UI coverage does not run in the \(context) context")
        }
        sshTarget = ProcessInfo.processInfo.environment["DETOURS_REMOTE_TEST_TARGET"] ?? "devtest"
        remoteDirectoryName = "QualificationRefresh-\(UUID().uuidString.lowercased())"
        remoteSentinelID = UUID().uuidString.lowercased()
        try FileManager.default.createDirectory(at: uiTestRootURL, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        defer { app?.terminate() }
        if let home = remoteHomePath {
            if let state = try? requestRemotePaneState(pane: "left"),
               state.displayedLocation == home + "/" + remoteDirectoryName {
                app.leftPaneOutlineView.click()
                pressKey(.upArrow, modifiers: .command)
                _ = try waitForRemoteState("return to real remote fixture parent") {
                    $0.displayedLocation == home
                }
            }
            try performRemoteFixtureMutation(
                action: "cleanup",
                homePath: home,
                scenarioName: remoteDirectoryName,
                sentinelID: remoteSentinelID
            )
            let names = try performRemoteFixtureMutation(
                action: "snapshot",
                homePath: home,
                scenarioName: remoteDirectoryName
            )
            XCTAssertEqual(Set(names), remoteOutsideNamesBefore)
        }
    }

    func testCommandRRefreshesRealRemoteListing() throws {
        launchRealRemote()
        try createRemoteScenario()
        let remoteRoot = app.leftPaneOutlineView.outlineRow(withStaticText: remoteDirectoryName)
        XCTAssertTrue(remoteRoot.waitForExistence(timeout: 30), "Real remote home should load in the left pane")
        remoteRoot.staticTexts[remoteDirectoryName].doubleClick()
        XCTAssertTrue(app.leftPaneOutlineView.waitForExistence(timeout: 5))

        let fileName = "cmd-r-\(UUID().uuidString).txt"
        try performRemoteFixtureMutation(
            action: "write",
            homePath: try XCTUnwrap(remoteHomePath),
            scenarioName: remoteDirectoryName,
            relativePath: fileName,
            contents: "remote-refresh",
            sentinelID: remoteSentinelID
        )
        XCTAssertFalse(app.leftPaneOutlineView.outlineRow(withStaticText: fileName).exists)

        app.leftPaneOutlineView.click()
        pressCharKey("r", modifiers: .command)

        XCTAssertTrue(
            app.leftPaneOutlineView.outlineRow(withStaticText: fileName).waitForExistence(timeout: 10),
            "Cmd-R should show a file created through real SSH"
        )
    }

    func testDelayedRealConnectionLoadsPaneCapturedBeforeFocusSwitch() throws {
        launchRealRemote(connectionDelayMilliseconds: 1_500)
        let rightOutline = app.rightPaneOutlineView
        XCTAssertTrue(rightOutline.waitForExistence(timeout: 5))
        rightOutline.click()
        XCTAssertTrue(rightOutline.outlineRow(withStaticText: "FolderA").waitForExistence(timeout: 5))

        try createRemoteScenario()
        let leftRemoteRoot = app.leftPaneOutlineView.outlineRow(withStaticText: remoteDirectoryName)
        XCTAssertTrue(
            leftRemoteRoot.waitForExistence(timeout: 30),
            "Connection completion should load the pane captured when connection started"
        )
        XCTAssertTrue(rightOutline.outlineRow(withStaticText: "FolderA").exists)
        XCTAssertFalse(rightOutline.outlineRow(withStaticText: remoteDirectoryName).exists)
    }

    func testRealRemoteTextPreviewsStayInTheDetoursWindow() throws {
        launchRealRemote()
        try createRemoteScenario()

        let home = try XCTUnwrap(remoteHomePath)
        let firstName = "preview-a.txt"
        let secondName = "preview-b.txt"
        for (name, marker) in [(firstName, "ALPHA"), (secondName, "BRAVO")] {
            let body = (0..<400)
                .map { "\($0) \(marker) remote preview line" }
                .joined(separator: "\n")
            try performRemoteFixtureMutation(
                action: "write",
                homePath: home,
                scenarioName: remoteDirectoryName,
                relativePath: name,
                contents: body,
                sentinelID: remoteSentinelID
            )
        }

        let outline = app.leftPaneOutlineView
        let remoteRoot = outline.outlineRow(withStaticText: remoteDirectoryName)
        XCTAssertTrue(remoteRoot.waitForExistence(timeout: 30), "Real remote fixture should be listed")
        remoteRoot.staticTexts[remoteDirectoryName].doubleClick()

        let first = outline.outlineRow(withStaticText: firstName)
        XCTAssertTrue(first.waitForExistence(timeout: 15), "Real remote fixture should list \(firstName)")
        first.staticTexts[firstName].click()

        pressKey(.space)

        XCTAssertTrue(
            app.windows[firstName].existsOrWait(timeout: 20),
            "A file downloaded over SSH should open in the Detours preview window"
        )
        XCTAssertFalse(app.windows["Quick Look"].exists, "Real remote text must not use QLPreviewPanel")

        pressKey(.downArrow)

        XCTAssertTrue(
            app.windows[secondName].existsOrWait(timeout: 20),
            "Moving between real remote files should update the Detours preview window"
        )
        XCTAssertFalse(app.windows["Quick Look"].exists, "Real remote navigation must not raise QLPreviewPanel")

        pressKey(.escape)
    }

    func testQuitWithRemoteConnectionCompletesWithoutTimeout() throws {
        launchRealRemote()
        _ = try waitForRemoteState("connected remote folder before quitting", timeout: 45) {
            $0.registeredRemoteProviderCount == 1
                && $0.directoryWatchActive
                && $0.providerWatchCount == 1
                && !$0.visibleLocations.isEmpty
                && !($0.refreshInFlight || $0.navigationLoadInFlight || $0.loadingVisible)
        }
        captureRemotePreview(named: "remote-folder-before-quit")
        let start = Date()

        app.typeKey("q", modifierFlags: .command)

        XCTAssertTrue(app.wait(for: .notRunning, timeout: 1))
        let elapsed = Date().timeIntervalSince(start)
        XCTAssertLessThan(elapsed, 2, "Quit must not pay the remote cleanup timeout")
        let timing = XCTAttachment(string: String(format: "Native remote quit: %.3f seconds", elapsed))
        timing.name = "remote-quit-timing"
        timing.lifetime = .keepAlways
        add(timing)
    }

    func testRemoteQuickLookArrowsCrossPDFAndMarkdownPreviews() throws {
        launchRealRemote()
        try createRemoteScenario()
        let home = try XCTUnwrap(remoteHomePath)
        try performRemoteFixtureMutation(
            action: "write", homePath: home, scenarioName: remoteDirectoryName,
            relativePath: "preview-a.md", contents: "# First remote document\n\nAlpha preview body.",
            sentinelID: remoteSentinelID
        )
        try performRemoteFixtureMutation(
            action: "write", homePath: home, scenarioName: remoteDirectoryName,
            relativePath: "preview-b.pdf", contents: remotePreviewPDF("First remote PDF"), sentinelID: remoteSentinelID
        )
        try performRemoteFixtureMutation(
            action: "write", homePath: home, scenarioName: remoteDirectoryName,
            relativePath: "preview-c.pdf", contents: remotePreviewPDF("Second remote PDF"), sentinelID: remoteSentinelID
        )
        try performRemoteFixtureMutation(
            action: "write", homePath: home, scenarioName: remoteDirectoryName,
            relativePath: "preview-d.md", contents: "# Last remote document\n\nCharlie preview body.",
            sentinelID: remoteSentinelID
        )

        let outline = app.leftPaneOutlineView
        let remoteRoot = outline.outlineRow(withStaticText: remoteDirectoryName)
        XCTAssertTrue(remoteRoot.waitForExistence(timeout: 30))
        remoteRoot.staticTexts[remoteDirectoryName].doubleClick()
        let pdf = outline.outlineRow(withStaticText: "preview-b.pdf")
        XCTAssertTrue(pdf.waitForExistence(timeout: 15))
        pdf.staticTexts["preview-b.pdf"].click()
        pressKey(.space)

        let firstPreview = app.windows["preview-a.md"]
        let pdfPreview = app.windows["preview-b.pdf"]
        let secondPDFPreview = app.windows["preview-c.pdf"]
        XCTAssertTrue(pdfPreview.waitForExistence(timeout: 20), "The PDF must open in the native preview")
        XCTAssertTrue(pdfPreview.staticTexts["First remote PDF"].existsOrWait(timeout: 20))
        pdfPreview.click()
        try capturePaintedPDF(named: "remote-pdf")

        pressKey(.downArrow)
        XCTAssertTrue(secondPDFPreview.staticTexts["Second remote PDF"].existsOrWait(timeout: 20),
                      "Down between remote PDFs must render the second PDF")
        let pdfFrame = secondPDFPreview.frame
        try capturePaintedPDF(named: "remote-second-pdf")
        pressKey(.downArrow)
        let lastPreview = app.windows["preview-d.md"]
        XCTAssertTrue(lastPreview.staticTexts["Last remote document"].waitForExistence(timeout: 20),
                      "Down from the PDF must render the next remote Markdown document")
        assertPreviewFrame(lastPreview, matches: pdfFrame)
        captureRemotePreview(named: "remote-markdown-after-pdf")

        let titleBar = lastPreview.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
            .withOffset(CGVector(dx: 0, dy: 12))
        titleBar.click(forDuration: 0.2, thenDragTo: titleBar.withOffset(CGVector(dx: 120, dy: 40)))
        let movedFrame = lastPreview.frame
        XCTAssertGreaterThan(movedFrame.minX - pdfFrame.minX, 100, "The preview must move before testing the handoff")

        pressKey(.upArrow)
        XCTAssertTrue(secondPDFPreview.staticTexts["Second remote PDF"].existsOrWait(timeout: 20),
                      "Up must return to the second PDF")
        assertPreviewFrame(secondPDFPreview, matches: movedFrame)
        try capturePaintedPDF(named: "remote-pdf-after-moving-markdown")
        let pdfTitleBar = secondPDFPreview.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
            .withOffset(CGVector(dx: 0, dy: 12))
        pdfTitleBar.click(forDuration: 0.2, thenDragTo: pdfTitleBar.withOffset(CGVector(dx: -60, dy: -20)))
        let movedPDFFrame = secondPDFPreview.frame
        XCTAssertLessThan(movedPDFFrame.minX - movedFrame.minX, -40, "The PDF preview must remain movable")
        pressKey(.upArrow)
        XCTAssertTrue(pdfPreview.staticTexts["First remote PDF"].existsOrWait(timeout: 20),
                      "Up between remote PDFs must render the first PDF")
        let returnPDFFrame = pdfPreview.frame
        pressKey(.upArrow)
        XCTAssertTrue(firstPreview.staticTexts["First remote document"].waitForExistence(timeout: 20),
                      "Up from the PDF must render the previous remote Markdown document")
        assertPreviewFrame(firstPreview, matches: returnPDFFrame)
        captureRemotePreview(named: "remote-markdown-return")
        pressKey(.space)
        XCTAssertTrue(firstPreview.doesNotExistOrWait(timeout: 10), "Space must close the preview")
    }

    private func assertPreviewFrame(_ window: XCUIElement, matches expected: CGRect) {
        let actual = window.frame
        XCTAssertEqual(actual.minX, expected.minX, accuracy: 2, "Changing file type must preserve the preview position")
        XCTAssertEqual(actual.minY, expected.minY, accuracy: 2, "Changing file type must preserve the preview position")
        XCTAssertEqual(actual.width, expected.width, accuracy: 2, "Changing file type must preserve the preview size")
        XCTAssertEqual(actual.height, expected.height, accuracy: 2, "Changing file type must preserve the preview size")
    }

    private func captureRemotePreview(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func capturePaintedPDF(named name: String) throws {
        let started = Date()
        for index in 0..<5 {
            let screenshot = XCUIScreen.main.screenshot()
            let elapsed = Date().timeIntervalSince(started)
            try screenshot.pngRepresentation.write(
                to: uiTestControlRootURL.appendingPathComponent("\(name)-\(index).png"), options: .atomic
            )
            if try screenshot.containsPDFContentMarker() {
                XCTAssertLessThan(elapsed, 1, "The loaded remote PDF must paint within one second")
                let attachment = XCTAttachment(screenshot: screenshot)
                attachment.name = name
                attachment.lifetime = .keepAlways
                add(attachment)
                return
            }
        }
        XCTFail("The remote PDF did not paint its page content")
    }

    private func remotePreviewPDF(_ marker: String) -> String {
        let content = "1 0 1 rg 30 650 300 80 re f\n0 g\nBT /F1 18 Tf 30 750 Td (\(marker)) Tj ET\n"
        let objects = [
            "<< /Type /Catalog /Pages 2 0 R >>",
            "<< /Type /Pages /Kids [3 0 R 6 0 R 7 0 R] /Count 3 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
            "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
            "<< /Length \(content.utf8.count) >>\nstream\n\(content)endstream",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>"
        ]
        var document = "%PDF-1.4\n"
        var offsets: [Int] = []
        for (index, object) in objects.enumerated() {
            offsets.append(document.utf8.count)
            document += "\(index + 1) 0 obj\n\(object)\nendobj\n"
        }
        let xrefOffset = document.utf8.count
        document += "xref\n0 \(objects.count + 1)\n0000000000 65535 f \n"
        document += offsets.map { String(format: "%010d 00000 n \n", $0) }.joined()
        document += "trailer\n<< /Size \(objects.count + 1) /Root 1 0 R >>\nstartxref\n\(xrefOffset)\n%%EOF\n"
        return document
    }

    private func createRemoteScenario() throws {
        let ready = try waitForRemoteState("real remote fixture home", timeout: 45) {
            $0.registeredRemoteProviderCount == 1
                && $0.displayedLocation != nil
                && $0.displayedLocation != self.uiTestRootURL.path
                && $0.directoryWatchActive
                && $0.providerWatchCount == 1
                && !($0.refreshInFlight || $0.navigationLoadInFlight || $0.loadingVisible)
        }
        let home = try XCTUnwrap(ready.displayedLocation)
        remoteOutsideNamesBefore = Set(try performRemoteFixtureMutation(
            action: "snapshot",
            homePath: home,
            scenarioName: remoteDirectoryName
        ))
        try performRemoteFixtureMutation(
            action: "createScenario",
            homePath: home,
            scenarioName: remoteDirectoryName,
            sentinelID: remoteSentinelID
        )
        remoteHomePath = home
    }

    private func waitForRemoteState(
        _ description: String,
        timeout: TimeInterval = 30,
        condition: (RemotePaneState) -> Bool
    ) throws -> RemotePaneState {
        let startedAt = Date()
        let deadline = startedAt.addingTimeInterval(timeout)
        var nextActivityAt = startedAt
        var lastState: RemotePaneState?
        while Date() < deadline {
            let state = try requestRemotePaneState(pane: "left")
            lastState = state
            if condition(state) { return state }
            let now = Date()
            if now >= nextActivityAt {
                try recordQualificationActivity(
                    phase: "state-wait",
                    detail: description,
                    elapsedSeconds: Int(now.timeIntervalSince(startedAt))
                )
                nextActivityAt = now.addingTimeInterval(10)
            }
            usleep(25_000)
        }
        throw RealRemoteFixtureFailure.timedOut(description, lastState)
    }

    private func launchRealRemote(connectionDelayMilliseconds: Int? = nil) {
        app = DetoursUITestApp.make()
        app.launchEnvironment["DETOURS_UI_TEST_ROOT"] = uiTestRootURL.path
        app.launchEnvironment["DETOURS_UI_TEST_CONTROL_ROOT"] = uiTestControlRootURL.path
        app.launchEnvironment["DETOURS_UI_TEST_REAL_REMOTE_TARGET"] = sshTarget
        if let connectionDelayMilliseconds {
            app.launchEnvironment["DETOURS_UI_TEST_REMOTE_CONNECT_DELAY_MS"] = String(connectionDelayMilliseconds)
        }
        app.launch()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 10))
    }

}

private enum RealRemoteFixtureFailure: Error {
    case timedOut(String, BaseUITest.RemotePaneState?)
}
