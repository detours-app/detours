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
        field.font = font
        field.placeholderString = placeholder
        field.textColor = ThemeManager.shared.currentTheme.textPrimary
        if field.stringValue != session.query { field.stringValue = session.query }
        if let selection = session.fieldSelectionToRestore, let editor = field.currentEditor() as? NSTextView {
            editor.setSelectedRange(selection)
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
