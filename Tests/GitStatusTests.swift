import XCTest
@testable import Detours

final class GitStatusTests: XCTestCase {

    // MARK: - GitStatusProvider Tests

    func testLargeStatusOutputDoesNotBlockFollowingRequest() async throws {
        let projectDir = try makeGitRepository()
        defer { cleanupTempDirectory(projectDir) }
        let longName = String(repeating: "x", count: 100)
        for index in 0..<2_000 {
            _ = try createTestFile(in: projectDir, name: "\(longName)-\(index).txt")
        }
        let provider = GitStatusProvider()

        let statuses = await provider.status(for: projectDir)
        XCTAssertEqual(statuses.count, 2_000)
        let following = try createTestFile(in: projectDir, name: "following.txt")
        await provider.invalidateCache(for: projectDir)
        let next = await provider.status(for: projectDir)

        XCTAssertEqual(next.count, 2_001)
        XCTAssertEqual(normalizedStatusByPath(next)[gitStatusPath(following)], .untracked)
    }

    func testCancelledRequestDoesNotCacheAnEmptyRepositoryResult() async throws {
        let projectDir = try makeGitRepository()
        defer { cleanupTempDirectory(projectDir) }
        let file = try createTestFile(in: projectDir, name: "visible.txt")
        let provider = GitStatusProvider()
        let cancelled = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return await provider.status(for: projectDir)
        }

        let ignored = await cancelled.value
        let statuses = await provider.status(for: projectDir)

