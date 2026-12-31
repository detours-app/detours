import AppKit

extension FileListDataSource {
    func fetchGitStatus(for directory: URL, invalidatingCache: Bool = false) {
        localGitStatusTask?.cancel()
        localGitStatusTask = Task {
            if invalidatingCache {
                await GitStatusProvider.shared.invalidateCache(for: directory)
            }
            let providerStatuses = await LocalFileProvider.shared.gitStatus(for: .local(directory))
            let localStatuses = providerStatuses.compactMap { location, status -> (URL, GitStatus)? in
                guard case .local(let url) = location else { return nil }
                return (Self.canonicalGitStatusURL(url), status)
            }
            let statuses = Dictionary(localStatuses, uniquingKeysWith: { existing, _ in existing })
            guard !Task.isCancelled else { return }

            // Update on main thread
            await MainActor.run {
                // Make sure we're still viewing the same directory
                guard currentDirectoryForGit == directory else { return }

                gitStatuses = statuses

                // Update items with git status and redraw only changed rows.
                let changed = updateGitStatus(for: items, statuses: statuses)
                for item in changed {
                    requestRowRefresh(for: item, columns: IndexSet(integer: 0))
                }
            }
        }
    }

    func fetchRemoteGitStatus(for directory: Location, provider: any FileProvider) {
        guard case .remote = directory else { return }
        remoteGitStatusTasks[directory]?.cancel()
        let task = Task { [weak self] in
            let statuses: [Location: GitStatus]
            do {
                statuses = try await provider.gitStatus(for: directory)
            } catch {
                guard !Task.isCancelled, let self, self.shouldApplyRemoteGitStatus(for: directory) else { return }
                self.remoteGitStatusTasks[directory] = nil
                self.unavailableGitDirectories.insert(directory)
                return
            }
            guard !Task.isCancelled else { return }

            await MainActor.run { [weak self] in
                guard let self else { return }
                self.remoteGitStatusTasks[directory] = nil
                guard self.shouldApplyRemoteGitStatus(for: directory) else { return }

                self.unavailableGitDirectories.remove(directory)
                self.setRemoteGitStatuses(statuses, for: directory)
                let changed = self.updateRemoteGitStatus(for: self.items, statuses: self.remoteGitStatuses)
                for item in changed {
                    self.requestRowRefresh(for: item, columns: IndexSet(integer: 0))
                }
            }
        }
        remoteGitStatusTasks[directory] = task
    }

    private func shouldApplyRemoteGitStatus(for directory: Location) -> Bool {
        guard case .remote(let statusHostID, let statusPath) = directory,
              case .remote(let currentHostID, let currentPath) = currentRemoteDirectoryForGit else {
            return false
        }
        guard statusHostID == currentHostID else { return false }
        return Self.remotePath(statusPath, isEqualToOrDescendantOf: currentPath)
    }

    private static func remotePath(_ path: String, isEqualToOrDescendantOf parent: String) -> Bool {
        let normalizedPath = normalizeRemotePath(path)
        let normalizedParent = normalizeRemotePath(parent)
        if normalizedParent == "/" {
            return true
        }
        return normalizedPath == normalizedParent || normalizedPath.hasPrefix(normalizedParent + "/")
    }

    private static func normalizeRemotePath(_ path: String) -> String {
        let components = path.split(separator: "/").filter { !$0.isEmpty }
        guard !components.isEmpty else { return "/" }
        return "/" + components.joined(separator: "/")
    }

    func setRemoteGitStatuses(_ statuses: [Location: GitStatus], for directory: Location) {
        // Providers return repository-wide status. Each listing owns only its
        // immediate children so expanded folders cannot retain overlapping results.
        let normalizedDirectory = PaneRefreshScheduler.normalizedDirectory(directory)
        remoteGitStatusesByDirectory[normalizedDirectory] = statuses.filter { location, _ in
            PaneRefreshScheduler.normalizedDirectory(location.deletingLastPathComponent()) == normalizedDirectory
        }
        remoteGitStatuses = remoteGitStatusesByDirectory.values.reduce(into: [:]) { partial, directoryStatuses in
            partial.merge(directoryStatuses) { _, new in new }
        }
    }

    /// Find an item by URL in the item tree (searches recursively through children)
    func findItem(withURL url: URL, in items: [FileItem]) -> FileItem? {
        // Use path comparison because directory URLs may have trailing slashes
        // that cause URL equality to fail even for the same path
        let targetPath = url.standardizedFileURL.path
        for item in items {
            if item.expansionURL.path == targetPath {
                return item
            }
            if let children = item.children,
               let found = findItem(withURL: url, in: children) {
                return found
            }
        }
        return nil
    }

    func findItem(withLocation location: Location, in items: [FileItem]) -> FileItem? {
        for item in items {
            if item.location == location {
                return item
            }
            if let children = item.children,
               let found = findItem(withLocation: location, in: children) {
                return found
            }
        }
        return nil
    }

    /// - Returns: items whose badge actually changed, so callers redraw only
    ///   those rows.
    @discardableResult
    func updateGitStatus(for items: [FileItem], statuses: [URL: GitStatus]) -> [FileItem] {
        var changed: [FileItem] = []
        for item in items {
            // Remote items get git status from the remote provider, keyed by
            // Location; the URL-keyed local statuses don't apply (and .url traps).
            guard case .local(let url) = item.location else { continue }
            let newStatus = statuses[Self.canonicalGitStatusURL(url)]
            if item.gitStatus != newStatus {
                item.gitStatus = newStatus
                changed.append(item)
            }
            if let children = item.children {
                changed.append(contentsOf: updateGitStatus(for: children, statuses: statuses))
            }
        }
        return changed
    }

    static func canonicalGitStatusURL(_ url: URL) -> URL {
        // Git tracks a symlink as its own entry. Resolve aliases of the containing directory.
        url.deletingLastPathComponent().resolvingSymlinksInPath()
            .appendingPathComponent(url.lastPathComponent, isDirectory: false).standardizedFileURL
    }

    @discardableResult
    func updateRemoteGitStatus(for items: [FileItem], statuses: [Location: GitStatus]) -> [FileItem] {
        var changed: [FileItem] = []
        for item in items {
            guard item.isRemote else { continue }
            let newStatus = statuses[item.location]
            if item.gitStatus != newStatus {
                item.gitStatus = newStatus
                changed.append(item)
            }
            if let children = item.children {
                changed.append(contentsOf: updateRemoteGitStatus(for: children, statuses: statuses))
            }
        }
        return changed
    }

    /// Invalidate git status cache for current directory (call after file operations)
    func invalidateGitStatus() {
        guard let directory = currentDirectoryForGit else { return }
        Task {
            await GitStatusProvider.shared.invalidateCache(for: directory)
        }
    }
}
