import AppKit
import os.log

private let logger = Logger(subsystem: "com.detours", category: "split")

extension MainSplitViewController {
    // MARK: - Network Server Mounting

    @discardableResult
    func showConnectToServer() -> NSWindow? {
        guard let window = view.window ?? NSApp.mainWindow ?? NSApp.keyWindow,
              window.attachedSheet == nil, window.sheetParent == nil else { return nil }

        let model = ShareConnectionModel(
            recentShares: SettingsManager.shared.recentServers, services: UITestEnvironment.shareServices
        )
        Task { await connectShare(model, addToRecents: true, over: window) }
        return window
    }

    func showAddRemoteHost() {
        guard let window = view.window ?? NSApp.mainWindow ?? NSApp.keyWindow,
              window.attachedSheet == nil, window.sheetParent == nil else { return }

        let controller = AddRemoteHostWindowController()
        controller.present(over: window) { [weak self] host in
            let storedHost = RemoteHostStore.shared.upsert(host)
            self?.connectRemoteHost(storedHost)
        }
    }

    func connectRemoteHost(_ host: RemoteHost) {
        let targetPane = activePane
        Task { @MainActor in
            let selectedTabWasPending = targetPane.selectedTabHasPendingRemoteTarget(hostID: host.id)
            if !selectedTabWasPending {
                targetPane.showConnectingRemoteHost(host)
            }
            do {
                let resources = try await remoteConnectionTask(for: host).value
                leftPane.resumePendingRemoteTabs(for: host, provider: resources.provider)
                rightPane.resumePendingRemoteTabs(for: host, provider: resources.provider)
                if !selectedTabWasPending {
                    targetPane.loadRemoteHost(
                        host,
                        provider: resources.provider,
                        path: resources.homePath,
                        addToHistory: false
                    )
                }
                if activePane === targetPane {
                    view.window?.makeFirstResponder(targetPane.selectedTab?.fileListViewController.tableView)
                }
            } catch {
                showRemoteConnectionError(error, host: host)
            }
        }
    }

    /// Checks every saved host on launch. Reachable hosts become live sidebar
    /// entries and any restored remote tabs are resumed; unreachable hosts stay
    /// visible with a failed state so the user can retry or remove them.
    func warmRemoteHostsOnLaunch() {
        let hostIDs = leftPane.pendingRemoteHostIDs.union(rightPane.pendingRemoteHostIDs)
        for host in RemoteHostStore.shared.hosts {
            if hostIDs.contains(host.id) {
                retryRemoteConnection(for: host)
            } else {
                prewarmRemoteHost(host)
            }
        }
    }

