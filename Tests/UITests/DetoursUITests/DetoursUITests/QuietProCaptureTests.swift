import AppKit
import XCTest
import PDFKit

/// Screenshots for the Quiet Pro visual checks, kept in the run's result bundle. They are judged
/// by eye against the mockup board; the assertions only prove each scene was really on screen.
final class QuietProCaptureTests: BaseUITest {
    override func configureLaunchEnvironment(_ environment: inout [String: String]) {
        if name.contains("testCaptureRelease") {
            environment["DETOURS_UI_TEST_RELEASE_CAPTURE"] = "1"
        }
    }

    override func setUpWithError() throws {
        try super.setUpWithError()
        // One missing scene should not cost the rest of the captures.
        continueAfterFailure = true
    }

    func testCaptureQuietProScenes() throws {
        try stageScene()
        try openScene()
        for theme in ["light", "dark"] {
            try applyAppearanceSettings(theme: theme, fontSize: 13, density: "compact")
            try captureBothPanesActive(prefix: theme)
            setPreferenceToggle("rowStripesToggle", on: true)
            attachScreenshot("\(theme)-stripes-on", of: app.windows.firstMatch)
            setPreferenceToggle("rowStripesToggle", on: false)
            captureQuickNav(prefix: theme)
            captureSheet(prefix: theme)
            capturePreferences(prefix: theme)
        }
        try captureCopyActivity()
    }

    /// Browses persistent samples read-only; the data preview uses the guarded fixture root.
    func testCaptureReleaseScenes() throws {
        continueAfterFailure = false
        try resizeMainWindow(width: 1280, height: 640)
        setPreferenceToggle("rowStripesToggle", on: true)
        try applyAppearanceSettings(theme: "dark", fontSize: 13, density: "compact")
        try captureReleaseDataPreview()
        try captureReleasePDFPreview()

        try openReleaseSample("acme-corp", pane: "left")
        pressKey(.upArrow, modifiers: .command)
        pressCharKey("t", modifiers: .command)
        try open("acme-corp", in: app.leftPaneOutlineView, pane: "left")

        app.rightPaneOutlineView.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).click()
        try openReleaseSample("taskflow", pane: "right")
        pressCharKey("t", modifiers: .command)
        try open("api", in: app.rightPaneOutlineView, pane: "right")
        XCTAssertTrue(waitForCondition(timeout: 10) {
            ((try? self.requestRemotePaneState(pane: "right"))?.gitStatuses.count ?? 0) >= 3
        }, "The sample API should show Git status")
        for folder in ["middleware", "schemas"] {
            let row = app.rightPaneOutlineView.outlineRow(withStaticText: folder)
            row.disclosureTriangles.firstMatch.click()
        }
        XCTAssertTrue(app.rightPaneOutlineView.staticTexts["auth.py"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.rightPaneOutlineView.staticTexts["user.py"].waitForExistence(timeout: 5))
        let invoices = app.leftPaneOutlineView.outlineRow(withStaticText: "invoices")
        invoices.disclosureTriangles.firstMatch.click()
        XCTAssertTrue(app.leftPaneOutlineView.staticTexts["INV-2026-012.pdf"].waitForExistence(timeout: 5))
        clickRow("database.py", in: app.rightPaneOutlineView)
        clickRow("Budget-2027.xlsx", in: app.leftPaneOutlineView)
        XCTAssertFalse(app.outlines["sidebarOutlineView"].staticTexts[testFolderName].exists, "The public screenshot should not show a qualification identifier")
        attachScreenshot("release-dark-main", of: app.windows.firstMatch)
        openQuickNavForKeyboardInput()
        app.textFields["quickNavSearchField"].typeText("INV-2026")
        XCTAssertTrue(app.staticTexts["INV-2026-010.pdf"].waitForExistence(timeout: 10), "Quick Open should find the sample invoices")
        attachScreenshot("release-dark-quick-open", of: app.windows.firstMatch)
        pressKey(.escape)

        captureReleaseHostPicker()
        clickRow("database.py", in: app.rightPaneOutlineView)
        pressKey(.upArrow, modifiers: .command)
        captureReleasePreview("README.md", marker: "TaskFlow", pane: app.rightPaneOutlineView, attachment: "release-dark-markdown")
    }

