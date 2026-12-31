import RemoteOperationSupport
import XCTest
@testable import Detours

/// A remote file-operation failure must read as "what failed, which item/host, why, next step",
/// never the generic "Operation Failed" box.
@MainActor
final class RemoteErrorMessagingTests: XCTestCase {
    func testRemoteOperationErrorNamesActionItemAndHost() {
        let underlying = PowerShellChannelError.timeout("Timed out waiting for Windows PowerShell response.")
        let error = RemoteOperationError.operation(
            action: .copy, item: "Report.pdf", host: "win-carriercall", underlying: underlying
        )
        XCTAssertEqual(error.errorDescription, "Couldn’t confirm whether “Report.pdf” was copied on “win-carriercall” because the server stopped responding. Check the files before trying again.")
        XCTAssertEqual(MainSplitViewController.failureStatus(verb: "Copying", error: error), error.errorDescription)
        XCTAssertTrue(FileOperationQueue.errorPresentation(for: error).body.isEmpty)
    }

    func testRemoteUndoErrorNamesHost() {
        let error = RemoteOperationError.undo(host: "win-carriercall", underlying: PowerShellChannelError.unexpectedEOF)
        XCTAssertEqual(error.errorDescription, "Couldn’t confirm whether the last change on “win-carriercall” was undone because the connection closed. Check the files before trying again.")
    }

    func testWindowsConnectionErrorsKeepTheirReason() {
        for (detail, reason) in [("Connection refused", "refused"), ("Connection timed out", "did not respond"),
                                 ("Could not resolve hostname", "could not be found")] {
            let error = PowerShellChannelError.processFailed("ssh: \(detail) private.example")
            XCTAssertTrue(error.localizedDescription.contains(reason), error.localizedDescription)
            XCTAssertTrue(RemoteHostSession.reason(for: error).displayMessage.contains(reason))
            XCTAssertFalse(error.localizedDescription.contains("private.example"))
            XCTAssertNil(error.failureReason)
            XCTAssertNil(error.recoverySuggestion)
        }
    }

    func testPowerShellErrorsGiveTheReasonWithoutProgramOutput() {
        for (code, reason) in [(32, "open in another program"), (5, "permissions"), (3, "not be found"),
                               (183, "already exists"), (112, "disk is full"), (123, "different name"), (0, "request")] {
            let detail = "WIN|\(code)|open.txt|Exception calling Prove"
            let error = PowerShellChannelError.remoteError(detail)
            XCTAssertTrue(error.localizedDescription.contains(reason), error.localizedDescription)
            XCTAssertEqual(error.localizedDescription, RemoteOperationPresentation.reason(detail))
            XCTAssertNil(error.failureReason)
            XCTAssertNil(error.recoverySuggestion)
            XCTAssertTrue(FileOperationQueue.errorPresentation(for: error).body.isEmpty)
            XCTAssertFalse(error.localizedDescription.contains("Exception"))
        }
    }

    func testWindowsArchiveErrorsNameDamagedFilesAndServerTools() {
        for (name, reason) in [("broken.zip", "End of Central Directory record could not be found."),
                               ("fake.tar.gz", "Archive process failed (1): tar.exe ...")] {
            let error = PowerShellChannelError.remoteError("WIN|0|\(name)|Exception calling .ctor \(reason)")
            XCTAssertEqual(error.localizedDescription, "“\(name)” is damaged or is not an archive.")
        }
        for (format, reason) in [("7Z", "Required archive tool is not available on the Windows server: 7z.exe"),
                                 ("RAR", "RAR requires a compatible free 7-Zip installation.")] {
            let message = WindowsFailure.message("WIN|0|file|\(reason)")
            XCTAssertTrue(message.contains("This server cannot open \(format) archives."))
            XCTAssertTrue(message.contains("install 7-Zip on the server"))
        }
        for reason in ["ENCRYPTED_ZIP", "Password-protected archives are not supported on Windows remote machines."] {
            XCTAssertEqual(WindowsFailure.message("WIN|0|file|\(reason)"), WindowsFailure.protectedArchiveMessage)
        }
    }

    func testFileProviderErrorIsDescriptiveAndActionable() {
        let error = FileProviderError.unsupportedRemote(.remote(hostID: UUID(), path: "/C:"))
        XCTAssertEqual(error.errorDescription, "This action isn't available on this server.")
        XCTAssertNotNil(error.recoverySuggestion)
    }

