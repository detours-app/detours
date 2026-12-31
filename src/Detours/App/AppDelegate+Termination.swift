import AppKit
import os.log

extension AppDelegate {
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard pendingTerminationReply == nil else { return .terminateLater }
        if AppUpdater.shared?.postponesTermination() == true { return .terminateCancel }
        pendingTerminationReply = terminationReplyOverride ?? { sender.reply(toApplicationShouldTerminate: $0) }
        let isSystemQuit = fileWorkForQuit.isSystemQuit()
        terminationTask = Task { @MainActor [weak self] in
            guard let self else { return }
            guard await settleFileWork(isSystemQuit: isSystemQuit) else {
                let reply = pendingTerminationReply
                pendingTerminationReply = nil
                terminationTask = nil
                reply?(false)
                return
            }
            startTerminationDeadline()
            async let remote: Void = disconnectForTermination()
            async let finder: Void = cleanupFinderForTermination()
            _ = await (remote, finder)
            completeTermination(timedOut: false)
        }
        return .terminateLater
    }

    /// Limits the farewell to servers and Finder only. File work has its own rules above.
    private func startTerminationDeadline() {
        terminationDeadlineTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do { try await Task.sleep(for: terminationTimeout) } catch { return }
            completeTermination(timedOut: true)
        }
    }

    /// Returns once no file work is left, or false when Detours stays open for now.
    /// Detours never ends in the middle of a file change.
    private func settleFileWork(isSystemQuit: Bool) async -> Bool {
        quitTask?.cancel()
        quitTask = nil
        let work = fileWorkForQuit
        // macOS gives up on logging out after two minutes, so all waits and questions share one limit.
        let systemDeadline = isSystemQuit ? ContinuousClock.now.advanced(by: work.systemLimit) : nil
        if work.isQuick() { _ = await work.isOver(within: work.quickLimit) }
        while work.isRunning() {
            let questionTime = systemDeadline.map { ContinuousClock.now.duration(to: $0) }
            if let questionTime, questionTime <= .zero { return stayOpen(work) }
            let choice = await work.ask(questionTime)
            let systemTime = systemDeadline.map { ContinuousClock.now.duration(to: $0) }
            if let systemTime, systemTime <= .zero { return stayOpen(work) }
            switch choice {
            case .stop:
                work.stop()
                if await work.isOver(within: min(work.stopLimit, systemTime ?? work.stopLimit)) { return true }
            case .finish:
                if let systemTime {
                    if await work.isOver(within: systemTime) { return true }
                    return stayOpen(work)
                }
                quitTask = Task { @MainActor in
                    if await work.isOver(within: nil) { work.quit() }
                }
                return stayOpen(work)
            case .stay:
                return stayOpen(work)
            }
        }
        return true
    }

    /// Closing the last window also asks to quit, so bring it back.
    private func stayOpen(_ work: FileWorkForQuit) -> Bool {
        work.carryOn()
        mainWindowController?.showWindow(nil)
        return false
    }

    private func disconnectForTermination() async {
        if let cleanup = terminationCleanupOverride {
            await cleanup()
        } else {
            await RemoteConnectionRegistry.shared.disconnectAll()
        }
    }

    private func cleanupFinderForTermination() async {
        if let cleanup = terminationFinderCleanupOverride {
            await cleanup()
        } else {
            await closeFinderInfoWindows()
        }
    }

    private func completeTermination(timedOut: Bool) {
        guard let reply = pendingTerminationReply else { return }
        pendingTerminationReply = nil
        if timedOut {
            os_log(.error, "Application quit cleanup exceeded its deadline")
        }
        terminationDeadlineTask?.cancel()
        terminationDeadlineTask = nil
        terminationTask?.cancel()
        terminationTask = nil
        if let process = finderCleanupProcess, process.isRunning {
            kill(process.processIdentifier, SIGKILL)
        }
        reply(true)
    }

    func closeFinderInfoWindows(using suppliedProcess: Process? = nil) async {
        guard !finderInfoURLs.isEmpty, !Task.isCancelled else { return }
        let process = suppliedProcess ?? Process()
        if suppliedProcess == nil {
            process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            process.arguments = ["-e", Self.closeFinderInfoScript] + finderInfoURLs.map(\.path).sorted()
        }
        finderCleanupProcess = process
        await withCheckedContinuation { continuation in
            process.terminationHandler = { [weak self] child in
                Task { @MainActor in
                    if child.terminationStatus != 0 {
                        os_log(.error, "Finder Get Info cleanup exited with status %d", child.terminationStatus)
                    }
                    self?.finderCleanupProcess = nil
                    continuation.resume()
                }
            }
            do {
                try process.run()
            } catch {
                finderCleanupProcess = nil
                os_log(.error, "Could not start Finder Get Info cleanup: %{public}@", error.localizedDescription)
                continuation.resume()
            }
        }
    }

    static let closeFinderInfoScript = """
        on run filePaths
            tell application "Finder"
                repeat with filePath in filePaths
                    try
                        close information window of (POSIX file (contents of filePath) as alias)
                    on error errorMessage number errorNumber
                        if errorNumber is not -1728 and errorNumber is not -43 then
                            error errorMessage number errorNumber
                        end if
                    end try
                end repeat
            end tell
        end run
        """
}
