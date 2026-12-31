// lint-ignore: max-lines -- Keep remote pane cases with their shared provider fixture.
import XCTest
import RemoteOperationSupport
@testable import Detours
@testable import detours_server

extension PaneViewControllerTests {
    func testServerFolderHistoryAndSelection() throws {
        let local = try createTempDirectory()
        defer { cleanupTempDirectory(local) }
        for kind in [RemoteHostKind.unix, .windows] {
            let host = RemoteHost(displayName: "Sample", sshTarget: "unused", kind: kind)
            let root = Location.remote(hostID: host.id, path: kind == .windows ? "/C:/taskflow" : "/taskflow")
            let docs = root.appendingPathComponent("docs")
            let note = docs.appendingPathComponent("note.txt")
            let link = root.appendingPathComponent("current")
            let target = root.parent.appendingPathComponent("release")
            let provider = PaneRemoteProvider(listings: [
                root.path: [
                    .remoteDirectory(hostID: host.id, path: root.path + "/assets", name: "assets"),
                    .remoteDirectory(hostID: host.id, path: docs.path, name: "docs"),
                    LoadedFileEntry(location: link, url: Location.remoteFileURL(link.path), name: "current",
                                    isDirectory: false, isSymbolicLink: true)
                ],
                docs.path: [.remoteFile(hostID: host.id, path: note.path, name: "note.txt")],
                target.path: []
            ], links: [link: target])
            let pane = PaneViewController()
            pane.loadViewIfNeeded()
            let tab = pane.createTab(at: local)
            let list = tab.fileListViewController
            func loaded(_ location: Location) -> Bool {
                tab.location == location && list.currentRemoteLocation == location && !list.isNavigationLoadInFlight
            }
            func open(_ location: Location) throws {
                list.openRemoteItem(try XCTUnwrap(list.dataSource.items.first { $0.location == location }))
            }

            pane.loadRemoteHost(host, provider: provider, path: root.path)
            waitUntil(loaded(root))
            list.loadRemoteDirectory(host: host, path: docs.path, provider: provider, selectingItemPath: note.path)
            waitUntil(loaded(docs) && list.selectedLocations == [note])
            pane.goBack()
            XCTAssertEqual(tab.location, root)
            guard tab.location == root else { continue }
            waitUntil(loaded(root) && list.selectedLocations == [docs])
            XCTAssertTrue(pane.forwardButton.isEnabled)
            pane.goForward()
            waitUntil(loaded(docs))
            XCTAssertFalse(tab.canGoForward)
            pane.fileListDidRequestParentNavigation()
            waitUntil(loaded(root))
            pane.goBack()
            waitUntil(loaded(docs))
            pane.goBack()
            waitUntil(loaded(root) && list.selectedLocations == [docs])

            try open(link)
            waitUntil(loaded(target))
            XCTAssertFalse(tab.canGoForward)
            pane.goBack()
            waitUntil(loaded(root) && list.selectedLocations == [link])
            pane.goForward()
            waitUntil(loaded(target))
            pane.goBack()
            waitUntil(loaded(root) && list.selectedLocations == [link])

            try open(docs)
            waitUntil(loaded(docs))
            let calls = provider.listCallCount(for: docs.path)
            pane.refresh()
            waitUntil(provider.listCallCount(for: docs.path) > calls)
            list.loadRemoteDirectory(host: host, path: docs.path, provider: provider)
            waitUntil(loaded(docs))
            pane.goBack()
            waitUntil(loaded(root) && list.selectedLocations == [docs])
            pane.goBack()
            XCTAssertNil(tab.remoteHost)
            XCTAssertFalse(tab.canGoBack)
            pane.goForward()
            waitUntil(loaded(root))
            pane.goForward()
            waitUntil(loaded(docs))
            XCTAssertFalse(tab.canGoForward)

            pane.goBack()
            waitUntil(loaded(root))
            let replacement = PaneRemoteProvider()
            list.loadRemoteDirectory(host: host, path: root.path, provider: replacement)
            waitUntil(loaded(root))
            XCTAssertTrue(tab.remoteProvider as? PaneRemoteProvider === replacement)
            pane.goForward()
            waitUntil(loaded(docs))
            XCTAssertTrue(list.currentRemoteProvider as? PaneRemoteProvider === replacement)
            let latest = PaneRemoteProvider()
            list.loadRemoteDirectory(host: host, path: docs.path, provider: latest)
            waitUntil(loaded(docs))
            pane.goBack()
            waitUntil(loaded(root))
            XCTAssertTrue(list.currentRemoteProvider as? PaneRemoteProvider === latest)
            list.loadDirectory(local)
            waitUntil(!list.isNavigationLoadInFlight)
            XCTAssertEqual(tab.location, .local(local))
            XCTAssertNil(tab.remoteHost)

            let restored = pane.createTab(at: local)
            restored.showPendingRemoteHost(host, path: root.path, addToHistory: false)
            pane.resumePendingRemoteTabs(for: host, provider: provider)
            waitUntil(!restored.fileListViewController.isNavigationLoadInFlight)
            XCTAssertFalse(restored.canGoBack)
            restored.fileListViewController.loadRemoteDirectory(host: host, path: docs.path, provider: provider)
            waitUntil(restored.location == docs)
            XCTAssertTrue(pane.backButton.isEnabled)
            pane.goBack()
            waitUntil(restored.fileListViewController.selectedLocations == [docs])
            XCTAssertFalse(restored.canGoBack)
        }
    }

