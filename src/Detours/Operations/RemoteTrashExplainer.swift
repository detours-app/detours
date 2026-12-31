import AppKit

enum RemoteTrashExplainer {
    static let dismissedDefaultsKey = "Detours.RemoteTrashExplainerDismissed"
    static let title = "Server Trash Is Separate"
    static let message = """
    Each server has its own Trash. Choose Edit > Undo in the same tab to bring files back, or Window > Server Activity to find them.
    Delete Immediately skips the Trash and cannot be undone.
    """

    static func shouldShow(defaults: UserDefaults = .standard) -> Bool {
        !defaults.bool(forKey: dismissedDefaultsKey)
    }

    static func markDismissed(defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: dismissedDefaultsKey)
    }

    @MainActor
    static func showIfNeeded(defaults: UserDefaults = .standard) -> Bool {
        guard shouldShow(defaults: defaults) else { return true }
        return show(defaults: defaults, includeDismissCheckbox: true)
    }

    @MainActor
    static func showFromHelp() {
        _ = show(defaults: .standard, includeDismissCheckbox: false)
    }

    @MainActor
    private static func show(defaults: UserDefaults, includeDismissCheckbox: Bool) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")

        let checkbox: NSButton?
        if includeDismissCheckbox {
            alert.addButton(withTitle: "Cancel")
            let button = NSButton(checkboxWithTitle: "Do not show this again", target: nil, action: nil)
            button.state = .on
            alert.accessoryView = button
            checkbox = button
        } else {
            checkbox = nil
        }

        guard alert.runDismissibleModal(onReturn: .alertFirstButtonReturn) == .alertFirstButtonReturn else { return false }

        if checkbox?.state == .on {
            markDismissed(defaults: defaults)
        }
        return true
    }
}
