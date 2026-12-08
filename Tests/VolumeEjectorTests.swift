import AppKit
import XCTest
@testable import Detours

final class VolumeEjectorTests: XCTestCase {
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

    func testServerEjectSelectsSharesFromThatServerOnly() {
        let volumes = [
            Self.volume(name: "Exact", serverHost: "nas.local"),
            Self.volume(name: "Service", serverHost: "NAS.local._smb._tcp.local"),
            Self.volume(name: "Short", serverHost: "nas"),
            Self.volume(name: "Other", serverHost: "backup.local"),
            Self.volume(name: "Prefix", serverHost: "nasty.local"),
            Self.volume(name: "Local", serverHost: nil)
        ]
        XCTAssertEqual(
            VolumeEjector.volumes(volumes, onServer: "NAS.local").map(\.name),
            ["Exact", "Service", "Short"]
        )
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

    private static func volume(name: String, serverHost: String?) -> VolumeInfo {
        VolumeInfo(
            url: URL(fileURLWithPath: "/Volumes/\(name)"),
            name: name,
            icon: NSImage(),
            capacity: nil,
            availableCapacity: nil,
            isEjectable: true,
            isNetwork: true,
            serverHost: serverHost
        )
    }
}
