import Foundation

enum WindowsPathError: Error, Equatable {
    case expectedRemote(Location)
    case invalidDrivePath(String)
    case nativePathRequired(String)
    case parentTraversal(String)
}

struct WindowsNameError: LocalizedError {
    let name: String
    let problem: String
    let fromMac: Bool

    var errorDescription: String? {
        problem.contains("“\(name)”") ? problem : "Windows cannot use the name “\(name)”. \(problem)"
    }
    var recoverySuggestion: String? { fromMac ? "Rename the file on your Mac and copy it again." : nil }
}

struct WindowsPath: Equatable, Sendable {
    static func nameProblem(_ name: String) -> String? {
        let forbidden = #"<>:"/\|?*"#
        if name.isEmpty { return "Enter a name." }
        if name.utf16.count > 255 { return "The name “\(name)” is too long for Windows." }
        if name.hasSuffix(" ") || name.hasSuffix(".") {
            return "Windows names cannot end with a space or a period."
        }
        if name.unicodeScalars.contains(where: { $0.value < 32 || forbidden.unicodeScalars.contains($0) }) {
            return #"Windows does not allow these characters in names: < > : " / \ | ? *"#
        }
        let base = name.prefix { $0 != "." }.trimmingCharacters(in: .whitespaces).uppercased()
        if ["CON", "PRN", "AUX", "NUL", "CONIN$", "CONOUT$"].contains(base) ||
            (base.count == 4 && (base.hasPrefix("COM") || base.hasPrefix("LPT")) && "123456789¹²³".contains(base.suffix(1))) {
            return "Windows reserves the name “\(base)”."
        }
        return nil
    }

    static func validateName(_ name: String, fromMac: Bool = false) throws {
        if let problem = nameProblem(name) {
            throw WindowsNameError(name: name, problem: problem, fromMac: fromMac)
        }
    }

    static let syntheticRoot = "/"

    let remotePath: String

    init(remotePath: String) throws {
        self.remotePath = try Self.normalizedRemotePath(remotePath)
    }

    private init(validatedRemotePath: String) {
        remotePath = validatedRemotePath
    }

    init(location: Location, hostID: UUID) throws {
        guard case .remote(let locationHostID, let path) = location, locationHostID == hostID else {
            throw WindowsPathError.expectedRemote(location)
        }
        try self.init(remotePath: path)
    }

    var isSyntheticRoot: Bool {
        remotePath == Self.syntheticRoot
    }

    var isDriveRoot: Bool {
        Self.driveLetter(in: remotePath) != nil && components.count == 1
    }

    var nativePath: String? {
        guard !isSyntheticRoot else { return nil }
        let trimmed = remotePath.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let native = trimmed.replacingOccurrences(of: "/", with: "\\")
        return isDriveRoot ? native + "\\" : native
    }

    var sftpPath: String? {
        guard !isSyntheticRoot else { return nil }
        let trimmed = remotePath.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return isDriveRoot ? trimmed + "/" : trimmed
    }

    var parent: WindowsPath {
        if isSyntheticRoot || isDriveRoot {
            return WindowsPath(validatedRemotePath: Self.syntheticRoot)
        }
        let parentComponents = components.dropLast()
        let parent = parentComponents.isEmpty ? Self.syntheticRoot : "/" + parentComponents.joined(separator: "/")
        return WindowsPath(validatedRemotePath: parent)
    }

    func appending(_ component: String) throws -> WindowsPath {
        let cleaned = component
            .replacingOccurrences(of: "\\", with: "/")
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !cleaned.isEmpty else { return self }
        guard !cleaned.split(separator: "/").contains("..") else {
            throw WindowsPathError.parentTraversal(component)
        }
        if isSyntheticRoot {
            return try WindowsPath(remotePath: "/" + cleaned)
        }
        return try WindowsPath(remotePath: remotePath + "/" + cleaned)
    }

    func resolvingLink(_ target: String) throws -> WindowsPath {
        var path = target.replacingOccurrences(of: "\\", with: "/")
        if path.hasPrefix("//?/") || path.hasPrefix("/??/") { path.removeFirst(4) }
        guard !path.isEmpty, !path.hasPrefix("//"), let drive = components.first else {
            throw WindowsPathError.invalidDrivePath(target)
        }
        var parts = path.split(separator: "/").map(String.init)
        var result = path.hasPrefix("/") ? [drive] : parent.components
        if let first = parts.first, Self.isDriveComponent(first) {
            result = [parts.removeFirst()]
        }
        for part in parts where part != "." {
            if part == ".." {
                if result.count > 1 { result.removeLast() }
            } else {
                result.append(part)
            }
        }
        return try WindowsPath(remotePath: "/" + result.joined(separator: "/"))
    }

    static func remotePath(fromNative nativePath: String) throws -> String {
        let plain = nativePath.hasPrefix(#"\\?\"#) ? String(nativePath.dropFirst(4)) : nativePath
        let normalized = plain.replacingOccurrences(of: "\\", with: "/")
        return try normalizedRemotePath(normalized.hasPrefix("/") ? normalized : "/" + normalized)
    }

    static func location(fromNative nativePath: String, hostID: UUID) throws -> Location {
        .remote(hostID: hostID, path: try remotePath(fromNative: nativePath))
    }

    static func normalizedRemotePath(_ path: String) throws -> String {
        let slashPath = path.replacingOccurrences(of: "\\", with: "/")
        let trimmed = slashPath.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !trimmed.isEmpty else { return Self.syntheticRoot }

        let segments = trimmed.split(separator: "/").map(String.init)
        guard !segments.contains("..") else {
            throw WindowsPathError.parentTraversal(path)
        }

        let firstComponent = segments.first ?? ""
        guard isDriveComponent(firstComponent) else {
            throw WindowsPathError.invalidDrivePath(path)
        }
        return "/" + trimmed
    }

    private var components: [String] {
        remotePath
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            .split(separator: "/")
            .map(String.init)
    }

    private static func driveLetter(in path: String) -> Character? {
        let trimmed = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let first = trimmed.split(separator: "/", maxSplits: 1).first.map(String.init) ?? ""
        guard isDriveComponent(first), let letter = first.first else { return nil }
        return letter
    }

    private static func isDriveComponent(_ component: String) -> Bool {
        guard component.count == 2, component.last == ":" else { return false }
        guard let first = component.first else { return false }
        return first.isLetter
    }
}
