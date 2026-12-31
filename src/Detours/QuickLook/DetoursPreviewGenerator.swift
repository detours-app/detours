import AppKit
import CryptoKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum DetoursPreviewContext: String {
    case local
    case remote
}

struct DetoursPreviewRequest {
    var sourceURL: URL
    var displayName: String
    var theme: Theme
    var fontSize: CGFloat
    var context: DetoursPreviewContext
    var wrapLines: Bool = true
}

struct DetoursPreviewLimits {
    var richRenderInputBytes: Int
    var generatedOutputBytes: Int
    var fallbackEdgeBytes: Int
    var timeoutSeconds: UInt64

    static let standard = DetoursPreviewLimits(
        richRenderInputBytes: 20 * 1_024 * 1_024,
        generatedOutputBytes: 200 * 1_024 * 1_024,
        fallbackEdgeBytes: 2 * 1_024 * 1_024,
        timeoutSeconds: 5
    )
}

enum DetoursPreviewGeneratorError: Error, Equatable {
    case missingPreviewAssets(URL)
}

protocol DetoursPreviewGenerating: AnyObject, Sendable {
    func previewURL(for request: DetoursPreviewRequest) async throws -> URL
}

final class DetoursPreviewGenerator: DetoursPreviewGenerating, @unchecked Sendable {
    static let shared = DetoursPreviewGenerator()

    private let fileManager: FileManager
    private let cacheRoot: URL
    private let assetRoot: URL
    private let limits: DetoursPreviewLimits
    let documentFormatVersion: String

    /// How the preview document itself is written. It belongs in the cache key alongside the file
    /// and the theme: without it, changing how previews are built leaves every file already
    /// previewed showing the old document forever, because nothing else about it has changed. Raise
    /// this whenever the generated document changes.
    static let currentDocumentFormatVersion = "15"

    /// How many lines of a file are built up front. Beyond this the rest is added as it is scrolled
    /// towards, which is almost never on a file of tens of thousands of lines.
    static let eagerLineLimit = 900

    /// How many lines each further chunk carries when it is asked for.
    static let chunkLineCount = 1200

    init(
        cacheRoot: URL? = nil,
        assetRoot: URL? = nil,
        limits: DetoursPreviewLimits = .standard,
        fileManager: FileManager = .default,
        documentFormatVersion: String = DetoursPreviewGenerator.currentDocumentFormatVersion
    ) {
        self.fileManager = fileManager
        self.cacheRoot = cacheRoot ?? Self.defaultCacheRoot(fileManager: fileManager)
        self.assetRoot = assetRoot ?? Self.defaultAssetRoot()
        self.limits = limits
        self.documentFormatVersion = documentFormatVersion
        try? Self.cleanStalePreviews(at: self.cacheRoot, fileManager: fileManager)
    }

    func previewURL(for request: DetoursPreviewRequest) async throws -> URL {
        try await withThrowingTaskGroup(of: URL.self) { group in
            group.addTask {
                try await self.generatePreview(for: request)
            }
            group.addTask {
                try await Task.sleep(nanoseconds: self.limits.timeoutSeconds * 1_000_000_000)
                return try self.timeoutFallback(for: request)
            }

            let result = try await group.next()!
            group.cancelAll()
            return result
        }
    }

    func cacheKey(for request: DetoursPreviewRequest, kind: DetoursPreviewKind) throws -> String {
        let metadata = try sourceMetadata(for: request.sourceURL)
        let manifestVersion = try previewAssetManifestVersion()
        let raw = [
            documentFormatVersion,
            request.sourceURL.path,
            "\(metadata.size)",
            "\(metadata.modified.timeIntervalSince1970)",
            kind.cacheComponent,
            themeIdentity(request.theme),
            "\(Int(request.fontSize.rounded()))",
            request.wrapLines ? "wrap" : "nowrap",
            manifestVersion,
            request.context.rawValue
        ].joined(separator: "|")

        return Self.sha256(raw)
    }

