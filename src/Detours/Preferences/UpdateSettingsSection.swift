import Sparkle
import SwiftUI

/// Sparkle stores both choices, so the switches follow its values and never keep their own.
struct UpdateSettingsSection: View {
    let updater: SPUUpdater
    @State private var checksAutomatically: Bool
    @State private var installsAutomatically: Bool

    init(updater: SPUUpdater) {
        self.updater = updater
        _checksAutomatically = State(initialValue: updater.automaticallyChecksForUpdates)
        _installsAutomatically = State(initialValue: updater.automaticallyDownloadsUpdates)
    }

    var body: some View {
        Section {
            Toggle("Look for new versions every day", isOn: $checksAutomatically)
                .accessibilityIdentifier("checkForUpdatesToggle")
                .onChange(of: checksAutomatically) { _, newValue in
                    guard updater.automaticallyChecksForUpdates != newValue else { return }
                    updater.automaticallyChecksForUpdates = newValue
                }

            Toggle("Install new versions when Detours quits", isOn: $installsAutomatically)
                .accessibilityIdentifier("installUpdatesToggle")
                .disabled(!checksAutomatically)
                .onChange(of: installsAutomatically) { _, newValue in
                    guard updater.automaticallyDownloadsUpdates != newValue else { return }
                    updater.automaticallyDownloadsUpdates = newValue
                }
        } header: {
            Text("Updates")
        }
        .onReceive(updater.publisher(for: \.automaticallyChecksForUpdates)) { checksAutomatically = $0 }
        .onReceive(updater.publisher(for: \.automaticallyDownloadsUpdates)) { installsAutomatically = $0 }
    }
}
