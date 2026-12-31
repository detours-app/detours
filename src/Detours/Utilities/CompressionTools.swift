import DetoursProcess
import Foundation

enum ArchiveFormat: String, CaseIterable, Codable {
    case zip
    case sevenZ
    case tarGz
    case tarBz2
    case tarXz
    case rar

    static let writableFormats: [ArchiveFormat] = [.zip, .sevenZ, .tarGz, .tarBz2, .tarXz]

    var supportsCreation: Bool { Self.writableFormats.contains(self) }

    var displayName: String {
        switch self {
        case .zip: return "ZIP"
        case .sevenZ: return "7Z"
        case .tarGz: return "TAR.GZ"
        case .tarBz2: return "TAR.BZ2"
        case .tarXz: return "TAR.XZ"
        case .rar: return "RAR"
        }
    }

    var fileExtension: String {
        switch self {
        case .zip: return "zip"
        case .sevenZ: return "7z"
        case .tarGz: return "tar.gz"
        case .tarBz2: return "tar.bz2"
        case .tarXz: return "tar.xz"
        case .rar: return "rar"
        }
    }

    var description: String {
        switch self {
        case .zip: return "Works with most archive apps."
        case .sevenZ: return "Often makes smaller archives."
        case .tarGz: return "Fast. No password protection."
        case .tarBz2: return "Can make smaller archives than TAR.GZ but takes longer. No password protection."
        case .tarXz: return "Often makes the smallest TAR archives but takes the longest. No password protection."
        case .rar: return "Extraction only."
        }
    }

    var supportsPassword: Bool {
        switch self {
        case .zip, .sevenZ, .rar: true
        case .tarGz, .tarBz2, .tarXz: false
        }
    }

    var requiredTools: [CompressionTool] {
        switch self {
        case .zip: return [.zip]
        case .sevenZ: return [.sevenZip]
        case .tarGz: return [.tar]
        case .tarBz2: return [.tar]
        case .tarXz: return [.tar]
        case .rar: return []
        }
    }

    var extractionTools: [CompressionTool] {
        switch self {
        case .zip: return [.ditto]
        case .sevenZ: return [.sevenZip]
        case .tarGz, .tarBz2, .tarXz: return [.tar]
        case .rar: return []
        }
    }

    static func detect(from url: URL) -> ArchiveFormat? {
        let name = url.lastPathComponent.lowercased()
        if name.hasSuffix(".tar.gz") || name.hasSuffix(".tgz") { return .tarGz }
        if name.hasSuffix(".tar.bz2") || name.hasSuffix(".tbz2") { return .tarBz2 }
        if name.hasSuffix(".tar.xz") || name.hasSuffix(".txz") { return .tarXz }
        switch url.pathExtension.lowercased() {
        case "zip": return .zip
        case "7z": return .sevenZ
        case "rar": return .rar
        default: return RarVolumeSet.isCandidate(url.lastPathComponent) ? .rar : nil
        }
    }
}

enum ArchivePasswordValidation {
    static let zipByteLimitMessage = ZipProtection.legacyLimit

    static func errorMessage(for password: String, format: ArchiveFormat, protection: ZipProtection = .strong) -> String? {
        format == .zip ? protection.validationMessage(for: password) : nil
    }

    static func validate(_ password: String, format: ArchiveFormat, protection: ZipProtection = .strong) throws {
        if let message = errorMessage(for: password, format: format, protection: protection) {
            throw FileOperationError.archivePasswordInvalid(message)
        }
    }
}

enum CompressionTool: String {
    case zip
    case unzip
    case sevenZip
    case tar
    case gzip
    case bzip2
    case ditto

    var path: String {
        switch self {
        case .zip: return "/usr/bin/zip"
        case .unzip: return "/usr/bin/unzip"
        case .sevenZip:
            #if DEBUG
            if Bundle.main.bundleURL.pathExtension != "app" {
                return URL(fileURLWithPath: #filePath).deletingLastPathComponent()
                    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
                    .appendingPathComponent(".build/app/Detours.app/Contents/MacOS/7zz").path
            }
            #endif
            return Bundle.main.bundleURL.appendingPathComponent("Contents/MacOS/7zz").path
        case .tar: return "/usr/bin/tar"
        case .gzip: return "/usr/bin/gzip"
        case .bzip2: return "/usr/bin/bzip2"
        case .ditto: return "/usr/bin/ditto"
        }
    }

    var displayName: String {
        switch self {
        case .zip: return "zip"
        case .unzip: return "unzip"
        case .sevenZip: return "7z"
        case .tar: return "tar"
        case .gzip: return "gzip"
        case .bzip2: return "bzip2"
        case .ditto: return "ditto"
        }
    }
}

enum CompressionTools {
    nonisolated(unsafe) private static var cache: [CompressionTool: Bool] = [:]

    static func isAvailable(_ tool: CompressionTool) -> Bool {
        if let cached = cache[tool] {
            return cached
        }
        let available = FileManager.default.fileExists(atPath: tool.path)
        cache[tool] = available
        return available
    }

    static func isFormatAvailable(_ format: ArchiveFormat) -> Bool {
        format.supportsCreation && format.requiredTools.allSatisfy { isAvailable($0) }
    }

    static func unavailableToolName(for format: ArchiveFormat) -> String? {
        for tool in format.requiredTools where !isAvailable(tool) {
            return tool.displayName
        }
        return nil
    }

    static func canExtract(_ format: ArchiveFormat) -> Bool {
        format.extractionTools.allSatisfy { isAvailable($0) }
    }

    static func isExtractable(_ url: URL) -> Bool {
        guard let format = ArchiveFormat.detect(from: url) else { return false }
        return canExtract(format)
    }
}
