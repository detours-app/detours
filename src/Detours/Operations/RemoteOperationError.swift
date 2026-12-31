import Foundation

/// A remote file-operation failure carrying enough context to tell the user what failed, on
/// which item and host, why, and what to do next, so a remote error never degrades into a bare
/// "Operation Failed" box. The underlying error supplies the reason and recovery suggestion.
struct RemoteOperationError: LocalizedError {
    enum Action {
        case copy, move, delete, restore, rename, createFolder

        var result: String {
            switch self {
            case .copy: return "copied"
            case .move: return "moved"
            case .delete: return "deleted"
            case .restore: return "restored"
            case .rename: return "renamed"
            case .createFolder: return "created"
            }
        }
    }

    private let change: String
    let underlying: Error

    var errorDescription: String? { summary }
    var summary: String {
        FileProblem.log(String(reflecting: underlying))
        let cause: String
        switch underlying {
        case PowerShellChannelError.timeout:
            cause = " because the server stopped responding"
        case PowerShellChannelError.processFailed(let detail):
            cause = detail.lowercased().contains("timed out") ? " because the server didn’t answer in time" : ""
        case PowerShellChannelError.unexpectedEOF:
            cause = " because the connection closed"
        default: cause = ""
        }
        return "Couldn’t confirm \(change)\(cause). Check the files before trying again."
    }

    /// Failure of a concrete action on a named item and host.
    static func operation(action: Action, item: String, host: String, underlying: Error) -> RemoteOperationError {
        RemoteOperationError(
            change: "whether “\(item)” was \(action.result) on “\(host)”",
            underlying: underlying
        )
    }

    /// Failure while undoing the last remote change on a host.
    static func undo(host: String, underlying: Error) -> RemoteOperationError {
        RemoteOperationError(
            change: "whether the last change on “\(host)” was undone",
            underlying: underlying
        )
    }

    static func reason(for error: Error) -> String {
        FileProblem.message(error, changing: true)
    }
}
