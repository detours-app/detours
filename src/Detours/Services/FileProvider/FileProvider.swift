import Foundation
import RemoteOperationSupport

struct FileProviderWatch: Hashable, Sendable {
    let id: UUID
    let location: Location
}

struct TrashedItem: Hashable, Sendable {
    let originalLocation: Location
    let trashLocation: Location
}

struct RemoteFileVersion: Equatable, Sendable {
    let sha256: String
    let modificationDate: Date
}

/// A single Quick Open name-search hit, location plus whether it is a directory.
struct FoundItem: Equatable, Sendable {
    let location: Location
    let isDirectory: Bool
}

protocol FileProvider: Sendable {
    func operationRequest(_ request: OperationRequest) async throws -> OperationReply
    func prepareAcceptedUpload(_ localURL: URL, identity: OperationRequestIdentity) async throws -> OperationReceipt
    func operationPath(_ location: Location) async throws -> OperationLocation.Path
    func displayLocation(_ path: OperationLocation.Path) async throws -> Location
    func list(_ location: Location, showHidden: Bool) async throws -> [LoadedFileEntry]
    func stat(_ location: Location) async throws -> LoadedFileEntry
    func copy(_ sources: [Location], to destination: Location) async throws -> [Location]
    func move(_ sources: [Location], to destination: Location) async throws -> [Location]
    func delete(_ items: [Location]) async throws
    func trash(_ items: [Location]) async throws -> [TrashedItem]
    func restoreFromTrash(_ items: [TrashedItem]) async throws -> [Location]
    func rename(_ item: Location, to newName: String) async throws -> Location
    func archiveCreate(_ items: [Location], format: ArchiveFormat, archiveName: String, password: String?) async throws -> Location
    func archiveExtract(_ archive: Location, password: String?) async throws -> Location
    func createDirectory(at location: Location, withIntermediateDirectories: Bool) async throws
    func watch(_ location: Location, onChange: @escaping @Sendable (Location) -> Void) async throws -> FileProviderWatch
    func unwatch(_ watch: FileProviderWatch) async
    func gitStatus(for directory: Location) async throws -> [Location: GitStatus]
    func folderSize(for location: Location) async throws -> Int64
    func readSymlink(_ location: Location) async throws -> Location
    /// Creates a symbolic link at `location` whose target is the raw `targetPath` text.
    /// The text is written as given, absolute or relative, and never resolved.
    func createSymbolicLink(at location: Location, targetPath: String) async throws
    /// Whether the host has POSIX symbolic links that transfers may read and recreate.
    var supportsSymbolicLinks: Bool { get }
    func openForQuickLook(_ location: Location) async throws -> URL
    func download(_ location: Location, to localURL: URL) async throws
    func upload(_ localURL: URL, to location: Location) async throws
    func version(of location: Location) async throws -> RemoteFileVersion
    func searchContents(_ request: FolderSearchRequest) -> FolderSearchStream
    func find(query: String, cap: Int) -> AsyncThrowingStream<[FoundItem], Error>
    func find(query: String, cap: Int, root: Location?) -> AsyncThrowingStream<[FoundItem], Error>
}

enum FileProviderError: Error, Equatable {
    case expectedLocal(Location)
    case unsupportedRemote(Location)
    case unsupportedOperation(String)
}

extension FileProviderError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .expectedLocal:
            return "This action only works on local files."
        case .unsupportedRemote:
            return "This action isn't available on this server."
        case let .unsupportedOperation(detail):
            FileProblem.log(detail)
            switch detail {
            case "This transfer requires verified source content.":
                return "Detours couldn’t check the original file. Refresh the folder before copying it again."
            case "The destination cannot be inspected safely.":
                return "Detours couldn’t check the destination. Open the folder before trying again."
            case "Find in Files": return "Detours can’t search inside files on this server. Search a copy on your Mac."
            case "Mixed local and remote delete is not implemented yet":
                return "Select files on your Mac or on one server and try again."
            case "No confirmed change is currently safe to undo.":
                return "Couldn’t undo this change. Check the files in Server Activity before trying again."
            case "The remote file could not be verified for saving.":
                return "Detours couldn’t check the file on the server. Save a copy on your Mac."
            case "The destination could not be inspected: access denied.":
                return "You don’t have permission to open the destination. Ask the owner for access."
            case "The destination server disconnected.":
                return "The connection closed. Check the destination before trying again."
            case "Remote Quick Look supports files up to 100 MB", "This file is too large to preview.":
                return "This file is too large to preview. Copy it to your Mac to open it."
            case "Connect to the server before opening these documents.", "RAR archives can only be extracted.",
                 "Copy the files into one folder on the same server before creating an archive.",
                 "Detours couldn’t check all the files. Refresh the folder before trying again.",
                 "Detours couldn’t check the archive contents. Try opening a copy on your Mac.",
                 "These files are on different servers. Copy them into one folder before creating the archive.",
                 "This server is unavailable. Reconnect to check your last changes.":
                return detail
            default: return "This action isn’t available here. Try it on a copy on your Mac."
            }
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .expectedLocal:
            return "Copy the item to a local folder first, then try again."
        case .unsupportedOperation: return nil
        case .unsupportedRemote:
            return "Try the action on a local copy, or use a server that supports it."
        }
    }
}

extension FileProvider {
    func operationRequest(_ request: OperationRequest) async throws -> OperationReply {
        throw FileProviderError.unsupportedOperation("This provider does not support accepted server operations.")
    }

    func prepareAcceptedUpload(_ localURL: URL, identity: OperationRequestIdentity) async throws -> OperationReceipt {
        throw FileProviderError.unsupportedOperation("This provider does not support accepted remote uploads.")
    }

    func operationPath(_ location: Location) async throws -> OperationLocation.Path {
        throw FileProviderError.unsupportedOperation("This provider does not expose server operation paths.")
    }

    func displayLocation(_ path: OperationLocation.Path) async throws -> Location {
        throw FileProviderError.unsupportedOperation("This provider does not expose server operation locations.")
    }

    func createDirectory(at location: Location, withIntermediateDirectories: Bool = false) async throws {
        throw FileProviderError.unsupportedOperation("createDirectory")
    }

    func createSymbolicLink(at location: Location, targetPath: String) async throws {
        throw FileProviderError.unsupportedOperation("createSymbolicLink")
    }

    var supportsSymbolicLinks: Bool { true }

    func download(_ location: Location, to localURL: URL) async throws {
        throw FileProviderError.unsupportedOperation("download")
    }

    func upload(_ localURL: URL, to location: Location) async throws {
        throw FileProviderError.unsupportedOperation("upload")
    }

    func version(of location: Location) async throws -> RemoteFileVersion {
        throw FileProviderError.unsupportedOperation("version")
    }

    /// Default: providers that do not support whole-host name search yield nothing.
    /// Local Quick Open keeps using Spotlight + the scoped walk; remote find is never invoked for local tabs.
    func find(query: String, cap: Int) -> AsyncThrowingStream<[FoundItem], Error> {
        AsyncThrowingStream { $0.finish() }
    }

    /// Default: the search root is ignored. Providers that scope a whole-host search to a
    /// directory (the Windows provider) override this so the root is captured per call and a
    /// concurrent listing in another pane cannot redirect the search.
    func find(query: String, cap: Int, root: Location?) -> AsyncThrowingStream<[FoundItem], Error> {
        find(query: query, cap: cap)
    }
}
