import Foundation

@MainActor
final class UndoExecution {
    let id = UUID()
    private var tasks: [Task<Void, Error>] = []
    private var failure: Error?

    fileprivate func record(_ task: Task<Void, Error>) {
        tasks.append(task)
    }

    fileprivate func recordFailure(_ error: Error) {
        if failure == nil { failure = error }
    }

    /// Wait for every reversal, even when another member of the native group fails.
    var value: Void {
        get async throws {
            var firstFailure = failure
            for task in tasks {
                if case .failure(let error) = await task.result, firstFailure == nil {
                    firstFailure = error
                }
            }
            if let firstFailure { throw firstFailure }
        }
    }
}

@MainActor
final class OperationUndoManager: UndoManager {
    private var currentExecution: UndoExecution?
    private(set) var lastExecution: UndoExecution?

    @TaskLocal static var changeID: UUID?
    private var changes: [UUID] = []
    private var lastRegistration: UUID?
    private var requestedUndo: UUID?
    private var reversing = 0
    private var deferredReversal: Direction?
    private enum Direction { case undo, redo }

    override var canUndo: Bool { !changes.isEmpty || super.canUndo }
    override var canRedo: Bool { changes.isEmpty && super.canRedo }
    override var undoMenuItemTitle: String { changes.isEmpty ? super.undoMenuItemTitle : "Undo" }

    static func tracking<T>(_ manager: UndoManager?, _ work: @MainActor () async throws -> T) async rethrows -> T {
        guard let history = manager as? OperationUndoManager else { return try await work() }
        let id = UUID()
        history.changes.append(id)
        defer { history.finishChange(id) }
        return try await $changeID.withValue(id) { try await work() }
    }

    func willRegisterChange() {
        guard !isUndoing, !isRedoing else { return }
        if groupsByEvent, groupingLevel == 1, lastRegistration != Self.changeID { endUndoGrouping() }
        lastRegistration = Self.changeID
    }

    private func finishChange(_ id: UUID) {
        changes.removeAll { $0 == id }
        guard requestedUndo == id else { return }
        requestedUndo = nil
        // A failed or skipped change must never consume the previous undo entry.
        if lastRegistration == id, super.canUndo { capture { super.undo() } }
    }

    func beginReversal() { reversing += 1 }

    func endReversal(succeeded: Bool) {
        reversing -= 1
        if !succeeded { deferredReversal = nil }
        guard reversing == 0, let direction = deferredReversal else { return }
        deferredReversal = nil
        if direction == .undo { undo() } else { redo() }
    }

    override func undo() {
        if let change = changes.last {
            requestedUndo = change
        } else if reversing > 0 {
            if super.canUndo { deferredReversal = .undo }
        } else {
            capture { super.undo() }
        }
    }

    override func redo() {
        guard changes.isEmpty else { return }
        if reversing > 0 {
            if super.canRedo { deferredReversal = .redo }
        } else {
            capture { super.redo() }
        }
    }

    private func capture(_ command: () -> Void) {
        let previous = currentExecution
        let execution = UndoExecution()
        currentExecution = execution
        command()
        currentExecution = previous
        lastExecution = execution
    }

    func record(_ task: Task<Void, Error>) {
        currentExecution?.record(task)
    }

    func recordFailure(_ error: Error) {
        currentExecution?.recordFailure(error)
    }
}
