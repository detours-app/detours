import AppKit
import Foundation
import RemoteOperationSupport

struct RemoteBatchFailure: LocalizedError {
    let snapshot: RemoteOperationStore.Snapshot
    var recoverySuggestion: String? { "Open Window > Remote Operations to check the recorded result and available recovery actions." }

    var failureReason: String? {
        let presentation = RemoteOperationPresentation(snapshot: snapshot, active: false, hostNames: snapshot.hostNames ?? [:])
        let failures = snapshot.items.filter {
            $0.result.intent.conflict != .skip && ($0.outcome != .committed || $0.result.receipt?.failure != nil)
        }.map { item in
            let locations = item.result.intent.sources.isEmpty
                ? item.result.intent.destination.map { [$0] } ?? [] : item.result.intent.sources
            let names = locations.map(RemoteOperationPresentation.path).joined(separator: ", ")
            return "\(names.isEmpty ? presentation.hostName(item) : names): \(presentation.status(item))"
        }
        return failures.isEmpty ? nil : failures.joined(separator: "\n\n")
    }

    var errorDescription: String? {
        RemoteOperationPresentation(snapshot: snapshot, active: false, hostNames: [:]).summary
    }
}

extension FileOperationQueue {
    func operationCoordinator() throws -> RemoteOperationCoordinator {
        if let acceptedCoordinator { return acceptedCoordinator }
        let coordinator = RemoteOperationCoordinator(store: try RemoteOperationStore(root: Self.operationRecordsRoot())) { hostID in
            try await self.resolveOperationEndpoint(hostID)
        }
        acceptedCoordinator = coordinator
        return coordinator
    }

    func performAcceptedRemoteTransfer(items: [Location], to destination: Location,
                                       isMove: Bool) async throws -> RemoteOperationStore.Snapshot {
        let task = Task { try await self.planAndPerformRemoteTransfer(items: items, to: destination, isMove: isMove) }
        currentIOCancellable = AnyCancellableTask(task)
        defer { currentIOCancellable = nil }
        return try await withTaskCancellationHandler { try await task.value } onCancel: { task.cancel() }
    }

    private func planAndPerformRemoteTransfer(items: [Location], to destination: Location,
                                              isMove: Bool) async throws -> RemoteOperationStore.Snapshot {
        if ([destination] + items).contains(where: { if case .local = $0 { return true }; return false }) {
            try await ensureLocalTransferService()
        }
        let hostID = Self.operationHostID(destination)
        let provider = try remoteProvider(for: hostID)
        let coordinator = try operationCoordinator()
        let operation = try await coordinator.create()
        try await beginRemoteResult(operation, coordinator: coordinator)
        defer { finishRemoteResult(operation) }
        var plan = RemoteTransferPlan(hostID: hostID, operation: operation, mergeDirectories: isWindowsDestination(destination))
        let directory = try await provider.operationPath(destination)
        let staging = FileManager.default.temporaryDirectory.appendingPathComponent("detours-transfer-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        do {
            for source in items {
                if case .remote(let sourceHost, _) = source, sourceHost == hostID {
                    try await planRemoteItem(source, directory: directory, isMove: isMove, plan: &plan)
                } else {
                    try await planCrossHostFile(source, directory: directory, isMove: isMove, stagingDirectory: staging, plan: &plan)
                }
            }
            try checkCancelled()
            let result = try await coordinator.performBatch(plan.items, operation: operation, selections: plan.selections)
            remoteOperationResults[operation] = result
            try FileManager.default.removeItem(at: staging)
            return result
        } catch {
            remoteOperationResults[operation] = try await coordinator.snapshot(operation)
            if FileManager.default.fileExists(atPath: staging.path) { try FileManager.default.removeItem(at: staging) }
            throw error
        }
    }

