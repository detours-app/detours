import Foundation
import RemoteOperationSupport
import XCTest
@testable import Detours
@testable import detours_server

@MainActor
final class ServerOperationCrossVolumeTrashTests: XCTestCase {
    func testTrashAndRestoreUseSourceVolumeWhenHomeIsElsewhere() async throws {
        try await withFixture { fixture in
            let service = try await fixture.service()
            let target = fixture.root.appendingPathComponent("off-volume-target")
            let contents = Data("target and original contents".utf8)
            try contents.write(to: target)
            for symbolicLink in [false, true] {
                let source = fixture.mount.appendingPathComponent(symbolicLink ? "link" : "file")
                if symbolicLink {
                    try FileManager.default.createSymbolicLink(atPath: source.path, withDestinationPath: target.path)
                } else {
                    try contents.write(to: source)
                }
                let (request, intent) = try fixture.trash(source, epoch: service.journal.epoch)
                _ = try await service.accept(request, intent: intent)
                let trashed = try await service.execute(request)
                XCTAssertEqual(trashed.outcome, .committed, trashed.failure ?? "Trash did not commit")
                XCTAssertNil(trashed.failure)
                XCTAssertEqual(trashed.sourceDisposition, .confirmed)
                let effect = try XCTUnwrap(trashed.effects.first)
                XCTAssertEqual(effect.observation.identity, intent.sourceObservations.first?.identity)
                let stored = try fixture.url(effect.location)
                try fixture.assertSameDirectory(stored.deletingLastPathComponent(), fixture.privateTrash.appendingPathComponent("files"))
                XCTAssertEqual(try OperationDirectory(path: Data(stored.deletingLastPathComponent().path.utf8)).identity.volume,
                               try OperationDirectory(path: Data(fixture.mount.path.utf8)).identity.volume)
                XCTAssertEqual(try fixture.observe(source), .missing)
                XCTAssertEqual(try Data(contentsOf: target), contents, "Trash must not follow a link to its off-volume target")
                if symbolicLink {
                    XCTAssertEqual(try FileManager.default.destinationOfSymbolicLink(atPath: stored.path), target.path)
                } else {
                    XCTAssertEqual(try Data(contentsOf: stored), contents)
                }
                let information = try fixture.url(XCTUnwrap(trashed.plannedPaths?.last))
                XCTAssertTrue(try String(contentsOf: information, encoding: .utf8).contains("Path=\(source.lastPathComponent)\n"))
                let repeated = try await service.execute(request)
                XCTAssertEqual(repeated, trashed, "Repeating Trash must return the recorded result")
                let restored = try await fixture.restore(trashed, service: service)
                XCTAssertEqual(restored.outcome, .committed, restored.failure ?? "Restore did not commit")
                XCTAssertNil(restored.failure)
                XCTAssertEqual(restored.effects.first?.observation.identity, effect.observation.identity)
                XCTAssertEqual(try fixture.observe(stored), .missing)
                XCTAssertEqual(try fixture.observe(information), .missing)
                XCTAssertEqual(try service.status(request).receipt?.recovery, [])
                if symbolicLink {
                    XCTAssertEqual(try FileManager.default.destinationOfSymbolicLink(atPath: source.path), target.path)
                } else {
                    XCTAssertEqual(try Data(contentsOf: source), contents)
                }
                XCTAssertEqual(try Data(contentsOf: target), contents)
            }
            XCTAssertFalse(FileManager.default.fileExists(atPath: fixture.root.appendingPathComponent(".local/share/Trash").path),
                           "Off-volume Trash must not create a home Trash destination")
        }
    }

