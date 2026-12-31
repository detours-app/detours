import AppKit

// MARK: - FileListNavigationDelegate

extension PaneViewController: FileListNavigationDelegate {
    func fileListDidMountImage(_ image: URL, at mount: URL) {
        navigate(to: mount, returningTo: image)
    }

    func fileListDidRequestNavigation(to url: URL) {
        let mode: ICloudListingMode = selectedTab?.iCloudListingMode == .sharedTopLevel ? .sharedTopLevel : .normal
        navigate(to: url, iCloudListingMode: mode)
    }

    func fileListDidRequestICloudSharedNavigation(cloudDocsURL: URL) {
        navigate(to: cloudDocsURL, iCloudListingMode: .sharedTopLevel)
    }

    func fileListDidRequestParentNavigation() {
        if selectedTab?.fileListViewController.loadRemoteParentDirectory() == true {
            updatePathControl()
            updateNavigationControls()
            updateStatusBar()
            scheduleSessionSave()
            return
        }
        if selectedTab?.fileListViewController.isViewingRemoteDirectory == true {
            return
        }
        goUp()
    }

    func fileListDidRequestBack() {
        goBack()
    }

    func fileListDidRequestForward() {
        goForward()
    }

    func fileListDidRequestSwitchPane() {
        splitCoordinator?.switchToOtherPane()
    }

    func fileListDidBecomeActive() {
        splitCoordinator?.setActivePaneFromChild(self)
    }

    func fileListDidRequestOpenInNewTab(url: URL) {
        let mode: ICloudListingMode
        if let currentTab = selectedTab,
           currentTab.iCloudListingMode == .sharedTopLevel {
            mode = .sharedTopLevel
        } else {
            mode = .normal
        }
        createTab(at: url, iCloudListingMode: mode, select: true)
    }

    func fileListDidRequestMoveToOtherPane(items: [Location]) {
        splitCoordinator?.moveItems(items, toOtherPaneFrom: self)
    }

    func fileListDidRequestCopyToOtherPane(items: [Location]) {
        splitCoordinator?.copyItems(items, toOtherPaneFrom: self)
    }

    func fileListDidRequestRefreshSourceDirectories(_ directories: Set<URL>) {
        splitCoordinator?.refreshPanes(matching: directories)
    }

    func fileListDidRequestRefreshSourceLocations(_ locations: Set<Location>) {
        splitCoordinator?.refreshPanes(matching: locations)
    }

    func fileListDidRequestRefreshSourceLocations(
        _ locations: Set<Location>,
        preferredResultLocations: Set<Location>
    ) {
        splitCoordinator?.refreshPanes(
            matching: locations,
            preferredResultLocations: preferredResultLocations
        )
    }

    func fileListDidChangeSelection(userInitiated: Bool) {
        if userInitiated { clearOperationResults() }
        updateStatusBar()
        scheduleSessionSave()
    }

    func fileListDidRequestPaneActivation(_ controller: FileListViewController) {
        // A background tab keeps its results selected but never steals focus.
        guard selectedTab?.fileListViewControllerIfLoaded === controller else { return }
        splitCoordinator?.setActivePaneFromChild(self)
        view.window?.makeFirstResponder(controller.tableView)
    }

    func fileListDidChangeDestination(_ controller: FileListViewController, via link: Location?) {
        guard let tab = tabs.first(where: { $0.fileListViewControllerIfLoaded === controller }) else { return }
        let previous = tab.location
        tab.synchronizeDestination(from: controller, via: link)
        guard tab.location != previous else { return }
        if tab === selectedTab { clearOperationResults() }
        reloadTabBar()
        updateRemoteHostBadge()
        scheduleSessionSave()
    }

    func fileListDidLoadDirectory(_ controller: FileListViewController) {
        invalidateStatusMetadata()
        updatePathControl()
        updateStatusBar()
    }
}
