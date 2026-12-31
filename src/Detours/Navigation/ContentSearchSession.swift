import AppKit
import DetoursProcess
import Observation

@MainActor
@Observable
final class ContentSearchSession {
    enum Action: String {
        case search = "Search"
        case open = "Open file"
        case reconnect = "Reconnect"
    }

    struct Row: Identifiable {
        let id: Location
        let match: ContentMatch
        var position: String {
            [match.position, match.count == 1 ? "1 match" : "\(match.count) matches"]
                .filter { !$0.isEmpty }.joined(separator: " · ")
        }
        var label: String { "\(id.lastPathComponent), \(id.parent.path), \(match.snippet), \(position)" }
    }

    let root: Location
    var host: RemoteHost?
    var provider: (any FileProvider)?
    var phrase = "" {
        didSet {
            guard oldValue != phrase else { return }
            onEdit?()
            stop(keepRows: query.count >= 2)
            resultsActive = false
            message = nil
            if query.count < 2 { reset(); return }
            task = Task { [weak self] in
                do { try await Task.sleep(for: .milliseconds(160)) } catch { return }
                self?.search()
            }
        }
    }
    @ObservationIgnored var onEdit: (() -> Void)?
    var resultsActive = false
    var previewing = false
    private var awaitingBatch = false
    @ObservationIgnored var stream: (any FileProvider, FolderSearchRequest) -> FolderSearchStream = {
        $0.searchContents($1)
    }
    private(set) var lastQuery: String?
    private(set) var rows: [Row] = []
    private(set) var selection = 0
    private(set) var running = false
    private(set) var disconnected = false
    private(set) var error: String?
    private var hidden: Bool
    private var stopped = false
    private var searched = 0
    private var limited = false
    private var skips: [ContentSkip: Int] = [:]
    var message: String?
    @ObservationIgnored private var task: Task<Void, Never>?

    init(root: Location, host: RemoteHost?, provider: (any FileProvider)?, hidden: Bool) {
        self.root = root
        self.host = host
        self.provider = provider
        self.hidden = hidden
    }

    static func enabled(root: Location, shared: Bool, windows: Bool) -> Bool {
        !shared && !(windows && root.path == "/")
    }

    var selected: Row? { rows.indices.contains(selection) ? rows[selection] : nil }
    var query: String { phrase.trimmingCharacters(in: .whitespacesAndNewlines) }
    var action: Action? {
        if disconnected { return .reconnect }
        guard !query.isEmpty else { return nil }
        if query != lastQuery { return .search }
        if awaitingBatch { return nil }
        if selected != nil { return .open }
        return running ? nil : .search
    }

    func restore(hidden: Bool, connected: Bool) {
        message = nil
        if hidden != self.hidden {
            reset()
            self.hidden = hidden
        }
        setConnected(connected)
    }

    func setConnected(_ connected: Bool) {
        disconnected = !connected || provider == nil
        if disconnected { stop() }
        guard connected, provider == nil, let host else { return }
        Task {
            do {
                let resources = try await RemoteConnectionRegistry.shared.resources(for: host)
                provider = resources.provider
                disconnected = RemoteConnectionStateStore.shared.state(for: host.id) != .connected
            } catch {
                FileProblem.log(String(reflecting: error))
                message = RemoteHostSession.reason(for: error).displayMessage(for: host.displayName)
            }
        }
    }

    func stop(keepRows: Bool = false) {
        task?.cancel()
        task = nil
        if running { stopped = true }
        if awaitingBatch {
            if keepRows { awaitingBatch = false } else { replaceOldRows() }
            lastQuery = nil
        }
        running = false
    }

    func reset() {
        stop()
        resultsActive = false
        awaitingBatch = false
        lastQuery = nil
        rows = []
        selection = 0
        stopped = false
        limited = false
        searched = 0
        skips = [:]
        message = nil
        error = nil
    }