    func acceptedLocations(_ result: RemoteOperationStore.Snapshot, sources: Bool = false) async throws -> [Location] {
        var locations: [Location] = []
        for item in result.items {
            guard let receipt = item.result.receipt, [.committed, .partial].contains(item.outcome),
                  let destination = item.result.intent.destination,
                  receipt.effects.contains(where: { $0.location == destination }) else { continue }
            let location = sources ? item.result.intent.sources.first : destination
            guard let location else { continue }
            guard let owningItem = result.items.first(where: { $0.result.account == location.account }) else {
                throw OperationContractError.identityMismatch
            }
            let provider = try remoteProvider(for: owningItem.hostID)
            locations.append(try await provider.displayLocation(location.path))
        }
        return locations
    }

    func requireSuccessfulBatch(_ result: RemoteOperationStore.Snapshot) throws {
        guard !result.record.cancellationRequested,
              result.items.allSatisfy({ $0.outcome == .committed || $0.result.intent.conflict == .skip }) else {
            throw RemoteBatchFailure(snapshot: result)
        }
    }

    static func preflightFailure(_ result: OperationLookup<OperationObservation>) -> RemoteOperationStore.PreflightFailure? {
        switch result {
        case .found: return nil
        case .missing: return .sourceMissing
        case .denied: return .denied
        case .disconnected: return .disconnected
        case .unsupported: return .unsupported
        }
    }

    func availableTarget(source: OperationLocation.Path, directory: OperationLocation.Path, hostID: UUID,
                         coordinator: RemoteOperationCoordinator) async throws -> OperationLocation.Path {
        var index = 2
        while true {
            try checkCancelled()
            let path = try Self.targetPath(source: source, directory: directory, index: index)
            switch try await coordinator.lookup(path, hostID: hostID).result {
            case .missing: return path
            case .found: index += 1
            case .denied: throw FileProviderError.unsupportedOperation("The destination could not be inspected: access denied.")
            case .disconnected: throw FileProviderError.unsupportedOperation("The destination host disconnected.")
            case .unsupported: throw FileProviderError.unsupportedOperation("The destination cannot be inspected safely.")
            }
        }
    }

    static func targetPath(source: OperationLocation.Path, directory: OperationLocation.Path,
                           index: Int? = nil) throws -> OperationLocation.Path {
        switch (source, directory) {
        case (.unix(let source), .unix(let directory)):
            guard var name = source.split(separator: 47).last.map({ Data($0) }), !name.isEmpty else {
                throw OperationFilesystemError.invalidPath
            }
            if let index {
                let dot = name.lastIndex(of: 46)
                let split = dot.flatMap { $0 > name.startIndex && $0 < name.endIndex - 1 ? $0 : nil } ?? name.endIndex
                name = name.prefix(upTo: split) + Data(" \(index)".utf8) + name.suffix(from: split)
            }
            return .unix(directory + (directory.last == 47 ? Data() : Data([47])) + name)
        case (.windows(let source), .windows(let directory)):
            guard let name = source.split(separator: "\\").last else { throw OperationFilesystemError.invalidPath }
            let original = String(name)
            let stem = (original as NSString).deletingPathExtension
            let suffix = (original as NSString).pathExtension
            let numbered = index.map { suffix.isEmpty ? "\(original) \($0)" : "\(stem) \($0).\(suffix)" } ?? original
            return .windows(directory + (directory.hasSuffix("\\") ? "" : "\\") + numbered)
        case (.unix(let source), .windows):
            guard let bytes = source.split(separator: 47).last,
                  let name = String(data: Data(bytes), encoding: .utf8),
                  !name.contains(where: { "\\/:*?\"<>|".contains($0) }) else { throw OperationFilesystemError.invalidPath }
            return try targetPath(source: .windows(name), directory: directory, index: index)
        case (.windows(let source), .unix):
            guard let name = source.split(separator: "\\").last else { throw OperationFilesystemError.invalidPath }
            return try targetPath(source: .unix(Data(name.utf8)), directory: directory, index: index)
        }
    }
}
