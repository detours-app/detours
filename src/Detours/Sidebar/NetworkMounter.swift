import AppKit
import NetFS
import os.log

private let logger = Logger(subsystem: "com.detours", category: "network-mounter")

// MARK: - Network Mount Error

enum NetworkMountError: LocalizedError {
    case authenticationFailed
    case serverUnreachable
    case permissionDenied
    case cancelled
    case invalidURL
    case mountFailed(Int32)
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .authenticationFailed:
            return "The username or password is incorrect. Try again."
        case .serverUnreachable:
            return "The server didn’t answer. Check your connection and try again."
        case .permissionDenied:
            return "You don’t have permission to open this network share. Ask the owner for access."
        case .cancelled:
            return "The connection was cancelled."
        case .invalidURL:
            return "Check the server address, such as smb://Office/Docs."
        case .mountFailed(let code):
            return Self.mountFailureMessage(code)
        case .unknown(let message):
            FileProblem.log(message)
            return "Couldn’t confirm the connection. Check the sidebar before connecting again."
        }
    }

    static func loginPrompt(for url: URL, typedAttempts: Int, hasCredentials: Bool) -> String {
        guard typedAttempts > 0 else {
            return hasCredentials ? "The server rejected the username or password saved in Keychain. Try again." : ""
        }
        guard typedAttempts >= 2, url.scheme == "smb" else { return "The username or password is incorrect. Try again." }
        return "Check your username and password. If you changed your password, log out of your Mac, log back in and try again."
    }

    private static func mountFailureMessage(_ code: Int32) -> String {
        switch code {
        case ENOSPC:
            return "There isn’t enough space to open the network share. Free up space and try again."
        case ECONNREFUSED:
            return "The server refused the connection. Ask the administrator whether file sharing is available."
        case ECONNRESET, ECONNABORTED, EPIPE, ENOTCONN, -6005:
            return "The server closed the connection. Try connecting again."
        case ETIMEDOUT:
            return "The server didn’t answer. Check your connection and try again."
        case ENETDOWN, ENETUNREACH:
            return "The network is unreachable. Check your network connection."
        case ENOENT, ENOTDIR:
            return "Couldn’t find the network share or its folder on this Mac. Check the address."
        case EBUSY, EEXIST:
            return "Your Mac may already be connected. Check the sidebar before connecting again."
        case EPROTONOSUPPORT, ENOTSUP, Int32(ENETFSNOPROTOVERSSUPP):
            return "Your Mac can’t connect this way. Ask the administrator for a different address."
        case Int32(ENETFSNOAUTHMECHSUPP):
            return "The server doesn’t offer a sign-in method your Mac can use. Ask the administrator how to connect."
        case Int32(ENETFSPWDNEEDSCHANGE):
            return "Change your password on the server before connecting."
        case Int32(ENETFSPWDPOLICY):
            return "The password does not meet the server’s requirements."
        case Int32(ENETFSACCOUNTRESTRICTED):
            return "The server has restricted this account. Contact the server administrator."
        case Int32(ENETFSNOSHARESAVAIL), -6003:
            return "No network shares are available to this account. Check with the administrator."
        case -6004:
            return "The server does not allow guest access. Sign in with a username and password."
        case -6600, -6602:
            return "Your Mac couldn’t open this network share. Check the address and connect again."
        default:
            FileProblem.log("Network share error \(code)")
            return "Your Mac couldn’t open this network share. Check the address and connect again."
        }
    }
}

// MARK: - Network Mounter

@MainActor
final class NetworkMounter {
    static let shared = NetworkMounter()

    private init() {}

    struct Opened {
        let folder: URL
        /// False when the share was connected before, so the login given now was never checked.
        let isNew: Bool
    }

    // MARK: - Mount

    /// Mount a network server, optionally with credentials
    /// - Parameters:
    ///   - url: The server URL (smb://host/share or nfs://host/export)
    ///   - username: Optional username for authentication
    ///   - password: Optional password for authentication
    /// - Returns: The mount point URL on success
    func mount(
        url: URL,
        username: String? = nil,
        password: String? = nil
    ) async throws -> Opened {
        guard url.scheme == "smb" || url.scheme == "nfs" else {
            throw NetworkMountError.invalidURL
        }

        logger.info("Mounting \(url.host ?? "")")

        let request = MountRequest()
        let outcome = await withTaskCancellationHandler {
            await request.start(url, username, password)
        } onCancel: {
            Task { @MainActor in request.cancel() }
        }

        // An NFS mount belongs to the computer, so there is no login that could differ.
        let named = url.scheme?.lowercased() == "nfs" ? outcome.mountPoints.first : nil
        if outcome.result == EEXIST, let mountPoint = named ?? findMountPoint(for: url, username: username) {
            logger.info("Already mounted at \(mountPoint.path)")
            return Opened(folder: mountPoint, isNew: false)
        }
        guard outcome.result == 0 else {
            let error = Self.mapNetFSError(outcome.result)
            logger.error("Mount failed: \(error.localizedDescription)")
            throw error
        }

        if let mountPoint = outcome.mountPoints.first {
            logger.info("Mounted at \(mountPoint.path)")
            return Opened(folder: mountPoint, isNew: true)
        }

        // macOS named no folder. Any other new volume could be a disk that was just plugged in.
        if let mountPoint = findMountPoint(for: url, username: username) {
            logger.info("Mounted at \(mountPoint.path)")
            return Opened(folder: mountPoint, isNew: false)
        }

        throw NetworkMountError.unknown("Mount succeeded but mount point not found")
    }

