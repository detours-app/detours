import XCTest
@testable import Detours

@MainActor
final class ShareConnectionTests: XCTestCase {
    private let server = URL(string: "smb://files.example")!

    func testServerWithSeveralSharesAsksWhichOneToOpen() async throws {
        let probe = Probe()
        probe.shares = ["Docs", "Café & Co", "Photos"]
        let model = probe.model(server: server)
        model.start()
        try await reach(.login, model)
        XCTAssertNil(model.message, "The first request for a login is not a problem")
        XCTAssertEqual(probe.mounted, [server], "The server may let the Mac in without a login")

        model.username = "walker"
        model.password = "secret"
        model.proceed()
        try await reach(.shares, model)
        XCTAssertEqual(model.selectedShare, "Docs")
        model.moveSelection(by: 1)
        model.proceed()
        try await finish(probe)

        XCTAssertEqual(probe.results.first?.address.path, "/Café & Co")
        XCTAssertEqual(probe.results.first?.loginToSave?.username, "walker")
    }

    func testSingleShareOpensWithoutAsking() async throws {
        let probe = Probe()
        probe.saved = .saved(username: "walker", password: "secret")
        probe.shares = ["Docs"]
        let model = probe.model(server: server)
        model.start()
        try await finish(probe)

        XCTAssertEqual(probe.results.first?.address, URL(string: "smb://files.example/Docs"))
        XCTAssertNil(probe.results.first?.loginToSave, "A saved password is not saved again")
    }

    func testAddressWithShareIsNotAskedForItsList() async throws {
        let probe = Probe()
        probe.saved = .saved(username: "walker", password: "secret")
        let model = probe.model()
        XCTAssertEqual(model.step, .address)
        model.address = "files.example/Docs"
        model.proceed()
        try await finish(probe)

        XCTAssertEqual(probe.listed, 0)
        XCTAssertEqual(probe.mounted, [URL(string: "smb://files.example/Docs")!])
    }

    func testNFSAddressIsMountedWithoutLogin() async throws {
        let probe = Probe()
        probe.accepts = nil
        let model = probe.model()
        model.address = "nfs://files.example/export"
        model.proceed()
        try await finish(probe)
        XCTAssertEqual(probe.listed, 0)
    }

    func testWrongPasswordStaysInTheWindow() async throws {
        let probe = Probe()
        probe.shares = ["Docs", "Photos"]
        let model = probe.model(server: server)
        model.start()
        try await reach(.login, model)
        model.username = "walker"
        model.password = "wrong"
        model.proceed()
        try await reach(.login, model)

        XCTAssertEqual(model.message, "The username or password is incorrect. Try again.")
        XCTAssertEqual(model.username, "walker")
        XCTAssertEqual(model.password, "")
        XCTAssertFalse(model.canContinue)

        model.password = "secret"
        model.proceed()
        try await reach(.shares, model)
        XCTAssertNil(model.message)
    }

    func testRejectedSavedPasswordAsksForANewOne() async throws {
        let probe = Probe()
        probe.saved = .saved(username: "walker", password: "old")
        let model = probe.model(server: server)
        model.start()
        try await reach(.login, model)
        XCTAssertEqual(model.message, "The server rejected the username or password saved in Keychain. Try again.")
        XCTAssertEqual(model.username, "walker")
    }

    func testUnreadableListAsksForTheName() async throws {
        let probe = Probe()
        probe.saved = .saved(username: "walker", password: "secret")
        probe.listError = NetworkMountError.unknown("unreadable")
        let model = probe.model(server: server)
        model.start()
        try await reach(.shareName, model)
        XCTAssertFalse(model.canContinue)
        model.shareName = " /Docs/ "
        model.proceed()
        try await finish(probe)
        XCTAssertEqual(probe.results.first?.address.path, "/Docs")
    }

    func testShareThatMayNotBeOpenedLeavesTheOthers() async throws {
        let probe = Probe()
        probe.saved = .saved(username: "walker", password: "secret")
        probe.shares = ["Private", "Docs"]
        probe.forbidden = "/Private"
        let model = probe.model(server: server)
        model.start()
        try await reach(.shares, model)
        model.proceed()
        try await reach(.shares, model)
        XCTAssertNotNil(model.message)
        XCTAssertEqual(model.selectedShare, "Private")

        model.selectedShare = "Docs"
        model.proceed()
        try await finish(probe)
    }

