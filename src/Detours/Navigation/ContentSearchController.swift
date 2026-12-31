import AppKit

@MainActor
final class ContentSearchController: NSObject, NSWindowDelegate {
    private var panel: FloatingSearchPanel?
    private var session: ContentSearchSession?
    private var previewSource: URL?
    private var preview: DetoursPreviewWindowController?
    private var loading: Task<Void, Never>?
    private var originalFrame: NSRect?
    private var monitor: Any?
    private var reveal: ((Location, any FileProvider) -> Void)?

    struct Scope {
        let root: Location
        let host: RemoteHost?
        let provider: (any FileProvider)?
        let hidden: Bool
    }

    func show(in window: NSWindow, scope: Scope, phrase: String? = nil, reveal: @escaping (Location, any FileProvider) -> Void) {
        let (root, host, provider, hidden) = (scope.root, scope.host, scope.provider, scope.hidden)
        if session?.root != root {
            dismiss()
            session = ContentSearchSession(root: root, host: host, provider: provider, hidden: hidden)
        }
        guard let session else { return }
        self.reveal = reveal
        session.onEdit = { [weak self] in self?.closePreview() }
        session.host = host
        session.provider = provider
        session.restore(hidden: hidden, connected: host.map { RemoteConnectionStateStore.shared.state(for: $0.id) == .connected } ?? true)
        if let phrase {
            session.reset()
            session.phrase = phrase
            session.search()
        }
        if let panel {
            panel.makeKeyAndOrderFront(nil)
            return
        }
        let view = ContentSearchView(session: session, activate: { [weak self] location in
            self?.activate(location)
        }, select: { [weak self] location in
            session.select(location)
            if self?.preview != nil { self?.showPreview() }
        }, reconnect: { [weak self] in self?.reconnect() })
        let panel = FloatingSearchPanel.present(view, in: window)
        self.panel = panel
        panel.delegate = self
        NotificationCenter.default.addObserver(self, selector: #selector(parentClosed), name: NSWindow.willCloseNotification, object: window)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event) == true ? nil : event
        }
    }

    @objc private func parentClosed(_ notification: Notification) { dismiss() }

    func windowWillClose(_ notification: Notification) {
        closePreview()
        session?.stop()
        if let monitor { NSEvent.removeMonitor(monitor) }
        NotificationCenter.default.removeObserver(self, name: NSWindow.willCloseNotification, object: nil)
        monitor = nil
        panel = nil
        reveal = nil
    }

    private func dismiss() {
        if let panel { panel.parent?.removeChildWindow(panel) }
        panel?.close()
    }

    private func reconnect() {
        guard let session, let host = session.host else { return }
        let main = panel?.parent?.windowController as? MainWindowController
        Task {
            do {
                if session.provider == nil {
                    let resources = try await RemoteConnectionRegistry.shared.resources(for: host)
                    session.provider = resources.provider
                    main?.splitViewController.leftPane.resumePendingRemoteTabs(for: host, provider: resources.provider)
                    main?.splitViewController.rightPane.resumePendingRemoteTabs(for: host, provider: resources.provider)
                } else {
                    try await RemoteConnectionRegistry.shared.reconnect(hostID: host.id)
                }
                session.setConnected(RemoteConnectionStateStore.shared.state(for: host.id) == .connected)
            } catch {
                FileProblem.log(String(reflecting: error))
                session.message = RemoteHostSession.reason(for: error).displayMessage(for: host.displayName)
            }
        }
    }

    private func activate(_ location: Location, revealOnly: Bool = false) {
        guard session?.disconnected == false, let provider = session?.provider else { reconnect(); return }
        session?.select(location)
        let show = reveal
        dismiss()
        if revealOnly { show?(location, provider); return }
        switch location {
        case .local(let url):
            if !FileOpenHelper.open(url) {
                FileOperationQueue.shared.presentError(FileItemOpeningError.failedToOpen(url.lastPathComponent))
            }
        case .remote(let id, _):
            if !FileListViewController.openRemoteInNativeEditorIfAvailable(location, hostID: id, applicationURL: nil) {
                RemoteOpenWithCoordinator.shared.open(location: location, provider: provider, hostID: id)
            }
        }
    }

    private func handle(_ event: NSEvent) -> Bool {
        guard let panel, panel.isKeyWindow, event.window == panel, let session else { return false }
        let editor = panel.firstResponder as? NSTextView
        guard editor?.hasMarkedText() != true else { return false }
        let modifiers = event.modifierFlags.intersection([.command, .control, .option, .shift])
        switch (modifiers, event.keyCode) {
        case ([], 53):
            if preview != nil { closePreview() } else { dismiss() }
        case ([], 125), ([], 126):
            if preview != nil {
                session.move(event.keyCode == 125 ? 1 : -1)
                showPreview()
            } else {
                session.arrow(event.keyCode == 125 ? 1 : -1)
            }
        case (.option, 35) where preview != nil: previewWindowDidRequestSystemPreview()
        case (.option, 13) where preview != nil: previewWindowDidRequestWrapToggle()
        case (.command, _) where event.charactersIgnoringModifiers?.lowercased() == "y":
            if preview != nil { closePreview() } else { showPreview() }
        case ([], 49) where session.resultsActive || preview != nil:
            if preview != nil { closePreview() } else { showPreview() }
        case (.command, 3) where preview != nil:
            preview?.find.show()
        case (.command, 5), ([.command, .shift], 5):
            guard let preview else { return false }
            preview.find.advance(modifiers.contains(.shift) ? -1 : 1)
        case ([.command, .shift], 3) where preview != nil:
            searchFromPreview()
        case ([], 36), ([], 76):
            switch session.action {
            case .search: session.search()
            case .open:
                if let row = session.selected { activate(row.id) }
            case .reconnect: reconnect()
            case nil: break
            }
        case (.command, 36), (.command, 76):
            if let row = session.selected { activate(row.id, revealOnly: true) }
        case (.command, _) where event.charactersIgnoringModifiers == "r":
            closePreview()
            if let query = session.lastQuery { session.phrase = query; session.search() }
        case (.command, _) where event.charactersIgnoringModifiers == "c":
            guard (editor?.selectedRange().length ?? 0) == 0, let row = session.selected else { return false }
            NSPasteboard.general.clearContents()
            session.message = NSPasteboard.general.setString(row.id.path, forType: .string) ? "Path copied" : "Couldn’t copy the path to “\(row.id.lastPathComponent)”. Select it and try again."
        default:
            if modifiers.isSubset(of: [.shift, .option]), event.keyCode == 51 || event.characters?.first?.isLetter == true {
                closePreview()
                session.resultsActive = false
            }
            return false
        }
        return true
    }
}

