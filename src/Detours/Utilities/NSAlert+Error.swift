import AppKit

extension NSAlert {
    func addDefaultCancelButton() {
        for button in buttons { button.keyEquivalent = "" }
        let cancel = addButton(withTitle: "Cancel")
        cancel.keyEquivalent = "\r"
        window.defaultButtonCell = cancel.cell as? NSButtonCell
    }

    private func dismissResponse(for event: NSEvent, onReturn: NSApplication.ModalResponse?) -> NSApplication.ModalResponse? {
        guard event.window === window, event.modifierFlags.isDisjoint(with: [.command, .option, .control, .shift]) else { return nil }
        switch event.keyCode {
        case 53: return .cancel
        case 36, 76: return onReturn
        default: return nil
        }
    }

    func beginDismissibleSheet(for parent: NSWindow, onReturn: NSApplication.ModalResponse = .alertFirstButtonReturn,
                               completion: @escaping (NSApplication.ModalResponse) -> Void) {
        let monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, let response = dismissResponse(for: event, onReturn: onReturn),
                  let owner = window.sheetParent, owner.attachedSheet === window else { return event }
            owner.endSheet(window, returnCode: response)
            return nil
        }
        beginSheetModal(for: parent) { response in
            if let monitor { NSEvent.removeMonitor(monitor) }
            completion(response)
        }
    }

    @discardableResult
    func runErrorModal() -> NSApplication.ModalResponse {
        runDismissibleModal(onReturn: .alertFirstButtonReturn)
    }

    func runDismissibleModal(onReturn: NSApplication.ModalResponse? = nil) -> NSApplication.ModalResponse {
        let monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, NSApp.modalWindow === window,
                  let response = dismissResponse(for: event, onReturn: onReturn) else { return event }
            NSApp.stopModal(withCode: response)
            return nil
        }
        defer { if let monitor { NSEvent.removeMonitor(monitor) } }
        return runModal()
    }
}
