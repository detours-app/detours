// lint-ignore: max-lines -- Keep the app-side qualification state and command contract together.
import AppKit

enum UITestEnvironment {
    static let commandReadyNotificationName = Notification.Name("com.detours.uitest.command-ready")
    static let resizeMainWindowCommandFileName = ".detours-resize-main-window.json"
    static let renameItemCommandFileName = ".detours-rename-item.json"
    static let showNetworkShareDialogCommandFileName = ".detours-show-network-share-dialog.json"
    static let showNetworkShareDialogAcknowledgementFileName = ".detours-show-network-share-dialog-presented.json"
    static let dismissNetworkShareDialogCommandFileName = ".detours-dismiss-network-share-dialog.json"
    static let showNetworkShareDialogDismissedFileName = ".detours-show-network-share-dialog-dismissed.json"
    static let quickNavCommandFileName = ".detours-quick-nav-command.json"
    static let remoteFailureCommandFileName = ".detours-remote-failure.json"
    static let remoteFailureAcknowledgementFileName = ".detours-remote-failure-ack.json"
    static let undoMenuTitleRequestFileName = ".detours-undo-menu-title-request.json"
    static let undoMenuTitleResponseFileName = ".detours-undo-menu-title-response.json"
    static let duplicateStructureShowRequestFileName = ".detours-duplicate-structure-show-request.json"
    static let duplicateStructurePresentedFileName = ".detours-duplicate-structure-presented.json"
    static let duplicateStructureActionFileName = ".detours-duplicate-structure-action.json"
    static let duplicateStructureDismissedFileName = ".detours-duplicate-structure-dismissed.json"
    static let appearanceSettingsCommandFileName = ".detours-appearance-settings.json"
    static let appearanceSettingsAcknowledgementFileName = ".detours-appearance-settings-applied.json"
    static let paneStateRequestFileName = ".detours-pane-state-request.json"
    static let paneStateResponseFileName = ".detours-pane-state-response.json"
    static let openedItemsHistoryFileName = ".detours-opened-items-history.json"
    static let remoteMutationCommandFileName = ".detours-remote-mutation-command.json"
    static let remoteFixtureMutationCommandFileName = ".detours-remote-fixture-mutation-command.json"
    static let remoteFixtureMutationResultFileName = ".detours-remote-fixture-mutation-result.json"
    static let fixtureMutationCommandFileName = ".detours-fixture-mutation-command.json"
    static let fixtureMutationResultFileName = ".detours-fixture-mutation-result.json"
    static let keychainLifecycleResultFileName = ".detours-keychain-lifecycle-result.json"

    struct ResizeMainWindowCommand: Decodable {
        let id: String
        let width: Double
        let height: Double
    }

    struct RenameItemCommand: Decodable {
        let id: String
        let relativePath: String
        let newName: String
    }

    struct ShowNetworkShareDialogCommand: Decodable {
        let id: String
        let dismissAfterPresentationDelayMilliseconds: Int?
    }

    struct DismissNetworkShareDialogCommand: Decodable {
        let id: String
    }

    struct QuickNavCommand: Decodable {
        let id: String
        let query: String
        let action: String?
    }

    struct RemoteFailureCommand: Decodable {
        let id: String
    }

    struct UndoMenuTitleRequest: Decodable {
        let id: String
    }

    struct DuplicateStructureShowRequest: Decodable {
        let id: String
        let relativePath: String
    }

    struct DuplicateStructureAction: Decodable {
        let id: String
        let action: String
    }

    struct AppearanceSettingsCommand: Decodable {
        let id: String
        let theme: String
        let fontSize: Int
        let fileListRowDensity: String
    }

    struct PaneStateRequest: Decodable {
        let id: String
        let pane: String
    }

    struct RemoteMutationCommand: Decodable {
        let id: String
        let sourcePath: String
        let newName: String
    }

    struct RemoteFixtureMutationCommand: Codable, Sendable {
        let id: String
        let action: String
        let homePath: String
        let scenarioName: String
        let relativePath: String?
        let destinationRelativePath: String?
        let contents: String?
        let sentinelID: String?
    }

    struct RemoteFixtureMutationResult: Codable, Sendable {
        let id: String
        let success: Bool
        let names: [String]?
        let failure: String?
    }

