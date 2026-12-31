import AppKit
import XCTest

final class ArchivePasswordUITests: BaseUITest {
    func testCreationControlsFollowSelectedFormat() throws {
        try runQualificationRepetitions(group: "archive") { iteration in
            self.runCreationControlsCycle(iteration: iteration)
        }
    }

    func testEscapeClosesTheWindowFromAnEmptyPasswordField() {
        selectRow(named: "file1.txt")
        chooseFileMenuItem("Archive...")
        let sheet = app.sheets.firstMatch
        XCTAssertTrue(sheet.existsOrWait(timeout: 3))
        sheet.checkBoxes["archivePasswordToggle"].click()
        XCTAssertTrue(sheet.secureTextFields["archivePasswordField"].existsOrWait(timeout: 2))
        // The first Escape closes the Passwords bubble that macOS shows under the field.
        attachScreenshot("archive-password-bubble", of: app.windows.firstMatch)
        app.typeKey(.escape, modifierFlags: [])
        if sheet.exists { app.typeKey(.escape, modifierFlags: []) }
        XCTAssertTrue(sheet.doesNotExistOrWait(timeout: 3))
    }

    private func runCreationControlsCycle(iteration: Int) {
        selectRow(named: "file1.txt")
        chooseFileMenuItem("Archive...")

        let sheet = app.sheets.firstMatch
        XCTAssertTrue(sheet.existsOrWait(timeout: 3), "Archive sheet should open")
        let formatPicker = sheet.popUpButtons["archiveFormatPicker"]
        let passwordToggle = sheet.checkBoxes["archivePasswordToggle"]
        XCTAssertTrue(formatPicker.existsOrWait(timeout: 2))
        XCTAssertTrue(passwordToggle.existsOrWait(timeout: 2))

        if iteration.isMultiple(of: 2) {
            chooseArchiveFormat("sevenZ")
            XCTAssertTrue(passwordToggle.isEnabled, "7Z should enable password encryption")
        }

        let passwordlessFormats = [("tarGz", "TAR.GZ"), ("tarBz2", "TAR.BZ2"), ("tarXz", "TAR.XZ")]
        let passwordlessFormat = passwordlessFormats[(iteration - 1) % passwordlessFormats.count]
        chooseArchiveFormat(passwordlessFormat.0)
        XCTAssertFalse(
            passwordToggle.isEnabled,
            "\(passwordlessFormat.1) should disable password encryption"
        )

        chooseArchiveFormat("zip")
        XCTAssertTrue(passwordToggle.isEnabled, "ZIP should enable password encryption")
        passwordToggle.click()
        let passwordField = sheet.secureTextFields["archivePasswordField"]
        XCTAssertTrue(passwordField.existsOrWait(timeout: 2))
        app.typeText("typed")
        XCTAssertEqual(sheet.textFields.firstMatch.value as? String, "file1", "A password must not land in the archive name")
        XCTAssertTrue(sheet.buttons["archiveConfirmButton"].isEnabled)
        let strong = sheet.radioButtons["archiveProtection-strong"]
        let older = sheet.radioButtons["archiveProtection-legacy"]
        XCTAssertTrue(strong.waitForExistence(timeout: 2))
        XCTAssertTrue(older.exists)
        XCTAssertTrue(strong.label.contains("Windows Explorer"))
        XCTAssertTrue(older.label.contains("not confidential"))
        strong.click()
        strong.typeKey(.downArrow, modifierFlags: [])
        XCTAssertTrue(waitForCondition(timeout: 2) { older.value as? Int == 1 })
        older.typeKey(.upArrow, modifierFlags: [])
        XCTAssertTrue(waitForCondition(timeout: 2) { strong.value as? Int == 1 })
        older.click()
        pastePassword(String(repeating: "a", count: 81), into: passwordField)
        XCTAssertTrue(sheet.staticTexts["This password is too long for ZIP. Try a shorter password or choose 7Z."].waitForExistence(timeout: 2))
        XCTAssertFalse(sheet.buttons["archiveConfirmButton"].isEnabled)
        strong.click()
        XCTAssertTrue(sheet.buttons["archiveConfirmButton"].isEnabled)
        pastePassword("café", into: passwordField)
        let warning = "Use up to 99 letters, digits and symbols, without accents or emoji. Choose 7Z for a longer password or one with accents."
        XCTAssertTrue(sheet.staticTexts[warning].waitForExistence(timeout: 2))
        XCTAssertFalse(sheet.buttons["archiveConfirmButton"].isEnabled)
        chooseArchiveFormat("sevenZ")
        XCTAssertFalse(older.exists)
        XCTAssertTrue(sheet.buttons["archiveConfirmButton"].isEnabled)
        sheet.buttons["Cancel"].click()
        XCTAssertTrue(sheet.doesNotExistOrWait(timeout: 2))
    }

