// lint-ignore: max-lines -- Keep existing pane navigation and transfer routing together.
import AppKit
import os.log

extension MainSplitViewController {
    // MARK: - Navigation Actions (called from menu)

    @objc func goBack(_ sender: Any?) {
        activePane.goBack()
    }

    @objc func goForward(_ sender: Any?) {
        activePane.goForward()
    }

    @objc func goUp(_ sender: Any?) {
        activePane.goUp()
    }

    @objc func refresh(_ sender: Any?) {
        activePane.refresh()
    }

    @objc func toggleHiddenFiles(_ sender: Any?) {
        activePane.toggleHiddenFiles()
    }

    @objc func togglePreviewWrapLines(_ sender: Any?) {
        // A preview already on screen was built with the previous setting baked into it, so it has
        // to be regenerated for the change to show on the file being looked at.
        activePane.selectedTab?.fileListViewController.refreshQuickLookPanel()
    }

    @objc func openInSystemPreview(_ sender: Any?) {
        activePane.selectedTab?.fileListViewController.openInSystemPreview()
    }

    var canOpenInSystemPreview: Bool {
        activePane.selectedTab?.fileListViewController.canOpenInSystemPreview ?? false
    }

    var contentSearchRoot: Location? {
        guard let tab = activePane.selectedTab else { return nil }
        let list = tab.fileListViewController
        let root = list.currentRemoteLocation ?? .local(tab.currentDirectory)
        guard ContentSearchSession.enabled(root: root, shared: list.isSharedTopLevelView,
                                           windows: list.currentRemoteHost?.kind == .windows) else { return nil }
        return root
    }

    func findInFiles(phrase: String? = nil, folder: Location? = nil, source: FileListViewController? = nil) {
        guard let window = view.window, let root = folder ?? contentSearchRoot,
              let list = source ?? activePane.selectedTab?.fileListViewController else { return }
        let host: RemoteHost?
        let provider: (any FileProvider)?
        switch root {
        case .local:
            host = nil
            provider = LocalFileProvider.shared
        case .remote(let id, _):
            guard let remote = list.currentRemoteHost, remote.id == id else { return }
            host = remote
            provider = list.currentRemoteProvider
        }
        let scope = ContentSearchController.Scope(root: root, host: host, provider: provider, hidden: list.dataSource.showHiddenFiles)
        contentSearchController.show(in: window, scope: scope, phrase: phrase) { [weak self] location, service in
            switch location {
            case .local(let url):
                self?.revealItemInActivePane(folder: url.deletingLastPathComponent(), itemToSelect: url)
            case .remote:
                self?.revealRemoteLocationInActivePane(location, isDirectory: false, host: host, provider: service)
            }
        }
    }

    @objc func quickOpen(_ sender: Any?) {
        showQuickNav()
    }

    @objc func filter(_ sender: Any?) {
        activePane.selectedTab?.fileListViewController.showFilterBar()
    }

    private func showQuickNav() {
        guard let window = view.window else { return }

        if quickNavController == nil {
            quickNavController = QuickNavController()
        }

        let fileList = activePane.selectedTab?.fileListViewController
        let scope = quickNavScope(for: fileList)
        // A remote tab searches its server; a local tab searches the Mac under the current directory.
        let searchRoots: [URL]
        if case .remote = scope {
            searchRoots = []
        } else {
            searchRoots = activePane.selectedTab.map { [$0.currentDirectory] } ?? []
        }

        quickNavController?.show(
            in: window,
            scope: scope,
            searchRoots: searchRoots,
            contentFolder: contentSearchRoot?.lastPathComponent,
            startContentSearch: { [weak self] query in self?.findInFiles(phrase: query) },
            onNavigate: { [weak self] url in
                self?.navigateActivePane(to: url)
            },
            onReveal: { [weak self] folder, itemToSelect in
                self?.revealItemInActivePane(folder: folder, itemToSelect: itemToSelect)
            },
            onSelectLocation: { [weak self] location, isDirectory in
                self?.revealRemoteLocationInActivePane(location, isDirectory: isDirectory)
            }
        )
    }

