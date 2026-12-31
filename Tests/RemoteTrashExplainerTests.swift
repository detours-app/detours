import XCTest
@testable import Detours

@MainActor
final class RemoteTrashExplainerTests: XCTestCase {
    func testShouldShowUntilDismissed() {
        let suiteName = "RemoteTrashExplainerTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertTrue(RemoteTrashExplainer.shouldShow(defaults: defaults))

        RemoteTrashExplainer.markDismissed(defaults: defaults)

        XCTAssertFalse(RemoteTrashExplainer.shouldShow(defaults: defaults))
    }

    func testHelpMenuContainsRemoteTrashItem() {
        let target = AppDelegate()

        let item = makeRemoteTrashHelpMenuItem(target: target)

        XCTAssertEqual(item.title, "About Server Trash")
        XCTAssertTrue(item.target === target)
        XCTAssertEqual(item.action, #selector(AppDelegate.showRemoteTrashInfo(_:)))
    }

    func testHelpMenuOpensUserGuide() throws {
        let target = AppDelegate()

        let item = makeUserGuideMenuItem(target: target)

        XCTAssertEqual(item.title, "Detours User Guide")
        XCTAssertTrue(item.target === target)
        XCTAssertEqual(item.action, #selector(AppDelegate.showUserGuide(_:)))
        XCTAssertEqual(try XCTUnwrap(URL(string: AppDelegate.userGuideAddress)).scheme, "https")
    }

    func testHelpExplainsVolumeTrashAndWhereToFindDeletedItems() {
        XCTAssertTrue(RemoteTrashExplainer.message.contains("its own Trash"))
        XCTAssertTrue(RemoteTrashExplainer.message.contains("Window > Server Activity"))
        XCTAssertTrue(RemoteTrashExplainer.message.contains("Edit > Undo in the same tab"))
        XCTAssertTrue(RemoteTrashExplainer.message.contains("Delete Immediately skips the Trash and cannot be undone."))
    }

}
