import XCTest
@testable import Detours

@MainActor
final class OperationFailureStatusTests: XCTestCase {
    func testSelectionAndNavigationClearBothErrorsWithoutInterruptingProgress() throws {
        let split = MainSplitViewController()
        split.loadViewIfNeeded()
        let root = try createTempDirectory()
        defer { cleanupTempDirectory(root) }
        let child = root.appendingPathComponent("child", isDirectory: true)
        try FileManager.default.createDirectory(at: child, withIntermediateDirectories: false)
        let left = split.leftPane
        let right = split.rightPane
        _ = left.createTab(at: root)
        _ = right.createTab(at: root)
        let actions: [() -> Void] = [
            { right.fileListDidChangeSelection(userInitiated: true) },
            { left.navigate(to: child) },
            { left.goBack() },
            { left.goForward() },
            { left.goUp() },
        ]
        for action in actions {
            for pane in [left, right] {
                pane.hideOperationProgress(completion: nil, error: "Extracting failed")
                XCTAssertEqual(pane.statusBar.mode, .error)
            }
            action()
            for pane in [left, right] {
                XCTAssertEqual(pane.statusBar.mode, .normal)
                XCTAssertNil(pane.statusBar.onProgressClick)
            }
        }
        left.statusBar.showPaused(message: "Waiting")
        right.statusBar.showError(message: "Failed")
        left.fileListDidChangeSelection(userInitiated: true)
        XCTAssertEqual(left.statusBar.mode, .paused)
        XCTAssertEqual(right.statusBar.mode, .normal)
    }

    func testStatusNamesTheFailureOnce() {
        let message = "“broken.zip” is damaged or is not an archive."
        let extraction = FileOperationError.archiveExtractionFailed(message)
        XCTAssertEqual(MainSplitViewController.failureStatus(verb: "Extracting", error: extraction), message)
        let creation = FileOperationError.unknown(FileOperationError.archiveProcessFailed("No space."))
        XCTAssertEqual(MainSplitViewController.failureStatus(verb: "Archiving", error: creation), "Couldn’t create the archive. Check the destination folder before trying again.")
        let partial = FileOperationError.partialFailure(succeeded: [], failed: [(FileManager.default.temporaryDirectory, extraction)])
        XCTAssertEqual(MainSplitViewController.failureStatus(verb: "Moving", error: partial), "Moving failed for 1 item.")
        let remote = RemoteOperationError.operation(action: .copy, item: "notes", host: "test", underlying: extraction)
        XCTAssertEqual(MainSplitViewController.failureStatus(verb: "Copying", error: remote), remote.summary)
        XCTAssertEqual(MainSplitViewController.failureStatus(verb: "Copying", error: FileOperationError.diskFull),
                       "The disk is full. Free up space and try again.")
    }
}

@MainActor
final class StatusBarProgressTests: XCTestCase {

    override func setUp() async throws {
        // Set a non-system theme to avoid NSApp.effectiveAppearance crash in test context
        SettingsManager.shared.theme = .light
    }

    // MARK: - StatusBarView Mode Tests

