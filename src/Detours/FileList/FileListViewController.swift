import AppKit
import os.log
@preconcurrency import Quartz

struct ProviderWatchRecord {
    let watch: FileProviderWatch
    let provider: any FileProvider
}

@MainActor
protocol FileListNavigationDelegate: AnyObject {
    func fileListDidMountImage(_ image: URL, at mount: URL)
    func fileListDidRequestNavigation(to url: URL)
    func fileListDidRequestICloudSharedNavigation(cloudDocsURL: URL)
    func fileListDidRequestParentNavigation()
    func fileListDidRequestBack()
    func fileListDidRequestForward()
    func selectPreviousTab()
    func selectNextTab()
    func fileListDidRequestSwitchPane()
    func fileListDidBecomeActive()
    func fileListDidRequestOpenInNewTab(url: URL)
    func fileListDidRequestMoveToOtherPane(items: [Location])
    func fileListDidRequestCopyToOtherPane(items: [Location])
    func fileListDidRequestRefreshSourceDirectories(_ directories: Set<URL>)
    func fileListDidRequestRefreshSourceLocations(_ locations: Set<Location>)
    func fileListDidChangeSelection(userInitiated: Bool)
    func fileListDidChangeDestination(_ controller: FileListViewController, via link: Location?)
    func fileListDidLoadDirectory(_ controller: FileListViewController)
    /// Sent once an operation's results are selected in this listing.
    func fileListDidRequestPaneActivation(_ controller: FileListViewController)
}

extension FileListNavigationDelegate {
    func fileListDidMountImage(_ image: URL, at mount: URL) { fileListDidRequestNavigation(to: mount) }
    func fileListDidChangeDestination(_ controller: FileListViewController, via link: Location?) {}

    func fileListDidRequestRefreshSourceLocations(
        _ locations: Set<Location>,
        preferredResultLocations: Set<Location>
    ) {
        fileListDidRequestRefreshSourceLocations(locations)
    }

    func fileListDidRequestPaneActivation(_ controller: FileListViewController) {}
}

final class FileListViewController: NSViewController, FileListKeyHandling, QLPreviewPanelDataSource, QLPreviewPanelDelegate {
    let tableView = BandedOutlineView()
    let scrollView = NSScrollView()
    let dataSource = FileListDataSource()

    weak var navigationDelegate: FileListNavigationDelegate?

    var typeSelectBuffer = ""
    var typeSelectTimer: Timer?
    var pendingDirectory: URL?
    var pendingICloudListingMode: ICloudListingMode?
    var currentDirectory: URL?
    var currentICloudListingMode: ICloudListingMode = .normal
    var hasLoadedDirectory = false
    let renameController = RenameController()
    var providerWatches: [Location: ProviderWatchRecord] = [:]
    var currentRemoteHost: RemoteHost?
    let remotePaneObservation = RemotePaneObservation()
    var currentRemoteLocation: Location?
    var currentRemoteProvider: (any FileProvider)?
    var remoteInfoWindows: [RemoteInfoWindowController] = []
    var directoryWatchTask: Task<Void, Never>?
    var providerWatchSetupTasks: [Location: Task<Void, Never>] = [:]
    var providerWatchGeneration: UInt64 = 0
    /// One owner for every programmatic listing refresh of this pane. Exists
    /// from controller creation so an undisplayed tab retains its latest
    /// eligible intent until the outline becomes available.
    let refreshScheduler = PaneRefreshScheduler()
    /// Result policy for the next navigation load (e.g. session-restore
    /// selection, quick-open reveal). Captured by the load that starts next,
    /// so a competing refresh can never consume it.
    var pendingNavigationReveal: PaneRefreshResultPolicy?
    var selectionAnchor: Int?
    var selectionCursor: Int?
    var selectionOrigin: FileListSelectionOrigin = .automatic
    var vanishedSelection: VanishedSelection?
    /// Tracks whether folder expansion was enabled before the last settings change
    var wasFolderExpansionEnabled = SettingsManager.shared.folderExpansionEnabled
    /// Tracks the density applied to the table before the last settings change
    var wasFileListRowDensity = SettingsManager.shared.fileListRowDensity
    /// Preserved expansion state when folder expansion is disabled (for restore on re-enable)
    var preservedExpansionWhenDisabled: Set<URL>?
    /// Selection to restore when user cancels new folder/file creation
    var selectionBeforeNewItem: URL?
    /// Expansion state to restore after async directory load completes
    var pendingExpansionRestore: Set<URL>?
    /// Scheduler hold covering an active inline rename session: refresh
    /// applies wait until the session ends, then flush once with the
    /// rename's result.
    var renameRefreshHoldID: UUID?
    /// True while a navigation load owns the outline. Scheduler intents
    /// retain until it completes, then replay, so a refresh racing the
    /// navigation can neither apply against a half-built root nor lose its
    /// result policy to the navigation's default selection.
    var isNavigationLoadInFlight = false
    var navigationLoadID: UUID?
    var remoteExpansionRestoreTask: Task<Void, Never>?
    var isShutDown = false
    private(set) var qualificationRefreshRequestCount = 0
    private(set) var qualificationListingMutationCount = 0
    /// How long the last user-initiated refresh took, end to end.
    ///
    /// The timing trace is only observable with a debug stream attached, and
    /// streaming costs enough to distort what it measures. This carries the
    /// total through the state surface the tests already read, so the figure
    /// can be taken with nothing observing it.
    private(set) var qualificationLastRefreshMilliseconds: Double?

