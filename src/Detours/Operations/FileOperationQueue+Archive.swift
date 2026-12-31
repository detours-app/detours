import AppKit
import DetoursProcess
import Foundation

extension FileOperationQueue {
    // MARK: - Heavy-lane Operations (continued)

    func performDuplicateStructure(source: URL, destination: URL, yearSubstitution: (String, String)?) async throws -> URL {
        let fileManager = FileManager.default
        startOperation(.duplicate(items: [source]), totalCount: 1)
        defer { finishOperation() }

        enterProtectedPaths([source, destination])
        defer { leaveProtectedPaths([source, destination]) }

        // Check if destination already exists
        if fileManager.fileExists(atPath: destination.path) {
            throw FileOperationError.destinationExists(destination)
        }

        // Collect all directories from source (sync operation)
        let directoriesToCreate = collectDirectories(from: source, to: destination, yearSubstitution: yearSubstitution)

        // Create all directories
        for dirURL in directoriesToCreate {
            do {
                try await runFileIO { try FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true, attributes: nil) }
            } catch {
                throw mapError(error, url: dirURL)
            }
        }

        return destination
    }

    private func collectDirectories(from source: URL, to destination: URL, yearSubstitution: (String, String)?) -> [URL] {
        var directoriesToCreate: [URL] = [destination]
        collectDirectoriesRecursive(source: source, destination: destination, relativePath: "", yearSubstitution: yearSubstitution, into: &directoriesToCreate)
        return directoriesToCreate
    }

    private func collectDirectoriesRecursive(source: URL, destination: URL, relativePath: String, yearSubstitution: (String, String)?, into directories: inout [URL]) {
        let fileManager = FileManager.default

        guard let contents = try? fileManager.contentsOfDirectory(at: source, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else {
            return
        }

        for item in contents {
            var isDir: ObjCBool = false
            guard fileManager.fileExists(atPath: item.path, isDirectory: &isDir), isDir.boolValue else {
                continue
            }

            // Skip packages (bundles like .app, .framework)
            if let isPackage = try? item.resourceValues(forKeys: [.isPackageKey]).isPackage, isPackage {
                continue
            }

            // Build relative path for this directory
            var folderName = item.lastPathComponent
            if let (fromYear, toYear) = yearSubstitution {
                folderName = folderName.replacingOccurrences(of: fromYear, with: toYear)
            }

            let newRelativePath = relativePath.isEmpty ? folderName : "\(relativePath)/\(folderName)"
            let destURL = destination.appendingPathComponent(newRelativePath)
            directories.append(destURL)

            // Recurse into subdirectory
            collectDirectoriesRecursive(source: item, destination: destination, relativePath: newRelativePath, yearSubstitution: yearSubstitution, into: &directories)
        }
    }

    func performArchive(items: [URL], format: ArchiveFormat, archiveName: String, password: String?,
                        protection: ZipProtection = .strong) async throws -> URL {
        guard format.supportsCreation else {
            throw FileProviderError.unsupportedOperation("RAR archives can only be extracted.")
        }
        if let password, !password.isEmpty {
            guard format.supportsPassword else {
                throw FileOperationError.archivePasswordInvalid("\(format.displayName) does not support passwords")
            }
            try ArchivePasswordValidation.validate(password, format: format, protection: protection)
        }
        let operation = FileOperation.archive(items: items, format: format)
        startOperation(operation, totalCount: items.count)
        defer { finishOperation() }

        // Verify tools are available
        if let missingTool = CompressionTools.unavailableToolName(for: format) {
            throw FileOperationError.archiveToolNotFound(missingTool)
        }

        // Determine destination path
        let parentDir = items[0].deletingLastPathComponent()
        let archiveURL = uniqueArchiveDestination(in: parentDir, baseName: archiveName, format: format)

        let protectedScope = items + [archiveURL]
        enterProtectedPaths(protectedScope)
        defer { leaveProtectedPaths(protectedScope) }

        reserveDestination(archiveURL)
        defer { releaseDestination(archiveURL) }

        try checkCancelled()

        // Calculate total source size for progress reporting
        let sourceSize = Self.calculateTotalSize(of: items)

        // Build and run the compression process
        switch format {
        case .zip:
            try await runZip(items: items, destination: archiveURL, password: password, protection: protection, sourceSize: sourceSize)
        case .sevenZ:
            try await runSevenZip(items: items, destination: archiveURL, password: password, sourceSize: sourceSize)
        case .tarGz:
            try await runTar(items: items, destination: archiveURL, flag: "z", sourceSize: sourceSize)
        case .tarBz2:
            try await runTar(items: items, destination: archiveURL, flag: "j", sourceSize: sourceSize)
        case .tarXz:
            try await runTar(items: items, destination: archiveURL, flag: "J", sourceSize: sourceSize)
        case .rar:
            throw FileProviderError.unsupportedOperation("RAR archives can only be extracted.")
        }

        updateProgress(operation: operation, currentItem: archiveURL, completed: items.count, total: items.count)
        return archiveURL
    }

    /// Recursively calculate total file size of given items.
    nonisolated static func calculateTotalSize(of items: [URL]) -> Int64 {
        let fm = FileManager.default
        let isRemovable = items.first.map { DirectoryLoader.isRemovableVolume($0) } ?? false
        var total: Int64 = 0
        for item in items {
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: item.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                if let enumerator = fm.enumerator(at: item, includingPropertiesForKeys: [.totalFileAllocatedSizeKey, .isRegularFileKey]) {
                    for case let fileURL as URL in enumerator {
                        var url = fileURL
                        if isRemovable { url.removeAllCachedResourceValues() }
                        if let values = try? url.resourceValues(forKeys: [.totalFileAllocatedSizeKey, .isRegularFileKey]),
                           values.isRegularFile == true {
                            total += Int64(values.totalFileAllocatedSize ?? 0)
                        }
                    }
                }
            } else {
                var url = item
                if isRemovable { url.removeAllCachedResourceValues() }
                if let values = try? url.resourceValues(forKeys: [.totalFileAllocatedSizeKey]) {
                    total += Int64(values.totalFileAllocatedSize ?? 0)
                }
            }
        }
        return total
    }

    private func runZip(items: [URL], destination: URL, password: String?, protection: ZipProtection, sourceSize: Int64) async throws {
        let layout = ArchiveSourceLayout(items: items)
        if let password, !password.isEmpty {
            try await runEncryptedZip(
                destination: destination,
                protection: protection,
                password: password,
                sourceSize: sourceSize,
                layout: layout
            )
            return
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: CompressionTool.zip.path)
        process.currentDirectoryURL = layout.workingDirectory

        var arguments = ["-r", "-q", "-nw", destination.path, "--"]
        arguments.append(contentsOf: layout.relativePaths)
        process.arguments = arguments

        let errorPipe = Pipe()
        process.standardError = errorPipe

        let mode: ArchiveProgressMode = sourceSize > 0 ? .pollFileSize(sourceSize: sourceSize) : .none
        try await runProcess(process, errorPipe: errorPipe, partialFile: destination, progressMode: mode)
    }

    private func runEncryptedZip(
        destination: URL,
        protection: ZipProtection,
        password: String,
        sourceSize: Int64,
        layout: ArchiveSourceLayout
    ) async throws {
        let invocation = PtyProcessInvocation(
            executable: protection == .strong ? CompressionTool.sevenZip.path : CompressionTool.zip.path,
            arguments: (protection == .strong
                ? ["a", "-tzip", "-mem=AES256", "-p", "-spd", "--", destination.path]
                : ["-er", "-q", "-nw", destination.path, "--"]) + layout.relativePaths,
            currentDirectory: layout.workingDirectory,
            password: password,
            responses: [.password, .password],
            minimumResponses: protection == .strong ? 1 : 2,
            passwordEchoPolicy: protection == .strong ? .disableBeforeResponse : .requireToolDisabled
        )
        let runnerTask = Task {
            try await PtyProcessRunner().run(invocation)
        }
        currentIOCancellable = AnyCancellableTask(runnerTask)
        defer { currentIOCancellable = nil }

        let progressTask = startEncryptedArchiveSizePolling(destination: destination, sourceSize: sourceSize)
        defer { progressTask.cancel() }

        do {
            let result = try await runnerTask.value
            try checkCancelled()
            guard result.status == 0 else {
                throw FileOperationError.archiveProcessFailed(Self.archiveDiagnostic(result))
            }
        } catch is CancellationError {
            try? FileManager.default.removeItem(at: destination)
            throw FileOperationError.cancelled
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
    }

    private func startEncryptedArchiveSizePolling(
        destination: URL,
        sourceSize: Int64
    ) -> Task<Void, Never> {
        Task { [weak self] in
            guard sourceSize > 0 else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard !Task.isCancelled else { return }
                let attributes = try? FileManager.default.attributesOfItem(atPath: destination.path)
                let currentSize = (attributes?[.size] as? Int64) ?? 0
                guard let self, let operation = self.currentOperation else { return }
                self.updateProgress(
                    operation: operation,
                    currentItem: destination,
                    completed: 0,
                    total: 0,
                    bytesCompleted: currentSize,
                    bytesTotal: sourceSize
                )
            }
        }
    }

    private static func archiveDiagnostic(_ result: PtyProcessResult) -> String {
        let message = result.outputString.trimmingCharacters(in: .whitespacesAndNewlines)
        return message.isEmpty ? "Process exited with code \(result.status)" : message
    }

    private func runSevenZip(items: [URL], destination: URL, password: String?, sourceSize: Int64) async throws {
        if let password, !password.isEmpty {
            try await runEncryptedSevenZip(
                items: items,
                destination: destination,
                password: password,
                sourceSize: sourceSize
            )
            return
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: CompressionTool.sevenZip.path)

        var arguments = ["a", "-t7z", "-bsp2"]
        arguments.append(destination.path)
        for item in items {
            arguments.append(item.path)
        }
        process.arguments = arguments

        let errorPipe = Pipe()
        process.standardError = errorPipe

        try await runProcess(process, errorPipe: errorPipe, partialFile: destination, progressMode: .parseStderr(referenceSize: sourceSize))
    }

    private func runEncryptedSevenZip(
        items: [URL],
        destination: URL,
        password: String,
        sourceSize: Int64
    ) async throws {
        let invocation = PtyProcessInvocation(
            executable: CompressionTool.sevenZip.path,
            arguments: ["a", "-t7z", "-bsp2", "-mhe=on", "-p", destination.path] + items.map(\.path),
            password: password,
            responses: [.password, .password],
            minimumResponses: 1,
            passwordEchoPolicy: .disableBeforeResponse
        )
        let parser = ArchivePercentageParser()
        let runnerTask = Task { [weak self] in
            try await PtyProcessRunner().run(invocation) { data in
                guard let percent = parser.consume(data) else { return }
                Task { @MainActor in
                    guard let self, let operation = self.currentOperation else { return }
                    let fraction = min(Double(percent) / 100, 1)
                    self.updateProgress(
                        operation: operation,
                        currentItem: destination,
                        completed: 0,
                        total: 0,
                        bytesCompleted: Int64(Double(sourceSize) * fraction),
                        bytesTotal: sourceSize
                    )
                }
            }
        }
        currentIOCancellable = AnyCancellableTask(runnerTask)
        defer { currentIOCancellable = nil }

        do {
            let result = try await runnerTask.value
            try checkCancelled()
            guard result.status == 0 else {
                throw FileOperationError.archiveProcessFailed(Self.archiveDiagnostic(result))
            }
        } catch is CancellationError {
            try? FileManager.default.removeItem(at: destination)
            throw FileOperationError.cancelled
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
    }

    private func runTar(items: [URL], destination: URL, flag: String, sourceSize: Int64) async throws {
        let layout = ArchiveSourceLayout(items: items)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: CompressionTool.tar.path)
        process.currentDirectoryURL = layout.workingDirectory

        var arguments = ["-c\(flag)f", destination.path, "--"]
        arguments.append(contentsOf: layout.relativePaths)
        process.arguments = arguments

        let errorPipe = Pipe()
        process.standardError = errorPipe

        let mode: ArchiveProgressMode = sourceSize > 0 ? .pollFileSize(sourceSize: sourceSize) : .none
        try await runProcess(process, errorPipe: errorPipe, partialFile: destination, progressMode: mode)
    }

    /// Progress mode for archive subprocess monitoring.
    enum ArchiveProgressMode {
        /// No intermediate progress (used when source size is unknown)
        case none
        /// Poll the output file size against a known source size (ZIP, TAR)
        case pollFileSize(sourceSize: Int64)
        /// Parse percentage from 7z's stderr output (`-bsp2` flag).
        /// `referenceSize` is used to convert percentage into byte values for display.
        case parseStderr(referenceSize: Int64)
    }

    private func runProcess(
        _ process: Process,
        errorPipe: Pipe,
        partialFile: URL,
        progressMode: ArchiveProgressMode = .none
    ) async throws {
        // For 7z stderr progress parsing, we need a separate pipe
        var stderrProgressPipe: Pipe?
        if case .parseStderr = progressMode {
            let pipe = Pipe()
            stderrProgressPipe = pipe
            process.standardError = pipe
        }

        try process.run()
        currentProcess = process
        defer { currentProcess = nil }
        let errorDrain: PipeDrain?
        if stderrProgressPipe == nil {
            errorDrain = PipeDrain.start(reading: errorPipe.fileHandleForReading)
        } else {
            errorDrain = nil
        }

        // Start progress monitoring task. In parseStderr mode it also accumulates
        // everything it drains: the pipe can only be read once, so this buffer is
        // the sole source for the tool's diagnostic text when the process fails.
        let progressTask = Task { [weak self] () -> Data? in
            switch progressMode {
            case .none:
                return nil
            case let .pollFileSize(sourceSize):
                while !Task.isCancelled {
                    guard (try? await Task.sleep(nanoseconds: 500_000_000)) != nil else { break } // 500ms
                    let attrs = try? FileManager.default.attributesOfItem(atPath: partialFile.path)
                    let currentSize = (attrs?[.size] as? Int64) ?? 0
                    await MainActor.run { [weak self] in
                        guard let self, let operation = self.currentOperation else { return }
                        self.updateProgress(
                            operation: operation,
                            currentItem: partialFile,
                            completed: 0,
                            total: 0,
                            bytesCompleted: currentSize,
                            bytesTotal: sourceSize
                        )
                    }
                }
                return nil
            case let .parseStderr(refSize):
                guard let pipe = stderrProgressPipe else { return nil }
                let handle = pipe.fileHandleForReading
                var collected = Data()
                // Read stderr chunks and parse percentage
                while !Task.isCancelled {
                    let data = handle.availableData
                    if data.isEmpty { break } // EOF
                    collected.append(data)
                    if let str = String(data: data, encoding: .utf8) {
                        // 7z progress format: " 45%" with backspace characters
                        // Find the last percentage match
                        let pattern = #"(\d+)%"#
                        if let regex = try? NSRegularExpression(pattern: pattern),
                           let match = regex.matches(in: str, range: NSRange(str.startIndex..., in: str)).last,
                           let range = Range(match.range(at: 1), in: str),
                           let percent = Int(str[range]) {
                            let fraction = min(Double(percent) / 100.0, 1.0)
                            let bytesCompleted = Int64(Double(refSize) * fraction)
                            await MainActor.run { [weak self] in
                                guard let self, let operation = self.currentOperation else { return }
                                self.updateProgress(
                                    operation: operation,
                                    currentItem: partialFile,
                                    completed: 0,
                                    total: 0,
                                    bytesCompleted: bytesCompleted,
                                    bytesTotal: refSize
                                )
                            }
                        }
                    }
                }
                return collected
            }
        }

        // Await process with cancellation support
        // Uses withTaskCancellationHandler to avoid hung continuation if process dies
        let once = OnceFlag()

        let terminationStatus: Int32 = await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                process.terminationHandler = { proc in
                    if once.tryFire() {
                        continuation.resume(returning: proc.terminationStatus)
                    }
                }

                // Guard: process may have already exited before handler was set
                if !process.isRunning {
                    if once.tryFire() {
                        continuation.resume(returning: process.terminationStatus)
                    }
                }
            }
        } onCancel: {
            process.terminate()
        }

        progressTask.cancel()
        let drainedErrorData = errorDrain?.wait()
        let parsedStderrData = await progressTask.value

        if isCancelled {
            try? FileManager.default.removeItem(at: partialFile)
            throw FileOperationError.cancelled
        }

        if terminationStatus != 0 {
            // For 7z with separate progress pipe, the progress task already drained
            // it; its accumulated buffer carries the tool's diagnostic text. Append
            // any tail left unread if that task exited on cancellation before EOF.
            let errorData: Data
            if let stderrPipe = stderrProgressPipe {
                errorData = (parsedStderrData ?? Data()) + stderrPipe.fileHandleForReading.readDataToEndOfFile()
            } else {
                errorData = drainedErrorData ?? Data()
            }
            let decoded = (String(data: errorData, encoding: .utf8) ?? String(data: errorData, encoding: .isoLatin1))?.trimmingCharacters(in: .whitespacesAndNewlines)
            let errorMessage = (decoded?.isEmpty == false) ? decoded! : "Process exited with code \(terminationStatus)"
            try? FileManager.default.removeItem(at: partialFile)
            throw FileOperationError.archiveProcessFailed(errorMessage)
        }
    }

    private func uniqueArchiveDestination(in directory: URL, baseName: String, format: ArchiveFormat) -> URL {
        let fileManager = FileManager.default
        let ext = format.fileExtension

        var attempt = 1
        while true {
            let name: String
            if attempt == 1 {
                name = "\(baseName).\(ext)"
            } else {
                name = "\(baseName) \(attempt).\(ext)"
            }
            let candidate = directory.appendingPathComponent(name)
            if !fileManager.fileExists(atPath: candidate.path), !isReserved(candidate) {
                return candidate
            }
            attempt += 1
        }
    }
}

final class ArchivePercentageParser: @unchecked Sendable {
    private let lock = NSLock()
    private var bufferedText = ""

    func consume(_ data: Data) -> Int? {
        lock.lock()
        defer { lock.unlock() }
        bufferedText += String(data: data, encoding: .utf8) ?? ""
        if bufferedText.count > 512 {
            bufferedText = String(bufferedText.suffix(512))
        }
        let pattern = #"(\d{1,3})%"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.matches(
                  in: bufferedText,
                  range: NSRange(bufferedText.startIndex..., in: bufferedText)
              ).last,
              let range = Range(match.range(at: 1), in: bufferedText) else {
            return nil
        }
        return Int(bufferedText[range])
    }
}
