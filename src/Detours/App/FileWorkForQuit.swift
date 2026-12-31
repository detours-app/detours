import AppKit

/// What quitting needs to know about running file work, and the question that goes with it.
@MainActor
struct FileWorkForQuit {
    enum Choice { case finish, stop, stay }

    var isRunning: () -> Bool = { FileOperationQueue.shared.hasUnfinishedWork }
    /// Small changes are usually over before anyone could read a question.
    var isQuick: () -> Bool = { !FileOperationQueue.shared.hasQueuedWork }
    /// Removing a large half-finished copy can take some seconds. Detours does that out of sight.
    var stop: () -> Void = {
        FileOperationQueue.shared.stopForQuit()
        NSApp.hide(nil)
    }
    /// Detours stays open after all, so later work must not be turned down.
    var carryOn: () -> Void = {
        FileOperationQueue.shared.carryOnAfterStop()
        NSApplication.shared.unhide(nil)
    }
    /// Without an answer in the given time, Detours stays open.
    var ask: (Duration?) async -> Choice = { await FileWorkForQuit.showQuestion(closingAfter: $0) }
    /// Logging out, restarting and shutting down say why they ask Detours to quit.
    var isSystemQuit: () -> Bool = {
        NSAppleEventManager.shared().currentAppleEvent?.attributeDescriptor(forKeyword: AEKeyword(0x7768_793F)) != nil
    }
    var quit: () -> Void = { NSApplication.shared.terminateFromRunLoop() }
    var interval: Duration = .milliseconds(200)
    var quickLimit: Duration = .seconds(1)
    var stopLimit: Duration = .seconds(60)
    var systemLimit: Duration = .seconds(100)

    /// Waits until no file work is left. Returns false when the limit passes or the wait is cancelled.
    func isOver(within limit: Duration?) async -> Bool {
        let deadline = limit.map { ContinuousClock.now.advanced(by: $0) }
        while isRunning() {
            if let deadline, ContinuousClock.now >= deadline { return false }
            do { try await Task.sleep(for: interval) } catch { return false }
        }
        return !Task.isCancelled
    }

    /// Runs from the run loop. Shown from a task on the main queue, the question would hold up the file work.
    private static func showQuestion(closingAfter limit: Duration?) async -> Choice {
        await withCheckedContinuation { continuation in
            RunLoop.main.perform(inModes: [.common]) {
                MainActor.assumeIsolated { continuation.resume(returning: runAlert(closingAfter: limit)) }
            }
        }
    }

    private static func runAlert(closingAfter limit: Duration?) -> Choice {
        var timer: Timer?
        defer { timer?.invalidate() }
        if let limit {
            let closing = Timer(timeInterval: limit / .seconds(1), repeats: false) { _ in
                MainActor.assumeIsolated { NSApp.abortModal() }
            }
            RunLoop.main.add(closing, forMode: .common)
            timer = closing
        }
        NSApp.unhide(nil)
        let alert = NSAlert()
        alert.messageText = "Detours is still working on your files"
        alert.informativeText = "Finish, Then Quit lets the work finish. Stop and Quit stops the remaining work. Stopping may leave some changes in place."
        alert.addButton(withTitle: "Finish, Then Quit")
        alert.addButton(withTitle: "Stop and Quit")
        alert.addButton(withTitle: "Don\u{2019}t Quit").keyEquivalent = "\u{1b}"
        switch alert.runModal() {
        case .alertFirstButtonReturn: return .finish
        case .alertSecondButtonReturn: return .stop
        default: return .stay
        }
    }
}

extension NSApplication {
    /// Quitting waits in a run loop for tasks on the main queue. Asked from such a task, it would wait for itself.
    func terminateFromRunLoop() {
        RunLoop.main.perform(inModes: [.common]) {
            MainActor.assumeIsolated { NSApplication.shared.terminate(nil) }
        }
    }
}
