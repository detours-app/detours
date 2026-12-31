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

    func testApplicationIconsStayVisibleAndUseAccentOutlines() throws {
        let items = [item("first.txt")]
        let controller = controller(items)
        let menu = controller.buildOpenWithMenu(for: items, applications: { _ in
            [URL(fileURLWithPath: "/System/Applications/TextEdit.app")]
        }, defaultApplication: { _ in nil })
        let choice = try XCTUnwrap(menu.items.first)
        let image = try XCTUnwrap(choice.image)
        XCTAssertEqual(image.size, NSSize(width: 16, height: 16))
        XCTAssertFalse(image.isTemplate)
        if #available(macOS 27.0, *) {
            XCTAssertEqual(choice.preferredImageVisibility, .visible)
        }
        let applicationBitmap = try drawIcon(image)
        XCTAssertTrue((0..<16).contains { x in
            (0..<16).contains { y in (applicationBitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.2 }
        }, "A real application icon must retain visible outlines")

        let source = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { _ in
            NSColor(calibratedRed: 0.3, green: 0.1, blue: 0.1, alpha: 1).setFill()
            NSRect(x: 2, y: 2, width: 6, height: 12).fill()
            NSColor(calibratedRed: 0.9, green: 0.7, blue: 0.7, alpha: 1).setFill()
            NSRect(x: 8, y: 2, width: 6, height: 12).fill()
            return true
        }
        let savedInputs = Theme.currentInputs
        defer { Theme.currentInputs = savedInputs }
        var highlighted = false
        let tinted = OpenWithApplicationIcon.image(from: source, isHighlighted: { highlighted })
        var colors: [NSColor] = []
        for choice in [ThemeChoice.light, .dark] {
            Theme.currentInputs = Theme.Inputs(choice: choice)
            let bitmap = try drawIcon(tinted)
            let edgeX = try XCTUnwrap((6..<10).max {
                (bitmap.colorAt(x: $0, y: 8)?.alphaComponent ?? 0) < (bitmap.colorAt(x: $1, y: 8)?.alphaComponent ?? 0)
            })
            let edge = try XCTUnwrap(bitmap.colorAt(x: edgeX, y: 8)?.usingColorSpace(.sRGB))
            XCTAssertGreaterThan(edge.greenComponent, edge.redComponent, "Contours must use the teal accent")
            XCTAssertGreaterThan(edge.alphaComponent, 0.2, "Interior artwork contours must remain visible")
            XCTAssertLessThan(try XCTUnwrap(bitmap.colorAt(x: 4, y: 8)).alphaComponent, 0.05, "Flat interiors must be transparent")
            XCTAssertLessThan(try XCTUnwrap(bitmap.colorAt(x: 11, y: 8)).alphaComponent, 0.05, "Light regions must not become filled tiles")
            XCTAssertEqual(try XCTUnwrap(bitmap.colorAt(x: 0, y: 0)).alphaComponent, 0, accuracy: 0.01)
            colors.append(edge)
            highlighted = true
            let selectedBitmap = try drawIcon(tinted)
            let selected = try XCTUnwrap(selectedBitmap.colorAt(x: edgeX, y: 8)?.usingColorSpace(.sRGB))
            XCTAssertGreaterThan(selected.redComponent, edge.redComponent + 0.2, "Selection needs a lighter accent shade")
            XCTAssertGreaterThan(selected.greenComponent, selected.redComponent, "Selected artwork must retain the accent hue")
            highlighted = false
        }
        XCTAssertNotEqual(colors[0], colors[1], "The icon must redraw using the current appearance")
        try writeOutlinePreview()
    }

    private func writeOutlinePreview() throws {
        let urls = ["/System/Applications/TextEdit.app", "/Applications/Brave Browser.app", "/Applications/Redmargin.app"]
            .filter { FileManager.default.fileExists(atPath: $0) }.map { URL(fileURLWithPath: $0) }
        let preview = NSImage(size: NSSize(width: 640, height: urls.count * 96), flipped: true) { rect in
            NSColor(calibratedWhite: 0.12, alpha: 1).setFill()
            rect.fill()
            for (index, url) in urls.enumerated() {
                let y = CGFloat(index * 96)
                let original = NSWorkspace.shared.icon(forFile: url.path)
                original.draw(in: NSRect(x: 8, y: y + 16, width: 64, height: 64))
                let outline = OpenWithApplicationIcon.image(from: original, isHighlighted: { false })
                outline.draw(in: NSRect(x: 96, y: y + 16, width: 64, height: 64))
                outline.draw(in: NSRect(x: 184, y: y + 40, width: 16, height: 16))
                Theme.currentSnapshot().accent.setFill()
                NSRect(x: 220, y: y + 32, width: 32, height: 32).fill()
                OpenWithApplicationIcon.image(from: original, isHighlighted: { true })
                    .draw(in: NSRect(x: 228, y: y + 40, width: 16, height: 16))
                (url.lastPathComponent as NSString).draw(at: NSPoint(x: 280, y: y + 38), withAttributes: [
                    .font: NSFont.systemFont(ofSize: 16), .foregroundColor: NSColor.white,
                ])
            }
            return true
        }
        let cgImage = try XCTUnwrap(preview.cgImage(forProposedRect: nil, context: nil, hints: nil))
        let png = try XCTUnwrap(NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:]))
        let output = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent(".build/openwith-outline-preview.png")
        try png.write(to: output, options: .atomic)
        print("Outline preview: \(output.path)")
    }

    private func drawIcon(_ image: NSImage) throws -> NSBitmapImageRep {
        let bitmap = try XCTUnwrap(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: 16, pixelsHigh: 16, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        image.draw(in: NSRect(x: 0, y: 0, width: 16, height: 16))
        NSGraphicsContext.restoreGraphicsState()
        return bitmap
    }

    func testMenuActionUsesCompleteCapturedSelection() throws {
        let items = [item("first.txt"), item("Folder", folder: true)]
        let controller = controller(items)
        let app = URL(fileURLWithPath: "/open-with-tests/Editor.app")
        let menu = controller.buildOpenWithMenu(for: items, applications: { _ in [app] }, defaultApplication: { _ in nil })
        controller.tableView.deselectAll(nil)
        var launches: [OpenWithLaunch] = []
        controller.openWithLaunchOverride = { launches.append($0); return .success(()) }
        XCTAssertNotNil(menu.items.first)
        menu.performActionForItem(at: 0)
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

    func testRemoteSelectionPreservesNativeEditorAndDownloadedDocumentRoutes() throws {
        let host = RemoteHost(displayName: "Remote", sshTarget: "user@remote-alias")
        let documents = ["first document.md", "second.txt"].map { name in
            FileItem(name: name, location: .remote(hostID: host.id, path: "/remote/\(name)"),
                     isDirectory: false, size: 5, dateModified: Date(), icon: NSImage())
        }
        let folder = FileItem(name: "Project Folder", location: .remote(hostID: host.id, path: "/remote/Project Folder"),
                              isDirectory: true, size: nil, dateModified: Date(), icon: NSImage())
        let controller = controller(documents + [folder])
        controller.currentRemoteHost = host
        var launches: [OpenWithLaunch] = []
        controller.openWithLaunchOverride = { launches.append($0); return .success(()) }
        let redmargin = URL(fileURLWithPath: "/Applications/Redmargin.app")
        let sender = NSMenuItem()
        sender.action = #selector(FileListViewController.openRemoteWithEditor(_:))
        sender.representedObject = OpenWithRequest(items: documents + [folder], applicationURL: redmargin)
        controller.tableView.deselectAll(nil)
        XCTAssertTrue(controller.validateMenuItem(sender))
        controller.openRemoteWithEditor(sender)
        let native = try XCTUnwrap(launches.first)
        XCTAssertEqual(native.route, .nativeRemote)
        XCTAssertEqual(native.applicationURL, redmargin)
        XCTAssertEqual(native.items.map(\.location), (documents + [folder]).map(\.location))
        for (index, url) in native.urls.enumerated() {
            let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
            let query = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })
            XCTAssertEqual(query["host"], host.sshTarget)
            XCTAssertEqual(query["path"], "/remote/" + native.items[index].name)
            XCTAssertEqual(query["kind"], index == 2 ? "folder" : "file")
        }

        let otherApp = URL(fileURLWithPath: "/open-with-tests/DocumentEditor.app")
        controller.finishOpenWithOtherApp(response: .OK, applicationURL: otherApp, items: documents)
        XCTAssertEqual(launches.count, 2)
        XCTAssertEqual(launches[1].route, .downloadedDocument)
        XCTAssertEqual(launches[1].items.map(\.location), documents.map(\.location))
        XCTAssertTrue(launches[1].urls.isEmpty)
        XCTAssertThrowsError(try controller.prepareOpenWithLaunch(applicationURL: otherApp, items: documents + [folder])) { error in
            XCTAssertTrue(error.localizedDescription.contains("can’t open folders on the server"))
        }
        XCTAssertEqual(launches.count, 2)
        XCTAssertTrue(FileListViewController.canOpenWith([folder]))
        XCTAssertFalse(FileListViewController.canOpenWith([folder, item("local.txt")]))
        XCTAssertFalse(FileListViewController.canOpenWith([]))
        controller.dataSource.applier.setRootItems([folder, item("local.txt")])
        controller.tableView.reloadData()
        let mixed = controller.buildContextMenu(for: IndexSet([0, 1]), clickedRow: 0)
        XCTAssertFalse(mixed?.items.contains { $0.title == "Open With" } ?? true)
        controller.dataSource.applier.setRootItems([folder])
        controller.tableView.reloadData()
        let remoteFolderMenu = controller.buildContextMenu(for: IndexSet(integer: 0), clickedRow: 0)
        XCTAssertNotNil(remoteFolderMenu?.items.first { $0.title == "Open With" })
    }
}