    func search() {
        guard !query.isEmpty, !disconnected, let provider else { return }
        stop(keepRows: true)
        awaitingBatch = true
        running = true
        lastQuery = query
        error = nil
        stopped = false
        let stream = self.stream
        let request = FolderSearchRequest(root: root, query: query, includeHidden: hidden)
        task = Task { [weak self, provider] in
            do {
                try Task.checkCancellation()
                for try await batch in stream(provider, request) {
                    try Task.checkCancellation()
                    if !batch.isEmpty { self?.receive(batch) }
                }
            } catch {
                guard !Task.isCancelled else { return }
                FileProblem.log(String(reflecting: error))
                self?.error = "Couldn’t finish searching “\(request.root.lastPathComponent)”. Press Command-R to try again."
            }
            guard !Task.isCancelled, let self else { return }
            finish()
            announce(status)
        }
    }

    func begin() {
        reset()
        lastQuery = query
        running = true
    }

    private func replaceOldRows() {
        guard awaitingBatch else { return }
        rows = []
        selection = 0
        resultsActive = false
        limited = false
        searched = 0
        skips = [:]
        awaitingBatch = false
    }

    func finish() {
        replaceOldRows()
        running = false
        task = nil
    }

    func receive(_ batch: [FolderSearchEvent]) {
        replaceOldRows()
        for item in batch {
            searched = item.event.searched
            limited = limited || item.event.limited
            if let reason = item.event.reason { skips[reason, default: 0] += 1 }
            if let match = item.event.match, let location = item.location {
                rows.append(Row(id: location, match: match))
            }
        }
    }

    func select(_ location: Location) {
        guard let index = rows.firstIndex(where: { $0.id == location }) else { return }
        resultsActive = true
        selection = index
        message = nil
    }

    func arrow(_ offset: Int) {
        guard !rows.isEmpty else { return }
        if !resultsActive {
            if offset > 0 { resultsActive = true }
        } else if selection == 0 && offset < 0 {
            resultsActive = false
        } else {
            move(offset)
        }
    }

    func move(_ offset: Int) {
        guard !rows.isEmpty else { return }
        selection = max(0, min(selection + offset, rows.count - 1))
        message = nil
        if let selected { announce(selected.label) }
    }

    private func announce(_ text: String) {
        guard let window = NSApp?.keyWindow else { return }
        NSAccessibility.post(element: window, notification: .announcementRequested, userInfo: [
            .announcement: text, .priority: NSAccessibilityPriorityLevel.medium.rawValue
        ])
    }

    var status: String {
        if let message { return message }
        if disconnected {
            guard lastQuery != nil else { return "Not connected" }
            return stopped || error != nil ? "Connection lost. Reconnect to finish searching." : "Connection lost. Reconnect to search again."
        }
        if let error { return error }
        if awaitingBatch && running { return "Searching..." }
        if stopped { return "Search stopped early. Press Command-R to search again." }
        if lastQuery == nil { return "Includes PDFs, Word, Excel and PowerPoint" }
        let count = rows.count == 1 ? "1 matching file" : "\(rows.count.formatted()) matching files"
        let prefix = limited ? "Showing the first 1,000 matching files. Narrow your search." : count + (running ? " so far" : "")
        return "\(prefix) · \(searched.formatted()) searched"
    }

    var skipSummary: String? {
        guard !skips.isEmpty else { return nil }
        let reasons: [(ContentSkip, String)] = [
            (.passwordProtected, "password-protected"), (.noText, "without text"),
            (.notDownloaded, host?.kind == .windows ? "not downloaded" : "not downloaded from iCloud"),
            (.tooLarge, "too large"), (.unreadable, "unreadable"),
            (.pdfReaderUnavailable, "PDF reader could not start")
        ]
        let parts = reasons.compactMap { reason, label in
            skips[reason].map { skips.count == 1 ? label : "\($0) \(label)" }
        }
        let count = skips.values.reduce(0, +)
        return "Skipped \(count) \(count == 1 ? "file" : "files") (\(parts.joined(separator: ", ")))"
    }
}
