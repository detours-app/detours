import SwiftUI

struct QuickNavView: View {
    let session: QuickNavSessionState
    var query: String { session.query }
    var results: [QuickNavResult] { session.rows }
    @State var frecencyResults: [QuickNavResult] = []
    @State var scopedResults: [URL] = []
    @State var spotlightResults: [URL] = []
    @State var resumedRows: [QuickNavResult] = []
    @State var spotlightSearch = SpotlightSearch()
    @State var spotlightDebounce: Task<Void, Never>?
    @State var scopedSearchTask: Task<Void, Never>?
    @State var remoteSearchTask: Task<Void, Never>?
    @State var remoteLiveResults: [QuickNavResult] = []
    @State var remoteSearchInFlight = false
    @State var scopedSearchInFlight = false
    @State var spotlightInFlight = false
    @State var lastUITestQuickNavCommandID: String?
    @FocusState private var isTextFieldFocused: Bool

    var scope: QuickNavScope = .local
    var searchRoots: [URL] = []
    let onSelect: (URL) -> Void
    var onSelectLocation: ((Location, Bool) -> Void)?
    let onReveal: (_ folder: URL, _ itemToSelect: URL) -> Void
    let onDismiss: () -> Void
    var onRestoreFieldSelection: () -> Void = {}

    static let panelWidth: CGFloat = 600
    static let cornerRadius: CGFloat = 12
    static let listHeight: CGFloat = 354
    let maxResults = 50
    let emptyQueryLimit = 12
    let spotlightDebounceInterval: UInt64 = 150_000_000
    let remoteSearchCap = 1_000
    private var theme: Theme { ThemeManager.shared.currentTheme }
    private var isSearching: Bool { remoteSearchInFlight || scopedSearchInFlight || spotlightInFlight }

