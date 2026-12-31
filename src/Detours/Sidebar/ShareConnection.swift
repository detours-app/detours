import AppKit
import Foundation
import NetFS

/// Takes one connection to a network share from the address to the open folder.
@MainActor
@Observable
final class ShareConnectionModel {
    enum Step: Equatable {
        case address, connecting, login, shares, shareName, failed
    }

    struct Login {
        var username: String
        var password: String
    }

    /// The outside world, so that the sequence can be tested without a server.
    @MainActor
    struct Services {
        var savedLogin: (_ server: String, _ username: String?) async throws -> KeychainCredentialStore.Login = {
            try await KeychainCredentialStore.shared.login(server: $0, username: $1)
        }
        var shares: (URL, Login) async throws -> [String] = {
            try await NetworkShareList.shares(on: $0, username: $1.username, password: $1.password)
        }
        var mount: (URL, Login?) async throws -> NetworkMounter.Opened = {
            try await NetworkMounter.shared.mount(url: $0, username: $1?.username, password: $1?.password)
        }
    }

    struct Result {
        let folder: URL
        let address: URL
        /// Set when the person typed a password and asked for it to be saved.
        let loginToSave: Login?
    }

    var address = "" { didSet { if address != oldValue { message = nil } } }
    var username = ""
    var password = ""
    var remembersPassword = true
    var shareName = ""
    var selectedShare: String?

    private(set) var step: Step
    private(set) var message: String?
    private(set) var shares: [String] = []
    private(set) var serverName: String
    let recentShares: [String]
    /// Clicked in the sidebar, so there is no address to correct.
    let isFixedServer: Bool

    var onFinish: ((Result) -> Void)?
    private let services: Services
    private var url: URL?
    private var login: Login?
    private var typedAttempts = 0
    private var task: Task<Void, Never>?

    init(server: URL? = nil, name: String = "", recentShares: [String] = [], services: Services? = nil) {
        self.services = services ?? Services()
        self.recentShares = recentShares
        serverName = name
        url = server
        isFixedServer = server != nil
        step = server == nil ? .address : .connecting
    }

    // MARK: - What the window needs

    var canContinue: Bool {
        switch step {
        case .address: Self.url(from: address) != nil
        case .login: !username.isEmpty && !password.isEmpty
        case .shares: selectedShare != nil
        case .shareName: !trimmedShareName.isEmpty
        case .failed: true
        case .connecting: false
        }
    }

    var showsAddressProblem: Bool {
        !address.trimmingCharacters(in: .whitespaces).isEmpty && Self.url(from: address) == nil
    }

    static func url(from text: String) -> URL? {
        let address = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !address.isEmpty else { return nil }
        guard let url = URL(string: address.contains("://") ? address : "smb://" + address),
              let scheme = url.scheme?.lowercased(), scheme == "smb" || scheme == "nfs",
              let host = url.host, !host.isEmpty, url.password == nil else { return nil }
        return url
    }

    // MARK: - Steps

    /// Starts with the server clicked in the sidebar.
    func start() {
        guard isFixedServer else { return }
        connect()
    }

    /// The default button of every step.
    func proceed() {
        guard canContinue else { return }
        switch step {
        case .address:
            url = Self.url(from: address)
            serverName = url?.host ?? ""
            connect()
        case .login:
            login = Login(username: username, password: password)
            typedAttempts += 1
            guard let url, let login else { return }
            run { try await self.openServer(url, login) }
        case .shares:
            if let selectedShare { open(share: selectedShare) }
        case .shareName:
            open(share: trimmedShareName)
        case .failed:
            connect()
        case .connecting:
            break
        }
    }