    /// Drags this list started and the last drop it handled, so a UI test can tell a drag
    /// that never began from a drop that was refused.
    var qualificationDragBeginCount = 0
    var qualificationLastDrop: String?

    func recordQualificationRefreshDuration(_ milliseconds: Double) {
        qualificationLastRefreshMilliseconds = milliseconds
    }

    func recordQualificationRefreshRequest() {
        qualificationRefreshRequestCount += 1
    }

    func recordQualificationListingMutation() {
        qualificationListingMutationCount += 1
    }

    var isSharedTopLevelView: Bool {
        currentICloudListingMode == .sharedTopLevel &&
            currentDirectory?.lastPathComponent == "com~apple~CloudDocs"
    }

    // Loading state
    var loadingSpinner: NSProgressIndicator?
    var loadingSpinnerPlate: SpinnerPlate?
    var errorOverlay: NSView?
    var remoteRefreshErrorBanner: NSView?
    var failedRemoteRefreshDirectory: Location?
    var remoteRefreshRecoveryTasks: [Location: Task<Void, Never>] = [:]
    var remoteRefreshRecoveryAttempts: [Location: Int] = [:]
    var failedLocalRefreshDirectory: Location?
    var quickLookPreviewItems: [DetoursQuickLookItem] = []
    /// Previews Detours renders itself are shown in this window rather than the system panel, which
    /// paints a blank white page before any document appears.
    var detoursPreviewWindow: DetoursPreviewWindowController?
    /// The file the Detours preview window is currently showing, as opposed to the generated
    /// document it draws. Handing that file to macOS is what View > Open in System Preview does.
    var detoursPreviewSourceURL: URL?
    var systemQuickLookFrame: NSRect?
    var quickLookGenerationTask: Task<Void, Never>?
    var quickLookRequestID = UUID()
    var quickLookPanelDelay: Task<Void, Never>?
    var quickLookPreviewGenerator: any DetoursPreviewGenerating = DetoursPreviewGenerator.shared
    var remoteQuickLookTask: Task<Void, Never>?
    var remoteQuickLookRequestLocation: Location?
    weak var remoteQuickLookProgressOverlay: NSView?
    var suppressLoadingSpinner = false

    // Injectable opening collaborators keep keyboard and menu entry-point tests from launching
    // external applications. Production leaves these nil and uses the normal UI and open paths.
    var openingConfirmationOverride: FileItemOpeningDispatcher.ConfirmationHandler?
    var openingActionOverride: FileItemOpeningDispatcher.ActionPerformer?
    var openingResultObserver: ((FileItemOpenBatchResult) -> Void)?
    var openWithLaunchOverride: ((OpenWithLaunch) -> Result<Void, Error>)?

    // Filter bar
    let filterBar = FilterBarView()
    var isFilterBarVisible = false
    var scrollViewTopConstraint: NSLayoutConstraint?
    var filterBarHeightConstraint: NSLayoutConstraint?
    static let filterBarHeight: CGFloat = 28
    let noMatchesLabel = NSTextField(labelWithString: "No names match this filter. Clear it to see all files.")

    // Tab-scoped undo manager (each tab has its own undo stack)
    private let tabUndoManager = OperationUndoManager()

    override var undoManager: UndoManager? {
        tabUndoManager
    }

