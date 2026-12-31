import AppKit
import SwiftUI

final class ArchiveWindowController: NSWindowController {
    private let model: ArchiveModel
    private var onComplete: ((ArchiveModel) -> Void)?

    init(sourceURLs: [URL], local: Bool = true, completion: @escaping (ArchiveModel) -> Void) {
        self.model = ArchiveModel(sourceURLs: sourceURLs, local: local)
        self.onComplete = completion

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 440, height: 400),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.title = "Archive"

        super.init(window: window)

        let hostingView = NSHostingView(rootView: ArchiveDialog(
            model: model,
            onConfirm: { [weak self] confirmedModel in
                guard let self else { return }
                let callback = self.onComplete
                self.dismissSheet()
                callback?(confirmedModel)
            },
            onCancel: { [weak self] in
                self?.dismissSheet()
            }
        ))
        hostingView.sizingOptions = [.minSize, .intrinsicContentSize]
        window.contentView = hostingView
        window.setContentSize(hostingView.fittingSize)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func present(from parentWindow: NSWindow) {
        guard parentWindow.attachedSheet == nil, let window else { return }
        parentWindow.beginSheet(window) { _ in
            self.onComplete = nil
        }
    }

    private func dismissSheet() {
        guard let window, let parent = window.sheetParent else { return }
        parent.endSheet(window)
    }
}
