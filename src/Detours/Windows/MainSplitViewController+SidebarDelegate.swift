import AppKit

// MARK: - SidebarDelegate

extension MainSplitViewController: SidebarDelegate {
    func sidebarDidSelectItem(_ item: SidebarItem) {
        guard viewIfLoaded?.window?.attachedSheet == nil else { return }
        if case .remoteHost(let host) = item {
            connectRemoteHost(host)
            return
        }

        guard let url = item.url else { return }
        navigateActivePane(to: url)
        // Restore focus to the active pane's file list
        view.window?.makeFirstResponder(activePane.selectedTab?.fileListViewController.tableView)
    }

    func sidebarDidSelectServer(_ server: NetworkServer) {
        guard viewIfLoaded?.window?.attachedSheet == nil else { return }
        Task {
            await mountNetworkServer(server)
        }
    }

    func sidebarDidRequestEject(_ volume: VolumeInfo) {
        Task.detached {
            let failures = VolumeEjector.eject(volume)
            await VolumeEjector.presentFailures(failures)
        }
    }

    func sidebarDidRequestEjectServer(host: String) {
        let mountedVolumes = VolumeMonitor.shared.volumes
        Task.detached {
            let failures = VolumeEjector.ejectServer(host: host, mountedVolumes: mountedVolumes)
            await VolumeEjector.presentFailures(failures)
        }
    }

    func sidebarDidAddFavorite(_ url: URL, at index: Int?) {
        var favorites = SettingsManager.shared.favorites
        let path = url.path
        guard !favorites.contains(path) else { return }
        if let index = index {
            let insertIndex = min(index, favorites.count)
            favorites.insert(path, at: insertIndex)
        } else {
            favorites.append(path)
        }
        SettingsManager.shared.favorites = favorites
    }

    func sidebarDidRemoveFavorite(_ url: URL) {
        var favorites = SettingsManager.shared.favorites
        favorites.removeAll { $0 == url.path }
        SettingsManager.shared.favorites = favorites
    }

    static func removeServerAlert(for host: RemoteHost) -> NSAlert {
        let alert = NSAlert()
        alert.messageText = "Remove “\(host.displayName)” from the sidebar?"
        alert.informativeText = "Its tabs will switch to a folder on your Mac."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Remove")
        alert.addButton(withTitle: "Cancel")
        return alert
    }

    func sidebarDidRemoveRemoteHost(_ host: RemoteHost) {
        guard Self.removeServerAlert(for: host).runDismissibleModal() == .alertFirstButtonReturn else { return }

        RemoteHostStore.shared.remove(id: host.id)
        leftPane.navigateTabsViewingRemovedRemoteHost(host.id)
        rightPane.navigateTabsViewingRemovedRemoteHost(host.id)
        Task {
            await RemoteConnectionRegistry.shared.unregister(hostID: host.id)
        }
    }

    func sidebarDidReorderFavorites(_ urls: [URL]) {
        SettingsManager.shared.favorites = urls.map { $0.path }
    }

    func sidebarDidDropFiles(_ urls: [URL], to destination: URL, isCopy: Bool) {
        var affected: Set<Location> = [.local(destination.standardizedFileURL)]
        for url in urls {
            affected.insert(.local(url.deletingLastPathComponent().standardizedFileURL))
        }
        Task { @MainActor in
            do {
                let results = try await PaneFileOperationCoordinator.shared.perform(affecting: affected) {
                    if isCopy {
                        return try await FileOperationQueue.shared.copy(items: urls, to: destination, undoManager: undoManager)
                    }
                    return try await FileOperationQueue.shared.move(items: urls, to: destination, undoManager: undoManager)
                }
                revealOperationResults(
                    results.map(Location.local),
                    destination: .local(destination.standardizedFileURL),
                    affecting: affected
                )
                refreshAffectedPanes(sources: urls, destination: destination)
            } catch {
                FileOperationQueue.shared.presentError(error)
            }
        }
    }

    private func refreshAffectedPanes(sources: [URL], destination: URL) {
        var affectedDirs = Set<URL>()
        affectedDirs.insert(destination.standardizedFileURL)
        for url in sources {
            affectedDirs.insert(url.deletingLastPathComponent().standardizedFileURL)
        }

        for pane in [leftPane, rightPane] {
            if let currentDir = pane.currentDirectory?.standardizedFileURL,
               affectedDirs.contains(currentDir) {
                pane.refresh()
            }
        }
    }
}
