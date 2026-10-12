import SwiftUI

/// SwiftUI view for the Cmd-P quick navigation popover.
struct QuickNavView: View {
    let session: QuickNavSessionState
    var query: String { session.query }
    var results: [QuickNavResult] { session.rows }
    private var selectedIndex: Int { results.firstIndex { $0.location == session.selectedLocation } ?? -1 }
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
    @State var remoteSearchFailed = false
    @State var lastUITestQuickNavCommandID: String?
    @FocusState private var isTextFieldFocused: Bool

    var scope: QuickNavScope = .local
    var searchRoots: [URL] = []
    let onSelect: (URL) -> Void
    var onSelectLocation: ((Location, Bool) -> Void)?
    let onReveal: (_ folder: URL, _ itemToSelect: URL) -> Void
    let onDismiss: () -> Void

    static let panelWidth: CGFloat = 600
    static let cornerRadius: CGFloat = 12
    static let listHeight: CGFloat = 400

    let maxResults = 50
    let emptyQueryLimit = 12
    let spotlightDebounceInterval: UInt64 = 150_000_000
    let remoteSearchCap = 1_000

    var body: some View {
        VStack(spacing: 0) {
            // Search field
            TextField("Quick Open...", text: Binding(get: { session.query }, set: { session.editQuery($0) }))
                .textFieldStyle(.plain)
                .font(Font(ThemeManager.shared.currentTheme.font(size: 20)))
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .focused($isTextFieldFocused)
                .accessibilityIdentifier("quickNavSearchField")
                .onSubmit {
                    if isDisconnectedRemote {
                        reconnect()
                    } else {
                        selectCurrent()
                    }
                }
                .onChange(of: session.generation) { _, _ in
                    performSearch(session.query)
                }

            Divider()

            scopeHeader

            // Results list
            if session.mode == .history {
                historyList
            } else if isDisconnectedRemote {
                reconnectAffordance
            } else if results.isEmpty && remoteSearchInFlight {
                searchingIndicator
            } else if results.isEmpty && remoteSearchFailed {
                centeredMessage("Search unavailable", systemImage: "exclamationmark.triangle")
            } else if results.isEmpty && !query.isEmpty {
                centeredMessage("No matches", systemImage: nil)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(results.indices, id: \.self) { index in
                                let result = results[index]
                                QuickNavResultRow(
                                    result: result,
                                    isSelected: index == selectedIndex,
                                    isFrecent: FrecencyStore.shared.isFrecent(result.location)
                                )
                                .id(index)
                                .onTapGesture {
                                    session.select(result.location)
                                    selectCurrent()
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .frame(height: Self.listHeight)
                    .onChange(of: selectedIndex) { _, newIndex in
                        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                            proxy.scrollTo(newIndex, anchor: .center)
                        } else {
                            withAnimation {
                                proxy.scrollTo(newIndex, anchor: .center)
                            }
                        }
                    }
                }
            }

            // Footer with keyboard hints
            Divider()
            HStack(spacing: 16) {
                Text("↑↓ navigate")
                Text("↵ open")
                Text("⌘↵ reveal")
                Text("⇥ autocomplete")
            }
            .font(Font(ThemeManager.shared.currentTheme.font(size: 12)))
            .foregroundColor(Color(ThemeManager.shared.currentTheme.textSecondary))
            .padding(.vertical, 8)
        }
        .frame(width: Self.panelWidth)
        .background(Color(ThemeManager.shared.currentTheme.floatingPanel))
        .task {
            loadInitialResults()
            if UITestEnvironment.isEnabled {
                lastUITestQuickNavCommandID = UITestEnvironment.currentQuickNavCommand()?.id
                await runUITestQuickNavCommandLoop()
            } else {
                // Delay focus slightly to ensure window is ready
                try? await Task.sleep(nanoseconds: 50_000_000)
                isTextFieldFocused = true
            }
        }
        .onAppear {
            if !UITestEnvironment.isEnabled {
                DispatchQueue.main.async {
                    isTextFieldFocused = true
                }
            }
        }
        .onKeyPress(.upArrow) {
            moveSelection(by: -1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            moveSelection(by: 1)
            return .handled
        }
        .onKeyPress(.escape) {
            if session.mode == .history {
                session.cancelHistory()
            } else {
                onDismiss()
            }
            return .handled
        }
        .onKeyPress(.tab) {
            autocomplete()
            return .handled
        }
        .onKeyPress(.return) {
            if NSEvent.modifierFlags.contains(.command) {
                revealCurrent()
                return .handled
            }
            // Plain Return is handled by onSubmit
            return .ignored
        }
        .onDisappear {
            session.recordDismissal()
            spotlightDebounce?.cancel()
            scopedSearchTask?.cancel()
            remoteSearchTask?.cancel()
            spotlightSearch.cancel()
        }
    }

    private var historyList: some View {
        Group {
            if session.historyRows.isEmpty {
                centeredMessage(session.historyIsEmpty ? "No previous searches" : "No previous searches match “\(query)”", systemImage: nil)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(session.historyRows, id: \.self) { previousQuery in
                            Text(previousQuery)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(session.selectedHistoryQuery == previousQuery
                                    ? Color(ThemeManager.shared.currentTheme.selectionFill) : Color.clear)
                                .onTapGesture {
                                    session.selectHistory(previousQuery)
                                    session.useSelectedHistoryQuery()
                                }
                        }
                    }
                }
                .frame(height: Self.listHeight)
            }
        }
    }

    // MARK: - Scope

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
        if case .remote(_, _, _, let searchRoot) = scope { return searchRoot }
        return nil
    }

    var isDisconnectedRemote: Bool {
        if case .remote(_, _, let isConnected, _) = scope { return !isConnected }
        return false
    }

    private var scopeHeaderText: String {
        if case .remote(let host, _, _, _) = scope {
            return "Searching \(host.displayName) - entire host"
        }
        return "This Mac"
    }

    private var scopeHeader: some View {
        HStack(spacing: 6) {
            if isRemoteScope {
                Image(systemName: "globe")
                    .font(.system(size: 11))
            }
            Text(scopeHeaderText)
                .accessibilityIdentifier("quickNavScopeHeader")
            if remoteSearchInFlight {
                ProgressView()
                    .controlSize(.small)
                    .padding(.leading, 4)
                    .accessibilityIdentifier("quickNavSearchSpinner")
            }
            Spacer()
            if !query.isEmpty, !results.isEmpty {
                Text(results.count == 1 ? "1 match" : "\(results.count) matches")
                    .monospacedDigit()
                    .accessibilityIdentifier("quickNavMatchCount")
            }
        }
        .font(Font(ThemeManager.shared.currentTheme.font(size: 11)))
        .foregroundColor(Color(ThemeManager.shared.currentTheme.textSecondary))
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
    }

    private var searchingIndicator: some View {
        VStack(spacing: 12) {
            ProgressView()
                .controlSize(.large)
            Text("Searching...")
                .foregroundColor(Color(ThemeManager.shared.currentTheme.textSecondary))
        }
        .frame(height: Self.listHeight)
        .frame(maxWidth: .infinity)
        .accessibilityIdentifier("quickNavSearchingIndicator")
    }

    private func centeredMessage(_ text: String, systemImage: String?) -> some View {
        VStack(spacing: 10) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 24, weight: .light))
            }
            Text(text)
        }
        .foregroundColor(Color(ThemeManager.shared.currentTheme.textSecondary))
        .frame(height: Self.listHeight)
        .frame(maxWidth: .infinity)
    }

    private var reconnectAffordance: some View {
        Button {
            reconnect()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "arrow.clockwise")
                Text("Reconnect to \(remoteHost?.displayName ?? "server")")
            }
            .font(Font(ThemeManager.shared.currentTheme.font(size: 14)))
            .foregroundColor(Color(ThemeManager.shared.currentTheme.selectionText))
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color(ThemeManager.shared.currentTheme.selectionFill))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("quickNavReconnectButton")
        .padding(.vertical, 24)
        .frame(height: Self.listHeight)
    }

    private func reconnect() {
        guard let host = remoteHost else { return }
        let hostID = host.id
        Task { try? await RemoteConnectionRegistry.shared.reconnect(hostID: hostID) }
        onDismiss()
    }

    // MARK: - Actions

    private func moveSelection(by delta: Int) {
        session.moveSelection(by: delta)
    }

    func selectCurrent() {
        if session.mode == .history {
            session.useSelectedHistoryQuery()
            return
        }
        guard let result = session.selectedResult else { return }
        session.recordAcceptedDestination()
        if let localURL = result.localURL {
            onSelect(localURL)
        } else {
            onSelectLocation?(result.location, result.isDirectory)
        }
    }

    func revealCurrent() {
        if session.mode == .history {
            session.useSelectedHistoryQuery()
            return
        }
        guard let result = session.selectedResult else { return }
        session.recordAcceptedDestination()
        if let selected = result.localURL {
            // Navigate to containing folder and select the item
            onReveal(selected.deletingLastPathComponent(), selected)
        } else {
            onSelectLocation?(result.location, result.isDirectory)
        }
    }

    private func autocomplete() {
        guard let selected = session.selectedResult else { return }
        session.editQuery(selected.subtitle)
    }
}