    private func timeoutFallback(for request: DetoursPreviewRequest) throws -> URL {
        let sample = (try? readSample(from: request.sourceURL)) ?? Data()
        let kind = DetoursPreviewKind.classify(url: request.sourceURL, sampleData: sample)
        guard kind.hasPlainTextFallback else {
            return request.sourceURL
        }
        return try generateFallbackPreview(
            for: request,
            kind: .plainText(language: "plaintext"),
            reason: "Rich preview generation timed out."
        )
    }

    private func generatePreview(for request: DetoursPreviewRequest) async throws -> URL {
        // Directories must never be rendered as a rich preview: reading their
        // contents yields an empty/erroring sample that misclassifies as text and
        // then fails generation. Hand the URL back so Quick Look shows the native
        // folder preview instead.
        var isDirectory: ObjCBool = false
        if fileManager.fileExists(atPath: request.sourceURL.path, isDirectory: &isDirectory),
           isDirectory.boolValue {
            return request.sourceURL
        }

        let sample = try readSample(from: request.sourceURL)
        if sample.isEmpty { return try notice("This file is empty.", for: request) }
        if let type = UTType(filenameExtension: request.sourceURL.pathExtension), type.conforms(to: .image) {
            // Keep vector and specialist formats with their native viewer.
            guard (CGImageSourceCopyTypeIdentifiers() as? [String])?.contains(type.identifier) == true else {
                return request.sourceURL
            }
            guard let image = CGImageSourceCreateWithURL(request.sourceURL as CFURL, nil),
                  CGImageSourceGetCount(image) > 0,
                  CGImageSourceCopyPropertiesAtIndex(image, 0, nil) != nil,
                  CGImageSourceGetStatusAtIndex(image, 0) == .statusComplete else {
                return try notice("This picture is damaged or has the wrong file extension.", for: request)
            }
            return request.sourceURL
        }
        let kind = DetoursPreviewKind.classify(url: request.sourceURL, sampleData: sample)
        guard kind.isSupported else {
            return request.sourceURL
        }

        try Task.checkCancellation()
        guard let data = try richInput(from: request.sourceURL) else {
            guard kind.hasPlainTextFallback else {
                return request.sourceURL
            }
            return try generateFallbackPreview(
                for: request,
                kind: kind,
                reason: "This file is too large for a rich Detours preview."
            )
        }

        let decoded = kind.readsAsText ? DetoursPreviewSource.decode(data) : (text: "", lossy: false)

        let document: GeneratedDocument
        switch kind {
        case .markdown:
            document = GeneratedDocument(html: markdownHTML(
                request: request,
                source: decoded.text,
                lossyDecode: decoded.lossy
            ))
        case .htmlDocument:
            document = GeneratedDocument(html: htmlPreviewHTML(
                request: request,
                kind: kind,
                source: decoded.text,
                lossyDecode: decoded.lossy
            ))
        case .sourceCode, .configuration, .plainText:
            document = sourceHTML(
                request: request,
                kind: kind,
                source: decoded.text,
                lossyDecode: decoded.lossy,
                fallbackReason: nil
            )
        case .delimitedTable:
            // One column means the separator was never found, which is a file this preview has
            // nothing to add to.
            guard let table = DetoursDelimitedTable.read(
                data: data,
                fileExtension: request.sourceURL.pathExtension
            ), table.columnCount > 1, let grid = Self.grid(from: table) else {
                return request.sourceURL
            }
            document = gridHTML(request: request, grid: grid, lossyDecode: false)
        case .wordDocument, .spreadsheet:
            // Password-protected Office documents can use an OLE wrapper instead of ZIP.
            if data.starts(with: [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1]) { return request.sourceURL }
            do {
                let archive = try DetoursOfficeArchive(data: data)
                if kind == .wordDocument {
                    document = wordHTML(request: request, document: try DetoursWordDocument.read(archive: archive))
                } else {
                    let workbook = try DetoursExcelWorkbook.read(archive: archive)
                    guard let generated = workbookHTML(request: request, workbook: workbook) else { return request.sourceURL }
                    document = generated
                }
            } catch DetoursOfficeArchiveError.encrypted, DetoursOfficeArchiveError.unsupportedCompression,
                    DetoursOfficeArchiveError.expansionLimitExceeded, DetoursExcelWorkbookError.strictFormat {
                return request.sourceURL
            } catch {
                return try notice("This document is damaged or has the wrong file extension.", for: request)
            }
        case .unsupported:
            return request.sourceURL
        }

        // Counted without copying the document: a preview near the ceiling is large enough that a
        // second copy of it is real memory.
        guard document.html.utf8.count <= limits.generatedOutputBytes else {
            guard kind.hasPlainTextFallback else {
                return request.sourceURL
            }
            return try generateFallbackPreview(
                for: request,
                kind: kind,
                reason: "The generated rich preview was too large, so Detours created a plain-text fallback."
            )
        }

        let key = try cacheKey(for: request, kind: kind)
        let entry = try prepareCacheEntry(for: key)
        let themeCSS = themeVariablesCSS(for: request.theme, fontSize: request.fontSize)
        try write(themeCSS, to: entry.supportDirectory.appendingPathComponent("theme.css"))
        for (name, contents) in document.supportFiles {
            try write(contents, to: entry.supportDirectory.appendingPathComponent(name))
        }

        try publish(document, at: entry.htmlURL)
        return entry.htmlURL
    }

