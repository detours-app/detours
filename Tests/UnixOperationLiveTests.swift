import AppKit
import RemoteOperationSupport
import XCTest
@testable import Detours

@MainActor
final class UnixOperationLiveTests: XCTestCase {
    private let queue = FileOperationQueue.shared

    private func withFixture(target: String = "devtest", _ body: (Location, any FileProvider, URL) async throws -> Void) async throws {
        let local = try createTempDirectory()
        defer { cleanupTempDirectory(local) }
        let control = URL(fileURLWithPath: "/tmp").appendingPathComponent("du-" + UUID().uuidString.prefix(7))
        try FileManager.default.createDirectory(at: control, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { XCTAssertNoThrow(try FileManager.default.removeItem(at: control)) }
        queue.resetRemoteQueueStateForTesting()
        defer { queue.resetRemoteQueueStateForTesting() }
        queue.acceptedCoordinator = RemoteOperationCoordinator(store: try RemoteOperationStore(root: local.appendingPathComponent("records"))) {
            try await FileOperationQueue.shared.resolveOperationEndpoint($0)
        }
        let account = OperationAccount(hostIdentity: "fixture", accountIdentity: "local")
        let journal = try await OperationJournal(root: local.appendingPathComponent("journal"), account: account)
        queue.registerLocalTransferService(.init(journal: journal))
        let registry = RemoteConnectionRegistry(controlDirectory: control)
        let host = RemoteHost(displayName: target, sshTarget: target, kind: .unix)
        do {
            let resources = try await registry.resources(for: host)
            let home = Location.remote(hostID: host.id, path: resources.homePath)
            let root = try await queue.performAcceptedCreateFolder(in: home, name: "detours-test-" + UUID().uuidString)
            var failure: Error?
            do { try await body(root, resources.provider, local) } catch { failure = error }
            queue.onRemoteResultUpdate = nil
            queue.isCancelled = false
            let cleanup = try await queue.performAcceptedRemoval([root], permanently: true)
            try queue.requireSuccessfulBatch(cleanup)
            if let failure { throw failure }
        } catch {
            await registry.disconnectAll()
            throw error
        }
        await registry.disconnectAll()
    }

    func testLinuxPermissionMessages() async throws {
        try await checkDeniedItems(on: "devtest")
    }

    func testMacPermissionMessages() async throws {
        try await checkDeniedItems(on: "wraith")
    }

    private func checkDeniedItems(on target: String) async throws {
        try await withFixture(target: target) { root, provider, _ in
            let folder = try await queue.performAcceptedCreateFolder(in: root, name: "noaccess")
            let small = try await queue.performAcceptedCreateFile(in: root, name: "locked.txt", content: Data("test".utf8))
            let large = try await queue.performAcceptedCreateFile(in: root, name: "large.txt", content: Data(repeating: 65, count: 1_100_000))
            let prefix = "detours-test-"
            guard root.lastPathComponent.hasPrefix(prefix),
                  let id = UUID(uuidString: String(root.lastPathComponent.dropFirst(prefix.count))) else {
                return XCTFail("Unexpected fixture root")
            }
            let paths = ["noaccess", "locked.txt", "large.txt"].map { prefix + id.uuidString + "/" + $0 }
            func permissions(_ mode: String) throws {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
                process.arguments = [target, "chmod", mode] + paths
                try process.run()
                process.waitUntilExit()
                XCTAssertEqual(process.terminationStatus, 0)
            }
            defer { XCTAssertNoThrow(try permissions("700")) }
            try permissions("000")
            try await checkDeniedFolder(folder, provider: provider)
            let list = FileListViewController()
            list.loadViewIfNeeded()
            defer {
                list.closePreviewsForDeactivation()
                list.shutdown()
            }
            list.loadRemoteDirectory(root, provider: provider, preserveExpansion: false)
            await list.dataSource.currentLoadTask?.value
            for file in [small, large] {
                let row = try XCTUnwrap(list.dataSource.items.firstIndex { $0.location == file })
                list.tableView.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
                if list.detoursPreviewWindow?.isPresented != true { list.toggleQuickLook() }
                await list.remoteQuickLookTask?.value
                let preview = try XCTUnwrap(list.detoursPreviewWindow)
                XCTAssertEqual(preview.window?.title, file.lastPathComponent)
                XCTAssertEqual(preview.failureForTesting, "You don’t have permission to open “\(file.lastPathComponent)”.")
                XCTAssertFalse(preview.showsLoadedContent)
            }
        }
    }

    private func checkDeniedFolder(_ folder: Location, provider: any FileProvider) async throws {
        let list = FileListViewController()
        list.loadViewIfNeeded()
        defer { list.shutdown() }
        let data = list.dataSource
        data.currentRemoteProvider = provider
        let item = FileItem(name: "noaccess", location: folder, isDirectory: true, size: nil, dateModified: Date(), icon: NSImage())
        data.applier.setRootItems([item])
        var expansion: String?
        data.presentExpansionError = { expansion = $0.localizedDescription }
        XCTAssertFalse(data.outlineView(list.tableView, shouldExpandItem: item))
        for _ in 0..<100 where expansion == nil { try await Task.sleep(for: .milliseconds(25)) }
        XCTAssertEqual(expansion, "You don’t have permission to open “noaccess”.")
        var opening: String?
        data.onLoadCompleted = { result in
            if case .failure(.other(let message)) = result { opening = message }
        }
        data.loadRemoteDirectory(folder, provider: provider)
        await data.currentLoadTask?.value
        XCTAssertEqual(opening, "You don’t have permission to open “noaccess”.")
    }

    func testLinuxUndoRenameThenTrash() async throws {
        try await withFixture { root, provider, local in
            let source = try await queue.performAcceptedCreateFile(in: root, name: "two.txt", content: Data("original".utf8))
            let renamed = try await queue.performAcceptedRename(source, name: "three.txt")
            let rename = try lastResult()
            let trash = try await queue.performAcceptedRemoval([renamed], permanently: false)
            try queue.requireSuccessfulBatch(trash)
            try await queue.undoAcceptedOperation(trash)
            try await queue.undoAcceptedOperation(rename)
            try await checkRestoredFile(source, provider: provider, local: local)
        }
    }

    func testLinuxUndoMoveThenRename() async throws {
        try await withFixture { root, provider, local in
            let source = try await queue.performAcceptedCreateFile(in: root, name: "two.txt", content: Data("original".utf8))
            let folder = try await queue.performAcceptedCreateFolder(in: root, name: "destination")
            let move = try await queue.performAcceptedRemoteTransfer(items: [source], to: folder, isMove: true)
            try queue.requireSuccessfulBatch(move)
            _ = try await queue.performAcceptedRename(folder.appendingPathComponent("two.txt"), name: "three.txt")
            try await queue.undoAcceptedOperation(lastResult())
            try await queue.undoAcceptedOperation(move)
            try await checkRestoredFile(source, provider: provider, local: local)
            let remaining = try await provider.list(folder, showHidden: true)
            XCTAssertTrue(remaining.isEmpty)
        }
    }

    private func lastResult() throws -> RemoteOperationStore.Snapshot {
        let id = try XCTUnwrap(queue.currentRemoteResultID)
        return try XCTUnwrap(queue.remoteOperationResults[id])
    }

    private func checkRestoredFile(_ source: Location, provider: any FileProvider, local: URL) async throws {
        let restored = local.appendingPathComponent("restored")
        try await provider.download(source, to: restored)
        XCTAssertEqual(try Data(contentsOf: restored), Data("original".utf8))
        let names = try await provider.list(source.deletingLastPathComponent(), showHidden: true).map(\.name)
        XCTAssertFalse(names.contains("three.txt"))
    }

    func testStatusBarCancelsLinuxTransfers() async throws {
        try await withFixture { root, provider, local in
            let source = local.appendingPathComponent("upload.bin")
            try Data().write(to: source)
            let handle = try FileHandle(forWritingTo: source)
            try handle.truncate(atOffset: 1_572_864_000)
            try handle.close()
            let target = try await queue.performAcceptedCreateFolder(in: root, name: "destination")
            let downloaded = local.appendingPathComponent("download")
            try FileManager.default.createDirectory(at: downloaded, withIntermediateDirectories: false)
            try await cancelCopy(.local(source), to: target, label: "upload")
            let uploaded = try await provider.list(target, showHidden: true)
            XCTAssertTrue(uploaded.isEmpty, uploaded.map(\.name).description)
            let files = try await queue.copy(items: [.local(source)], to: root)
            let remote = try XCTUnwrap(files.first)
            try await cancelCopy(remote, to: .local(downloaded), label: "download")
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: downloaded.path), [])
            try await cancelCopy(remote, to: target, label: "copy", observing: provider)
            let copied = try await provider.list(target, showHidden: true)
            XCTAssertTrue(copied.isEmpty, copied.map(\.name).description)
            let original = try await provider.stat(remote)
            XCTAssertEqual(original.fileSize, 1_572_864_000)
        }
    }

    private func cancelCopy(_ source: Location, to destination: Location, label: String, observing provider: (any FileProvider)? = nil) async throws {
        let bar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 600, height: 26))
        let window = NSWindow(contentRect: bar.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = bar
        window.makeKeyAndOrderFront(nil)
        defer { window.orderOut(nil) }
        let button = try XCTUnwrap(bar.subviews.compactMap { $0 as? NSButton }.first)
        var clicked = false
        var cancelling = false
        var monitor: Task<Void, Error>?
        queue.onRemoteResultUpdate = { result in
            bar.showRemoteResult(result)
            guard result.active else { return }
            if !result.canCancel { cancelling = true }
            if cancelling { XCTAssertFalse(result.canCancel, "Progress replaced cancellation") }
            guard !clicked, let transfer = result.transfer else { return }
            if let provider {
                // A native copy may finish before the helper publishes its first progress sample.
                if monitor == nil {
                    monitor = Task { @MainActor in
                        while !Task.isCancelled {
                            let entries = try await provider.list(destination, showHidden: true)
                            if let folder = entries.first(where: { $0.name.hasPrefix(".detours-partial-") }) {
                                let parts = try await provider.list(folder.location, showHidden: true)
                                if let bytes = parts.first(where: { $0.name == "payload" })?.fileSize,
                                   bytes >= transfer.total / 5, bytes < transfer.total {
                                    print("Linux click", label, bytes, transfer.total)
                                    clicked = true
                                    self.click(bar, button: button, window: window, result: result, redraw: true)
                                    return
                                }
                            }
                            try await Task.sleep(for: .milliseconds(30))
                        }
                    }
                }
                return
            }
            guard transfer.fraction >= 0.2 else { return }
            clicked = true
            print("Linux click", label, transfer.bytes, transfer.total)
            XCTAssertLessThan(transfer.fraction, 1)
            self.click(bar, button: button, window: window, result: result, redraw: true)
        }
        defer {
            monitor?.cancel()
            queue.onRemoteResultUpdate = nil
        }
        do {
            _ = try await queue.copy(items: [source], to: destination)
            XCTFail("Copy completed after Cancel")
        } catch FileOperationError.cancelled {
        } catch is CancellationError {
        }
        monitor?.cancel()
        do { try await monitor?.value } catch is CancellationError {}
        XCTAssertTrue(clicked)
        XCTAssertTrue(cancelling)
        let id = try XCTUnwrap(queue.currentRemoteResultID)
        let result = try XCTUnwrap(queue.remoteOperationResults[id])
        print("Linux result", label, queue.remotePresentation(result).summary)
        XCTAssertTrue(result.cancelledUnchanged)
    }

    private func click(_ bar: StatusBarView, button: NSButton, window: NSWindow, result: RemoteOperationPresentation, redraw: Bool) {
        bar.layoutSubtreeIfNeeded()
        let point = bar.convert(NSPoint(x: button.frame.midX, y: button.frame.midY), to: nil)
        XCTAssertTrue(bar.hitTest(point) === button)
        let event: @MainActor (NSEvent.EventType) -> NSEvent? = { type in
            NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                              windowNumber: window.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)
        }
        guard let down = event(.leftMouseDown) else { return XCTFail("Missing click") }
        window.sendEvent(down)
        if redraw { bar.showRemoteResult(result) }
        if let up = event(.leftMouseUp) { window.sendEvent(up) }
    }

    private var count = 0
    @objc private func hit() { count += 1 }

    func testClickDuringRedraw() throws {
        let bar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 600, height: 26))
        let window = NSWindow(contentRect: bar.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = bar
        window.makeKeyAndOrderFront(nil)
        defer { window.orderOut(nil) }
        let button = try XCTUnwrap(bar.subviews.compactMap { $0 as? NSButton }.first)
        button.target = self
        button.action = #selector(hit)
        let id = UUID()
        let result = RemoteOperationPresentation(snapshot: .init(operation: id), active: true, hostNames: [:],
            transfer: .init(operation: id, name: "upload.bin", total: 100, verb: "Copying", bytes: 30))
        bar.showRemoteResult(result)
        click(bar, button: button, window: window, result: result, redraw: false)
        XCTAssertEqual(count, 1)
        click(bar, button: button, window: window, result: result, redraw: true)
        XCTAssertEqual(count, 2)
    }
}
