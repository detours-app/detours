import Network
import XCTest
@testable import Detours

final class NetworkTests: XCTestCase {

    func testDiscoveryDenialAndRecoveryAcrossProtocols() {
        var status = NetworkDiscoveryStatus()
        XCTAssertNil(status.problem)
        status.update(.waiting(.dns(-65570)), for: .smb)
        status.update(.ready, for: .nfs)
        XCTAssertEqual(status.problem, .accessDenied)
        XCTAssertTrue(status.problem?.help.contains("Local Network") == true)
        status.update(.failed(.posix(.ENETDOWN)), for: .nfs)
        XCTAssertEqual(status.problem, .accessDenied)
        status.update(.ready, for: .smb)
        XCTAssertEqual(status.problem?.help, "Detours couldn’t find network shares. Check your connection and try again.")
        status.update(.ready, for: .nfs)
        XCTAssertNil(status.problem)
        status.update(.failed(.dns(-65570)), for: .nfs)
        XCTAssertEqual(status.problem, .accessDenied)
        status.update(.cancelled, for: .nfs)
        XCTAssertNil(status.problem)
    }

    // MARK: - NetworkProtocol Tests

    func testNetworkProtocolURLSchemes() {
        // SMB scheme
        XCTAssertEqual(NetworkProtocol.smb.urlScheme, "smb")
        XCTAssertEqual(NetworkProtocol.smb.bonjourType, "_smb._tcp")
        XCTAssertEqual(NetworkProtocol.smb.displayName, "SMB")

        // NFS scheme
        XCTAssertEqual(NetworkProtocol.nfs.urlScheme, "nfs")
        XCTAssertEqual(NetworkProtocol.nfs.bonjourType, "_nfs._tcp")
        XCTAssertEqual(NetworkProtocol.nfs.displayName, "NFS")
    }

    // MARK: - NetworkServer Tests

    func testNetworkServerEquality() {
        let server1 = NetworkServer(name: "Server A", host: "192.168.1.100", port: 445, protocol: .smb)
        let server2 = NetworkServer(name: "Server B", host: "192.168.1.100", port: 445, protocol: .smb)
        let server3 = NetworkServer(name: "Server A", host: "192.168.1.101", port: 445, protocol: .smb)
        let server4 = NetworkServer(name: "Server A", host: "192.168.1.100", port: 2049, protocol: .nfs)

        // Same host and protocol = equal (name doesn't matter)
        XCTAssertEqual(server1, server2)

        // Different host = not equal
        XCTAssertNotEqual(server1, server3)

        // Different protocol = not equal
        XCTAssertNotEqual(server1, server4)
    }

    func testNetworkServerURL() {
        // SMB server with default port
        let smbServer = NetworkServer(name: "NAS", host: "nas.local", port: 445, protocol: .smb)
        XCTAssertEqual(smbServer.url?.absoluteString, "smb://nas.local")

        // SMB server with non-default port
        let smbCustomPort = NetworkServer(name: "NAS", host: "nas.local", port: 8445, protocol: .smb)
        XCTAssertEqual(smbCustomPort.url?.absoluteString, "smb://nas.local:8445")

        // NFS server with default port
        let nfsServer = NetworkServer(name: "NFS", host: "nfs.local", port: 2049, protocol: .nfs)
        XCTAssertEqual(nfsServer.url?.absoluteString, "nfs://nfs.local")

        // NFS server with non-default port
        let nfsCustomPort = NetworkServer(name: "NFS", host: "nfs.local", port: 3049, protocol: .nfs)
        XCTAssertEqual(nfsCustomPort.url?.absoluteString, "nfs://nfs.local:3049")
    }

    // MARK: - VolumeInfo Tests