    func noticeHTML(_ message: String, name: String, theme: Theme, fontSize: CGFloat) -> String {
        """
        <!doctype html><meta charset="utf-8">
        <style>
        \(themeVariablesCSS(for: theme, fontSize: fontSize))
        body { margin:0; min-height:100vh; display:grid; place-items:center; text-align:center;
               font:var(--detours-font-size) -apple-system; color:var(--detours-text-primary);
               background:var(--detours-background); overflow-wrap:anywhere }
        main { padding:2em } p { color:var(--detours-text-secondary) }
        </style>
        <main><strong>\(Self.escapeHTML(name))</strong><p>\(Self.escapeHTML(message))</p></main>
        """
    }

    private func notice(_ message: String, for request: DetoursPreviewRequest) throws -> URL {
        let html = noticeHTML(message, name: request.displayName, theme: request.theme, fontSize: request.fontSize)
        let directory = cacheRoot.appendingPathComponent(Self.sha256(html), isDirectory: true)
        try createUserOnlyDirectory(cacheRoot)
        try createUserOnlyDirectory(directory)
        let url = directory.appendingPathComponent("preview.html")
        try Task.checkCancellation()
        try write(html, to: url)
        return url
    }

    private func publish(_ document: GeneratedDocument, at htmlURL: URL) throws {
        for (index, chunk) in document.chunks.enumerated() {
            try Task.checkCancellation()
            try write(
                chunk,
                to: htmlURL.deletingLastPathComponent()
                    .appendingPathComponent(DetoursPreviewChunkHandler.chunkName(index + 1))
            )
        }
        try Task.checkCancellation()
        try write(document.html, to: htmlURL)
    }

    private func generateFallbackPreview(
        for request: DetoursPreviewRequest,
        kind: DetoursPreviewKind,
        reason: String
    ) throws -> URL {
        let key = try cacheKey(for: request, kind: kind) + "-fallback-" + Self.sha256(reason)
        let entry = try prepareCacheEntry(for: key)
        try write(themeVariablesCSS(for: request.theme, fontSize: request.fontSize), to: entry.supportDirectory.appendingPathComponent("theme.css"))
        let decoded = try DetoursPreviewSource.excerpt(
            from: request.sourceURL, edgeByteLimit: limits.fallbackEdgeBytes
        )
        let document = sourceHTML(
            request: request,
            kind: .plainText(language: "plaintext"),
            source: decoded.text,
            lossyDecode: decoded.lossy,
            fallbackReason: reason
        )
        try publish(document, at: entry.htmlURL)
        return entry.htmlURL
    }

    private func prepareCacheEntry(for key: String) throws -> (htmlURL: URL, supportDirectory: URL) {
        try createUserOnlyDirectory(cacheRoot)
        let entryDirectory = cacheRoot.appendingPathComponent(key, isDirectory: true)
        let supportDirectory = entryDirectory.appendingPathComponent("support", isDirectory: true)
        try createUserOnlyDirectory(entryDirectory)
        try createUserOnlyDirectory(supportDirectory)
        try copySupportAssets(to: supportDirectory)
        return (entryDirectory.appendingPathComponent("preview.html"), supportDirectory)
    }

