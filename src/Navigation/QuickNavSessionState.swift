import DetoursProcess
import Foundation
import Observation

@MainActor
@Observable
final class QuickNavSessionState {
    enum Mode { case files, history }

    private(set) var query = ""
    private(set) var mode = Mode.files
    private(set) var rows: [QuickNavResult] = []
    private(set) var selectedLocation: Location?
    private(set) var hasNavigated = false
    private(set) var generation: UInt64 = 0
    private(set) var historyRows: [String] = []
    private(set) var selectedHistoryIdentity: String?
    var fieldSelectionToRestore: NSRange?
    var statusMessage: String?

    private struct SavedSearch {
        let query: String
        let fieldSelection: NSRange
        let rows: [QuickNavResult]
        let selectedLocation: Location?
        let hasNavigated: Bool
        let edited: Bool
        let recorded: Bool
    }

    private let context: QuickNavHistoryStore.Context
    private let history: QuickNavHistoryStore
    private var savedSearch: SavedSearch?
    private var historySnapshot: [String] = []
    private var edited = false
    private var recorded = false
    private var dismissed = false
    private var preserveRestoredSelection = false

    init(context: QuickNavHistoryStore.Context, history: QuickNavHistoryStore) {
        self.context = context
        self.history = history
    }

    var selectedResult: QuickNavResult? { rows.first { $0.location == selectedLocation } }
    var selectedHistoryQuery: String? {
        historyRows.first { QuickNavMatcher.folded($0) == selectedHistoryIdentity }
    }
    var historyIsEmpty: Bool { historySnapshot.isEmpty }

    func pruneUnknownRemoteHosts(knownHostIDs: Set<UUID>) {
        history.pruneUnknownRemoteHosts(knownHostIDs: knownHostIDs)
    }

    func editQuery(_ text: String) {
        guard text != query else { return }
        statusMessage = nil
        if mode == .history {
            query = text
            filterHistory()
        } else {
            beginSearch(text, recalled: false)
        }
    }

    private func beginSearch(_ text: String, recalled: Bool) {
        generation &+= 1
        query = text
        mode = .files
        edited = !recalled
        recorded = false
        dismissed = false
        rows = []
        selectedLocation = nil
        hasNavigated = false
        preserveRestoredSelection = false
        savedSearch = nil
        historySnapshot = []
        historyRows = []
        selectedHistoryIdentity = nil
        fieldSelectionToRestore = nil
        statusMessage = nil
    }

    func updateRows(_ candidates: [QuickNavResult], generation: UInt64, limit: Int = 50, isPathSearch: Bool = false) {
        guard mode == .files, generation == self.generation else { return }
        var seen = Set<Location>()
        let unique = candidates.filter { seen.insert($0.location).inserted }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let ranked = unique.compactMap { row -> (QuickNavResult, QuickNavMatcher.Tier?)? in
            if trimmed.isEmpty || isPathSearch { return (row, nil) }
            guard let match = QuickNavMatcher.match(query: query, filename: row.title, path: row.location.path) else { return nil }
            return (row, match.tier)
        }.sorted { lhs, rhs in
            if isPathSearch { return lhs.0.title.localizedStandardCompare(rhs.0.title) == .orderedAscending }
            if lhs.1 != rhs.1 { return (lhs.1?.rawValue ?? 0) < (rhs.1?.rawValue ?? 0) }
            if lhs.0.score != rhs.0.score { return lhs.0.score > rhs.0.score }
            return lhs.0.location.path < rhs.0.location.path
        }.map(\.0)
        if hasNavigated || preserveRestoredSelection {
            let next = Dictionary(uniqueKeysWithValues: ranked.map { ($0.location, $0) })
            let oldIDs = Set(rows.map(\.location))
            rows = Array((rows.compactMap { next[$0.location] } + ranked.filter { !oldIDs.contains($0.location) }).prefix(limit))
            if !rows.contains(where: { $0.location == selectedLocation }) { selectedLocation = nil }
        } else {
            rows = Array(ranked.prefix(limit))
            selectedLocation = rows.first?.location
        }
    }

    func select(_ location: Location) {
        guard mode == .files, rows.contains(where: { $0.location == location }) else { return }
        hasNavigated = true
        preserveRestoredSelection = false
        selectedLocation = location
        statusMessage = nil
    }

    func selectHistory(_ query: String) {
        guard mode == .history, historyRows.contains(query) else { return }
        selectedHistoryIdentity = QuickNavMatcher.folded(query)
    }

    func moveSelection(by delta: Int) {
        statusMessage = nil
        if mode == .history {
            let current = historyRows.firstIndex { QuickNavMatcher.folded($0) == selectedHistoryIdentity }
            let next = current.map { $0 + delta } ?? (delta > 0 ? 0 : historyRows.count - 1)
            guard historyRows.indices.contains(next) else { return }
            selectedHistoryIdentity = QuickNavMatcher.folded(historyRows[next])
        } else {
            hasNavigated = true
            preserveRestoredSelection = false
            let current = rows.firstIndex { $0.location == selectedLocation }
            let next = current.map { $0 + delta } ?? (delta > 0 ? 0 : rows.count - 1)
            guard rows.indices.contains(next) else { return }
            selectedLocation = rows[next].location
        }
    }

    func enterHistory(fieldSelection: NSRange) {
        guard mode == .files else { return }
        savedSearch = SavedSearch(query: query, fieldSelection: fieldSelection, rows: rows,
            selectedLocation: selectedLocation, hasNavigated: hasNavigated, edited: edited, recorded: recorded)
        generation &+= 1
        mode = .history
        query = ""
        statusMessage = nil
        historySnapshot = history.queries(in: context)
        filterHistory()
    }

    func useSelectedHistoryQuery() {
        guard mode == .history, let chosen = selectedHistoryQuery else { return }
        beginSearch(chosen, recalled: true)
    }

    func cancelHistory() {
        guard mode == .history, let savedSearch else { return }
        generation &+= 1
        mode = .files
        query = savedSearch.query
        rows = savedSearch.rows
        selectedLocation = savedSearch.selectedLocation
        hasNavigated = savedSearch.hasNavigated
        edited = savedSearch.edited
        recorded = savedSearch.recorded
        fieldSelectionToRestore = savedSearch.fieldSelection
        preserveRestoredSelection = true
        statusMessage = nil
        self.savedSearch = nil
        historySnapshot = []
        historyRows = []
        selectedHistoryIdentity = nil
    }

    func recordAcceptedDestination() {
        guard mode == .files, selectedResult != nil, !recorded else { return }
        history.record(query, in: context)
        recorded = true
    }

    func recordDismissal() {
        guard !dismissed else { return }
        dismissed = true
        if mode == .history {
            if let savedSearch, savedSearch.edited, !savedSearch.recorded {
                history.record(savedSearch.query, in: context)
            }
        } else if edited && !recorded {
            history.record(query, in: context)
        }
        recorded = true
    }

    private func filterHistory() {
        let tokens = QuickNavMatcher.tokens(in: query)
        historyRows = historySnapshot.filter { item in
            let folded = QuickNavMatcher.folded(item)
            return tokens.allSatisfy { folded.contains($0) }
        }
        selectedHistoryIdentity = historyRows.first.map(QuickNavMatcher.folded)
    }
}
