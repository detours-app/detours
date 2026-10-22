import AppKit
import XCTest
@testable import Detours

@MainActor
final class DiskImageDropTests: XCTestCase {
    func testReadOnlyImageApplicationsLinkCopiesWithoutRemovingSource() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("Detours-DiskImageDrop-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        defer {
            do { try FileManager.default.removeItem(at: root) } catch { XCTFail("Fixture cleanup failed: \(error)") }
        }
        let contents = root.appendingPathComponent("contents")
        let destination = root.appendingPathComponent("Applications")
        let mount = root.appendingPathComponent("mounted")
        let image = root.appendingPathComponent("installer.dmg")
        let bundlePath = "Example.app/Contents/payload"
        let bytes = Data("application payload".utf8)
        try FileManager.default.createDirectory(at: contents.appendingPathComponent("Example.app/Contents"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: false)
        try FileManager.default.createDirectory(at: mount, withIntermediateDirectories: false)
        try bytes.write(to: contents.appendingPathComponent(bundlePath))
        try FileManager.default.createSymbolicLink(at: contents.appendingPathComponent("Applications"), withDestinationURL: destination)
        try await diskImage(["create", "-quiet", "-srcfolder", contents.path, "-format", "UDRO", "-fs", "HFS+", image.path])
        try await diskImage(["attach", "-quiet", "-readonly", "-nobrowse", "-mountpoint", mount.path, image.path])
        do {
            try await assertImageDrop(mount: mount, destination: destination, bundlePath: bundlePath, bytes: bytes)
            try await diskImage(["detach", "-quiet", mount.path])
        } catch {
            do { try await diskImage(["detach", "-quiet", mount.path]) } catch { XCTFail("Fixture detach failed: \(error)") }
            throw error
        }
    }

    private func assertImageDrop(mount: URL, destination: URL, bundlePath: String, bytes: Data) async throws {
        XCTAssertEqual(try mount.resourceValues(forKeys: [.volumeIsReadOnlyKey]).volumeIsReadOnly, true)
        let link = FileItem(url: mount.appendingPathComponent("Applications"))
        XCTAssertTrue(link.isDirectory)
        XCTAssertTrue(link.isSymbolicLink)
        let target = try XCTUnwrap(link.dropDestinationLocation)
        let source = Location.local(mount.appendingPathComponent("Example.app"))
        let operation = FileDropOperationResolver.resolve(sources: [source], destination: target, modifiers: [])
        XCTAssertEqual(target.url.resolvingSymlinksInPath(), destination.resolvingSymlinksInPath())
        XCTAssertEqual(operation, .copy, "A disk-image install must never try to remove the source")
        guard operation == .copy else { return }
        let results = try await FileOperationQueue.shared.copy(items: [source], to: target)
        XCTAssertEqual(results.map { $0.url.resolvingSymlinksInPath() }, [destination.appendingPathComponent("Example.app").resolvingSymlinksInPath()])
        XCTAssertEqual(try Data(contentsOf: destination.appendingPathComponent(bundlePath)), bytes)
        XCTAssertEqual(try Data(contentsOf: mount.appendingPathComponent(bundlePath)), bytes)
    }

    private func diskImage(_ arguments: [String]) async throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
        process.arguments = arguments
        let worker = RemoteProcessWorker(process: process)
        let result = try await worker.perform { worker in
            try worker.start()
            worker.closeInput()
            while !(try worker.read(maximumBytes: 4096)).isEmpty {}
            let result = try worker.waitForExit()
            worker.finishDiagnostics()
            return result
        }
        guard result == 0 else {
            throw NSError(domain: "Detours.DiskImageFixture", code: Int(result),
                          userInfo: [NSLocalizedDescriptionKey: worker.diagnostics])
        }
    }
}
