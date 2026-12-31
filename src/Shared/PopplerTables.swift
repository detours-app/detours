#if os(Linux)
import Foundation

enum PopplerTables {
    static func install(in folder: URL) throws -> URL {
        let tables = folder.appendingPathComponent("poppler-data-0.4.12")
        let fm = FileManager.default
        guard fm.isExecutableFile(atPath: folder.appendingPathComponent("pdftotext").path) else { throw ContentSkip.pdfReaderUnavailable }
        if fm.fileExists(atPath: tables.appendingPathComponent("cMap/Adobe-Japan1/90ms-RKSJ-H").path) { return tables }
        let input = try FileHandle(forReadingFrom: folder.appendingPathComponent("poppler-data.zip"))
        let stage = folder.appendingPathComponent(".detours-extract-" + UUID().uuidString)
        try fm.createDirectory(at: stage, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        do {
            _ = try SevenZipArchiveReader.read(input: input, format: .zip, password: nil, output: { item in
                guard item.symbolicLink == nil, item.hardLink == nil, !item.name.hasPrefix("/"),
                      !item.name.split(separator: "/").contains("..") else { throw ContentSkip.unreadable }
                let file = stage.appendingPathComponent(item.name)
                try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
                let fd = open(file.path, O_CREAT | O_EXCL | O_WRONLY | O_NOFOLLOW, 0o600)
                guard fd >= 0 else { throw ContentSkip.unreadable }
                return FileHandle(fileDescriptor: fd, closeOnDealloc: true)
            }, progress: { _ in })
            try fm.moveItem(at: stage, to: tables)
        } catch {
            if stage.lastPathComponent.hasPrefix(".detours-extract-") { try? fm.removeItem(at: stage) }
            guard fm.fileExists(atPath: tables.appendingPathComponent("cMap/Adobe-Japan1/90ms-RKSJ-H").path) else { throw error }
        }
        return tables
    }
}
#endif