    var body: some View {
        VStack(spacing: 0) {
            searchField
            Divider()
            VStack(spacing: 0) {
                if !results.isEmpty || session.mode == .history {
                    Text(listHeading)
                        .font(Font(theme.uiFont(size: 11, weight: .semibold)))
                        .foregroundStyle(Color(theme.textSecondary))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 17)
                        .padding(.top, 10)
                        .padding(.bottom, 6)
                        .accessibilityIdentifier("quickNavListHeading")
                }
                if session.mode == .history {
                    historyList
                } else if isDisconnectedRemote {
                    reconnectAffordance
                } else if results.isEmpty {
                    emptyMessage
                } else {
                    fileList
                }
            }
            .frame(height: Self.listHeight)
            Divider()
            statusLine
            Divider()
            footer
        }
        .frame(width: Self.panelWidth)
        .background(Color(theme.floatingPanel))
        .onAppear {
            DispatchQueue.main.async { isTextFieldFocused = true }
        }
        .task {
            loadInitialResults()
            if UITestEnvironment.isEnabled {
                lastUITestQuickNavCommandID = UITestEnvironment.currentQuickNavCommand()?.id
                await runUITestQuickNavCommandLoop()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSMetadataQueryDidFinishGathering)) { _ in
            spotlightInFlight = false
        }
        .onDisappear {
            session.recordDismissal()
            spotlightDebounce?.cancel()
            scopedSearchTask?.cancel()
            remoteSearchTask?.cancel()
            spotlightSearch.cancel()
        }
    }

    private var searchField: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 21, weight: .regular))
                .foregroundStyle(Color(theme.textSecondary))
            TextField(session.mode == .history ? "Search previous queries..." : "Search files and folders...",
                text: Binding(get: { session.query }, set: { session.editQuery($0) }))
                .textFieldStyle(.plain)
                .font(Font(theme.uiFont(size: 20)))
                .focused($isTextFieldFocused)
                .accessibilityIdentifier("quickNavSearchField")
                .onSubmit {
                    if isDisconnectedRemote && session.mode == .files { reconnect() } else { selectCurrent() }
                }
                .onChange(of: session.generation) { _, _ in
                    performSearch(session.query)
                    onRestoreFieldSelection()
                }
            if !query.isEmpty {
                Button {
                    session.editQuery("")
                    isTextFieldFocused = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13))
                        .foregroundStyle(Color(theme.textSecondary))
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
                .accessibilityIdentifier("quickNavClearSearch")
            }
        }
        .padding(16)
    }

    private var listHeading: String {
        if session.mode == .history { return "Search history" }
        if query.isEmpty { return "Frequently visited" }
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let isPath = ["/", "~", "./", "../"].contains { text.hasPrefix($0) }
            || text.range(of: "^[A-Za-z]:[/\\\\]", options: .regularExpression) != nil
        return isPath ? "Path matches" : "Matches"
    }

    private var fileList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(results) { result in
                        QuickNavResultRow(result: result, query: query, isSelected: result.location == session.selectedLocation)
                            .id(result.location)
                            .onTapGesture {
                                session.select(result.location)
                                selectCurrent()
                            }
                    }
                }
                .padding(.bottom, 4)
            }
            .onChange(of: session.selectedLocation) { _, location in
                if let location { proxy.scrollTo(location, anchor: .center) }
            }
        }
    }

    private var historyList: some View {
        Group {
            if session.historyRows.isEmpty {
                centeredMessage(session.historyIsEmpty ? "No previous searches" : "No previous searches match “\(query)”")
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(session.historyRows, id: \.self) { previousQuery in
                                let selected = session.selectedHistoryQuery == previousQuery
                                HStack(spacing: 12) {
                                    Image(systemName: "clock.arrow.circlepath")
                                        .font(.system(size: 20))
                                    Text(previousQuery).font(Font(theme.uiFont(size: 15)))
                                        .lineLimit(1)
                                    Spacer()
                                    if selected { Text("↵") }
                                }
                                .foregroundStyle(Color(selected ? theme.selectionText : theme.textPrimary))
                                .padding(.horizontal, 12)
                                .frame(height: 44)
                                .background(selected ? Color(theme.selectionFill) : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 7))
                                .padding(.horizontal, 8)
                                .contentShape(Rectangle())
                                .id(previousQuery)
                                .accessibilityIdentifier("quickNavHistoryRow")
                                .onTapGesture {
                                    session.selectHistory(previousQuery)
                                    session.useSelectedHistoryQuery()
                                    isTextFieldFocused = true
                                }
                            }
                        }
                    }
                    .onChange(of: session.selectedHistoryQuery) { _, query in
                        if let query { proxy.scrollTo(query, anchor: .center) }
                    }
                }
            }
        }
    }

    private var emptyMessage: some View {
        centeredMessage(query.isEmpty ? "Type a file or folder name, or enter a path."
            : isSearching ? "Searching..." : "No matches")
    }

    private func centeredMessage(_ text: String) -> some View {
        Text(text)
            .font(Font(theme.uiFont(size: 14)))
            .foregroundStyle(Color(theme.textSecondary))
            .multilineTextAlignment(.center)
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var statusLine: some View {
        HStack(spacing: 6) {
            if isSearching && session.mode == .files {
                ProgressView().controlSize(.mini).accessibilityIdentifier("quickNavSearchSpinner")
            }
            Text(statusText).accessibilityIdentifier("quickNavMatchCount")
            Spacer()
        }
        .font(Font(theme.uiFont(size: 12)))
        .foregroundStyle(Color(theme.textSecondary))
        .padding(.horizontal, 16)
        .frame(height: 31)
    }

    private var statusText: String {
        if let message = session.statusMessage { return message }
        if session.mode == .history { return "\(session.historyRows.count) previous searches" }
        if query.isEmpty { return "\(results.count) frequently visited folders" }
        if isSearching { return "\(results.count) matches so far · Searching…" }
        return "\(results.count) matches"
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Text("↑↓ navigate")
            if session.mode == .history {
                Text("Esc cancel")
                Spacer()
                Text("↵ Use search").foregroundStyle(Color(theme.textPrimary))
            } else {
                Text("⌘C copy path")
                Text("⌃R search history")
                Text("⌘↵ reveal")
                Text("Esc close")
                Spacer(minLength: 0)
                Text("↵ \(returnAction)").foregroundStyle(Color(theme.textPrimary))
            }
        }
        .font(Font(theme.uiFont(size: 11)))
        .foregroundStyle(Color(theme.textSecondary))
        .padding(.horizontal, 16)
        .frame(height: 37)
        .accessibilityIdentifier("quickNavFooter")
    }

    private var returnAction: String {
        guard let result = session.selectedResult else { return "No selection" }
        if result.isDirectory { return "Enter folder" }
        return result.isRemote ? "Show in pane" : "Open file"
    }

    var isRemoteScope: Bool {
        if case .remote = scope { return true }
        return false
    }
    var remoteHost: RemoteHost? {
        if case .remote(let host, _, _, _) = scope { return host }
        return nil
    }
    var remoteProvider: (any FileProvider)? {
        if case .remote(_, let provider, _, _) = scope { return provider }
        return nil
    }
    var remoteSearchRoot: Location? {
        if case .remote(_, _, _, let root) = scope { return root }
        return nil
    }
    var isDisconnectedRemote: Bool {
        if case .remote(_, _, let connected, _) = scope { return !connected }
        return false
    }

    private var reconnectAffordance: some View {
        Button("Reconnect to \(remoteHost?.displayName ?? "server")", action: reconnect)
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("quickNavReconnectButton")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func reconnect() {
        guard let host = remoteHost else { return }
        Task { try? await RemoteConnectionRegistry.shared.reconnect(hostID: host.id) }
        onDismiss()
    }

    func selectCurrent() {
        if session.mode == .history {
            session.useSelectedHistoryQuery()
            return
        }
        guard let result = session.selectedResult else { return }
        session.recordAcceptedDestination()
        if let url = result.localURL { onSelect(url) } else { onSelectLocation?(result.location, result.isDirectory) }
    }

    func revealCurrent() {
        if session.mode == .history {
            session.useSelectedHistoryQuery()
            return
        }
        guard let result = session.selectedResult else { return }
        session.recordAcceptedDestination()
        if let url = result.localURL {
            onReveal(url.deletingLastPathComponent(), url)
        } else {
            onSelectLocation?(result.location, false)
        }
    }
}
