import AppKit
import os.log

extension AppDelegate {
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard pendingTerminationReply == nil else { return .terminateLater }
        pendingTerminationReply = terminationReplyOverride ?? { sender.reply(toApplicationShouldTerminate: true) }
        terminationTask = Task { @MainActor [weak self] in
            guard let self else { return }
            async let remote: Void = disconnectForTermination()
            async let finder: Void = cleanupFinderForTermination()
            _ = await (remote, finder)
            completeTermination(timedOut: false)
        }
        terminationDeadlineTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do { try await Task.sleep(for: terminationTimeout) } catch { return }
            completeTermination(timedOut: true)
        }
        return .terminateLater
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
        reply()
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