    @MainActor
    private final class MountRequest {
        private var request: AsyncRequestID?
        private var continuation: CheckedContinuation<(result: Int32, mountPoints: [URL]), Never>?
        private var isCancelled = false

        func start(_ url: URL, _ user: String?, _ password: String?) async -> (result: Int32, mountPoints: [URL]) {
            await withCheckedContinuation { continuation in
                self.continuation = continuation
                guard !isCancelled else { finish(ECANCELED, []); return }
                let options = NSMutableDictionary()
                options[kNAUIOptionKey] = kNAUIOptionNoUI
                if user != nil { options[kNetFSUseAuthenticationInfoKey] = true }
                let mount = NSMutableDictionary()
                mount[kNetFSSoftMountKey] = true
                let result = NetFSMountURLAsync(
                    url as CFURL, URL(fileURLWithPath: "/Volumes") as CFURL,
                    user as CFString?, password as CFString?, options, mount, &request, .main
                ) { [self] status, _, paths in
                    let points = (paths as? [String] ?? []).map { URL(fileURLWithPath: $0) }
                    MainActor.assumeIsolated { finish(status, points) }
                }
                if result != 0 { finish(result, []) }
            }
        }

        func cancel() {
            isCancelled = true
            guard let request else { return }
            NetFSMountURLCancel(request)
            finish(ECANCELED, [])
        }

        private func finish(_ status: Int32, _ points: [URL]) {
            guard let continuation else { return }
            self.continuation = nil
            request = nil
            continuation.resume(returning: (status, points))
        }
    }

    // MARK: - Unmount

    /// Unmount a network volume
    func unmount(mountPoint: URL) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            do {
                try NSWorkspace.shared.unmountAndEjectDevice(at: mountPoint)
                logger.info("Unmounted \(mountPoint.path)")
                continuation.resume()
            } catch {
                logger.error("Unmount failed: \(error.localizedDescription)")
                continuation.resume(throwing: error)
            }
        }
    }

    // MARK: - Helpers

    nonisolated static func mapNetFSError(_ code: Int32) -> NetworkMountError {
        switch code {
        case EAUTH, EPERM, ENEEDAUTH:
            return .authenticationFailed
        case EHOSTUNREACH, EHOSTDOWN:
            return .serverUnreachable
        case EACCES:
            return .permissionDenied
        case ECANCELED, -128:
            return .cancelled
        default:
            return .mountFailed(code)
        }
    }

    /// The folder where exactly this address is mounted. Another server may offer a share of the same name.
    private func findMountPoint(for url: URL, username: String?) -> URL? {
        var volumes: UnsafeMutablePointer<statfs>?
        let count = getmntinfo(&volumes, MNT_NOWAIT)
        guard count > 0, let volumes else { return nil }
        for index in 0..<Int(count) {
            var volume = volumes[index]
            guard Self.isMounted(url, as: username, from: Self.text(of: &volume.f_mntfromname)) else { continue }
            let folder = Self.text(of: &volume.f_mntonname)
            return URL(fileURLWithPath: folder)
        }
        return nil
    }

    nonisolated private static func text<Characters>(of characters: inout Characters) -> String {
        withUnsafeBytes(of: &characters) { String(bytes: $0.prefix { $0 != 0 }, encoding: .utf8) ?? "" }
    }

    /// macOS names a mounted share like //user@SERVER/Name%20of%20share.
    nonisolated static func isMounted(_ url: URL, as username: String? = nil, from source: String) -> Bool {
        guard url.scheme?.lowercased() == "smb", source.hasPrefix("//"), let mounted = URL(string: "smb:" + source),
              let host = url.host, mounted.host?.caseInsensitiveCompare(host) == .orderedSame,
              (mounted.port ?? 445) == (url.port ?? 445) else { return false }
        let share = shareName(in: url)
        guard !share.isEmpty, share.caseInsensitiveCompare(shareName(in: mounted)) == .orderedSame else { return false }
        guard let user = username ?? url.user(percentEncoded: false) else { return true }
        return mounted.user(percentEncoded: false)?.caseInsensitiveCompare(user) == .orderedSame
    }

    /// A slash inside the name is escaped in an address, so split before removing the escapes.
    nonisolated private static func shareName(in url: URL) -> String {
        url.path(percentEncoded: true).split(separator: "/").first?.removingPercentEncoding ?? ""
    }
}