    func testTransferredRemoteTabKeepsItsSavedTargetAndBreadcrumbHost() throws {
        let split = MainSplitViewController()
        split.loadViewIfNeeded()
        let local = try createTempDirectory()
        defer { cleanupTempDirectory(local) }
        let host = RemoteHost(displayName: "Transferred host", sshTarget: "unused")
        let moved = split.leftPane.createTab(at: local, select: true)
        split.leftPane.loadRemoteHost(host, provider: PaneRemoteProvider(), path: "/remote/projects")
        waitUntil(moved.fileListViewController.currentRemoteLocation == .remote(hostID: host.id, path: "/remote/projects"))
        defer { moved.fileListViewController.shutdown() }
        let window = NSWindow(contentViewController: split)
        split.setActivePane(0)

        split.moveTab(moved, fromPane: split.leftPane, toPane: split.rightPane, atIndex: 0)

        XCTAssertTrue(split.activePane === split.rightPane, "The pane that receives the tab becomes active")
        XCTAssertTrue(window.firstResponder === moved.fileListViewController.tableView, "The keyboard follows the tab")
        let index = try XCTUnwrap(split.rightPane.tabs.firstIndex { $0 === moved })
        XCTAssertEqual(split.rightPane.tabRemoteTargets[index], RemoteTabSessionTarget(hostID: host.id, path: "/remote/projects"))
        XCTAssertTrue(breadcrumbTitles(in: split.rightPane.view).contains("Transferred host"))
        XCTAssertFalse(split.leftPane.tabRemoteTargets.contains { $0?.hostID == host.id })
    }

    func testTransferredPendingRemoteTabResumesInReceivingPane() throws {
        let originalHosts = RemoteHostStore.shared.hosts
        defer { RemoteHostStore.shared.replaceAll(originalHosts) }
        let host = RemoteHost(displayName: "Pending host", sshTarget: "unused")
        RemoteHostStore.shared.replaceAll([host])
        let local = try createTempDirectory()
        defer { cleanupTempDirectory(local) }
        let split = MainSplitViewController()
        split.loadViewIfNeeded()
        split.leftPane.restoreTabs(from: [local, local], selectedIndex: 0,
            remoteTargets: [RemoteTabSessionTarget(hostID: host.id, path: "/remote/projects"), nil])
        let moved = try XCTUnwrap(split.leftPane.selectedTab)
        defer { moved.fileListViewController.shutdown() }

        split.moveTab(moved, fromPane: split.leftPane, toPane: split.rightPane, atIndex: 0)

        XCTAssertTrue(split.rightPane.selectedTabHasPendingRemoteTarget(hostID: host.id))
        XCTAssertFalse(split.leftPane.pendingRemoteHostIDs.contains(host.id))
        let provider = PaneRemoteProvider(listings: ["/remote/projects": [
            .remoteFile(hostID: host.id, path: "/remote/projects/ready.txt", name: "ready.txt"),
        ]])
        split.rightPane.resumePendingRemoteTabs(for: host, provider: provider)
        waitUntil(moved.fileListViewController.dataSource.items.contains { $0.name == "ready.txt" })
        XCTAssertFalse(split.rightPane.selectedTabHasPendingRemoteTarget(hostID: host.id))
    }