    func testSilentServerOffersAnotherTry() async throws {
        let probe = Probe()
        probe.mountError = NetworkMountError.serverUnreachable
        let clicked = probe.model(server: server)
        clicked.start()
        try await reach(.failed, clicked)
        XCTAssertNotNil(clicked.message)
        probe.mountError = nil
        clicked.proceed()
        try await reach(.login, clicked)

        probe.mountError = NetworkMountError.serverUnreachable
        let typed = probe.model()
        typed.address = "files.example"
        typed.proceed()
        try await reach(.address, typed)
        XCTAssertNotNil(typed.message, "The address can be corrected right there")
        typed.address = "file.example"
        XCTAssertNil(typed.message)
    }

    func testCancelWhileConnectingIgnoresTheLateReply() async throws {
        let probe = Probe()
        probe.saved = .saved(username: "walker", password: "secret")
        probe.holdsMount = true
        let model = probe.model()
        model.address = "files.example/Docs"
        model.proceed()
        try await waitUntil { probe.pendingMount != nil }

        XCTAssertTrue(model.goBack(), "A typed address stays for a correction")
        XCTAssertEqual(model.step, .address)
        try await letTheLateReplyArrive(probe)
        XCTAssertTrue(probe.results.isEmpty)
        XCTAssertEqual(model.step, .address)
        XCTAssertFalse(model.goBack(), "A second Cancel closes the window")
    }

    /// Touch ID for the first server may be answered after the person has turned to a second one.
    func testLateSavedLoginNeverReachesAnotherServer() async throws {
        let probe = Probe()
        probe.saved = .saved(username: "anna", password: "for-a")
        probe.holdsLogin = true
        let model = probe.model()
        model.address = "a.example/Docs"
        model.proceed()
        try await waitUntil { probe.pendingLogin != nil }
        XCTAssertTrue(model.goBack())
        let late = probe.pendingLogin

        probe.holdsLogin = false
        probe.saved = .automatic
        model.address = "b.example/Docs"
        model.proceed()
        try await reach(.login, model)
        late?.resume()
        for _ in 0..<20 { try await Task.sleep(for: .milliseconds(1)) }

        XCTAssertEqual(model.step, .login)
        XCTAssertEqual(model.username, "")
        XCTAssertEqual(probe.mounted.map(\.host), ["b.example"])
        XCTAssertEqual(probe.passwords, [nil], "The first server's password must not travel")
    }

    func testTurnedDownTouchIDClosesTheWindow() async throws {
        let probe = Probe()
        probe.savedError = NetworkMountError.cancelled
        let model = probe.model(server: server)
        model.start()
        try await waitUntil { probe.cancellations == 1 }
        XCTAssertTrue(probe.mounted.isEmpty)
    }

    func testShareThatWasOpenBeforeDoesNotSaveTheTypedPassword() async throws {
        let probe = Probe()
        probe.shares = ["Docs"]
        probe.opensAnew = false
        let model = probe.model(server: server)
        model.start()
        try await reach(.login, model)
        model.username = "walker"
        model.password = "secret"
        model.proceed()
        try await finish(probe)
        XCTAssertNil(probe.results.first?.loginToSave)
        XCTAssertEqual(model.password, "")
    }

    func testLoginRejectedForAChosenShareCanBeCorrected() async throws {
        let probe = Probe()
        probe.saved = .saved(username: "walker", password: "secret")
        probe.shares = ["Docs", "Photos"]
        probe.mountAccepts = "other"
        let model = probe.model(server: server)
        model.start()
        try await reach(.shares, model)
        model.proceed()
        try await reach(.login, model)
        XCTAssertNotNil(model.message)
        XCTAssertEqual(model.username, "walker")
    }

    func testCancelForgetsTheTypedPassword() async throws {
        let probe = Probe()
        let model = probe.model()
        model.address = "files.example/Docs"
        model.proceed()
        try await reach(.login, model)
        model.username = "walker"
        model.password = "secret"
        probe.holdsMount = true
        model.proceed()
        try await waitUntil { probe.pendingMount != nil }
        XCTAssertTrue(model.goBack())
        XCTAssertEqual(model.password, "")
        try await letTheLateReplyArrive(probe)
    }

    func testNFSNeverAsksForAPassword() async throws {
        let probe = Probe()
        probe.savedError = NetworkMountError.unknown("The keychain must not be asked")
        probe.mountError = NetworkMountError.authenticationFailed
        let model = probe.model()
        model.address = "nfs://files.example/export"
        model.proceed()
        try await reach(.address, model)
        XCTAssertEqual(model.message, NetworkMountError.permissionDenied.errorDescription)
    }

