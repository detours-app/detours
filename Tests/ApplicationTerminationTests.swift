import AppKit
import XCTest
@testable import Detours

@MainActor
final class ApplicationTerminationTests: XCTestCase {
    func testRemoteCleanupCanUseMainActorAndReplyWithoutTimeout() async throws {
        let delegate = AppDelegate()
        var cleanedUp = false
        var replies = 0
        delegate.terminationCleanupOverride = {
            await Task.yield()
            cleanedUp = true
        }
        delegate.terminationReplyOverride = { _ in replies += 1 }
        let clock = ContinuousClock()
        let start = clock.now

        XCTAssertEqual(delegate.applicationShouldTerminate(NSApplication.shared), .terminateLater)
        try await waitUntil { replies == 1 }

        XCTAssertTrue(cleanedUp)
        XCTAssertLessThan(start.duration(to: clock.now), .seconds(1))
        XCTAssertNil(delegate.terminationDeadlineTask)
    }

    func testRepeatedQuitStartsCleanupOnce() async throws {
        let delegate = AppDelegate()
        var cleanupCount = 0
        var replies = 0
        delegate.terminationCleanupOverride = {
            cleanupCount += 1
            await Task.yield()
        }
        delegate.terminationReplyOverride = { _ in replies += 1 }

        XCTAssertEqual(delegate.applicationShouldTerminate(NSApplication.shared), .terminateLater)
        XCTAssertEqual(delegate.applicationShouldTerminate(NSApplication.shared), .terminateLater)
        try await waitUntil { replies == 1 }

        XCTAssertEqual(cleanupCount, 1)
        XCTAssertEqual(replies, 1)
    }

    func testStalledCleanupHitsDeadlineOnce() async throws {
        let delegate = AppDelegate()
        var replies = 0
        delegate.terminationTimeout = .milliseconds(25)
        delegate.terminationCleanupOverride = { try? await Task.sleep(for: .seconds(10)) }
        delegate.terminationReplyOverride = { _ in replies += 1 }

        XCTAssertEqual(delegate.applicationShouldTerminate(NSApplication.shared), .terminateLater)
        try await waitUntil { replies == 1 }
        await Task.yield()

        XCTAssertEqual(replies, 1)
        XCTAssertNil(delegate.pendingTerminationReply)
        XCTAssertNil(delegate.terminationTask)
    }

    func testStayingKeepsTheCopyAndDetoursRunning() async throws {
        let quit = QuitProbe(choices: [.stay])
        try await quit.request()
        XCTAssertEqual(quit.replies, [false])
        quit.isBusy = false
        for _ in 0..<20 { try await Task.sleep(for: .milliseconds(1)) }

        XCTAssertEqual([quit.stops, quit.quits, quit.carriedOn], [0, 0, 1])
    }

    func testFinishingLetsDetoursQuitOnceTheCopyIsDone() async throws {
        let quit = QuitProbe(choices: [.finish])
        try await quit.request()
        XCTAssertEqual(quit.replies, [false], "Detours stays usable until the copy is done")
        XCTAssertEqual(quit.quits, 0)
        quit.isBusy = false
        try await waitUntil { quit.quits == 1 }

        XCTAssertEqual(quit.stops, 0)
        try await quit.request()
        XCTAssertEqual(quit.replies, [false, true])
    }

    func testLoggingOutGoesOnAfterFinishingAndStopping() async throws {
        for choice in [FileWorkForQuit.Choice.finish, .stop] {
            let quit = QuitProbe(choices: [choice])
            quit.isSystemQuit = true
            quit.onAnswer = { [unowned quit] in quit.isBusy = false }
            try await quit.request()
            XCTAssertEqual(quit.replies, [true], "A cancelled reply would cancel the logout")
        }
    }

