import AppKit
import XCTest

/// Plays the product clip while Xcode records the screen. The recording is kept in the result bundle.
final class ClipRecordingTests: BaseUITest {
    /// A throwaway container, reached through devtest, with a tidy home folder and the taskflow sample project.
    /// Its key is devtest's own.
    private let serverName = "web-server"
    private let serverFingerprint = "SHA256:uvGrK9oDb9pIPpBLi5bm0w0ObUIT1SY5ciQaMNuE0lU"
    private let bundleName = "Secrets.sparsebundle"
    /// Protects nothing but sample files.
    private let samplePassword = "sample2026"
    private var events: [String] = []
    /// XCTest adds about a quarter of a second of its own before it delivers a key or a click.
    private let keyLead: TimeInterval = 0.25

    override func configureLaunchEnvironment(_ environment: inout [String: String]) {
        environment["DETOURS_UI_TEST_RELEASE_CAPTURE"] = "1"
    }

    func testPlayClip() throws {
        guard uiTestControlRootURL.path.contains("/clip-") else {
            throw XCTSkip("The clip needs a run named clip- and the sample files in ~/Projects/Clients")
        }
        try prepareStage()

        try playBasics()
        try playServer()
        try playPreview()
        try playSearch()
        playGit()
        try playEdit()
        try playDiskImage()
        try playCopyAndUndo()
        try playNewYear()
        try playArchive()
        try playLock()
        note("end")

        let window = app.windows.firstMatch.frame
        events.append("window \(window.minX) \(window.minY) \(window.width) \(window.height)")
        let screen = try screenSize()
        events.append("screen \(screen.width) \(screen.height)")
        let scenes = XCTAttachment(string: events.joined(separator: "\n"))
        scenes.name = "clip-scenes"
        scenes.lifetime = .keepAlways
        add(scenes)
    }

    /// Two panes, a tab and a folder, without touching the mouse.
    private func playBasics() throws {
        scene("basics")
        hold(0.6)
        press(.tab, shows: "tab")
        hold(0.9)
        press("t", .command, shows: "\u{2318}+T")
        hold(0.7)
        press(.return, shows: "\u{23CE} return")
        try expectLocation(suffix: "/Accounts 2026", pane: "right")
        hold(1.1)
        press(.tab, shows: "tab")
        hold(0.6)
        press(.rightArrow, shows: "\u{2192}")
        XCTAssertTrue(row("Q1 2026", pane: "left").waitForExistence(timeout: 5), "The folder should expand in the list")
        hold(1.4)
    }

