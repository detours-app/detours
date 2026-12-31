import AppKit
import SwiftUI
import XCTest
@testable import Detours

final class DialogSheetTests: XCTestCase {
    @MainActor
    func testRepeatedCommandsKeepTheOriginalSheetResponsive() throws {
        _ = NSApplication.shared
        let parent = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 650, height: 550),
                              styleMask: [.titled], backing: .buffered, defer: false)
        parent.isReleasedWhenClosed = false
        defer { parent.close() }
        let list = FileListViewController()
        parent.contentViewController = list
        let folder = try createTempDirectory()
        defer { cleanupTempDirectory(folder) }
        let actions: [() -> Void] = [
            { AddRemoteHostWindowController().present(over: parent) { _ in XCTFail("Cancel must not confirm") } },
            { ArchiveWindowController(sourceURLs: [folder]) { _ in XCTFail("Cancel must not confirm") }.present(from: parent) },
            { DuplicateStructureWindowController(sourceURL: folder) { _, _ in XCTFail("Cancel must not confirm") }.present(from: parent) },
        ]
        for present in actions {
            present()
            let sheet = try XCTUnwrap(parent.attachedSheet)
            present()
            XCTAssertTrue(parent.attachedSheet === sheet)
            XCTAssertEqual(parent.sheets.count, 1)
            let item = NSMenuItem(title: "New Folder", action: #selector(FileListViewController.newFolder(_:)), keyEquivalent: "")
            XCTAssertFalse(list.validateMenuItem(item))
            switch sheet.contentView {
            case let view as NSHostingView<AddRemoteHostView>: view.rootView.onCancel()
            case let view as NSHostingView<ArchiveDialog>: view.rootView.onCancel()
            case let view as NSHostingView<DuplicateStructureDialog>: view.rootView.onCancel()
            default: XCTFail("Unexpected sheet")
            }
            XCTAssertNil(parent.attachedSheet)
        }
    }

    @MainActor
    func testRequiredSheetsQueueBehindACommand() async throws {
        _ = NSApplication.shared
        let parent = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 650, height: 550),
                              styleMask: [.titled], backing: .buffered, defer: false)
        parent.isReleasedWhenClosed = false
        defer { parent.close() }
        let first = Task { @MainActor in
            await ShareConnectionWindowController(model: ShareConnectionModel()).connect(over: parent)
        }
        let address = try await nextSheet(ShareConnectionView.self, in: parent)
        var dismissed = false
        var disconnected = false
        ConnectionErrorWindowController(hostName: "Test", diagnostics: .init(summary: "Offline", sshStderr: "", daemonStderrTail: ""))
            .present(over: parent) { dismissed = true }
        let host = RemoteHost(displayName: "Test", sshTarget: "test")
        HostKeyChangeWindowController(host: host, oldFingerprint: "old", newFingerprint: "new")
            .present(over: parent, onTrust: { XCTFail("Unexpected trust") }, onDisconnect: { disconnected = true })
        for _ in 0..<100 where parent.sheets.count < 3 { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(parent.sheets.count, 3)
        address.onCancel()
        let connection = await first.value
        XCTAssertNil(connection)
        let error = try await nextSheet(ConnectionErrorSheet.self, in: parent)
        error.onDismiss()
        XCTAssertTrue(dismissed)
        let key = try await nextSheet(HostKeyChangeDialog.self, in: parent)
        key.onDisconnect()
        XCTAssertTrue(disconnected)
    }

    @MainActor
    private func nextSheet<Content: View>(_ type: Content.Type, in parent: NSWindow) async throws -> Content {
        for _ in 0..<100 {
            if let view = parent.attachedSheet?.contentView as? NSHostingView<Content> { return view.rootView }
            try await Task.sleep(for: .milliseconds(10))
        }
        return try XCTUnwrap((parent.attachedSheet?.contentView as? NSHostingView<Content>)?.rootView)
    }

    @MainActor
    func testPasswordWarningWaitsForMountedFolderListing() async throws {
        _ = NSApplication.shared
        let parent = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 650, height: 550),
                              styleMask: [.titled], backing: .buffered, defer: false)
        parent.isReleasedWhenClosed = false
        defer { parent.close() }
        let folder = try createTempDirectory()
        defer { cleanupTempDirectory(folder) }
        _ = try createTestFile(in: folder, name: "mounted.txt")
        let list = FileListViewController()
        parent.contentViewController = list
        list.loadDirectory(folder)
        let task = try XCTUnwrap(list.dataSource.currentLoadTask)
        XCTAssertNil(parent.attachedSheet)
        await MainSplitViewController.showPasswordSaveFailure(KeychainError.saveFailed(-34018), share: "test",
                                                             after: task, in: parent)
        let warning = try XCTUnwrap(parent.attachedSheet)
        XCTAssertEqual(list.dataSource.items.map(\.name), ["mounted.txt"])
        parent.endSheet(warning)
    }

    @MainActor
    func testQuickConnectionOpensWithoutShowingAWindow() async throws {
        let (parent, server) = try sample()
        defer { parent.close() }
        let model = ShareConnectionModel(server: server, name: "Files", services: .init(
            savedLogin: { _, _ in .saved(username: "walker", password: "sample") },
            shares: { _, _ in ["Docs"] },
            mount: { url, _ in .init(folder: URL(fileURLWithPath: "/Volumes/" + url.lastPathComponent), isNew: true) }
        ))
        let result = await ShareConnectionWindowController(model: model).connect(over: parent)
        XCTAssertEqual(result?.folder.path, "/Volumes/Docs")
        XCTAssertNil(parent.attachedSheet)
    }

    @MainActor
    func testOneSheetLeadsFromLoginToTheChosenShare() async throws {
        let (parent, server) = try sample()
        defer { parent.close() }
        let model = ShareConnectionModel(server: server, name: "Files", services: .init(
            savedLogin: { _, _ in .prompt("") },
            shares: { _, _ in ["Docs", "Photos"] },
            mount: { url, _ in .init(folder: URL(fileURLWithPath: "/Volumes/" + url.lastPathComponent), isNew: true) }
        ))
        let task = Task { @MainActor in await ShareConnectionWindowController(model: model).connect(over: parent) }
        _ = try await nextSheet(ShareConnectionView.self, in: parent)
        let sheet = try XCTUnwrap(parent.attachedSheet)
        let size = sheet.frame.size
        model.username = "walker"
        model.password = "sample"
        model.proceed()
        for _ in 0..<100 where model.step != .shares { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(model.step, .shares)
        XCTAssertTrue(parent.attachedSheet === sheet, "The whole connection stays in one window")
        XCTAssertEqual(sheet.frame.size, size)
        XCTAssertEqual(parent.sheets.count, 1)
        model.proceed()
        let result = await task.value
        XCTAssertEqual(result?.loginToSave?.password, "sample")
        XCTAssertNil(parent.attachedSheet)
    }

    @MainActor
    private func sample() throws -> (NSWindow, URL) {
        _ = NSApplication.shared
        let parent = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 650, height: 550),
                              styleMask: [.titled], backing: .buffered, defer: false)
        parent.isReleasedWhenClosed = false
        return (parent, try XCTUnwrap(URL(string: "smb://files.example")))
    }
}
