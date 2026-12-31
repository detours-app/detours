@preconcurrency import CoreFoundation
import Foundation
import Security
import LocalAuthentication

// MARK: - Keychain Error

enum KeychainError: LocalizedError {
    case saveFailed(OSStatus)
    case retrieveFailed(OSStatus)
    case deleteFailed(OSStatus)
    case userCancelled
    case accessDenied
    case itemNotFound
    case unexpectedData

    var errorDescription: String? {
        switch self {
        case .saveFailed(let status):
            FileProblem.log("Keychain error \(status)")
            return "Your Mac couldn’t save the password. Enter it again next time."
        case .retrieveFailed(let status):
            FileProblem.log("Keychain error \(status)")
            return "Your Mac couldn’t read the saved password. Enter it to connect."
        case .deleteFailed(let status):
            FileProblem.log("Keychain error \(status)")
            return "Your Mac couldn’t remove the password. Check it in Keychain Access."
        case .userCancelled:
            return "Authentication was cancelled."
        case .accessDenied:
            return "Your Mac denied access to the saved password. Check it in Keychain Access."
        case .itemNotFound:
            return "No password is saved for this server. Enter it to connect."
        case .unexpectedData:
            return "Your Mac couldn’t read the saved password. Enter it again."
        }
    }
}

// MARK: - Keychain Credential Store

@MainActor
final class KeychainCredentialStore {
    static let shared = KeychainCredentialStore(service: "com.detours.network") { server in
        do {
            let approved = try await LAContext().evaluatePolicy(
                .deviceOwnerAuthentication, localizedReason: "Use the saved password for \(server)"
            )
            guard approved else { throw KeychainError.accessDenied }
        } catch let error as LAError where [.userCancel, .appCancel, .systemCancel].contains(error.code) {
            throw KeychainError.userCancelled
        } catch {
            throw KeychainError.accessDenied
        }
    }

    private let items: any PasswordItems
    private let authenticate: @MainActor (String) async throws -> Void

    private init(service: String, authenticate: @escaping @MainActor (String) async throws -> Void) {
        self.items = LoginKeychain(service: service)
        self.authenticate = authenticate
    }

    convenience init(isolatedWith authenticate: @escaping @MainActor (String) async throws -> Void) {
        self.init(service: "com.detours.uitests.\(UUID().uuidString)", authenticate: authenticate)
    }

    init(items: any PasswordItems, authenticate: @escaping @MainActor (String) async throws -> Void) {
        self.items = items
        self.authenticate = authenticate
    }

    nonisolated static func account(for url: URL) -> String? {
        guard let host = url.host?.lowercased(), !host.isEmpty else { return nil }
        let isNFS = url.scheme?.lowercased() == "nfs"
        let base = isNFS ? "nfs://" + host : host
        guard let port = url.port, port != (isNFS ? 2049 : 445) else { return base }
        return "\(base):\(port)"
    }

    func save(server: String, username: String, password: String) throws {
        let data = try JSONEncoder().encode(["username": username, "password": password])
        try items.write(data, for: server)
    }

    func hasCredential(server: String) throws -> Bool { try items.contains(server) }
    func delete(server: String) throws { try items.delete(server) }

    func retrieve(server: String) async throws -> (username: String, password: String)? {
        guard try hasCredential(server: server) else { return nil }
        try await authenticate(server)
        try Task.checkCancellation()
        guard let data = try await items.read(server) else { return nil }
        guard let values = try? JSONDecoder().decode([String: String].self, from: data),
              let username = values["username"], let password = values["password"] else {
            throw KeychainError.unexpectedData
        }
        return (username, password)
    }

    enum Login {
        case automatic
        case saved(username: String, password: String)
        case prompt(String)
    }

    func login(server: String, username: String?) async throws -> Login {
        do {
            guard let saved = try await retrieve(server: server) else { return .automatic }
            if let username, !username.isEmpty, username != saved.username {
                return .prompt("The saved password belongs to a different user. Enter your password.")
            }
            return .saved(username: saved.username, password: saved.password)
        } catch KeychainError.userCancelled {
            throw NetworkMountError.cancelled
        } catch is CancellationError {
            throw NetworkMountError.cancelled
        } catch KeychainError.accessDenied {
            return .prompt("Your Mac could not verify your identity. Enter the server password instead.")
        } catch {
            return .prompt("Detours could not read the saved password from Keychain. Enter it here.")
        }
    }
}

@MainActor
protocol PasswordItems {
    func contains(_ server: String) throws -> Bool
    func write(_ data: Data, for server: String) throws
    func read(_ server: String) async throws -> Data?
    func delete(_ server: String) throws
}

private struct LoginKeychain: PasswordItems {
    let service: String

    private func item(_ server: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: server,
        ]
    }

    func write(_ data: Data, for server: String) throws {
        var query = item(server)
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        var status = SecItemAdd(query as CFDictionary, nil)
        if status == errSecDuplicateItem {
            let change = [kSecValueData as String: data]
            status = SecItemUpdate(item(server) as CFDictionary, change as CFDictionary)
        }
        guard status == errSecSuccess else { throw KeychainError.saveFailed(status) }
    }

    func read(_ server: String) async throws -> Data? {
        var query = item(server)
        query[kSecReturnData as String] = true
        let cfQuery = query as CFDictionary

        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                var result: AnyObject?
                let status = SecItemCopyMatching(cfQuery, &result)

                Task { @MainActor in
                    if status == errSecSuccess {
                        guard let data = result as? Data else {
                            continuation.resume(throwing: KeychainError.unexpectedData)
                            return
                        }
                        continuation.resume(returning: data)
                    } else if status == errSecUserCanceled {
                        continuation.resume(throwing: KeychainError.userCancelled)
                    } else if status == errSecAuthFailed {
                        continuation.resume(throwing: KeychainError.accessDenied)
                    } else if status == errSecItemNotFound {
                        continuation.resume(returning: nil)
                    } else {
                        continuation.resume(throwing: KeychainError.retrieveFailed(status))
                    }
                }
            }
        }
    }

    // MARK: - Delete

    /// Delete stored credentials for a server
    func delete(_ server: String) throws {
        let status = SecItemDelete(item(server) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.deleteFailed(status)
        }
    }

    func contains(_ server: String) throws -> Bool {
        var query = item(server)
        query[kSecReturnAttributes as String] = true
        var attributes: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &attributes)
        switch status {
        case errSecSuccess: return true
        case errSecItemNotFound: return false
        default: throw KeychainError.retrieveFailed(status)
        }
    }
}
