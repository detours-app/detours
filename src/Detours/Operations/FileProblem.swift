import Foundation
import OSLog

/// Only descriptions written by Detours can reach an alert or a status label.
struct FileProblem: LocalizedError {
    let text: String
    init(_ text: String) { self.text = text }
    var errorDescription: String? { text }

    private static let logger = Logger(subsystem: "com.detours", category: "file-errors")

    static func log(_ detail: String) {
        logger.error("File failure: \(detail, privacy: .private)")
    }

    static func message(_ error: Error, action: String = "make this change", name: String? = nil,
                        changing: Bool = false) -> String {
        log(String(reflecting: error))
        if let problem = error as? FileProblem { return problem.text }
        let item = name.map { "“\($0)”" } ?? "this item"
        let object = name == nil ? action : "\(action) \(item)"
        let ns = error as NSError
        let posix = ns.domain == NSPOSIXErrorDomain ? ns.code : nil
        let cocoa = ns.domain == NSCocoaErrorDomain ? ns.code : nil
        if [NSFileReadNoPermissionError, NSFileWriteNoPermissionError].contains(where: { $0 == cocoa }) ||
            posix == Int(EACCES) || posix == Int(EPERM) {
            return "You don’t have permission to \(object). Ask the owner for access."
        }
        if cocoa == NSFileReadNoSuchFileError || cocoa == NSFileNoSuchFileError || posix == Int(ENOENT) {
            return "Couldn’t find \(item). Refresh the folder and try again."
        }
        if cocoa == NSFileWriteOutOfSpaceError || posix == Int(ENOSPC) {
            return "There isn’t enough space to \(object). Free up space and try again."
        }
        if cocoa == NSFileWriteFileExistsError || posix == Int(EEXIST) {
            return "The name is already in use. Choose another name."
        }
        if let batch = error as? RemoteBatchFailure { return batch.presentation.summary }
        if let remote = error as? RemoteOperationError { return remote.summary }
        if error is FileOperationError || error is FileProviderError || error is RemoteTransferError ||
            error is PowerShellChannelError || error is WindowsTransferError || error is WindowsNameError ||
            error is FileItemOpeningError || error is KeychainError || error is RemoteFileProviderError {
            return error.localizedDescription
        }
        if changing {
            return name == nil ? "Couldn’t confirm the change. Check the files before trying again."
                : "Couldn’t confirm the change to \(item). Check the files before trying again."
        }
        return "Couldn’t \(object). Refresh the folder and try again."
    }

    static func archive(_ detail: String, creating: Bool, name: String? = nil) -> String {
        log(detail)
        let file = name.map { "“\($0)”" } ?? "the archive"
        let action = creating ? "create" : "extract"
        let lower = detail.lowercased()
        if lower.contains("no space left") || lower.contains("disk is full") {
            return "There isn’t enough space to \(action) \(file). Free up space and try again."
        }
        if lower.contains("permission denied") || lower.contains("access is denied") {
            return "You don’t have permission to \(action) \(file). Ask the owner for access."
        }
        if detail.hasPrefix("Archive contains an unsafe path:") {
            return "Detours stopped extracting \(file) because a file could go outside the chosen folder. Ask for a new archive."
        }
        if detail == "Archive appears to be empty" { return "\(file) contains no files. Check that you chose the right archive." }
        if detail.hasPrefix("Unsupported archive format:") || lower.contains("unsupported compression") {
            return "Detours can’t extract \(file) in this format. Try another archive app."
        }
        if detail == "Could not decode archive member paths" {
            return "Detours couldn’t read the file names in \(file). Ask for a new archive."
        }
        return "Couldn’t \(action) \(file). Check the destination folder before trying again."
    }
}