    private func playDiskImage() throws {
        scene("image")
        note("cut")
        clickRow(bundleName, in: app.leftPaneOutlineView)
        note("resume")
        hold(1.2)
        press(.return, shows: "\u{23CE} return")
        let field = XCUIApplication(bundleIdentifier: "com.apple.SecurityAgent").secureTextFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "macOS should ask for the sample password")
        zoom(to: offCamera { field.frame }.insetBy(dx: -200, dy: -130))
        hold(0.8)
        type(samplePassword, into: field)
        hold(0.4)
        key("\u{23CE} return")
        hold(keyLead)
        field.typeText("\n")
        zoomOut()
        try expectLocation(suffix: "/Secrets", pane: "left")
        hold(1.6)
    }

    /// Steps through the documents in the project's docs folder on the server.
    private func playPreview() throws {
        scene("preview")
        note("cut")
        try chooseFolder("docs", pane: "right")
        try placePreviewOverLeftPane()
        note("resume")
        hold(0.3)
        press(" ", shows: "space")
        hold(1.5)
        for _ in 0..<3 {
            press(.downArrow, shows: "\u{2193}")
            hold(1.3)
        }
        press(" ", shows: "space")
        hold(0.4)
    }

    private func chooseFolder(_ name: String, pane: String) throws {
        point(label(name, pane: pane)).doubleClick()
        try expectLocation(suffix: "/" + name, pane: pane)
    }

    /// Detours remembers where the preview was, so put it where the list and the filename stay in view.
    private func placePreviewOverLeftPane() throws {
        let first = "Hosting agreement.pdf"
        point(label(first, pane: "right")).click()
        app.typeKey(" ", modifierFlags: [])
        let preview = app.windows[first]
        XCTAssertTrue(preview.waitForExistence(timeout: 15))
        let corner = preview.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 1)).withOffset(CGVector(dx: -3, dy: -3))
        let shrink = CGVector(dx: 660 - preview.frame.width, dy: 620 - preview.frame.height)
        corner.click(forDuration: 0.3, thenDragTo: corner.withOffset(shrink))
        let list = app.rightPaneOutlineView.frame
        let handle = preview.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 300, dy: 12))
        let shift = CGVector(dx: list.minX - 8 - preview.frame.maxX, dy: list.minY - 70 - preview.frame.minY)
        handle.click(forDuration: 0.3, thenDragTo: handle.withOffset(shift))
        app.typeKey(" ", modifierFlags: [])
        XCTAssertTrue(preview.waitForNonExistence(timeout: 5))
    }

    private func playServer() throws {
        scene("server")
        note("cut")
        app.typeKey(.leftArrow, modifierFlags: [])
        app.typeKey(.tab, modifierFlags: [])
        app.typeKey("w", modifierFlags: .command)
        try expectLocation(suffix: "/Clients", pane: "right")
        let server = app.staticTexts[serverName].firstMatch.frame
        note("resume")
        hold(0.2)
        click(at: server)
        try expectConnected(pane: "right")
        // Otherwise the server's tooltip opens over the sidebar.
        offCamera { point(app.rightPaneOutlineView.frame).hover() }
        hold(1.4)
        press("p", .command, shows: "\u{2318}+P")
        let quickOpen = app.windows.containing(.textField, identifier: "quickNavSearchField").firstMatch
        XCTAssertTrue(quickOpen.waitForExistence(timeout: 5))
        zoom(to: offCamera { topOfPanel(quickOpen) })
        hold(0.6)
        type("taskflow", into: app)
        XCTAssertTrue(app.staticTexts["quickNavResultPath"].firstMatch.waitForExistence(timeout: 10))
        hold(1.2)
        press(.return, shows: "\u{23CE} return")
        zoomOut()
        try expectLocation(suffix: "/taskflow", pane: "right")
        XCTAssertTrue(row("README.md", pane: "right").waitForExistence(timeout: 10))
        hold(1)
    }

    /// Three documents on the server hold the phrase. They appear while it is typed and open beside the list.
    private func playSearch() throws {
        scene("search")
        note("cut")
        app.typeKey(.leftArrow, modifierFlags: .command)
        try expectLocation(suffix: "/taskflow", pane: "right")
        XCTAssertTrue(row("README.md", pane: "right").waitForExistence(timeout: 10))
        note("resume")
        hold(0.3)
        press("f", [.command, .shift], shows: "\u{21E7}+\u{2318}+F")
        XCTAssertTrue(app.textFields["contentSearchField"].waitForExistence(timeout: 5))
        let panel = app.windows.containing(.textField, identifier: "contentSearchField").firstMatch
        zoom(to: offCamera { topOfPanel(panel) })
        hold(0.6)
        type("notice period", into: app)
        // Asking for the rows holds up the app, so the matches get to appear first.
        hold(2.6)
        let results = panel.descendants(matching: .any).matching(identifier: "contentSearchResult")
        XCTAssertTrue(offCamera { waitForCondition(timeout: 20) { results.count == 3 } }, "Three documents should hold the phrase")
        press(.downArrow, shows: "\u{2193}")
        hold(0.6)
        press(" ", shows: "space")
        let documents = ["Renewals.xlsx", "Hosting agreement.pdf", "Support contract.docx"]
        let preview = app.windows.matching(NSPredicate(format: "title IN %@", documents)).firstMatch
        XCTAssertTrue(preview.waitForExistence(timeout: 15), "The first document should open beside the results")
        zoom(to: offCamera { panel.frame.union(preview.frame) }.insetBy(dx: -16, dy: -16))
        hold(2.8)
        press(.downArrow, shows: "\u{2193}")
        hold(2)
        note("cut")
        app.typeKey(.escape, modifierFlags: [])
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(panel.waitForNonExistence(timeout: 5))
        zoomOut()
        note("resume")
        hold(0.6)
    }

    private func playGit() {
        scene("git")
        note("cut")
        XCTAssertTrue(row("README.md", pane: "right").waitForExistence(timeout: 10))
        point(label("api", pane: "right")).click()
        note("resume")
        let names = offCamera { app.rightPaneOutlineView.frame }
        hold(0.2)
        zoom(to: CGRect(x: names.minX, y: names.minY, width: 460, height: 340))
        hold(2.4)
        press(.rightArrow, shows: "\u{2192}")
        hold(4)
        press(.leftArrow, shows: "\u{2190}")
        hold(0.3)
        zoomOut()
    }

    /// Opens the file in TextEdit. Detours sends the saved change back to the server.
    private func playEdit() throws {
        scene("edit")
        try click("requirements.txt", pane: "right")
        hold(0.3)
        press(.return, shows: "\u{23CE} return")
        note("cut", after: 0.5)
        let editor = XCUIApplication(bundleIdentifier: "com.apple.TextEdit")
        let window = editor.windows["requirements.txt"].firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 15), "The server file should open in TextEdit")
        XCTAssertEqual(editor.windows.count, 1, "TextEdit should not bring back older windows")
        let file = row("requirements.txt", pane: "right").staticTexts["requirements.txt"].frame
        placeEditor(window, rightEdge: app.rightPaneOutlineView.frame.minX - 8, bottom: file.maxY + 24)
        try chooseMenu("Edit", "Spelling and Grammar", "Check Spelling While Typing", in: editor)
        for _ in 0..<3 { try chooseMenu("Format", "Font", "Bigger", in: editor) }
        editor.typeKey(.downArrow, modifierFlags: .command)
        zoom(to: window.frame.union(file.insetBy(dx: -40, dy: 0)))
        note("resume")
        hold(0.9)
        type("celery>=5.4.0", into: editor)
        hold(0.6)
        key("\u{2318}+S")
        hold(keyLead)
        editor.typeKey("s", modifierFlags: .command)
        XCTAssertTrue(waitForCondition(timeout: 10) {
            ((try? self.requestRemotePaneState(pane: "right"))?.gitStatuses ?? [:]).keys.contains { $0.hasSuffix("/requirements.txt") }
        }, "The saved file should get a Git marker")
        mark(CGRect(x: file.minX, y: file.minY, width: file.width + 22, height: file.height))
        hold(2.2)
        note("cut")
        XCTAssertEqual(
            try requestRemotePaneState(pane: "right").selectedLocations.map { ($0 as NSString).lastPathComponent }, ["requirements.txt"],
            "The saved file should stay selected"
        )
        editor.typeKey("w", modifierFlags: .command)
        editor.typeKey("q", modifierFlags: .command)
        app.activate()
        zoomOut()
        note("resume")
        hold(0.8)
    }

    private func chooseMenu(_ menu: String, _ submenu: String, _ item: String, in editor: XCUIApplication) throws {
        let bar = editor.menuBars.menuBarItems[menu]
        bar.click()
        bar.menuItems[submenu].hover()
        let target = bar.menuItems[item]
        XCTAssertTrue(target.waitForExistence(timeout: 3), "TextEdit should offer \(item)")
        target.click()
    }

    /// Beside the file it belongs to, so the text and the Git marker are in view together.
    private func placeEditor(_ window: XCUIElement, rightEdge: CGFloat, bottom: CGFloat) {
        let corner = window.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 1)).withOffset(CGVector(dx: -3, dy: -3))
        let resize = CGVector(dx: 430 - window.frame.width, dy: 330 - window.frame.height)
        corner.click(forDuration: 0.3, thenDragTo: corner.withOffset(resize))
        let handle = window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 330, dy: 12))
        let shift = CGVector(dx: rightEdge - window.frame.maxX, dy: bottom - window.frame.maxY)
        handle.click(forDuration: 0.3, thenDragTo: handle.withOffset(shift))
    }

    private func playCopyAndUndo() throws {
        scene("copy")
        let (target, source) = offCamera { (label("Keys", pane: "left"), label("credentials.json", pane: "right")) }
        hold(0.2)
        click(at: target)
        hold(0.9)
        click(at: source)
        hold(0.7)
        press(.F5, shows: "F5")
        XCTAssertTrue(row("credentials.json", pane: "left").waitForExistence(timeout: 10))
        mark(offCamera { label("credentials.json", pane: "left") })
        hold(2)

        scene("undo")
        let folder = offCamera { label("docs", pane: "right") }
        hold(0.2)
        zoom(to: CGRect(x: folder.minX - 60, y: folder.minY - 100, width: 460, height: 340))
        hold(0.8)
        click(at: folder)
        hold(0.7)
        press(.delete, .command, shows: "\u{2318}+\u{232B}")
        let docs = row("docs", pane: "right")
        XCTAssertTrue(docs.waitForNonExistence(timeout: 10), "The server folder should be deleted")
        hold(1.6)
        press("z", .command, shows: "\u{2318}+Z")
        XCTAssertTrue(docs.waitForExistence(timeout: 10), "Undo should bring the server folder back")
        mark(folder)
        hold(2)
        zoomOut()
    }

    private func playLock() throws {
        scene("lock")
        let (volume, eject) = offCamera { () -> (CGRect, CGRect) in
            let volume = app.staticTexts.matching(identifier: "Secrets").allElementsBoundByIndex.map(\.frame).min { $0.minX < $1.minX } ?? .zero
            let eject = app.buttons.allElementsBoundByIndex.map(\.frame)
                .first { abs($0.midY - volume.midY) < 8 && $0.minX > volume.maxX && $0.minX < volume.minX + 160 } ?? .zero
            return (volume, eject)
        }
        XCTAssertFalse(eject.isEmpty, "The disk image should have an eject button in the sidebar")
        zoom(to: volume.union(eject).insetBy(dx: -200, dy: -120))
        hold(0.8)
        click(at: eject)
        XCTAssertTrue(
            waitForCondition(timeout: 15) { !FileManager.default.fileExists(atPath: "/Volumes/Secrets") },
            "Ejecting should lock the disk image"
        )
        hold(1.5)
        zoomOut()
        hold(1.2)
    }

    private func playNewYear() throws {
        scene("year")
        note("cut")
        point(label("Contract.docx", pane: "left")).click()
        app.typeKey(.leftArrow, modifierFlags: .command)
        try expectLocation(suffix: "/Clients", pane: "left")
        let accounts = row("Accounts 2026", pane: "left").staticTexts["Accounts 2026"].frame
        note("resume")
        hold(0.5)
        tap(accounts, "twice")
        point(accounts).rightClick()
        hold(0.7)
        let item = offCamera { app.menuItems["Duplicate Structure..."].frame }
        click(at: item)
        let confirm = app.buttons["Duplicate"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        zoom(to: offCamera { confirm.frame }.offsetBy(dx: -110, dy: -110).insetBy(dx: -160, dy: -130))
        hold(1.8)
        press(.return, shows: "\u{23CE} return")
        zoomOut()
        XCTAssertTrue(row("Accounts 2027", pane: "left").waitForExistence(timeout: 10))
        hold(0.6)
        press(.rightArrow, [.shift, .option], shows: "\u{21E7}+\u{2325}+\u{2192}")
        hold(2.4)
    }

    private func playArchive() throws {
        scene("archive")
        press(.upArrow, shows: "\u{2191}")
        hold(0.3)
        press("a", [.command, .shift], shows: "\u{21E7}+\u{2318}+A")
        let picker = app.descendants(matching: .any).matching(identifier: "archiveFormatPicker").firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        zoom(to: offCamera { picker.frame }.offsetBy(dx: 150, dy: -10).insetBy(dx: -190, dy: -205))
        offCamera {
            if picker.value as? String != "7Z" {
                point(picker.frame).click()
                app.menuItems["7Z"].firstMatch.click()
            }
        }
        hold(0.8)
        click(at: offCamera { app.descendants(matching: .any).matching(identifier: "archivePasswordToggle").firstMatch.frame })
        hold(0.3)
        offCamera { app.secureTextFields["archivePasswordField"].firstMatch.click() }
        type(samplePassword, into: app)
        hold(0.6)
        press(.return, shows: "\u{23CE} return")
        zoomOut()
        XCTAssertTrue(row("Accounts 2026.7z", pane: "left").waitForExistence(timeout: 20), "The encrypted 7Z should appear in the list")
        hold(2)
    }

    private func prepareStage() throws {
        try applyAppearanceSettings(theme: "dark", fontSize: 16, density: "comfortable")
        try resizeMainWindow(width: 1280, height: 680)
        try centreWindow()

        app.rightPaneOutlineView.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).click()
        app.typeKey("k", modifierFlags: .command)
        let sheet = app.sheets.firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))
        app.typeText(serverName)
        app.typeKey(.return, modifierFlags: [])
        let trust = app.sheets.buttons["Trust Server"].firstMatch
        XCTAssertTrue(trust.waitForExistence(timeout: 10))
        let shown = NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", serverFingerprint, serverFingerprint)
        XCTAssertTrue(app.staticTexts.matching(shown).firstMatch.exists, "The key must match devtest's verified public key")
        trust.click()
        try expectConnected(pane: "right")
        try dismissTrashExplanation()
        app.typeKey(.leftArrow, modifierFlags: .command)
        try openLocal("Clients", pane: "right")

        app.leftPaneOutlineView.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).click()
        try openLocal("Clients", pane: "left")
        clickRow(bundleName, in: app.leftPaneOutlineView)
        app.rightPaneOutlineView.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).click()
        clickRow("Accounts 2026", in: app.leftPaneOutlineView)
        hold(2)
    }

    /// The recording covers one screen, so the whole window has to be on it.
    private func centreWindow() throws {
        let window = app.windows.firstMatch
        let screen = try screenSize()
        let titleBar = window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: window.frame.width / 2, dy: 12))
        let shift = (screen.width - window.frame.width) / 2 - window.frame.minX
        titleBar.click(forDuration: 0.3, thenDragTo: titleBar.withOffset(CGVector(dx: shift, dy: 0)))
        XCTAssertTrue(
            waitForCondition(timeout: 5) { abs(window.frame.midX - screen.width / 2) < 4 && window.frame.width == 1280 },
            "The window should sit in the middle of the \(screen) screen, was \(window.frame)"
        )
    }

    /// In points. A screenshot of a Retina screen reports pixels.
    private func screenSize() throws -> CGSize {
        try XCTUnwrap(NSScreen.screens.first).frame.size
    }

    /// The first server delete explains the server's Trash once. Each run starts with fresh settings,
    /// so meet it off camera with a folder made for the purpose.
    private func dismissTrashExplanation() throws {
        // An empty spot clears the selection, so the folder is made in Home and not inside a listed folder.
        app.rightPaneOutlineView.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97)).click()
        pressF7Key()
        XCTAssertTrue(waitForCondition(timeout: 10) {
            (try? self.requestRemotePaneState(pane: "right").firstResponderDescription) == "NSTextView"
        }, "The new folder's name should be ready to edit")
        app.typeKey(.return, modifierFlags: [])
        let folder = app.rightPaneOutlineView.outlineRow(withStaticText: "Folder")
        XCTAssertTrue(folder.waitForExistence(timeout: 10))
        hold(1)
        app.typeKey(.delete, modifierFlags: .command)
        let confirm = app.buttons["OK"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "The server Trash should be explained once")
        confirm.click()
        XCTAssertTrue(folder.waitForNonExistence(timeout: 10))
        hold(0.5)
    }

    /// Walks from Home, because Spotlight may not have indexed a new sample folder yet.
    private func openLocal(_ name: String, pane: String) throws {
        let outline = pane == "left" ? app.leftPaneOutlineView : app.rightPaneOutlineView
        app.buttons.matching(identifier: "homeButton").element(boundBy: pane == "left" ? 0 : 1).click()
        for folder in ["Projects", name] {
            let row = outline.outlineRow(withStaticText: folder)
            XCTAssertTrue(row.waitForExistence(timeout: 10), "\(folder) should be listed in the \(pane) pane")
            row.staticTexts[folder].doubleClick()
            try expectLocation(suffix: "/" + folder, pane: pane)
        }
    }

    private func expectConnected(pane: String) throws {
        XCTAssertTrue(waitForCondition(timeout: 30) {
            let state = try? self.requestRemotePaneState(pane: pane)
            return state?.connectionStates.values.contains("connected") == true
                && state?.displayedLocation?.hasPrefix("/home/") == true
        }, "The \(pane) pane should show the server")
    }

    private func expectLocation(suffix: String, pane: String) throws {
        XCTAssertTrue(waitForCondition(timeout: 15) {
            (try? self.requestRemotePaneState(pane: pane))?.displayedLocation?.hasSuffix(suffix) == true
        }, "The \(pane) pane should show \(suffix)")
    }

    private func hold(_ seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }

    // MARK: - Playing on camera

    private func row(_ name: String, pane: String) -> XCUIElement {
        (pane == "left" ? app.leftPaneOutlineView : app.rightPaneOutlineView).outlineRow(withStaticText: name)
    }

    /// Where a name is listed.
    private func label(_ name: String, pane: String) -> CGRect {
        let target = row(name, pane: pane)
        XCTAssertTrue(target.waitForExistence(timeout: 5), "\(name) should be listed in the \(pane) pane")
        return target.staticTexts[name].frame
    }

    private func click(_ name: String, pane: String) throws {
        let frame = offCamera { () -> CGRect in
            let target = row(name, pane: pane)
            XCTAssertTrue(target.waitForExistence(timeout: 5), "\(name) should be listed in the \(pane) pane")
            return target.staticTexts[name].frame
        }
        click(at: frame)
    }

    private func click(at frame: CGRect) {
        tap(frame)
        point(frame).click()
    }

    private func point(_ frame: CGRect) -> XCUICoordinate {
        let origin = app.windows.firstMatch.frame.origin
        return app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX - origin.x, dy: frame.midY - origin.y))
    }

    private func press(_ pressed: XCUIKeyboardKey, _ modifiers: XCUIElement.KeyModifierFlags = [], shows label: String) {
        key(label)
        hold(keyLead)
        app.typeKey(pressed, modifierFlags: modifiers)
    }

    private func press(_ pressed: String, _ modifiers: XCUIElement.KeyModifierFlags = [], shows label: String) {
        key(label)
        hold(keyLead)
        app.typeKey(pressed, modifierFlags: modifiers)
    }

    /// The test looks something up while nothing moves on screen. The editor leaves that time out.
    private func offCamera<Value>(_ lookUp: () -> Value) -> Value {
        note("cut")
        defer { note("resume") }
        return lookUp()
    }

    private func scene(_ name: String) {
        note("scene " + name)
    }

    /// Asks the editor to fill the picture with this part of the screen.
    private func zoom(to area: CGRect) {
        note("zoom \(area.minX) \(area.minY) \(area.width) \(area.height)")
    }

    /// Asks the editor to outline what matters for a moment.
    private func mark(_ area: CGRect) {
        note("mark \(area.minX) \(area.minY) \(area.width) \(area.height)")
    }

    private func zoomOut() {
        note("zoom")
    }

    /// A key is shown before it is pressed, so the viewer knows what caused the change.
    private func key(_ label: String) {
        note("key " + label)
    }

    /// Types one letter at a time. XCTest pauses between letters, and the editor evens out the pace.
    private func type(_ text: String, into target: XCUIElement) {
        note("typing \(text.count)")
        for letter in text { target.typeText(String(letter)) }
        note("typed")
    }

    /// The search field and the first results.
    private func topOfPanel(_ panel: XCUIElement) -> CGRect {
        CGRect(x: panel.frame.minX, y: panel.frame.minY, width: panel.frame.width, height: 330)
    }

    /// The pointer gets a ring that closes in and spreads out again on the click.
    private func tap(_ frame: CGRect, _ clicks: String = "once") {
        note("tap \(frame.midX) \(frame.midY) \(clicks)")
        hold(keyLead)
    }

    /// Notes what happens when, so captions and keys can be placed on the recording.
    private func note(_ event: String, after delay: TimeInterval = 0) {
        events.append(String(format: "%.3f ", Date().timeIntervalSince1970 + delay) + event)
    }
}
