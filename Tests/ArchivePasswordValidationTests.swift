import DetoursProcess
import XCTest
@testable import Detours

@MainActor
final class ArchivePasswordValidationTests: XCTestCase {
    func testZipPasswordByteLimit() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let source = try createTestFile(in: temp, name: "secret.txt", content: "local secret")
        let eightyBytes = String(repeating: "a", count: 80)
        let eightyOneBytes = String(repeating: "a", count: 81)
        let multibyteEightyOneBytes = String(repeating: "a", count: 79) + "é"

        XCTAssertNoThrow(try ArchivePasswordValidation.validate(eightyBytes, format: .zip, protection: .legacy))
        XCTAssertEqual(
            ArchivePasswordValidation.errorMessage(for: eightyOneBytes, format: .zip, protection: .legacy),
            ArchivePasswordValidation.zipByteLimitMessage
        )
        XCTAssertEqual(
            ArchivePasswordValidation.errorMessage(for: multibyteEightyOneBytes, format: .zip, protection: .legacy),
            ArchivePasswordValidation.zipByteLimitMessage
        )
        XCTAssertNil(
            ArchivePasswordValidation.errorMessage(for: String(repeating: "z", count: 200), format: .sevenZ)
        )

        let model = ArchiveModel(sourceURLs: [source])
        model.format = .zip
        model.includePassword = true
        model.protection = .legacy
        model.password = multibyteEightyOneBytes
        XCTAssertEqual(model.validationError, ArchivePasswordValidation.zipByteLimitMessage)

        do {
            _ = try await FileOperationQueue.shared.archive(
                items: [source],
                format: .zip,
                archiveName: "must-not-launch",
                password: eightyOneBytes,
                protection: .legacy
            )
            XCTFail("Expected local ZIP password preflight")
        } catch FileOperationError.archivePasswordInvalid(let message) {
            XCTAssertEqual(message, ArchivePasswordValidation.zipByteLimitMessage)
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: temp.appendingPathComponent("must-not-launch.zip").path))
    }

    func testProtectionIsLocalAndRememberedOnlyAfterConfirming() throws {
        let suite = "ArchiveTest-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let urls = [FileManager.default.temporaryDirectory.appendingPathComponent("picture.png")]
        let model = ArchiveModel(sourceURLs: urls, defaults: defaults)
        XCTAssertFalse(model.showsProtection)
        model.includePassword = true
        XCTAssertTrue(model.showsProtection)
        XCTAssertEqual(model.protection, .strong)
        XCTAssertFalse(model.isValid)
        model.password = String(repeating: "a", count: 99)
        XCTAssertNil(model.validationError)
        for invalid in ["é", "😀", String(repeating: "a", count: 100)] {
            model.password = invalid
            XCTAssertEqual(model.validationError, ZipProtection.strongLimit)
        }
        model.password = "valid"
        model.protection = .legacy
        XCTAssertEqual(ArchiveModel(sourceURLs: urls, defaults: defaults).protection, .strong)
        model.saveChoices()
        XCTAssertEqual(ArchiveModel(sourceURLs: urls, defaults: defaults).protection, .legacy)
        model.format = .sevenZ
        XCTAssertFalse(model.showsProtection)
        XCTAssertEqual(model.selectedProtection, .strong)
        let server = ArchiveModel(sourceURLs: urls, local: false, defaults: defaults)
        server.includePassword = true
        server.password = "é"
        XCTAssertFalse(server.showsProtection)
        XCTAssertEqual(server.selectedProtection, .strong)
        XCTAssertEqual(server.validationError, ZipProtection.strongLimit)
    }

    func testEmptyPasswordOnlyDisablesArchive() {
        let model = ArchiveModel(sourceURLs: [URL(fileURLWithPath: "/tmp/list.csv")])
        model.format = .zip
        model.includePassword = true
        XCTAssertNil(model.validationError)
        XCTAssertNil(model.passwordProblem)
        XCTAssertFalse(model.isValid)
        model.password = "secret"
        XCTAssertTrue(model.isValid)
    }
}
