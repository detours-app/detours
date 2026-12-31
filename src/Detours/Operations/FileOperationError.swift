import Foundation

enum FileOperationError: Error {
    case destinationExists(URL)
    case sourceNotFound(URL)
    case permissionDenied(URL)
    case diskFull
    case cancelled
    case partialFailure(succeeded: [URL], failed: [(URL, Error)])
    case unknown(Error)
    case archiveToolNotFound(String)
    case archiveProcessFailed(String)
    case archiveExtractionFailed(String)
    case archiveCreationFailed(String)
    case extractionDiagnostic(String)
    case insufficientDiskSpace
    case archivePasswordRequired
    case archivePasswordInvalid(String)
    case invalidName
    case itemBusy(URL)
    case linkTargetMissing(name: String)
    case linkLoops(name: String)
}

extension FileOperationError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case let .destinationExists(url):
            return "“\(url.lastPathComponent)” already exists. Choose another name."
        case let .sourceNotFound(url):
            return "Couldn’t find “\(url.lastPathComponent)”. Refresh the folder and try again."
        case let .permissionDenied(url):
            return "You don’t have permission to change “\(url.lastPathComponent)”. Ask the owner for access."
        case .diskFull:
            return "The disk is full. Free up space and try again."
        case .cancelled:
            return "Cancelled."
        case let .partialFailure(_, failed):
            return "\(failed.count) item\(failed.count == 1 ? "" : "s") failed."
        case let .unknown(error):
            return FileProblem.message(error, changing: true)
        case .archiveToolNotFound:
            return "Detours couldn’t open its archive tools. Try another archive app."
        case let .archiveProcessFailed(message):
            return FileProblem.archive(message, creating: true)
        case let .archiveCreationFailed(message), let .archiveExtractionFailed(message):
            return message
        case let .extractionDiagnostic(message):
            return FileProblem.archive(message, creating: false)
        case .insufficientDiskSpace:
            return "Not enough disk space to create the archive."
        case .archivePasswordRequired:
            return "This archive is password-protected."
        case let .archivePasswordInvalid(message):
            return message
        case .invalidName:
            return "Enter one file or folder name without a slash or colon."
        case let .itemBusy(url):
            return "\"\(url.lastPathComponent)\" is still being copied. Wait for the copy to finish."
        case let .linkTargetMissing(name):
            return "The destination of “\(name)” is missing. Check the link and try again."
        case let .linkLoops(name):
            return "“\(name)” points back to itself or a folder being copied. Leave the link out of the copy."
        }
    }
}
