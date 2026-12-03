import AppKit

extension FileListViewController {
    nonisolated static func remoteEditorURL(
        scheme: RemoteEditorApplication.RemoteScheme,
        sshTarget: String,
        path: String,
        isDirectory: Bool = false
    ) -> URL? {
        switch scheme {
        case .redmargin:
            return redmarginRemoteURL(sshTarget: sshTarget, path: path, isDirectory: isDirectory)
        case .vscodeRemote(let urlScheme):
            return vsCodeFamilyRemoteURL(urlScheme: urlScheme, sshTarget: sshTarget, path: path)
        case .zedSSH:
            return zedRemoteURL(sshTarget: sshTarget, path: path)
        }
    }

    nonisolated private static func redmarginRemoteURL(sshTarget: String, path: String, isDirectory: Bool) -> URL? {
        var components = URLComponents()
        components.scheme = "redmargin"
        components.host = "open"
        components.queryItems = [
            URLQueryItem(name: "host", value: sshTarget),
            URLQueryItem(name: "path", value: path),
            URLQueryItem(name: "kind", value: isDirectory ? "folder" : "file"),
        ]
        return components.url
    }

    nonisolated private static func vsCodeFamilyRemoteURL(urlScheme: String, sshTarget: String, path: String) -> URL? {
        var targetAllowed = CharacterSet.urlPathAllowed
        targetAllowed.remove(charactersIn: "/+")
        let encodedTarget = sshTarget.addingPercentEncoding(withAllowedCharacters: targetAllowed) ?? sshTarget

        let normalizedPath = path.hasPrefix("/") ? path : "/" + path
        let encodedPath = normalizedPath.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? normalizedPath

        return URL(string: "\(urlScheme)://vscode-remote/ssh-remote+\(encodedTarget)\(encodedPath)")
    }

    nonisolated private static func zedRemoteURL(sshTarget: String, path: String) -> URL? {
        var targetAllowed = CharacterSet.urlPathAllowed
        targetAllowed.remove(charactersIn: "/")
        let encodedTarget = sshTarget.addingPercentEncoding(withAllowedCharacters: targetAllowed) ?? sshTarget

        let normalizedPath = path.hasPrefix("/") ? path : "/" + path
        let encodedPath = normalizedPath.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? normalizedPath

        return URL(string: "zed://ssh/\(encodedTarget)\(encodedPath)")
    }

    static func installedRemoteEditorApplications() -> [RemoteEditorApplication] {
        var apps: [RemoteEditorApplication] = []
        var seen: Set<String> = []
        let fileManager = FileManager.default
        for candidate in remoteEditorCandidates() {
            let urls = ([NSWorkspace.shared.urlForApplication(withBundleIdentifier: candidate.bundleID)] + candidate.commonPaths.map {
                URL(fileURLWithPath: $0)
            }).compactMap { $0 }
            for url in urls where fileManager.fileExists(atPath: url.path) {
                let path = url.standardizedFileURL.path
                guard seen.insert(path).inserted else { continue }
                apps.append(remoteEditorApplication(for: url, candidate: candidate))
                break
            }
        }
        return apps
    }

    static func remoteEditorApplication(for appURL: URL) -> RemoteEditorApplication? {
        let standardizedPath = appURL.standardizedFileURL.path
        let bundleID = Bundle(url: appURL)?.bundleIdentifier

        for candidate in remoteEditorCandidates() {
            let commonPaths = candidate.commonPaths.map { URL(fileURLWithPath: $0).standardizedFileURL.path }
            if bundleID == candidate.bundleID || commonPaths.contains(standardizedPath) {
                return remoteEditorApplication(for: appURL, candidate: candidate)
            }
        }

        return nil
    }

    static func defaultRemoteEditorApplication(forFileName fileName: String) -> RemoteEditorApplication? {
        let lookupFileName = RemoteHost.cacheFileName(remotePath: fileName)
        let lookupDirectory = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("DetoursRemoteOpenLookup", isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let lookupURL = lookupDirectory.appendingPathComponent(lookupFileName, isDirectory: false)

        do {
            try FileManager.default.createDirectory(at: lookupDirectory, withIntermediateDirectories: true)
            try Data().write(to: lookupURL, options: .atomic)
            defer { try? FileManager.default.removeItem(at: lookupDirectory) }
            return NSWorkspace.shared.urlForApplication(toOpen: lookupURL)
                .flatMap(Self.remoteEditorApplication(for:))
        } catch {
            try? FileManager.default.removeItem(at: lookupDirectory)
            return nil
        }
    }

    private static func remoteEditorApplication(for appURL: URL, candidate: RemoteEditorCandidate) -> RemoteEditorApplication {
        let appName = (try? appURL.resourceValues(forKeys: [.localizedNameKey]).localizedName)
            ?? candidate.displayName
        return RemoteEditorApplication(displayName: appName, appURL: appURL, scheme: candidate.scheme)
    }

    private static func remoteEditorCandidates() -> [RemoteEditorCandidate] {
        [
            RemoteEditorCandidate(
                displayName: "Redmargin",
                bundleID: "com.redmargin.app",
                commonPaths: [
                    "/Applications/Redmargin.app",
                    "\(FileManager.default.homeDirectoryForCurrentUser.path)/Applications/Redmargin.app",
                ],
                scheme: .redmargin
            ),
            RemoteEditorCandidate(
                displayName: "Visual Studio Code",
                bundleID: "com.microsoft.VSCode",
                commonPaths: [
                    "/Applications/Visual Studio Code.app",
                    "\(FileManager.default.homeDirectoryForCurrentUser.path)/Applications/Visual Studio Code.app",
                ],
                scheme: .vscodeRemote(urlScheme: "vscode")
            ),
            RemoteEditorCandidate(
                displayName: "Visual Studio Code - Insiders",
                bundleID: "com.microsoft.VSCodeInsiders",
                commonPaths: [
                    "/Applications/Visual Studio Code - Insiders.app",
                    "\(FileManager.default.homeDirectoryForCurrentUser.path)/Applications/Visual Studio Code - Insiders.app",
                ],
                scheme: .vscodeRemote(urlScheme: "vscode-insiders")
            ),
            RemoteEditorCandidate(
                displayName: "Cursor",
                bundleID: "com.todesktop.230313mzl4w4u92",
                commonPaths: [
                    "/Applications/Cursor.app",
                    "\(FileManager.default.homeDirectoryForCurrentUser.path)/Applications/Cursor.app",
                ],
                scheme: .vscodeRemote(urlScheme: "cursor")
            ),
            RemoteEditorCandidate(
                displayName: "Zed",
                bundleID: "dev.zed.Zed",
                commonPaths: [
                    "/Applications/Zed.app",
                    "\(FileManager.default.homeDirectoryForCurrentUser.path)/Applications/Zed.app",
                ],
                scheme: .zedSSH
            ),
        ]
    }

}

struct RemoteEditorApplication: Equatable {
    enum RemoteScheme: Equatable {
        case redmargin
        case vscodeRemote(urlScheme: String)
        case zedSSH
    }

    let displayName: String
    let appURL: URL
    let scheme: RemoteScheme

    func remoteURL(sshTarget: String, path: String, isDirectory: Bool = false) -> URL? {
        FileListViewController.remoteEditorURL(scheme: scheme, sshTarget: sshTarget, path: path, isDirectory: isDirectory)
    }
}

private struct RemoteEditorCandidate {
    let displayName: String
    let bundleID: String
    let commonPaths: [String]
    let scheme: RemoteEditorApplication.RemoteScheme
}
