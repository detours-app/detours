import AppKit
import XCTest
@testable import Detours

@MainActor
final class OperationUndoManagerTests: XCTestCase {
    private enum ReverseError: Error { case refused }

    func testPendingLocalChangeCannotUndoAnEarlierRenameOnFailureOrSuccess() async throws {
        let root = try createTempDirectory()
        defer { cleanupTempDirectory(root) }
        let source = try createTestFile(in: root, name: "first")
        let history = OperationUndoManager()
        let queue = FileOperationQueue.shared
        let second = try await queue.rename(item: .local(source), to: "second", undoManager: history)
        await OperationUndoManager.tracking(history) { history.undo() }
        XCTAssertTrue(FileManager.default.fileExists(atPath: second.path))
        let deletion = Task { try await queue.delete(items: [second], undoManager: history) }
        let deadline = ContinuousClock.now.advanced(by: .seconds(2))
        while history.undoMenuItemTitle != "Undo" && ContinuousClock.now < deadline { await Task.yield() }
        XCTAssertEqual(history.undoMenuItemTitle, "Undo")
        history.undo()
        try await deletion.value
        try await XCTUnwrap(history.lastExecution).value
        XCTAssertTrue(FileManager.default.fileExists(atPath: second.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: source.path))
    }

    func testNativeGroupDrainsAllReversalsBeforeReturningFailure() async throws {
        let manager = OperationUndoManager()
        manager.groupsByEvent = false
        let queue = FileOperationQueue.shared
        let started = expectation(description: "Second reversal started")
        let (stream, release) = AsyncStream<Void>.makeStream()
        var drained = false
        manager.beginUndoGrouping()
        manager.registerUndo(withTarget: queue) { target in
            target.performAsyncUndo(using: manager) {
                started.fulfill()
                for await _ in stream { break }
                drained = true
            }
        }
        manager.registerUndo(withTarget: queue) { target in
            target.performAsyncUndo(using: manager) { throw ReverseError.refused }
        }
        manager.endUndoGrouping()

        manager.undo()
        let execution = try XCTUnwrap(manager.lastExecution)
        var finished = false
        let waiter = Task { @MainActor in
            do { try await execution.value; XCTFail("Failed reversal returned success") } catch ReverseError.refused {} catch { XCTFail("Unexpected error \(error)") }
            XCTAssertTrue(drained, "A failed group must wait for its other reversal")
            finished = true
        }
        await fulfillment(of: [started], timeout: 2)
        await Task.yield()
        XCTAssertFalse(finished)
        release.yield(())
        release.finish()
        await waiter.value
        XCTAssertTrue(finished)
    }

    func testEachTabCommandHasAnIndependentCompletion() async throws {
        let left = FileListViewController()
        let right = FileListViewController()
        let leftUndo = try XCTUnwrap(left.undoManager as? OperationUndoManager)
        let rightUndo = try XCTUnwrap(right.undoManager as? OperationUndoManager)
        leftUndo.groupsByEvent = false
        rightUndo.groupsByEvent = false
        let queue = FileOperationQueue.shared
        let (stream, release) = AsyncStream<Void>.makeStream()
        var leftDone = false
        var rightDone = false
        leftUndo.beginUndoGrouping()
        leftUndo.registerUndo(withTarget: queue) { target in
            target.performAsyncUndo(using: leftUndo) {
                for await _ in stream { break }
                leftDone = true
            }
        }
        leftUndo.endUndoGrouping()
        rightUndo.beginUndoGrouping()
        rightUndo.registerUndo(withTarget: queue) { target in
            target.performAsyncUndo(using: rightUndo) { rightDone = true }
        }
        rightUndo.endUndoGrouping()

        leftUndo.undo()
        let leftExecution = try XCTUnwrap(leftUndo.lastExecution)
        rightUndo.undo()
        let rightExecution = try XCTUnwrap(rightUndo.lastExecution)
        XCTAssertNotEqual(leftExecution.id, rightExecution.id)
        try await rightExecution.value
        XCTAssertTrue(rightDone)
        XCTAssertFalse(leftDone)
        release.yield(())
        release.finish()
        try await leftExecution.value
        XCTAssertTrue(leftDone)
    }

    func testNativeUndoAndRedoPreserveSynchronousRegistration() async throws {
        let manager = OperationUndoManager()
        manager.groupsByEvent = false
        let queue = FileOperationQueue.shared
        var restored = false
        manager.beginUndoGrouping()
        manager.registerUndo(withTarget: queue) { target in
            restored = true
            manager.registerUndo(withTarget: target) { _ in restored = false }
        }
        manager.endUndoGrouping()
        manager.undo()
        XCTAssertTrue(restored)
        let undo = try XCTUnwrap(manager.lastExecution)
        try await undo.value
        XCTAssertTrue(manager.canRedo)
        manager.redo()
        XCTAssertFalse(restored)
        let redo = try XCTUnwrap(manager.lastExecution)
        XCTAssertNotEqual(undo.id, redo.id)
        try await redo.value
    }

    func testSynchronousUndoFailureIsPartOfItsExecution() async throws {
        let manager = OperationUndoManager()
        manager.groupsByEvent = false
        let queue = FileOperationQueue.shared
        manager.beginUndoGrouping()
        manager.registerUndo(withTarget: queue) { target in
            target.presentUndoError(ReverseError.refused, using: manager)
        }
        manager.endUndoGrouping()
        manager.undo()
        let execution = try XCTUnwrap(manager.lastExecution)
        do { try await execution.value; XCTFail("Synchronous failure returned success") } catch ReverseError.refused {}
    }

    func testExecutionLeavesTheQueueObserverAvailableForOtherWork() async throws {
        let manager = OperationUndoManager()
        manager.groupsByEvent = false
        let queue = FileOperationQueue.shared
        let previous = queue.onOperationFinish
        var notifications = 0
        queue.onOperationFinish = { _, _ in notifications += 1 }
        defer { queue.onOperationFinish = previous }
        manager.beginUndoGrouping()
        manager.registerUndo(withTarget: queue) { target in
            target.performAsyncUndo(using: manager) { try await target.enqueue {} }
        }
        manager.endUndoGrouping()
        manager.undo()
        try await XCTUnwrap(manager.lastExecution).value
        XCTAssertEqual(notifications, 1)
        try await queue.enqueue {}
        XCTAssertEqual(notifications, 2)
    }
}