    /// Determine Quick Open scope from the active tab: remote (with its host/provider and live
    /// connection state) when the tab is showing a server, otherwise local.
    private func quickNavScope(for fileList: FileListViewController?) -> QuickNavScope {
        guard let fileList,
              case .remote(let hostID, _)? = fileList.currentRemoteLocation,
              let host = fileList.currentRemoteHost else {
            return .local
        }
        let provider = fileList.currentRemoteProvider
        let isConnected = provider != nil && RemoteConnectionStateStore.shared.state(for: hostID) == .connected
        return .remote(
            host: host,
            provider: provider,
            isConnected: isConnected,
            searchRoot: fileList.currentRemoteLocation
        )
    }

    /// Open a remote Quick Open result in the active tab (A5): a file navigates to its containing
    /// folder and selects it; a folder is entered directly.
    private func revealRemoteLocationInActivePane(_ location: Location, isDirectory: Bool,
                                                  host: RemoteHost? = nil, provider: (any FileProvider)? = nil) {
        guard let fileList = activePane.selectedTab?.fileListViewController,
              let host = host ?? fileList.currentRemoteHost,
              let provider = provider ?? fileList.currentRemoteProvider,
              case .remote(let hostID, let path) = location,
              hostID == host.id else {
            return
        }

        if isDirectory {
            fileList.loadRemoteDirectory(host: host, path: path, provider: provider)
        } else {
            do {
                let parentPath = host.kind == .windows
                    ? try WindowsPath(remotePath: path).parent.remotePath
                    : location.deletingLastPathComponent().path
                fileList.loadRemoteDirectory(host: host, path: parentPath, provider: provider, selectingItemPath: path)
            } catch {
                FileOperationQueue.shared.presentError(error)
            }
        }
        FrecencyStore.shared.recordVisit(location)
        view.window?.makeFirstResponder(fileList.tableView)
    }

    private func revealItemInActivePane(folder: URL, itemToSelect: URL) {
        activePane.navigate(to: folder, selectingItem: itemToSelect)
        FrecencyStore.shared.recordVisit(folder)
        // Ensure focus returns to the file list
        if let tableView = activePane.selectedTab?.fileListViewController.tableView {
            view.window?.makeFirstResponder(tableView)
        }
    }

    func navigateActivePane(to url: URL) {
        // Disk images: mount and navigate to the mounted volume
        if FileOpenHelper.isDiskImage(url) {
            mountAndNavigate(url)
            return
        }

        activePane.navigate(to: url)
        FrecencyStore.shared.recordVisit(url)
        // Ensure focus returns to the file list after navigation (e.g., from QuickNav)
        if let tableView = activePane.selectedTab?.fileListViewController.tableView {
            view.window?.makeFirstResponder(tableView)
        }
    }

    private func mountAndNavigate(_ url: URL) {
        Task {
            guard let mountPoint = await FileOpenHelper.openAndMount(url) else { return }
            activePane.navigate(to: mountPoint, returningTo: url)
            FrecencyStore.shared.recordVisit(mountPoint)
            if let tableView = activePane.selectedTab?.fileListViewController.tableView {
                view.window?.makeFirstResponder(tableView)
            }
        }
    }

    /// Navigate to a folder opened from an external source (e.g., DefaultFolder X, Finder)
    func openFolder(_ url: URL) {
        navigateActivePane(to: url)
    }

    // MARK: - Tab Actions

    @objc func newTab(_ sender: Any?) {
        activePane.tabBarDidRequestNewTab()
    }

    @objc func closeTab(_ sender: Any?) {
        activePane.closeTab(at: activePane.selectedTabIndex)
    }

    @objc func selectNextTab(_ sender: Any?) {
        activePane.selectNextTab()
    }