    func testCaptureReleaseGuideWindow() throws {
        continueAfterFailure = false
        try resizeMainWindow(width: 1080, height: 566)
        try applyAppearanceSettings(theme: "dark", fontSize: 14, density: "comfortable")
        try stageGuideWindow()
        try navigatePaneToFixtureRoot(paneIndex: 1, pane: "right")
        let right = app.rightPaneOutlineView
        try openGuideTabs(["Documents", "Invoices", "Travel"], in: right, pane: "right")
        right.outlineRow(withStaticText: "Letters").disclosureTriangles.firstMatch.click()
        XCTAssertTrue(right.staticTexts["Invitation.pdf"].waitForExistence(timeout: 5))
        let selection = try requestRemotePaneState(pane: "right").selectedLocations
        for path in selection {
            let name = URL(fileURLWithPath: path).lastPathComponent
            XCUIElement.perform(withKeyModifiers: .command) { self.clickRow(name, in: right) }
        }
        let left = app.leftPaneOutlineView
        try openGuideTabs(["Downloads", "Projects", "Photos"], in: left, pane: "left")
        clickRow("Report.pdf", in: left)
        XCTAssertTrue(try requestRemotePaneState(pane: "right").selectedLocations.isEmpty)
        XCTAssertTrue(try requestRemotePaneState(pane: "left").selectedLocations.first?.hasSuffix("/Report.pdf") == true)
        attachScreenshot("release-guide-window", of: app.windows.firstMatch)
    }

    private func openGuideTabs(_ folders: [String], in outline: XCUIElement, pane: String) throws {
        try open("Family documents and pictures", in: outline, pane: pane)
        try open("Anna", in: outline, pane: pane)
        for count in 2...folders.count {
            pressCharKey("t", modifiers: .command)
            XCTAssertTrue(waitForCondition {
                guard let state = try? self.requestRemotePaneState(pane: pane) else { return false }
                return state.tabCount == count && state.displayedLocation?.hasSuffix("/Anna") == true
            })
        }
        for index in folders.indices.reversed() {
            try open(folders[index], in: outline, pane: pane)
            if index > 0 {
                pressKey(.leftArrow, modifiers: .option)
                XCTAssertTrue(waitForCondition {
                    (try? self.requestRemotePaneState(pane: pane))?.selectedTabIndex == index - 1
                })
            }
        }
    }

