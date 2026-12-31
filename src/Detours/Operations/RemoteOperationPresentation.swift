import Foundation
import RemoteOperationSupport

struct RemoteOperationPresentation {
    struct Selection {
        let intent: OperationIntent
        let items: [RemoteOperationStore.Item]

        var skipped: Bool { intent.conflict == .skip }
        var unknown: Bool { items.contains { $0.outcome == .unknown || $0.result.receipt?.sourceDisposition == .unknown } }
        var completed: Bool {
            !skipped && !unknown && !items.isEmpty && items.allSatisfy { $0.outcome == .committed }
        }
        var changed: Bool { items.contains { !($0.result.receipt?.effects.isEmpty ?? true) } }
        var retainedSource: Bool {
            intent.action == .move && !completed && !unknown && items.contains {
                $0.result.intent.action == .copy && $0.outcome == .committed
            }
        }
    }

    let snapshot: RemoteOperationStore.Snapshot
    let active: Bool
    let hostNames: [UUID: String]
    var reversedItems: Set<OperationItemID> = []
    var transfer: ServerTransferProgress?
    var id: UUID { snapshot.record.operation }

    var selections: [Selection] {
        let selected = snapshot.selections ?? []
        let children = Set(selected.flatMap(\.children))
        return selected.map { intent in
            Selection(intent: intent, items: snapshot.items.filter { intent.children.contains($0.identity.id) })
        } + snapshot.items.filter { !children.contains($0.identity.id) }.map {
            Selection(intent: $0.result.intent, items: [$0])
        }
    }

    var needsCheck: Bool {
        snapshot.items.contains {
            [.unknown, .running, .stopping].contains($0.outcome) ||
                $0.result.receipt?.recovery.contains(where: { $0.knownLocation == nil }) == true
        }
    }

    var canCancel: Bool { active && !snapshot.record.cancellationRequested }
    var canUndo: Bool { !active && snapshot.items.contains { !reversedItems.contains($0.identity.id) && RemoteOperationCoordinator.canUndo($0, in: snapshot) } }

    var summary: String {
        if snapshot.record.cancellationRequested && active { return "Cancelling. Checking what finished..." }
        if active, let transfer { return transfer.summary }
        if snapshot.cancelledUnchanged { return "Cancelled. No files changed." }
        let selected = selections
        let completed = selected.filter(\.completed).count
        let skipped = selected.filter(\.skipped).count
        if selected.count == 1, let selection = selected.first {
            let intent = selection.intent
            let name = Self.name(intent)
            if active { return "\(Self.progressVerb(intent.action)) \(name)…" }
            if selection.skipped { return "Skipped \(name)." }
            if selection.unknown || needsCheck {
                if intent.action == .move, selection.items.contains(where: { $0.result.intent.action == .copy && $0.outcome == .committed }) {
                    return "Copied \(name). Check whether the original is still there before moving it again."
                }
                return Self.uncertain(intent)
            }
            if selection.retainedSource {
                return "Copied \(name) but kept the original. Compare both copies before removing either one."
            }
            if let problem = selection.items.first(where: { !($0.result.receipt?.failure ?? "").isEmpty && $0.outcome == .committed }) {
                return status(problem)
            }
            if selection.completed { return "\(name) was \(Self.completedAction(intent.action))." }
            if let item = selection.items.first(where: { $0.outcome != .committed }) {
                return status(item, intent: intent)
            }
        }
        if active { return "\(completed) of \(selected.count) finished." }
        if needsCheck || selected.contains(where: \.unknown) {
            return "Detours couldn’t confirm every change. Check the files before trying again."
        }
        let failed = selected.count - completed - skipped
        if failed > 0 {
            let first = selected.first { !$0.completed && !$0.skipped }
            if let first, let item = first.items.first(where: { $0.outcome != .committed }) {
                return "\(failed) of \(selected.count) unfinished. " + status(item, intent: first.intent)
            }
        }
        if skipped > 0 { return "\(completed) finished, \(skipped) skipped." }
        return "Finished all \(completed) items."
    }

    static func name(_ intent: OperationIntent) -> String {
        guard let location = intent.sources.first ?? intent.destination else { return "this item" }
        let path = Self.displayPath(location)
        let separator: Character = if case .windows = location.path { "\\" } else { "/" }
        guard let name = path.split(separator: separator).last else { return "this item" }
        return "“\(name)”"
    }

    static func verb(_ action: OperationIntent.Action) -> String {
        switch action {
        case .copy: "copy"
        case .move, .trash: "move"
        case .rename: "rename"
        case .restore: "restore"
        case .createFolder: "create"
        case .archiveCreate: "archive"
        case .archiveExtract: "extract"
        case .editorUpload: "save"
        case .permanentDelete: "delete"
        case .undo: "undo the change to"
        }
    }

    static func progressVerb(_ action: OperationIntent.Action) -> String {
        switch action {
        case .copy: "Copying"
        case .move: "Moving"
        case .rename: "Renaming"
        case .trash: "Moving to Trash"
        case .restore: "Restoring"
        case .createFolder: "Creating"
        case .archiveCreate: "Archiving"
        case .archiveExtract: "Extracting"
        case .editorUpload: "Saving"
        case .permanentDelete: "Deleting"
        case .undo: "Restoring"
        }
    }

