import AppKit
import SwiftUI

/// Borderless floating panel that can receive keyboard input.
final class FloatingSearchPanel: NSPanel {
    weak var resultPreview: DetoursPreviewWindowController?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    static func present<Content: View>(_ view: Content, in window: NSWindow) -> FloatingSearchPanel {
        let hostingController = NSHostingController(rootView: view)

        let size = NSSize(width: QuickNavView.panelWidth, height: ceil(hostingController.view.fittingSize.height))

        // Create borderless floating panel
        let panel = FloatingSearchPanel(
            contentRect: NSRect(origin: .zero, size: size),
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

        // Installing the hosting controller can temporarily change the panel size.
        let point = origin(for: size, in: window.frame, visibleFrame: (window.screen ?? NSScreen.main)?.visibleFrame)
        panel.setFrame(NSRect(origin: point, size: size), display: false)

        // Show as child window
        window.addChildWindow(panel, ordered: .above)
        panel.makeKeyAndOrderFront(nil)

        return panel
    }

    static func origin(for size: NSSize, in window: NSRect, visibleFrame: NSRect?) -> NSPoint {
        let x = window.midX - size.width / 2
        let preferred = window.minY + window.height * 0.6 - size.height / 2
        var y = min(preferred, window.maxY - 12 - size.height)
        if let visibleFrame {
            y = min(max(y, visibleFrame.minY), visibleFrame.maxY - size.height)
        }
        return NSPoint(x: x, y: y)
    }
}
