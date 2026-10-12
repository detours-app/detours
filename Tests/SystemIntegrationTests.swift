import XCTest
@testable import Detours

final class SystemIntegrationTests: XCTestCase {
    var tempDir: URL!

    override func setUp() async throws {
        tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: tempDir)
    }

    @MainActor
    private func loadDirectoryAndWait(_ vc: FileListViewController, at url: URL) async {
        await withCheckedContinuation { continuation in
            vc.dataSource.onLoadCompleted = { _ in
                vc.dataSource.onLoadCompleted = nil
                continuation.resume()
            }
            vc.dataSource.loadDirectory(url)
        }
    }

    // MARK: - Context Menu Tests

    @MainActor
    func testContextMenuBuildsForFile() async throws {
        // Create a test file
        let testFile = tempDir.appendingPathComponent("test.txt")
        try "Hello".write(to: testFile, atomically: true, encoding: .utf8)

        let vc = FileListViewController()
        vc.loadView()
        vc.viewDidLoad()
        await loadDirectoryAndWait(vc, at: tempDir)

        // Select the file
        vc.tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)

        // Build context menu
        let menu = vc.buildContextMenu(for: IndexSet(integer: 0), clickedRow: 0)

        XCTAssertNotNil(menu, "Context menu should be created")

        // Check expected items exist
        let titles = menu?.items.map { $0.title } ?? []
        XCTAssertTrue(titles.contains("Open"), "Menu should have Open item")
        XCTAssertTrue(titles.contains("Open With"), "Menu should have Open With item for file")
        XCTAssertTrue(titles.contains("Copy"), "Menu should have Copy item")
        XCTAssertTrue(titles.contains("Cut"), "Menu should have Cut item")
        XCTAssertTrue(titles.contains("Paste"), "Menu should have Paste item")
        XCTAssertTrue(titles.contains("Move to Trash"), "Menu should have Move to Trash item")
        XCTAssertTrue(titles.contains("Rename"), "Menu should have Rename item for single selection")
        XCTAssertTrue(titles.contains("Get Info"), "Menu should have Get Info item")
        XCTAssertTrue(titles.contains("Copy Path"), "Menu should have Copy Path item")
        XCTAssertTrue(titles.contains("New Folder"), "Menu should have New Folder item")
        XCTAssertTrue(titles.contains("Services"), "Menu should have Services item")
    }

    @MainActor
    func testContextMenuBuildsForFolder() async throws {
        // Create a test folder
        let testFolder = tempDir.appendingPathComponent("TestFolder")
        try FileManager.default.createDirectory(at: testFolder, withIntermediateDirectories: true)

        let vc = FileListViewController()
        vc.loadView()
        vc.viewDidLoad()
        await loadDirectoryAndWait(vc, at: tempDir)

        // Select the folder
        vc.tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)

        // Build context menu
        let menu = vc.buildContextMenu(for: IndexSet(integer: 0), clickedRow: 0)

        XCTAssertNotNil(menu, "Context menu should be created")

        let titles = menu?.items.map { $0.title } ?? []
        XCTAssertTrue(titles.contains("Open"), "Menu should have Open item")
        XCTAssertTrue(titles.contains("Open With"), "Menu should have Open With item for folder")
    }

    @MainActor
    func testContextMenuBuildsForMultipleSelection() async throws {
        // Create test files
        let file1 = tempDir.appendingPathComponent("file1.txt")
        let file2 = tempDir.appendingPathComponent("file2.txt")
        try "A".write(to: file1, atomically: true, encoding: .utf8)
        try "B".write(to: file2, atomically: true, encoding: .utf8)

        let vc = FileListViewController()
        vc.loadView()
        vc.viewDidLoad()
        await loadDirectoryAndWait(vc, at: tempDir)

        // Select both files
        let selection = IndexSet([0, 1])
        vc.tableView.selectRowIndexes(selection, byExtendingSelection: false)

        // Build context menu
        let menu = vc.buildContextMenu(for: selection, clickedRow: 0)

        XCTAssertNotNil(menu, "Context menu should be created")

        let titles = menu?.items.map { $0.title } ?? []
        XCTAssertTrue(titles.contains("Open"), "Menu should have Open item")
        XCTAssertTrue(titles.contains("Copy"), "Menu should have Copy item")
        XCTAssertTrue(titles.contains("Move to Trash"), "Menu should have Move to Trash item")
        // Rename should not appear for multiple selection
        XCTAssertFalse(titles.contains("Rename"), "Menu should NOT have Rename item for multi-selection")
        XCTAssertTrue(titles.contains("Open With"), "Menu should have Open With item for multi-selection")
    }

    @MainActor
    func testContextMenuBuildsRemoteOpenWithWithoutLocalURLAssumptions() {
        let hostID = UUID()
        let item = FileItem(
            name: "remote.txt",
            location: .remote(hostID: hostID, path: "/home/marco/remote.txt"),
            isDirectory: false,
            size: 5,
            dateModified: Date(),
            icon: NSImage()
        )

        let vc = FileListViewController()
        vc.loadView()
        vc.viewDidLoad()
        vc.dataSource.applier.setRootItems([item])
        vc.tableView.reloadData()
        vc.tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)

        let menu = vc.buildContextMenu(for: IndexSet(integer: 0), clickedRow: 0)

        let titles = menu?.items.map { $0.title } ?? []
        XCTAssertTrue(titles.contains("Open"), "Remote file menu should have Open")
        XCTAssertTrue(titles.contains("Open With"), "Remote file menu should have Open With")
        XCTAssertFalse(titles.contains("Reveal in Finder"), "Remote file menu should not expose Finder-only actions")
        XCTAssertFalse(titles.contains("Share"), "Remote file menu should not expose local sharing actions before materialising")

        let openWithItem = menu?.items.first { $0.title == "Open With" }
        let openWithTitles = openWithItem?.submenu?.items.map(\.title) ?? []
        XCTAssertFalse(openWithTitles.contains("No Applications"), "Remote Open With should not be empty")
        XCTAssertTrue(openWithTitles.contains("Other..."), "Remote Open With should allow choosing an app")
        for app in FileListViewController.installedRemoteEditorApplications() {
            XCTAssertTrue(
                openWithTitles.contains(app.displayName),
                "Remote Open With should show \(app.displayName) when installed"
            )
        }
    }

    func testRemoteEditorURLsUseSSHTargetAndPath() throws {
        let codeURL = try XCTUnwrap(FileListViewController.remoteEditorURL(
            scheme: .vscodeRemote(urlScheme: "vscode"),
            sshTarget: "foundry",
            path: "/Users/smith/dev/detours/remote file.txt"
        ))
        let cursorURL = try XCTUnwrap(FileListViewController.remoteEditorURL(
            scheme: .vscodeRemote(urlScheme: "cursor"),
            sshTarget: "foundry",
            path: "/Users/smith/dev/detours/remote file.txt"
        ))
        let zedURL = try XCTUnwrap(FileListViewController.remoteEditorURL(
            scheme: .zedSSH,
            sshTarget: "foundry",
            path: "/Users/smith/dev/detours/remote file.txt"
        ))
        let redmarginURL = try XCTUnwrap(FileListViewController.remoteEditorURL(
            scheme: .redmargin,
            sshTarget: "foundry",
            path: "/Users/smith/dev/detours/remote file.txt"
        ))

        XCTAssertEqual(
            codeURL.absoluteString,
            "vscode://vscode-remote/ssh-remote+foundry/Users/smith/dev/detours/remote%20file.txt"
        )
        XCTAssertEqual(
            cursorURL.absoluteString,
            "cursor://vscode-remote/ssh-remote+foundry/Users/smith/dev/detours/remote%20file.txt"
        )
        XCTAssertEqual(
            zedURL.absoluteString,
            "zed://ssh/foundry/Users/smith/dev/detours/remote%20file.txt"
        )
        XCTAssertEqual(
            redmarginURL.absoluteString,
            "redmargin://open?host=foundry&path=/Users/smith/dev/detours/remote%20file.txt&kind=file"
        )
        let folderURL = try XCTUnwrap(FileListViewController.remoteEditorURL(
            scheme: .redmargin, sshTarget: "user@foundry", path: "/remote/Folder & Project", isDirectory: true
        ))
        let components = try XCTUnwrap(URLComponents(url: folderURL, resolvingAgainstBaseURL: false))
        let query = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value) })
        XCTAssertEqual(query["host"], "user@foundry")
        XCTAssertEqual(query["path"], "/remote/Folder & Project")
        XCTAssertEqual(query["kind"], "folder")
    }

    @MainActor
    func testDefaultRemoteEditorLookupUsesRealPlaceholderFile() throws {
        let lookupDirectory = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("DetoursSystemIntegrationLookup", isDirectory: true)
        let lookupURL = lookupDirectory.appendingPathComponent("probe.md")
        try FileManager.default.createDirectory(at: lookupDirectory, withIntermediateDirectories: true)
        try Data().write(to: lookupURL)
        defer { try? FileManager.default.removeItem(at: lookupDirectory) }

        guard let defaultApp = NSWorkspace.shared.urlForApplication(toOpen: lookupURL),
              Bundle(url: defaultApp)?.bundleIdentifier == "com.redmargin.app" else {
            throw XCTSkip("RedMargin is not the default Markdown opener on this machine")
        }

        let editor = FileListViewController.defaultRemoteEditorApplication(forFileName: "probe.md")
        XCTAssertEqual(editor?.appURL.standardizedFileURL, defaultApp.standardizedFileURL)
        XCTAssertEqual(editor?.scheme, .redmargin)
    }

    // MARK: - Open With Tests

    @MainActor
    func testOpenWithAppsForTextFile() async throws {
        let testFile = tempDir.appendingPathComponent("test.txt")
        try "Hello".write(to: testFile, atomically: true, encoding: .utf8)

        let apps = NSWorkspace.shared.urlsForApplications(toOpen: testFile)

        // Should have at least one app that can open .txt files (TextEdit at minimum)
        XCTAssertFalse(apps.isEmpty, "Should have apps available to open .txt files")
    }

    @MainActor
    func testOpenWithAppsForImage() async throws {
        // Create a minimal PNG file
        let testFile = tempDir.appendingPathComponent("test.png")

        // Minimal valid PNG (1x1 transparent pixel)
        let pngData = Data([
            0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
            0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, // IHDR chunk
            0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
            0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
            0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
            0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
            0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
            0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
            0x42, 0x60, 0x82
        ])
        try pngData.write(to: testFile)

        let apps = NSWorkspace.shared.urlsForApplications(toOpen: testFile)

        // Should have at least one app that can open .png files (Preview at minimum)
        XCTAssertFalse(apps.isEmpty, "Should have apps available to open .png files")
    }

    // MARK: - Drag Source Tests

    @MainActor
    func testFileItemsHaveURLsForDragging() async throws {
        // Create test files
        let file1 = tempDir.appendingPathComponent("drag1.txt")
        let file2 = tempDir.appendingPathComponent("drag2.txt")
        try "A".write(to: file1, atomically: true, encoding: .utf8)
        try "B".write(to: file2, atomically: true, encoding: .utf8)

        let vc = FileListViewController()
        vc.loadView()
        vc.viewDidLoad()
        await loadDirectoryAndWait(vc, at: tempDir)

        // Get items
        let items = vc.dataSource.items
        XCTAssertEqual(items.count, 2, "Should have 2 items")

        // Verify items have valid URLs that can be used for dragging
        for item in items {
            XCTAssertNotNil(item.url, "Item should have a URL")
            XCTAssertTrue(FileManager.default.fileExists(atPath: item.url.path), "Item URL should exist")
        }

        // Verify URLs are the expected files
        let itemURLs = Set(items.map { $0.url.standardizedFileURL })
        XCTAssertTrue(itemURLs.contains(file1.standardizedFileURL), "Should contain drag1.txt")
        XCTAssertTrue(itemURLs.contains(file2.standardizedFileURL), "Should contain drag2.txt")
    }
}
