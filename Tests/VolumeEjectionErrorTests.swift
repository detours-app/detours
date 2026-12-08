import XCTest
@testable import Detours

final class VolumeEjectionErrorTests: XCTestCase {
    func testBusyDiskExplainsHowToRetry() {
        let failure = VolumeEjectionError(status: 16, output: "hdiutil: couldn't unmount disk5 - Resource busy")
        XCTAssertEqual(
            VolumeEjectionError.message(for: failure),
            "A file or app is using the disk. Close files and apps using it, then try ejecting it again."
        )
    }

    func testUnmountFailureDoesNotInventBusyReason() {
        let failure = VolumeEjectionError(
            status: 1, output: "Unmount of disk4 failed: at least one volume could not be unmounted"
        )
        XCTAssertTrue(failure.localizedDescription.contains("macOS could not unmount the disk"))
        XCTAssertFalse(failure.localizedDescription.contains("is using the disk"))
    }

    func testSpaceFailureReportsWhatMacOSReported() {
        let failure = VolumeEjectionError(status: 28, output: "No space left on device")
        XCTAssertTrue(failure.localizedDescription.contains("macOS reported insufficient space"))
        XCTAssertTrue(failure.localizedDescription.contains("storage drive"))
    }

    func testPermissionFailureOffersAnotherWayToEject() {
        let failure = VolumeEjectionError(status: 1, output: "Operation not permitted")
        XCTAssertTrue(failure.localizedDescription.contains("denied permission"))
        XCTAssertTrue(failure.localizedDescription.contains("Finder or Disk Utility"))
    }

    func testUnknownFailureKeepsTechnicalDetailsOutOfMessage() {
        let failure = VolumeEjectionError(status: 42, output: "DAError 0x1234 /dev/disk99")
        XCTAssertEqual(failure.status, 42)
        XCTAssertEqual(failure.output, "DAError 0x1234 /dev/disk99")
        XCTAssertFalse(failure.localizedDescription.contains("0x1234"))
        XCTAssertTrue(failure.localizedDescription.contains("Disk Utility"))
    }

    func testWorkspaceFailureHasRecoveryAdvice() {
        let failure = NSError(domain: NSCocoaErrorDomain, code: NSFileWriteUnknownError)
        XCTAssertTrue(VolumeEjectionError.message(for: failure).contains("Disk Utility"))
    }

    func testPOSIXFailureUsesErrorCodeRegardlessOfLanguage() {
        let failure = NSError(
            domain: NSPOSIXErrorDomain, code: Int(EBUSY),
            userInfo: [NSLocalizedDescriptionKey: "Ressource belegt"]
        )
        XCTAssertTrue(VolumeEjectionError.message(for: failure).contains("is using the disk"))
    }

    func testCommandCapturesStandardOutputAndStandardError() throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "printf 'could not be unmounted\\n'; printf 'Resource busy\\n' >&2; exit 16"]
        XCTAssertThrowsError(try VolumeEjectionError.run(process)) { error in
            guard let failure = error as? VolumeEjectionError else {
                return XCTFail("Expected the command failure with its diagnostic output")
            }
            XCTAssertEqual(failure.status, 16)
            XCTAssertTrue(failure.output.contains("could not be unmounted"))
            XCTAssertTrue(failure.output.contains("Resource busy"))
            XCTAssertTrue(failure.localizedDescription.contains("is using the disk"))
        }
    }

    func testSuccessfulCommandDoesNotThrow() throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/true")
        XCTAssertNoThrow(try VolumeEjectionError.run(process))
    }
}