    func testLoggingOutSharesOneLimitForAllWaits() async throws {
        let quit = QuitProbe(choices: [.stop, .stop, .stop, .stop, .stop, .stop, .stop, .stop])
        quit.isSystemQuit = true
        quit.delegate.fileWorkForQuit.stopLimit = .milliseconds(40)
        quit.delegate.fileWorkForQuit.systemLimit = .milliseconds(100)
        let start = ContinuousClock.now
        try await quit.request()

        XCTAssertEqual(quit.replies, [false], "Work that is still running must not be cut off")
        XCTAssertLessThan(quit.questions, 5)
        XCTAssertTrue(quit.questionLimits.allSatisfy { limit in
            limit.map { $0 > .zero && $0 <= .milliseconds(100) } ?? false
        }, "Each question must close before macOS gives up")
        XCTAssertLessThan(start.duration(to: .now), .milliseconds(600))
        XCTAssertEqual(quit.carriedOn, 1)
    }

    func testCopyCountsFromTheRequestOn() async throws {
        let queue = FileOperationQueue.shared
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("QuitTests-\(UUID().uuidString)")
        let target = folder.appendingPathComponent("target")
        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = folder.appendingPathComponent("note.txt")
        try Data("text".utf8).write(to: source)
        var gaps = 0
        var isFinished = false
        let copy = Task { @MainActor in
            defer { isFinished = true }
            _ = try await queue.copy(items: [source], to: target)
        }
        try await waitUntil { queue.hasUnfinishedWork || isFinished }
        while !isFinished {
            if !queue.hasUnfinishedWork { gaps += 1 }
            await Task.yield()
        }
        try await copy.value

        XCTAssertEqual(gaps, 0)
        XCTAssertFalse(queue.hasUnfinishedWork)
    }

    func testStoppingNeverCutsOffWorkThatDoesNotEnd() async throws {
        let quit = QuitProbe(choices: [.stop, .stay])
        try await quit.request()

        XCTAssertEqual([quit.stops, quit.questions, quit.carriedOn], [1, 2, 1], "The question comes back instead of a forced end")
        XCTAssertEqual(quit.replies, [false])
    }

    func testQuickWorkEndsBeforeAnyQuestion() async throws {
        let quit = QuitProbe(choices: [.stay])
        quit.isQuick = true
        quit.endsAfterChecks = 3
        try await quit.request()
        XCTAssertEqual(quit.questions, 0)
        XCTAssertEqual(quit.replies, [true])
    }

    func testSlowQuickWorkAsksToo() async throws {
        let quit = QuitProbe(choices: [.stay])
        quit.isQuick = true
        try await quit.request()
        XCTAssertEqual(quit.questions, 1, "A replacement on a slow share must not be cut off")
        XCTAssertEqual(quit.replies, [false])
    }

    func testChangedMindStopsTheEarlierQuit() async throws {
        let quit = QuitProbe(choices: [.finish, .stay])
        try await quit.request()
        try await quit.request()
        quit.isBusy = false
        for _ in 0..<20 { try await Task.sleep(for: .milliseconds(1)) }

        XCTAssertEqual(quit.quits, 0)
    }

    /// The real queue must take new work again when the person decides to stay after a stop.
    func testQueueWorksAgainAfterStoppingAndStaying() async throws {
        let queue = FileOperationQueue.shared
        let real = FileWorkForQuit()
        queue.stopForQuit()
        do {
            try await queue.enqueue { XCTFail("Waiting work should be turned down") }
            XCTFail("Waiting work should be turned down")
        } catch FileOperationError.cancelled {}

        real.carryOn()
        var didRun = false
        try await queue.enqueue { didRun = true }
        XCTAssertTrue(didRun)
    }

