import SwiftUI

struct ContentSearchView: View {
    @Bindable var session: ContentSearchSession
    let activate: (Location) -> Void
    let select: (Location) -> Void
    let reconnect: () -> Void
    @FocusState private var focused: Bool
    private var theme: Theme { ThemeManager.shared.currentTheme }
    private var secondary: Color { Color(theme.textSecondary) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "doc.text.magnifyingglass").font(.system(size: 21)).foregroundStyle(secondary)
                TextField("Search inside files in \(session.root.lastPathComponent)...", text: $session.phrase)
                    .font(Font(theme.uiFont(size: 20))).textFieldStyle(.plain).focused($focused)
                    .accessibilityIdentifier("contentSearchField")
                if !session.phrase.isEmpty {
                    Button { session.phrase = ""; focused = true } label: {
                        Image(systemName: "xmark").frame(width: 24, height: 24)
                    }.buttonStyle(.plain).accessibilityLabel("Clear search")
                }
            }.padding(16)
            Divider()
            VStack(spacing: 0) {
                HStack {
                    Text((session.rows.isEmpty ? "In " : "Matches in ") + session.root.lastPathComponent)
                        .lineLimit(1).truncationMode(.middle)
                        .accessibilityIdentifier("contentSearchHeading")
                    if let host = session.host {
                        Text(host.displayName).font(Font(theme.uiFont(size: 10)))
                            .padding(.horizontal, 5).padding(.vertical, 1)
                            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(lineWidth: 1))
                            .accessibilityIdentifier("contentSearchHost")
                    }
                    Spacer()
                }
                .font(Font(theme.uiFont(size: 11, weight: .semibold))).foregroundStyle(secondary)
                .padding(.horizontal, 17).padding(.top, 10).padding(.bottom, 6)
                results
            }.frame(height: 444)
            Divider()
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(session.status).accessibilityIdentifier("contentSearchStatus")
                    Spacer()
                    if session.disconnected && !session.rows.isEmpty { Button("Reconnect", action: reconnect) }
                }.frame(minHeight: 18)
                if let summary = session.skipSummary { Text(summary).frame(minHeight: 18) }
            }
            .font(Font(theme.uiFont(size: 12))).foregroundStyle(secondary)
            .padding(.horizontal, 16).padding(.vertical, 8)
            Divider()
            HStack(spacing: 12) {
                Text(session.resultsActive ? "↑↓ navigate" : "↓ select")
                if session.previewing {
                    Text("⌘G next match")
                    Text("Esc close preview")
                } else {
                    Text(session.resultsActive ? "Space Preview" : "⌘Y Preview")
                    Text("Esc close")
                }
                Text("⌘↵ show in folder")
                Spacer()
                if let action = session.action { Text("↵ " + action.rawValue).foregroundStyle(Color(theme.textPrimary)) }
            }
            .font(Font(theme.uiFont(size: 11))).foregroundStyle(secondary)
            .padding(.horizontal, 16).padding(.vertical, 11)
        }
        .frame(width: 600).background(Color(theme.floatingPanel))
        .onAppear { focused = true }
        .onReceive(NotificationCenter.default.publisher(for: .sshConnectionStateDidChange)) { notification in
            if let change = notification.object as? SSHConnectionStateChange, change.hostID == session.host?.id {
                session.setConnected(change.newState == .connected)
            }
        }
    }

    @ViewBuilder private var results: some View {
        if session.rows.isEmpty {
            if session.disconnected, let host = session.host {
                Button("Reconnect to " + host.displayName, action: reconnect)
                    .buttonStyle(.borderedProminent).frame(maxHeight: .infinity)
            } else {
                Text(emptyText).multilineTextAlignment(.center).foregroundStyle(secondary)
                    .frame(maxWidth: 350, maxHeight: .infinity)
            }
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(session.rows) { row in
                            ContentSearchResultRow(row: row, root: session.root, selected: row.id == session.selected?.id, active: session.resultsActive)
                                .onTapGesture(count: 2) { activate(row.id) }
                                .onTapGesture { focused = true; select(row.id) }
                                .accessibilityAction { activate(row.id) }
                        }
                    }.padding(.horizontal, 8)
                }
                .onChange(of: session.selected?.id, initial: true) { _, id in
                    if let id { proxy.scrollTo(id) }
                }
            }
        }
    }

    private var emptyText: String {
        if let error = session.error { return error }
        if session.running { return "Searching..." }
        if session.lastQuery != nil { return "No matching files in \(session.root.lastPathComponent)" }
        return "Type at least two characters to search this folder and its subfolders."
    }
}
