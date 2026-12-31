import AppKit
import Sparkle

/// Finds and installs new versions of Detours through Sparkle, whose standard windows
/// ask for permission and show what changed.
@MainActor
final class AppUpdater: NSObject {
    private(set) static var shared: AppUpdater?

    private(set) var updater: SPUUpdater?
    private var startError: Error?
    private let restart: UpdateRestartHold
    private let quit: () -> Void
    private weak var waitingSheet: NSWindow?
    var isRestarting = false

    /// An updater that didn't start stays available in the menu, so that it can say so.
    var canCheckForUpdates: Bool { startError != nil || updater?.canCheckForUpdates ?? false }

    init(
        restart: UpdateRestartHold = UpdateRestartHold { FileOperationQueue.shared.hasUnfinishedWork },
        quit: @escaping () -> Void = { NSApplication.shared.terminateFromRunLoop() }
    ) {
        self.restart = restart
        self.quit = quit
    }

    static func start() {
        guard shared == nil, !UITestEnvironment.isEnabled else { return }
        let instance = AppUpdater()
        shared = instance
        let updater = SPUUpdater(
            hostBundle: .main,
            applicationBundle: .main,
            userDriver: UpdateUserDriver(hostBundle: .main, delegate: nil),
            delegate: instance
        )
        instance.updater = updater
        do {
            try updater.start()
        } catch {
            instance.startError = error
        }
    }

    func checkForUpdates() {
        if let startError {
            UpdateProblem(startError, during: .starting).show()
        } else {
            updater?.checkForUpdates()
        }
    }

    /// Sparkle does not ask to postpone every restart, so quitting for one checks again.
    /// Quitting without an update is never held back.
    func postponesTermination() -> Bool {
        isRestarting && holdRestart(quit)
    }

    /// An installation that failed must not make Detours quit later.
    func cancelRestart() {
        isRestarting = false
        restart.cancel()
        hideWaitingMessage()
    }

    private func holdRestart(_ action: @escaping () -> Void) -> Bool {
        let isHeld = restart.hold { [weak self] in
            self?.hideWaitingMessage()
            action()
        }
        if isHeld { showWaitingMessage() }
        return isHeld
    }

    private func showWaitingMessage() {
        guard let window = (NSApplication.shared.delegate as? AppDelegate)?.mainWindowController?.window,
              window.attachedSheet == nil else { return }
        let alert = NSAlert()
        alert.messageText = "Detours is still working on your files"
        alert.informativeText = "It restarts with the new version as soon as that is finished."
        alert.beginSheetModal(for: window)
        waitingSheet = alert.window
    }

    private func hideWaitingMessage() {
        guard let sheet = waitingSheet, let parent = sheet.sheetParent else { return }
        parent.endSheet(sheet)
    }
}

extension AppUpdater: SPUUpdaterDelegate {
    func updater(
        _ updater: SPUUpdater,
        shouldPostponeRelaunchForUpdate item: SUAppcastItem,
        untilInvokingBlock installHandler: @escaping () -> Void
    ) -> Bool {
        holdRestart(installHandler)
    }

    func updaterWillRelaunchApplication(_ updater: SPUUpdater) {
        isRestarting = true
    }

    func updater(_ updater: SPUUpdater, didAbortWithError error: Error) {
        cancelRestart()
    }
}

/// Keeps an update's restart back until the file work is done, then runs it once.
@MainActor
final class UpdateRestartHold {
    private let isBusy: () -> Bool
    private let interval: Duration
    private var task: Task<Void, Never>?
    private var pending: (() -> Void)?

    init(interval: Duration = .milliseconds(500), isBusy: @escaping () -> Bool) {
        self.interval = interval
        self.isBusy = isBusy
    }

    /// Returns false when nothing is running, so the restart can go ahead at once.
    func hold(_ restart: @escaping () -> Void) -> Bool {
        guard isBusy() else { return false }
        pending = restart
        guard task == nil else { return true }
        task = Task { [weak self] in
            while let self, !Task.isCancelled, self.isBusy() {
                do { try await Task.sleep(for: self.interval) } catch { return }
            }
            guard !Task.isCancelled else { return }
            self?.release()
        }
        return true
    }

    func cancel() {
        task?.cancel()
        task = nil
        pending = nil
    }

    private func release() {
        task = nil
        let restart = pending
        pending = nil
        restart?()
    }
}
