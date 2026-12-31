import AppKit
import SwiftUI

struct RemoteConnectionDiagnostics: Equatable, Sendable {
    let summary: String
    let sshStderr: String
    let daemonStderrTail: String

    var fullDiagnosticBlock: String {
        """
        Summary:
        \(summary)

        SSH stderr:
        \(sshStderr)

        Daemon stderr:
        \(daemonStderrTail)
        """
    }
}

struct ConnectionErrorSheet: View {
    let hostName: String
    let diagnostics: RemoteConnectionDiagnostics
    var onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "xmark.octagon.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(Color(ThemeManager.shared.currentTheme.errorText))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Connection Failed")
                        .font(.headline)
                    Text(hostName)
                        .font(.subheadline)
                        .foregroundStyle(Color(ThemeManager.shared.currentTheme.textSecondary))
                }

                Spacer()
            }

            Divider()

            Text(SSHConnectionFailureReason.transport(diagnostics.sshStderr).displayMessage(for: hostName))
                .fixedSize(horizontal: false, vertical: true)
                .onAppear { FileProblem.log(diagnostics.fullDiagnosticBlock) }

            Spacer()

            HStack {
                Spacer()

                Button("OK") {
                    onDismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 480, height: 380)
    }
}

@MainActor
final class ConnectionErrorWindowController: NSWindowController {
    private var onDismiss: (() -> Void)?

    init(hostName: String, diagnostics: RemoteConnectionDiagnostics) {
        let window = DismissibleWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 380),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.title = "Connection Failed"

        super.init(window: window)
        window.dismissOnReturn = true
        window.onDismiss = { [weak self] in self?.handleDismiss() }

        window.contentView = NSHostingView(rootView: ConnectionErrorSheet(
            hostName: hostName,
            diagnostics: diagnostics,
            onDismiss: { [weak self] in
                self?.handleDismiss()
            }
        ))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func present(over parentWindow: NSWindow, onDismiss: @escaping () -> Void = {}) {
        guard let window else { return }
        self.onDismiss = onDismiss
        parentWindow.beginSheet(window) { _ in
            self.onDismiss = nil
        }
    }

    private func handleDismiss() {
        let callback = onDismiss
        onDismiss = nil
        dismissSheet()
        callback?()
    }

    private func dismissSheet() {
        guard let window, let parent = window.sheetParent else { return }
        parent.endSheet(window)
    }
}
