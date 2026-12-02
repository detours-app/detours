import AppKit

// MARK: - PaneTabBarDelegate

extension PaneViewController: PaneTabBarDelegate {
    func tabBarDidSelectTab(at index: Int) {
        // Activate this pane when clicking a tab
        splitCoordinator?.setActivePaneFromChild(self)
        selectTab(at: index)
    }

    func tabBarDidRequestCloseTab(at index: Int) {
        closeTab(at: index)
    }

    func tabBarDidRequestNewTab() {
        // Activate this pane before the tab exists. Opening a tab is a request to work in
        // this pane, and `selectTab` only moves keyboard focus into a pane that is already
        // active, so activating afterwards leaves the user typing into the other pane.
        splitCoordinator?.setActivePaneFromChild(self)

        // On a remote tab `currentDirectory` is a stale local placeholder, not a
        // real path; inheriting it opens a bogus folder and errors. Open the new
        // tab on the same remote host and path instead, reusing the existing
        // connection so the new tab lands where the user already was.
        if let tab = selectedTab,
           selectedTabIsRemote,
           let host = remoteBreadcrumbHostsByTabID[tab.id],
           case .remote(_, let path)? = tab.fileListViewController.currentRemoteLocation,
           let provider = tab.fileListViewController.currentRemoteProvider {
            createTab(at: FileManager.default.homeDirectoryForCurrentUser, iCloudListingMode: .normal, select: true)
            loadRemoteHost(host, provider: provider, path: path)
            return
        }
        let currentDir = selectedTab?.currentDirectory ?? FileManager.default.homeDirectoryForCurrentUser
        let mode = selectedTab?.iCloudListingMode ?? .normal
        createTab(at: currentDir, iCloudListingMode: mode, select: true)
    }

    func tabBarDidReorderTab(from sourceIndex: Int, to destinationIndex: Int) {
        guard sourceIndex >= 0 && sourceIndex < tabs.count else { return }
        guard destinationIndex >= 0 && destinationIndex < tabs.count else { return }
        guard sourceIndex != destinationIndex else { return }

        let tab = tabs.remove(at: sourceIndex)
        tabs.insert(tab, at: destinationIndex)

        // Update selected index if needed
        if selectedTabIndex == sourceIndex {
            selectedTabIndex = destinationIndex
        } else if sourceIndex < selectedTabIndex && destinationIndex >= selectedTabIndex {
            selectedTabIndex -= 1
        } else if sourceIndex > selectedTabIndex && destinationIndex <= selectedTabIndex {
            selectedTabIndex += 1
        }

        reloadTabBar()
        scheduleSessionSave()
    }

    func tabBarDidReceiveDroppedTab(_ tab: PaneTab, at index: Int) {
        insertTab(tab, at: index)
    }

    func tabBarDidReceiveFileDrop(
        urls: [URL],
        to destination: Location,
        at tabIndex: Int,
        operation: FileDropOperation
    ) {
        guard tabs.indices.contains(tabIndex), tabBarCurrentLocation(forTabAt: tabIndex) == destination else { return }
        performDroppedFileTransfer(
            urls: urls,
            to: destination,
            isCopy: operation == .copy,
            undoManager: tabs[tabIndex].fileListViewController.undoManager
        )
    }

    func tabBarCurrentLocation(forTabAt index: Int) -> Location? {
        guard tabs.indices.contains(index) else { return nil }
        let controller = tabs[index].fileListViewController
        if controller.currentRemoteLocation != nil, controller.currentRemoteProvider == nil { return nil }
        return controller.currentDirectoryLocation
    }
}
