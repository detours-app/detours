import AppKit
import XCTest
@testable import Detours

final class VolumeEjectorTests: XCTestCase {
    func testUnmountMatchesWholeVolumeNamesOnly() {
        let volume = "/Volumes/Team"
        XCTAssertTrue(volume.isPath(atOrBelow: volume))
        XCTAssertTrue(volume.isPath(atOrBelow: volume + "/"))
        XCTAssertTrue("/Volumes/Team/Folder".isPath(atOrBelow: volume))
        XCTAssertFalse("/Volumes/Team-1".isPath(atOrBelow: volume))
        XCTAssertFalse("/Volumes/Team-1/Folder".isPath(atOrBelow: volume))
        XCTAssertFalse("/Volumes/Teams".isPath(atOrBelow: volume))
        XCTAssertTrue(volume.isPath(atOrBelow: "/"))
        XCTAssertFalse(volume.isPath(atOrBelow: ""))
    }

    func testDiskImageDeviceIsTheWholeDiskOfTheMatchingImage() throws {
        let info = try Self.hdiutilInfo([
            [["dev-entry": "/dev/disk4", "content-hint": "GUID_partition_scheme"],
             ["dev-entry": "/dev/disk4s1", "mount-point": "/Volumes/Other"]],
            [["dev-entry": "/dev/disk5", "content-hint": "GUID_partition_scheme"],
             ["dev-entry": "/dev/disk5s1", "mount-point": "/Volumes/Installer"]]
        ])
        XCTAssertEqual(try VolumeEjector.diskImageDevice(mountedAt: "/Volumes/Installer", hdiutilInfo: info), "/dev/disk5")
    }

    func testVolumeThatIsNotADiskImageHasNoDevice() throws {
        let info = try Self.hdiutilInfo([
            [["dev-entry": "/dev/disk4"], ["dev-entry": "/dev/disk4s1", "mount-point": "/Volumes/Other"]]
        ])
        XCTAssertNil(try VolumeEjector.diskImageDevice(mountedAt: "/Volumes/Backup", hdiutilInfo: info))
    }

    func testImageWithoutWholeDiskEntryIsSkipped() throws {
        let info = try Self.hdiutilInfo([
            [["mount-point": "/Volumes/Installer"]],
            [["dev-entry": "/dev/disk6"], ["dev-entry": "/dev/disk6s1", "mount-point": "/Volumes/Installer"]]
        ])
        XCTAssertEqual(try VolumeEjector.diskImageDevice(mountedAt: "/Volumes/Installer", hdiutilInfo: info), "/dev/disk6")
    }

    func testUnreadableDiskImageInfoThrows() {
        XCTAssertThrowsError(try VolumeEjector.diskImageDevice(mountedAt: "/Volumes/Installer", hdiutilInfo: Data("not a plist".utf8)))
    }

    func testNoFailuresShowNoAlert() {
        XCTAssertNil(VolumeEjector.alertText(for: []))
    }

    func testSingleFailureNamesTheVolume() throws {
        let failure = VolumeEjector.Failure(
            volumeName: "Photos", error: VolumeEjectionError(status: 16, output: "Resource busy")
        )
        let text = try XCTUnwrap(VolumeEjector.alertText(for: [failure]))
        XCTAssertEqual(text.title, "Could not eject \"Photos\"")
        XCTAssertEqual(
            text.message,
            "A file or app is using the disk. Close files and apps using it, then try ejecting it again."
        )
    }

    func testSeveralFailuresExplainEachVolume() throws {
        let failures = [
            VolumeEjector.Failure(volumeName: "Photos", error: VolumeEjectionError(status: 16, output: "Resource busy")),
            VolumeEjector.Failure(volumeName: "Music", error: VolumeEjectionError(status: 1, output: "Operation not permitted"))
        ]
        let text = try XCTUnwrap(VolumeEjector.alertText(for: failures))
        XCTAssertEqual(text.title, "Could not eject 2 volumes")
        XCTAssertEqual(
            text.message,
            "Photos - A file or app is using the disk. Close files and apps using it, then try ejecting it again." +
                "\n\nMusic - macOS denied permission to eject the disk. Try ejecting it in Finder or Disk Utility."
        )
    }

    private static func hdiutilInfo(_ images: [[[String: String]]]) throws -> Data {
        try PropertyListSerialization.data(
            fromPropertyList: ["images": images.map { ["system-entities": $0] }],
            format: .xml,
            options: 0
        )
    }
}