    struct FixtureMutationCommand: Codable, Sendable {
        let id: String
        let action: String
        let relativePath: String
        let destinationRelativePath: String?
        let contents: String?
    }

    struct FixtureMutationResult: Codable, Sendable {
        let id: String
        let success: Bool
        let failure: String?
    }

    struct KeychainLifecycleResult: Encodable {
        let success: Bool
        let failure: String?
    }

    struct ShowNetworkShareDialogAcknowledgement: Encodable {
        let id: String
    }

    struct NetworkShareDismissalAck: Encodable {
        let id: String
    }

    struct RemoteFailureAcknowledgement: Encodable {
        let id: String
        let handled: Bool
    }

    struct UndoMenuTitleResponse: Encodable {
        let id: String
        let title: String
    }

    struct DuplicateStructurePresentation: Encodable {
        let id: String
        let sourceName: String
        let folderName: String
    }

    struct DuplicateStructureDismissal: Encodable {
        let id: String
    }

    struct AppearanceSettingsAcknowledgement: Encodable {
        let id: String
        let applied: Bool
        let checkedTextCount: Int
        let failure: String?
    }

    struct PaneStateResponse: Encodable {
        let id: String
        let pane: String
        let activePane: Bool
        let tabCount: Int
        let selectedTabIndex: Int
        let selectedTabID: String?
        let tabIDs: [String]
        let tabLocations: [String]
        let displayedLocation: String?
        let expandedLocations: [String]
        let selectedLocations: [String]
        let visibleLocations: [String]
        let topVisibleLocation: String?
        let topVisibleOffset: Double
        let horizontalOffset: Double
        let focus: String
        let filterText: String
        let filterVisible: Bool
        let sortColumn: String
        let sortAscending: Bool
        let activeDropTarget: String?
        let refreshInFlight: Bool
        let navigationLoadInFlight: Bool
        let loadingVisible: Bool
        let visibleRowCount: Int
        let firstResponderDescription: String?
        let renameEditorWidth: Double?
        let hiddenFilesVisible: Bool
        let operationRunning: Bool
        let operationPendingCount: Int
        let currentOperation: String?
        let operationProgress: Double?
        let pausedRemoteHostCount: Int
        let connectionStates: [String: String]
        let enabledMenus: [String: Bool]
        let mountedVolumes: [String]
        let providerWatchCount: Int
        let providerWatchSetupCount: Int
        let directoryWatchActive: Bool
        let registeredRemoteProviderCount: Int
        let gitStatuses: [String: String]
        let refreshRequestCount: Int
        let listingMutationCount: Int
        let lastRefreshMilliseconds: Double?
        let dragBeginCount: Int
        let lastDrop: String?
        let appAppearance: AppAppearanceState
    }

    /// App-wide appearance and accent, which XCUI cannot read from pixels alone.
    struct AppAppearanceState: Encodable {
        let appearance: String?
        let effectiveAppearance: String
        let windowAppearances: [String]
        let usesDetoursAccent: Bool
        let selectionFill: String
        let increaseContrast: Bool
        let differentiateWithoutColor: Bool
        let reduceMotion: Bool
        let keyboardNavigation: Bool

        @MainActor
        static func current() -> AppAppearanceState {
            let theme = ThemeManager.shared.currentTheme
            return AppAppearanceState(
                appearance: NSApplication.shared.appearance?.name.rawValue,
                effectiveAppearance: appearanceName(NSApplication.shared.effectiveAppearance),
                windowAppearances: NSApplication.shared.windows.filter(\.isVisible).map {
                    "\($0.title.isEmpty ? String(describing: type(of: $0)) : $0.title)=\(appearanceName($0.effectiveAppearance))"
                },
                usesDetoursAccent: theme.usesDetoursAccent,
                selectionFill: theme.selectionFill.hexString,
                increaseContrast: theme.increaseContrast,
                differentiateWithoutColor: NSWorkspace.shared.accessibilityDisplayShouldDifferentiateWithoutColor,
                reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
                keyboardNavigation: NSApplication.shared.isFullKeyboardAccessEnabled
            )
        }

