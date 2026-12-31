import SwiftUI

extension QuickNavView {
    func loadInitialResults() {
        // Drop stale entries for hosts that no longer exist before showing anything
        FrecencyStore.shared.pruneUnknownRemoteHosts(knownHostIDs: knownHostIDs())
        session.pruneUnknownRemoteHosts(knownHostIDs: knownHostIDs())

        if isRemoteScope {
            performRemoteSearch("")
            return
        }

        // Show top frecent directories on initial load
        frecencyResults = FrecencyStore.shared.frecencyLocationMatches(
            for: "", connectedHostIDs: connectedHostIDs(), limit: emptyQueryLimit
        )
        spotlightResults = []
        scopedResults = []
        updateMergedResults()
    }

    func performSearch(_ newQuery: String) {
        spotlightDebounce?.cancel()
        spotlightSearch.cancel()
        scopedSearchTask?.cancel()
        remoteSearchTask?.cancel()
        remoteSearchNotice = nil
        scopedSearchInFlight = false
        spotlightInFlight = false
        guard session.mode == .files else {
            remoteSearchInFlight = false
            return
        }
        resumedRows = session.restoredSearchRows
        let generation = session.generation
        if isRemoteScope {
            performRemoteSearch(newQuery)
            return
        }

        spotlightResults = []
        scopedResults = []

        let connected = connectedHostIDs()

        // Empty query: just show frecency
        if newQuery.trimmingCharacters(in: .whitespaces).isEmpty {
            frecencyResults = FrecencyStore.shared.frecencyLocationMatches(
                for: "", connectedHostIDs: connected, limit: emptyQueryLimit
            )
            spotlightResults = []
            scopedResults = []
            updateMergedResults()
            return
        }

        // INSTANTLY show frecency matches (no blocking)
        frecencyResults = FrecencyStore.shared.frecencyLocationMatches(
            for: newQuery, connectedHostIDs: connected, limit: maxResults
        )
        updateMergedResults()

        let roots = searchRoots
        let includeHidden = SettingsManager.shared.searchIncludesHidden
        scopedSearchInFlight = true
        spotlightInFlight = true
        scopedSearchTask = Task { @MainActor in
            let urls = await Self.localMatches(
                for: newQuery,
                in: roots,
                includeHidden: includeHidden,
                limit: maxResults
            )
            guard !Task.isCancelled, session.generation == generation, session.mode == .files else { return }
            scopedResults = urls
            scopedSearchInFlight = false
            updateMergedResults()
        }

        // Debounce the filesystem-wide Spotlight search so fast typing doesn't
        // spin up an NSMetadataQuery on every keystroke.
        spotlightDebounce = Task { @MainActor in
            try? await Task.sleep(nanoseconds: spotlightDebounceInterval)
            guard !Task.isCancelled, session.generation == generation, session.mode == .files else { return }
            spotlightSearch.search(for: newQuery) { urls in
                guard session.generation == generation, session.mode == .files else { return }
                spotlightResults = urls
                updateMergedResults()
            }
        }
    }

