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
        delegate.terminationReplyOverride = { replies += 1 }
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
        delegate.terminationReplyOverride = { replies += 1 }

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
        delegate.terminationReplyOverride = { replies += 1 }

        XCTAssertEqual(delegate.applicationShouldTerminate(NSApplication.shared), .terminateLater)
        try await waitUntil { replies == 1 }
        await Task.yield()

        XCTAssertEqual(replies, 1)
        XCTAssertNil(delegate.pendingTerminationReply)
        XCTAssertNil(delegate.terminationTask)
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
        delegate.terminationReplyOverride = { replies += 1 }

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