    func testPresentationNeverSaysOperationFailedForRemoteFailure() {
        let underlying = PowerShellChannelError.processFailed("ssh: connect to host port 22: Operation timed out")
        let wrapped = FileOperationError.unknown(
            RemoteOperationError.operation(action: .move, item: "data.bin", host: "win-carriercall", underlying: underlying)
        )
        let presentation = FileOperationQueue.errorPresentation(for: wrapped)
        XCTAssertEqual(presentation.title, "Couldn’t confirm whether “data.bin” was moved on “win-carriercall” because the server didn’t answer in time. Check the files before trying again.")
        XCTAssertTrue(presentation.body.isEmpty)
    }

    func testPresentationDescribesPermissionDeniedWithNextStep() {
        let presentation = FileOperationQueue.errorPresentation(
            for: FileOperationError.permissionDenied(URL(fileURLWithPath: "/tmp/x.txt"))
        )
        XCTAssertEqual(presentation.title, "You don’t have permission to change “x.txt”. Ask the owner for access.")
        XCTAssertTrue(presentation.body.isEmpty)
    }

    func testPresentationFallbackIsActionableNotOperationFailed() {
        struct Bare: Error {}
        let presentation = FileOperationQueue.errorPresentation(for: Bare())
        XCTAssertFalse(presentation.title.contains("Operation Failed"))
        XCTAssertEqual(presentation.title, "Couldn’t confirm the change. Check the files before trying again.")
        XCTAssertTrue(presentation.body.isEmpty)
    }

    func testUntrustedMessagesStayOutOfAlertsAndStatus() {
        let raw = "Error Domain=Test Code=4 ssh: private-name"
        let failures: [Error] = [
            RemoteFileProviderError.invalidResponse(raw), FileProviderError.unsupportedOperation(raw),
            RemoteTransferError.processFailed(raw), NSError(domain: raw, code: 4, userInfo: [NSLocalizedDescriptionKey: raw])
        ]
        for failure in failures {
            let alert = FileOperationQueue.errorPresentation(for: failure)
            XCTAssertFalse(alert.title.contains("private-name"))
            XCTAssertTrue(alert.body.isEmpty)
            XCTAssertEqual(MainSplitViewController.failureStatus(verb: "Copying", error: failure), alert.title)
        }
    }

    func testAcceptedFailureNamesFileAndRecordedReasonInAlert() throws {
        let snapshot = try failedTrash(failure: "The volume's Trash folder is not writable.")
        let saved = try JSONDecoder().decode(RemoteOperationStore.Snapshot.self, from: JSONEncoder().encode(snapshot))
        let result = FileOperationQueue.errorPresentation(for: FileOperationError.unknown(RemoteBatchFailure(snapshot: saved)))
        XCTAssertEqual(result.title, "Couldn’t move “Report.pdf” to the Trash because this drive’s Trash doesn’t accept files. The original is still in place.")
        XCTAssertTrue(result.body.isEmpty)
        let failure = RemoteBatchFailure(snapshot: snapshot)
        XCTAssertEqual(result.title, failure.presentation.summary)
        XCTAssertEqual(result.title, failure.presentation.status(snapshot.items[0]))
    }

    func testAcceptedPreflightFailureExplainsNamedItemWithoutReceipt() throws {
        var snapshot = try failedTrash(failure: nil, outcome: .notStarted)
        snapshot.items[0].preflightFailure = .denied
        let result = FileOperationQueue.errorPresentation(for: RemoteBatchFailure(snapshot: snapshot))
        XCTAssertEqual(result.title, "You don’t have permission to move “Report.pdf”. Ask the owner for access.")
    }

    private func failedTrash(failure: String?, outcome: OperationOutcome = .failedUnchanged) throws -> RemoteOperationStore.Snapshot {
        let account = OperationAccount(hostIdentity: "verified-host", accountIdentity: "user")
        let operation = UUID()
        let source = OperationLocation(account: account, path: .unix(Data("/clients/Report.pdf".utf8)))
        let intent = OperationIntent(id: .init(operation: operation, item: UUID()), action: .trash,
                                     sources: [source], destination: nil, sourceObservations: [], conflict: .createNew)
        let epoch = UUID()
        var reducer = OperationOutcomeReducer(intent: intent, account: account, epoch: epoch, intentDigest: "digest")
        if outcome != .notStarted {
            try reducer.markSubmitted()
            try reducer.receive(.init(id: intent.id, account: account, epoch: epoch, intentDigest: "digest", revision: 1,
                                      phase: .terminal, outcome: outcome, failure: failure))
        }
        var snapshot = RemoteOperationStore.Snapshot(operation: operation)
        try snapshot.record.accept(intent)
        snapshot.items = [.init(hostID: UUID(), result: reducer)]
        return snapshot
    }
}
