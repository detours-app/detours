import AppKit

extension FileListDataSource {
    /// Async disclosure loads capture the pane epoch at start; a navigation
    /// in between makes their results ineligible.
    func isEpochCurrent(_ capturedEpoch: UInt64?) -> Bool {
        capturedEpoch == nil || capturedEpoch == currentRefreshEpoch?()
    }

    func isDisclosureCurrent(
        directory: Location,
        epoch: UInt64?,
        generation: UInt64?,
        presentation: UInt64?
    ) -> Bool {
        isEpochCurrent(epoch)
            && (generation == nil || generation == currentRefreshGeneration?(directory))
            && (presentation == nil || presentation == currentPresentationGeneration?())
    }

    func restoreExpansion(of item: FileItem, in view: NSOutlineView) {
        let previous = restoringExpansion
        restoringExpansion = true
        defer { restoringExpansion = previous }
        view.expandItem(item)
    }

    // MARK: - Expansion Events

    func outlineView(_ outlineView: NSOutlineView, shouldExpandItem item: Any) -> Bool {
        guard !isDropHoverActive else { return false }
        guard let fileItem = item as? FileItem else { return false }

        if fileItem.isVirtualSharedFolder {
            if fileItem.children != nil {
                return true
            }
            loadVirtualSharedChildrenAsync(for: fileItem, in: outlineView)
            return false
        }

        if fileItem.isRemote,
           staleRemoteDirectories.contains(fileItem.location) {
            loadRemoteChildrenAsync(for: fileItem, in: outlineView)
            return false
        }

        // If children are already loaded, expand immediately
        if fileItem.children != nil {
            // Apply git status to children
            if let children = fileItem.children {
                if fileItem.isRemote {
                    updateRemoteGitStatus(for: children, statuses: remoteGitStatuses)
                } else {
                    updateGitStatus(for: children, statuses: gitStatuses)
                }
            }
            return true
        }

        guard fileItem.isLocal else {
            loadRemoteChildrenAsync(for: fileItem, in: outlineView)
            return false
        }

        // Remote filesystems and local File Provider domains can both block while
        // resolving metadata. Never enumerate either one from this AppKit callback.
        if VolumeMonitor.requiresAsynchronousDirectoryAccess(fileItem.url) {
            loadChildrenAsync(for: fileItem, in: outlineView)
            return false // Don't expand yet; will expand after async load
        }

        // Local volume: load synchronously as before
        let loaded = fileItem.loadChildren(showHidden: showHiddenFiles, sortDescriptor: sortDescriptor,
                                           foldersOnTop: SettingsManager.shared.foldersOnTop) { error in
            self.reportExpansionFailure(error, item: fileItem, restoring: self.restoringExpansion)
        }
        guard loaded != nil else { return false }
        if let children = fileItem.children {
            updateGitStatus(for: children, statuses: gitStatuses)
        }
        return true
    }

    private func reportExpansionFailure(_ error: Error, item: FileItem, restoring: Bool) {
        guard !(error is CancellationError), !Task.isCancelled else { return }
        applier.setChildren(nil, of: item)
        let message: String
        switch error {
        case DirectoryLoadError.cancelled: return
        case DirectoryLoadError.accessDenied, CocoaError.fileReadNoPermission:
            message = "You don’t have permission to open “\(item.name)”."
        case DirectoryLoadError.notFound, CocoaError.fileReadNoSuchFile, CocoaError.fileNoSuchFile, RemoteFileProviderError.notFound:
            expandedFolders.remove(item.expansionURL)
            message = item.isSymbolicLink ? "The target of “\(item.name)” is missing." : "The folder “\(item.name)” no longer exists."
        default: message = FileProblem.message(error, action: "open", name: item.name)
        }
        if !restoring { presentExpansionError(FileProblem(message)) }
    }