    func testRemoteTabHeaderDropCopiesIntoRemoteLocation() async throws {
        let fixture = try await CoordinatorFixture()
        defer { fixture.cleanup() }
        let queue = FileOperationQueue.shared
        queue.resetRemoteQueueStateForTesting()
        defer { queue.resetRemoteQueueStateForTesting() }
        let local = try createTestFolder(in: fixture.root, name: "local-source")
        let oldLocal = try createTestFolder(in: fixture.root, name: "old-local")
        let remote = try createTestFolder(in: fixture.root, name: "remote-output")
        let source = try createTestFile(in: local, name: "header-drop.txt", content: "remote payload")
        let localAccount = OperationAccount(hostIdentity: "local-fixture", accountIdentity: "local-fixture")
        let service = LocalTransferService(journal: try await OperationJournal(
            root: fixture.root.appendingPathComponent("local-journal"), account: localAccount))
        queue.registerLocalTransferService(service)
        let localEndpoint = try XCTUnwrap(queue.remoteOperationEndpoints[FileOperationQueue.localTransferHostID])
        let remoteService = fixture.boundary.service
        let endpoint = RemoteOperationCoordinator.Endpoint(session: fixture.session,
            request: { try await remoteService.reply(to: $0) }, upload: { url, identity in
                try await remoteService.prepareUpload(identity, contents: Data(contentsOf: url))
            })
        let provider = RemoteFileProvider(hostID: fixture.hostID, rpcClient: AcceptedProviderRPC(service: remoteService),
            transferChannel: RemoteTransferChannel(sshTarget: "unused"))
        queue.registerRemoteFileProvider(provider, for: fixture.hostID, operationEndpoint: endpoint)
        queue.acceptedCoordinator = RemoteOperationCoordinator(store: fixture.store) { id in
            if id == fixture.hostID { return endpoint }
            if id == FileOperationQueue.localTransferHostID { return localEndpoint }
            throw OperationContractError.identityMismatch
        }
        let pane = PaneViewController()
        pane.loadViewIfNeeded()
        pane.navigate(to: oldLocal)
        let tab = try XCTUnwrap(pane.selectedTab)
        defer { tab.fileListViewController.shutdown() }
        let host = RemoteHost(id: fixture.hostID, displayName: "Remote target", sshTarget: "unused")
        pane.loadRemoteHost(host, provider: PaneRemoteProvider(), path: remote.path)
        waitUntil(tab.fileListViewController.currentRemoteLocation == .remote(hostID: host.id, path: remote.path))

        let destination = Location.remote(hostID: host.id, path: remote.path)
        XCTAssertEqual(pane.tabBarCurrentLocation(forTabAt: pane.selectedTabIndex), destination)
        let operation = FileDropOperationResolver.resolve(sources: [.local(source)], destination: destination, modifiers: [])
        XCTAssertEqual(operation, .copy)
        pane.tabBarDidReceiveFileDrop(urls: [source], to: destination, at: pane.selectedTabIndex, operation: operation)

        let published = remote.appendingPathComponent(source.lastPathComponent)
        let didPublish = await waitForFile(at: published, exists: true)
        XCTAssertTrue(didPublish)
        XCTAssertEqual(try String(contentsOf: published, encoding: .utf8), "remote payload")
        XCTAssertEqual(try String(contentsOf: source, encoding: .utf8), "remote payload")
        XCTAssertFalse(FileManager.default.fileExists(atPath: oldLocal.appendingPathComponent(source.lastPathComponent).path))
        await fixture.session.disconnect()
        await localEndpoint.session.disconnect()
    }

