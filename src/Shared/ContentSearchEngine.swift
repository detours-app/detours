import Foundation
import RemoteOperationSupport

public struct ContentSearchRequest: Codable, Sendable, Equatable {
    public let root: Data
    public let query: String
    public let includeHidden: Bool

    public init(root: Data, query: String, includeHidden: Bool) {
        self.root = root
        self.query = query
        self.includeHidden = includeHidden
    }
}

public enum ContentSkip: String, Codable, Sendable, Error, CaseIterable {
    case unreadable, notDownloaded, passwordProtected, noText, tooLarge, pdfReaderUnavailable
}

public struct ContentMatch: Codable, Sendable, Equatable {
    public internal(set) var path: Data
    public var count: Int
    public let position: String
    public let snippet: String
    public let start: Int
    public let length: Int
}

public struct ContentSearchEvent: Codable, Sendable, Equatable {
    public let match: ContentMatch?
    public let reason: ContentSkip?
    public let searched: Int
    public let limited: Bool

    public init(match: ContentMatch? = nil, reason: ContentSkip? = nil, searched: Int, limited: Bool = false) {
        self.match = match
        self.reason = reason
        self.searched = searched
        self.limited = limited
    }
}

public enum ContentSearchEngine {
    public static func search(_ request: ContentSearchRequest, pdfReady: @escaping @Sendable () -> Bool = { true },
                              emit: @escaping (ContentSearchEvent) -> Bool) throws {
        let phrase = request.query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !phrase.isEmpty else { return }
        guard request.root.first == 47, !request.root.contains(0) else { throw CocoaError(.fileReadInvalidFileName) }
        // Resolve the chosen folder once. Entries below it still use no-follow opens.
        let resolved = try (request.root + Data([0])).withUnsafeBytes { bytes -> Data in
            guard let path = bytes.baseAddress?.assumingMemoryBound(to: CChar.self),
                  let target = realpath(path, nil) else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
            defer { free(target) }
            return Data(bytes: target, count: strlen(target))
        }
        let run = ContentWalk(phrase: phrase, hidden: request.includeHidden, pdfReady: pdfReady) { event in
            guard resolved != request.root, var match = event.match else { return emit(event) }
            let suffix = match.path.dropFirst(resolved.count).drop(while: { $0 == 47 })
            match.path = request.root + (request.root.last == 47 ? Data() : Data([47])) + suffix
            return emit(.init(match: match, searched: event.searched, limited: event.limited))
        }
        try run.walk(resolved, root: true)
        run.finish()
    }
}

private final class ContentWalk: @unchecked Sendable {
    let phrase: String
    let hidden: Bool
    let emit: (ContentSearchEvent) -> Bool
    private let lock = NSLock()
    private var stopped = false
    private var searched = 0
    private var matches = 0
    private var last = ContinuousClock.now
    private let documents = OperationQueue()

    private let pdfReady: @Sendable () -> Bool
    private var deferredPDFs: [Data] = []

    init(phrase: String, hidden: Bool, pdfReady: @escaping @Sendable () -> Bool, emit: @escaping (ContentSearchEvent) -> Bool) {
        self.pdfReady = pdfReady
        self.phrase = phrase
        self.hidden = hidden
        self.emit = emit
        documents.maxConcurrentOperationCount = 2
    }

    func finish() {
        if !deferredPDFs.isEmpty {
            while active() && !pdfReady() { Thread.sleep(forTimeInterval: 0.025) }
            for path in deferredPDFs {
                guard active() else { break }
                documents.addOperation { [self] in read(path, document: "pdf") }
            }
        }
        while documents.operationCount > 0 {
            if !active() { documents.cancelAllOperations() }
            Thread.sleep(forTimeInterval: 0.025)
        }
        lock.withLock {
            if !stopped || matches == 1000 { _ = emit(.init(searched: searched, limited: matches == 1000)) }
        }
    }

    private func active(force: Bool = false) -> Bool {
        lock.withLock {
            if !stopped && (force || last.duration(to: .now) >= .milliseconds(400)) {
                last = .now
                stopped = !emit(.init(searched: searched))
            }
            return !stopped
        }
    }

    private func report(_ result: ContentMatch? = nil, skip: ContentSkip? = nil) {
        lock.withLock {
            guard !stopped else { return }
            if skip == nil { searched += 1 }
            guard result != nil || skip != nil else { return }
            if result != nil { matches += 1 }
            stopped = !emit(.init(match: result, reason: skip, searched: searched)) || matches == 1000
        }
    }

    func walk(_ path: Data, root: Bool = false) throws {
        let folder = try OperationDirectory(path: path)
        for name in try folder.names() {
            guard active() else { return }
            let text = String(bytes: name, encoding: .utf8) ?? (name as NSData).description
            if !hidden && name.first == 46 { continue }
            if text == ".git" || text == "node_modules" { continue }
            if root && path == Data([47]) && ["dev", "sys", "proc"].contains(text) { continue }
            let child = try folder.childPath(name)
            var info = stat()
            let rc = (child + Data([0])).withUnsafeBytes { buffer -> Int32 in
                guard let base = buffer.baseAddress else { return -1 }
                return lstat(base.assumingMemoryBound(to: CChar.self), &info)
            }
            guard rc == 0 else {
                report(skip: .unreadable)
                continue
            }
            #if os(macOS)
            if !hidden && info.st_flags & UInt32(UF_HIDDEN) != 0 { continue }
            #endif
            let ext = (text as NSString).pathExtension.lowercased()
            switch info.st_mode & mode_t(S_IFMT) {
            case mode_t(S_IFDIR):
                if ["app", "framework", "bundle", "photoslibrary", "sparsebundle"].contains(ext) { continue }
                do { try walk(child) } catch { report(skip: .unreadable) }
            case mode_t(S_IFREG):
                #if os(macOS)
                if info.st_flags & UInt32(SF_DATALESS) != 0 {
                    report(skip: .notDownloaded)
                    continue
                }
                #endif
                if ext == "pdf" && !pdfReady() {
                    deferredPDFs.append(child)
                } else if ["pdf", "docx", "xlsx", "pptx"].contains(ext) {
                    documents.addOperation { [self] in read(child, document: ext) }
                } else {
                    read(child, document: nil)
                }
            default: continue
            }
        }
    }

    private func read(_ path: Data, document: String?) {
        guard active() else { return }
        let fd = (path + Data([0])).withUnsafeBytes { buffer -> Int32 in
            guard let base = buffer.baseAddress else { return -1 }
            return open(base.assumingMemoryBound(to: CChar.self), O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        }
        guard fd >= 0 else { return report(skip: .unreadable) }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        defer { try? handle.close() }
        var matcher = ContentMatcher(path: path, phrase: phrase)
        do {
            if let document {
                matcher = ContentMatcher(path: path, phrase: phrase.split(whereSeparator: { $0.isWhitespace }).joined(separator: " "))
                try DocumentTextReader.read(handle, type: document, active: { self.active() }, segment: { text, position in
                    matcher.scan(text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " "), position: position)
                })
            } else {
                guard try matcher.readText(handle, active: { self.active(force: $0) }) else { return }
            }
            report(matcher.result)
        } catch { report(skip: error as? ContentSkip ?? .unreadable) }
    }
}
