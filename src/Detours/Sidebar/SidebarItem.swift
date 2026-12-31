import AppKit

// MARK: - Sidebar Section

/// Sidebar sections in display order: Favorites first, as on the Quiet Pro board.
enum SidebarSection: CaseIterable {
    case favorites
    case devices
    case remoteHosts
    case network

    var title: String {
        switch self {
        case .devices: return "Devices"
        case .remoteHosts: return "SSH servers"
        case .network: return "Network shares"
        case .favorites: return "Favorites"
        }
    }
}

// MARK: - Sidebar Item

enum SidebarItem: Equatable {
    case section(SidebarSection)
    case device(VolumeInfo)
    case remoteHost(RemoteHost)
    case server(NetworkServer)
    case syntheticServer(SyntheticServer)
    case networkVolume(VolumeInfo)  // Volume displayed under a server in NETWORK section
    case favorite(URL)

    var url: URL? {
        switch self {
        case .section:
            return nil
        case .device(let volume):
            return volume.url
        case .remoteHost:
            return nil
        case .server(let server):
            return server.url
        case .syntheticServer:
            return nil
        case .networkVolume(let volume):
            return volume.url
        case .favorite(let url):
            return url
        }
    }

    static func == (lhs: SidebarItem, rhs: SidebarItem) -> Bool {
        switch (lhs, rhs) {
        case (.section(let a), .section(let b)):
            return a == b
        case (.device(let a), .device(let b)):
            return a.url == b.url
        case (.remoteHost(let a), .remoteHost(let b)):
            return a.id == b.id
        case (.server(let a), .server(let b)):
            return a == b
        case (.syntheticServer(let a), .syntheticServer(let b)):
            return a == b
        case (.networkVolume(let a), .networkVolume(let b)):
            return a.url == b.url
        case (.favorite(let a), .favorite(let b)):
            return a == b
        default:
            return false
        }
    }
}

// MARK: - Network Placeholder

enum NetworkPlaceholder: Equatable {
    case noServersFound
    case accessDenied
    case unavailable(String)

    var help: String {
        switch self {
        case .noServersFound: return text
        case .accessDenied: return "To find network shares, allow Detours in System Settings > Privacy & Security > Local Network."
        case .unavailable(let reason): return reason
        }
    }

    var text: String {
        switch self {
        case .noServersFound: return "No network shares found"
        case .accessDenied: return "Local Network access denied. Open Privacy & Security"
        case .unavailable: return "Couldn’t find network shares. Try again"
        }
    }
}

// MARK: - Volume Info

struct VolumeInfo {
    let url: URL
    let name: String
    let icon: NSImage
    let capacity: Int64?
    let availableCapacity: Int64?
    let isEjectable: Bool
    let isNetwork: Bool
    let serverHost: String?

    init(
        url: URL,
        name: String,
        icon: NSImage,
        capacity: Int64?,
        availableCapacity: Int64?,
        isEjectable: Bool,
        isNetwork: Bool = false,
        serverHost: String? = nil
    ) {
        self.url = url
        self.name = name
        self.icon = icon
        self.capacity = capacity
        self.availableCapacity = availableCapacity
        self.isEjectable = isEjectable
        self.isNetwork = isNetwork
        self.serverHost = serverHost
    }

    /// Format capacity as abbreviated string (e.g., "997G", "1.2T")
    var capacityString: String? {
        guard let available = availableCapacity else { return nil }
        return Self.formatBytes(available)
    }

    private static func formatBytes(_ bytes: Int64) -> String {
        let units = ["B", "K", "M", "G", "T", "P"]
        var value = Double(bytes)
        var unitIndex = 0

        while value >= 1000 && unitIndex < units.count - 1 {
            value /= 1000
            unitIndex += 1
        }

        if value >= 100 || unitIndex == 0 {
            return "\(Int(value))\(units[unitIndex])"
        } else if value >= 10 {
            return String(format: "%.0f%@", value, units[unitIndex])
        } else {
            return String(format: "%.1f%@", value, units[unitIndex])
        }
    }

    /// Whether the sidebar lists this volume under the server `host`, which also decides what ejecting
    /// that server unmounts.
    func belongs(toServerHost host: String) -> Bool {
        guard let serverHost else { return false }
        return Self.host(serverHost, belongsTo: host)
    }

    /// Case-insensitive host match that also accepts service names such as "vancouver._smb._tcp.local"
    /// or "vancouver_smb" for the server "Vancouver".
    static func host(_ volumeHost: String, belongsTo serverHost: String) -> Bool {
        let volumeHost = volumeHost.lowercased()
        let serverHost = serverHost.lowercased()
        return volumeHost == serverHost ||
            volumeHost.hasPrefix(serverHost + ".") || volumeHost.hasPrefix(serverHost + "_") ||
            serverHost.hasPrefix(volumeHost + ".") || serverHost.hasPrefix(volumeHost + "_")
    }
}

// MARK: - Synthetic Server

/// Represents a server derived from a mounted network volume that has no Bonjour discovery
struct SyntheticServer: Equatable, Hashable {
    let host: String
#if DETOURS_SCREENSHOT_FIXTURES
    var protocolLabel: String?
#endif

    var displayName: String {
        host
    }
}