    func testBackReturnsFromRemoteToLocalAndForwardRestoresRemoteInSameTab() throws {
        let pane = PaneViewController()
        pane.loadViewIfNeeded()
        let local = try createTempDirectory()
        defer { cleanupTempDirectory(local) }
        let host = RemoteHost(displayName: "Dev VM", sshTarget: "devtest")
        let provider = PaneRemoteProvider(listings: ["/home/marco": []])

        pane.navigate(to: local)
        pane.loadRemoteHost(host, provider: provider, path: "/home/marco")
        waitUntil(
            pane.selectedTab?.fileListViewController.currentRemoteLocation
                == .remote(hostID: host.id, path: "/home/marco")
        )

        XCTAssertTrue(pane.selectedTab?.canGoBack == true)
        pane.goBack()
        waitUntil(pane.selectedTab?.fileListViewController.currentRemoteLocation == nil)
        XCTAssertEqual(
            pane.selectedTab?.currentDirectory.standardizedFileURL,
            local.standardizedFileURL
        )
        XCTAssertFalse(breadcrumbTitles(in: pane.view).contains("Dev VM"))

        XCTAssertTrue(pane.selectedTab?.canGoForward == true)
        pane.goForward()
        waitUntil(
            pane.selectedTab?.fileListViewController.currentRemoteLocation
                == .remote(hostID: host.id, path: "/home/marco")
        )
        XCTAssertEqual(pane.selectedTab?.fileListViewController.currentRemoteHost, host)
        XCTAssertTrue(breadcrumbTitles(in: pane.view).contains("Dev VM"))
    }

    func testRemovingRemoteHostNavigatesBackToPreviousLocalDirectory() throws {
        let pane = PaneViewController()
        pane.loadViewIfNeeded()

        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        pane.navigate(to: temp)
        let host = RemoteHost(displayName: "Dev VM", sshTarget: "devtest")
        pane.loadRemoteHost(host, provider: PaneRemoteProvider())

        pane.navigateTabsViewingRemovedRemoteHost(host.id)

        XCTAssertNotEqual(breadcrumbTitles(in: pane.view).first, "Dev VM")
        XCTAssertEqual(pane.selectedTab?.currentDirectory.standardizedFileURL, temp.standardizedFileURL)
    }

    func testRemovingRemoteHostFallsBackToHomeWhenPreviousLocalDirectoryIsGone() throws {
        let pane = PaneViewController()
        pane.loadViewIfNeeded()

        let temp = try createTempDirectory()
        pane.navigate(to: temp)
        let host = RemoteHost(displayName: "Dev VM", sshTarget: "devtest")
        pane.loadRemoteHost(host, provider: PaneRemoteProvider())
        cleanupTempDirectory(temp)

        pane.navigateTabsViewingRemovedRemoteHost(host.id)

        XCTAssertNotEqual(breadcrumbTitles(in: pane.view).first, "Dev VM")
        XCTAssertEqual(
            pane.selectedTab?.currentDirectory.standardizedFileURL,
            FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL
        )
    }

    func testRemoteTabTitleReflectsRemoteFolder() {
        let pane = PaneViewController()
        pane.loadViewIfNeeded()
        let host = RemoteHost(displayName: "Dev VM", sshTarget: "devtest")

        pane.loadRemoteHost(host, provider: PaneRemoteProvider(), path: "/home/marco/projects")

        waitUntil(pane.selectedTab?.title == "projects")
        XCTAssertEqual(pane.selectedTab?.title, "projects")
    }