    static func uncertain(_ intent: OperationIntent) -> String {
        "Couldn’t confirm whether \(name(intent)) was \(completedAction(intent.action)). Check the files before trying again."
    }

    func hostName(_ item: RemoteOperationStore.Item) -> String {
        hostNames[item.hostID] ?? snapshot.hostNames?[item.hostID] ?? "Server"
    }

    func status(_ item: RemoteOperationStore.Item, intent selection: OperationIntent? = nil) -> String {
        let intent = selection ?? item.result.intent
        let name = Self.name(intent)
        let failure = item.result.receipt?.failure ?? ""
        if !failure.isEmpty { FileProblem.log(failure) }
        if intent.conflict == .skip { return "Skipped \(name)." }
        if item.outcome == .unknown || item.result.receipt?.sourceDisposition == .unknown { return Self.uncertain(intent) }
        if let issue = item.preflightFailure {
            switch issue {
            case .sourceMissing: return "Couldn’t find \(name). Refresh the folder and try again."
            case .denied: return "You don’t have permission to \(Self.verb(intent.action)) \(name). Ask the owner for access."
            case .disconnected: return "The server disconnected before changing \(name). Reconnect and try again."
            case .unsupported: return "The server can’t change \(name) safely. Check the file on the server."
            case .linkLoop: return "Skipped \(name) because it points back to a folder being copied. Leave the link out of the copy."
            case .linkTargetMissing: return "Skipped \(name) because its destination is missing. Check the link."
            case .recoveryChanged: return "Either \(name) changed or its original name is in use. Check both locations before restoring it."
            }
        }
        switch item.outcome {
        case .notStarted: return "Detours didn’t start \(Self.progressVerb(intent.action).lowercased()) \(name). Check the folder before trying again."
        case .running: return "\(Self.progressVerb(intent.action)) \(name)…"
        case .stopping: return "Cancelling. Checking what finished..."
        case .committed:
            if !failure.isEmpty {
                return "\(name) was \(Self.completedAction(intent.action)), but something went wrong afterwards. Check the files before trying again."
            }
            if item.result.receipt?.sourceDisposition == .present {
                return "Copied \(name) but kept the original. Compare both copies before removing either one."
            }
            return "\(name) was \(Self.completedAction(intent.action))."
        case .failedUnchanged:
            let reason = Self.reason(failure)
            let task = intent.action == .trash ? "move \(name) to the Trash" : "\(Self.verb(intent.action)) \(name)"
            if failure == "The volume's Trash folder is not writable." {
                return "Couldn’t \(task) because this drive’s Trash doesn’t accept files. The original is still in place."
            }
            if let split = reason.firstIndex(of: "."), reason[split...].contains(" "), !failure.hasPrefix("WIN|") {
                let cause = reason[..<split]
                return "Couldn’t \(task) because \(cause.prefix(1).lowercased())\(cause.dropFirst())\(reason[split...])"
            }
            return "Couldn’t \(task). \(reason)"
        case .partial: return "Detours changed only part of \(name). Check the files before trying again."
        case .unknown: return Self.uncertain(intent)
        }
    }

    static func reason(_ failure: String) -> String {
        if failure.hasPrefix("WIN|") { return WindowsFailure.message(failure) }
        switch failure {
        case "incompleteTransfer": return "The transfer stopped early. Check the connection and try again."
        case "unsupported": return "The server can’t make this change safely. Check the file on the server."
        case "cancelled": return "Cancelled. No files changed."
        case "identityChanged", "unexpectedContents": return "The file changed. Refresh the folder and try again."
        case "invalidPath": return "Check the folder and file name."
        case "incompatibleSchema": return "Update Detours and reconnect."
        case "The volume's Trash folder is not writable.": return "This drive’s Trash doesn’t accept files. The original is still in place."
        case "system(\(ENOSPC))": return "The disk is full. Free up space and try again."
        case "system(\(EPERM))", "system(\(EACCES))": return "Access was denied. Ask the owner for permission."
        case "system(\(ENOENT))": return "The file or folder is missing. Refresh the folder."
        case "system(\(EEXIST))": return "The name is already in use. Choose another name."
        case "system(\(EROFS))": return "The drive is read-only. Choose another drive."
        default: return "Check the files before trying again."
        }
    }

    static func displayPath(_ location: OperationLocation) -> String {
        if case .unix(let bytes) = location.path, String(data: bytes, encoding: .utf8) == nil {
            logUnreadableName(bytes)
            return "Name unavailable"
        }
        return path(location)
    }

    private static func logUnreadableName(_ bytes: Data) {
        FileProblem.log("Unreadable name: \(bytes.base64EncodedString())")
    }

    static func path(_ location: OperationLocation) -> String {
        switch location.path {
        case .windows(let path): return path
        case .unix(let bytes):
            return String(data: bytes, encoding: .utf8) ?? bytes.map { String(format: "\\x%02x", $0) }.joined()
        }
    }

    static func completedAction(_ action: OperationIntent.Action) -> String {
        switch action {
        case .copy: return "copied"
        case .move: return "moved"
        case .rename: return "renamed"
        case .trash: return "moved to Trash"
        case .restore: return "restored"
        case .createFolder: return "created"
        case .archiveCreate: return "archived"
        case .archiveExtract: return "extracted"
        case .editorUpload: return "saved"
        case .permanentDelete: return "deleted"
        case .undo: return "undone"
        }
    }
}
