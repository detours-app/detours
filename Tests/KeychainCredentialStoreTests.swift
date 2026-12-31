import XCTest
@testable import Detours

@MainActor
final class KeychainCredentialStoreTests: XCTestCase {
    private final class Items: PasswordItems {
        var values: [String: Data] = [:]
        var reads = 0
        func contains(_ server: String) -> Bool { values[server] != nil }
        func write(_ data: Data, for server: String) { values[server] = data }
        func delete(_ server: String) { values[server] = nil }
        func read(_ server: String) async -> Data? {
            reads += 1
            return values[server]
        }
    }

    func testEveryReadRequiresApprovalAndReplacementStaysOnItsPort() async throws {
        let url = try XCTUnwrap(URL(string: "smb://NAS.local:8445/team"))
        let account = try XCTUnwrap(KeychainCredentialStore.account(for: url))
        let standard = try XCTUnwrap(URL(string: "smb://nas.local:445/team"))
        let other = try XCTUnwrap(KeychainCredentialStore.account(for: standard))
        XCTAssertEqual(account, "nas.local:8445")
        XCTAssertEqual(other, "nas.local")
        var requests: [String] = []
        let items = Items()
        let store = KeychainCredentialStore(items: items) { server in
            requests.append(server)
            if requests.count == 1 { throw KeychainError.userCancelled }
            if requests.count == 2 { throw KeychainError.accessDenied }
        }
        defer { try? store.delete(server: account) }
        let first = UUID().uuidString
        try store.save(server: account, username: "reader", password: first)
        XCTAssertTrue(try store.hasCredential(server: account))
        XCTAssertFalse(try store.hasCredential(server: other))
        XCTAssertTrue(requests.isEmpty)

        do {
            _ = try await store.login(server: account, username: nil)
            XCTFail("Cancel must stop the connection")
        } catch NetworkMountError.cancelled {}
        guard case .prompt(let reason) = try await store.login(server: account, username: "reader") else {
            return XCTFail("Failed verification must offer manual login")
        }
        XCTAssertTrue(reason.contains("verify"))
        XCTAssertEqual(items.reads, 0)
        guard case .prompt(let mismatch) = try await store.login(server: account, username: "writer") else {
            return XCTFail("Do not send another user's password")
        }
        XCTAssertTrue(mismatch.contains("different user"))
        guard case let .saved(user, password) = try await store.login(server: account, username: "reader") else {
            return XCTFail("A matching address must use the saved login")
        }
        XCTAssertEqual(user, "reader")
        XCTAssertTrue(password == first)

        let replacement = UUID().uuidString
        try store.save(server: account, username: "writer", password: replacement)
        let updated = try await store.retrieve(server: account)
        XCTAssertEqual(updated?.username, "writer")
        XCTAssertTrue(updated?.password == replacement)
        try store.delete(server: account)
        let forgotten = try await store.retrieve(server: account)
        XCTAssertNil(forgotten?.username)
        XCTAssertEqual(requests, Array(repeating: account, count: 5))
    }
}