    func testRemoteTabTitleAtRootShowsHostName() {
        let pane = PaneViewController()
        pane.loadViewIfNeeded()
        let host = RemoteHost(displayName: "Dev VM", sshTarget: "devtest")

        pane.loadRemoteHost(host, provider: PaneRemoteProvider(), path: "/")

        waitUntil(pane.selectedTab?.title == "Dev VM")
        XCTAssertEqual(pane.selectedTab?.title, "Dev VM")
    }

    func testRemoteParentNavigationMovesAboveHomePath() {
        let pane = PaneViewController()
        pane.loadViewIfNeeded()
        let host = RemoteHost(displayName: "Wraith", sshTarget: "wraith")

        pane.loadRemoteHost(host, provider: PaneRemoteProvider(), path: "/home/marco")
        pane.fileListDidRequestParentNavigation()

        waitUntil(pane.selectedTab?.title == "home")
        XCTAssertEqual(
            pane.selectedTab?.fileListViewController.currentRemoteLocation,
            .remote(hostID: host.id, path: "/home")
        )
        XCTAssertTrue(toolTips(in: pane.view).contains("Wraith:/home"))
        XCTAssertFalse(toolTips(in: pane.view).contains("Wraith:/home/marco"))
    }

    func testRemoteParentNavigationStopsAtRoot() {
        let pane = PaneViewController()
        pane.loadViewIfNeeded()
        let host = RemoteHost(displayName: "Wraith", sshTarget: "wraith")

        pane.loadRemoteHost(host, provider: PaneRemoteProvider(), path: "/")
        pane.fileListDidRequestParentNavigation()

        XCTAssertEqual(
            pane.selectedTab?.fileListViewController.currentRemoteLocation,
            .remote(hostID: host.id, path: "/")
        )
    }

    func testRemoteBreadcrumbDriveSegmentNavigatesToDriveRoot() {
        let pane = PaneViewController()
        pane.loadViewIfNeeded()
        pane.view.frame = NSRect(x: 0, y: 0, width: 900, height: 500)
        pane.view.layoutSubtreeIfNeeded()
        let host = RemoteHost(displayName: "win-carriercall", sshTarget: "win-carriercall")
        let provider = PaneRemoteProvider(listings: [
            "/C:": [.remoteDirectory(hostID: host.id, path: "/C:/Users", name: "Users")],
            "/C:/Users/sans": [],
        ])

        pane.loadRemoteHost(host, provider: provider, path: "/C:/Users/sans")
        waitUntil(breadcrumbTitles(in: pane.view).contains("C:"))

        pane.pathControlDidClick(at: 1)

        waitUntil(pane.selectedTab?.fileListViewController.currentRemoteLocation == .remote(hostID: host.id, path: "/C:"))
        waitUntil(pane.selectedTab?.title == "C:")
    }

    func testRemoteBreadcrumbHostSegmentNavigatesToRemoteRoot() {
        let pane = PaneViewController()
        pane.loadViewIfNeeded()
        pane.view.frame = NSRect(x: 0, y: 0, width: 900, height: 500)
        pane.view.layoutSubtreeIfNeeded()
        let host = RemoteHost(displayName: "win-carriercall", sshTarget: "win-carriercall")
        let provider = PaneRemoteProvider(listings: [
            "/": [.remoteDirectory(hostID: host.id, path: "/C:", name: "C:")],
            "/C:/Users/sans": [],
        ])

        pane.loadRemoteHost(host, provider: provider, path: "/C:/Users/sans")
        waitUntil(breadcrumbTitles(in: pane.view).first == "win-carriercall"
            && breadcrumbTitles(in: pane.view).contains("C:"))

        pane.pathControlDidClick(at: 0)

        waitUntil(pane.selectedTab?.fileListViewController.currentRemoteLocation == .remote(hostID: host.id, path: "/"))
        waitUntil(pane.selectedTab?.title == "win-carriercall")
        XCTAssertTrue(shownTexts(in: pane.tabBar).contains("win-carriercall"), "The tab must show the new folder's name")
        XCTAssertFalse(shownTexts(in: pane.tabBar).contains("sans"))
    }

