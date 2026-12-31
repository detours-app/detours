import SwiftUI

struct ShortcutsSettingsView: View {
    static let instructions = "Click a shortcut to change it. Press Escape to cancel or Delete to restore the original shortcut."

    @State private var recordingAction: ShortcutAction?

    var body: some View {
        Form {
            Section {
                ForEach(ShortcutAction.allCases, id: \.self) { action in
                    ShortcutRow(
                        action: action,
                        isRecording: Binding(
                            get: { recordingAction == action },
                            set: { isRecording in
                                if isRecording {
                                    recordingAction = action
                                } else if recordingAction == action {
                                    recordingAction = nil
                                }
                            }
                        )
                    )
                }
            } header: {
                Text("Keyboard Shortcuts")
            } footer: {
                Text(Self.instructions)
                    .font(Font(ThemeManager.shared.currentTheme.uiFont(size: 11)))
                    .foregroundColor(Color(ThemeManager.shared.currentTheme.textSecondary))
            }

            Section {
                HStack {
                    Spacer()
                    Button("Restore Defaults") {
                        ShortcutManager.shared.restoreDefaults()
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Shortcuts")
    }
}

private struct ShortcutRow: View {
    let action: ShortcutAction
    @Binding var isRecording: Bool

    var body: some View {
        HStack {
            Text(action.displayName)
                .frame(maxWidth: .infinity, alignment: .leading)

            ShortcutRecorder(action: action, isRecording: $isRecording)

            if ShortcutManager.shared.isCustomized(action) {
                Button {
                    ShortcutManager.shared.setKeyCombo(nil, for: action)
                } label: {
                    Image(systemName: "arrow.uturn.backward.circle")
                        .foregroundColor(Color(ThemeManager.shared.currentTheme.textSecondary))
                }
                .buttonStyle(.plain)
                .help("Restore Original Shortcut")
            }
        }
    }
}

#if canImport(PreviewsMacros)
    #Preview {
        ShortcutsSettingsView()
            .frame(width: 450, height: 500)
    }
#endif
