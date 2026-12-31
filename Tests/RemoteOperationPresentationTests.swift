import AppKit
import RemoteOperationSupport
import XCTest
@testable import Detours

@MainActor
final class RemoteOperationPresentationTests: XCTestCase {
    override func setUp() async throws {
        FileOperationQueue.shared.resetRemoteQueueStateForTesting()
        SettingsManager.shared.theme = .light
    }

    override func tearDown() async throws {
        FileOperationQueue.shared.resetRemoteQueueStateForTesting()
    }

    func testMoveCountsOneSelectionInsteadOfTwoCommittedPhases() throws {
        let result = try move(copy: .committed, trash: .committed)
        XCTAssertEqual(result.selections.count, 1)
        XCTAssertEqual(result.summary, "“source” was moved.")
    }

    func testCommittedDestinationWithUnstartedSourceTrashReportsRetainedOriginal() throws {
        let result = try move(copy: .committed, trash: .notStarted)
        XCTAssertTrue(result.selections[0].retainedSource)
        XCTAssertEqual(result.summary, "Copied “source” but kept the original. Compare both copies before removing either one.")
        XCTAssertTrue(result.canUndo)
    }

    func testUnknownSourceDispositionNeverClaimsOriginalIsPresentOrOffersUndo() throws {
        let result = try move(copy: .committed, trash: .unknown)
        XCTAssertFalse(result.selections[0].retainedSource)
        XCTAssertTrue(result.needsCheck)
        XCTAssertFalse(result.canUndo)
        XCTAssertEqual(result.summary, "Copied “source”. Check whether the original is still there before moving it again.")
        XCTAssertTrue(result.status(result.snapshot.items[1]).contains("Couldn’t confirm"))
    }

