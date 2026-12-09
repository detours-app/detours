import AppKit
import os.log

private let logger = Logger(subsystem: "com.detours", category: "split")

/// Ejects sidebar volumes with the method each kind of volume needs and reports failures in plain language.
enum VolumeEjector {
    struct Failure {
        let volumeName: String
        let error: Error
    }

    /// Ejects one volume and returns its failure, if any.
    ///
    /// Disk images go through `diskutil eject` because NSWorkspace leaves them attached. Network shares go
    /// through `diskutil unmount`, which handles busy shares better. Other disks use NSWorkspace.
    static func eject(_ volume: VolumeInfo) -> [Failure] {
        do {
            if let device = diskImageDevice(mountedAt: volume.url.path) {
                try VolumeEjectionError.run(diskutil(["eject", device]))
            } else if volume.isNetwork {
                try unmountNetworkVolume(volume.url)
            } else {
                try NSWorkspace.shared.unmountAndEjectDevice(at: volume.url)
            }
            return []
        } catch {
            logger.error("Failed to eject volume: \(String(describing: error))")
            return [Failure(volumeName: volume.name, error: error)]
        }
    }

    /// Unmounts every mounted share from `host` and returns the shares that stayed mounted.
    static func ejectServer(host: String, mountedVolumes: [VolumeInfo]) -> [Failure] {
        volumes(mountedVolumes, onServer: host).compactMap { volume in
            do {
                try unmountNetworkVolume(volume.url)
                return nil
            } catch {
                logger.error("Failed to eject server volume: \(String(describing: error))")
                return Failure(volumeName: volume.name, error: error)
            }
        }
    }

    static func volumes(_ volumes: [VolumeInfo], onServer host: String) -> [VolumeInfo] {
        let serverHost = host.lowercased()
        return volumes.filter { volume in
            guard let volumeHost = volume.serverHost?.lowercased() else { return false }
            return volumeHost == serverHost ||
                volumeHost.hasPrefix(serverHost + ".") ||
                serverHost.hasPrefix(volumeHost + ".")
        }
    }

    /// The alert title and text for failed ejections, or nil when every volume ejected.
    static func alertText(for failures: [Failure]) -> (title: String, message: String)? {
        guard let first = failures.first else { return nil }
        if failures.count == 1 {
            return ("Could not eject \"\(first.volumeName)\"", VolumeEjectionError.message(for: first.error))
        }
        return (
            "Could not eject \(failures.count) volumes",
            failures.map { "\($0.volumeName) - \(VolumeEjectionError.message(for: $0.error))" }
                .joined(separator: "\n\n")
        )
    }

    @MainActor
    static func presentFailures(_ failures: [Failure]) {
        guard let text = alertText(for: failures) else { return }
        let alert = NSAlert()
        alert.messageText = text.title
        alert.informativeText = text.message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    /// The whole-disk device of the attached disk image mounted at `path`, read from `hdiutil info -plist` output.
    static func diskImageDevice(mountedAt path: String, hdiutilInfo data: Data) throws -> String? {
        guard let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let images = plist["images"] as? [[String: Any]] else {
            return nil
        }
        for image in images {
            guard let entities = image["system-entities"] as? [[String: Any]],
                  entities.contains(where: { $0["mount-point"] as? String == path }),
                  let device = entities.first?["dev-entry"] as? String else { continue }
            return device
        }
        return nil
    }

    private static func diskImageDevice(mountedAt path: String) -> String? {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
        process.arguments = ["info", "-plist"]
        process.standardOutput = pipe
        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return try diskImageDevice(mountedAt: path, hdiutilInfo: data)
        } catch {
            logger.error("Failed to get disk image info: \(error.localizedDescription)")
            return nil
        }
    }

    private static func unmountNetworkVolume(_ url: URL) throws {
        do {
            try VolumeEjectionError.run(diskutil(["unmount", url.path]))
        } catch is VolumeEjectionError {
            try VolumeEjectionError.run(diskutil(["unmount", "force", url.path]))
        }
    }

    private static func diskutil(_ arguments: [String]) -> Process {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/diskutil")
        process.arguments = arguments
        return process
    }
}