    private func copySupportAssets(to supportDirectory: URL) throws {
        let required = [
            "vendor/markdown-it.min.js",
            "vendor/dompurify.min.js",
            "vendor/highlight.min.js",
            "vendor/highlight-github.min.css",
            "vendor/highlight-github-dark.min.css",
            "detours/markdown-renderer.js",
            "detours/preview-runtime.js",
            "detours/preview-lazy.js",
            "detours/preview.css"
        ]

        for relativePath in required {
            let source = assetRoot.appendingPathComponent(relativePath)
            guard fileManager.fileExists(atPath: source.path) else {
                throw DetoursPreviewGeneratorError.missingPreviewAssets(source)
            }
            let destination = supportDirectory.appendingPathComponent(source.lastPathComponent)
            if fileManager.fileExists(atPath: destination.path) {
                try fileManager.removeItem(at: destination)
            }
            try fileManager.copyItem(at: source, to: destination)
        }
    }

    private func richInput(from sourceURL: URL) throws -> Data? {
        guard try sourceMetadata(for: sourceURL).size <= limits.richRenderInputBytes else { return nil }
        let handle = try FileHandle(forReadingFrom: sourceURL)
        defer { try? handle.close() }
        return try DetoursPreviewSource.richInput(from: handle, byteLimit: limits.richRenderInputBytes)
    }

    private func readSample(from url: URL) throws -> Data {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        return try handle.read(upToCount: 8192) ?? Data()
    }

    private func sourceMetadata(for url: URL) throws -> (size: Int64, modified: Date) {
        let attributes = try fileManager.attributesOfItem(atPath: url.path)
        let size = (attributes[.size] as? NSNumber)?.int64Value ?? 0
        let modified = attributes[.modificationDate] as? Date ?? Date.distantPast
        return (size, modified)
    }

    private func previewAssetManifestVersion() throws -> String {
        let data = try Data(contentsOf: assetRoot.appendingPathComponent("manifest.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        return object?["assetManifestVersion"] as? String ?? "unknown"
    }

    private func createUserOnlyDirectory(_ url: URL) throws {
        try fileManager.createDirectory(
            at: url,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: NSNumber(value: 0o700)]
        )
        try fileManager.setAttributes([.posixPermissions: NSNumber(value: 0o700)], ofItemAtPath: url.path)
    }

    private func write(_ string: String, to url: URL) throws {
        try string.data(using: .utf8)?.write(to: url, options: .atomic)
        try fileManager.setAttributes([.posixPermissions: NSNumber(value: 0o600)], ofItemAtPath: url.path)
    }

    private static func defaultCacheRoot(fileManager: FileManager) -> URL {
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first ?? fileManager.temporaryDirectory
        return caches.appendingPathComponent("Detours", isDirectory: true).appendingPathComponent("previews", isDirectory: true)
    }

    private static func defaultAssetRoot() -> URL {
        if let resourceURL = Bundle.main.resourceURL?.appendingPathComponent("PreviewAssets", isDirectory: true),
           FileManager.default.fileExists(atPath: resourceURL.path) {
            return resourceURL
        }
        return URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("resources", isDirectory: true)
            .appendingPathComponent("PreviewAssets", isDirectory: true)
    }

    private static func cleanStalePreviews(at cacheRoot: URL, fileManager: FileManager) throws {
        guard fileManager.fileExists(atPath: cacheRoot.path) else { return }
        let cutoff = Date().addingTimeInterval(-7 * 24 * 60 * 60)
        let entries = try fileManager.contentsOfDirectory(
            at: cacheRoot,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        )
        for entry in entries {
            let modified = try entry.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate ?? Date()
            if modified < cutoff {
                try? fileManager.removeItem(at: entry)
            }
        }
    }

    private static func sha256(_ raw: String) -> String {
        SHA256.hash(data: Data(raw.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func escapeHTML(_ raw: String) -> String {
        raw.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&#39;")
    }
}