    /// Goes back to what the person can correct. Returns false when the window should close.
    func goBack() -> Bool {
        let wasConnecting = step == .connecting
        stop()
        forgetLogin()
        guard wasConnecting, !isFixedServer else { return false }
        show(.address)
        return true
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    func moveSelection(by offset: Int) {
        guard step == .shares, !shares.isEmpty else { return }
        let current = selectedShare.flatMap(shares.firstIndex) ?? 0
        selectedShare = shares[min(max(current + offset, 0), shares.count - 1)]
    }

    // MARK: - Sequence

    private var trimmedShareName: String {
        shareName.trimmingCharacters(in: CharacterSet(charactersIn: "/").union(.whitespacesAndNewlines))
    }

    /// A password stays in memory only for the attempt it belongs to.
    private func forgetLogin() {
        login = nil
        password = ""
    }

    private func connect() {
        forgetLogin()
        typedAttempts = 0
        run {
            guard let url = self.url, let server = KeychainCredentialStore.account(for: url) else {
                throw NetworkMountError.invalidURL
            }
            guard url.scheme?.lowercased() != "nfs" else {
                try await self.openWithoutPassword(url)
                return
            }
            let user = url.user(percentEncoded: false)
            self.username = user ?? self.username
            let saved = try await self.services.savedLogin(server, user)
            // The person may have turned to another server while macOS asked for Touch ID.
            try Task.checkCancellation()
            switch saved {
            case .automatic:
                try await self.openServer(url, nil)
            case let .saved(username, password):
                self.username = username
                let login = Login(username: username, password: password)
                self.login = login
                try await self.openServer(url, login)
            case let .prompt(message):
                self.askForLogin(message)
            }
        }
    }

    /// NFS decides by the computer, not by a person's password.
    private func openWithoutPassword(_ url: URL) async throws {
        do {
            try await mount(url, nil)
        } catch NetworkMountError.authenticationFailed {
            throw NetworkMountError.permissionDenied
        }
    }

    /// An address that names a share opens it. Otherwise the server is asked for its shares.
    /// Address and login travel together, so a login can never reach another server.
    private func openServer(_ url: URL, _ login: Login?) async throws {
        try await retryingLogin(login) {
            guard Self.needsShare(url) else {
                try await self.mount(url, login)
                return
            }
            guard let login else {
                try await self.openWithoutLogin(url)
                return
            }
            let found: [String]
            do {
                found = try await self.services.shares(url, login)
            } catch NetworkMountError.unknown {
                try Task.checkCancellation()
                self.show(.shareName)
                return
            }
            try Task.checkCancellation()
            self.shares = found
            if found.count == 1, let share = Self.address(of: found[0], on: url) {
                try await self.mount(share, login)
            } else if found.isEmpty {
                self.show(.shareName, "The server didn’t name any shares. Enter the name if you know it.")
            } else {
                self.selectedShare = found.first
                self.show(.shares)
            }
        }
    }

    /// Wherever the server turns the login down, the person can type another one.
    private func retryingLogin(_ login: Login?, _ work: @MainActor () async throws -> Void) async throws {
        do {
            try await work()
        } catch NetworkMountError.authenticationFailed {
            try Task.checkCancellation()
            guard let url else { throw NetworkMountError.invalidURL }
            askForLogin(NetworkMountError.loginPrompt(for: url, typedAttempts: typedAttempts, hasCredentials: login != nil))
        }
    }

    /// Some servers let the Mac in by itself. Any other answer than silence means that it wants a login.
    private func openWithoutLogin(_ url: URL) async throws {
        do {
            try await mount(url, nil)
        } catch let NetworkMountError.mountFailed(code) where [-6003, -6004, Int32(ENETFSNOSHARESAVAIL)].contains(code) {
            try Task.checkCancellation()
            askForLogin("")
        }
    }

    private func open(share: String) {
        let origin = step
        guard let url, let address = Self.address(of: share, on: url) else { return }
        let login = login
        run(fallback: origin) {
            try await self.retryingLogin(login) { try await self.mount(address, login) }
        }
    }

    private func mount(_ address: URL, _ login: Login?) async throws {
        let opened = try await services.mount(address, login)
        try Task.checkCancellation()
        onFinish?(Result(
            folder: opened.folder, address: address,
            // A share that was open before proves nothing about the password just typed.
            loginToSave: typedAttempts > 0 && remembersPassword && opened.isNew ? login : nil
        ))
        forgetLogin()
    }

    private func askForLogin(_ text: String) {
        forgetLogin()
        show(.login, text.isEmpty ? nil : text)
    }

    /// Runs one attempt. A problem returns to the step it came from, where it can be corrected.
    private func run(fallback: Step? = nil, _ work: @escaping @MainActor () async throws -> Void) {
        let origin = fallback ?? (isFixedServer ? .failed : .address)
        task?.cancel()
        show(.connecting)
        task = Task { @MainActor in
            do {
                try Task.checkCancellation()
                try await work()
            } catch {
                guard !Task.isCancelled else { return }
                if case NetworkMountError.cancelled = error {
                    onCancelled?()
                    return
                }
                FileProblem.log(String(reflecting: error))
                if origin == .address || origin == .failed { forgetLogin() }
                show(origin, (error as? NetworkMountError)?.errorDescription ?? "Check the address and connect again.")
            }
        }
    }

    /// Touch ID was turned down, so there is nothing left to show.
    var onCancelled: (() -> Void)?

    private func show(_ next: Step, _ text: String? = nil) {
        step = next
        message = text
    }

    nonisolated static func needsShare(_ url: URL) -> Bool {
        url.scheme?.lowercased() == "smb" && url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")).isEmpty
    }

    nonisolated static func address(of share: String, on server: URL) -> URL? {
        guard var parts = URLComponents(url: server, resolvingAgainstBaseURL: false) else { return nil }
        guard let name = share.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed.subtracting(CharacterSet(charactersIn: "/"))) else {
            return nil
        }
        parts.percentEncodedPath = "/" + name
        return parts.url
    }
}