    func testWrongPasswordShowsRetrySheet() throws {
        let archiveName = "ui-encrypted.zip"
        let payloadName = "ui-archive-secret.txt"
        let payloadURL = uiTestRootURL.appendingPathComponent(payloadName)
        // The runner cannot write into the guarded fixture root, so 7z builds the
        // archive in the runner's own temporary directory and the app imports it.
        let staging = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: staging) }
        addTeardownBlock { [self] in
            try? performFixtureMutation(action: "remove", relativePath: archiveName)
            try? performFixtureMutation(action: "remove", relativePath: payloadName)
        }
        let stagedArchive = staging.appendingPathComponent(archiveName)
        try Data("UI archive secret".utf8).write(to: staging.appendingPathComponent(payloadName))
        try createEncryptedAESZip(
            archiveURL: stagedArchive,
            payloadName: payloadName,
            workingDirectory: staging,
            password: "right-password"
        )
        try performFixtureMutation(
            action: "importFile",
            relativePath: archiveName,
            contents: stagedArchive.path
        )
        pressCharKey("r", modifiers: .command)
        XCTAssertTrue(waitForRow(named: archiveName, timeout: 3))

        selectRow(named: archiveName)
        chooseFileMenuItem("Extract Here")
        XCTAssertTrue(app.staticTexts["Password Required"].waitForExistence(timeout: 3))
        submitExtractionPassword("wrong-password")

        XCTAssertTrue(app.staticTexts["Incorrect Password"].waitForExistence(timeout: 5))
        XCTAssertFalse(FileManager.default.fileExists(atPath: payloadURL.path))
        XCTAssertFalse(hasTemporaryExtractionDirectory())

        submitExtractionPassword("right-password")
        XCTAssertTrue(waitForRow(named: payloadName, timeout: 5))
        XCTAssertEqual(try String(contentsOf: payloadURL, encoding: .utf8), "UI archive secret")
        XCTAssertFalse(hasTemporaryExtractionDirectory())
    }

    private func chooseArchiveFormat(_ identifier: String) {
        let picker = app.sheets.firstMatch.popUpButtons.firstMatch
        picker.click()
        let item = app.descendants(matching: .any)["archiveFormat-\(identifier)"]
        XCTAssertTrue(item.existsOrWait(timeout: 2), "\(identifier) archive format should exist")
        item.click()
    }

    private func pastePassword(_ password: String, into field: XCUIElement) {
        let pasteboard = NSPasteboard.general
        let priorString = pasteboard.string(forType: .string)
        defer {
            pasteboard.clearContents()
            if let priorString {
                _ = pasteboard.setString(priorString, forType: .string)
            }
        }

        pasteboard.clearContents()
        XCTAssertTrue(pasteboard.setString(password, forType: .string))
        field.click()
        field.typeKey("a", modifierFlags: .command)
        field.typeKey("v", modifierFlags: .command)
    }

    @MainActor
    func testAppleArchiveUtilityOpensAESZip() throws {
        try checkAppleReader(encryption: "ZipCrypto")
        try checkAppleReader(encryption: "AES256")
    }

    @MainActor
    private func checkAppleReader(encryption: String) throws {
        let staging = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: staging) }
        let file = staging.appendingPathComponent("reader-\(encryption).txt")
        let staged = staging.appendingPathComponent("reader-\(encryption).zip")
        let directory = UUID().uuidString
        try performFixtureMutation(action: "createDirectory", relativePath: directory)
        defer { try? performFixtureMutation(action: "remove", relativePath: directory) }
        let folder = uiTestRootURL.appendingPathComponent(directory)
        let archive = folder.appendingPathComponent(staged.lastPathComponent)
        let output = folder.appendingPathComponent(file.lastPathComponent)
        let content = Data("Archive compatibility".utf8)
        try content.write(to: file)
        try createEncryptedAESZip(archiveURL: staged, payloadName: file.lastPathComponent,
                                  workingDirectory: staging, password: "sample-password", encryption: encryption)
        try performFixtureMutation(action: "importFile", relativePath: directory + "/" + archive.lastPathComponent, contents: staged.path)
        let identifier = "com.apple.archiveutility"
        let finder = XCUIApplication(bundleIdentifier: "com.apple.finder")
        NSWorkspace.shared.activateFileViewerSelecting([archive])
        let window = finder.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 4))
        guard finder.wait(for: .runningForeground, timeout: 4),
              window.descendants(matching: .any)[archive.lastPathComponent].waitForExistence(timeout: 4) else {
            XCTFail("Finder did not show the test archive.")
            return
        }
        defer {
            if window.exists && window.descendants(matching: .any)[archive.lastPathComponent].exists {
                finder.activate()
                finder.typeKey("w", modifierFlags: .command)
            }
        }
        window.descendants(matching: .any)[archive.lastPathComponent].firstMatch.click()
        finder.typeKey("o", modifierFlags: .command)
        let reader = XCUIApplication(bundleIdentifier: identifier)
        let password = reader.secureTextFields.firstMatch
        guard password.waitForExistence(timeout: 5) else {
            XCTFail("Archive Utility did not ask for the ZIP password.")
            return
        }
        password.click()
        password.typeText("sample-password")
        password.typeKey(.return, modifierFlags: [])
        let extracted = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            (try? Data(contentsOf: output)) == content
        }, object: nil)
        guard XCTWaiter.wait(for: [extracted], timeout: 5) == .completed else {
            let files = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.hasPrefix("reader-") }
            var reason = "Reader closed"
            if reader.state == .runningForeground {
                reason = reader.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: " ")
                if reader.buttons["Cancel"].exists { reader.buttons["Cancel"].click() }
            }
            XCTFail("Apple could not read \(encryption). \(reason) Test folder contains \(files)")
            return
        }
        print("RESULT Apple opened \(encryption)")
    }

    private func submitExtractionPassword(_ password: String) {
        let field = app.secureTextFields["archiveExtractionPasswordField"]
        XCTAssertTrue(field.waitForExistence(timeout: 2))
        field.click()
        field.typeKey("a", modifierFlags: .command)
        field.typeText(password)
        app.buttons["archiveExtractionConfirmButton"].click()
    }

    private func createEncryptedAESZip(
        archiveURL: URL,
        payloadName: String,
        workingDirectory: URL,
        password: String,
        encryption: String = "AES256"
    ) throws {
        let appPath = try XCTUnwrap(ProcessInfo.processInfo.environment["DETOURS_UI_TEST_APP_PATH"])
        let executable = URL(fileURLWithPath: appPath).appendingPathComponent("Contents/MacOS/7zz").path
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.currentDirectoryURL = workingDirectory
        process.arguments = [
            "a", "-bd", "-y", "-tzip", "-mem=\(encryption)", "-p\(password)",
            archiveURL.path, payloadName,
        ]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        XCTAssertEqual(process.terminationStatus, 0)
    }

    private func hasTemporaryExtractionDirectory() -> Bool {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: uiTestRootURL.path)) ?? []
        return names.contains { $0.hasPrefix(".detours-extract-") }
    }
}