        XCTAssertTrue(ignored.isEmpty)
        XCTAssertEqual(normalizedStatusByPath(statuses)[gitStatusPath(file)], .untracked)
    }

    func testDirectoryInvalidationRejectsSuspendedOlderStatus() async {
        await assertSuspendedOlderStatusCannotReplaceFreshCache { provider, root in
            await provider.invalidateCache(for: root)
        }
    }

    func testGlobalInvalidationRejectsSuspendedOlderStatus() async {
        await assertSuspendedOlderStatusCannotReplaceFreshCache { provider, _ in
            await provider.invalidateAllCaches()
        }
    }

    func testNewerRequestRejectsSuspendedOlderStatus() async {
        await assertSuspendedOlderStatusCannotReplaceFreshCache { _, _ in }
    }

    func testNewerRepositoryProbeRejectsSuspendedNegativeResult() async {
        await assertSuspendedOlderStatusCannotReplaceFreshCache(pauseRepositoryProbe: true) { provider, root in
            await provider.invalidateCache(for: root)
        }
    }

    func testOlderOverlappingRequestKeepsItsResultWhenItFinishesFirst() async {
        let requests = await startTwoSuspendedGitRequests()

        await requests.commands.releaseRootLookup(1)
        let older = await requests.older.value
        await requests.commands.releaseRootLookup(2)
        let newer = await requests.newer.value

        let expected = [requests.root.appendingPathComponent("visible.txt"): GitStatus.untracked]
        XCTAssertEqual(older, expected)
        XCTAssertEqual(newer, expected)
    }

    func testCancelledNewerRequestDoesNotEraseOlderValidResult() async {
        let requests = await startTwoSuspendedGitRequests()

        requests.newer.cancel()
        await requests.commands.releaseRootLookup(2)
        let cancelled = await requests.newer.value
        await requests.commands.releaseRootLookup(1)
        let older = await requests.older.value

        XCTAssertTrue(cancelled.isEmpty)
        XCTAssertEqual(older, [requests.root.appendingPathComponent("visible.txt"): .untracked])
    }

    private func startTwoSuspendedGitRequests() async -> (
        root: URL,
        commands: OverlappingGitCommands,
        older: Task<[URL: GitStatus], Never>,
        newer: Task<[URL: GitStatus], Never>
    ) {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let commands = OverlappingGitCommands(root: root)
        let provider = GitStatusProvider(commandRunner: { await commands.run($0, in: $1) })
        let older = Task { await provider.status(for: root) }
        await commands.waitForRootLookup(1)
        let newer = Task { await provider.status(for: root) }
        await commands.waitForRootLookup(2)
        return (root, commands, older, newer)
    }

    private func assertSuspendedOlderStatusCannotReplaceFreshCache(
        pauseRepositoryProbe: Bool = false,
        invalidate: @Sendable (GitStatusProvider, URL) async -> Void
    ) async {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let commands = SuspendedGitCommands(root: root, pauseRepositoryProbe: pauseRepositoryProbe)
        let provider = GitStatusProvider(commandRunner: { await commands.run($0, in: $1) })
        let older = Task { await provider.status(for: root) }
        await commands.waitForSuspendedRootLookup()

        await invalidate(provider, root)
        let fresh = await provider.status(for: root)
        await commands.releaseRootLookup()
        let resumed = await older.value
        let cached = await provider.status(for: root)

        XCTAssertEqual(fresh, [root.appendingPathComponent("fresh.txt"): .untracked])
        XCTAssertEqual(resumed, fresh)
        XCTAssertEqual(cached, fresh)
        let count = await commands.statusCount
        XCTAssertEqual(count, pauseRepositoryProbe ? 1 : 2)
    }

    func testGitStatusNonRepo() async throws {
        // Create a temp directory that is NOT a git repo
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        // Should return empty dictionary for non-git directory
        let statuses = await GitStatusProvider.shared.status(for: tempDir)
        XCTAssertTrue(statuses.isEmpty, "Non-git directory should return empty statuses")
    }

    func testGitStatusInGitRepo() async throws {
        let projectDir = try makeGitRepository()
        defer { cleanupTempDirectory(projectDir) }

        let tracked = try createTestFile(in: projectDir, name: "tracked.txt", content: "old")
        try runGit(["add", "tracked.txt"], in: projectDir)
        try runGit(["commit", "-m", "initial"], in: projectDir)
        try "new".write(to: tracked, atomically: true, encoding: .utf8)
        try createTestFile(in: projectDir, name: "untracked.txt")
        try createTestFile(in: projectDir, name: "staged.txt")
        try runGit(["add", "staged.txt"], in: projectDir)

        await GitStatusProvider.shared.invalidateCache(for: projectDir)
        let statuses = await GitStatusProvider.shared.status(for: projectDir)
        let statusByPath = normalizedStatusByPath(statuses)

        XCTAssertEqual(statusByPath[gitStatusPath(tracked)], .modified)
        XCTAssertEqual(statusByPath[gitStatusPath(projectDir.appendingPathComponent("untracked.txt"))], .untracked)
        XCTAssertEqual(statusByPath[gitStatusPath(projectDir.appendingPathComponent("staged.txt"))], .staged)
    }

    func testGitStatusCaching() async throws {
        let projectDir = try makeGitRepository()
        defer { cleanupTempDirectory(projectDir) }

        let tracked = try createTestFile(in: projectDir, name: "tracked.txt", content: "old")
        try runGit(["add", "tracked.txt"], in: projectDir)
        try runGit(["commit", "-m", "initial"], in: projectDir)

        await GitStatusProvider.shared.invalidateCache(for: projectDir)
        let cleanStatuses = await GitStatusProvider.shared.status(for: projectDir)
        XCTAssertEqual(cleanStatuses, [:])

        try "new".write(to: tracked, atomically: true, encoding: .utf8)

        let cachedStatuses = await GitStatusProvider.shared.status(for: projectDir)
        XCTAssertEqual(cachedStatuses, [:])
    }

    func testGitStatusInvalidateCache() async throws {
        let projectDir = try makeGitRepository()
        defer { cleanupTempDirectory(projectDir) }

        let tracked = try createTestFile(in: projectDir, name: "tracked.txt", content: "old")
        try runGit(["add", "tracked.txt"], in: projectDir)
        try runGit(["commit", "-m", "initial"], in: projectDir)

        await GitStatusProvider.shared.invalidateCache(for: projectDir)
        let cleanStatuses = await GitStatusProvider.shared.status(for: projectDir)
        XCTAssertEqual(cleanStatuses, [:])

        try "new".write(to: tracked, atomically: true, encoding: .utf8)
        await GitStatusProvider.shared.invalidateCache(for: projectDir)

        let statuses = await GitStatusProvider.shared.status(for: projectDir)
        XCTAssertEqual(normalizedStatusByPath(statuses)[gitStatusPath(tracked)], .modified)
    }

    @MainActor
    func testScheduledNoopListingRefreshStillUpdatesGitBadges() async throws {
        let originalGitStatusEnabled = SettingsManager.shared.gitStatusEnabled
        SettingsManager.shared.gitStatusEnabled = true
        defer { SettingsManager.shared.gitStatusEnabled = originalGitStatusEnabled }
        let projectDir = try makeGitRepository().resolvingSymlinksInPath()
        defer { cleanupTempDirectory(projectDir) }
        let tracked = try createTestFile(in: projectDir, name: "tracked.txt", content: "old")
        try runGit(["add", "tracked.txt"], in: projectDir)
        try runGit(["commit", "-m", "initial"], in: projectDir)
        try "new".write(to: tracked, atomically: true, encoding: .utf8)
        let entry = LoadedFileEntry(
            url: tracked,
            name: "tracked.txt",
            isDirectory: false,
            fileSize: 3,
            contentModificationDate: Date(timeIntervalSince1970: 100)
        )
        let item = FileItem(entry: entry, icon: NSImage())
        let controller = FileListViewController()
        controller.loadViewIfNeeded()
        controller.currentDirectory = projectDir
        controller.dataSource.currentDirectoryForGit = projectDir
        controller.dataSource.displayedRootLocation = .local(projectDir)
        controller.dataSource.applier.setRootItems([item])
        controller.dataSource.applier.reloadAll()
        await GitStatusProvider.shared.invalidateCache(for: projectDir)
        let directStatuses = await GitStatusProvider.shared.status(for: projectDir)
        XCTAssertEqual(normalizedStatusByPath(directStatuses)[gitStatusPath(tracked)], .modified)

        _ = controller.applyScheduledListingSnapshot(PaneListingSnapshot(
            request: PaneListingRequest(
                directory: .local(projectDir),
                causes: [.watcher],
                policy: nil,
                epoch: controller.refreshScheduler.epoch,
                generation: 1
            ),
            entries: [entry]
        ))

        await controller.dataSource.localGitStatusTask?.value
        XCTAssertEqual(
            normalizedStatusByPath(controller.dataSource.gitStatuses)[gitStatusPath(tracked)],
            .modified
        )
        XCTAssertEqual(item.gitStatus, .modified)
    }

    @MainActor
    func testGitStatusRefreshKeepsSymlinkAndTargetBadgesSeparate() async throws {
        let projectDir = try makeGitRepository()
        defer { cleanupTempDirectory(projectDir) }
        let target = try createTestFile(in: projectDir, name: "target.txt")
        try runGit(["add", "target.txt"], in: projectDir)
        let symlink = projectDir.appendingPathComponent("link.txt")
        try FileManager.default.createSymbolicLink(at: symlink, withDestinationURL: target)
        let aliasDir = try createTempDirectory()
        defer { cleanupTempDirectory(aliasDir) }
        let alias = aliasDir.appendingPathComponent("repo")
        try FileManager.default.createSymbolicLink(at: alias, withDestinationURL: projectDir)

        let source = FileListDataSource()
        source.currentDirectoryForGit = projectDir
        let targetItem = FileItem(url: alias.appendingPathComponent("target.txt"))
        let symlinkItem = FileItem(url: alias.appendingPathComponent("link.txt"))
        source.applier.setRootItems([targetItem, symlinkItem])

        source.fetchGitStatus(for: projectDir)
        let task = try XCTUnwrap(source.localGitStatusTask)
        await task.value

        XCTAssertEqual(targetItem.gitStatus, .staged)
        XCTAssertEqual(symlinkItem.gitStatus, .untracked)
    }

    // MARK: - FileItem GitStatus Tests

    func testFileItemGitStatusProperty() throws {
        let tempURL = URL(fileURLWithPath: "/tmp/test.txt")

        // Test that FileItem can hold git status
        let item = FileItem(
            name: "test.txt",
            url: tempURL,
            isDirectory: false,
            size: 100,
            dateModified: Date(),
            icon: NSImage(),
            gitStatus: .modified
        )

        XCTAssertEqual(item.gitStatus, .modified)

        // Test that it can be changed (FileItem is a class, so properties are mutable)
        item.gitStatus = .staged
        XCTAssertEqual(item.gitStatus, .staged)

        // Test nil
        item.gitStatus = nil
        XCTAssertNil(item.gitStatus)
    }

    func testFileItemURLInitHasNilGitStatus() throws {
        let tempDir = FileManager.default.temporaryDirectory
        let item = FileItem(url: tempDir)

        // URL init should have nil git status (set externally by data source)
        XCTAssertNil(item.gitStatus)
    }
}

