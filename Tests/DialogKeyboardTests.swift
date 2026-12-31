import AppKit
import XCTest
@testable import Detours

@MainActor
final class DialogKeyboardTests: XCTestCase {
    private func key(_ code: UInt16, in window: NSWindow) throws -> NSEvent {
        let text = code == 53 ? "\u{1b}" : "\r"
        return try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                                              timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                              characters: text, charactersIgnoringModifiers: text,
                                              isARepeat: false, keyCode: code))
    }

    private func parentWindow() -> NSWindow {
        _ = NSApplication.shared
        let parent = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 680, height: 540),
                              styleMask: [.titled], backing: .buffered, defer: false)
        parent.isReleasedWhenClosed = false
        return parent
    }

    func testFormSheetsStartInTheirInputFieldAndEscapeCancels() async throws {
        let parent = parentWindow()
        defer { parent.close() }
        let folder = try createTempDirectory()
        defer { cleanupTempDirectory(folder) }
        let list = FileListViewController()
        parent.contentViewController = list
        list.loadDirectory(folder)
        await list.dataSource.currentLoadTask?.value
        let archive = ArchiveModel(sourceURLs: [folder])
        let duplicate = DuplicateStructureModel(sourceURL: folder)
        let forms: [(String, String, () -> Void)] = [
            ("Connect", "", {
                Task { @MainActor in
                    let result = await ShareConnectionWindowController(model: ShareConnectionModel()).connect(over: parent)
                    XCTAssertNil(result)
                }
            }),
            ("Add Host", "", {
                AddRemoteHostWindowController(model: AddRemoteHostModel(suggestions: []))
                    .present(over: parent) { _ in XCTFail("Added") }
            }),
            ("Archive", archive.archiveName, {
                ArchiveWindowController(sourceURLs: [folder]) { _ in XCTFail("Archived") }.present(from: parent)
            }),
            ("Duplicate", duplicate.folderName, {
                DuplicateStructureWindowController(sourceURL: folder) { _, _ in XCTFail("Duplicated") }.present(from: parent)
            }),
            ("New File", "Untitled", { list.promptForNewFile() }),
            ("Password", "", {
                ArchivePasswordSheet(archive: .local(folder), incorrectPassword: true) { _ in XCTFail("Submitted") }
                    .present(from: parent)
            })
        ]
        for (name, text, present) in forms {
            present()
            for _ in 0..<50 where parent.attachedSheet == nil { try await Task.sleep(for: .milliseconds(10)) }
            let sheet = try XCTUnwrap(parent.attachedSheet, name)
            sheet.becomeKey()
            for _ in 0..<50 where !(sheet.firstResponder is NSTextView) { try await Task.sleep(for: .milliseconds(10)) }
            XCTAssertEqual((sheet.firstResponder as? NSTextView)?.string, text, name)
            NSApp.sendEvent(try key(53, in: sheet))
            for _ in 0..<50 where parent.attachedSheet != nil { try await Task.sleep(for: .milliseconds(10)) }
            XCTAssertNil(parent.attachedSheet, name)
            if parent.attachedSheet != nil { parent.endSheet(sheet) }
        }
    }

    func testEscapeOnlyCancelsTheFrontSheet() throws {
        let parent = parentWindow()
        defer { parent.close() }
        let folder = try createTempDirectory()
        defer { cleanupTempDirectory(folder) }
        DuplicateStructureWindowController(sourceURL: folder) { _, _ in XCTFail("Duplicated") }.present(from: parent)
        let form = try XCTUnwrap(parent.attachedSheet)
        let alert = NSAlert()
        alert.addButton(withTitle: "OK")
        alert.beginDismissibleSheet(for: form) { _ in }
        let warning = try XCTUnwrap(form.attachedSheet)
        NSApp.sendEvent(try key(53, in: warning))
        XCTAssertNil(form.attachedSheet)
        XCTAssertTrue(parent.attachedSheet === form)
        NSApp.sendEvent(try key(53, in: form))
        XCTAssertNil(parent.attachedSheet)
    }

    func testReturnAcceptsValidArchiveAndFolderNames() async throws {
        let parent = parentWindow()
        defer { parent.close() }
        let folder = try createTempDirectory()
        defer { cleanupTempDirectory(folder) }
        let format = UserDefaults.standard.object(forKey: "Detours.LastArchiveFormat")
        defer { UserDefaults.standard.set(format, forKey: "Detours.LastArchiveFormat") }
        var actions: [String] = []
        let forms: [() -> Void] = [
            { ArchiveWindowController(sourceURLs: [folder]) { _ in actions.append("Archive") }.present(from: parent) },
            { DuplicateStructureWindowController(sourceURL: folder) { _, _ in actions.append("Duplicate") }.present(from: parent) }
        ]
        for present in forms {
            present()
            let sheet = try XCTUnwrap(parent.attachedSheet)
            sheet.becomeKey()
            for _ in 0..<50 where !(sheet.firstResponder is NSTextView) { try await Task.sleep(for: .milliseconds(10)) }
            let event = try key(36, in: sheet)
            if !sheet.performKeyEquivalent(with: event) { sheet.sendEvent(event) }
            for _ in 0..<50 where parent.attachedSheet != nil { try await Task.sleep(for: .milliseconds(10)) }
            XCTAssertNil(parent.attachedSheet, sheet.title)
            if parent.attachedSheet != nil { parent.endSheet(sheet) }
        }
        XCTAssertEqual(actions, ["Archive", "Duplicate"])
    }

    func testAddHostFailureRestoresSelectionForEscapeAndReplacement() async throws {
        let parent = parentWindow()
        defer { parent.close() }
        for replace in [false, true] {
            let model = AddRemoteHostModel(suggestions: [])
            model.sshTarget = "unknown"
            let controller = AddRemoteHostWindowController(model: model, scan: { _ in
                try await Task.sleep(for: .milliseconds(80))
                throw SSHHostTrustError.keyScanFailed("getaddrinfo unknown")
            })
            controller.present(over: parent) { _ in XCTFail("Unexpected host") }
            let sheet = try await submitHost(in: parent)
            for _ in 0..<100 where model.errorMessage == nil { try await Task.sleep(for: .milliseconds(10)) }
            XCTAssertNotNil(model.errorMessage)
            for _ in 0..<100 where (sheet.firstResponder as? NSTextView)?.selectedRange().length != 7 {
                try await Task.sleep(for: .milliseconds(10))
            }
            let editor = try XCTUnwrap(sheet.firstResponder as? NSTextView)
            XCTAssertEqual(editor.selectedRange(), NSRange(location: 0, length: 7))
            if replace {
                editor.insertText("next", replacementRange: editor.selectedRange())
                XCTAssertEqual(model.sshTarget, "next")
            }
            sheet.sendEvent(try key(53, in: sheet))
            XCTAssertNil(parent.attachedSheet)
        }
    }

    func testEscapeDuringAddHostCancelsScanAndIgnoresLateKey() async throws {
        let parent = parentWindow()
        defer { parent.close() }
        let model = AddRemoteHostModel(suggestions: [])
        model.sshTarget = "waiting"
        let started = expectation(description: "Connection started")
        let cancelled = expectation(description: "Scan cancelled")
        let controller = AddRemoteHostWindowController(model: model, scan: { target in
            started.fulfill()
            do { try await Task.sleep(for: .seconds(5)) } catch is CancellationError { cancelled.fulfill() }
            return SSHScannedHostKey(hostPattern: target, keyType: "test", publicKey: "test", fingerprint: "test")
        })
        controller.present(over: parent) { _ in XCTFail("Unexpected host") }
        let sheet = try await submitHost(in: parent)
        await fulfillment(of: [started], timeout: 1)
        let task = try XCTUnwrap(model.connectionTask)
        sheet.makeFirstResponder(nil)
        sheet.sendEvent(try key(53, in: sheet))
        XCTAssertNil(parent.attachedSheet)
        await fulfillment(of: [cancelled], timeout: 1)
        await task.value
        XCTAssertNil(sheet.attachedSheet)
        XCTAssertNil(model.errorMessage)
    }

    private func submitHost(in parent: NSWindow) async throws -> NSWindow {
        let sheet = try XCTUnwrap(parent.attachedSheet)
        sheet.becomeKey()
        for _ in 0..<50 where !(sheet.firstResponder is NSTextView) { try await Task.sleep(for: .milliseconds(10)) }
        let event = try key(36, in: sheet)
        if !sheet.performKeyEquivalent(with: event) { sheet.sendEvent(event) }
        return sheet
    }

    func testRiskyAlertsDefaultToCancel() async throws {
        let parent = parentWindow()
        defer { parent.close() }
        for choices in [["Keep Mine", "Keep Server Copy"], ["Trust Server"]] {
            for code: UInt16 in [53, 36, 76] {
                let alert = NSAlert()
                for title in choices { alert.addButton(withTitle: title) }
                alert.addDefaultCancelButton()
                var result: NSApplication.ModalResponse?
                alert.beginDismissibleSheet(for: parent, onReturn: .cancel) { result = $0 }
                let sheet = try XCTUnwrap(parent.attachedSheet)
                XCTAssertEqual(sheet.defaultButtonCell?.title, "Cancel")
                NSApp.sendEvent(try key(code, in: sheet))
                for _ in 0..<50 where result == nil { try await Task.sleep(for: .milliseconds(10)) }
                XCTAssertNil(parent.attachedSheet)
                if parent.attachedSheet != nil { parent.endSheet(sheet) }
                XCTAssertEqual(result, .cancel)
            }
        }
    }

    func testInformationSheetsCloseWithEscapeAndReturn() async throws {
        let parent = parentWindow()
        defer { parent.close() }
        for code: UInt16 in [53, 36, 76] {
            let alert = NSAlert()
            alert.addButton(withTitle: "OK")
            var response: NSApplication.ModalResponse?
            alert.beginDismissibleSheet(for: parent) { response = $0 }
            let warning = try XCTUnwrap(parent.attachedSheet)
            NSApp.sendEvent(try key(code, in: warning))
            XCTAssertEqual(response, code == 53 ? .cancel : .alertFirstButtonReturn)
            XCTAssertNil(parent.attachedSheet)

            var dismissed = false
            let diagnostics = RemoteConnectionDiagnostics(summary: "Offline", sshStderr: "", daemonStderrTail: "")
            ConnectionErrorWindowController(hostName: "Test", diagnostics: diagnostics)
                .present(over: parent) { dismissed = true }
            let sheet = try XCTUnwrap(parent.attachedSheet)
            sheet.sendEvent(try key(code, in: sheet))
            XCTAssertTrue(dismissed)
            XCTAssertNil(parent.attachedSheet)
        }
    }

    func testRemoteWorkWindowsCloseOnlyOnEscape() throws {
        _ = NSApplication.shared
        let snapshot = RemoteInfoSnapshot(name: "file", kind: "Text", host: "host", path: "/file", size: "3",
                                          modified: "Today", hidden: "No", readable: "Yes", symlinkTarget: nil)
        let info = RemoteInfoWindowController(snapshot: snapshot, icon: NSImage())
        let controllers: [NSWindowController] = [info, RemoteOperationsWindowController.shared]
        for controller in controllers {
            let window = try XCTUnwrap(controller.window as? DismissibleWindow)
            var dismissed = false
            window.onDismiss = { dismissed = true }
            defer { window.onDismiss = nil }
            window.sendEvent(try key(36, in: window))
            window.sendEvent(try key(76, in: window))
            XCTAssertFalse(dismissed)
            window.sendEvent(try key(53, in: window))
            XCTAssertTrue(dismissed)
        }
    }

    func testChangedHostKeyNeverTrustsOnReturnOrEscape() throws {
        let parent = parentWindow()
        defer { parent.close() }
        for code: UInt16 in [53, 36, 76] {
            var disconnected = false
            let host = RemoteHost(displayName: "Test", sshTarget: "test")
            HostKeyChangeWindowController(host: host, oldFingerprint: "old", newFingerprint: "new")
                .present(over: parent, onTrust: { XCTFail("Unexpected trust") }, onDisconnect: { disconnected = true })
            let sheet = try XCTUnwrap(parent.attachedSheet)
            sheet.sendEvent(try key(code, in: sheet))
            XCTAssertTrue(disconnected)
            XCTAssertNil(parent.attachedSheet)
        }
    }
}
