import SwiftUI

struct GeneralSettingsView: View {
    @State private var restoreSession: Bool
    @State private var showHiddenByDefault: Bool
    @State private var searchIncludesHidden: Bool
    @State private var folderExpansionEnabled: Bool
    @State private var foldersOnTop: Bool
    @State private var previewWrapLines: Bool

    init() {
        let settings = SettingsManager.shared
        _restoreSession = State(initialValue: settings.restoreSession)
        _showHiddenByDefault = State(initialValue: settings.showHiddenByDefault)
        _searchIncludesHidden = State(initialValue: settings.searchIncludesHidden)
        _folderExpansionEnabled = State(initialValue: settings.folderExpansionEnabled)
        _foldersOnTop = State(initialValue: settings.foldersOnTop)
        _previewWrapLines = State(initialValue: settings.previewWrapLines)
    }

    var body: some View {
        Form {
            Section {
                Toggle("Reopen tabs when Detours starts", isOn: $restoreSession)
                    .onChange(of: restoreSession) { _, newValue in
                        SettingsManager.shared.restoreSession = newValue
                    }

                Toggle("Show hidden files by default", isOn: $showHiddenByDefault)
                    .onChange(of: showHiddenByDefault) { _, newValue in
                        SettingsManager.shared.showHiddenByDefault = newValue
                    }
            } header: {
                Text("Startup")
            }

            Section {
                Toggle("Include hidden files in Quick Open", isOn: $searchIncludesHidden)
                    .onChange(of: searchIncludesHidden) { _, newValue in
                        SettingsManager.shared.searchIncludesHidden = newValue
                    }
            } header: {
                Text("Search")
            }

            Section {
                Toggle("Expand folders in the file list", isOn: $folderExpansionEnabled)
                    .accessibilityIdentifier("folderExpansionToggle")
                    .onChange(of: folderExpansionEnabled) { _, newValue in
                        SettingsManager.shared.folderExpansionEnabled = newValue
                    }

                Toggle("List folders first", isOn: $foldersOnTop)
                    .accessibilityIdentifier("foldersOnTopToggle")
                    .onChange(of: foldersOnTop) { _, newValue in
                        SettingsManager.shared.foldersOnTop = newValue
                    }
            } header: {
                Text("View")
            }

            Section {
                Toggle("Wrap long lines", isOn: $previewWrapLines)
                    .accessibilityIdentifier("previewWrapLinesToggle")
                    .onChange(of: previewWrapLines) { _, newValue in
                        SettingsManager.shared.previewWrapLines = newValue
                    }
            } header: {
                Text("Preview")
            }

            if let updater = AppUpdater.shared?.updater {
                UpdateSettingsSection(updater: updater)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

#if canImport(PreviewsMacros)
    #Preview {
        GeneralSettingsView()
            .frame(width: 450, height: 300)
    }
#endif