private func makeGitRepository() throws -> URL {
    let directory = try createTempDirectory()
    try runGit(["init"], in: directory)
    try runGit(["config", "user.email", "detours@example.test"], in: directory)
    try runGit(["config", "user.name", "Detours Tests"], in: directory)
    return directory
}

private func normalizedStatusByPath(_ statuses: [URL: GitStatus]) -> [String: GitStatus] {
    Dictionary(uniqueKeysWithValues: statuses.map { url, status in
        (gitStatusPath(url), status)
    })
}

private func gitStatusPath(_ url: URL) -> String {
    url.resolvingSymlinksInPath().standardizedFileURL.path
}

private func runGit(_ arguments: [String], in directory: URL) throws {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
    process.arguments = arguments
    process.currentDirectoryURL = directory
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice
    try process.run()
    process.waitUntilExit()
    XCTAssertEqual(process.terminationStatus, 0, "git \(arguments.joined(separator: " "))")
}

private actor SuspendedGitCommands {
    let root: URL
    let pauseRepositoryProbe: Bool
    private(set) var statusCount = 0
    private var didSuspend = false
    private var suspensionWaiter: CheckedContinuation<Void, Never>?
    private var suspendedRootLookup: CheckedContinuation<Void, Never>?

    init(root: URL, pauseRepositoryProbe: Bool) {
        self.root = root
        self.pauseRepositoryProbe = pauseRepositoryProbe
    }

    func run(_ arguments: [String], in directory: URL) async -> Data? {
        guard directory == root else { return nil }
        switch arguments {
        case ["rev-parse", "--is-inside-work-tree"]:
            if pauseRepositoryProbe, !didSuspend {
                await suspendLookup()
                return Data("false\n".utf8)
            }
            return Data("true\n".utf8)
        case ["status", "--porcelain", "-uall"]:
            statusCount += 1
            return Data((!pauseRepositoryProbe && statusCount == 1 ? "?? stale.txt\n" : "?? fresh.txt\n").utf8)
        case ["rev-parse", "--show-toplevel"]:
            if !pauseRepositoryProbe, statusCount == 1 {
                await suspendLookup()
            }
            return Data((root.path + "\n").utf8)
        default:
            return nil
        }
    }

    private func suspendLookup() async {
        await withCheckedContinuation { continuation in
            suspendedRootLookup = continuation
            didSuspend = true
            suspensionWaiter?.resume()
            suspensionWaiter = nil
        }
    }

    func waitForSuspendedRootLookup() async {
        guard !didSuspend else { return }
        await withCheckedContinuation { suspensionWaiter = $0 }
    }

    func releaseRootLookup() {
        suspendedRootLookup?.resume()
        suspendedRootLookup = nil
    }
}

