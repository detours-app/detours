import Foundation

extension UITestEnvironment {
    /// Sample file servers for the share window. A run provides them in its control folder,
    /// with one folder below the test root for each share. Without that file the real network is used.
    @MainActor
    static var shareServices: ShareConnectionModel.Services? {
        guard isEnabled, let root = rootDirectory, let control = controlDirectory,
              let data = try? Data(contentsOf: control.appendingPathComponent(".detours-sample-shares.json")),
              let servers = try? JSONDecoder().decode([String: [String]].self, from: data) else { return nil }
        let isAllowed = { (login: ShareConnectionModel.Login?) in login?.password == "sample2026" }
        return ShareConnectionModel.Services(
            savedLogin: { _, _ in .automatic },
            shares: { url, login in
                guard isAllowed(login) else { throw NetworkMountError.authenticationFailed }
                return servers[url.host ?? ""] ?? []
            },
            mount: { url, login in
                guard let host = url.host, servers[host] != nil else {
                    try await Task.sleep(for: .seconds(60))
                    throw NetworkMountError.serverUnreachable
                }
                guard isAllowed(login) else { throw NetworkMountError.authenticationFailed }
                return .init(folder: root.appendingPathComponent(url.lastPathComponent), isNew: true)
            }
        )
    }
}