    func testSharedStickyTrashUsesPrivateAccountDirectoryAndRecordedRestorePaths() async throws {
        try await withFixture { fixture in
            let shared = fixture.mount.appendingPathComponent(".Trash")
            try FileManager.default.createDirectory(at: shared, withIntermediateDirectories: false)
            try FileManager.default.setAttributes([.posixPermissions: 0o1777], ofItemAtPath: shared.path)
            let source = fixture.mount.appendingPathComponent("shared-source")
            let contents = Data("shared trash contents".utf8)
            try contents.write(to: source)
            let service = try await fixture.service()
            let (request, intent) = try fixture.trash(source, epoch: service.journal.epoch)
            _ = try await service.accept(request, intent: intent)
            let trashed = try await service.execute(request)
            XCTAssertEqual(trashed.outcome, .committed, trashed.failure ?? "Shared Trash did not commit")
            XCTAssertNil(trashed.failure)
            let accountTrash = shared.appendingPathComponent(String(getuid()))
            let stored = try fixture.url(XCTUnwrap(trashed.effects.first?.location))
            try fixture.assertSameDirectory(stored.deletingLastPathComponent(), accountTrash.appendingPathComponent("files"))
            for directory in [accountTrash, accountTrash.appendingPathComponent("files"), accountTrash.appendingPathComponent("info")] {
                XCTAssertEqual((try FileManager.default.attributesOfItem(atPath: directory.path)[.posixPermissions] as? NSNumber)?.intValue,
                               0o700, "Each account-owned Trash directory must be private")
            }
            XCTAssertEqual(try Data(contentsOf: stored), contents)
            let information = try fixture.url(XCTUnwrap(trashed.plannedPaths?.last))
            let restored = try await fixture.restore(trashed, service: service)
            XCTAssertEqual(restored.outcome, .committed, restored.failure ?? "Shared Trash restore did not commit")
            XCTAssertNil(restored.failure)
            XCTAssertEqual(try Data(contentsOf: source), contents)
            XCTAssertEqual(try fixture.observe(information), .missing)
            XCTAssertEqual(try service.status(request).receipt?.recovery, [])
            XCTAssertFalse(FileManager.default.fileExists(atPath: fixture.privateTrash.path))
        }
    }