    /// The sidebar groups shares under a server and ejecting that server unmounts them with this one rule.
    func testVolumeBelongsToTheServerTheSidebarListsItUnder() {
        func volume(serverHost: String?) -> VolumeInfo {
            VolumeInfo(
                url: URL(fileURLWithPath: "/Volumes/Share"),
                name: "Share",
                icon: NSImage(size: NSSize(width: 16, height: 16)),
                capacity: nil,
                availableCapacity: nil,
                isEjectable: true,
                isNetwork: serverHost != nil,
                serverHost: serverHost
            )
        }

        XCTAssertTrue(volume(serverHost: "NAS.local").belongs(toServerHost: "nas.local"))
        XCTAssertTrue(volume(serverHost: "NAS.local._smb._tcp.local").belongs(toServerHost: "NAS.local"))
        XCTAssertTrue(volume(serverHost: "nas").belongs(toServerHost: "NAS.local"))
        XCTAssertTrue(volume(serverHost: "vancouver_smb").belongs(toServerHost: "Vancouver"))
        XCTAssertTrue(volume(serverHost: "vancouver").belongs(toServerHost: "vancouver_smb"))
        XCTAssertFalse(volume(serverHost: "other.local").belongs(toServerHost: "nas.local"))
        XCTAssertFalse(volume(serverHost: "nasty.local").belongs(toServerHost: "nas"))
        XCTAssertFalse(volume(serverHost: nil).belongs(toServerHost: "nas.local"))
    }

    // MARK: - SyntheticServer Tests

    func testSyntheticServerEquality() {
        let server1 = SyntheticServer(host: "192.168.1.100")
        let server2 = SyntheticServer(host: "192.168.1.100")
        let server3 = SyntheticServer(host: "192.168.1.101")

        XCTAssertEqual(server1, server2)
        XCTAssertNotEqual(server1, server3)
    }

    func testSyntheticServerDisplayName() {
        let server = SyntheticServer(host: "nas.local")
        XCTAssertEqual(server.displayName, "nas.local")
    }

    // MARK: - NetworkMountError Tests

    func testChangedPasswordAdviceStartsAtSecondTypedSMBFailure() throws {
        for address in ["smb://server", "smb://server/share"] {
            let url = try XCTUnwrap(URL(string: address))
            XCTAssertEqual(NetworkMountError.loginPrompt(for: url, typedAttempts: 0, hasCredentials: false), "")
            let saved = NetworkMountError.loginPrompt(for: url, typedAttempts: 0, hasCredentials: true)
            XCTAssertTrue(saved.contains("Keychain"))
            XCTAssertFalse(saved.contains("log out"))
            let first = NetworkMountError.loginPrompt(for: url, typedAttempts: 1, hasCredentials: true)
            XCTAssertEqual(first, "The username or password is incorrect. Try again.")
            for attempt in [2, 3] {
                let retry = NetworkMountError.loginPrompt(for: url, typedAttempts: attempt, hasCredentials: true)
                XCTAssertTrue(retry.contains("If you changed your password, log out of your Mac, log back in and try again."))
            }
        }
        let nfs = try XCTUnwrap(URL(string: "nfs://server/export"))
        XCTAssertFalse(NetworkMountError.loginPrompt(for: nfs, typedAttempts: 2, hasCredentials: true).contains("log out"))
    }

    func testNetFSFailuresDescribeTheCause() throws {
        for code: Int32 in [61, ETIMEDOUT, ENOENT, -5045, -5046, -5999, -5998, -5997, -5996, -6600, -6602, -6003, -6004, -6005, -99999] {
            let message = try XCTUnwrap(NetworkMounter.mapNetFSError(code).errorDescription)
            XCTAssertFalse(message.contains(String(code)), message)
        }
        XCTAssertTrue(NetworkMounter.mapNetFSError(61).localizedDescription.contains("refused"))
        XCTAssertEqual(NetworkMounter.mapNetFSError(ENOSPC).localizedDescription, "There isn’t enough space to open the network share. Free up space and try again.")
        for code: Int32 in [ECANCELED, -128] {
            guard case .cancelled = NetworkMounter.mapNetFSError(code) else { return XCTFail("Cancel must not show an error") }
        }
    }

    func testNetworkMountErrorDescriptions() {
        // Verify all error cases have user-friendly descriptions
        let errors: [NetworkMountError] = [
            .authenticationFailed,
            .serverUnreachable,
            .permissionDenied,
            .cancelled,
            .invalidURL,
            .mountFailed(99),
            .unknown("Test error"),
        ]

        for error in errors {
            XCTAssertNotNil(error.errorDescription)
            XCTAssertFalse(error.errorDescription!.isEmpty)
        }

        // Verify specific messages
        XCTAssertTrue(NetworkMountError.authenticationFailed.errorDescription!.contains("password"))
        XCTAssertTrue(NetworkMountError.serverUnreachable.errorDescription!.contains("server"))
        XCTAssertTrue(NetworkMountError.permissionDenied.errorDescription!.contains("permission"))
        XCTAssertTrue(NetworkMountError.cancelled.errorDescription!.contains("cancelled"))
        XCTAssertTrue(NetworkMountError.invalidURL.errorDescription!.contains("address"))
        XCTAssertEqual(NetworkMountError.mountFailed(99).errorDescription, "Your Mac couldn’t open this network share. Check the address and connect again.")
        XCTAssertFalse(NetworkMountError.unknown("Custom").errorDescription!.contains("Custom"))
    }