        private static func appearanceName(_ appearance: NSAppearance) -> String {
            appearance.bestMatch(from: [.aqua, .darkAqua])?.rawValue ?? appearance.name.rawValue
        }
    }

    // Only the staged qualification app reads the sandboxed runner's folder settings.
    private static let testFolders: (root: URL, control: URL)? = {
        guard Bundle.main.bundleURL.resolvingSymlinksInPath().path.hasSuffix("/.build/app/Detours.app") else {
            return nil
        }
        let parent = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Containers/MAF.DetoursUITests.xctrunner/Data/DetoursQualification")
            .resolvingSymlinksInPath()
        let file = parent.appendingPathComponent("active-folders.json")
        guard let data = try? Data(contentsOf: file),
              let paths = try? JSONDecoder().decode([String: String].self, from: data),
              let fixturePath = paths["root"], let controlPath = paths["control"] else { return nil }
        let root = URL(fileURLWithPath: fixturePath).standardizedFileURL.resolvingSymlinksInPath()
        let control = URL(fileURLWithPath: controlPath).standardizedFileURL.resolvingSymlinksInPath()
        guard root.deletingLastPathComponent().path == "/Users/Shared/DetoursQualification",
              UUID(uuidString: root.lastPathComponent) != nil,
              control.path.hasPrefix(parent.path + "/"),
              (try? root.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true,
              (try? control.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else { return nil }
        return (root, control)
    }()

    static var isEnabled: Bool {
        if testFolders != nil { return true }
        guard let root = ProcessInfo.processInfo.environment["DETOURS_UI_TEST_ROOT"] else {
            return false
        }
        return !root.isEmpty
    }

    /// Remote-tab seam for the remote-aware Quick Open UI tests. `DETOURS_UI_TEST_REMOTE` is
    /// `connected`, `disconnected`, or `windows-failed`; absent means the standard local-only
    /// test session.
    enum RemoteMode: String {
        case connected
        case disconnected
        case windowsFailed = "windows-failed"
    }

    static var remoteMode: RemoteMode? {
        guard isEnabled, let raw = ProcessInfo.processInfo.environment["DETOURS_UI_TEST_REMOTE"] else {
            return nil
        }
        return RemoteMode(rawValue: raw)
    }

    static var recordsOpenedItems: Bool {
        guard isEnabled else { return false }
        return ProcessInfo.processInfo.environment["DETOURS_UI_TEST_RECORD_OPENS"] == "1"
    }

    static var runsKeychainLifecycle: Bool {
        guard isEnabled else { return false }
        return ProcessInfo.processInfo.environment["DETOURS_UI_TEST_KEYCHAIN_LIFECYCLE"] == "1"
    }

    static var mirrorsRemoteInBothPanes: Bool {
        guard isEnabled else { return false }
        return ProcessInfo.processInfo.environment["DETOURS_UI_TEST_REMOTE_BOTH_PANES"] == "1"
    }

    static var usesSecondRemoteHost: Bool {
        guard isEnabled else { return false }
        return ProcessInfo.processInfo.environment["DETOURS_UI_TEST_REMOTE_SECOND_HOST"] == "1"
    }

    /// A Foundry-only UI integration target. Unlike `remoteMode`, this goes through the normal
    /// SSH deployment, connection, RPC, transfer, and watcher stack.
    static var realRemoteTarget: String? {
        guard isEnabled,
              let target = ProcessInfo.processInfo.environment["DETOURS_UI_TEST_REAL_REMOTE_TARGET"]?
                .trimmingCharacters(in: .whitespacesAndNewlines),
              !target.isEmpty else {
            return nil
        }
        return target
    }

    static var realRemoteContext: String? {
        guard realRemoteTarget != nil,
              let context = ProcessInfo.processInfo.environment["DETOURS_UI_TEST_REAL_REMOTE_CONTEXT"]?
                .trimmingCharacters(in: .whitespacesAndNewlines),
              !context.isEmpty else {
            return nil
        }
        return context
    }

    static var realRemoteConnectionDelay: Duration? {
        guard realRemoteTarget != nil,
              let rawValue = ProcessInfo.processInfo.environment["DETOURS_UI_TEST_REMOTE_CONNECT_DELAY_MS"],
              let milliseconds = Int64(rawValue), milliseconds > 0 else {
            return nil
        }
        return .milliseconds(milliseconds)
    }

    /// Stable host identity for the UI-test remote so the seam and tests agree on the display name.
    static let remoteHostDisplayName = "UITest Server"
    static let windowsRemoteHostDisplayName = "UITest Windows"

    static var rootDirectory: URL? {
        testFolders?.root ?? directory(fromEnvironmentVariable: "DETOURS_UI_TEST_ROOT")
    }

    static var controlDirectory: URL? {
        testFolders?.control ?? directory(fromEnvironmentVariable: "DETOURS_UI_TEST_CONTROL_ROOT") ?? rootDirectory
    }

    private static func directory(fromEnvironmentVariable name: String) -> URL? {
        guard let root = ProcessInfo.processInfo.environment[name], !root.isEmpty else { return nil }

        let url: URL
        if root.hasPrefix("/") {
            url = URL(fileURLWithPath: root)
        } else {
            url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(root)
        }

        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            return nil
        }

        return url
    }

    static var resizeMainWindowCommandURL: URL? {
        controlDirectory?.appendingPathComponent(resizeMainWindowCommandFileName)
    }

    static var renameItemCommandURL: URL? {
        controlDirectory?.appendingPathComponent(renameItemCommandFileName)
    }

    static var showNetworkShareDialogCommandURL: URL? {
        controlDirectory?.appendingPathComponent(showNetworkShareDialogCommandFileName)
    }

    static var showNetworkShareDialogAcknowledgementURL: URL? {
        controlDirectory?.appendingPathComponent(showNetworkShareDialogAcknowledgementFileName)
    }

    static var dismissNetworkShareDialogCommandURL: URL? {
        controlDirectory?.appendingPathComponent(dismissNetworkShareDialogCommandFileName)
    }

    static var showNetworkShareDialogDismissedURL: URL? {
        controlDirectory?.appendingPathComponent(showNetworkShareDialogDismissedFileName)
    }

    static var quickNavCommandURL: URL? {
        controlDirectory?.appendingPathComponent(quickNavCommandFileName)
    }

    static var remoteFailureCommandURL: URL? {
        controlDirectory?.appendingPathComponent(remoteFailureCommandFileName)
    }

    static var remoteFailureAcknowledgementURL: URL? {
        controlDirectory?.appendingPathComponent(remoteFailureAcknowledgementFileName)
    }

    static var undoMenuTitleRequestURL: URL? {
        controlDirectory?.appendingPathComponent(undoMenuTitleRequestFileName)
    }

    static var undoMenuTitleResponseURL: URL? {
        controlDirectory?.appendingPathComponent(undoMenuTitleResponseFileName)
    }

    static var duplicateStructureShowRequestURL: URL? {
        controlDirectory?.appendingPathComponent(duplicateStructureShowRequestFileName)
    }

    static var duplicateStructurePresentedURL: URL? {
        controlDirectory?.appendingPathComponent(duplicateStructurePresentedFileName)
    }

    static var duplicateStructureActionURL: URL? {
        controlDirectory?.appendingPathComponent(duplicateStructureActionFileName)
    }

    static var duplicateStructureDismissedURL: URL? {
        controlDirectory?.appendingPathComponent(duplicateStructureDismissedFileName)
    }

    static var appearanceSettingsCommandURL: URL? {
        controlDirectory?.appendingPathComponent(appearanceSettingsCommandFileName)
    }

    static var appearanceSettingsAcknowledgementURL: URL? {
        controlDirectory?.appendingPathComponent(appearanceSettingsAcknowledgementFileName)
    }

    static var paneStateRequestURL: URL? {
        controlDirectory?.appendingPathComponent(paneStateRequestFileName)
    }

    static var paneStateResponseURL: URL? {
        controlDirectory?.appendingPathComponent(paneStateResponseFileName)
    }

    static var openedItemsHistoryURL: URL? {
        controlDirectory?.appendingPathComponent(openedItemsHistoryFileName)
    }

    static var remoteMutationCommandURL: URL? {
        controlDirectory?.appendingPathComponent(remoteMutationCommandFileName)
    }

    static var remoteFixtureMutationCommandURL: URL? {
        controlDirectory?.appendingPathComponent(remoteFixtureMutationCommandFileName)
    }

    static var remoteFixtureMutationResultURL: URL? {
        controlDirectory?.appendingPathComponent(remoteFixtureMutationResultFileName)
    }

    static var fixtureMutationCommandURL: URL? {
        controlDirectory?.appendingPathComponent(fixtureMutationCommandFileName)
    }

    static var fixtureMutationResultURL: URL? {
        controlDirectory?.appendingPathComponent(fixtureMutationResultFileName)
    }

    static var keychainLifecycleResultURL: URL? {
        controlDirectory?.appendingPathComponent(keychainLifecycleResultFileName)
    }

    static func currentResizeMainWindowCommand() -> ResizeMainWindowCommand? {
        guard let url = resizeMainWindowCommandURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }

        return try? JSONDecoder().decode(ResizeMainWindowCommand.self, from: data)
    }

