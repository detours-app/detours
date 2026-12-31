import XCTest
@testable import Detours

final class WindowsPathTests: XCTestCase {
    func testRejectsWindowsNamesBeforePathConversion() {
        for name in [#"docs\moved.txt"#, "what?.txt", "com1.txt", "Lpt³.log", "NUL .txt", "item.", "file ",
                     "a\u{1}b", "a|b", "file:stream", "a/b", String(repeating: "x", count: 256)] {
            XCTAssertThrowsError(try WindowsPath.validateName(name), name)
        }
        XCTAssertThrowsError(try WindowsPath.validateName("what?.txt")) {
            XCTAssertTrue($0.localizedDescription.contains("what?.txt"))
        }
        for name in ["file.txt", "COM10", "Résumé", ".git"] {
            XCTAssertNoThrow(try WindowsPath.validateName(name))
        }
    }

    func testWindowsCopyNamesAndUnavailableShortNames() throws {
        let name = #"double "q".txt"#
        XCTAssertThrowsError(try WindowsPath.validateName(name, fromMac: true)) { error in
            XCTAssertTrue(error.localizedDescription.contains(name))
            XCTAssertEqual((error as? WindowsNameError)?.recoverySuggestion, "Rename the file on your Mac and copy it again.")
        }
        let path = "C:\\" + String(repeating: "a", count: 257)
        XCTAssertThrowsError(try ProcessWindowsSFTPClient.checkedTransferPath(path)) { error in
            XCTAssertEqual(error.localizedDescription, WindowsFailure.longPathMessage)
        }
        XCTAssertEqual(WindowsFailure.message("WIN|206||path"), WindowsFailure.longPathMessage)
    }

    func testRelativeLinkAndFailedTarget() throws {
        let link = try WindowsPath(remotePath: "/C:/docs/links/file")
        XCTAssertEqual(try link.resolvingLink(#"..\original"#).remotePath, "/C:/docs/original")
        XCTAssertEqual(try link.resolvingLink(#"\original"#).remotePath, "/C:/original")
        XCTAssertEqual(try link.resolvingLink(#"D:\original"#).remotePath, "/D:/original")
        for error in [PowerShellChannelError.remoteError("WIN|5|file|"), .unexpectedEOF] {
            XCTAssertEqual(FileListViewController.linkError(error, name: "file") as? PowerShellChannelError, error)
        }
        let missing = PowerShellChannelError.remoteError("WIN|2|file|")
        XCTAssertTrue(FileListViewController.linkError(missing, name: "file") is FileProviderError)
    }

    func testRoundTripsDriveAndProfilePaths() throws {
        let hostID = UUID()
        let path = try WindowsPath(remotePath: "/C:/Users/sans")

        XCTAssertEqual(path.remotePath, "/C:/Users/sans")
        XCTAssertEqual(path.nativePath, "C:\\Users\\sans")
        XCTAssertEqual(path.sftpPath, "C:/Users/sans")
        XCTAssertEqual(try WindowsPath.remotePath(fromNative: "C:\\Users\\sans"), "/C:/Users/sans")
        XCTAssertEqual(try WindowsPath.location(fromNative: "C:\\Users\\sans", hostID: hostID), .remote(hostID: hostID, path: "/C:/Users/sans"))

        let location = Location.remote(hostID: hostID, path: "/C:/Users/sans")
        XCTAssertEqual(try WindowsPath(location: location, hostID: hostID), path)
        XCTAssertEqual(location.appendingPathComponent("Desktop"), .remote(hostID: hostID, path: "/C:/Users/sans/Desktop"))
    }

    func testDriveRootDetectionAndUpNavigation() throws {
        let driveRoot = try WindowsPath(remotePath: "/C:/")
        let profile = try WindowsPath(remotePath: "/C:/Users/sans")
        let syntheticRoot = try WindowsPath(remotePath: "/")

        XCTAssertTrue(driveRoot.isDriveRoot)
        XCTAssertEqual(driveRoot.nativePath, "C:\\")
        XCTAssertEqual(driveRoot.sftpPath, "C:/")
        XCTAssertFalse(profile.isDriveRoot)
        XCTAssertTrue(syntheticRoot.isSyntheticRoot)
        XCTAssertNil(syntheticRoot.nativePath)
        XCTAssertEqual(driveRoot.parent.remotePath, "/")
        XCTAssertEqual(profile.parent.remotePath, "/C:/Users")
        XCTAssertEqual(try syntheticRoot.appending("D:").remotePath, "/D:")
    }

    func testRejectsParentTraversalSegments() throws {
        XCTAssertThrowsError(try WindowsPath(remotePath: "/C:/Users/../secret")) { error in
            XCTAssertEqual(error as? WindowsPathError, .parentTraversal("/C:/Users/../secret"))
        }
        XCTAssertThrowsError(try WindowsPath(remotePath: "/C:/Users/.."))
        // Backslash-delimited traversal must be rejected too.
        XCTAssertThrowsError(try WindowsPath(remotePath: "/C:/Users/..\\secret"))
        XCTAssertThrowsError(try WindowsPath.remotePath(fromNative: "C:\\Users\\..\\secret"))

        let base = try WindowsPath(remotePath: "/C:/Users/sans")
        XCTAssertThrowsError(try base.appending(".."))
        XCTAssertThrowsError(try base.appending("../secret"))
    }
}
