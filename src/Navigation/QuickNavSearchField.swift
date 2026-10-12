import AppKit
import SwiftUI

@MainActor
struct QuickNavSearchField: NSViewRepresentable {
    let session: QuickNavSessionState
    let placeholder: String
    let font: NSFont
    let focusRequest: Int
    let onSubmit: () -> Void

    func makeNSView(context: Context) -> NSTextField {
        let field = FocusedQuickNavTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.isEditable = true
        field.isSelectable = true
        field.focusRingType = .none
        field.delegate = context.coordinator
        field.setAccessibilityIdentifier("quickNavSearchField")
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.parent = self
        if field.font != font { field.font = font }
        if field.placeholderString != placeholder { field.placeholderString = placeholder }
        let color = ThemeManager.shared.currentTheme.textPrimary
        if field.textColor != color { field.textColor = color }
        if field.stringValue != session.query { field.stringValue = session.query }
        if let selection = session.fieldSelectionToRestore, let editor = field.currentEditor() as? NSTextView {
            editor.setSelectedRange(selection)
            Self.recordEditorState(editor, phase: "restored")
            DispatchQueue.main.async {
                if session.fieldSelectionToRestore == selection { session.fieldSelectionToRestore = nil }
            }
        }
        if focusRequest != context.coordinator.lastFocusRequest, let window = field.window {
            window.makeFirstResponder(field)
            context.coordinator.lastFocusRequest = focusRequest
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    static func recordEditorState(_ editor: NSTextView, phase: String) {
        guard UITestEnvironment.isEnabled else { return }
        guard let directory = UITestEnvironment.controlDirectory else {
            preconditionFailure("Quick Open keyboard checks require their control directory")
        }
        let range = editor.selectedRange()
        do {
            let data = try JSONSerialization.data(withJSONObject: [
                "phase": phase, "query": editor.string, "location": range.location, "length": range.length
            ], options: [.sortedKeys])
            try data.write(to: directory.appendingPathComponent(".detours-quick-nav-editor.json"), options: .atomic)
        } catch {
            preconditionFailure("Could not record Quick Open field state: \(error)")
        }
    }

    @MainActor
    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: QuickNavSearchField
        var lastFocusRequest = 0

        init(parent: QuickNavSearchField) { self.parent = parent }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            parent.session.editQuery(field.stringValue)
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            guard commandSelector == #selector(NSResponder.insertNewline(_:)), !textView.hasMarkedText() else { return false }
            parent.onSubmit()
            return true
        }
    }
}

@MainActor
private final class FocusedQuickNavTextField: NSTextField {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }
}