    private func stageGuideWindow() throws {
        let manager = FileManager.default
        let sample = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let home = sample.appendingPathComponent("Anna")
        try manager.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? manager.removeItem(at: sample) }
        let files: [(String, Int)] = [
            ("Downloads/Airport map.pdf", 368), ("Downloads/Beach.jpg", 2180),
            ("Downloads/Board meeting.docx", 42), ("Downloads/Cabin booking.pdf", 175),
            ("Downloads/Concert tickets.pdf", 217), ("Downloads/Family photos.zip", 8750),
            ("Downloads/Menu.pdf", 132), ("Downloads/Notes.txt", 3),
            ("Downloads/Packing list.txt", 1), ("Downloads/Report.pdf", 485),
            ("Downloads/Shopping list.txt", 2), ("Downloads/Train times.pdf", 96),
            ("Downloads/Trip costs.xlsx", 23), ("Downloads/Workshop.key", 1620),
            ("Documents/Contracts/Lease.pdf", 330), ("Documents/Insurance/Car.pdf", 720),
            ("Documents/Letters/Invitation.pdf", 127), ("Documents/Letters/Thank you.docx", 34),
            ("Documents/Receipts/Laptop.pdf", 246), ("Documents/Recipes/Bread.pdf", 184),
            ("Documents/Taxes/Statement.pdf", 890), ("Documents/Work/Minutes.docx", 62),
            ("Documents/Address book.csv", 19), ("Documents/Budget.xlsx", 52),
            ("Documents/Calendar.pdf", 215), ("Documents/Garden plan.png", 1310),
            ("Documents/Reading list.txt", 4)
        ]
        for folder in ["Projects", "Photos", "Invoices", "Travel"] {
            try manager.createDirectory(at: home.appendingPathComponent(folder), withIntermediateDirectories: false)
        }
        for (index, file) in files.enumerated() {
            let url = home.appendingPathComponent(file.0)
            let parent = url.deletingLastPathComponent()
            try manager.createDirectory(at: parent, withIntermediateDirectories: true)
            try Data(repeating: 65, count: file.1 * 1_000).write(to: url)
            let date = Date(timeIntervalSince1970: 1_798_016_400 - Double((index * 7) % 29) * 183_420)
            try manager.setAttributes([.modificationDate: date], ofItemAtPath: url.path)
            try manager.setAttributes([.modificationDate: date], ofItemAtPath: parent.path)
        }
        try performFixtureMutation(action: "importFile", relativePath: "Family documents and pictures", contents: sample.path)
    }

    func testCaptureReleaseGuide() throws {
        continueAfterFailure = false
        try resizeMainWindow(width: 1080, height: 560)
        try applyAppearanceSettings(theme: "dark", fontSize: 14, density: "comfortable")
        try stageGuideFolders()
        let left = app.leftPaneOutlineView
        try navigatePaneToFixtureRoot(paneIndex: 1, pane: "right")
        for (pane, outline, folder) in [("right", app.rightPaneOutlineView, "Documents"), ("left", left, "Downloads")] {
            try open("Personal files and folders", in: outline, pane: pane)
            try open(folder, in: outline, pane: pane)
        }
        app.rightPaneOutlineView.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).click()
        clickRow("Report.pdf", in: left)
        pressKey(.return, modifiers: .shift)
        XCTAssertTrue(waitForCondition { (try? self.requestRemotePaneState().firstResponderDescription) == "NSTextView" })
        app.typeText("Annual report")
        attachScreenshot("release-guide-rename", of: app.windows.firstMatch)
        pressKey(.escape)

        openQuickNavForKeyboardInput()
        app.textFields["quickNavSearchField"].typeText("Budget")
        XCTAssertTrue(app.staticTexts["quickNavResultPath"].firstMatch.waitForExistence(timeout: 10))
        let quick = app.windows.containing(.textField, identifier: "quickNavSearchField").firstMatch
        attachScreenshot("release-guide-quick", of: quick)
        pressKey(.escape)

        try captureGuideLogin()
        clickRow("Rental agreement.txt", in: app.rightPaneOutlineView)
        captureGuideSearch()
    }

    private func stageGuideFolders() throws {
        let base = "Personal files and folders"
        for folder in ["", "/Downloads", "/Documents", "/Documents/Contracts", "/Documents/Invoices", "/Documents/Letters", "/Documents/Receipts"] {
            try performFixtureMutation(action: "createDirectory", relativePath: base + folder)
        }
        try performFixtureMutation(action: "write", relativePath: "\(base)/Downloads/Report.pdf", contents: releaseReport())
        for file in ["Board meeting.txt", "Packing list.txt", "Shopping list.txt", "Train times.txt"] {
            try performFixtureMutation(action: "write", relativePath: "\(base)/Downloads/\(file)", contents: "\(file)\nTravel plans and notes for the meeting.\n")
        }
        let contract = """
        Rental agreement

        The lease starts on 1 January.
        The notice period is three months.
        Please give notice in writing.
        """
        try performFixtureMutation(action: "write", relativePath: "\(base)/Documents/Rental agreement.txt", contents: contract)
    }

    private func captureGuideLogin() throws {
        let servers = ["files.example": ["Documents"]]
        try JSONEncoder().encode(servers).write(
            to: uiTestControlRootURL.appendingPathComponent(".detours-sample-shares.json"), options: .atomic
        )
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Connect to Network Share..."].click()
        XCTAssertTrue(app.textFields["shareAddressField"].waitForExistence(timeout: 5))
        app.typeText("files.example\r")
        XCTAssertTrue(app.secureTextFields["sharePasswordField"].waitForExistence(timeout: 10))
        app.typeText("anna")
        attachScreenshot("release-guide-login", of: app.sheets.firstMatch)
        app.buttons["shareCancelButton"].click()
        XCTAssertTrue(app.sheets.firstMatch.waitForNonExistence(timeout: 5))
    }

    private func captureGuideSearch() {
        pressCharKey("f", modifiers: [.command, .shift])
        XCTAssertTrue(app.textFields["contentSearchField"].waitForExistence(timeout: 5))
        pressCharKey("a", modifiers: .command)
        app.typeText("notice period")
        let panel = app.windows.containing(.textField, identifier: "contentSearchField").firstMatch
        XCTAssertTrue(panel.descendants(matching: .any).matching(identifier: "contentSearchResult").firstMatch.waitForExistence(timeout: 10))
        pressKey(.downArrow)
        pressCharKey(" ")
        let preview = app.windows.matching(NSPredicate(format: "title == %@", "Rental agreement.txt")).firstMatch
        XCTAssertTrue(preview.waitForExistence(timeout: 10))
        attachScreenshot("release-guide-results", of: panel)
        attachScreenshot("release-guide-match", of: preview)
        pressKey(.escape)
        pressKey(.escape)
    }

    func testCaptureReleaseHostSuggestions() throws {
        continueAfterFailure = false
        try applyAppearanceSettings(theme: "dark", fontSize: 13, density: "compact")
        captureReleaseHostPicker()
    }

    private func captureReleaseHostPicker() {
        pressCharKey("k", modifiers: .command)
        let sheet = app.sheets.firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 5), "Cmd-K should open Add SSH Server")
        let search = sheet.textFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 3))
        search.click()
        search.typeText("d")
        for target in ["devtest", "dockerhost", "detours-windows"] {
            XCTAssertTrue(sheet.descendants(matching: .any).matching(NSPredicate(format: "label == %@", target)).firstMatch.waitForExistence(timeout: 5), "The configured host \(target) should be suggested")
        }
        pressKey(.downArrow)
        attachScreenshot("release-dark-add-host", of: sheet)
        pressKey(.escape)
        XCTAssertTrue(waitForCondition(timeout: 3) { !sheet.exists }, "The picker should close without connecting")
    }

    private func captureReleasePreview(_ name: String, marker: String, pane: XCUIElement, attachment: String) {
        clickRow(name, in: pane)
        pressKey(.space)
        let preview = app.windows[name]
        XCTAssertTrue(preview.waitForExistence(timeout: 10), "The sample should open in the Detours preview window")
        XCTAssertTrue(preview.staticTexts[marker].firstMatch.waitForExistence(timeout: 10), "Rendered sample content should be visible")
        attachScreenshot(attachment, of: preview)
        pressKey(.escape)
        XCTAssertTrue(waitForCondition(timeout: 3) { !preview.exists }, "The preview should close")
    }

    private func releaseReport() throws -> String {
        let pages = [
            ["Quarterly overview", "Revenue                         CHF 248,600", "Operating expenses              CHF 176,200",
             "Operating result                 CHF 72,400", "", "Revenue grew across the design and research teams.",
             "Completed client work remained the main source of income.", "The next quarter focuses on delivery and recurring work."],
            ["Project summary", "Brand identity                   CHF 84,000", "Research portal                  CHF 96,600",
             "Website and commerce             CHF 68,000", "", "All figures are sample data for the Detours preview.",
             "Prepared for the quarterly planning meeting."]
        ]
        let streams = pages.map { lines in
            var stream = "0.04 0.30 0.28 rg 0 680 612 112 re f\n"
            stream += "BT 1 1 1 rg /F1 25 Tf 48 735 Td (Q3 2026 Financial Report) Tj ET\n"
            for (index, line) in lines.enumerated() {
                stream += "BT 0.12 0.14 0.15 rg /F1 14 Tf 48 \(630 - index * 36) Td (\(line)) Tj ET\n"
            }
            return stream
        }
        let objects = [
            "<< /Type /Catalog /Pages 2 0 R >>",
            "<< /Type /Pages /Kids [3 0 R 4 0 R] /Count 2 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 5 0 R >> >> /Contents 6 0 R >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 5 0 R >> >> /Contents 7 0 R >>",
            "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"
        ] + streams.map { "<< /Length \($0.utf8.count) >>\nstream\n\($0)endstream" }
        var document = "%PDF-1.4\n"
        var offsets = [0]
        for (index, object) in objects.enumerated() {
            offsets.append(document.utf8.count)
            document += "\(index + 1) 0 obj\n\(object)\nendobj\n"
        }
        let crossReference = document.utf8.count
        document += "xref\n0 \(offsets.count)\n0000000000 65535 f \n"
        for offset in offsets.dropFirst() { document += String(format: "%010d 00000 n \n", offset) }
        document += "trailer\n<< /Size \(offsets.count) /Root 1 0 R >>\nstartxref\n\(crossReference)\n%%EOF\n"
        let parsed = try XCTUnwrap(PDFDocument(data: Data(document.utf8)), "The sample PDF must be readable")
        XCTAssertEqual(parsed.pageCount, 2)
        return document
    }

    private func captureReleasePDFPreview() throws {
        let name = "Q3-2026-Financial-Report.pdf"
        let document = try releaseReport()
        try performFixtureMutation(action: "write", relativePath: name, contents: document)
        try navigatePaneToFixtureRoot(paneIndex: 0, pane: "left")
        clickRow(name, in: app.leftPaneOutlineView)
        pressKey(.space)
        let preview = app.windows[name]
        XCTAssertTrue(preview.waitForExistence(timeout: 10))
        let report = preview.staticTexts.matching(NSPredicate(format: "value == %@ OR label == %@", "Quarterly overview", "Quarterly overview")).firstMatch
        XCTAssertTrue(report.waitForExistence(timeout: 10), "The report content should be rendered")
        let thumbnails = preview.collectionViews.firstMatch
        XCTAssertTrue(thumbnails.waitForExistence(timeout: 10), "The PDF page thumbnails should be visible")
        XCTAssertEqual(thumbnails.images.count, 2, "Both PDF pages should have a thumbnail")
        attachScreenshot("release-dark-pdf", of: preview)
        pressKey(.escape)
        XCTAssertTrue(waitForCondition(timeout: 3) { !preview.exists })
    }

    private func captureReleaseDataPreview() throws {
        let contents = """
        Invoice,Client,Project,Issued,Due,Amount CHF,Status
        INV-2026-001,Northstar Studio,Brand identity,2026-09-01,2026-10-01,8400.00,Paid
        INV-2026-002,Alpine Labs,Research portal,2026-09-03,2026-10-03,12600.00,Paid
        INV-2026-003,Harbour Coffee,Online shop,2026-09-05,2026-10-05,3250.00,Paid
        INV-2026-004,Juniper Design,Website refresh,2026-09-08,2026-10-08,7800.00,Paid
        INV-2026-005,Atlas Partners,Quarterly report,2026-09-10,2026-10-10,2400.00,Sent
        INV-2026-006,Northstar Studio,Launch campaign,2026-09-12,2026-10-12,4600.00,Sent
        INV-2026-007,Cedar Works,Product catalogue,2026-09-15,2026-10-15,5900.00,Sent
        INV-2026-008,Alpine Labs,Data migration,2026-09-17,2026-10-17,9200.00,Sent
        INV-2026-009,Harbour Coffee,Autumn campaign,2026-09-19,2026-10-19,1800.00,Sent
        INV-2026-010,Atlas Partners,Client portal,2026-09-22,2026-10-22,14800.00,Sent
        INV-2026-011,Juniper Design,Photography,2026-09-24,2026-10-24,3600.00,Sent
        INV-2026-012,Cedar Works,Content planning,2026-09-26,2026-10-26,2200.00,Sent
        INV-2026-013,Northstar Studio,Annual review,2026-10-01,2026-10-31,6800.00,Draft
        INV-2026-014,Alpine Labs,Dashboard design,2026-10-03,2026-11-02,5400.00,Draft
        INV-2026-015,Harbour Coffee,Packaging update,2026-10-05,2026-11-04,2900.00,Draft
        INV-2026-016,Atlas Partners,Investor presentation,2026-10-07,2026-11-06,4100.00,Draft
        INV-2026-017,Juniper Design,Winter collection,2026-10-08,2026-11-07,7200.00,Draft
        INV-2026-018,Cedar Works,Print production,2026-10-09,2026-11-08,1650.00,Draft
        """
        try performFixtureMutation(action: "write", relativePath: "Client-invoices.csv", contents: contents)
        try navigatePaneToFixtureRoot(paneIndex: 0, pane: "left")
        captureReleasePreview("Client-invoices.csv", marker: "Northstar Studio", pane: app.leftPaneOutlineView, attachment: "release-dark-data")
    }

    private func openReleaseSample(_ name: String, pane: String) throws {
        openQuickNavForKeyboardInput()
        app.textFields["quickNavSearchField"].typeText(name)
        let sample = app.staticTexts["~/Projects/\(name)"]
        XCTAssertTrue(sample.waitForExistence(timeout: 10), "The screenshot sample \(name) should be indexed")
        sample.click()
        XCTAssertTrue(waitForCondition(timeout: 5) {
            (try? self.requestRemotePaneState(pane: pane))?.displayedLocation?.hasSuffix("/Projects/\(name)") == true
        }, "The \(pane) pane should open the screenshot sample")
    }

    /// The whole screen with the File menu and its New File submenu open, in each appearance
    func testCaptureMenus() throws {
        for theme in ["light", "dark"] {
            try applyAppearanceSettings(theme: theme, fontSize: 13, density: "compact")
            let fileMenu = app.menuBars.firstMatch.menuBarItems["File"]
            fileMenu.click()
            fileMenu.menuItems["New File"].hover()
            XCTAssertTrue(app.menuItems["Empty File..."].waitForExistence(timeout: 2), "The New File menu should open")
            attachScreenshot("\(theme)-file-menu", of: nil)
            pressKey(.escape)
            pressKey(.escape)
        }
    }

    func testCaptureAccessibilityScenes() throws {
        // The guarded runner turns these on for this test, alone or in the whole-target run.
        let state = try appAppearanceState()
        guard state.increaseContrast, state.differentiateWithoutColor, state.reduceMotion, state.keyboardNavigation else {
            XCTFail("The runner should have turned on the accessibility settings: \(state)")
            return
        }

        try stageScene()
        try openScene()
        for theme in ["light", "dark"] {
            try applyAppearanceSettings(theme: theme, fontSize: 13, density: "compact")
            try captureBothPanesActive(prefix: "accessibility-\(theme)")
            captureQuickNav(prefix: "accessibility-\(theme)")
        }

        // Keyboard only: Tab moves between the panes, and Preferences controls take focus in turn.
        clickRow("Budget-2026.xlsx", in: app.leftPaneOutlineView)
        pressKey(.tab)
        XCTAssertTrue(waitForCondition(timeout: 3) { (try? self.requestRemotePaneState(pane: "right"))?.activePane == true }, "Tab should activate the right pane")
        pressKey(.tab)
        XCTAssertTrue(waitForCondition(timeout: 3) { (try? self.requestRemotePaneState(pane: "left"))?.activePane == true }, "Tab should return to the left pane")
        let preferences = openPreferencesAppearance()
        pressKey(.tab)
        pressKey(.tab)
        attachScreenshot("accessibility-dark-preferences-keyboard-focus", of: preferences)
        closePreferences(preferences)
    }

    /// The Dock is captured with the whole screen: it can also list an installed Detours among its
    /// recent apps, so a single Detours Dock item is not a unique element.
    /// Apps (which replaced Launchpad) and Spotlight are not captured: on macOS 27 both are Siri AI
    /// panels that UI tests cannot drive or close. Nor is the app switcher: XCTest delivers Cmd-Tab to
    /// Detours rather than to macOS, and the switcher shows the same running-app icon as the Dock.
    func testCaptureAppIcons() throws {
        let dock = XCUIApplication(bundleIdentifier: "com.apple.dock")
        let dockItems = dock.descendants(matching: .dockItem).matching(identifier: "Detours")
        XCTAssertTrue(dockItems.firstMatch.waitForExistence(timeout: 5), "Detours should be in the Dock while it runs")
        attachScreenshot("dock-sole-d-running", of: nil)

        app.terminate()
        sleep(1)
        attachScreenshot("dock-sole-d-after-quit", of: nil)
        app.launch()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 5), "Detours should relaunch")

        let finder = XCUIApplication(bundleIdentifier: "com.apple.finder")
        finder.activate()
        finder.typeKey("a", modifierFlags: [.command, .shift])
        let applications = finder.windows["Applications"]
        if applications.waitForExistence(timeout: 5) {
            sleep(1)
            attachScreenshot("finder-applications", of: applications)
            finder.typeKey("w", modifierFlags: .command)
        } else {
            XCTFail("Finder did not open the Applications folder")
        }
        app.activate()

    }

    // MARK: - Scene

    private func stageScene() throws {
        try performFixtureMutation(action: "createDirectory", relativePath: "acme-corp")
        for name in ["Budget-2026.xlsx", "Q3-Forecast.numbers", "Board-Deck.key", "Contract-Template.docx", "Brand-Guide.pdf", "README.md"] {
            try performFixtureMutation(action: "write", relativePath: "acme-corp/\(name)", contents: "Quiet Pro capture fixture\n")
        }
        for folder in ["Archive", "Clients", "Invoices"] {
            try performFixtureMutation(action: "createDirectory", relativePath: "acme-corp/\(folder)")
        }
        try performFixtureMutation(action: "createDirectory", relativePath: "taskflow")
        try performFixtureMutation(action: "write", relativePath: "taskflow/tracked.txt", contents: "tracked\n")
        try performFixtureMutation(action: "gitInit", relativePath: "taskflow")
        try performFixtureMutation(action: "write", relativePath: "taskflow/tracked.txt", contents: "tracked, then changed\n")
        try performFixtureMutation(action: "write", relativePath: "taskflow/database.py", contents: "STAGED = True\n")
        try performFixtureMutation(action: "gitStage", relativePath: "taskflow/database.py")
        try performFixtureMutation(action: "write", relativePath: "taskflow/routes.py", contents: "UNTRACKED = True\n")
    }

    /// Mockup size, acme-corp in a second left tab, taskflow with its git marks on the right.
    private func openScene() throws {
        try resizeMainWindow(width: 1440, height: 900)

        let left = app.leftPaneOutlineView
        left.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).click()
        let leftTabs = try requestRemotePaneState(pane: "left").tabCount
        pressCharKey("t", modifiers: .command)
        XCTAssertTrue(waitForCondition(timeout: 5) { (try? self.requestRemotePaneState(pane: "left"))?.tabCount == leftTabs + 1 }, "A second left tab should open")
        try open("acme-corp", in: left, pane: "left")

        try navigatePaneToFixtureRoot(paneIndex: 1, pane: "right")
        try open("taskflow", in: app.rightPaneOutlineView, pane: "right")
        XCTAssertTrue(
            waitForCondition(timeout: 10) { ((try? self.requestRemotePaneState(pane: "right"))?.gitStatuses.count ?? 0) >= 3 },
            "taskflow should show its modified, staged and untracked files"
        )
        clickRow("tracked.txt", in: app.rightPaneOutlineView)
        clickRow("Budget-2026.xlsx", in: left)
    }

    private func open(_ folder: String, in outline: XCUIElement, pane: String) throws {
        let row = outline.outlineRow(withStaticText: folder)
        XCTAssertTrue(row.waitForExistence(timeout: 5), "\(folder) should be listed in the \(pane) pane")
        row.staticTexts[folder].doubleClick()
        XCTAssertTrue(
            waitForCondition(timeout: 5) { (try? self.requestRemotePaneState(pane: pane))?.displayedLocation?.hasSuffix("/\(folder)") == true },
            "The \(pane) pane should open \(folder)"
        )
    }

    private func captureBothPanesActive(prefix: String) throws {
        clickRow("Budget-2026.xlsx", in: app.leftPaneOutlineView)
        XCTAssertTrue(waitForCondition(timeout: 3) { (try? self.requestRemotePaneState(pane: "left"))?.activePane == true })
        attachScreenshot("\(prefix)-left-active", of: app.windows.firstMatch)
        clickRow("tracked.txt", in: app.rightPaneOutlineView)
        XCTAssertTrue(waitForCondition(timeout: 3) { (try? self.requestRemotePaneState(pane: "right"))?.activePane == true })
        attachScreenshot("\(prefix)-right-active", of: app.windows.firstMatch)
        // A selected folder on the accent selection, so the folder tint can be judged against it.
        clickRow("Clients", in: app.leftPaneOutlineView)
        attachScreenshot("\(prefix)-folder-selected", of: app.windows.firstMatch)
        clickRow("Budget-2026.xlsx", in: app.leftPaneOutlineView)
    }

    private func captureQuickNav(prefix: String) {
        openQuickNavForKeyboardInput()
        app.textFields["quickNavSearchField"].typeText("budget")
        XCTAssertTrue(app.descendants(matching: .any)["quickNavResultRow"].waitForExistence(timeout: 5), "Quick Nav should list a result")
        attachScreenshot("\(prefix)-quick-nav", of: app.windows.firstMatch)
        pressKey(.escape)
    }

    private func captureSheet(prefix: String) {
        let fileMenu = app.menuBars.firstMatch.menuBarItems["File"]
        fileMenu.click()
        fileMenu.menuItems["New File"].hover()
        let emptyFile = app.menuItems["Empty File..."]
        XCTAssertTrue(emptyFile.waitForExistence(timeout: 2), "Empty File should be in the New File menu")
        emptyFile.click()
        let sheet = app.sheets.firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 3), "New Empty File should show its sheet")
        attachScreenshot("\(prefix)-sheet", of: app.windows.firstMatch)
        sheet.buttons["Cancel"].click()
    }

    private func capturePreferences(prefix: String) {
        let preferences = openPreferencesAppearance()
        attachScreenshot("\(prefix)-preferences-appearance", of: preferences)
        closePreferences(preferences)
    }

    /// Thousands of small files keep a copy running long enough to catch the status bar's activity.
    private func captureCopyActivity() throws {
        let bulk = FileManager.default.temporaryDirectory.appendingPathComponent("quiet-pro-bulk-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: bulk, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: bulk) }
        for index in 0..<4000 {
            try Data("item \(index)\n".utf8).write(to: bulk.appendingPathComponent(String(format: "item-%04d.txt", index)))
        }
        try performFixtureMutation(action: "importFile", relativePath: "acme-corp/Bulk", contents: bulk.path, timeout: 60)
        clickRow("Bulk", in: app.leftPaneOutlineView)
        pressF5Key()
        XCTAssertTrue(
            waitForCondition(timeout: 10) {
                (try? self.requestRemotePaneState(pane: "left"))?.operationRunning == true
                    || (try? self.requestRemotePaneState(pane: "right"))?.operationRunning == true
            },
            "The copy should be running"
        )
        attachScreenshot("dark-copy-activity", of: app.windows.firstMatch)
        XCTAssertTrue(
            waitForCondition(timeout: 60) { (try? self.requestRemotePaneState(pane: "left"))?.operationRunning == false },
            "The copy should finish"
        )
    }
}