    func testShareNameWithSlashStaysOneName() throws {
        let address = try XCTUnwrap(ShareConnectionModel.address(of: "A/B & C", on: server))
        XCTAssertEqual(address.absoluteString, "smb://files.example/A%2FB%20&%20C")
        XCTAssertTrue(NetworkMounter.isMounted(address, from: "//walker@files.example/A%2FB%20&%20C"))
        XCTAssertFalse(NetworkMounter.isMounted(address, from: "//walker@files.example/A"))
    }

    func testMountedShareIsRecognisedByServerNameAndLogin() throws {
        let share = try XCTUnwrap(URL(string: "smb://devtest/Detours%20Qualification"))
        XCTAssertTrue(NetworkMounter.isMounted(share, from: "//maf@DEVTEST/Detours%20Qualification"))
        XCTAssertFalse(NetworkMounter.isMounted(share, from: "//maf@other/Detours%20Qualification"))
        XCTAssertFalse(NetworkMounter.isMounted(share, from: "//maf@devtest/Detours"))
        XCTAssertFalse(NetworkMounter.isMounted(share, from: "/dev/disk3s1"))
        let owned = try XCTUnwrap(URL(string: "smb://anna@devtest/Detours%20Qualification"))
        XCTAssertFalse(NetworkMounter.isMounted(owned, from: "//maf@devtest/Detours%20Qualification"))
        XCTAssertFalse(NetworkMounter.isMounted(share, as: "bob", from: "//alice@devtest/Detours%20Qualification"))
        XCTAssertTrue(NetworkMounter.isMounted(share, as: "alice", from: "//alice@devtest/Detours%20Qualification"))
        let port = try XCTUnwrap(URL(string: "smb://devtest:1445/Detours%20Qualification"))
        XCTAssertFalse(NetworkMounter.isMounted(port, from: "//maf@devtest/Detours%20Qualification"))
    }

    // MARK: - Helpers

    private func reach(_ step: ShareConnectionModel.Step, _ model: ShareConnectionModel) async throws {
        try await waitUntil { model.step == step }
        XCTAssertEqual(model.step, step)
    }

    private func finish(_ probe: Probe) async throws {
        try await waitUntil { !probe.results.isEmpty }
        XCTAssertEqual(probe.results.count, 1)
    }

    /// Keeps the sample server alive until the cancelled connection has read its answer.
    private func letTheLateReplyArrive(_ probe: Probe) async throws {
        probe.pendingMount?.resume()
        try await waitUntil { probe.finishedMounts == probe.mounted.count }
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(3))
        await Task.yield()
        while !condition(), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(1)) }
        XCTAssertTrue(condition(), "The expected step never came")
    }

    @MainActor
    private final class Probe {
        var saved = KeychainCredentialStore.Login.automatic
        var savedError: Error?
        var accepts: String? = "secret"
        var shares: [String] = []
        var listError: Error?
        var mountError: Error?
        var forbidden: String?
        var holdsMount = false
        var opensAnew = true
        var mountAccepts: String?
        var pendingMount: CheckedContinuation<Void, Never>?
        var holdsLogin = false
        var pendingLogin: CheckedContinuation<Void, Never>?
        var passwords: [String?] = []
        var listed = 0
        var mounted: [URL] = []
        var finishedMounts = 0
        var results: [ShareConnectionModel.Result] = []
        var cancellations = 0

        func model(server: URL? = nil) -> ShareConnectionModel {
            let services = ShareConnectionModel.Services(
                savedLogin: { [self] _, _ in
                    if let savedError { throw savedError }
                    let answer = saved
                    if holdsLogin { await withCheckedContinuation { pendingLogin = $0 } }
                    return answer
                },
                shares: { [self] _, login in
                    listed += 1
                    if let listError { throw listError }
                    guard login.password == accepts else { throw NetworkMountError.authenticationFailed }
                    return shares
                },
                mount: { [self] url, login in
                    mounted.append(url)
                    defer { finishedMounts += 1 }
                    passwords.append(login?.password)
                    if holdsMount { await withCheckedContinuation { pendingMount = $0 } }
                    if let mountError { throw mountError }
                    if let mountAccepts, login?.password != mountAccepts { throw NetworkMountError.authenticationFailed }
                    if let accepts, login?.password != accepts { throw NetworkMountError.authenticationFailed }
                    if url.path == forbidden { throw NetworkMountError.permissionDenied }
                    return .init(folder: URL(fileURLWithPath: "/Volumes/" + url.lastPathComponent), isNew: opensAnew)
                }
            )
            let model = ShareConnectionModel(server: server, name: "Files", services: services)
            model.onFinish = { [unowned self] in results.append($0) }
            model.onCancelled = { [unowned self] in cancellations += 1 }
            return model
        }
    }
}