    func testUnsafeVolumeTrashLeavesSourceUnchanged() async throws {
        try await withFixture { fixture in
            try FileManager.default.createDirectory(at: fixture.privateTrash, withIntermediateDirectories: false)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: fixture.privateTrash.path)
            let source = fixture.mount.appendingPathComponent("private-source")
            let contents = Data("must stay at source".utf8)
            try contents.write(to: source)
            let service = try await fixture.service()
            let (request, intent) = try fixture.trash(source, epoch: service.journal.epoch)
            _ = try await service.accept(request, intent: intent)
            let result = try await service.execute(request)
            XCTAssertEqual(result.outcome, .failedUnchanged, "An unusable Trash must fail before moving the source")
            XCTAssertEqual(result.sourceDisposition, .present)
            XCTAssertTrue(result.effects.isEmpty)
            XCTAssertTrue(result.recovery.isEmpty)
            XCTAssertTrue(result.failure?.contains("writable and private") == true, result.failure ?? "Missing failure reason")
            XCTAssertEqual(try Data(contentsOf: source), contents)
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: fixture.privateTrash.path), [])
            let repeated = try await service.execute(request)
            XCTAssertEqual(repeated, result)
        }
    }

    func testUnsafeSharedTrashFallsBackWithoutChangingSharedContents() async throws {
        try await withFixture { fixture in
            let service = try await fixture.service()
            for variant in ["nonsticky", "symlink", "nonprivate-account"] {
                let shared = fixture.mount.appendingPathComponent(".Trash")
                let preserved: URL
                switch variant {
                case "symlink":
                    preserved = fixture.root.appendingPathComponent("shared-link-target")
                    try FileManager.default.createDirectory(at: preserved, withIntermediateDirectories: false,
                                                            attributes: [.posixPermissions: 0o1777])
                    try FileManager.default.createSymbolicLink(atPath: shared.path, withDestinationPath: preserved.path)
                case "nonprivate-account":
                    try FileManager.default.createDirectory(at: shared, withIntermediateDirectories: false)
                    try FileManager.default.setAttributes([.posixPermissions: 0o1777], ofItemAtPath: shared.path)
                    preserved = shared.appendingPathComponent(String(getuid()))
                    try FileManager.default.createDirectory(at: preserved, withIntermediateDirectories: false)
                    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: preserved.path)
                default:
                    preserved = shared
                    try FileManager.default.createDirectory(at: shared, withIntermediateDirectories: false)
                    try FileManager.default.setAttributes([.posixPermissions: 0o777], ofItemAtPath: shared.path)
                }
                let sentinel = preserved.appendingPathComponent("untouched")
                let sentinelContents = Data("shared contents remain unchanged".utf8)
                try sentinelContents.write(to: sentinel)
                let source = fixture.mount.appendingPathComponent(variant)
                let contents = Data("fall back for \(variant)".utf8)
                try contents.write(to: source)
                let (request, intent) = try fixture.trash(source, epoch: service.journal.epoch)
                _ = try await service.accept(request, intent: intent)
                let result = try await service.execute(request)
                XCTAssertEqual(result.outcome, .committed, "\(variant): \(result.failure ?? "Trash did not commit")")
                XCTAssertNil(result.failure)
                let stored = try fixture.url(XCTUnwrap(result.effects.first?.location))
                try fixture.assertSameDirectory(stored.deletingLastPathComponent(), fixture.privateTrash.appendingPathComponent("files"))
                XCTAssertEqual(try Data(contentsOf: stored), contents)
                XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: preserved.path), ["untouched"])
                XCTAssertEqual(try Data(contentsOf: sentinel), sentinelContents)
                let restored = try await fixture.restore(result, service: service)
                XCTAssertEqual(restored.outcome, .committed, restored.failure ?? "Fallback Trash restore did not commit")
                XCTAssertNil(restored.failure)
                XCTAssertEqual(try Data(contentsOf: source), contents)
                XCTAssertEqual(try service.status(request).receipt?.recovery, [])
                try FileManager.default.moveItem(at: shared, to: fixture.mount.appendingPathComponent("preserved-\(variant)"))
            }
        }
    }

    func testReplacementBackupUsesSourceVolumeTrash() async throws {
        try await withFixture { fixture in
            let source = fixture.mount.appendingPathComponent("replacement")
            let original = Data("displaced original".utf8)
            let incoming = Data("new destination".utf8)
            try original.write(to: source)
            let service = try await fixture.service()
            let directory = try OperationDirectory(path: Data(fixture.mount.path.utf8))
            let approved = try directory.observe(Data(source.lastPathComponent.utf8))
            let intent = OperationIntent(id: .init(operation: UUID(), item: UUID()), action: .copy, sources: [],
                                         destination: fixture.location(source), sourceObservations: [], conflict: .replace(approved),
                                         payloadProof: try OperationContentProof.data(incoming))
            let request = try fixture.request(intent, epoch: service.journal.epoch)
            _ = try await service.accept(request, intent: intent)
            _ = try await service.prepareUpload(request, contents: incoming)
            let result = try await service.commit(request)
            XCTAssertEqual(result.outcome, .committed, result.failure ?? "Replacement did not commit")
            XCTAssertNil(result.failure, "The displaced original must reach Trash without a handoff failure")
            XCTAssertEqual(try Data(contentsOf: source), incoming)
            let retained = try XCTUnwrap(result.recovery.first { $0.purpose == .displacedOriginal })
            let stored = try fixture.url(XCTUnwrap(retained.knownLocation))
            try fixture.assertSameDirectory(stored.deletingLastPathComponent(), fixture.privateTrash.appendingPathComponent("files"))
            XCTAssertEqual(try Data(contentsOf: stored), original)
            let information = try fixture.url(XCTUnwrap(result.plannedPaths?.last))
            let occupied = try await fixture.restore(result, service: service, retained: retained)
            XCTAssertEqual(occupied.outcome, .failedUnchanged)
            XCTAssertEqual(try Data(contentsOf: source), incoming, "Restore must not overwrite the replacement")
            XCTAssertEqual(try Data(contentsOf: stored), original)
            try FileManager.default.moveItem(at: source, to: fixture.mount.appendingPathComponent("preserved-replacement"))
            let restored = try await fixture.restore(result, service: service, retained: retained)
            XCTAssertEqual(restored.outcome, .committed, restored.failure ?? "Replacement restore did not commit")
            XCTAssertNil(restored.failure)
            XCTAssertEqual(try Data(contentsOf: source), original)
            XCTAssertEqual(try Data(contentsOf: fixture.mount.appendingPathComponent("preserved-replacement")), incoming)
            XCTAssertEqual(try fixture.observe(information), .missing)
            XCTAssertEqual(try service.status(request).receipt?.recovery, [])
        }
    }

    private func withFixture(_ body: (Fixture) async throws -> Void) async throws {
        let fixture = try Fixture()
        do {
            try await fixture.attach()
        } catch {
            try FileManager.default.removeItem(at: fixture.root)
            throw error
        }
        do {
            XCTAssertNotEqual(try OperationDirectory(path: Data(fixture.root.path.utf8)).identity.volume,
                              try OperationDirectory(path: Data(fixture.mount.path.utf8)).identity.volume,
                              "This regression requires an actual separate filesystem")
            try await body(fixture)
        } catch {
            do { try await fixture.cleanup() } catch { XCTFail("Cross-volume Trash fixture cleanup failed: \(error)") }
            throw error
        }
        try await fixture.cleanup()
    }

    private struct Fixture {
        let root: URL
        let mount: URL
        let account = OperationAccount(hostIdentity: "cross-volume-fixture", accountIdentity: "fixture-user")
        var image: URL { root.appendingPathComponent("volume.sparsebundle") }
        var privateTrash: URL { mount.appendingPathComponent(".Trash-\(getuid())") }

        init() throws {
            root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).resolvingSymlinksInPath()
            mount = root.appendingPathComponent("mounted")
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
            try FileManager.default.createDirectory(at: mount, withIntermediateDirectories: false)
        }

        func attach() async throws {
            try await diskImage(["create", "-quiet", "-size", "64m", "-type", "SPARSEBUNDLE", "-fs", "HFS+",
                                 "-volname", "Detours Volume Trash", image.path])
            try await diskImage(["attach", "-quiet", "-nobrowse", "-owners", "on", "-mountpoint", mount.path, image.path])
        }

        func cleanup() async throws {
            try await diskImage(["detach", "-quiet", mount.path])
            try FileManager.default.removeItem(at: root)
        }

        func service() async throws -> ServerOperationService {
            try await ServerOperationService(root: root.appendingPathComponent("journal"), account: account, homeDirectory: root)
        }

        func location(_ url: URL) -> OperationLocation {
            OperationLocation(account: account, path: .unix(Data(url.path.utf8)))
        }

        func url(_ location: OperationLocation) throws -> URL {
            guard case .unix(let bytes) = location.path else { throw OperationFilesystemError.invalidPath }
            return URL(fileURLWithPath: try XCTUnwrap(String(data: bytes, encoding: .utf8)))
        }

        func observe(_ url: URL) throws -> OperationLookup<OperationObservation> {
            try OperationDirectory(path: Data(url.deletingLastPathComponent().path.utf8)).lookup(Data(url.lastPathComponent.utf8))
        }

        func assertSameDirectory(_ actual: URL, _ expected: URL, file: StaticString = #filePath, line: UInt = #line) throws {
            XCTAssertEqual(try OperationDirectory(path: Data(actual.path.utf8)).identity,
                           try OperationDirectory(path: Data(expected.path.utf8)).identity, file: file, line: line)
        }

        func request(_ intent: OperationIntent, epoch: UUID) throws -> OperationRequestIdentity {
            OperationRequestIdentity(id: intent.id, account: account, epoch: epoch,
                                     intentDigest: try OperationContentProof.data(intent.canonicalData()).sha256)
        }

        func trash(_ source: URL, epoch: UUID) throws -> (OperationRequestIdentity, OperationIntent) {
            let directory = try OperationDirectory(path: Data(source.deletingLastPathComponent().path.utf8))
            let observed = try directory.proveObject(Data(source.lastPathComponent.utf8), progress: { _ in })
            let intent = OperationIntent(id: .init(operation: UUID(), item: UUID()), action: .trash, sources: [location(source)],
                                         destination: nil, sourceObservations: [observed], conflict: .createNew)
            return (try request(intent, epoch: epoch), intent)
        }

        func restore(_ receipt: OperationReceipt, service: ServerOperationService,
                     retained: OperationRecoveryReference? = nil) async throws -> OperationReceipt {
            let recovery = try XCTUnwrap(retained ?? receipt.recovery.first { $0.purpose == .sourceTrash })
            let source = try XCTUnwrap(recovery.knownLocation)
            let sourceURL = try url(source)
            let directory = try OperationDirectory(path: Data(sourceURL.deletingLastPathComponent().path.utf8))
            let observed = try directory.proveObject(Data(sourceURL.lastPathComponent.utf8), progress: { _ in })
            let intent = OperationIntent(id: .init(operation: UUID(), item: UUID()), action: .restore, sources: [source],
                                         destination: recovery.original, sourceObservations: [observed], conflict: .createNew,
                                         reverses: receipt.id)
            let request = try request(intent, epoch: receipt.epoch)
            _ = try await service.accept(request, intent: intent)
            let result = try await service.execute(request)
            let repeated = try await service.execute(request)
            XCTAssertEqual(repeated, result, "Repeated restore must return its recorded result")
            return result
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
                let status = try worker.waitForExit()
                worker.finishDiagnostics()
                return status
            }
            guard result == 0 else {
                throw NSError(domain: "Detours.CrossVolumeTrashFixture", code: Int(result),
                              userInfo: [NSLocalizedDescriptionKey: worker.diagnostics])
            }
        }
    }
}