    /// Re-checks saved hosts that currently have no live session, so a host that
    /// goes down while idle turns its sidebar dot red within a few minutes instead
    /// of staying green until the next launch or click. A host that comes back is
    /// cleared to its idle state so the dot recovers to green the same way.
    func startIdleRemoteHostProbing() {
        idleHostProbeTimer?.invalidate()
        // The controller owns this timer, so the timer's own closure must not own the
        // controller back. The weak capture belongs here, on the closure the timer holds.
        let timer = Timer.scheduledTimer(withTimeInterval: Self.idleHostProbeInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.probeIdleRemoteHosts()
            }
        }
        timer.tolerance = 10
        idleHostProbeTimer = timer
    }

    static let idleHostProbeInterval: TimeInterval = 120

    func probeIdleRemoteHosts() async {
        for host in RemoteHostStore.shared.hosts {
            let stateBefore = RemoteConnectionStateStore.shared.state(for: host.id)
            guard Self.idleProbeCandidate(state: stateBefore, lastConnected: host.lastConnected) else { continue }
            let reachable = await Self.probeRemoteHostReachability(sshTarget: host.sshTarget)
            // The user may have started a connection while the probe ran; decide
            // against the state as it is now, not the one sampled before.
            let stateNow = RemoteConnectionStateStore.shared.state(for: host.id)
            if let update = Self.idleProbeResultState(reachable: reachable, currentState: stateNow) {
                RemoteConnectionStateStore.shared.setState(update, for: host.id)
            }
        }
    }

    /// A host is probed only when its dot makes a claim no live session backs:
    /// green from the last-connected record, or red from an earlier failure.
    nonisolated static func idleProbeCandidate(state: SSHConnectionState?, lastConnected: Date?) -> Bool {
        switch state {
        case nil:
            return lastConnected != nil
        case .failed:
            return true
        default:
            return false
        }
    }

    /// The state to record after a probe, or nil to leave the store untouched.
    /// An unreachable idle host turns failed; a reachable host clears an earlier
    /// failure back to idle. Live states are never overwritten.
    nonisolated static func idleProbeResultState(
        reachable: Bool,
        currentState: SSHConnectionState?
    ) -> SSHConnectionState? {
        switch (reachable, currentState) {
        case (false, nil):
            return .failed(reason: .transport("Server is not reachable."))
        case (true, .failed):
            return .disconnected
        default:
            return nil
        }
    }

    /// "exit 0" succeeds in both POSIX shells and cmd.exe, so the probe works for
    /// Unix and Windows hosts alike; any transport, key, or timeout failure counts
    /// as unreachable, matching what a real connection attempt would hit.
    nonisolated private static func probeRemoteHostReachability(sshTarget: String) async -> Bool {
        do {
            _ = try await SSHRemoteHostKindProbeClient(sshTarget: sshTarget).run("exit 0")
            return true
        } catch {
            return false
        }
    }

    /// Opens the SSH helper connection for a saved host without navigating a pane.
    /// This gives the sidebar an accurate launch-time status for hosts that do
    /// not currently have restored tabs.
    private func prewarmRemoteHost(_ host: RemoteHost) {
        Task { @MainActor in
            do {
                _ = try await remoteConnectionTask(for: host).value
            } catch {
                logger.error("Could not prewarm remote host \(host.displayName): \(error.localizedDescription)")
            }
        }
    }

    /// Connects a host and reopens the restored tabs waiting on it.
    /// On failure the sidebar status dot and the reconnect banner surface the error.
    func retryRemoteConnection(for host: RemoteHost) {
        Task { @MainActor in
            do {
                let resources = try await remoteConnectionTask(for: host).value
                leftPane.resumePendingRemoteTabs(for: host, provider: resources.provider)
                rightPane.resumePendingRemoteTabs(for: host, provider: resources.provider)
            } catch {
                logger.error("Could not reopen remote tabs on \(host.displayName): \(error.localizedDescription)")
            }
        }
    }

    private func remoteConnectionTask(for host: RemoteHost) -> Task<RemoteConnectionResources, Error> {
        Task {
            try await RemoteConnectionRegistry.shared.resources(for: host)
        }
    }

    private func showRemoteConnectionError(_ error: Error, host: RemoteHost) {
        logger.error("Remote connection failed for \(host.displayName, privacy: .private): \(String(describing: error), privacy: .private)")
        let alert = NSAlert()
        alert.messageText = RemoteHostSession.reason(for: error).displayMessage(for: host.displayName)
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.runErrorModal()
    }

    func mountNetworkServer(_ server: NetworkServer) async {
        guard let window = view.window, window.attachedSheet == nil, let url = server.url else { return }
        await connectShare(ShareConnectionModel(server: url, name: server.name), addToRecents: false, over: window)
    }

    static func showPasswordSaveFailure(_ error: Error, share: String, after listing: Task<Void, Never>?, in window: NSWindow) async {
        await listing?.value
        let alert = NSAlert()
        alert.messageText = "Connected to “\(share)”, but the password was not saved."
        FileProblem.log(String(reflecting: error))
        alert.informativeText = "Enter it again next time."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.beginDismissibleSheet(for: window) { _ in }
    }

    private func connectShare(_ model: ShareConnectionModel, addToRecents: Bool, over window: NSWindow) async {
        guard let result = await ShareConnectionWindowController(model: model).connect(over: window) else { return }
        if addToRecents { SettingsManager.shared.addRecentServer(result.address) }
        navigateActivePane(to: result.folder)
        guard let login = result.loginToSave,
              let server = KeychainCredentialStore.account(for: result.address) else { return }
        do {
            try KeychainCredentialStore.shared.save(server: server, username: login.username, password: login.password)
        } catch {
            let listing = activePane.selectedTab?.fileListViewController.dataSource.currentLoadTask
            await Self.showPasswordSaveFailure(error, share: model.serverName, after: listing, in: window)
        }
    }
}
