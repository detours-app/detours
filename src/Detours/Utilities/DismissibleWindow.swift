import AppKit

final class DismissibleWindow: NSWindow {
    var onDismiss: (() -> Void)?
    var dismissOnReturn = false

    static func isDismissKey(_ event: NSEvent) -> Bool {
        event.type == .keyDown && [53, 36, 76].contains(event.keyCode) &&
            event.modifierFlags.isDisjoint(with: [.command, .option, .control, .shift])
    }

    override func sendEvent(_ event: NSEvent) {
        guard Self.isDismissKey(event), dismissOnReturn || event.keyCode == 53, attachedSheet == nil else {
            super.sendEvent(event)
            return
        }
        if let onDismiss { onDismiss() } else { performClose(nil) }
    }
}