    func testNormalModeShowsStatsLabel() {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))
        XCTAssertEqual(statusBar.mode, .normal, "Should start in normal mode")

        // In normal mode, the main label should be visible
        let visibleLabels = statusBar.subviews.compactMap { $0 as? NSTextField }.filter { !$0.isHidden }
        XCTAssertFalse(visibleLabels.isEmpty, "Stats label should be visible in normal mode")
    }

    func testProgressModeShowsProgressViews() {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))
        let progress = makeProgress(.copy(sources: [testURL()], destination: testURL()), completed: 1, total: 3, bytesCompleted: 100, bytesTotal: 300)
        statusBar.showProgress(progress)

        XCTAssertEqual(statusBar.mode, .progress, "Should be in progress mode")

        let progressIndicator = statusBar.subviews.compactMap { $0 as? NSProgressIndicator }.first
        XCTAssertNotNil(progressIndicator, "Progress indicator should exist")
        XCTAssertFalse(progressIndicator?.isHidden ?? true, "Progress indicator should be visible")
    }

    func testProgressUpdatesSetsBarValue() {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))
        let progress1 = makeProgress(.copy(sources: [testURL()], destination: testURL()), completed: 0, total: 3, bytesCompleted: 0, bytesTotal: 1000)
        statusBar.showProgress(progress1)

        let progress2 = makeProgress(.copy(sources: [testURL()], destination: testURL()), completed: 1, total: 3, bytesCompleted: 500, bytesTotal: 1000)
        statusBar.updateProgress(progress2)

        let progressIndicator = statusBar.subviews.compactMap { $0 as? NSProgressIndicator }.first
        XCTAssertEqual(progressIndicator?.doubleValue ?? 0, 0.5, accuracy: 0.01, "Bar should be at 50%")
    }

    // MARK: - Progress Text Format

    func testProgressTextFormatBytes() {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))
        let sources = (0..<3).map { _ in testURL() }
        let progress = makeProgress(.copy(sources: sources, destination: testURL()), completed: 1, total: 3, bytesCompleted: 2_100_000_000, bytesTotal: 4_500_000_000)

        let text = statusBar.formatProgressText(progress)

        XCTAssertTrue(text.contains("Copying"), "Should contain verb 'Copying', got: \(text)")
        XCTAssertTrue(text.contains("3 items"), "Should contain item count, got: \(text)")
        XCTAssertTrue(text.contains("46%"), "Should contain percentage, got: \(text)")
    }

    func testProgressTextFormatItemCount() {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))
        let sources = (0..<3).map { _ in testURL() }
        let progress = makeProgress(.move(sources: sources, destination: testURL()), completed: 2, total: 5)

        let text = statusBar.formatProgressText(progress)

        XCTAssertTrue(text.contains("Moving"), "Should contain verb 'Moving', got: \(text)")
        XCTAssertTrue(text.contains("3 items"), "Should contain item count, got: \(text)")
        XCTAssertTrue(text.contains("2 of 5"), "Should contain progress count, got: \(text)")
    }

    func testProgressTextFormatIndeterminate() {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))
        let progress = makeProgress(.deleteImmediately(items: [testURL()]), completed: 0, total: 0)

        let text = statusBar.formatProgressText(progress)

        XCTAssertEqual(text, "Scanning...", "Should show 'Scanning...' for indeterminate progress")
    }

    // MARK: - Completion / Error / Normal

    func testCompletionRevertsToNormal() async throws {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))
        var expired = false
        statusBar.showCompletion(message: "Copied 3 files") { expired = true }
        XCTAssertEqual(statusBar.mode, .completion, "Should be in completion mode")
        try await Task.sleep(for: .milliseconds(3500))
        XCTAssertTrue(expired)

        XCTAssertEqual(statusBar.mode, .normal, "Should revert to normal after delay")
    }

    func testErrorPersistsUntilCleared() async throws {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))
        statusBar.showError(message: "Copy failed — Permission denied")
        XCTAssertEqual(statusBar.mode, .error, "Should be in error mode")

        try await Task.sleep(for: .seconds(1))
        XCTAssertEqual(statusBar.mode, .error, "Error should persist until explicitly cleared")

        statusBar.showNormal()
        XCTAssertEqual(statusBar.mode, .normal, "Should return to normal after showNormal()")
    }

    // MARK: - Transfer Speed Calculator

    func testTransferSpeedCalculatorRollingWindow() {
        let calculator = TransferSpeedCalculator()

        calculator.now = { 0 }
        calculator.addSample(bytesCompleted: 0)

        calculator.now = { 1 }
        calculator.addSample(bytesCompleted: 10_000_000)

        let speed = calculator.currentSpeed
        XCTAssertNotNil(speed, "Speed should be available after 1 second")
        if let speed {
            XCTAssertEqual(speed, 10_000_000, accuracy: 2_000_000, "Speed should be approximately 10 MB/s")
        }
    }

    func testTransferSpeedNilWhenInsufficientSamples() {
        let calculator = TransferSpeedCalculator()
        XCTAssertNil(calculator.currentSpeed, "Speed should be nil with no samples")

        calculator.addSample(bytesCompleted: 0)
        XCTAssertNil(calculator.currentSpeed, "Speed should be nil with only one sample")
    }

    func testTransferSpeedResetOnNewOperation() {
        let calculator = TransferSpeedCalculator()

        calculator.now = { 0 }
        calculator.addSample(bytesCompleted: 0)

        calculator.now = { 1 }
        calculator.addSample(bytesCompleted: 10_000_000)
        XCTAssertNotNil(calculator.currentSpeed, "Speed should be available")

        calculator.reset()
        XCTAssertNil(calculator.currentSpeed, "Speed should be nil after reset")
    }

    func testProgressTextDestinationShowsReceiving() {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))
        let progress = makeProgress(.copy(sources: [testURL()], destination: testURL()), completed: 1, total: 3, bytesCompleted: 100, bytesTotal: 300)
        statusBar.showProgress(progress, isDestination: true)

        let text = statusBar.formatProgressText(progress)
        XCTAssertTrue(text.contains("Receiving"), "Destination pane should show 'Receiving', got: \(text)")
        XCTAssertFalse(text.contains("Copying"), "Destination pane should NOT show 'Copying', got: \(text)")
    }

    func testProgressTextSourceShowsVerb() {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))
        let progress = makeProgress(.copy(sources: [testURL()], destination: testURL()), completed: 1, total: 3, bytesCompleted: 100, bytesTotal: 300)
        statusBar.showProgress(progress, isDestination: false)

        let text = statusBar.formatProgressText(progress)
        XCTAssertTrue(text.contains("Copying"), "Source pane should show 'Copying', got: \(text)")
    }

    func testProgressTextNoDestinationOperationIgnoresFlag() {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))
        // Delete has no destination — isDestination flag should be ignored
        let progress = makeProgress(.delete(items: [testURL()]), completed: 1, total: 3)
        statusBar.showProgress(progress, isDestination: true)

        let text = statusBar.formatProgressText(progress)
        XCTAssertTrue(text.contains("Trashing"), "Delete should show 'Trashing' even with isDestination=true, got: \(text)")
        XCTAssertFalse(text.contains("Receiving"), "Delete should NOT show 'Receiving', got: \(text)")
    }

    func testFormatSizeNoDecimalsForMB() {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))
        let sources = [testURL()]
        // 42.7 MB completed of 100 MB
        let progress = makeProgress(.copy(sources: sources, destination: testURL()), completed: 0, total: 1, bytesCompleted: 42_700_000, bytesTotal: 100_000_000)
        statusBar.showProgress(progress)

        let text = statusBar.formatProgressText(progress)
        // Should show "43 MB" not "42.7 MB"
        XCTAssertTrue(text.contains("43 MB"), "MB should have no decimals, got: \(text)")
        XCTAssertFalse(text.contains("42.7"), "Should not have decimals for MB, got: \(text)")
    }

    func testProgressTextShowsETA() {
        // Use updateProgress which feeds the speed calculator, then check text
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 600, height: 20))
        statusBar.speedCalculator.now = { 0 }
        let sources = [testURL()]
        let dest = testURL()
        let initial = makeProgress(.copy(sources: sources, destination: dest), completed: 0, total: 1, bytesCompleted: 0, bytesTotal: 5_000_000_000)
        statusBar.showProgress(initial)

        // Feed real progress updates with time gap for speed calculation
        let update1 = makeProgress(.copy(sources: sources, destination: dest), completed: 0, total: 1, bytesCompleted: 500_000_000, bytesTotal: 5_000_000_000)
        statusBar.updateProgress(update1)

        statusBar.speedCalculator.now = { 1 }
        let update2 = self.makeProgress(.copy(sources: sources, destination: dest), completed: 0, total: 1, bytesCompleted: 1_000_000_000, bytesTotal: 5_000_000_000)
        statusBar.updateProgress(update2)
        let text = statusBar.formatProgressText(update2)
        XCTAssertTrue(text.contains("left"), "Should show ETA when speed is available, got: \(text)")
    }

    func testThemeChangeUpdatesColors() {
        let statusBar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 400, height: 20))

        // Put status bar in error mode and verify it uses the error token
        statusBar.showError(message: "Error")
        let errorLabel = statusBar.subviews.compactMap { $0 as? NSTextField }.first { !$0.isHidden }
        XCTAssertEqual(errorLabel?.textColor, ThemeManager.shared.currentTheme.gitConflict, "Error text should use the error colour")

        // Switch to completion mode
        statusBar.showCompletion(message: "Done")
        let completionLabel = statusBar.subviews.compactMap { $0 as? NSTextField }.first { !$0.isHidden }
        let accentColor = ThemeManager.shared.currentTheme.accent
        XCTAssertEqual(completionLabel?.textColor, accentColor, "Completion text should use accent color")
    }

    // MARK: - Helpers

    private func testURL() -> URL {
        URL(fileURLWithPath: "/tmp/test-\(UUID().uuidString)")
    }

    private func makeProgress(
        _ operation: FileOperation,
        completed: Int,
        total: Int,
        bytesCompleted: Int64 = 0,
        bytesTotal: Int64 = 0
    ) -> FileOperationProgress {
        FileOperationProgress(
            operation: operation,
            currentItem: nil,
            completedCount: completed,
            totalCount: total,
            bytesCompleted: bytesCompleted,
            bytesTotal: bytesTotal
        )
    }
}
