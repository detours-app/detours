import AppKit
import SwiftUI

/// What Quick Open is searching: the Mac, or a specific remote host (which may be disconnected).
enum QuickNavScope {
    case local
    case remote(host: RemoteHost, provider: any FileProvider, isConnected: Bool, searchRoot: Location?)
}

/// Borderless floating panel that can receive keyboard input.
private class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// AppKit controller that hosts the QuickNavView as a floating panel.
@MainActor
final class QuickNavController {
    private var panel: FloatingPanel?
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

        let hostingController = NSHostingController(rootView: quickNavView)

        // Every result state has a fixed list height, so the fitting height is stable.
        let panelWidth = QuickNavView.panelWidth
        let panelHeight = ceil(hostingController.view.fittingSize.height)

        // Create borderless floating panel
        let panel = FloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: panelWidth, height: panelHeight),
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hasShadow = true
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.contentViewController = hostingController

        // Opaque rounded panel with a hairline edge; the window server adds the soft shadow.
        if let contentView = panel.contentView {
            let theme = ThemeManager.shared.currentTheme
            contentView.wantsLayer = true
            contentView.layer?.backgroundColor = theme.floatingPanel.cgColor
            contentView.layer?.cornerRadius = QuickNavView.cornerRadius
            contentView.layer?.cornerCurve = .continuous
            contentView.layer?.borderWidth = 1
            contentView.layer?.borderColor = theme.hairline.cgColor
            contentView.layer?.masksToBounds = true
        }

        // Position: centered horizontally, upper third vertically
        let windowFrame = window.frame
        let panelX = windowFrame.midX - panelWidth / 2
        let panelY = windowFrame.minY + windowFrame.height * 0.6 - panelHeight / 2
        panel.setFrameOrigin(NSPoint(x: panelX, y: panelY))

        self.panel = panel

        // Show as child window
        window.addChildWindow(panel, ordered: .above)
        panel.makeKeyAndOrderFront(nil)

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
        if UITestEnvironment.isEnabled, let directory = UITestEnvironment.controlDirectory,
           [125, 126].contains(event.keyCode) {
            let editor = panel?.firstResponder as? NSTextView
            do {
                let data = try JSONSerialization.data(withJSONObject: [
                    "key": Int(event.keyCode), "flags": event.modifierFlags.rawValue,
                    "eventWindow": event.windowNumber, "panelWindow": panel?.windowNumber ?? -1,
                    "responder": String(describing: panel?.firstResponder),
                    "fieldEditor": editor?.isFieldEditor == true, "editable": editor?.isEditable == true,
                    "marked": editor?.hasMarkedText() == true
                ], options: [.sortedKeys])
                try data.write(to: directory.appendingPathComponent(".detours-quick-nav-key.json"), options: .atomic)
            } catch {
                preconditionFailure("Could not record Quick Open arrow event: \(error)")
            }
        }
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