    private func shownTexts(in view: NSView) -> [String] {
        view.subviews.flatMap { subview in
            [(subview as? NSTextField)?.stringValue].compactMap { $0 } + shownTexts(in: subview)
        }
    }

    func testRemoteTabUsesPlainFolderIcon() throws {
        let pane = PaneViewController()
        pane.loadViewIfNeeded()
        let host = RemoteHost(displayName: "Dev VM", sshTarget: "devtest")

        pane.loadRemoteHost(host, provider: PaneRemoteProvider(), path: "/home/marco/projects")
        waitUntil(pane.selectedTab?.title == "projects")

        let tab = try XCTUnwrap(pane.selectedTab)
        XCTAssertEqual(PaneTabBar.tabSymbolName(for: tab), "folder")
    }

    func testReconnectBannerAppearsForFailedRemoteHost() {
        let pane = PaneViewController()
        pane.loadViewIfNeeded()
        let host = RemoteHost(displayName: "Dev VM", sshTarget: "devtest")

        pane.loadRemoteHost(host, provider: PaneRemoteProvider())
        NotificationCenter.default.post(
            name: .sshConnectionStateDidChange,
            object: SSHConnectionStateChange(
                hostID: host.id,
                oldState: .connected,
                newState: .failed(reason: .timedOut)
            )
        )

        let banner = descendant(in: pane.view, accessibilityIdentifier: "remoteReconnectBanner")
        XCTAssertNotNil(banner)
        XCTAssertFalse(banner?.isHidden ?? true)
    }

    func testRestoredRemoteTabReappliesExpansionAfterReconnect() throws {
        let originalHosts = RemoteHostStore.shared.hosts
        defer { RemoteHostStore.shared.replaceAll(originalHosts) }

        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let host = RemoteHost(displayName: "Wraith", sshTarget: "wraith")
        RemoteHostStore.shared.replaceAll([host])
        let expandedProject = URL(fileURLWithPath: "/home/marco/projects")
        let provider = PaneRemoteProvider(listings: [
            "/home/marco": [
                .remoteDirectory(hostID: host.id, path: "/home/marco/projects", name: "projects"),
            ],
            "/home/marco/projects": [
                .remoteDirectory(hostID: host.id, path: "/home/marco/projects/src", name: "src"),
            ],
        ])

        let pane = PaneViewController()
        pane.loadViewIfNeeded()
        pane.restoreTabs(
            from: [temp],
            selectedIndex: 0,
            expansions: [Set([expandedProject])],
            remoteTargets: [RemoteTabSessionTarget(hostID: host.id, path: "/home/marco")]
        )

        pane.resumePendingRemoteTabs(for: host, provider: provider)

        waitUntil(
            pane.selectedTab?.fileListViewController.dataSource
                .findItem(withURL: expandedProject, in: pane.selectedTab?.fileListViewController.dataSource.items ?? [])?
                .children != nil
        )

        let fileList = try XCTUnwrap(pane.selectedTab?.fileListViewController)
        let item = try XCTUnwrap(fileList.dataSource.findItem(withURL: expandedProject, in: fileList.dataSource.items))
        XCTAssertTrue(fileList.tableView.isItemExpanded(item))
        XCTAssertEqual(item.children?.map(\.name), ["src"])
        XCTAssertTrue(fileList.dataSource.expandedFolders.contains(expandedProject.standardizedFileURL))
    }