    @objc func selectPreviousTab(_ sender: Any?) {
        activePane.selectPreviousTab()
    }

    @objc func selectTab(at index: Int, sender: Any?) {
        activePane.selectTab(at: index)
    }

    // MARK: - Cross-Pane Tab Movement

    func moveTab(_ tab: PaneTab, fromPane: PaneViewController, toPane: PaneViewController, atIndex: Int) {
        guard let removed = fromPane.removeTab(tab) else { return }
        fromPane.selectTab(at: fromPane.selectedTabIndex)
        toPane.insertTab(removed, at: atIndex)
        setActivePaneFromChild(toPane)
        view.window?.makeFirstResponder(removed.fileListViewController.tableView)
    }

    func moveItems(_ items: [Location], toOtherPaneFrom pane: PaneViewController) {
        guard !items.isEmpty else { return }
        transferItems(items, operation: .move, toOtherPaneFrom: pane)
    }

    func copyItems(_ items: [Location], toOtherPaneFrom pane: PaneViewController) {
        guard !items.isEmpty else { return }
        transferItems(items, operation: .copy, toOtherPaneFrom: pane)
    }

    /// One copy or move into the other pane's effective destination: the
    /// selected folder, or else the folder it shows. Both lock the source
    /// folders and the destination. A move also refreshes the folders it
    /// emptied, and its source listing when it is still current. A copy
    /// refreshes only the destination. Returns false when the other pane has
    /// no destination.
    @discardableResult
    private func transferItems(
        _ items: [Location],
        operation: FileDropOperation,
        toOtherPaneFrom sourcePane: PaneViewController
    ) -> Bool {
        let destinationPane = otherPane(from: sourcePane)
        guard let destination = destinationPane.effectiveDestinationLocation,
              let destinationList = destinationPane.selectedTab?.fileListViewController else {
            FileOperationQueue.shared.presentError(FileItemOpeningError.noDestination)
            return false
        }
        let destinationEpoch = destinationList.refreshScheduler.epoch
        let sourceList = operation == .move ? sourcePane.selectedTab?.fileListViewController : nil
        let sourceEpoch = sourceList?.refreshScheduler.epoch
        let undoManager = destinationList.undoManager

        var affected = Set(items.map { $0.deletingLastPathComponent() })
        affected.insert(destination)
        let refreshScope: Set<Location> = operation == .move ? affected : [destination]
        Task { @MainActor in
            do {
                let actualLocations = try await PaneFileOperationCoordinator.shared.perform(
                    affecting: affected
                ) {
                    switch operation {
                    case .copy:
                        return try await FileOperationQueue.shared.copy(
                            items: items,
                            to: destination,
                            undoManager: undoManager
                        )
                    case .move:
                        return try await FileOperationQueue.shared.move(
                            items: items,
                            to: destination,
                            undoManager: undoManager
                        )
                    }
                }
                let usesRemoteLocations = (items + [destination]).contains { location in
                    if case .remote = location { return true }
                    return false
                }
                guard usesRemoteLocations else {
                    if let sourceList, sourceList.refreshScheduler.epoch == sourceEpoch {
                        sourceList.refreshAfterLocalMutation()
                    }
                    if isValidOperationTarget(
                        destinationList,
                        epoch: destinationEpoch,
                        destination: destination,
                        in: destinationPane
                    ) {
                        destinationList.revealOperationResults(
                            actualLocations,
                            destination: destination
                        )
                    } else {
                        refreshPanes(matching: refreshScope)
                    }
                    return
                }
                let submittedDestinationList = submitDestinationReveal(
                    results: actualLocations,
                    destination: destination,
                    destinationPane: destinationPane,
                    destinationList: destinationList,
                    targetEpoch: destinationEpoch
                )
                refreshPanes(
                    matching: refreshScope,
                    preferredResultLocations: Set(actualLocations),
                    excluding: submittedDestinationList
                )
            } catch {
                FileOperationQueue.shared.presentError(error)
            }
        }
        return true
    }

