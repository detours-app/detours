import AppKit
import Observation
import RemoteOperationSupport
import SwiftUI

@MainActor @Observable
final class RemoteResultModel {
    var presentation: RemoteOperationPresentation
    var busy = false
    var error: String?

    init(_ presentation: RemoteOperationPresentation) { self.presentation = presentation }

    func update(_ next: RemoteOperationPresentation) {
        guard next.id == presentation.id, next.snapshot.revision >= presentation.snapshot.revision else { return }
        presentation = next
    }

    func perform(_ action: @escaping @MainActor () async throws -> Void) {
        guard !busy else { return }
        busy = true
        error = nil
        Task { @MainActor in
            defer { busy = false }
            do { try await action() } catch {
                if let filesystem = error as? OperationFilesystemError,
                   filesystem == .identityChanged || filesystem == .unexpectedContents {
                    self.error = "The file changed or its original name is in use. Check both locations before restoring it."
                } else { self.error = RemoteOperationError.reason(for: error) }
            }
        }
    }
}

struct RemoteOperationDetailView: View {
    @Bindable var model: RemoteResultModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Change Details")
                .font(Font(ThemeManager.shared.currentTheme.uiFont(size: 14, weight: .semibold)))
            Text(model.presentation.summary).accessibilityIdentifier("remoteOperationSummary")
            if model.presentation.canCancel, let transfer = model.presentation.transfer {
                ProgressView(value: transfer.fraction)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(model.presentation.selections, id: \.intent.id) { selection in
                        if selection.retainedSource, let source = selection.intent.sources.first,
                           let destination = selection.intent.destination {
                            Text("Copied to \(RemoteOperationPresentation.displayPath(destination)). The original is still at \(RemoteOperationPresentation.displayPath(source)).")
                        }
                    }
                    ForEach(model.presentation.snapshot.items, id: \.identity.id) { item in
                        itemDetails(item)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
            }
            if let error = model.error { Text(error).foregroundStyle(Color(ThemeManager.shared.currentTheme.textSecondary)) }
            HStack {
                if model.presentation.needsCheck {
                    Button("Check Result") {
                        model.perform { try await FileOperationQueue.shared.checkRemoteResult(model.presentation.id) }
                    }.accessibilityIdentifier("checkRemoteResult")
                }
                if model.presentation.canUndo {
                    Button("Undo Completed Changes") {
                        model.perform {
                            try await FileOperationQueue.shared.undoAcceptedOperation(model.presentation.snapshot)
                        }
                    }.accessibilityIdentifier("undoRemoteResult")
                }
                Spacer()
                if model.presentation.active {
                    Button(model.presentation.canCancel ? "Cancel Change" : "Cancelling...") {
                        model.perform { try await FileOperationQueue.shared.cancelRemoteResult(model.presentation.id) }
                    }
                    .disabled(!model.presentation.canCancel)
                    .accessibilityIdentifier("cancelRemoteResult")
                }
            }
            .controlSize(.small)
            .disabled(model.busy)
        }
        .font(Font(ThemeManager.shared.currentTheme.uiFont(size: 11)))
        .padding(16)
        .frame(width: 480, height: 400)
    }

    @ViewBuilder
    private func itemDetails(_ item: RemoteOperationStore.Item) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(model.presentation.hostName(item)).fontWeight(.semibold).accessibilityIdentifier("remoteOperationHost")
            ForEach(item.result.intent.sources, id: \.self) { source in
                Text("From: \(RemoteOperationPresentation.displayPath(source))")
            }
            if let destination = item.result.intent.destination {
                Text("To: \(RemoteOperationPresentation.displayPath(destination))")
            }
            Text(model.presentation.status(item))
            ForEach(item.result.receipt?.effects ?? [], id: \.location) { effect in
                Text("Saved in: \(RemoteOperationPresentation.displayPath(effect.location))")
            }
            ForEach(Array((item.result.receipt?.recovery ?? []).enumerated()), id: \.offset) { _, retained in
                if let location = retained.knownLocation {
                    Text("\(retained.purpose == .scratch ? "Temporary files" : "Files kept for recovery"): \(RemoteOperationPresentation.displayPath(location))")
                } else {
                    Text("Check where the original is before restoring it.")
                    ForEach(retained.possibleLocations, id: \.self) { location in
                        Text("Check here: \(RemoteOperationPresentation.displayPath(location))")
                    }
                }
            }
            if RemoteOperationCoordinator.canRestoreOriginal(item), !model.presentation.active {
                Button("Restore Original") {
                    model.perform { try await FileOperationQueue.shared.restoreAcceptedOriginal(item) }
                }
                .controlSize(.small)
                .disabled(model.busy)
                .accessibilityIdentifier("restoreRemoteOriginal")
            }
        }
    }
}
