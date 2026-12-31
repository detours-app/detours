import DetoursProcess
import Foundation
import RemoteOperationSupport

enum RarExtractionDiagnostics {
    static let ambiguousPassword = "The password may be incorrect, or the encrypted RAR data may be damaged. Check the password and archive, then try extracting again."

    static func map(_ error: Error) -> Error {
        if let failure = error as? SevenZipArchiveError {
            switch failure {
            case .passwordRequired, .wrongPassword: return FileOperationError.archivePasswordRequired
            case .passwordOrCorruption: return FileOperationError.archiveExtractionFailed(ambiguousPassword)
            case .missingVolume(let name): return missing(name)
            case .volumeLimitExceeded: return FileOperationError.archiveExtractionFailed("This RAR archive has more than 1,024 parts. Ask for an archive with fewer parts.")
            case .ambiguousVolumes(let name):
                return FileOperationError.archiveExtractionFailed("More than one RAR part matches \"\(name)\". Keep one complete set in the same folder.")
            case .inconsistentVolumes:
                return FileOperationError.archiveExtractionFailed("These RAR parts do not form one complete archive. Keep every part from the same set in one folder.")
            case .unsupportedMethod: return FileOperationError.archiveExtractionFailed("Detours can’t extract this type of RAR archive. Ask the sender for a ZIP instead.")
            case .corruptArchive: return FileOperationError.archiveExtractionFailed("The RAR archive is damaged or incomplete. Obtain a complete copy and try again.")
            case .invalidEntry: return FileOperationError.archiveExtractionFailed("Detours can’t safely extract a file or link in this RAR archive. Ask for a new archive.")
            case .allocationFailed: return FileOperationError.archiveExtractionFailed("There isn’t enough memory to extract this RAR archive. Close other apps and try again.")
            case .inputFailure, .nativeFailure: return FileOperationError.archiveExtractionFailed("Detours couldn’t read this RAR archive. Check that all its parts are in one folder.")
            }
        }
        if error as? OperationFilesystemError == .identityChanged {
            return FileOperationError.archiveExtractionFailed("A RAR part or destination changed during extraction. Try again with an unchanged, complete set.")
        }
        if let posix = error as? POSIXError, posix.code == .ENOSPC {
            return FileOperationError.archiveExtractionFailed("There isn’t enough space to extract this RAR archive. Free up space and try again.")
        }
        if error is CancellationError || error as? OperationContractError == .cancelled { return FileOperationError.cancelled }
        if case PowerShellChannelError.remoteError(let message) = error {
            if message.hasPrefix("WIN|") {
                let detail = message.split(separator: "|", maxSplits: 3, omittingEmptySubsequences: false).last.map(String.init) ?? ""
                if detail.hasPrefix("RAR_") || detail.hasPrefix("missingVolume(") { return remote(detail) }
                return FileOperationError.archiveExtractionFailed(WindowsFailure.message(message))
            }
            return remote(message)
        }
        if case RemoteFileProviderError.invalidResponse(let message) = error { return remote(message) }
        if case OperationCompatibilityError.missingCapabilities(let missing) = error, missing.contains(.rarExtraction) {
            return FileOperationError.archiveExtractionFailed("Detours can’t extract this RAR archive on the server. Copy all its parts to your Mac and try again.")
        }
        return error
    }

    static func remote(_ message: String) -> Error {
        if message.contains("RAR requires a compatible") {
            return FileOperationError.archiveExtractionFailed(WindowsFailure.missingArchiveTool("RAR"))
        }
        switch message {
        case "passwordRequired", "wrongPassword", "RAR_PASSWORD_REQUIRED", "RAR_PASSWORD_INCORRECT":
            return FileOperationError.archivePasswordRequired
        case "passwordOrCorruption", "RAR_PASSWORD_OR_DAMAGE":
            return FileOperationError.archiveExtractionFailed(ambiguousPassword)
        case "volumeLimitExceeded": return map(SevenZipArchiveError.volumeLimitExceeded)
        case "unsupportedMethod": return map(SevenZipArchiveError.unsupportedMethod)
        case "corruptArchive", "Damaged RAR archive.", "Damaged or incomplete RAR archive.":
            return map(SevenZipArchiveError.corruptArchive)
        case "invalidEntry": return map(SevenZipArchiveError.invalidEntry)
        case "identityChanged", "Operation object changed.", "RAR part changed.": return map(OperationFilesystemError.identityChanged)
        case "cancelled", "Operation cancelled.", "Archive operation cancelled.": return FileOperationError.cancelled
        default:
            if message.hasPrefix("missingVolume(") {
                let quoted = message.split(separator: "\"")
                return missing(quoted.count > 1 ? String(quoted[1]) : nil)
            }
            if message.hasPrefix("ambiguousVolumes(") || message.hasPrefix("inconsistentVolumes(") {
                return map(SevenZipArchiveError.inconsistentVolumes(""))
            }
            FileProblem.log(message)
            return FileOperationError.archiveExtractionFailed("Detours couldn’t read this RAR archive. Check that all its parts are in one folder.")
        }
    }

    private static func missing(_ name: String?) -> Error {
        let detail = name.map { "The RAR part \"\($0)\" is missing." } ?? "A required RAR part is missing."
        return FileOperationError.archiveExtractionFailed(detail + " Put every part in the same folder, then try again.")
    }
}
