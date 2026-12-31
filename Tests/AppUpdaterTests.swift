import Sparkle
import XCTest
@testable import Detours

@MainActor
final class AppUpdaterTests: XCTestCase {
    func testRestartGoesAheadWhenNothingRuns() {
        let hold = UpdateRestartHold { false }
        var restarts = 0

        XCTAssertFalse(hold.hold { restarts += 1 })
        XCTAssertEqual(restarts, 0, "The updater restarts by itself when it is not held back")
    }

    func testRestartWaitsForFileWorkAndRunsOnce() async throws {
        var checks = 0
        var isBusy = true
        var restarts = 0
        let hold = UpdateRestartHold(interval: .milliseconds(1)) {
            checks += 1
            return isBusy
        }

        XCTAssertTrue(hold.hold { restarts += 1 })
        XCTAssertTrue(hold.hold { restarts += 1 }, "A second request replaces the first")
        try await waitUntil { checks > 5 }
        XCTAssertEqual(restarts, 0)
        isBusy = false
        try await waitUntil { restarts > 0 }

        XCTAssertEqual(restarts, 1)
        XCTAssertFalse(hold.hold { restarts += 1 })
        XCTAssertEqual(restarts, 1)
    }

    func testOnlyAnUpdateHoldsBackQuitting() async throws {
        var isBusy = true
        var quits = 0
        let updater = AppUpdater(
            restart: UpdateRestartHold(interval: .milliseconds(1)) { isBusy },
            quit: { quits += 1 }
        )

        XCTAssertFalse(updater.postponesTermination(), "A person can always quit")
        updater.isRestarting = true
        XCTAssertTrue(updater.postponesTermination())
        isBusy = false
        try await waitUntil { quits == 1 }
        XCTAssertFalse(updater.postponesTermination())
    }

    func testFailedInstallationForgetsTheRestart() async throws {
        var checks = 0
        var isBusy = true
        var quits = 0
        let updater = AppUpdater(
            restart: UpdateRestartHold(interval: .milliseconds(1)) {
                checks += 1
                return isBusy
            },
            quit: { quits += 1 }
        )
        updater.isRestarting = true
        XCTAssertTrue(updater.postponesTermination())
        try await waitUntil { checks > 2 }

        updater.cancelRestart()
        isBusy = false
        let checksAtCancel = checks
        for _ in 0..<20 { try await Task.sleep(for: .milliseconds(1)) }

        XCTAssertEqual(quits, 0)
        XCTAssertEqual(checks, checksAtCancel, "Nothing should wait for the file work any more")
        isBusy = true
        XCTAssertFalse(updater.postponesTermination())
    }

    /// A replaced file is already in the Trash while the new one is not yet in place.
    func testQuickReplacementCountsAsUnfinishedFromStartToEnd() async throws {
        let queue = FileOperationQueue.shared
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("AppUpdaterTests-\(UUID().uuidString)")
        let source = folder.appendingPathComponent("source/note.txt")
        let target = folder.appendingPathComponent("target")
        for directory in [source.deletingLastPathComponent(), target] {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        try Data("new".utf8).write(to: source)
        try Data("old".utf8).write(to: target.appendingPathComponent("note.txt"))
        queue.conflictChoiceOverrideForTesting = .replace
        queue.forceLocalDisplacementFallbackForTesting = true
        defer {
            queue.conflictChoiceOverrideForTesting = nil
            queue.forceLocalDisplacementFallbackForTesting = false
            try? FileManager.default.removeItem(at: folder)
        }
        XCTAssertFalse(queue.hasUnfinishedWork)

        var gaps = 0
        var isFinished = false
        let copy = Task { @MainActor in
            defer { isFinished = true }
            _ = try await queue.performFastCopy(items: [source], to: target, undoManager: nil)
        }
        try await waitUntil { queue.hasUnfinishedWork || isFinished }
        while !isFinished {
            if !queue.hasUnfinishedWork { gaps += 1 }
            await Task.yield()
        }
        try await copy.value

        XCTAssertEqual(gaps, 0)
        XCTAssertFalse(queue.hasUnfinishedWork)
        XCTAssertEqual(try String(contentsOf: target.appendingPathComponent("note.txt"), encoding: .utf8), "new")
    }

    func testFailedUpdatesAreExplained() {
        func sparkle(_ code: SUError, cause: NSError? = nil) -> NSError {
            var info: [String: Any] = [NSLocalizedDescriptionKey: "An error occurred while retrieving update information."]
            info[NSUnderlyingErrorKey] = cause
            return NSError(domain: SUSparkleErrorDomain, code: Int(code.rawValue), userInfo: info)
        }
        let offline = NSError(domain: NSURLErrorDomain, code: NSURLErrorNotConnectedToInternet)
        let full = NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC))
        let refused = NSError(domain: NSURLErrorDomain, code: NSURLErrorServerCertificateUntrusted)
        let cases: [(NSError, UpdateProblem.Step, String, String)] = [
            (sparkle(.noPublicDSAFoundError), .starting, "couldn’t check for updates", "Download it again"),
            (sparkle(.downloadError, cause: offline), .checking, "couldn’t check for updates", "internet connection"),
            (sparkle(.downloadError, cause: sparkle(.downloadError)), .checking, "couldn’t check for updates", "list of new versions"),
            (sparkle(.downloadError, cause: refused), .checking, "couldn’t check for updates", "list of new versions"),
            (sparkle(.appcastParseError, cause: sparkle(.validationError)), .checking, "couldn’t check for updates", "list of new versions"),
            (sparkle(.downloadError, cause: offline), .downloading, "couldn’t download", "internet connection"),
            (sparkle(.downloadError), .downloading, "couldn’t download", "download isn’t available"),
            (sparkle(.downloadError, cause: full), .downloading, "couldn’t download", "Free up space"),
            (sparkle(.validationError), .downloading, "didn’t install", "damaged"),
            (sparkle(.installationError, cause: sparkle(.signatureError)), .downloading, "didn’t install", "damaged"),
            (sparkle(.installationWriteNoPermissionError), .downloading, "couldn’t install", "permission"),
            (sparkle(.installationError), .downloading, "couldn’t install", "Quit Detours"),
            (sparkle(.installationError), .checking, "couldn’t install", "Quit Detours"),
            (sparkle(.runningFromDiskImageError), .checking, "can’t update itself", "Applications folder")
        ]
        for (error, step, title, advice) in cases {
            let problem = UpdateProblem(error, during: step)
            XCTAssertTrue(problem.title.contains(title), problem.title)
            XCTAssertTrue(problem.advice.contains(advice), problem.advice)
            XCTAssertFalse(problem.advice.contains("error"), problem.advice)
        }
    }

    func testUITestSessionsStartWithoutUpdater() {
        setenv("DETOURS_UI_TEST_ROOT", "/tmp/detours-updater-test", 1)
        defer { unsetenv("DETOURS_UI_TEST_ROOT") }
        AppUpdater.start()
        XCTAssertNil(AppUpdater.shared)
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(5))
        while !condition(), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(1)) }
        XCTAssertTrue(condition(), "The expected state never came")
    }
}