    /// Cross-pane refresh requests submit typed intents into each target
    /// tab's scheduler; the pane whose directory (root or expanded branch)
    /// matches reconciles that listing in place.
    /// Selection, reveal, targeted filter clear, activation, and focus ride
    /// the transaction whose fetch contains the operation's results, instead
    /// of racing the refresh (the F5 no-highlight bug). Activation runs only
    /// when the originally targeted tab still displays the destination.
    @discardableResult
    private func submitDestinationReveal(
        results: [Location],
        destination: Location,
        destinationPane: PaneViewController,
        destinationList: FileListViewController,
        targetEpoch: UInt64
    ) -> FileListViewController? {
        guard isValidOperationTarget(
            destinationList,
            epoch: targetEpoch,
            destination: destination,
            in: destinationPane
        ) else {
            return nil
        }
        var policy = PaneRefreshResultPolicy()
        policy.preferredResultLocations = Set(results)
        policy.expandTo = destination == destinationList.currentDirectoryLocation ? nil : destination
        policy.clearsFilterConcealingResults = true
        policy.onApplied = { [weak self, weak destinationList] in
            guard let self, let destinationList else { return }
            guard self.isValidOperationTarget(
                destinationList,
                epoch: targetEpoch,
                destination: destination,
                in: destinationPane
            ) else { return }
            self.setActivePaneFromChild(destinationPane)
            self.view.window?.makeFirstResponder(destinationList.tableView)
        }
        destinationList.refreshScheduler.submitListingRefresh(
            directory: destination,
            cause: .operation,
            policy: policy
        )
        return destinationList
    }

    private func isValidOperationTarget(
        _ fileList: FileListViewController,
        epoch: UInt64,
        destination: Location,
        in pane: PaneViewController
    ) -> Bool {
        !fileList.isShutDown
            && fileList.refreshScheduler.epoch == epoch
            && pane.tabs.contains { $0.fileListViewController === fileList }
            && pane.selectedTab?.fileListViewController === fileList
            && fileList.paneDisplaysDirectory(destination)
    }

    func refreshPanes(matching directories: Set<URL>) {
        guard !directories.isEmpty else { return }
        let locations = Set(directories.map { Location.local(normalizeDirectory($0)) })

        for pane in [leftPane, rightPane] {
            for tab in pane.tabs {
                guard let fileList = tab.fileListViewControllerIfLoaded,
                      fileList.currentRemoteLocation == nil else { continue }
                for location in locations where fileList.paneDisplaysDirectory(location) {
                    fileList.refreshScheduler.submitListingRefresh(
                        directory: location,
                        cause: .crossPane
                    )
                }
            }
        }
    }

    func refreshPanes(matching locations: Set<Location>) {
        refreshPanes(matching: locations, preferredResultLocations: [])
    }

    func refreshPanes(matching locations: Set<Location>, preferredResultLocations: Set<Location>) {
        refreshPanes(matching: locations, preferredResultLocations: preferredResultLocations, excluding: nil)
    }

    /// Reveal for operations started outside a file list (path control, tab, and
    /// sidebar drops): the visible tab that can show the destination reveals it,
    /// every other affected listing just refreshes.
    func revealOperationResults(
        _ results: [Location],
        destination: Location,
        affecting directories: Set<Location>
    ) {
        let visibleLists: [FileListViewController] = [activePane, otherPane(from: activePane)]
            .compactMap { pane -> FileListViewController? in
                pane.selectedTab?.fileListViewControllerIfLoaded
            }
        let revealingList = visibleLists.first { $0.canRevealDestination(destination) }
        revealingList?.revealOperationResults(results, destination: destination)
        refreshPanes(
            matching: directories,
            preferredResultLocations: Set(results),
            excluding: revealingList
        )
    }