    // MARK: - Share addresses

    @MainActor
    func testShareAddressValidation() {
        let model = ShareConnectionModel()

        // Invalid: empty
        model.address = ""
        XCTAssertFalse(model.canContinue)

        for address in ["nas.local/share", "127.0.0.1", "nas/Team", "nas:445/Team"] {
            model.address = "  " + address + " "
            XCTAssertEqual(ShareConnectionModel.url(from: model.address)?.absoluteString, "smb://" + address)
        }
        for address in ["/Team", "   ", "ftp://host/team", "smb://", "smb://user:pass@nas/share"] {
            model.address = address
            XCTAssertNil(ShareConnectionModel.url(from: model.address))
        }

        // Invalid: http scheme
        model.address = "http://nas.local"
        XCTAssertFalse(model.canContinue)

        // Invalid: no host
        model.address = "smb:///share"
        XCTAssertFalse(model.canContinue)

        // Valid: smb with host
        model.address = "smb://nas.local"
        XCTAssertTrue(model.canContinue)

        // Valid: smb with host and share
        model.address = "smb://nas.local/share"
        XCTAssertTrue(model.canContinue)

        // Valid: nfs with host
        model.address = "nfs://nfs.local"
        XCTAssertTrue(model.canContinue)

        // Valid: nfs with export path
        model.address = "nfs://nfs.local/export/path"
        XCTAssertTrue(model.canContinue)
    }

    // MARK: - Settings Tests

    @MainActor
    func testRecentServersMaxCount() {
        // Save original settings
        let originalServers = SettingsManager.shared.recentServers

        // Clear recent servers
        SettingsManager.shared.recentServers = []

        // Add 15 servers
        for i in 1...15 {
            let url = URL(string: "smb://server\(i).local/share")!
            SettingsManager.shared.addRecentServer(url)
        }

        // Should be capped at 10
        XCTAssertEqual(SettingsManager.shared.recentServers.count, 10)

        // Most recent should be first
        XCTAssertEqual(SettingsManager.shared.recentServers.first, "smb://server15.local/share")

        // Oldest (server6 through server10) should still be present, server1-5 dropped
        XCTAssertTrue(SettingsManager.shared.recentServers.contains("smb://server6.local/share"))
        XCTAssertFalse(SettingsManager.shared.recentServers.contains("smb://server5.local/share"))

        // Restore original settings
        SettingsManager.shared.recentServers = originalServers
    }

    @MainActor
    func testRecentServersPersistence() {
        // Save original settings
        let originalServers = SettingsManager.shared.recentServers

        // Add a test server
        let testURL = URL(string: "smb://test-persistence.local/share")!
        SettingsManager.shared.addRecentServer(testURL)

        // Verify it's there
        XCTAssertTrue(SettingsManager.shared.recentServers.contains(testURL.absoluteString))

        // Adding same URL again should move it to top, not duplicate
        let anotherURL = URL(string: "smb://another.local/share")!
        SettingsManager.shared.addRecentServer(anotherURL)
        SettingsManager.shared.addRecentServer(testURL)

        // testURL should be first (most recent)
        XCTAssertEqual(SettingsManager.shared.recentServers.first, testURL.absoluteString)

        // Should only appear once
        let count = SettingsManager.shared.recentServers.filter { $0 == testURL.absoluteString }.count
        XCTAssertEqual(count, 1)

        // Restore original settings
        SettingsManager.shared.recentServers = originalServers
    }

    @MainActor
    func testRecentServersStripCredentials() {
        let originalServers = SettingsManager.shared.recentServers
        SettingsManager.shared.recentServers = []

        SettingsManager.shared.addRecentServer(URL(string: "smb://user:secret@example.local/share")!)

        XCTAssertEqual(SettingsManager.shared.recentServers, ["smb://example.local/share"])
        if let address = URL(string: "smb://walker@example.local:8445/team") {
            SettingsManager.shared.addRecentServer(address)
            XCTAssertEqual(SettingsManager.shared.recentServers.first, address.absoluteString)
        }
        SettingsManager.shared.recentServers = originalServers
    }
}