    /// Load children asynchronously for a folder backed by a network filesystem or File Provider.
    private func loadChildrenAsync(for item: FileItem, in outlineView: NSOutlineView) {
        let restoring = restoringExpansion
        let itemID = ObjectIdentifier(item)
        guard pendingChildLoads.insert(itemID).inserted else { return }

        // Show a spinner in the row while loading
        let row = outlineView.row(forItem: item)
        var spinner: NSProgressIndicator?
        if row >= 0, let rowView = outlineView.rowView(atRow: row, makeIfNecessary: false) {
            let indicator = NSProgressIndicator()
            indicator.style = .spinning
            indicator.controlSize = .small
            indicator.sizeToFit()
            indicator.frame = folderLoadingSpinnerFrame(in: rowView.bounds)
            rowView.addSubview(indicator)
            indicator.startAnimation(nil)
            spinner = indicator
        }

        let showHidden = showHiddenFiles
        let statuses = gitStatuses
        let sort = sortDescriptor
        let foldersTop = SettingsManager.shared.foldersOnTop
        let epoch = currentRefreshEpoch?()
        let generation = currentRefreshGeneration?(item.location)
        let presentation = currentPresentationGeneration?()
        Task { @MainActor [weak self] in
            defer {
                self?.pendingChildLoads.remove(itemID)
                spinner?.stopAnimation(nil)
                spinner?.removeFromSuperview()
            }

            do {
                let children = try await item.fetchChildrenAsync(
                    showHidden: showHidden,
                    sortDescriptor: sort,
                    foldersOnTop: foldersTop
                )
                guard let self else { return }
                guard self.isDisclosureCurrent(
                    directory: item.location,
                    epoch: epoch,
                    generation: generation,
                    presentation: presentation
                ) else { return }

                self.applier.setChildren(children, of: item)
                self.updateGitStatus(for: children, statuses: statuses)
                self.applier.reloadSubtree(item)
                outlineView.expandItem(item)
                self.restoreSavedChildExpansions(of: item, in: outlineView)
            } catch {
                guard let self,
                      self.isDisclosureCurrent(
                        directory: item.location,
                        epoch: epoch,
                        generation: generation,
                        presentation: presentation
                      ) else { return }
                self.reportExpansionFailure(error, item: item, restoring: restoring)
            }
        }
    }

    /// A full directory reload recreates FileItem instances. Once an asynchronously
    /// loaded parent is available, continue restoring any saved nested expansions.
    /// Expanding a not-yet-loaded child re-enters the asynchronous path above.
    private func restoreSavedChildExpansions(of item: FileItem, in outlineView: NSOutlineView) {
        guard let children = item.children else { return }
        for child in children where child.isNavigableFolder && expandedFolders.contains(child.expansionURL) {
            restoreExpansion(of: child, in: outlineView)
        }
    }

    private func folderLoadingSpinnerFrame(in bounds: NSRect) -> NSRect {
        let density = SettingsManager.shared.fileListRowDensity
        let size = density.loadingSpinnerSize
        return NSRect(
            x: density.loadingSpinnerLeading,
            y: bounds.midY - size / 2,
            width: size,
            height: size
        )
    }

    private func loadRemoteChildrenAsync(for item: FileItem, in outlineView: NSOutlineView) {
        let restoring = restoringExpansion
        guard let provider = currentRemoteProvider else { return }

        let row = outlineView.row(forItem: item)
        var spinner: NSProgressIndicator?
        if row >= 0, let rowView = outlineView.rowView(atRow: row, makeIfNecessary: false) {
            let indicator = NSProgressIndicator()
            indicator.style = .spinning
            indicator.controlSize = .small
            indicator.sizeToFit()
            indicator.frame = folderLoadingSpinnerFrame(in: rowView.bounds)
            rowView.addSubview(indicator)
            indicator.startAnimation(nil)
            spinner = indicator
        }

        let showHidden = showHiddenFiles
        let epoch = currentRefreshEpoch?()
        let generation = currentRefreshGeneration?(item.location)
        let presentation = currentPresentationGeneration?()

        Task { @MainActor [weak self] in
            defer {
                spinner?.stopAnimation(nil)
                spinner?.removeFromSuperview()
            }

            do {
                guard let self else { return }
                let entries = try await provider.list(item.location, showHidden: showHidden)
                guard self.isDisclosureCurrent(
                    directory: item.location,
                    epoch: epoch,
                    generation: generation,
                    presentation: presentation
                ) else { return }
                _ = self.reconcileListingEntries(entries, in: item.location)
                self.applier.reloadSubtree(item)
                outlineView.expandItem(item)
                if SettingsManager.shared.settings.gitStatusEnabled {
                    self.fetchRemoteGitStatus(for: item.location, provider: provider)
                }
            } catch {
                guard let self,
                      self.isDisclosureCurrent(
                        directory: item.location,
                        epoch: epoch,
                        generation: generation,
                        presentation: presentation
                      ) else { return }
                self.reportExpansionFailure(error, item: item, restoring: restoring)
            }
        }
    }

