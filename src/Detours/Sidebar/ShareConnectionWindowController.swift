import AppKit
import SwiftUI

/// Shows the one window for connecting to a network share as a sheet.
@MainActor
final class ShareConnectionWindowController: NSWindowController {
    /// A quick connection opens its folder without a window flashing up first.
    static let quietTime: Duration = .milliseconds(400)

    let model: ShareConnectionModel
    private var continuation: CheckedContinuation<ShareConnectionModel.Result?, Never>?
    private var presentation: Task<Void, Never>?

    init(model: ShareConnectionModel) {
        self.model = model
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: ShareConnectionView.size),
            styleMask: [.titled], backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.title = "Connect to Network Share"
        super.init(window: window)
        window.contentView = NSHostingView(rootView: ShareConnectionView(model: model) { [weak self] in
            self?.finish(nil)
        })
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Returns the opened folder, or nil when the person cancelled.
    func connect(over parent: NSWindow) async -> ShareConnectionModel.Result? {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            model.onFinish = { [weak self] in self?.finish($0) }
            model.onCancelled = { [weak self] in self?.finish(nil) }
            model.start()
            guard model.step == .connecting else {
                present(over: parent)
                return
            }
            presentation = Task { [weak self] in
                let deadline = ContinuousClock.now.advanced(by: Self.quietTime)
                while let self, self.model.step == .connecting, ContinuousClock.now < deadline {
                    do { try await Task.sleep(for: .milliseconds(20)) } catch { return }
                }
                guard !Task.isCancelled else { return }
                self?.present(over: parent)
            }
        }
    }

    private func present(over parent: NSWindow) {
        guard continuation != nil, let window, window.sheetParent == nil else { return }
        parent.beginSheet(window) { [weak self] _ in self?.finish(nil) }
    }

    private func finish(_ result: ShareConnectionModel.Result?) {
        guard let continuation else { return }
        self.continuation = nil
        presentation?.cancel()
        model.stop()
        if let window, let parent = window.sheetParent { parent.endSheet(window) }
        continuation.resume(returning: result)
    }
}