extension ContentSearchController: DetoursPreviewWindowDelegate {
    private func showPreview() {
        guard let panel, let session, let row = session.selected else { return }
        guard !session.disconnected, let provider = session.provider else { reconnect(); return }
        loading?.cancel()
        let theme = ThemeManager.shared.currentTheme
        let viewer = preview ?? DetoursPreviewWindowController(theme: theme, frameAutosaveName: "")
        if preview == nil {
            originalFrame = panel.frame
            viewer.previewDelegate = self
            preview = viewer
            panel.resultPreview = viewer
            if let screen = panel.screen?.visibleFrame, let window = viewer.window {
                let width = min(900, screen.width - panel.frame.width - 36)
                if width >= 340 {
                    let left = screen.midX - (panel.frame.width + 12 + width) / 2
                    panel.setFrameOrigin(NSPoint(x: left, y: panel.frame.minY))
                    let height = min(screen.height - 24, max(700, panel.frame.height))
                    window.setFrame(NSRect(x: panel.frame.maxX + 12, y: screen.midY - height / 2,
                                           width: width, height: height), display: false)
                } else {
                    window.center()
                }
            }
            viewer.find.resultPhrase = session.lastQuery
            viewer.find.show(session.lastQuery, focus: false)
        }
        session.previewing = true
        session.resultsActive = true
        previewSource = nil
        viewer.find.excerpt = row.match.snippet
        let name = row.id.lastPathComponent
        viewer.prepare(title: name, theme: theme)
        panel.makeKeyAndOrderFront(nil)
        loading = Task { [weak self] in
            do {
                let source: URL
                switch row.id {
                case .local(let url):
                    if let error = FileOpenHelper.localReadError(url) { throw error }
                    source = url
                case .remote(let id, let path):
                    let entry = try await provider.stat(row.id)
                    guard let size = entry.fileSize, size <= RemoteFileCache.quickLookMaximumBytes else {
                        throw FileProblem("“\(name)” exceeds the 100 MB preview limit. Copy it to your Mac to open it.")
                    }
                    try Task.checkCancellation()
                    source = try RemoteFileCache.makeSessionFile(hostID: id, remotePath: path)
                    try await provider.download(row.id, to: source)
                }
                try Task.checkCancellation()
                let url = try await DetoursPreviewGenerator.shared.previewURL(for: .init(
                    sourceURL: source, displayName: name, theme: theme, fontSize: ThemeManager.shared.fontSize,
                    context: session.host == nil ? .local : .remote, wrapLines: SettingsManager.shared.previewWrapLines
                ))
                try Task.checkCancellation()
                self?.previewSource = source
                if FileListViewController.usesDetoursPreview(previewURL: url, sourceURL: source) {
                    viewer.update(previewURL: url, title: name, theme: theme)
                } else {
                    viewer.showExcerpt(row.match.snippet)
                }
            } catch {
                guard !Task.isCancelled else { return }
                viewer.showFailure(FileProblem.message(error, action: "preview", name: name))
            }
        }
    }

    private func closePreview() {
        loading?.cancel()
        loading = nil
        preview?.close(notifyingDelegate: false)
        previewSource = nil
        preview = nil
        panel?.resultPreview = nil
        session?.previewing = false
        if let originalFrame {
            panel?.setFrame(originalFrame, display: true)
            panel?.makeKeyAndOrderFront(nil)
            self.originalFrame = nil
        }
    }

    func searchFromPreview() {
        guard let session, let phrase = preview?.find.phrase else { return }
        closePreview()
        session.phrase = phrase
        session.search()
    }

    func previewWindowDidRequestClose() { closePreview() }
    func previewWindowDidRequestMoveSelection(down: Bool) {
        session?.move(down ? 1 : -1)
        showPreview()
    }
    func previewWindowDidRequestWrapToggle() {
        SettingsManager.shared.previewWrapLines.toggle()
        showPreview()
    }
    func previewWindowDidRequestSystemPreview() {
        guard let source = previewSource, let main = panel?.parent?.windowController as? MainWindowController else { return }
        closePreview()
        main.splitViewController.activePane.selectedTab?.fileListViewController.openInSystemPreview(source)
    }

    func openPreviewResult(revealOnly: Bool) {
        if let location = session?.selected?.id { activate(location, revealOnly: revealOnly) }
    }
}
