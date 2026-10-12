import AppKit
import XCTest
@testable import Detours

@MainActor
final class OpenWithTests: XCTestCase {
    private func item(_ name: String, folder: Bool = false) -> FileItem {
        FileItem(name: name, url: URL(fileURLWithPath: "/open-with-tests/\(name)"),
                 isDirectory: folder, size: 0, dateModified: Date(), icon: NSImage())
    }

    private func controller(_ items: [FileItem]) -> FileListViewController {
        let controller = FileListViewController()
        controller.loadView()
        controller.viewDidLoad()
        controller.dataSource.applier.setRootItems(items)
        controller.tableView.reloadData()
        controller.tableView.selectRowIndexes(IndexSet(integersIn: 0..<items.count), byExtendingSelection: false)
        return controller
    }

    func testMenuIncludesOnlyApplicationsForEverySelectedItem() throws {
        let items = [item("first.txt"), item("second.png"), item("Folder", folder: true)]
        let controller = controller(items)
        let alpha = URL(fileURLWithPath: "/open-with-tests/Alpha.app")
        let beta = URL(fileURLWithPath: "/open-with-tests/Beta.app")
        let other = URL(fileURLWithPath: "/open-with-tests/DocumentOnly.app")
        let menu = controller.buildOpenWithMenu(for: items, applications: { url in
            url.lastPathComponent == "Folder" ? [beta, alpha] : [other, alpha, beta]
        }, defaultApplication: { _ in beta })
        let actions = menu.items.filter { !$0.isSeparatorItem }.map(\.title)
        XCTAssertEqual(actions, ["Beta (Default)", "Alpha", "Other..."])
        let unequalDefaults = controller.buildOpenWithMenu(for: items, applications: { _ in [beta, alpha] },
                                                         defaultApplication: { $0.lastPathComponent == "Folder" ? beta : alpha })
        XCTAssertEqual(unequalDefaults.items.filter { !$0.isSeparatorItem }.map(\.title), ["Alpha", "Beta", "Other..."])
        let noCommon = controller.buildOpenWithMenu(for: items, applications: { $0.lastPathComponent == "Folder" ? [beta] : [alpha] },
                                                   defaultApplication: { _ in nil })
        XCTAssertEqual(noCommon.items.filter { !$0.isSeparatorItem }.map(\.title), ["No Applications", "Other..."])
        XCTAssertFalse(try XCTUnwrap(noCommon.items.first).isEnabled)
        let single = controller.buildOpenWithMenu(for: [items[0]], applications: { _ in [alpha] }, defaultApplication: { _ in alpha })
        XCTAssertEqual(single.items.first?.title, "Alpha (Default)")
    }

    func testMenuActionUsesCompleteCapturedSelection() throws {
        let items = [item("first.txt"), item("Folder", folder: true)]
        let controller = controller(items)
        let app = URL(fileURLWithPath: "/open-with-tests/Editor.app")
        let menu = controller.buildOpenWithMenu(for: items, applications: { _ in [app] }, defaultApplication: { _ in nil })
        controller.tableView.deselectAll(nil)
        var launches: [OpenWithLaunch] = []
        controller.openWithLaunchOverride = { launches.append($0); return .success(()) }
        controller.openWithApp(try XCTUnwrap(menu.items.first))
        let launch = try XCTUnwrap(launches.first)
        XCTAssertEqual(launches.count, 1)
        XCTAssertEqual(launch.applicationURL, app)
        XCTAssertEqual(launch.items.map(\.location), items.map(\.location))
        XCTAssertEqual(launch.urls, items.map(\.url))
        XCTAssertEqual(launch.route, .local)
    }

    func testOtherActionUsesCapturedSelectionAndCancellationDoesNothing() throws {
        let items = [item("first.txt"), item("second.txt")]
        let controller = controller(items)
        let app = URL(fileURLWithPath: "/open-with-tests/Editor.app")
        let menu = controller.buildOpenWithMenu(for: items, applications: { _ in [] }, defaultApplication: { _ in nil })
        let other = try XCTUnwrap(menu.items.first { $0.title == "Other..." })
        let request = try XCTUnwrap(other.representedObject as? OpenWithRequest)
        controller.tableView.selectRowIndexes(IndexSet(integer: 1), byExtendingSelection: false)
        var launches: [OpenWithLaunch] = []
        controller.openWithLaunchOverride = { launches.append($0); return .success(()) }
        controller.finishOpenWithOtherApp(response: .cancel, applicationURL: app, items: request.items)
        controller.finishOpenWithOtherApp(response: .OK, applicationURL: nil, items: request.items)
        XCTAssertTrue(launches.isEmpty)
        controller.finishOpenWithOtherApp(response: .OK, applicationURL: app, items: request.items)
        XCTAssertEqual(launches.count, 1)
        XCTAssertEqual(launches.first?.urls, items.map(\.url))
        XCTAssertEqual(launches.first?.applicationURL, app)
    }
}