    func testRestoredRemoteTabReappliesSelectionAfterReconnect() throws {
        let originalHosts = RemoteHostStore.shared.hosts
        defer { RemoteHostStore.shared.replaceAll(originalHosts) }

        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let host = RemoteHost(displayName: "Wraith", sshTarget: "wraith")
        RemoteHostStore.shared.replaceAll([host])
        let selectedFile = URL(fileURLWithPath: "/home/marco/projects/api/database.py")
        let provider = PaneRemoteProvider(listings: [
            "/home/marco/projects/api": [
                .remoteFile(hostID: host.id, path: "/home/marco/projects/api/app.py", name: "app.py"),
                .remoteFile(hostID: host.id, path: selectedFile.path, name: "database.py"),
            ],
        ])

        let pane = PaneViewController()
        pane.loadViewIfNeeded()
        pane.restoreTabs(
            from: [temp],
            selectedIndex: 0,
            selections: [[selectedFile]],
            remoteTargets: [RemoteTabSessionTarget(hostID: host.id, path: "/home/marco/projects/api")]
        )

        pane.resumePendingRemoteTabs(for: host, provider: provider)

        func selectedFileName() -> String? {
            guard let fileList = pane.selectedTab?.fileListViewController,
                  fileList.tableView.selectedRow >= 0,
                  let selected = fileList.tableView.item(atRow: fileList.tableView.selectedRow) as? FileItem else {
                return nil
            }
            return selected.name
        }

        waitUntil(selectedFileName() == "database.py")

        let fileList = try XCTUnwrap(pane.selectedTab?.fileListViewController)
        let selected = try XCTUnwrap(fileList.tableView.item(atRow: fileList.tableView.selectedRow) as? FileItem)
        XCTAssertEqual(selected.location.path, selectedFile.path)
        XCTAssertEqual(pane.tabSelections, [[selectedFile]])
    }

    func testRemoteRefreshReloadsListingAndPreservesSelectedItem() throws {
        let host = RemoteHost(displayName: "Wraith", sshTarget: "wraith")
        let remoteDirectory = "/home/marco/projects/api"
        let selectedFile = URL(fileURLWithPath: "\(remoteDirectory)/database.py")
        let provider = PaneRemoteProvider(listings: [
            remoteDirectory: [
                .remoteFile(hostID: host.id, path: "\(remoteDirectory)/app.py", name: "app.py"),
                .remoteFile(hostID: host.id, path: selectedFile.path, name: "database.py"),
            ],
        ])

        let fileList = FileListViewController()
        fileList.loadViewIfNeeded()
        fileList.loadRemoteDirectory(host: host, path: remoteDirectory, provider: provider)

        waitUntil(fileList.tableView.numberOfRows == 2)
        let selectedItem = try XCTUnwrap(fileList.dataSource.items.first { $0.location.path == selectedFile.path })
        let selectedRow = fileList.tableView.row(forItem: selectedItem)
        XCTAssertGreaterThanOrEqual(selectedRow, 0)
        fileList.tableView.selectRowIndexes(IndexSet(integer: selectedRow), byExtendingSelection: false)

        provider.setListing(
            [
                .remoteFile(hostID: host.id, path: "\(remoteDirectory)/app.py", name: "app.py"),
                .remoteFile(hostID: host.id, path: selectedFile.path, name: "database.py"),
                .remoteFile(hostID: host.id, path: "\(remoteDirectory)/routes.py", name: "routes.py"),
            ],
            for: remoteDirectory
        )

        let event = NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: .command,
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            characters: "r",
            charactersIgnoringModifiers: "r",
            isARepeat: false,
            keyCode: 15
        )
        XCTAssertTrue(fileList.handleKeyDown(try XCTUnwrap(event)))