    func testStopDuringPreparationStillStopsTheCopy() async throws {
        let queue = FileOperationQueue.shared
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("QuitTests-\(UUID().uuidString)")
        let target = folder.appendingPathComponent("target")
        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        let source = folder.appendingPathComponent("note.txt")
        try Data("text".utf8).write(to: source)
        queue.stopForQuit()
        defer {
            queue.carryOnAfterStop()
            try? FileManager.default.removeItem(at: folder)
        }

        // Called directly, as if the stop came after the queue had let the copy in.
        do {
            _ = try await queue.performCopy(items: [source], to: target)
            XCTFail("The copy should have been stopped")
        } catch FileOperationError.cancelled {}

        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: target.path), [])
    }

    @MainActor
    private final class QuitProbe {
        let delegate = AppDelegate()
        var choices: [FileWorkForQuit.Choice]
        var isBusy = true
        var isQuick = false
        var isSystemQuit = false
        var endsAfterChecks: Int?
        var onAnswer: () -> Void = {}
        var checks = 0
        var questions = 0
        var questionLimits: [Duration?] = []
        var stops = 0
        var carriedOn = 0
        var quits = 0
        var replies: [Bool] = []

        init(choices: [FileWorkForQuit.Choice]) {
            self.choices = choices
            delegate.terminationCleanupOverride = {}
            delegate.terminationReplyOverride = { [weak self] in self?.replies.append($0) }
            delegate.fileWorkForQuit = FileWorkForQuit(
                isRunning: { [unowned self] in
                    checks += 1
                    if let endsAfterChecks, checks > endsAfterChecks { isBusy = false }
                    return isBusy
                },
                isQuick: { [unowned self] in isQuick },
                stop: { [unowned self] in stops += 1 },
                carryOn: { [unowned self] in carriedOn += 1 },
                ask: { [unowned self] limit in
                    questions += 1
                    questionLimits.append(limit)
                    onAnswer()
                    return self.choices.removeFirst()
                },
                isSystemQuit: { [unowned self] in isSystemQuit },
                quit: { [unowned self] in quits += 1 },
                interval: .milliseconds(1),
                quickLimit: .milliseconds(30),
                stopLimit: .milliseconds(30),
                systemLimit: .milliseconds(30)
            )
        }

        func request() async throws {
            let before = replies.count
            XCTAssertEqual(delegate.applicationShouldTerminate(NSApplication.shared), .terminateLater)
            let deadline = ContinuousClock.now.advanced(by: .seconds(3))
            while replies.count == before, ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(1)) }
            XCTAssertEqual(replies.count, before + 1, "macOS needs exactly one answer")
        }
    }

    func testNoFinderRequestWithoutOpenedInfoWindows() async {
        let delegate = AppDelegate()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sleep")
        process.arguments = ["10"]
        let clock = ContinuousClock()
        let start = clock.now

        await delegate.closeFinderInfoWindows(using: process)

        XCTAssertLessThan(start.duration(to: clock.now), .seconds(1))
        XCTAssertFalse(process.isRunning)
        XCTAssertNil(delegate.finderCleanupProcess)
    }

    func testTargetedFinderCleanupScriptCompiles() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("Detours-Finder-Cleanup-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: directory) }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osacompile")
        process.arguments = ["-o", directory.appendingPathComponent("cleanup.scpt").path,
                             "-e", AppDelegate.closeFinderInfoScript]

        try process.run()
        process.waitUntilExit()

        XCTAssertEqual(process.terminationStatus, 0, "The exact Finder cleanup script must compile")
    }

    func testQuitDeadlineKillsStalledFinderChildWithoutBlockingMainActor() async throws {
        let delegate = AppDelegate()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sleep")
        process.arguments = ["10"]
        delegate.finderInfoURLs = [URL(fileURLWithPath: "/tmp/Detours-Info-Window.md")]
        delegate.terminationTimeout = .milliseconds(100)
        delegate.terminationCleanupOverride = {}
        delegate.terminationFinderCleanupOverride = { [weak delegate] in
            await delegate?.closeFinderInfoWindows(using: process)
        }
        var replies = 0
        delegate.terminationReplyOverride = { _ in replies += 1 }

        XCTAssertEqual(delegate.applicationShouldTerminate(NSApplication.shared), .terminateLater)
        try await waitUntil { process.isRunning }
        try await waitUntil { replies == 1 && !process.isRunning }
        await Task.yield()

        XCTAssertEqual(replies, 1)
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(1))
        while !condition(), clock.now < deadline {
            try await Task.sleep(for: .milliseconds(1))
        }
        XCTAssertTrue(condition(), "Termination work must progress without blocking the main actor")
    }
}
