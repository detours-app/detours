import DetoursProcess
import Foundation

struct FolderSearchRequest: Sendable {
    let root: Location
    let query: String
    let includeHidden: Bool

    var wire: ContentSearchRequest {
        .init(root: Data(root.path.utf8), query: query, includeHidden: includeHidden)
    }

    func event(_ value: ContentSearchEvent) -> FolderSearchEvent {
        let location = value.match.map { match -> Location in
            let path = RemotePath(bytes: match.path).lossyDisplayString
            switch root {
            case .local: return .local(URL(fileURLWithPath: path, isDirectory: false))
            case .remote(let hostID, _): return .remote(hostID: hostID, path: path)
            }
        }
        return .init(location: location, event: value)
    }
}

struct FolderSearchEvent: Sendable {
    let location: Location?
    let event: ContentSearchEvent
}

typealias FolderSearchStream = AsyncThrowingStream<[FolderSearchEvent], Error>

extension FileProvider {
    func searchContents(_ request: FolderSearchRequest) -> FolderSearchStream {
        FolderSearchStream { $0.finish(throwing: FileProviderError.unsupportedOperation("Find in Files")) }
    }
}

extension LocalFileProvider {
    nonisolated func searchContents(_ request: FolderSearchRequest) -> FolderSearchStream {
        FolderSearchStream { continuation in
            guard case .local = request.root else {
                continuation.finish(throwing: FileProviderError.expectedLocal(request.root))
                return
            }
            let task = Task.detached(priority: .userInitiated) {
                do {
                    try ContentSearchEngine.search(request.wire) { event in
                        if case .terminated = continuation.yield([request.event(event)]) { return false }
                        return !Task.isCancelled
                    }
                    continuation.finish()
                } catch { continuation.finish(throwing: error) }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

enum RemoteContentSearchCodec {
    static func decode(_ data: Data) throws -> [ContentSearchEvent] {
        let events = try JSONDecoder().decode([ContentSearchEvent].self, from: data)
        guard events.count <= 50 else { throw RPCProtocolError.invalidMessage }
        for event in events {
            guard event.searched >= 0 else { throw RPCProtocolError.invalidMessage }
            if let match = event.match {
                guard event.reason == nil, match.path.first == 47, !match.path.contains(0), match.count >= 1,
                      match.snippet.utf8.count <= 65536, match.start >= 0, match.length > 0,
                      match.length <= match.snippet.utf16.count - match.start else {
                    throw RPCProtocolError.invalidMessage
                }
            }
        }
        return events
    }
}