/// The remote refresh-error banner and a remote pane's status bar, in both appearances.
final class QuietProRemoteCaptureTests: BaseUITest {
    override func configureLaunchEnvironment(_ environment: inout [String: String]) {
        environment["DETOURS_UI_TEST_REMOTE"] = "connected"
    }

    func testCaptureRemoteBanner() throws {
        let outline = app.outlines.matching(identifier: "fileListOutlineView").allElementsBoundByIndex
            .filter { $0.isHittable }
            .min { $0.frame.minX < $1.frame.minX } ?? app.leftPaneOutlineView
        let row = outline.outlineRow(withStaticText: "file1.txt")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The remote listing should load")
        row.staticTexts["file1.txt"].click()

        for theme in ["light", "dark"] {
            try applyAppearanceSettings(theme: theme, fontSize: 13, density: "compact")
            try forceNextRemoteFailure(operation: "list", count: 4)
            pressCharKey("r", modifiers: .command)
            let banner = app.descendants(matching: .any)["remoteRefreshErrorBanner"]
            XCTAssertTrue(banner.waitForExistence(timeout: 5), "The refresh error banner should show")
            // The refresh retries on its own until the forced failures are used up; Retry before then fails again.
            let failureControl = uiTestControlRootURL.appendingPathComponent(".detours-remote-provider-failure.json")
            XCTAssertTrue(
                waitForCondition(timeout: 8) { !FileManager.default.fileExists(atPath: failureControl.path) },
                "The forced failures should be used up"
            )
            attachScreenshot("\(theme)-remote-refresh-error", of: app.windows.firstMatch)
            app.buttons["remoteRefreshRetryButton"].click()
            XCTAssertTrue(waitForCondition(timeout: 8) { !banner.exists }, "Retry should clear the banner")
        }
    }
}