// MARK: - Result Row

struct QuickNavResultRow: View {
    let result: QuickNavResult
    let isSelected: Bool
    let isFrecent: Bool
    let icon: NSImage

    private static let rowHeight: CGFloat = 40

    init(result: QuickNavResult, isSelected: Bool, isFrecent: Bool) {
        self.result = result
        self.isSelected = isSelected
        self.isFrecent = isFrecent

        let systemIcon: NSImage
        if result.isRemote {
            systemIcon = NSImage(systemSymbolName: "network", accessibilityDescription: nil) ?? NSImage()
        } else if let localURL = result.localURL {
            let values = try? localURL.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
            let workspaceIcon = NSWorkspace.shared.icon(forFile: localURL.path)
            let isFolder = values?.isDirectory == true && values?.isPackage != true
            systemIcon = isFolder ? FileItem.tintedFolderIcon(workspaceIcon) : workspaceIcon
        } else {
            systemIcon = NSImage()
        }
        systemIcon.size = NSSize(width: 20, height: 20)
        self.icon = systemIcon
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            // File/folder icon
            Image(nsImage: icon)
                .frame(width: 20, height: 20)

            let theme = ThemeManager.shared.currentTheme

            // Two-line display: filename + path
            VStack(alignment: .leading, spacing: 2) {
                // Line 1: Filename with star if frecent
                HStack(spacing: 6) {
                    Text(result.title)
                        .font(Font(theme.font(size: 13)))
                        .foregroundColor(Color(isSelected ? theme.selectionText : theme.textPrimary))
                        .lineLimit(1)
                        .truncationMode(.middle)

                    if isFrecent {
                        Image(systemName: "star.fill")
                            .font(.system(size: 9))
                            .foregroundColor(Color(isSelected ? theme.selectionText : theme.textSecondary))
                    }

                    if let hostLabel = result.hostLabel {
                        Text(hostLabel)
                            .font(Font(theme.uiFont(size: 10, weight: .medium)))
                            .foregroundColor(Color(theme.textSecondary))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(theme.raised))
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(theme.hairline), lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                }

                // Line 2: Full path (secondary, smaller)
                Text(result.subtitle)
                    .font(Font(theme.font(size: 11)))
                    .foregroundColor(Color(isSelected ? theme.selectionText : theme.textSecondary))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            // Enter symbol for selected row
            if isSelected {
                Text("↵")
                    .font(Font(theme.font(size: 12)))
                    .foregroundColor(Color(theme.selectionText))
            }
        }
        .padding(.horizontal, 10)
        .frame(height: Self.rowHeight)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isSelected ? Color(ThemeManager.shared.currentTheme.selectionFill) : Color.clear)
        )
        .padding(.horizontal, 8)
        .contentShape(Rectangle())
        .accessibilityIdentifier("quickNavResultRow")
    }

    static var height: CGFloat { rowHeight }
}

#if canImport(PreviewsMacros)
    #Preview {
        QuickNavView(
            session: QuickNavSessionState(context: .local, history: .shared),
            onSelect: { url in print("Selected: \(url)") },
            onReveal: { folder, item in print("Reveal: \(item) in \(folder)") },
            onDismiss: { print("Dismissed") }
        )
    }
#endif
