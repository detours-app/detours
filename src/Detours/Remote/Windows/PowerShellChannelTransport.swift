import Foundation

enum WindowsFailure {
    static let longPathMessage = "The path is too long for this server. Shorten a folder name or move the file closer to the top of the drive."

    static let protectedArchiveMessage =
        "Detours cannot open or create password-protected ZIP and 7Z archives on Windows servers. Use your Mac for them."

    static func missingArchiveTool(_ format: String) -> String {
        "This server cannot open \(format) archives. Copy the file to your Mac and open it there, or install 7-Zip on the server."
    }

    static func archiveMessage(_ detail: String, name: String) -> String? {
        let lower = detail.lowercased()
        if lower.contains("rar requires a compatible") { return missingArchiveTool("RAR") }
        if lower.contains("required archive tool") && lower.contains("7z") { return missingArchiveTool("7Z") }
        if ["encrypted_zip", "password-protected archives are not supported", "encrypted 7z archives are unsupported"]
            .contains(where: lower.contains) { return protectedArchiveMessage }
        if lower.contains("unsupported compression method") {
            return "This server cannot open “\(name)”. Copy the archive to your Mac and open it there."
        }
        let damage = ["end of central directory", "central directory corrupt", "archive process failed", "damaged rar archive",
                      "damaged or incomplete rar", "corruptarchive", "not a valid archive", "invalid archive data", "invalid zip"]
        if damage.contains(where: { lower.contains($0) }) {
            return "“\(name)” is damaged or is not an archive."
        }
        return nil
    }

    static func message(_ detail: String, fallbackName: String? = nil) -> String {
        let fields = detail.split(separator: "|", maxSplits: 3, omittingEmptySubsequences: false)
        let tagged = fields.count == 4 && fields[0] == "WIN"
        let name = tagged && !fields[2].isEmpty ? String(fields[2]) : fallbackName
        if let archive = archiveMessage(detail, name: name ?? "This archive") { return archive }
        let item = name.map { "“\($0)”" } ?? "This item"
        switch tagged ? Int(fields[1]) : nil {
        case 32, 33: return "\(item) is open in another program on the server. Close it there and try again."
        case 5, 1314: return "Access to \(item) was denied. Check your permissions on the server."
        case 2, 3: return "\(item) could not be found on the server."
        case 80, 183: return "\(item) already exists on the server. Choose a different name."
        case 39, 112: return "The server disk is full. Free up space and try again."
        case 206: return longPathMessage
        case 123, 161: return "Windows cannot use this name or path. Choose a different name."
        default:
            if detail.contains("is denied") { return "Access was denied. Check your permissions on the server." }
            if detail.contains("being used by another process") {
                return "\(item) is open in another program on the server. Close it there and try again."
            }
            if detail.contains("changed.") { return "\(item) changed on the server. Refresh the folder and try again." }
            return "Windows couldn’t complete the request for \(name.map { "“\($0)”" } ?? "this item")."
        }
    }
}

enum PowerShellChannelError: Error, Equatable, LocalizedError {
    case responseIDMismatch(expected: UInt64, actual: UInt64)
    case remoteError(String)
    case invalidResponse(String)
    case processFailed(String)
    case timeout(String)
    case unexpectedEOF

    var errorDescription: String? {
        switch self {
        case .responseIDMismatch:
            return "The Windows server sent a reply that didn't match the request."
        case .remoteError(let message):
            return WindowsFailure.message(message)
        case .invalidResponse:
            return "The Windows server sent an unexpected reply."
        case .processFailed:
            return RemoteHostSession.reason(for: self).displayMessage
        case .timeout:
            return "The Windows server stopped responding."
        case .unexpectedEOF:
            return "The connection to the Windows server closed unexpectedly."
        }
    }

    var failureReason: String? {
        nil
    }

    var recoverySuggestion: String? {
        switch self {
        case .remoteError:
            return nil
        case .processFailed:
            return nil
        case .responseIDMismatch, .invalidResponse, .timeout, .unexpectedEOF:
            return "Reconnect to the server and try again."
        }
    }
}

protocol PowerShellChannelTransport: Sendable {
    var isRunning: Bool { get }
    func start(dispatcherBase64: String) async throws
    func sendFrame(_ frame: Data) async throws
    func readFrame() async throws -> Data
    func readFrame(progress: RemoteMeasuredProgress) async throws -> Data
    func sendFrame(_ frame: Data, progress: RemoteMeasuredProgress) async throws
    func stop() async
    /// Tears down the shared SSH control master for this host. The command, transfer, and
    /// watch channels all multiplex over one ControlPath socket, so closing it ends every
    /// session for the host at once. Transports without a real control master no-op.
    func closeControlConnection() async
}

extension PowerShellChannelTransport {
    var isRunning: Bool { true }
    func closeControlConnection() async {}
    func readFrame(progress: RemoteMeasuredProgress) async throws -> Data { try await readFrame() }
    func sendFrame(_ frame: Data, progress: RemoteMeasuredProgress) async throws { try await sendFrame(frame) }
}