        waitUntil(
            fileList.tableView.numberOfRows == 3 &&
                fileList.tableView.selectedRow >= 0 &&
                (fileList.tableView.item(atRow: fileList.tableView.selectedRow) as? FileItem)?.location.path == selectedFile.path
        )
        let listCallCount = provider.listCallCount(for: remoteDirectory)
        XCTAssertEqual(listCallCount, 2)
        XCTAssertNotNil(fileList.dataSource.items.first { $0.name == "routes.py" })
        let refreshedSelection = try XCTUnwrap(fileList.tableView.item(atRow: fileList.tableView.selectedRow) as? FileItem)
        XCTAssertEqual(refreshedSelection.location.path, selectedFile.path)
    }

    func testRemoteRetryReloadsCurrentRemoteDirectory() throws {
        let host = RemoteHost(displayName: "win-carriercall", sshTarget: "win-carriercall")
        let remoteDirectory = "/C:"
        let provider = PaneRemoteProvider(listings: [
            remoteDirectory: [
                .remoteDirectory(hostID: host.id, path: "/C:/Users", name: "Users"),
            ],
        ])
        let fileList = FileListViewController()
        fileList.loadViewIfNeeded()
        fileList.currentDirectory = nil
        fileList.currentRemoteHost = host
        fileList.currentRemoteLocation = .remote(hostID: host.id, path: remoteDirectory)
        fileList.currentRemoteProvider = provider

        fileList.retryCurrentLoadForTesting()

        waitUntil(fileList.tableView.numberOfRows == 1)
        let item = try XCTUnwrap(fileList.tableView.item(atRow: 0) as? FileItem)
        XCTAssertEqual(item.location, .remote(hostID: host.id, path: "/C:/Users"))
    }
}

final class PaneRemoteProvider: FileProvider, @unchecked Sendable {
    private let lock = NSLock()
    private var listings: [String: [LoadedFileEntry]]
    private var listCallCounts: [String: Int] = [:]

    private let links: [Location: Location]

    init(listings: [String: [LoadedFileEntry]] = [:], links: [Location: Location] = [:]) {
        self.links = links
        self.listings = listings
    }

    func list(_ location: Location, showHidden: Bool) async throws -> [LoadedFileEntry] {
        lock.withLock {
            listCallCounts[location.path, default: 0] += 1
            return listings[location.path] ?? []
        }
    }

    func setListing(_ entries: [LoadedFileEntry], for path: String) {
        lock.withLock {
            listings[path] = entries
        }
    }

    func listCallCount(for path: String) -> Int {
        lock.withLock {
            listCallCounts[path, default: 0]
        }
    }

    func stat(_ location: Location) async throws -> LoadedFileEntry {
        guard links.values.contains(location) else { throw FileProviderError.unsupportedOperation("stat") }
        return LoadedFileEntry(location: location, url: Location.remoteFileURL(location.path), name: location.lastPathComponent, isDirectory: true)
    }
    func copy(_ sources: [Location], to destination: Location) async throws -> [Location] { [] }
    func move(_ sources: [Location], to destination: Location) async throws -> [Location] { [] }
    func delete(_ items: [Location]) async throws {}
    func trash(_ items: [Location]) async throws -> [TrashedItem] { [] }
    func restoreFromTrash(_ items: [TrashedItem]) async throws -> [Location] { [] }
    func rename(_ item: Location, to newName: String) async throws -> Location { item }
    func archiveCreate(_ items: [Location], format: ArchiveFormat, archiveName: String, password: String?) async throws -> Location { items[0] }
    func archiveExtract(_ archive: Location, password: String?) async throws -> Location { archive }
    func watch(_ location: Location, onChange: @escaping @Sendable (Location) -> Void) async throws -> FileProviderWatch {
        FileProviderWatch(id: UUID(), location: location)
    }
    func unwatch(_ watch: FileProviderWatch) async {}
    func gitStatus(for directory: Location) async -> [Location: GitStatus] { [:] }
    func folderSize(for location: Location) async throws -> Int64 { 0 }
    func readSymlink(_ location: Location) async throws -> Location { links[location] ?? location }
    func openForQuickLook(_ location: Location) async throws -> URL { URL(fileURLWithPath: "/tmp/unused") }
}

private extension LoadedFileEntry {
    static func remoteDirectory(hostID: UUID, path: String, name: String) -> LoadedFileEntry {
        LoadedFileEntry(
            location: .remote(hostID: hostID, path: path),
            url: URL(fileURLWithPath: path),
            name: name,
            isDirectory: true
        )
    }

    static func remoteFile(hostID: UUID, path: String, name: String) -> LoadedFileEntry {
        LoadedFileEntry(
            location: .remote(hostID: hostID, path: path),
            url: URL(fileURLWithPath: path),
            name: name,
            isDirectory: false
        )
    }
}