    func loadRemoteChildrenForExpansionRestore(_ item: FileItem) async {
        guard let provider = currentRemoteProvider,
              item.children == nil || staleRemoteDirectories.contains(item.location) else {
            return
        }
        let epoch = currentRefreshEpoch?()
        let generation = currentRefreshGeneration?(item.location)
        let presentation = currentPresentationGeneration?()
        do {
            let entries = try await provider.list(item.location, showHidden: showHiddenFiles)
            guard isDisclosureCurrent(
                directory: item.location,
                epoch: epoch,
                generation: generation,
                presentation: presentation
            ) else { return }
            _ = reconcileListingEntries(entries, in: item.location)
            if SettingsManager.shared.settings.gitStatusEnabled {
                fetchRemoteGitStatus(for: item.location, provider: provider)
            }
        } catch {
            guard isDisclosureCurrent(
                directory: item.location,
                epoch: epoch,
                generation: generation,
                presentation: presentation
            ) else { return }
            reportExpansionFailure(error, item: item, restoring: true)
        }
    }

    private func loadVirtualSharedChildrenAsync(for item: FileItem, in outlineView: NSOutlineView) {
        let restoring = restoringExpansion
        let showHidden = showHiddenFiles
        let sort = sortDescriptor
        let foldersTop = SettingsManager.shared.foldersOnTop
        let cloudDocsURL = item.url.standardizedFileURL
        let epoch = currentRefreshEpoch?()
        let generation = currentRefreshGeneration?(item.location)
        let presentation = currentPresentationGeneration?()

        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let sources = try await self.loadICloudSharedSources(cloudDocsURL: cloudDocsURL, showHidden: showHidden)
                guard self.isDisclosureCurrent(
                    directory: item.location,
                    epoch: epoch,
                    generation: generation,
                    presentation: presentation
                ) else { return }
                let sharedItems = self.composeICloudSharedTopLevelItems(
                    from: sources,
                    cloudDocsURL: cloudDocsURL,
                    showHidden: showHidden
                )
                let sortedChildren = FileItem.sorted(sharedItems, by: sort, foldersOnTop: foldersTop)
                for child in sortedChildren {
                    child.parent = item
                }
                self.applier.setChildren(sortedChildren, of: item)
                self.updateGitStatus(for: sortedChildren, statuses: self.gitStatuses)
                self.applier.reloadSubtree(item)
                outlineView.expandItem(item)
            } catch {
                guard self.isDisclosureCurrent(
                    directory: item.location,
                    epoch: epoch,
                    generation: generation,
                    presentation: presentation
                ) else { return }
                self.reportExpansionFailure(error, item: item, restoring: restoring)
            }
        }
    }

    func outlineView(_ outlineView: NSOutlineView, shouldCollapseItem item: Any) -> Bool {
        guard let fileItem = item as? FileItem else { return true }

        // Check if any selected item is a descendant of this folder
        let selectedRows = outlineView.selectedRowIndexes
        var hasDescendantSelected = false

        for row in selectedRows {
            guard let selectedItem = outlineView.item(atRow: row) as? FileItem else { continue }
            if isItem(selectedItem, descendantOf: fileItem) {
                hasDescendantSelected = true
                break
            }
        }

        // If a descendant is selected, we'll move selection to the collapsed folder after collapse
        if hasDescendantSelected {
            let folderRow = outlineView.row(forItem: fileItem)
            if folderRow >= 0 {
                // Defer selection change until after collapse completes
                DispatchQueue.main.async {
                    outlineView.selectRowIndexes(
                        IndexSet(integer: folderRow),
                        byExtendingSelection: false,
                        origin: .automatic
                    )
                }
            }
        }

        return true
    }

    /// Checks if an item is a descendant of another item
    private func isItem(_ item: FileItem, descendantOf ancestor: FileItem) -> Bool {
        var current: FileItem? = item.parent
        while let parent = current {
            if parent === ancestor {
                return true
            }
            current = parent.parent
        }
        return false
    }

    func outlineViewItemDidExpand(_ notification: Notification) {
        guard let fileItem = notification.userInfo?["NSObject"] as? FileItem else { return }
        expandedFolders.insert(fileItem.expansionURL)
        expansionDelegate?.dataSourceDidExpandItem(fileItem)
    }

    func outlineViewItemDidCollapse(_ notification: Notification) {
        // Skip if we're suppressing collapse notifications during reload
        guard !suppressCollapseNotifications else { return }
        guard let fileItem = notification.userInfo?["NSObject"] as? FileItem else { return }
        expandedFolders.remove(fileItem.expansionURL)
        expansionDelegate?.dataSourceDidCollapseItem(fileItem)
    }
}
