import AppKit
import UniformTypeIdentifiers

extension FileListViewController {
    func buildOpenWithMenu(
        for items: [FileItem],
        applications: (URL) -> [URL] = { NSWorkspace.shared.urlsForApplications(toOpen: $0) },
        defaultApplication: (URL) -> URL? = { NSWorkspace.shared.urlForApplication(toOpen: $0) }
    ) -> NSMenu {
        if let item = items.first, !item.isLocal {
            return buildRemoteOpenWithMenu(for: item)
        }

        let menu = NSMenu()
        let choices = items.map { Set(applications($0.url).map(\.standardizedFileURL)) }
        let common = choices.dropFirst().reduce(choices.first ?? []) { $0.intersection($1) }
        let defaults = items.map { defaultApplication($0.url)?.standardizedFileURL }
        let sharedDefault = defaults.first.flatMap { first in
            first.flatMap { app in defaults.allSatisfy { $0 == app } ? app : nil }
        }
        let sorted = common.sorted { appName($0).localizedCaseInsensitiveCompare(appName($1)) == .orderedAscending }
        let ordered = sorted.filter { $0 == sharedDefault } + sorted.filter { $0 != sharedDefault }
        for appURL in ordered {
            let isDefault = appURL == sharedDefault
            let title = appName(appURL) + (isDefault ? " (Default)" : "")
            let item = NSMenuItem(title: title, action: #selector(openWithApp(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = OpenWithRequest(items: items, applicationURL: appURL)
            item.image = NSWorkspace.shared.icon(forFile: appURL.path)
            item.image?.size = NSSize(width: 16, height: 16)
            menu.addItem(item)
            if isDefault, ordered.count > 1 { menu.addItem(.separator()) }
        }
        if common.isEmpty {
            let item = NSMenuItem(title: "No Applications", action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        }
        menu.addItem(.separator())
        addOtherApplication(to: menu, items: items)
        return menu
    }

    private func appName(_ url: URL) -> String {
        (try? url.resourceValues(forKeys: [.localizedNameKey]).localizedName)
            ?? url.deletingPathExtension().lastPathComponent
    }

    private func addOtherApplication(to menu: NSMenu, items: [FileItem]) {
        let item = NSMenuItem(title: "Other...", action: #selector(openWithOtherApp(_:)), keyEquivalent: "")
        item.target = self
        item.representedObject = OpenWithRequest(items: items, applicationURL: nil)
        item.image = NSImage(systemSymbolName: "ellipsis.circle", accessibilityDescription: nil)
        menu.addItem(item)
    }

    @objc func openWithApp(_ sender: NSMenuItem) {
        guard let request = sender.representedObject as? OpenWithRequest,
              let appURL = request.applicationURL else { return }
        openWithApplication(appURL, items: request.items)
    }

    @objc func openWithOtherApp(_ sender: NSMenuItem) {
        guard let request = sender.representedObject as? OpenWithRequest else { return }
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.message = request.items.count == 1
            ? "Choose an application to open \"\(request.items[0].name)\""
            : "Choose an application to open \(request.items.count) items"
        panel.prompt = "Open"
        panel.begin { response in
            self.finishOpenWithOtherApp(response: response, applicationURL: panel.url, items: request.items)
        }
    }

    func finishOpenWithOtherApp(response: NSApplication.ModalResponse, applicationURL: URL?, items: [FileItem]) {
        guard response == .OK, let applicationURL else { return }
        openWithApplication(applicationURL, items: items)
    }

    private func openWithApplication(_ appURL: URL, items: [FileItem]) {
        guard !items.isEmpty else { return }
        if let item = items.first, !item.isLocal {
            openRemoteItem(item, applicationURL: appURL)
            return
        }
        let launch = OpenWithLaunch(items: items, applicationURL: appURL, urls: items.map(\.url), route: .local)
        if let openWithLaunchOverride {
            if case .failure(let error) = openWithLaunchOverride(launch) { FileOperationQueue.shared.presentError(error) }
            return
        }
        NSWorkspace.shared.open(launch.urls, withApplicationAt: appURL, configuration: NSWorkspace.OpenConfiguration()) { _, error in
            if let error {
                Task { @MainActor in FileOperationQueue.shared.presentError(error) }
            }
        }
    }

    private func buildRemoteOpenWithMenu(for item: FileItem) -> NSMenu {
        let menu = NSMenu()
        let remoteApps = Self.installedRemoteEditorApplications()

        for app in remoteApps {
            let menuItem = NSMenuItem(title: app.displayName, action: #selector(openRemoteWithEditor(_:)), keyEquivalent: "")
            menuItem.target = self
            menuItem.representedObject = RemoteEditorOpenRequest(app: app, location: item.location)
            menuItem.image = NSWorkspace.shared.icon(forFile: app.appURL.path)
            menuItem.image?.size = NSSize(width: 16, height: 16)
            menu.addItem(menuItem)
        }

        if !remoteApps.isEmpty {
            menu.addItem(NSMenuItem.separator())
        }
        let otherItem = NSMenuItem(title: "Other...", action: #selector(openWithOtherApp(_:)), keyEquivalent: "")
        otherItem.target = self
        otherItem.representedObject = OpenWithRequest(items: [item], applicationURL: nil)
        otherItem.image = NSImage(systemSymbolName: "ellipsis.circle", accessibilityDescription: nil)
        menu.addItem(otherItem)

        return menu
    }

    @objc func openRemoteWithEditor(_ sender: NSMenuItem) {
        guard let request = sender.representedObject as? RemoteEditorOpenRequest else { return }
        guard case .remote(let hostID, let path) = request.location,
              let host = RemoteHostStore.shared.host(id: hostID),
              let remoteURL = request.app.remoteURL(sshTarget: host.sshTarget, path: path) else {
            if let item = selectedItems.first { openRemoteItem(item, applicationURL: request.app.appURL) }
            return
        }

        NSWorkspace.shared.open(
            [remoteURL],
            withApplicationAt: request.app.appURL,
            configuration: NSWorkspace.OpenConfiguration()
        ) { _, _ in }
    }

}

private final class RemoteEditorOpenRequest: NSObject {
    let app: RemoteEditorApplication
    let location: Location

    init(app: RemoteEditorApplication, location: Location) {
        self.app = app
        self.location = location
    }
}

final class OpenWithRequest: NSObject {
    let items: [FileItem]
    let applicationURL: URL?

    init(items: [FileItem], applicationURL: URL?) {
        self.items = items
        self.applicationURL = applicationURL
    }
}

struct OpenWithLaunch {
    enum Route: String { case local, nativeRemote, downloadedDocument }
    let items: [FileItem]
    let applicationURL: URL
    let urls: [URL]
    let route: Route
}