    func runUITestQuickNavCommandLoop() async {
        while !Task.isCancelled {
            if let command = UITestEnvironment.currentQuickNavCommand(),
               command.id != lastUITestQuickNavCommandID {
                lastUITestQuickNavCommandID = command.id
                await applyUITestQuickNavCommand(command)
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
    }

    func applyUITestQuickNavCommand(_ command: UITestEnvironment.QuickNavCommand) async {
        if command.action == "clearVisits",
           ProcessInfo.processInfo.environment["DETOURS_UI_TEST_RELEASE_CAPTURE"] == "1" {
            FrecencyStore.shared.clearAll()
            onDismiss()
            return
        }
        session.editQuery(command.query)
        performSearch(command.query)

        guard let action = command.action else { return }
        if action == "dismiss" {
            onDismiss()
            return
        }

        await waitForUITestQuickNavMatch(query: command.query)
        selectUITestQuickNavMatch(query: command.query)

        switch action {
        case "enter":
            selectCurrent()
        case "commandEnter":
            revealCurrent()
        default:
            break
        }
    }

    func waitForUITestQuickNavMatch(query: String) async {
        for _ in 0..<50 {
            if quickNavResultsContainUITestMatch(query: query) || (!results.isEmpty && query.isEmpty) {
                return
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
    }

    func selectUITestQuickNavMatch(query: String) {
        guard !query.isEmpty,
              let index = results.firstIndex(where: { quickNavResult($0, matches: query) }) else {
            return
        }
        session.select(results[index].location)
    }

    func quickNavResultsContainUITestMatch(query: String) -> Bool {
        guard !query.isEmpty else { return !results.isEmpty }
        return results.contains { quickNavResult($0, matches: query) }
    }

    func quickNavResult(_ result: QuickNavResult, matches query: String) -> Bool {
        result.title.localizedCaseInsensitiveContains(query) ||
            result.subtitle.localizedCaseInsensitiveContains(query)
    }

    /// IDs of remote hosts with a live connection right now.
    func connectedHostIDs() -> Set<UUID> {
        Set(RemoteConnectionStateStore.shared.snapshot()
            .filter { $0.value == .connected }
            .map { $0.key })
    }

    /// IDs of all remote hosts that still exist in the host store.
    func knownHostIDs() -> Set<UUID> {
        Set(RemoteHostStore.shared.hosts.map { $0.id })
    }

    /// Remote-scope search (A2-A6): show this host's recent locations immediately, then stream
    /// whole-host name matches from the server, debounced and cancelling the previous keystroke's
    /// search. Local Spotlight / scoped walk are never used here.
    func performRemoteSearch(_ newQuery: String) {
        remoteSearchTask?.cancel()
        remoteSearchNotice = nil
        let generation = session.generation

        guard !isDisconnectedRemote, let host = remoteHost, let provider = remoteProvider else {
            session.updateRows([], generation: generation)
            remoteSearchInFlight = false
            return
        }

        // Recent remote places for THIS host only (A6), shown instantly alongside live results.
        frecencyResults = FrecencyStore.shared.frecencyLocationMatches(
            for: newQuery,
            remoteHosts: [host],
            connectedHostIDs: connectedHostIDs(),
            includeRemote: true,
            limit: maxResults
        ).filter {
            if case .remote(let hostID, _) = $0.location { return hostID == host.id }
            return false
        }
        remoteLiveResults = []

        let trimmed = newQuery.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            remoteSearchInFlight = false
            updateRemoteMergedResults()
            return
        }

        // Spinner shows immediately (including during the debounce) so it is clear a search is running.
        remoteSearchInFlight = true
        updateRemoteMergedResults()

        let cap = remoteSearchCap
        let searchRoot = remoteSearchRoot
        remoteSearchTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: spotlightDebounceInterval)
            guard !Task.isCancelled, session.generation == generation, session.mode == .files else { return }

            var collected: [QuickNavResult] = []
            do {
                for try await batch in provider.find(query: trimmed, cap: cap, root: searchRoot) {
                    guard !Task.isCancelled, session.generation == generation, session.mode == .files else { return }
                    collected.append(contentsOf: batch.map { item in
                        QuickNavResult.remote(
                            location: item.location,
                            host: host,
                            isConnected: true,
                            score: 0,
                            isDirectory: item.isDirectory
                        )
                    })
                    remoteLiveResults = collected
                    updateRemoteMergedResults()
                }
                // If a newer keystroke superseded this search, leave the in-flight state to it.
                guard !Task.isCancelled, session.generation == generation, session.mode == .files else { return }
                resumedRows = []
                remoteSearchInFlight = false
                updateRemoteMergedResults()
            } catch is CancellationError {
                // Superseded by a newer keystroke; the new search owns the in-flight state.
            } catch {
                guard session.generation == generation, session.mode == .files else { return }
                remoteSearchInFlight = false
                FileProblem.log(String(reflecting: error))
                let folder = remoteSearchRoot?.lastPathComponent ?? "this folder"
                if case RemoteFileProviderError.explanation(let reason) = error {
                    remoteSearchNotice = reason
                } else {
                    remoteSearchNotice = "Couldn’t search “\(folder)”. Reconnect and try again."
                }
                updateRemoteMergedResults()
            }
        }
    }

    /// Merge this host's recent places (frecency, on top) with the live find results (server order:
    /// home and /opt first), de-duplicated by location. Server ordering is preserved, not re-sorted,
    /// so priority-root matches stay first (A3).
    func updateRemoteMergedResults() {
        var seen = Set<Location>()
        var merged: [QuickNavResult] = []
        for result in frecencyResults + remoteLiveResults where !seen.contains(result.location) {
            seen.insert(result.location)
            merged.append(result)
        }
        session.updateRows(merged + resumedRows, generation: session.generation, limit: query.isEmpty ? emptyQueryLimit : maxResults)
    }

    func updateMergedResults() {
        let merged = FrecencyStore.shared.mergeLocationResults(
            frecency: frecencyResults,
            spotlight: scopedResults + spotlightResults,
            limit: Int.max
        )
        session.updateRows(merged + resumedRows, generation: session.generation, limit: query.isEmpty ? emptyQueryLimit : maxResults)
    }
}
