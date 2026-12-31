import XCTest

/// Walks through the share window with sample servers. files.example offers three shares, single.example one,
/// and every other server stays silent.
final class ShareConnectionUITests: BaseUITest {
    /// Protects nothing but sample files.
    private let samplePassword = "sample2026"

    override func setUpWithError() throws {
        try super.setUpWithError()
        for share in ["Docs", "Café", "Photos 2026", "Only"] {
            try performFixtureMutation(action: "createDirectory", relativePath: share)
        }
        let servers = ["files.example": ["Docs", "Café", "Photos 2026"], "single.example": ["Only"]]
        try JSONEncoder().encode(servers).write(
            to: uiTestControlRootURL.appendingPathComponent(".detours-sample-shares.json"), options: .atomic
        )
    }

    func testWholeConnectionStaysInOneWindowInBothAppearances() throws {
        for theme in ["dark", "light"] {
            try applyAppearanceSettings(theme: theme, fontSize: 13, density: "comfortable")
            openWindow()
            capture(theme + " 1 address")
            app.typeText("files.example\r")

            let password = app.secureTextFields["sharePasswordField"]
            XCTAssertTrue(password.waitForExistence(timeout: 20), "The server should ask for a login")
            XCTAssertEqual(app.sheets.count, 1)
            capture(theme + " 2 login")
            app.typeText("walker\t")
            app.typeText("wrong\r")
            let problem = app.staticTexts["shareProblem"]
            XCTAssertTrue(problem.waitForExistence(timeout: 20), "A wrong password should be explained")
            XCTAssertEqual(app.textFields["shareUsernameField"].value as? String, "walker")
            capture(theme + " 3 wrong password")

            app.checkBoxes["Remember in Keychain"].click()
            password.click()
            app.typeText(samplePassword + "\r")
            let row = app.buttons["Café"]
            XCTAssertTrue(row.waitForExistence(timeout: 20), "The shares should be listed in the same window")
            XCTAssertEqual(app.sheets.count, 1)
            XCTAssertFalse(XCUIApplication(bundleIdentifier: "com.apple.NetAuthAgent").windows.firstMatch.exists)
            capture(theme + " 4 shares")
            app.typeKey(.escape, modifierFlags: [])
            XCTAssertTrue(app.sheets.firstMatch.waitForNonExistence(timeout: 5))
        }
    }

    func testKeyboardOpensTheChosenShareAndAnOpenOneAgain() throws {
        openWindow()
        app.typeText("files.example\r")
        try logIn()
        XCTAssertTrue(app.buttons["Café"].waitForExistence(timeout: 20))
        app.typeKey(.downArrow, modifierFlags: [])
        XCTAssertTrue(waitForCondition { self.app.buttons.matching(NSPredicate(format: "selected == true")).count == 1 })
        let chosen = try XCTUnwrap(app.buttons.matching(NSPredicate(format: "selected == true")).firstMatch.label as String?)
        app.typeKey(.return, modifierFlags: [])
        try expectFolder("/" + chosen)
        capture("5 opened " + chosen)

        openWindow()
        app.typeText("files.example/" + chosen + "\r")
        if app.secureTextFields["sharePasswordField"].waitForExistence(timeout: 5) { try logIn() }
        XCTAssertTrue(app.sheets.firstMatch.waitForNonExistence(timeout: 20), "An open share should simply open")
        try expectFolder("/" + chosen)
    }

    func testSingleShareOpensDirectly() throws {
        openWindow()
        app.typeText("single.example\r")
        try logIn()
        XCTAssertTrue(app.sheets.firstMatch.waitForNonExistence(timeout: 20), "A single share needs no choice")
        try expectFolder("/Only")
    }

    func testCancelWhileTheServerIsSilentReturnsToTheAddress() throws {
        openWindow()
        app.typeText("silent.example\r")
        XCTAssertTrue(app.sheets.firstMatch.staticTexts["Waiting for the server"].waitForExistence(timeout: 5))
        capture("6 connecting")
        app.typeKey(.escape, modifierFlags: [])
        let address = app.textFields["shareAddressField"]
        XCTAssertTrue(address.waitForExistence(timeout: 5))
        XCTAssertEqual(address.value as? String, "silent.example")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(app.sheets.firstMatch.waitForNonExistence(timeout: 5))
    }

    private func openWindow() {
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["Connect to Network Share..."].click()
        XCTAssertTrue(app.textFields["shareAddressField"].waitForExistence(timeout: 5))
    }

    private func logIn() throws {
        let password = app.secureTextFields["sharePasswordField"]
        XCTAssertTrue(password.waitForExistence(timeout: 20))
        app.checkBoxes["Remember in Keychain"].click()
        app.textFields["shareUsernameField"].click()
        app.typeKey("a", modifierFlags: .command)
        app.typeText("walker\t" + samplePassword + "\r")
    }

    private func expectFolder(_ path: String) throws {
        XCTAssertTrue(waitForCondition(timeout: 20) {
            (try? self.requestRemotePaneState(pane: "left"))?.displayedLocation?.hasSuffix(path) == true
                || (try? self.requestRemotePaneState(pane: "right"))?.displayedLocation?.hasSuffix(path) == true
        }, "\(path) should be open")
    }

    private func capture(_ name: String) {
        let picture = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
