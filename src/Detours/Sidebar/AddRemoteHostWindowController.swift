import AppKit
import SwiftUI

@MainActor
final class AddRemoteHostWindowController: NSWindowController {
    private let model: AddRemoteHostModel
    private let hostTrust: SSHHostTrust
    private var scannedHostKey: SSHScannedHostKey?
    private let scan: @MainActor (String) async throws -> SSHScannedHostKey
    private var onComplete: ((RemoteHost) -> Void)?

    init(model: AddRemoteHostModel = AddRemoteHostModel(), hostTrust: SSHHostTrust = SSHHostTrust(),
         scan: (@MainActor (String) async throws -> SSHScannedHostKey)? = nil) {
        self.model = model
        self.hostTrust = hostTrust
        self.scan = scan ?? { try await hostTrust.scanHostKey(for: $0) }

        let window = DismissibleWindow(
            contentRect: NSRect(x: 0, y: 0, width: 540, height: 360),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.title = "Add SSH Server"

        super.init(window: window)
        window.onDismiss = { [weak self] in self?.handleCancel() }

        window.contentView = NSHostingView(rootView: AddRemoteHostView(
            model: model,
            onTestConnection: { [weak self] target in
                guard let self else { throw CancellationError() }
                return try await self.verifyConnection(to: target)
            },
            onAdd: { [weak self] host in
                self?.handleAdd(host)
            },
            onCancel: { [weak self] in
                self?.handleCancel()
            }
        ))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func present(over parentWindow: NSWindow, completion: @escaping (RemoteHost) -> Void) {
        guard parentWindow.attachedSheet == nil, let window else { return }

        onComplete = completion
        parentWindow.beginSheet(window) { _ in
            self.model.connectionTask?.cancel()
            self.model.connectionTask = nil
            self.scannedHostKey = nil
            self.onComplete = nil
        }
    }

    /// Reaches the host and retrieves its key instead of blindly reporting success. Throwing here
    /// surfaces an error in the dialog and stops "Add" from proceeding for an unreachable host.
    private func verifyConnection(to target: String) async throws -> AddRemoteHostTestResult {
        let hostKey = try await scan(target)
        try Task.checkCancellation()
        guard window?.sheetParent != nil else { throw CancellationError() }
        guard await confirmHostKey(hostKey, target: target) else {
            throw SSHHostTrustError.hostKeyRejected(target)
        }
        scannedHostKey = hostKey
        return .trusted
    }

    private func confirmHostKey(_ hostKey: SSHScannedHostKey, target: String) async -> Bool {
        guard let window else { return false }
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Verify the Identity of “\(target)”"
        alert.informativeText = "Ask the administrator to confirm the fingerprint below. Choose Trust Server only if it matches.\n\n\(hostKey.keyType)\n\(hostKey.fingerprint)"
        alert.addButton(withTitle: "Trust Server")
        alert.addDefaultCancelButton()
        return await withCheckedContinuation { continuation in
            alert.beginDismissibleSheet(for: window, onReturn: .cancel) { response in
                continuation.resume(returning: response == .alertFirstButtonReturn)
            }
        }
    }

    private func handleAdd(_ host: RemoteHost) {
        // Trust the key scanned during the connection test so the first real connection succeeds.
        if let scannedHostKey {
            do {
                try hostTrust.recordTrustedHostKey(scannedHostKey, hostID: host.id)
            } catch {
                FileProblem.log(String(reflecting: error))
                model.errorMessage = "Detours couldn’t save the identity of “\(host.displayName)”. Try adding the server again."
                return
            }
        }
        scannedHostKey = nil
        let callback = onComplete
        onComplete = nil
        dismissSheet()
        callback?(host)
    }

    private func handleCancel() {
        model.connectionTask?.cancel()
        onComplete = nil
        dismissSheet()
    }

    private func dismissSheet() {
        guard let window, let parent = window.sheetParent else { return }
        parent.endSheet(window)
    }
}