    override func loadView() {
        view = NSView()
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        configureRefreshScheduler()

        setupScrollView()
        setupTableView()
        setupColumns()

        dataSource.outlineView = tableView
        dataSource.submitRowRefresh = { [weak self] item, columns in
            self?.refreshScheduler.submitRowRefresh(item: item, columns: columns)
        }
        dataSource.currentRefreshEpoch = { [weak self] in
            self?.refreshScheduler.epoch ?? 0
        }
        dataSource.currentRefreshGeneration = { [weak self] directory in
            self?.refreshScheduler.generation(for: directory) ?? 0
        }
        dataSource.currentPresentationGeneration = { [weak self] in
            self?.refreshScheduler.presentationGeneration ?? 0
        }
        dataSource.onGitAvailabilityChange = { [weak self] in
            self?.navigationDelegate?.fileListDidChangeSelection(userInitiated: false)
        }
        dataSource.notePresentationChange = { [weak self] in
            self?.refreshScheduler.notePresentationChange()
        }
        tableView.keyHandler = self
        tableView.contextMenuDelegate = self
        tableView.onActivate = { [weak self] in
            self?.navigationDelegate?.fileListDidBecomeActive()
        }
        tableView.onSelectionOriginChange = { [weak self] origin in
            self?.selectionOrigin = origin
        }
        if UITestEnvironment.recordsOpenedItems {
            openWithLaunchOverride = { launch in
                Result { try UITestEnvironment.recordOpenWithLaunch(launch) }
            }
            openingActionOverride = { item, _ in
                UITestEnvironment.recordOpenedItem(item.name)
                return .success(())
            }
        }
        renameController.delegate = self
        renameController.onSwitchPane = { [weak self] in
            self?.navigationDelegate?.fileListDidRequestSwitchPane()
        }
        setupDragDrop()

        // Wire up async loading callback for spinner
        dataSource.onLoadStarted = { [weak self] in
            self?.showLoadingIndicator()
        }
        // onLoadCompleted is set per-call in loadDirectory() to handle
        // expansion, selection, and watching after async load finishes

        refreshScheduler.activate()

        if let pendingDirectory {
            self.pendingDirectory = nil
            let mode = pendingICloudListingMode
            pendingICloudListingMode = nil
            loadDirectory(pendingDirectory, iCloudListingMode: mode)
        }

        // Observe selection changes to detect when this pane becomes active
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(tableViewSelectionDidChange(_:)),
            name: NSOutlineView.selectionDidChangeNotification,
            object: tableView
        )

        // Observe theme changes to reload table with new colors/fonts
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleThemeChange),
            name: ThemeManager.themeDidChange,
            object: nil
        )

        // Observe expansion changes for directory watching
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(outlineViewItemDidExpand(_:)),
            name: NSOutlineView.itemDidExpandNotification,
            object: tableView
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(outlineViewItemDidCollapse(_:)),
            name: NSOutlineView.itemDidCollapseNotification,
            object: tableView
        )

        // Observe settings changes to refresh when folder expansion is toggled
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSettingsChange),
            name: SettingsManager.settingsDidChange,
            object: nil
        )

        // A preview belongs to the file being browsed here, so it closes when Detours stops being
        // the active app instead of floating over the app the reader switched to. This runs before
        // AppKit hides deactivating panels, which would otherwise bring the system panel back on return.
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationWillResignActive(_:)),
            name: NSApplication.willResignActiveNotification,
            object: nil
        )
    }

    override func viewDidAppear() {
        super.viewDidAppear()

        if !hasLoadedDirectory, let currentDirectory {
            loadDirectory(currentDirectory)
        }
    }

    // MARK: - Keyboard Handling

    override func keyDown(with event: NSEvent) {
        if handleKeyDown(event) {
            return
        }
        super.keyDown(with: event)
    }

    // MARK: - First Responder

    override var acceptsFirstResponder: Bool { true }

    override func becomeFirstResponder() -> Bool {
        return tableView.becomeFirstResponder()
    }

    // MARK: - Quick Look Panel Control

    override func acceptsPreviewPanelControl(_ panel: QLPreviewPanel!) -> Bool {
        return true
    }

    override func beginPreviewPanelControl(_ panel: QLPreviewPanel!) {
        MainActor.assumeIsolated {
            panel.dataSource = self
            panel.delegate = self
        }
    }

    override func endPreviewPanelControl(_ panel: QLPreviewPanel!) {
        MainActor.assumeIsolated {
            panel.dataSource = nil
            panel.delegate = nil
            // A delayed handoff from the system panel must not cancel the new file.
            if detoursPreviewWindow?.isPresented != true { clearQuickLookPreviewState() }
        }
    }
}