    static func currentRenameItemCommand() -> RenameItemCommand? {
        guard let url = renameItemCommandURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }

        return try? JSONDecoder().decode(RenameItemCommand.self, from: data)
    }

    static func currentShowNetworkShareDialogCommand() -> ShowNetworkShareDialogCommand? {
        guard let url = showNetworkShareDialogCommandURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }

        return try? JSONDecoder().decode(ShowNetworkShareDialogCommand.self, from: data)
    }

    static func currentDismissNetworkShareDialogCommand() -> DismissNetworkShareDialogCommand? {
        guard let url = dismissNetworkShareDialogCommandURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }

        return try? JSONDecoder().decode(DismissNetworkShareDialogCommand.self, from: data)
    }

    static func currentQuickNavCommand() -> QuickNavCommand? {
        guard let url = quickNavCommandURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }

        return try? JSONDecoder().decode(QuickNavCommand.self, from: data)
    }

    static func currentRemoteFailureCommand() -> RemoteFailureCommand? {
        guard let url = remoteFailureCommandURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }

        return try? JSONDecoder().decode(RemoteFailureCommand.self, from: data)
    }

    static func currentUndoMenuTitleRequest() -> UndoMenuTitleRequest? {
        guard let url = undoMenuTitleRequestURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }

        return try? JSONDecoder().decode(UndoMenuTitleRequest.self, from: data)
    }

    static func currentDuplicateStructureShowRequest() -> DuplicateStructureShowRequest? {
        guard let url = duplicateStructureShowRequestURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }

        return try? JSONDecoder().decode(DuplicateStructureShowRequest.self, from: data)
    }

    static func currentDuplicateStructureAction() -> DuplicateStructureAction? {
        guard let url = duplicateStructureActionURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }

        return try? JSONDecoder().decode(DuplicateStructureAction.self, from: data)
    }

    static func currentAppearanceSettingsCommand() -> AppearanceSettingsCommand? {
        guard let url = appearanceSettingsCommandURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }

        return try? JSONDecoder().decode(AppearanceSettingsCommand.self, from: data)
    }

    static func currentPaneStateRequest() -> PaneStateRequest? {
        guard let url = paneStateRequestURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }

        return try? JSONDecoder().decode(PaneStateRequest.self, from: data)
    }

    static func currentRemoteMutationCommand() -> RemoteMutationCommand? {
        guard let url = remoteMutationCommandURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }

        return try? JSONDecoder().decode(RemoteMutationCommand.self, from: data)
    }

    static func currentRemoteFixtureMutationCommand() -> RemoteFixtureMutationCommand? {
        guard let url = remoteFixtureMutationCommandURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }
        return try? JSONDecoder().decode(RemoteFixtureMutationCommand.self, from: data)
    }

    static func currentFixtureMutationCommand() -> FixtureMutationCommand? {
        guard let url = fixtureMutationCommandURL,
              let data = try? Data(contentsOf: url),
              !data.isEmpty else {
            return nil
        }
        return try? JSONDecoder().decode(FixtureMutationCommand.self, from: data)
    }

    static func acknowledgeShowNetworkShareDialogCommand(id: String) {
        guard let url = showNetworkShareDialogAcknowledgementURL,
              let data = try? JSONEncoder().encode(ShowNetworkShareDialogAcknowledgement(id: id)) else {
            return
        }

        try? data.write(to: url, options: .atomic)
    }

    static func acknowledgeShowNetworkShareDialogDismissed(id: String) {
        guard let url = showNetworkShareDialogDismissedURL,
              let data = try? JSONEncoder().encode(NetworkShareDismissalAck(id: id)) else {
            return
        }

        try? data.write(to: url, options: .atomic)
    }

    static func acknowledgeRemoteFailureCommand(id: String, handled: Bool) {
        guard let url = remoteFailureAcknowledgementURL,
              let data = try? JSONEncoder().encode(RemoteFailureAcknowledgement(id: id, handled: handled)) else {
            return
        }

        try? data.write(to: url, options: .atomic)
    }

    static func writeUndoMenuTitleResponse(id: String, title: String) {
        guard let url = undoMenuTitleResponseURL,
              let data = try? JSONEncoder().encode(UndoMenuTitleResponse(id: id, title: title)) else {
            return
        }

        try? data.write(to: url, options: .atomic)
    }

    static func writeDuplicateStructurePresented(id: String, sourceName: String, folderName: String) {
        guard let url = duplicateStructurePresentedURL,
              let data = try? JSONEncoder().encode(DuplicateStructurePresentation(
                id: id,
                sourceName: sourceName,
                folderName: folderName
              )) else {
            return
        }

        try? data.write(to: url, options: .atomic)
    }

    static func writeDuplicateStructureDismissed(id: String) {
        guard let url = duplicateStructureDismissedURL,
              let data = try? JSONEncoder().encode(DuplicateStructureDismissal(id: id)) else {
            return
        }

        try? data.write(to: url, options: .atomic)
    }

    static func acknowledgeAppearanceSettingsCommand(
        id: String,
        applied: Bool,
        checkedTextCount: Int = 0,
        failure: String? = nil
    ) {
        guard let url = appearanceSettingsAcknowledgementURL,
              let data = try? JSONEncoder().encode(AppearanceSettingsAcknowledgement(
                id: id,
                applied: applied,
                checkedTextCount: checkedTextCount,
                failure: failure
              )) else {
            return
        }

        try? data.write(to: url, options: .atomic)
    }

    static func writePaneStateResponse(_ response: PaneStateResponse) {
        guard let url = paneStateResponseURL,
              let data = try? JSONEncoder().encode(response) else {
            return
        }

        try? data.write(to: url, options: .atomic)
    }

    /// Appends one line to a trace beside the control files. Non-atomic on purpose: an
    /// atomic write creates a temporary file first, which is exactly the step that can be
    /// denied when one app writes into another app's container.
    static func traceFixtureMutation(_ message: String, id: String) {
        guard let directory = controlDirectory else { return }
        let url = directory.appendingPathComponent(".detours-fixture-mutation-trace.log")
        let line = "\(id) \(message)\n"
        guard let data = line.data(using: .utf8) else { return }
        if let handle = try? FileHandle(forWritingTo: url) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        } else {
            try? data.write(to: url)
        }
    }

    static func writeFixtureMutationResult(_ result: FixtureMutationResult) {
        guard let url = fixtureMutationResultURL,
              let data = try? JSONEncoder().encode(result) else {
            return
        }
        try? data.write(to: url, options: .atomic)
    }

    static func writeRemoteFixtureMutationResult(_ result: RemoteFixtureMutationResult) {
        guard let url = remoteFixtureMutationResultURL,
              let data = try? JSONEncoder().encode(result) else {
            return
        }
        try? data.write(to: url, options: .atomic)
    }

    static func writeKeychainLifecycleResult(success: Bool, failure: String? = nil) {
        guard let url = keychainLifecycleResultURL,
              let data = try? JSONEncoder().encode(KeychainLifecycleResult(
                success: success,
                failure: failure
              )) else {
            return
        }

        try? data.write(to: url, options: .atomic)
    }

    static func recordOpenedItem(_ name: String) {
        guard recordsOpenedItems, let url = openedItemsHistoryURL else { return }
        var names: [String] = []
        if let data = try? Data(contentsOf: url) {
            names = (try? JSONDecoder().decode([String].self, from: data)) ?? []
        }
        names.append(name)
        guard let data = try? JSONEncoder().encode(names) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
