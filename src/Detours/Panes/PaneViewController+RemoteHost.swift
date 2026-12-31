import AppKit

// MARK: - Remote Host & Reconnect

extension PaneViewController {
    func loadRemoteHost(
        _ host: RemoteHost,
        provider: any FileProvider,
        path: String = "/",
        addToHistory: Bool = true
    ) {
        if let tab = selectedTab {
            clearOperationResults()
            tab.navigateRemote(
                host: host,
                path: path,
                provider: provider,
                addToHistory: addToHistory
            )
            reloadTabBar()
        }
        updateRemoteHostBadge()
        updatePathControl()
        hideReconnectBanner()
        updateStatusBar()
    }

    func showConnectingRemoteHost(_ host: RemoteHost, path: String = "/") {
        if let tab = selectedTab {
            tab.showPendingRemoteHost(host, path: path)
            reloadTabBar()
        }
        updateRemoteHostBadge()
        updatePathControl()
        showConnectionBanner(for: host, state: .connecting)
        updateStatusBar()
    }

    func navigateTabsViewingRemovedRemoteHost(_ hostID: UUID) {
        var didChange = false

        for tab in tabs {
            guard tab.remoteHost?.id == hostID else { continue }
            let fallback = localFallbackDirectory(for: tab)
            tab.navigate(to: fallback.url, iCloudListingMode: fallback.mode, addToHistory: false)
            didChange = true
        }

        guard didChange else { return }
        hideReconnectBanner()
        updateRemoteHostBadge()
        updatePathControl()
        updateNavigationControls()
        reloadTabBar()
        updateStatusBar()
        scheduleSessionSave()
    }

    private func localFallbackDirectory(for tab: PaneTab) -> (url: URL, mode: ICloudListingMode) {
        var isDirectory: ObjCBool = false
        let current = tab.currentDirectory.standardizedFileURL
        if FileManager.default.fileExists(atPath: current.path, isDirectory: &isDirectory),
           isDirectory.boolValue {
            return (current, tab.iCloudListingMode)
        }
        return (FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL, .normal)
    }

    /// On remote tabs the host is the first breadcrumb segment, so the local
    /// home/iCloud shortcuts hide and the path control takes their place.
    func updateRemoteHostBadge() {
        let host = selectedTab?.remoteHost
        let isRemote = host != nil
        homeButton.isHidden = isRemote
        iCloudButton.isHidden = isRemote
        // Both pin the path control's leading edge, so release the outgoing
        // one first; activating the other while it holds is a conflict.
        let incoming = isRemote ? pathControlLeadingToViewConstraint : pathControlLeadingToICloudConstraint
        let outgoing = isRemote ? pathControlLeadingToICloudConstraint : pathControlLeadingToViewConstraint
        outgoing?.isActive = false
        incoming?.isActive = true
        pathControl.toolTip = host?.sshTarget
    }

    @objc func handleSSHConnectionStateChange(_ notification: Notification) {
        guard let change = notification.object as? SSHConnectionStateChange else { return }
        if case .failed = change.newState {
            for tab in tabs where tab.pendingRemoteTarget?.hostID == change.hostID {
                tab.fileListViewControllerIfLoaded?.hideLoadingIndicator()
            }
        }
        if change.newState == .connecting { dismissedReconnectHostID = nil }
        if change.newState == .connected, change.oldState != .connected {
            for tab in tabs {
                guard let controller = tab.fileListViewControllerIfLoaded,
                      controller.currentRemoteHost?.id == change.hostID else { continue }
                controller.recoverRemoteListingAfterReconnect()
            }
        }
        guard let host = selectedReconnectHost(),
              host.id == change.hostID else {
            return
        }

        if change.newState == .connected { dismissedReconnectHostID = nil }
        showConnectionBanner(for: host, state: change.newState)
    }

    func showConnectionBanner(for host: RemoteHost, state: SSHConnectionState) {
        let message: String
        let pending = selectedTabHasPendingRemoteTarget(hostID: host.id)
        let action = pending ? "Try Again" : "Reconnect"
        reconnectButton.title = action
        reconnectButton.setAccessibilityLabel(action)
        switch state {
        case .connecting:
            message = "Connecting to \(host.displayName)..."
            reconnectButton.isEnabled = false
        case .reconnecting:
            message = "Reconnecting to \(host.displayName)... Some files may have changed."
            reconnectButton.isEnabled = false
        case .failed(let reason):
            if pending {
                selectedTab?.fileListViewControllerIfLoaded?.hideLoadingIndicator()
            }
            guard dismissedReconnectHostID != host.id else { return }
            message = "\(host.displayName) - \(reason.displayMessage)"
            reconnectButton.isEnabled = true
        case .connected, .disconnected:
            hideReconnectBanner()
            return
        }
        let changed = reconnectBanner.isHidden || reconnectBannerLabel.stringValue != message
        reconnectBannerLabel.stringValue = message
        reconnectBannerLabel.toolTip = message
        reconnectBanner.isHidden = false
        if case .failed = state {
            reconnectBannerLabel.maximumNumberOfLines = 3
            reconnectBannerLabel.lineBreakMode = .byWordWrapping
            reconnectBannerHeightConstraint?.constant = 58
        } else {
            reconnectBannerLabel.maximumNumberOfLines = 1
            reconnectBannerLabel.lineBreakMode = .byTruncatingTail
            reconnectBannerHeightConstraint?.constant = 30
        }
        if changed {
            NSAccessibility.post(element: reconnectBannerLabel, notification: .announcementRequested, userInfo: [
                .announcement: message, .priority: NSAccessibilityPriorityLevel.high.rawValue
            ])
        }
    }

    func hideReconnectBanner() {
        reconnectBanner.isHidden = true
        reconnectBannerHeightConstraint?.constant = 0
    }

    func syncReconnectBannerForSelectedTab() {
        guard let host = selectedReconnectHost() else {
            hideReconnectBanner()
            return
        }

        guard let state = RemoteConnectionStateStore.shared.state(for: host.id) else {
            hideReconnectBanner()
            return
        }
        showConnectionBanner(for: host, state: state)
    }

    private func selectedReconnectHost() -> RemoteHost? {
        selectedTab?.remoteHost
    }

    func performUITestRemoteFailureForSelectedHost() -> Bool {
        guard UITestEnvironment.isEnabled,
              let host = selectedReconnectHost() else {
            return false
        }

        RemoteConnectionStateStore.shared.setState(
            .failed(reason: .transport("UI test connection dropped")),
            for: host.id
        )
        guard let state = RemoteConnectionStateStore.shared.state(for: host.id) else { return false }
        showConnectionBanner(for: host, state: state)
        return true
    }

    @objc func dismissReconnectBanner() {
        dismissedReconnectHostID = selectedReconnectHost()?.id
        hideReconnectBanner()
    }

    @objc func reconnectRemoteHost() {
        guard let host = selectedReconnectHost() else { return }

        // Tabs restored from a previous session have no live connection yet;
        // they need the full connect flow, not a registry reconnect.
        if pendingRemoteHostIDs.contains(host.id) {
            showConnectionBanner(for: host, state: .connecting)
            splitCoordinator?.retryRemoteConnection(for: host)
            return
        }

        Task { @MainActor in
            do {
                try await RemoteConnectionRegistry.shared.reconnect(hostID: host.id)
                hideReconnectBanner()
                selectedTab?.fileListViewController.refresh()
            } catch {
                showConnectionBanner(for: host, state: .failed(reason: RemoteHostSession.reason(for: error)))
            }
        }
    }
}