    func refreshPanes(
        matching locations: Set<Location>,
        preferredResultLocations: Set<Location>,
        excluding excludedFileList: FileListViewController? = nil
    ) {
        guard !locations.isEmpty else { return }
        let normalized = Set(locations.map { normalizeLocation($0) })

        for pane in [leftPane, rightPane] {
            for tab in pane.tabs {
                guard let fileList = tab.fileListViewControllerIfLoaded,
                      fileList !== excludedFileList else { continue }
                if fileList.currentRemoteLocation != nil {
                    fileList.requestRemoteMutationRefreshes(
                        affectedDirectories: normalized,
                        preferredResultLocations: preferredResultLocations
                    )
                }
            }
        }

        let localDirectories = Set(normalized.compactMap { location -> URL? in
            guard case .local(let url) = location else { return nil }
            return url
        })
        if !localDirectories.isEmpty {
            refreshPanes(matching: localDirectories)
        }
    }

    func handleSystemDefinedEvent(_ event: NSEvent) -> Bool {
        guard viewIfLoaded?.window?.attachedSheet == nil else { return false }
        guard let keyCode = SystemMediaKey.keyCodeIfKeyDown(from: event) ?? SystemMediaKey.keyCode(from: event),
              SystemMediaKey.isCopyKeyCode(keyCode) else { return false }

        let now = event.timestamp
        if keyCode == lastMediaKeyCode, now - lastMediaKeyTimestamp < 0.2 {
            return true
        }

        lastMediaKeyCode = keyCode
        lastMediaKeyTimestamp = now
        copySelectedItemsToOtherPane()
        return true
    }

    func handleGlobalKeyDown(_ event: NSEvent) -> Bool {
        guard viewIfLoaded?.window?.attachedSheet == nil else { return false }
        if DismissibleWindow.isDismissKey(event), let window = event.window {
            for pane in [leftPane, rightPane] {
                guard let popover = pane.detailPopover, popover.isShown,
                      window === popover.contentViewController?.view.window || window === viewIfLoaded?.window else { continue }
                pane.closeDetailPopover()
                return true
            }
        }
        if event.specialKey == .f5 || event.keyCode == SystemMediaKey.f5KeyCode {
            copySelectedItemsToOtherPane()
            return true
        }
        return false
    }

    private func copySelectedItemsToOtherPane() {
        let sourcePane = focusedFileListPane() ?? activePane
        let locations = sourcePane.selectedTab?.fileListViewController.selectedLocations ?? []
        guard !locations.isEmpty else {
            NSSound.beep()
            return
        }
        copyItems(locations, toOtherPaneFrom: sourcePane)
    }

    /// Global F5 handling runs before the focused outline receives the event,
    /// so resolve the source from the actual first responder instead of relying
    /// on active-pane bookkeeping that can lag behind mouse and drag tracking.
    func focusedFileListPane() -> PaneViewController? {
        guard let responderView = view.window?.firstResponder as? NSView else { return nil }
        for pane in [leftPane, rightPane] {
            let paneView = pane.view
            if responderView === paneView || responderView.isDescendant(of: paneView) {
                return pane
            }
        }
        return nil
    }

    func otherPane(from pane: PaneViewController) -> PaneViewController {
        pane === leftPane ? rightPane : leftPane
    }

    private func normalizeDirectory(_ url: URL) -> URL {
        URL(fileURLWithPath: url.standardizedFileURL.path)
    }

    private func normalizeLocation(_ location: Location) -> Location {
        switch location {
        case .local(let url):
            return .local(normalizeDirectory(url))
        case .remote(let hostID, let path):
            return .remote(hostID: hostID, path: URL(fileURLWithPath: path).standardizedFileURL.path)
        }
    }

    private func currentLocation(for pane: PaneViewController) -> Location? {
        if let remoteLocation = pane.selectedTab?.fileListViewController.currentRemoteLocation {
            return normalizeLocation(remoteLocation)
        }
        return pane.currentDirectory.map { .local(normalizeDirectory($0)) }
    }
}
