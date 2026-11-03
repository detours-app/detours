import AppKit
import XCTest
@testable import Detours

@MainActor
final class RemoteGitStatusTests: XCTestCase {
    func testUnchangedRemoteListingClearsModifiedBadge() async throws {
        let original = SettingsManager.shared.gitStatusEnabled
        SettingsManager.shared.gitStatusEnabled = true
        defer { SettingsManager.shared.gitStatusEnabled = original }
        let hostID = UUID()
        let root = Location.remote(hostID: hostID, path: "/repo")
        let file = Location.remote(hostID: hostID, path: "/repo/tracked.txt")
        let entry = LoadedFileEntry(
            location: file,
            url: URL(fileURLWithPath: file.path),
            name: "tracked.txt",
            isDirectory: false,
            fileSize: 3,
            contentModificationDate: Date(timeIntervalSince1970: 100)
        )
        let item = FileItem(entry: entry, icon: NSImage())
        let controller = FileListViewController()
        controller.loadViewIfNeeded()
        defer { controller.shutdown() }
        controller.currentRemoteLocation = root
        controller.currentRemoteProvider = UITestRemoteProvider(
            hostID: hostID, base: FileManager.default.temporaryDirectory
        )
        controller.dataSource.currentRemoteDirectoryForGit = root
        controller.dataSource.displayedRootLocation = root
        controller.dataSource.setRemoteGitStatuses([file: .modified], for: root)
        item.gitStatus = .modified
        controller.dataSource.applier.setRootItems([item])
        controller.dataSource.applier.reloadAll()

        _ = controller.applyScheduledListingSnapshot(PaneListingSnapshot(
            request: PaneListingRequest(
                directory: root, causes: [.manual], policy: nil,
                epoch: controller.refreshScheduler.epoch, generation: 1
            ),
            entries: [entry]
        ))
        let task = try XCTUnwrap(controller.dataSource.remoteGitStatusTasks[root])
        await task.value

        XCTAssertNil(item.gitStatus)
        XCTAssertTrue(controller.dataSource.remoteGitStatuses.isEmpty)
        XCTAssertTrue(controller.dataSource.items.first === item)
    }

    func testDirectorySnapshotsDoNotRetainOverlappingStatuses() {
        let hostID = UUID()
        let root = Location.remote(hostID: hostID, path: "/repo")
        let child = Location.remote(hostID: hostID, path: "/repo/docs")
        let sibling = Location.remote(hostID: hostID, path: "/repo/docs-other")
        let rootFile = root.appendingPathComponent("root.txt")
        let childFile = child.appendingPathComponent("child.txt")
        let siblingFile = sibling.appendingPathComponent("sibling.txt")
        let foreignFile = Location.remote(hostID: UUID(), path: childFile.path)
        let statuses: [Location: GitStatus] = [
            rootFile: .modified, childFile: .modified,
            siblingFile: .staged, foreignFile: .conflict,
        ]
        let source = FileListDataSource()
        source.setRemoteGitStatuses(statuses, for: root)
        source.setRemoteGitStatuses(statuses, for: child)
        source.setRemoteGitStatuses(statuses, for: sibling)
        XCTAssertEqual(source.remoteGitStatuses, [
            rootFile: .modified, childFile: .modified, siblingFile: .staged,
        ])

        source.setRemoteGitStatuses([siblingFile: .staged], for: child)
        XCTAssertNil(source.remoteGitStatuses[childFile])
        XCTAssertEqual(source.remoteGitStatuses[rootFile], .modified)
        XCTAssertEqual(source.remoteGitStatuses[siblingFile], .staged)
        source.setRemoteGitStatuses([siblingFile: .staged], for: root)
        XCTAssertEqual(source.remoteGitStatuses, [siblingFile: .staged])
    }
}
