import Darwin
import DetoursProcess
import Foundation

/// Actor for thread-safe git status operations with caching
actor GitStatusProvider {
    static let shared = GitStatusProvider()

    typealias CommandRunner = @Sendable ([String], URL) async -> Data?

    private var cache: [URL: CachedStatus] = [:]
    private var activeRequests: [URL: UUID] = [:]
    private var directoryInvalidations: [URL: UUID] = [:]
    private var invalidationGeneration = UUID()
    private let cacheTTL: TimeInterval = 5.0
    private let commandRunner: CommandRunner?

    init(commandRunner: CommandRunner? = nil) {
        self.commandRunner = commandRunner
    }

    private struct CachedStatus {
        let statuses: [URL: GitStatus]
        let timestamp: Date
    }

    /// Get git statuses for all files in a directory
    /// Returns empty dictionary if not a git repo or git is not available
    func status(for directory: URL) async -> [URL: GitStatus] {
        guard !Task.isCancelled else { return [:] }
        // Check cache first
        if let cached = cache[directory],
           Date().timeIntervalSince(cached.timestamp) < cacheTTL {
            return cached.statuses
        }
        cache.removeValue(forKey: directory)

        let requestID = UUID()
        let generation = invalidationGeneration
        let directoryGeneration = directoryInvalidations[directory]
        activeRequests[directory] = requestID
        defer {
            if activeRequests[directory] == requestID {
                activeRequests.removeValue(forKey: directory)
            }
        }

        // Check if this is a git repo
        let isRepository = await isGitRepository(directory)
        guard !Task.isCancelled else { return [:] }
        guard generation == invalidationGeneration, directoryGeneration == directoryInvalidations[directory] else {
            return cache[directory]?.statuses ?? [:]
        }
        guard isRepository else {
            if activeRequests[directory] == requestID {
                cache[directory] = CachedStatus(statuses: [:], timestamp: Date())
            }
            return cache[directory]?.statuses ?? [:]
        }

        // Run git status
        let statuses = await runGitStatus(in: directory)
        guard !Task.isCancelled else { return [:] }
        guard generation == invalidationGeneration, directoryGeneration == directoryInvalidations[directory] else {
            return cache[directory]?.statuses ?? [:]
        }
        guard activeRequests[directory] == requestID else { return cache[directory]?.statuses ?? statuses }
        cache[directory] = CachedStatus(statuses: statuses, timestamp: Date())
        return statuses
    }

    func status(for directory: Location) async -> [Location: GitStatus] {
        switch directory {
        case .local(let url):
            let statuses = await status(for: url)
            return Dictionary(uniqueKeysWithValues: statuses.map { (.local($0.key), $0.value) })
        case .remote:
            return [:]
        }
    }

    /// Invalidate cache for a directory (call after file operations)
    func invalidateCache(for directory: URL) {
        cache.removeValue(forKey: directory)
        activeRequests.removeValue(forKey: directory)
        directoryInvalidations[directory] = UUID()
    }

    func invalidateCache(for directory: Location) {
        guard case .local(let url) = directory else { return }
        invalidateCache(for: url)
    }

    /// Invalidate all cached statuses
    func invalidateAllCaches() {
        cache.removeAll()
        activeRequests.removeAll()
        directoryInvalidations.removeAll()
        invalidationGeneration = UUID()
    }

    // MARK: - Private

    private func isGitRepository(_ directory: URL) async -> Bool {
        guard let data = await runGit(arguments: ["rev-parse", "--is-inside-work-tree"], in: directory) else { return false }
        return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) == "true"
    }

    private func runGitStatus(in directory: URL) async -> [URL: GitStatus] {
        guard let data = await runGit(arguments: ["status", "--porcelain", "-uall"], in: directory),
              let output = String(data: data, encoding: .utf8) else { return [:] }
        let root = await getGitRoot(for: directory) ?? directory
        return parseGitStatus(output, gitRoot: root)
    }

    private func runGit(arguments: [String], in directory: URL) async -> Data? {
        if let commandRunner { return await commandRunner(arguments, directory) }
        let task = Task.detached(priority: .utility) {
            Self.readGitOutput(arguments: arguments, in: directory)
        }
        return await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
    }

    private nonisolated static func readGitOutput(arguments: [String], in directory: URL) -> Data? {
        guard !Task.isCancelled else { return nil }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = ["-c", "core.fsmonitor=false"] + arguments
        process.environment = ["GIT_CONFIG_NOSYSTEM": "1"]
        process.currentDirectoryURL = directory
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            let drain = PipeDrain.start(reading: pipe.fileHandleForReading)
            let deadline = Date().addingTimeInterval(5)
            while process.isRunning, Date() < deadline, !Task.isCancelled {
                Thread.sleep(forTimeInterval: 0.01)
            }
            let interrupted = process.isRunning || Task.isCancelled
            if process.isRunning {
                process.terminate()
                let terminationDeadline = Date().addingTimeInterval(1)
                while process.isRunning, Date() < terminationDeadline {
                    Thread.sleep(forTimeInterval: 0.01)
                }
                if process.isRunning { kill(process.processIdentifier, SIGKILL) }
            }
            process.waitUntilExit()
            let output = drain.wait()
            return !interrupted && process.terminationStatus == 0 ? output : nil
        } catch {
            return nil
        }
    }

    /// Parse git status --porcelain output
    /// Format: XY filename
    /// X = index status, Y = working tree status
    private func parseGitStatus(_ output: String, gitRoot: URL) -> [URL: GitStatus] {
        var statuses: [URL: GitStatus] = [:]

        for line in output.components(separatedBy: "\n") {
            guard line.count >= 3 else { continue }

            let indexChar = line[line.startIndex]
            let workTreeChar = line[line.index(after: line.startIndex)]
            let filename = String(line.dropFirst(3))

            // Handle renamed files (format: "R  old -> new")
            var actualFilename: String
            if let arrowRange = filename.range(of: " -> ") {
                actualFilename = String(filename[arrowRange.upperBound...])
            } else {
                actualFilename = filename
            }

            // Filenames with special characters arrive C-quoted; decode them, don't just unwrap them.
            if actualFilename.hasPrefix("\""), actualFilename.hasSuffix("\""), actualFilename.count >= 2 {
                actualFilename = Self.unquoteCQuoted(String(actualFilename.dropFirst().dropLast()))
            }

            let fileURL = gitRoot.appendingPathComponent(actualFilename)
            let status = determineStatus(index: indexChar, workTree: workTreeChar)

            if status != .clean {
                statuses[fileURL] = status
            }
        }

        return statuses
    }

    /// Decodes git's C-style quoting (octal \nnn escapes plus \\, \", \t, \n, \r) back into the real bytes.
    /// git --porcelain quotes any filename with non-ASCII or special characters when core.quotepath is on
    /// (the default), so stripping the surrounding quotes alone leaves literal escape sequences in the path.
    ///
    /// The remote helper carries its own copy in Server/GitOperations.swift because it ships as a
    /// standalone binary. GitPorcelainUnquoteTests asserts the two stay in agreement.
    static func unquoteCQuoted(_ value: String) -> String {
        let scalars = Array(value.utf8)
        var bytes: [UInt8] = []
        var index = 0
        while index < scalars.count {
            let byte = scalars[index]
            guard byte == UInt8(ascii: "\\") else {
                bytes.append(byte)
                index += 1
                continue
            }
            index += 1
            guard index < scalars.count else {
                bytes.append(byte)
                break
            }
            let escape = scalars[index]
            index += 1
            switch escape {
            case UInt8(ascii: "n"): bytes.append(0x0A)
            case UInt8(ascii: "t"): bytes.append(0x09)
            case UInt8(ascii: "r"): bytes.append(0x0D)
            case UInt8(ascii: "\\"): bytes.append(0x5C)
            case UInt8(ascii: "\""): bytes.append(0x22)
            case UInt8(ascii: "0")...UInt8(ascii: "7"):
                var octal = Int(escape - UInt8(ascii: "0"))
                var consumed = 0
                while consumed < 2, index < scalars.count,
                      scalars[index] >= UInt8(ascii: "0"), scalars[index] <= UInt8(ascii: "7") {
                    octal = octal * 8 + Int(scalars[index] - UInt8(ascii: "0"))
                    index += 1
                    consumed += 1
                }
                bytes.append(UInt8(octal & 0xFF))
            default:
                bytes.append(escape)
            }
        }
        // Git encodes quoted filenames as UTF-8 byte sequences; decode them byte-exact.
        // swiftlint:disable:next optional_data_string_conversion
        return String(decoding: bytes, as: UTF8.self)
    }

    private func getGitRoot(for directory: URL) async -> URL? {
        guard let data = await runGit(arguments: ["rev-parse", "--show-toplevel"], in: directory),
              let output = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !output.isEmpty else { return nil }
        return URL(fileURLWithPath: output)
    }

    /// Determine git status from porcelain format codes
    private func determineStatus(index: Character, workTree: Character) -> GitStatus {
        // Untracked files
        if index == "?" && workTree == "?" {
            return .untracked
        }

        // Conflicts (unmerged)
        if index == "U" || workTree == "U" ||
           (index == "A" && workTree == "A") ||
           (index == "D" && workTree == "D") {
            return .conflict
        }

        // Staged (index has changes, working tree clean or also modified)
        if index != " " && index != "?" {
            // If only staged (working tree clean), show as staged
            if workTree == " " {
                return .staged
            }
            // If both staged and modified, show as modified (more urgent)
            return .modified
        }

        // Modified in working tree
        if workTree == "M" || workTree == "D" {
            return .modified
        }

        return .clean
    }
}
