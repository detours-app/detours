import AppKit

// MARK: - Navigation (delegate to selected tab)

extension PaneViewController {
    func navigate(to url: URL, iCloudListingMode: ICloudListingMode = .normal, selectingItem itemToSelect: URL? = nil, returningTo image: URL? = nil) {
        clearOperationResults()

        selectedTab?.navigate(to: url, iCloudListingMode: iCloudListingMode, selectingItem: itemToSelect, returningTo: image)
        updateRemoteHostBadge()
        updatePathControl()
        reloadTabBar() // Title may have changed
        scheduleSessionSave()
    }

    func goBack() {
        guard selectedTab?.goBack() == true else { return }
        clearOperationResults()
        updateRemoteHostBadge()
        updatePathControl()
        reloadTabBar()
        scheduleSessionSave()
    }

    @objc func goBack(_ sender: Any?) {
        goBack()
    }

    func goForward() {
        guard selectedTab?.goForward() == true else { return }
        clearOperationResults()
        updateRemoteHostBadge()
        updatePathControl()
        reloadTabBar()
        scheduleSessionSave()
    }

    @objc func goForward(_ sender: Any?) {
        goForward()
    }

    func goUp() {
        guard selectedTab?.goUp() == true else { return }
        clearOperationResults()
        updateRemoteHostBadge()
        updatePathControl()
        reloadTabBar()
        scheduleSessionSave()
    }

    @objc func goUp(_ sender: Any?) {
        goUp()
    }

    var currentDirectory: URL? {
        selectedTab?.currentDirectory
    }

    var effectiveDestinationLocation: Location? {
        guard let tab = selectedTab, tab.iCloudListingMode != .sharedTopLevel else { return nil }
        return tab.fileListViewController.effectivePasteDestinationLocation
    }

    func refresh() {
        selectedTab?.refresh()
        updateNavigationControls()
    }

    func toggleHiddenFiles() {
        selectedTab?.fileListViewController.refreshScheduler.notePresentationChange()
        selectedTab?.fileListViewController.dataSource.showHiddenFiles.toggle()
        refresh()
    }

    @objc func refresh(_ sender: Any?) {
        refresh()
    }
}