private actor OverlappingGitCommands {
    let root: URL
    private var rootLookupCount = 0
    private var suspendedLookups: [Int: CheckedContinuation<Void, Never>] = [:]
    private var suspensionWaiters: [Int: CheckedContinuation<Void, Never>] = [:]

    init(root: URL) { self.root = root }

    func run(_ arguments: [String], in directory: URL) async -> Data? {
        guard directory == root else { return nil }
        switch arguments {
        case ["rev-parse", "--is-inside-work-tree"]:
            return Data("true\n".utf8)
        case ["status", "--porcelain", "-uall"]:
            return Data("?? visible.txt\n".utf8)
        case ["rev-parse", "--show-toplevel"]:
            rootLookupCount += 1
            let index = rootLookupCount
            await withCheckedContinuation { continuation in
                suspendedLookups[index] = continuation
                suspensionWaiters.removeValue(forKey: index)?.resume()
            }
            return Data((root.path + "\n").utf8)
        default:
            return nil
        }
    }

    func waitForRootLookup(_ index: Int) async {
        guard suspendedLookups[index] == nil else { return }
        await withCheckedContinuation { suspensionWaiters[index] = $0 }
    }

    func releaseRootLookup(_ index: Int) {
        suspendedLookups.removeValue(forKey: index)?.resume()
    }
}
