import AppKit
import UniformTypeIdentifiers

extension FileListViewController {
    static func canOpenWith(_ items: [FileItem]) -> Bool {
        guard let first = items.first else { return false }
        return items.allSatisfy { !$0.isSymbolicLink && $0.isLocal == first.isLocal }
    }

    func buildOpenWithMenu(
        for items: [FileItem],
        applications: (URL) -> [URL] = { NSWorkspace.shared.urlsForApplications(toOpen: $0) },
        defaultApplication: (URL) -> URL? = { NSWorkspace.shared.urlForApplication(toOpen: $0) }
    ) -> NSMenu {
        guard Self.canOpenWith(items) else { return NSMenu() }
        if let item = items.first, !item.isLocal {
            return buildRemoteOpenWithMenu(for: items)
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
            setOpenWithIcon(on: item, applicationURL: appURL)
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

    private func setOpenWithIcon(on item: NSMenuItem, applicationURL: URL) {
        item.image = OpenWithApplicationIcon.image(from: NSWorkspace.shared.icon(forFile: applicationURL.path)) { [weak item] in
            item?.isHighlighted == true
        }
        if #available(macOS 27.0, *) {
            item.preferredImageVisibility = .visible
        }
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
        do {
            let launch = try prepareOpenWithLaunch(applicationURL: appURL, items: items)
            try performOpenWithLaunch(launch)
        } catch {
            FileOperationQueue.shared.presentError(error)
        }
    }

    func prepareOpenWithLaunch(applicationURL: URL, items: [FileItem]) throws -> OpenWithLaunch {
        guard Self.canOpenWith(items), !isSharedTopLevelView else {
            throw FileProviderError.unsupportedOperation("Open With requires a selection of local items or remote items.")
        }
        for item in items where !item.isReadable && !item.isNavigableFolder {
            throw FileProviderError.unsupportedOperation("Permission denied: \"\(item.name)\"")
        }
        if items.allSatisfy(\.isLocal) {
            return OpenWithLaunch(items: items, applicationURL: applicationURL, urls: items.map(\.url), route: .local)
        }
        if let editor = Self.remoteEditorApplication(for: applicationURL) {
            let urls = try items.map { item -> URL in
                guard case .remote(let hostID, let path) = item.location,
                      let host = currentRemoteHost?.id == hostID ? currentRemoteHost : RemoteHostStore.shared.host(id: hostID),
                      let url = editor.remoteURL(sshTarget: host.sshTarget, path: path, isDirectory: item.isNavigableFolder) else {
                    throw FileProviderError.unsupportedOperation("Could not open \"\(item.name)\" in the selected remote editor.")
                }
                return url
            }
            return OpenWithLaunch(items: items, applicationURL: applicationURL, urls: urls, route: .nativeRemote)
        }
        guard !items.contains(where: \.isNavigableFolder) else {
            throw FileProviderError.unsupportedOperation("Remote folders require an application with remote folder support. Choose Redmargin, Visual Studio Code, Cursor or Zed.")
        }
        return OpenWithLaunch(items: items, applicationURL: applicationURL, urls: [], route: .downloadedDocument)
    }

    private func performOpenWithLaunch(_ launch: OpenWithLaunch) throws {
        if let openWithLaunchOverride {
            try openWithLaunchOverride(launch).get()
            return
        }
        if launch.route == .downloadedDocument {
            guard currentRemoteProvider != nil else {
                throw FileProviderError.unsupportedOperation("Connect to the remote host before opening these documents.")
            }
            for item in launch.items { openRemoteItem(item, applicationURL: launch.applicationURL) }
            return
        }
        NSWorkspace.shared.open(launch.urls, withApplicationAt: launch.applicationURL, configuration: NSWorkspace.OpenConfiguration()) { _, error in
            if let error {
                Task { @MainActor in FileOperationQueue.shared.presentError(error) }
            }
        }
    }

    private func buildRemoteOpenWithMenu(for items: [FileItem]) -> NSMenu {
        let menu = NSMenu()
        let remoteApps = Self.installedRemoteEditorApplications()

        for app in remoteApps {
            let menuItem = NSMenuItem(title: app.displayName, action: #selector(openRemoteWithEditor(_:)), keyEquivalent: "")
            menuItem.target = self
            menuItem.representedObject = OpenWithRequest(items: items, applicationURL: app.appURL)
            setOpenWithIcon(on: menuItem, applicationURL: app.appURL)
            menu.addItem(menuItem)
        }

        if !remoteApps.isEmpty {
            menu.addItem(NSMenuItem.separator())
        }
        addOtherApplication(to: menu, items: items)

        return menu
    }

    @objc func openRemoteWithEditor(_ sender: NSMenuItem) {
        openWithApp(sender)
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
