import AppKit
import SwiftUI

/// What Quick Open is searching: the Mac, or a specific remote host (which may be disconnected).
enum QuickNavScope {
    case local
    case remote(host: RemoteHost, provider: (any FileProvider)?, isConnected: Bool, searchRoot: Location?)
}

/// AppKit controller that hosts the QuickNavView as a floating panel.
@MainActor
final class QuickNavController {
    private var panel: FloatingSearchPanel?
    private var onNavigate: ((URL) -> Void)?
    private var onReveal: ((_ folder: URL, _ itemToSelect: URL) -> Void)?
    private var onSelectLocation: ((Location, Bool) -> Void)?
    private var eventMonitor: Any?
    private var session: QuickNavSessionState?

    /// Show the quick navigation panel centered in the window.
    func show(
        in window: NSWindow,
        scope: QuickNavScope = .local,
        searchRoots: [URL],
        contentFolder: String? = nil,
        startContentSearch: ((String) -> Void)? = nil,
        onNavigate: @escaping (URL) -> Void,
        onReveal: @escaping (_ folder: URL, _ itemToSelect: URL) -> Void,
        onSelectLocation: @escaping (Location, Bool) -> Void = { _, _ in }
    ) {
        // Dismiss any existing panel
        dismiss()

        self.onNavigate = onNavigate
        self.onReveal = onReveal
        self.onSelectLocation = onSelectLocation

        let context: QuickNavHistoryStore.Context
        switch scope {
        case .local: context = .local
        case .remote(let host, _, _, _): context = .remote(host.id)
        }
        let history: QuickNavHistoryStore
        if UITestEnvironment.isEnabled {
            guard let controlDirectory = UITestEnvironment.controlDirectory else {
                preconditionFailure("Quick Open UI tests require their isolated control directory")
            }
            history = QuickNavHistoryStore(storageURL: controlDirectory.appendingPathComponent("quick-nav-history.json"))
        } else {
            history = .shared
        }
        let session = QuickNavSessionState(context: context, history: history)
        if case .remote(_, _, false, _) = scope {
            session.contentFolder = nil
        } else {
            session.contentFolder = contentFolder
        }
        session.startContentSearch = { [weak self] query in
            self?.dismiss()
            startContentSearch?(query)
        }
        self.session = session
        let quickNavView = QuickNavView(
            session: session,
            scope: scope,
            searchRoots: searchRoots,
            onSelect: { [weak self] url in
                self?.handleSelection(url)
            },
            onSelectLocation: { [weak self] location, isDirectory in
                self?.handleSelectLocation(location, isDirectory: isDirectory)
            },
            onReveal: { [weak self] folder, itemToSelect in
                self?.handleReveal(folder: folder, itemToSelect: itemToSelect)
            },
            onDismiss: { [weak self] in
                self?.dismiss()
            }
        )

        self.panel = FloatingSearchPanel.present(quickNavView, in: window)

        // Monitor for clicks outside to dismiss
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown]) { [weak self] event in
            guard let self = self, let panel = self.panel else { return event }
            if event.type == .keyDown {
                return self.handleKeyDown(event) ? nil : event
            }
            if event.window != panel {
                self.dismiss()
            }
            return event
        }
    }

    private func handleKeyDown(_ event: NSEvent) -> Bool {
        guard let panel, event.window == panel, let session else { return false }
        let modifiers = event.modifierFlags.intersection([.command, .control, .option, .shift])
        let editor = panel.firstResponder as? NSTextView
        let ownsField = editor?.isFieldEditor == true && editor?.isEditable == true
        guard editor?.hasMarkedText() != true else { return false }
        if modifiers.isEmpty, event.keyCode == 53 {
            if session.mode == .history {
                session.cancelHistory()
            } else {
                dismiss()
            }
            return true
        }
        if ShortcutManager.shared.matches(event: event, action: .findInFiles), session.mode == .files, session.contentFolder != nil {
            session.chooseContent()
            return true
        }
        guard ownsField, let editor else { return false }
        if modifiers.contains(.command), [123, 124, 125, 126].contains(event.keyCode) {
            editor.keyDown(with: event)
            return true
        }
        if modifiers == .control, event.charactersIgnoringModifiers == "r" {
            QuickNavSearchField.recordEditorState(editor, phase: "history-entry")
            session.enterHistory(fieldSelection: editor.selectedRange())
            return true
        }
        if event.charactersIgnoringModifiers == "c" {
            return session.copySelectedPath(modifiers: modifiers, fieldSelection: editor.selectedRange(), isComposing: false) { path in
                NSPasteboard.general.clearContents()
                return NSPasteboard.general.setString(path, forType: .string)
            }
        }
        if modifiers.isEmpty, event.keyCode == 125 || event.keyCode == 126 {
            session.moveSelection(by: event.keyCode == 125 ? 1 : -1)
            return true
        }
        if modifiers == .command, event.keyCode == 36 {
            if session.mode == .history {
                session.useSelectedHistoryQuery()
            } else if session.contentSelected {
                session.chooseContent()
            } else if let result = session.selectedResult {
                session.recordAcceptedDestination()
                if let url = result.localURL {
                    handleReveal(folder: url.deletingLastPathComponent(), itemToSelect: url)
                } else {
                    handleSelectLocation(result.location, isDirectory: false)
                }
            }
            return true
        }
        return false
    }

    /// Dismiss the panel.
    func dismiss() {
        session?.recordDismissal()
        session = nil
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        if let panel = panel, let parent = panel.parent {
            parent.removeChildWindow(panel)
        }
        panel?.close()
        panel = nil
        onNavigate = nil
        onReveal = nil
        onSelectLocation = nil
    }

    private func handleSelection(_ url: URL) {
        let navigate = onNavigate
        dismiss()
        navigate?(url)
    }

    private func handleSelectLocation(_ location: Location, isDirectory: Bool) {
        let selectLocation = onSelectLocation
        dismiss()
        selectLocation?(location, isDirectory)
    }

    private func handleReveal(folder: URL, itemToSelect: URL) {
        let reveal = onReveal
        dismiss()
        reveal?(folder, itemToSelect)
    }
}
