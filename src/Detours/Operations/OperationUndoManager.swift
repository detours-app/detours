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

    override func undo() {
        capture { super.undo() }
    }

    override func redo() {
        capture { super.redo() }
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
