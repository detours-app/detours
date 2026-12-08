import Foundation

struct VolumeEjectionError: LocalizedError {
    let status: Int32
    let output: String

    var errorDescription: String? {
        let detail = output.lowercased()
        if detail.contains("resource busy") || detail.contains("in use") {
            return "A file or app is using the disk. Close files and apps using it, then try ejecting it again."
        }
        if detail.contains("no space left") || detail.contains("not enough space") {
            return "macOS reported insufficient space while ejecting the disk. " +
                "Check free space on the disk and its storage drive, then try again."
        }
        if detail.contains("permission denied") || detail.contains("not permitted") {
            return "macOS denied permission to eject the disk. Try ejecting it in Finder or Disk Utility."
        }
        if detail.contains("could not be unmounted") || detail.contains("failed to unmount") {
            return "macOS could not unmount the disk. Close files and apps using it, then try again. " +
                "If it still fails, try ejecting it in Disk Utility."
        }
        return "macOS could not eject the disk. Try ejecting it in Disk Utility to see more information."
    }

    static func message(for error: Error) -> String {
        if let failure = error as? VolumeEjectionError {
            return failure.localizedDescription
        }
        let underlying = error as NSError
        if underlying.domain == NSPOSIXErrorDomain {
            let reason: String
            switch underlying.code {
            case Int(EBUSY): reason = "Resource busy"
            case Int(ENOSPC): reason = "No space left on device"
            case Int(EACCES), Int(EPERM): reason = "Permission denied"
            default: reason = underlying.localizedDescription
            }
            return VolumeEjectionError(status: Int32(clamping: underlying.code), output: reason)
                .localizedDescription
        }
        return "macOS could not eject the disk. Close files and apps using it, then try again. " +
            "If it still fails, try ejecting it in Disk Utility."
    }

    static func run(_ process: Process) throws {
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        process.environment = (process.environment ?? ProcessInfo.processInfo.environment)
            .merging(["LC_ALL": "C"]) { _, value in value }
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw VolumeEjectionError(
                status: process.terminationStatus,
                output: (String(data: data, encoding: .utf8) ?? "Command output was not UTF-8.")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
    }
}