    func testServerProgressUsesBothPaneWidths() throws {
        var result = presentation(try move(copy: .running, trash: .notStarted).snapshot, active: true)
        for width in [CGFloat(340), CGFloat(620)] {
            let bar = StatusBarView(frame: NSRect(x: 0, y: 0, width: width, height: 26))
            let parent = NSView(frame: bar.frame)
            parent.addSubview(bar)
            bar.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                bar.widthAnchor.constraint(equalToConstant: width),
                bar.heightAnchor.constraint(equalToConstant: 26),
                bar.leadingAnchor.constraint(equalTo: parent.leadingAnchor),
                bar.topAnchor.constraint(equalTo: parent.topAnchor)
            ])
            bar.update(itemCount: 123, selectedCount: 3, hiddenCount: 50, selectionSize: 42000,
                       availableSpace: 999999999, contextLabel: String(repeating: "host", count: 20))
            let name = width < 400 ? String(repeating: "upload", count: 10) + ".bin" : "upload.bin"
            result.transfer = .init(operation: result.id, name: name, total: 1_570_000_000, verb: "Copying", bytes: 412_000_000)
            bar.showRemoteResult(result)
            parent.layoutSubtreeIfNeeded()
            let stack = try XCTUnwrap(bar.subviews.compactMap { $0 as? NSStackView }.first)
            let fields = stack.arrangedSubviews.compactMap { $0 as? NSTextField }
            XCTAssertEqual(fields.map(\.stringValue).joined(), result.summary)
            XCTAssertFalse(stack.isHidden)
            let indicator = try XCTUnwrap(bar.subviews.compactMap { $0 as? NSProgressIndicator }.first)
            let cancel = try XCTUnwrap(bar.subviews.compactMap { $0 as? NSButton }.first)
            XCTAssertEqual(bar.bounds.width, width)
            XCTAssertLessThanOrEqual(cancel.frame.maxX, width)
            XCTAssertGreaterThanOrEqual(stack.frame.minX, 0)
            XCTAssertLessThanOrEqual(stack.frame.maxX, indicator.frame.minX)
            XCTAssertLessThanOrEqual(indicator.frame.maxX, cancel.frame.minX)
            for field in fields {
                if width < 400 && field.stringValue == name {
                    XCTAssertGreaterThan(field.frame.width, 8)
                    XCTAssertLessThan(field.frame.width, field.intrinsicContentSize.width)
                } else {
                    XCTAssertGreaterThanOrEqual(field.frame.width, field.intrinsicContentSize.width - 1)
                }
            }
            print("RESULT pane \(bar.bounds.width), text \(stack.frame), bar \(indicator.frame), Cancel \(cancel.frame)")
        }
    }

    func testServerCopyShowsFileBytesBarAndCancel() throws {
        var result = presentation(try move(copy: .running, trash: .notStarted).snapshot, active: true)
        result.transfer = .init(operation: result.id, name: "upload.bin", total: 1_500_000_000, verb: "Copying", bytes: 412_000_000)
        XCTAssertTrue(result.summary.contains("Copying upload.bin"))
        XCTAssertTrue(result.summary.contains("412"))
        let bar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 600, height: 22))
        bar.showRemoteResult(result)
        let indicator = try XCTUnwrap(bar.subviews.compactMap { $0 as? NSProgressIndicator }.first)
        XCTAssertFalse(indicator.isHidden)
        XCTAssertEqual(indicator.doubleValue, 412.0 / 1500, accuracy: 0.001)
        let button = try XCTUnwrap(bar.subviews.compactMap { $0 as? NSButton }.first { $0.title == "Cancel" })
        XCTAssertFalse(button.isHidden)
        result.transfer?.finishing = true
        bar.showRemoteResult(result)
        XCTAssertEqual(result.summary, "Finishing upload.bin")
        XCTAssertTrue(indicator.isIndeterminate)
        bar.showNormal()
        XCTAssertTrue(button.isHidden)
    }

    func testCancellationRemainsVisibleUntilFilesAndCleanupAreKnown() throws {
        var snapshot = try move(copy: .notStarted, trash: .notStarted).snapshot
        snapshot.record.requestCancellation()
        let active = presentation(snapshot, active: true)
        XCTAssertEqual(active.summary, "Cancelling. Checking what finished...")
        XCTAssertFalse(active.canCancel)
        XCTAssertEqual(presentation(snapshot).summary, "Cancelled. No files changed.")
        let bar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 600, height: 22))
        bar.showRemoteResult(presentation(snapshot))
        XCTAssertEqual(bar.mode, .notice)
        snapshot = try move(copy: .committed, trash: .unknown).snapshot
        snapshot.record.requestCancellation()
        XCTAssertFalse(presentation(snapshot).summary.contains("No files changed"))
    }

    func testDetailsStayBoundToTheirOperationAndRejectOlderRevisions() throws {
        let first = try move(copy: .committed, trash: .unknown)
        let model = RemoteResultModel(first)
        let second = try move(copy: .committed, trash: .committed)
        model.update(second)
        XCTAssertEqual(model.presentation.id, first.id)
        var newer = first.snapshot
        newer.revision += 1
        model.update(presentation(newer))
        model.update(first)
        XCTAssertEqual(model.presentation.snapshot.revision, newer.revision)
    }

    func testSkippedSelectionStaysNeutralUntilNavigation() throws {
        var snapshot = try move(copy: .committed, trash: .committed).snapshot
        let source = snapshot.items[0].result.intent.sources
        snapshot.selections?.append(.init(id: .init(operation: snapshot.record.operation, item: UUID()),
            action: .copy, sources: source, destination: nil, sourceObservations: [], conflict: .skip))
        let split = MainSplitViewController()
        split.loadViewIfNeeded()
        let pane = split.leftPane
        FileOperationQueue.shared.currentRemoteResultID = snapshot.record.operation
        pane.showRemoteResult(presentation(snapshot))
        pane.fileListDidChangeSelection(userInitiated: false)
        XCTAssertEqual(pane.statusBar.mode, .notice)
        pane.navigate(to: FileManager.default.temporaryDirectory)
        XCTAssertEqual(pane.statusBar.mode, .normal)
    }

    func testStatusBarUsesResultRatherThanRequestedItemCount() throws {
        let result = try move(copy: .committed, trash: .unknown)
        let bar = StatusBarView(frame: NSRect(x: 0, y: 0, width: 600, height: 22))
        bar.showRemoteResult(result)
        let labels = bar.subviews.compactMap { $0 as? NSTextField }.filter { !$0.isHidden }
        XCTAssertEqual(labels.map(\.stringValue), [result.summary])
        XCTAssertEqual(bar.mode, .error)
    }

    func testServerCompletionExpiresWithoutDiscardingDetailsOrUnconfirmedResults() async throws {
        let confirmed = try move(copy: .committed, trash: .committed)
        let uncertain = try move(copy: .committed, trash: .unknown)
        let split = MainSplitViewController()
        split.loadViewIfNeeded()
        let left = split.leftPane
        let right = split.rightPane
        FileOperationQueue.shared.currentRemoteResultID = confirmed.id
        left.showRemoteResult(confirmed)
        let details = OperationDetailPopover(result: confirmed)
        left.detailPopover = details
        right.statusBar.showRemoteResult(uncertain)
        XCTAssertEqual(left.statusBar.mode, .completion)
        try await Task.sleep(for: .milliseconds(3300))
        XCTAssertEqual(left.statusBar.mode, .normal)
        XCTAssertNil(left.remoteResultPresentation)
        XCTAssertNil(left.statusBar.onProgressClick)
        XCTAssertTrue(left.detailPopover === details)
        XCTAssertEqual(right.statusBar.mode, .error)
    }

    func testSelectionClearsBothServerResultsButLeavesActiveWorkVisible() throws {
        let result = try move(copy: .committed, trash: .committed)
        let split = MainSplitViewController()
        split.loadViewIfNeeded()
        FileOperationQueue.shared.currentRemoteResultID = result.id
        for pane in [split.leftPane, split.rightPane] {
            pane.showRemoteResult(result)
            XCTAssertEqual(pane.statusBar.mode, .completion)
        }
        split.rightPane.fileListDidChangeSelection(userInitiated: false)
        XCTAssertEqual(split.leftPane.statusBar.mode, .completion)
        split.rightPane.fileListDidChangeSelection(userInitiated: true)
        for pane in [split.leftPane, split.rightPane] {
            XCTAssertEqual(pane.statusBar.mode, .normal)
            XCTAssertNil(pane.remoteResultPresentation)
        }
        split.leftPane.showRemoteResult(presentation(result.snapshot, active: true))
        split.rightPane.fileListDidChangeSelection(userInitiated: true)
        XCTAssertEqual(split.leftPane.statusBar.mode, .paused)
    }

    func testCheckResultReadsActualLostCommitWithoutRepeatingMutation() async throws {
        let fixture = try await CoordinatorFixture(loss: .commit)
        defer { fixture.cleanup() }
        let coordinator = fixture.coordinator()
        let queue = FileOperationQueue.shared
        queue.acceptedCoordinator = coordinator
        let operation = fixture.intent.id.operation
        try await queue.beginRemoteResult(operation, coordinator: coordinator)
        let outcome = try await coordinator.perform(fixture.intent, hostID: fixture.hostID, work: .copy)
        XCTAssertEqual(outcome.outcome, .unknown)
        queue.receiveRemoteSnapshot(try await coordinator.snapshot(operation))
        queue.finishRemoteResult(operation)
        let before = await fixture.boundary.requests
        try await queue.checkRemoteResult(operation)
        let after = await fixture.boundary.requests
        XCTAssertEqual(Array(after.dropFirst(before.count)), [.status])
        let snapshot = try XCTUnwrap(queue.remoteOperationResults[operation])
        XCTAssertEqual(snapshot.items.map(\.outcome), [.committed])
        XCTAssertEqual(try Data(contentsOf: fixture.destination), fixture.bytes)
        _ = try await queue.undoAcceptedOperation(snapshot)
        XCTAssertFalse(queue.remotePresentation(snapshot).canUndo)
        let afterUndo = await fixture.boundary.requests
        do {
            _ = try await queue.undoAcceptedOperation(snapshot)
            XCTFail("Confirmed reversal must not be repeated")
        } catch {}
        let afterRepeatedUndo = await fixture.boundary.requests
        XCTAssertEqual(afterUndo, afterRepeatedUndo)
        let stale = RemoteOperationStore.Snapshot(operation: operation)
        queue.receiveRemoteSnapshot(stale)
        XCTAssertEqual(queue.remoteOperationResults[operation], snapshot)
    }

    func testDetailsExplainPreflightRefusalAndUseTheHostDisplayName() throws {
        var snapshot = try move(copy: .notStarted, trash: .notStarted).snapshot
        snapshot.items[0].preflightFailure = .sourceMissing
        let result = RemoteOperationPresentation(snapshot: snapshot, active: false,
            hostNames: [snapshot.items[0].hostID: "devtest"])
        XCTAssertEqual(result.hostName(snapshot.items[0]), "devtest")
        XCTAssertEqual(result.status(snapshot.items[0]), "Couldn’t find “source”. Refresh the folder and try again.")
        XCTAssertFalse(result.selections[0].completed)
    }

    func testByteExactUndecodablePathIsNotSilentlyReplaced() {
        let location = OperationLocation(account: account, path: .unix(Data([47, 255])))
        XCTAssertEqual(RemoteOperationPresentation.displayPath(location), "Name unavailable")
        XCTAssertEqual(RemoteOperationPresentation.path(location), "\\x2f\\xff")
    }

    func testDetailsIncludeSavedFailureReasonWithoutLosingUnchangedOutcome() throws {
        var snapshot = try move(copy: .notStarted, trash: .notStarted).snapshot
        let intent = snapshot.items[1].result.intent
        snapshot.items[1] = try item(intent, outcome: .failedUnchanged, failure: "The volume's Trash folder is not writable.")
        let saved = try JSONDecoder().decode(RemoteOperationStore.Snapshot.self, from: JSONEncoder().encode(snapshot))
        XCTAssertEqual(presentation(saved).status(saved.items[1]),
                       "Couldn’t move “source” to the Trash because this drive’s Trash doesn’t accept files. The original is still in place.")
    }

    func testDetailsNeverShowCodeWordsRecordedByAHost() throws {
        var snapshot = try move(copy: .notStarted, trash: .notStarted).snapshot
        let intent = snapshot.items[1].result.intent
        snapshot.items[1] = try item(intent, outcome: .failedUnchanged, failure: "incompleteTransfer")
        XCTAssertEqual(presentation(snapshot).status(snapshot.items[1]),
                       "Couldn’t move “source” to the Trash because the transfer stopped early. "
                           + "Check the connection and try again.")

        let contract: [OperationContractError] = [
            .identityMismatch, .intentMismatch, .incompatibleSchema, .epochMismatch,
            .conflictingRevision, .invalidReceipt, .cancelled, .incompleteTransfer,
        ]
        let filesystem: [OperationFilesystemError] = [
            .invalidPath, .system(ENOSPC), .system(9_999), .unsupported, .identityChanged, .unexpectedContents,
        ]
        for word in contract.map({ String(describing: $0) }) + filesystem.map({ String(describing: $0) }) {
            let reason = RemoteOperationPresentation.reason(word)
            XCTAssertNotEqual(reason, word, "The code word reached the user")
            XCTAssertTrue(reason.contains(" "), reason)
            XCTAssertTrue(reason.hasSuffix("."), reason)
        }
        XCTAssertEqual(RemoteOperationPresentation.reason("system(\(ENOSPC))"), "The disk is full. Free up space and try again.")
    }

    func testUnknownResultKeepsUncertaintyWhenRecordedFailureIsShown() throws {
        var snapshot = try move(copy: .notStarted, trash: .notStarted).snapshot
        let intent = snapshot.items[1].result.intent
        snapshot.items[1] = try item(intent, outcome: .unknown, failure: "The connection closed while moving the file.")
        let result = presentation(snapshot)
        let message = result.status(snapshot.items[1])
        XCTAssertTrue(message.contains("Couldn’t confirm whether “source” was moved to Trash"))
        XCTAssertTrue(message.contains("Check the files before trying again."))
        XCTAssertFalse(message.contains("No files changed"))
        XCTAssertFalse(result.canUndo)
        XCTAssertTrue(result.needsCheck)
    }

    private let account = OperationAccount(hostIdentity: "verified-host", accountIdentity: "user")

    private func move(copy: OperationOutcome, trash: OperationOutcome) throws -> RemoteOperationPresentation {
        let operation = UUID()
        let source = OperationLocation(account: account, path: .unix(Data("/source".utf8)))
        let destination = OperationLocation(account: account, path: .windows("C:\\destination"))
        let copyIntent = OperationIntent(id: .init(operation: operation, item: UUID()), action: .copy,
            sources: [source], destination: destination, sourceObservations: [], conflict: .createNew)
        let trashIntent = OperationIntent(id: .init(operation: operation, item: UUID()), action: .trash,
            sources: [source], destination: nil, sourceObservations: [], conflict: .createNew)
        var snapshot = RemoteOperationStore.Snapshot(operation: operation)
        snapshot.items = [try item(copyIntent, outcome: copy), try item(trashIntent, outcome: trash)]
        snapshot.items[1].requiresVerified = [copyIntent.id]
        for intent in [copyIntent, trashIntent] { try snapshot.record.accept(intent) }
        snapshot.selections = [.init(id: .init(operation: operation, item: UUID()), action: .move,
            sources: [source], destination: destination, sourceObservations: [], conflict: .createNew,
            children: [copyIntent.id, trashIntent.id])]
        return presentation(snapshot)
    }

    private func item(_ intent: OperationIntent, outcome: OperationOutcome, failure: String? = nil) throws -> RemoteOperationStore.Item {
        let epoch = UUID()
        var reducer = OperationOutcomeReducer(intent: intent, account: account, epoch: epoch, intentDigest: "digest")
        if outcome != .notStarted {
            try reducer.markSubmitted()
            let observation = OperationObservation(identity: .init(volume: Data([1]), object: Data([2])), kind: .file,
                version: Data([3]), byteCount: 0, sha256: nil, linkTarget: nil)
            let effects = intent.destination.map { [OperationEffect(location: $0, observation: observation)] } ?? []
            try reducer.receive(.init(id: intent.id, account: account, epoch: epoch, intentDigest: "digest", revision: 1,
                phase: .terminal, outcome: outcome, effects: outcome == .committed ? effects : [],
                contentVerified: outcome == .committed, failure: failure))
        }
        return .init(hostID: UUID(), result: reducer)
    }

    private func presentation(_ snapshot: RemoteOperationStore.Snapshot, active: Bool = false) -> RemoteOperationPresentation {
        .init(snapshot: snapshot, active: active, hostNames: [:])
    }
}
