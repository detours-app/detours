import Foundation

extension FileOperationQueue {
    func performAsyncUndo(using undoManager: UndoManager?, _ work: @escaping @MainActor () async throws -> Void) {
        let task = Task { @MainActor in
            do {
                try await work()
            } catch {
                self.presentError(error)
                throw error
            }
        }
        (undoManager as? OperationUndoManager)?.record(task)
    }

    func presentUndoError(_ error: Error, using undoManager: UndoManager?) {
        (undoManager as? OperationUndoManager)?.recordFailure(error)
        presentError(error)
    }
}
