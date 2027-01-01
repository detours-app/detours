import XCTest

/// Updates a staged older build from its configured feed, the way a person would.
/// It runs only while the staged builds are in place, because it replaces the app it starts.
final class AppUpdateUITests: XCTestCase {
    private static let stagedApp = URL(fileURLWithPath: "/tmp/detours-update-test/installed/Detours.app")
    private let app = XCUIApplication(url: AppUpdateUITests.stagedApp)
    private var oldVersion = ""
    private var newVersion = "1.90.1"

    override func setUpWithError() throws {
        continueAfterFailure = false
        guard FileManager.default.fileExists(atPath: Self.stagedApp.path) else {
            throw XCTSkip("The staged builds in /tmp/detours-update-test are missing")
        }
        oldVersion = try XCTUnwrap(version())
        let expected = URL(fileURLWithPath: "/tmp/detours-update-test/expected-version")
        if FileManager.default.fileExists(atPath: expected.path) {
            newVersion = try String(contentsOf: expected, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        XCTAssertFalse(newVersion.isEmpty)
        XCTAssertNotEqual(oldVersion, newVersion, "Stage the older app before running the test")
        addTeardownBlock { @MainActor in self.app.terminate() }
    }

    /// The question on the second start, the update window, the restart and the answer when nothing is newer.
    func testAsksThenUpdatesThroughTheWindow() throws {
        app.launch()
        XCTAssertEqual(version(), oldVersion)
        XCTAssertFalse(app.buttons["Check Automatically"].waitForExistence(timeout: 4), "The first start asks nothing")
        app.typeKey("t", modifierFlags: .command)
        XCTAssertTrue(hasSeveralTabs(), "The new tab should be open")
        quit()

        app.launch()
        let agree = app.buttons["Check Automatically"]
        XCTAssertTrue(agree.waitForExistence(timeout: 15), "The second start should ask")
        capture("1 question")
        agree.click()

        if !app.buttons["Install Update"].waitForExistence(timeout: 10) { checkForUpdates() }
        XCTAssertTrue(app.buttons["Install Update"].waitForExistence(timeout: 15), "The newer version should be offered")
        capture("2 offer")
        app.buttons["Install Update"].click()
        let restart = app.buttons["Install and Relaunch"]
        XCTAssertTrue(restart.waitForExistence(timeout: 60), "The download should be ready to install")
        capture("3 ready")
        restart.click()

        waitForVersion(newVersion)
        app.activate()
        XCTAssertTrue(hasSeveralTabs(), "The tabs should come back")
        capture("4 updated")
        checkForUpdates()
        XCTAssertTrue(app.buttons["OK"].waitForExistence(timeout: 15), "Detours should say that it is up to date")
        let upToDate = NSPredicate(format: "value CONTAINS 'up to date' OR label CONTAINS 'up to date'")
        XCTAssertTrue(app.staticTexts.matching(upToDate).firstMatch.exists, "The check should succeed")
        capture("5 up to date")
        app.buttons["OK"].click()
    }

    func testSwitchesKeepTheirSetting() throws {
        app.launch()
        showPreferences()
        let checks = toggle("checkForUpdatesToggle")
        let installs = toggle("installUpdatesToggle")
        checks.scrollToVisibleIfNeeded(in: app)
        let before = isOn(checks)
        checks.click()
        XCTAssertNotEqual(isOn(checks), before)
        if !isOn(checks) {
            XCTAssertFalse(installs.isEnabled, "Automatic installation needs the daily check")
            checks.click()
        }
        installs.click()
        let installsNow = isOn(installs)
        capture("6 switches")
        quit()

        app.launch()
        showPreferences()
        XCTAssertTrue(isOn(toggle("checkForUpdatesToggle")))
        XCTAssertEqual(isOn(toggle("installUpdatesToggle")), installsNow)
    }

    /// Agreeing to automatic installation in the first question is enough.
    func testInstallsOnQuit() throws {
        app.launch()
        quit()
        app.launch()
        let agree = app.buttons["Check Automatically"]
        XCTAssertTrue(agree.waitForExistence(timeout: 15), "The second start should ask")
        let automatic = app.checkBoxes["Automatically download and install updates"]
        if !isOn(automatic) { automatic.click() }
        agree.click()
        Thread.sleep(forTimeInterval: 25)
        XCTAssertFalse(app.buttons["Install Update"].exists, "Nothing should interrupt the person")
        XCTAssertEqual(version(), oldVersion)
        capture("7 before quitting")
        quit()
        waitForVersion(newVersion)
        app.launch()
        capture("8 next start")
    }

    /// Needs a served download that was changed after signing.
    func testRefusesAnAlteredDownload() throws {
        app.launch()
        checkForUpdates()
        XCTAssertTrue(app.buttons["Install Update"].waitForExistence(timeout: 15))
        app.buttons["Install Update"].click()
        expectProblem("Detours didn’t install the new version", advice: "The download is damaged")
        quit()
        XCTAssertEqual(version(), oldVersion)
    }

    /// Needs a server without a list, as before the first public release.
    func testExplainsAMissingList() throws {
        app.launch()
        checkForUpdates()
        expectProblem("Detours couldn’t check for updates", advice: "The list of new versions")
        checkForUpdates()
        expectProblem("Detours couldn’t check for updates", advice: "The list of new versions")
    }

    /// Needs the test server to be stopped.
    func testExplainsAMissingConnection() throws {
        app.launch()
        checkForUpdates()
        expectProblem("Detours couldn’t check for updates", advice: "Check your internet connection")
    }

    /// Needs a list whose disk image is missing on the server.
    func testExplainsAMissingDownload() throws {
        app.launch()
        checkForUpdates()
        XCTAssertTrue(app.buttons["Install Update"].waitForExistence(timeout: 15))
        app.buttons["Install Update"].click()
        expectProblem("Detours couldn’t download the new version", advice: "The download isn’t available")
        XCTAssertEqual(version(), oldVersion)
    }

    /// Needs the sample disk images UpdateSource and UpdateTarget. The copy has to outlast the click.
    func testUpdateWaitsForARunningCopy() throws {
        guard FileManager.default.fileExists(atPath: "/Volumes/UpdateSource/Many files") else {
            throw XCTSkip("The sample disk images are missing")
        }
        app.launch()
        startLongCopy()

        checkForUpdates()
        XCTAssertTrue(app.buttons["Install Update"].waitForExistence(timeout: 15))
        app.buttons["Install Update"].click()
        let restart = app.buttons["Install and Relaunch"]
        XCTAssertTrue(restart.waitForExistence(timeout: 60))
        capture("10 ready")
        restart.click()
        let message = NSPredicate(format: "value BEGINSWITH 'Detours is still working' OR label BEGINSWITH 'Detours is still working'")
        XCTAssertTrue(app.staticTexts.matching(message).firstMatch.waitForExistence(timeout: 10))
        capture("11 waiting")
        XCTAssertEqual(version(), oldVersion, "The running copy comes first")
        waitForVersion(newVersion, timeout: 300)
        capture("12 after the copy")
    }

    /// Quitting asks first. Stopping leaves no half-finished folder behind.
    func testQuittingDuringACopyAsksAndCleansUp() throws {
        let target = URL(fileURLWithPath: "/Volumes/UpdateTarget")
        guard FileManager.default.fileExists(atPath: target.path) else { throw XCTSkip("The sample disk images are missing") }
        let before = try FileManager.default.contentsOfDirectory(atPath: target.path).sorted()
        app.launch()
        startLongCopy()
        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.buttons["Don\u{2019}t Quit"].waitForExistence(timeout: 10), "Detours should ask before it quits")
        capture("13 quit question")
        app.buttons["Don\u{2019}t Quit"].click()
        XCTAssertFalse(app.wait(for: .notRunning, timeout: 3))
        XCTAssertNotEqual(try FileManager.default.contentsOfDirectory(atPath: target.path).sorted(), before, "The copy should go on")

        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.buttons["Stop and Quit"].waitForExistence(timeout: 10))
        app.buttons["Stop and Quit"].click()
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 30), "Stopping and tidying up should take seconds")
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: target.path).sorted(), before, "Nothing may be left over")
    }

    /// Opens one sample volume in each pane and copies its many small files across.
    private func startLongCopy() {
        app.staticTexts["UpdateSource"].firstMatch.click()
        let folder = app.staticTexts["Many files"].firstMatch
        XCTAssertTrue(folder.waitForExistence(timeout: 10))
        app.typeKey(.tab, modifierFlags: [])
        app.staticTexts["UpdateTarget"].firstMatch.click()
        app.typeKey(.tab, modifierFlags: [])
        folder.click()
        app.typeKey(.F5, modifierFlags: [])
        capture("9 copying")
    }

    /// Finds Detours' own message, closes it and checks that nothing of Sparkle's text or windows is left.
    private func expectProblem(_ title: String, advice: String) {
        let heading = app.staticTexts.matching(NSPredicate(format: "value == %@ OR label == %@", title, title)).firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 60), "Detours should say: \(title)")
        let text = NSPredicate(format: "value BEGINSWITH %@ OR label BEGINSWITH %@", advice, advice)
        XCTAssertTrue(app.staticTexts.matching(text).firstMatch.exists, "Detours should say: \(advice)")
        XCTAssertFalse(app.buttons["Cancel Update"].exists)
        capture(title)
        app.buttons["OK"].click()
        XCTAssertTrue(heading.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Install and Relaunch"].exists)
    }

    private func checkForUpdates() {
        app.menuBars.menuBarItems["Detours"].click()
        app.menuItems["Check for Updates..."].click()
    }

    private func showPreferences() {
        app.typeKey(",", modifierFlags: .command)
        XCTAssertTrue(app.windows["Preferences"].waitForExistence(timeout: 5))
    }

    private func toggle(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func isOn(_ element: XCUIElement) -> Bool {
        "\(element.value ?? "")" == "1"
    }

    /// Next Tab is available only when the pane has more than one tab.
    private func hasSeveralTabs() -> Bool {
        app.menuBars.menuBarItems["Go"].click()
        defer { app.typeKey(.escape, modifierFlags: []) }
        let next = app.menuItems["Next Tab"]
        return next.waitForExistence(timeout: 3) && next.isEnabled
    }

    private func quit() {
        app.typeKey("q", modifierFlags: .command)
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 15))
    }

    private func version() -> String? {
        let info = Self.stagedApp.appendingPathComponent("Contents/Info.plist")
        return NSDictionary(contentsOf: info)?["CFBundleShortVersionString"] as? String
    }

    private func waitForVersion(_ expected: String, timeout: TimeInterval = 60) {
        let deadline = Date().addingTimeInterval(timeout)
        while version() != expected, Date() < deadline { Thread.sleep(forTimeInterval: 0.5) }
        XCTAssertEqual(version(), expected, "The app on disk should be the newer version")
        Thread.sleep(forTimeInterval: 3)
    }

    private func capture(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}

private extension XCUIElement {
    func scrollToVisibleIfNeeded(in app: XCUIApplication) {
        guard waitForExistence(timeout: 5), !isHittable else { return }
        app.windows["Preferences"].scrollViews.allElementsBoundByIndex.last?.scroll(byDeltaX: 0, deltaY: -600)
    }
}
