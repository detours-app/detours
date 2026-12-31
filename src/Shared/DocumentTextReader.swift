import Foundation
#if os(macOS)
import PDFKit
#else
import Glibc
#endif

enum DocumentTextReader {
    typealias Segment = (String, String) throws -> Void

    static func read(_ file: FileHandle, type: String, active: @escaping @Sendable () -> Bool,
                     segment: Segment) throws {
        let header = try file.read(upToCount: 8)
        try file.seek(toOffset: 0)
        if type == "pdf" {
            var hasText = false
            try pdf(file, active: active, segment: { text, page in
                if text.contains(where: { !$0.isWhitespace }) { hasText = true }
                try segment(text, page)
            })
            if !hasText { throw ContentSkip.noText }
            return
        }
        if header == Data([208, 207, 17, 224, 161, 177, 26, 225]) { throw ContentSkip.passwordProtected }
        let parts = OfficeParts()
        try parts.extract(file, type: type, active: active)
        try parts.read(type: type, active: active, segment: segment)
    }

    #if os(macOS)
    private static func pdf(_ file: FileHandle, active: @escaping @Sendable () -> Bool, segment: Segment) throws {
        guard let data = try file.readToEnd(), let document = PDFDocument(data: data) else { throw ContentSkip.unreadable }
        if document.isLocked { throw ContentSkip.passwordProtected }
        guard document.pageCount > 0 else { throw ContentSkip.unreadable }
        for index in 0..<document.pageCount {
            if !active() { throw CancellationError() }
            guard let page = document.page(at: index) else { throw ContentSkip.unreadable }
            try segment(page.string ?? "", "page \(index + 1)")
        }
    }
    #else
    private static func pdf(_ file: FileHandle, active: @escaping @Sendable () -> Bool, segment: Segment) throws {
        let folder = ProcessInfo.processInfo.environment["DETOURS_PDF_TOOLS"].map { URL(fileURLWithPath: $0) }
            ?? URL(fileURLWithPath: "/proc/self/exe").resolvingSymlinksInPath().deletingLastPathComponent()
        let tables: URL
        do { tables = try PopplerTables.install(in: folder) } catch { throw ContentSkip.pdfReaderUnavailable }
        let process = Process()
        process.executableURL = folder.appendingPathComponent("pdftotext")
        process.arguments = ["-enc", "UTF-8", "-", "-"]
        process.environment = ["DETOURS_POPPLER_DATA": tables.path]
        process.standardInput = file
        let output = Pipe()
        let errors = try OfficeParts.scratch()
        process.standardOutput = output
        process.standardError = errors
        do { try process.run() } catch { throw ContentSkip.pdfReaderUnavailable }
        defer {
            if process.isRunning { process.terminate() }
            process.waitUntilExit()
        }
        let reader = output.fileHandleForReading
        var descriptor = pollfd(fd: reader.fileDescriptor, events: Int16(POLLIN), revents: 0)
        var page = Data()
        var index = 1
        while active() {
            let ready = poll(&descriptor, 1, 100)
            if ready == 0 || (ready == -1 && errno == EINTR) { continue }
            guard ready > 0 else { throw ContentSkip.unreadable }
            let data = reader.availableData
            if data.isEmpty { break }
            page.append(data)
            while let split = page.firstIndex(of: 12) {
                try segment(String(data: page[..<split], encoding: .utf8) ?? "", "page \(index)")
                index += 1
                page.removeSubrange(...split)
            }
        }
        guard active() else { throw CancellationError() }
        process.waitUntilExit()
        if process.terminationStatus != 0 {
            try errors.seek(toOffset: 0)
            let message = String(data: try errors.read(upToCount: 8192) ?? Data(), encoding: .utf8)
            throw message?.localizedCaseInsensitiveContains("password") == true ? ContentSkip.passwordProtected : ContentSkip.unreadable
        }
        if !page.isEmpty { try segment(String(data: page, encoding: .utf8) ?? "", "page \(index)") }
    }
    #endif
}

final class OfficeParts: @unchecked Sendable {
    var files = [String: FileHandle]()
    private var total: UInt64 = 0

    static func scratch() throws -> FileHandle {
        var path = Array(FileManager.default.temporaryDirectory.appendingPathComponent("detours-office-XXXXXX").path.utf8CString)
        let fd = mkstemp(&path)
        guard fd >= 0 else { throw ContentSkip.unreadable }
        guard path.withUnsafeBufferPointer({ buffer in
            guard let base = buffer.baseAddress else { return false }
            return unlink(base) == 0
        }) else {
            close(fd)
            throw ContentSkip.unreadable
        }
        return FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    }

    func extract(_ input: FileHandle, type: String, active: @escaping @Sendable () -> Bool) throws {
        _ = try SevenZipArchiveReader.read(input: input, format: .zip, password: nil, output: { [self] item in
            if item.encrypted { throw ContentSkip.passwordProtected }
            guard needed(item.name, type) else { return FileHandle.nullDevice }
            guard let size = item.size, size <= 64 << 20, total + size <= 256 << 20 else { throw ContentSkip.tooLarge }
            total += size
            let file = try Self.scratch()
            let copy = dup(file.fileDescriptor)
            guard copy >= 0 else { throw ContentSkip.unreadable }
            files[item.name] = file
            return FileHandle(fileDescriptor: copy, closeOnDealloc: true)
        }, progress: { _ in if !active() { throw CancellationError() } })
    }

    private func needed(_ name: String, _ type: String) -> Bool {
        if name == "_rels/.rels" { return true }
        let prefix = type == "xlsx" ? "xl/" : (type == "docx" ? "word/" : "ppt/")
        let unused = ["pivotCache", "drawings", "charts", "chartsheets", "theme", "media", "embeddings", "printerSettings"]
        guard !unused.contains(where: { name.hasPrefix(prefix + $0 + "/") }) else { return false }
        return name.hasPrefix(prefix) && (name.hasSuffix(".xml") || name.hasSuffix(".rels"))
    }
}
