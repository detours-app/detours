import XCTest
@testable import Detours

extension FileOperationQueueTests {
    func testUndoWithoutTrashPreservesResultsAndLeavesEarlierRenameAvailable() async throws {
        let queue = FileOperationQueue.shared
        queue.missingTrashVolumeForTesting = "Team"
        defer { queue.missingTrashVolumeForTesting = nil }
        for change in ["copy", "duplicate", "new folder", "new file", "extraction", "archive"] {
            let temp = try createTempDirectory()
            defer { cleanupTempDirectory(temp) }
            let folder = try createTestFolder(in: temp, name: "target")
            let source = try createTestFile(in: temp, name: "list.csv", content: "keep")
            let other = try createTestFile(in: temp, name: "first")
            let manager = OperationUndoManager()
            manager.groupsByEvent = false
            manager.beginUndoGrouping()
            _ = try await queue.rename(item: .local(other), to: "second", undoManager: manager)
            manager.endUndoGrouping()
            manager.beginUndoGrouping()
            let created: URL
            switch change {
            case "copy": created = try await queue.copy(items: [source], to: folder, undoManager: manager)[0]
            case "duplicate": created = try await queue.duplicate(items: [source], undoManager: manager)[0]
            case "new folder": created = try await queue.createFolder(in: folder, name: "notes", undoManager: manager)
            case "new file": created = try await queue.createFile(in: folder, name: "notes.txt", undoManager: manager)
            case "extraction":
                created = try createTestFile(in: folder, name: "list.csv", content: "keep")
                let ledger = ExtractionReplacementLedger()
                ledger.createdItems = [created]
                queue.registerExtractionUndo(ledger: ledger, archive: folder.appendingPathComponent("list.zip"), undoManager: manager)
            default:
                created = try await queue.archive(items: [.local(source)], format: .zip, archiveName: "list",
                                                  password: nil, undoManager: manager).url
            }
            manager.endUndoGrouping()
            manager.undo()
            let execution = try XCTUnwrap(manager.lastExecution)
            do {
                try await execution.value
                XCTFail("Undo succeeded without Trash")
            } catch {
                let expected = "Can’t undo this \(change) because “Team” has no Trash. Delete “\(created.lastPathComponent)” yourself if you don’t need it."
                XCTAssertEqual(FileOperationQueue.errorPresentation(for: error).title, expected)
            }
            XCTAssertTrue(FileManager.default.fileExists(atPath: created.path))
            XCTAssertFalse(manager.canRedo)
            XCTAssertTrue(manager.canUndo)
            manager.undo()
            XCTAssertTrue(FileManager.default.fileExists(atPath: other.path))
            XCTAssertTrue(FileManager.default.fileExists(atPath: created.path))
            XCTAssertEqual(try String(contentsOf: source, encoding: .utf8), "keep")
        }
    }

    func testConflictStopKeepsCompletedTransfers() async throws {
        let queue = FileOperationQueue.shared
        let alert = queue.conflictAlert(destination: URL(fileURLWithPath: "taken"))
        XCTAssertEqual(alert.buttons.map(\.title), ["Keep Both", "Replace", "Skip", "Stop"])
        XCTAssertEqual(alert.buttons.last?.keyEquivalent, "\u{1b}")
        queue.conflictChoiceOverrideForTesting = .stop
        defer { queue.conflictChoiceOverrideForTesting = nil }
        for mode in ["fastCopy", "fastMove", "copy", "move"] {
            let temp = try createTempDirectory()
            defer { cleanupTempDirectory(temp) }
            let output = try createTestFolder(in: temp, name: "output")
            let items = try ["first", "taken", "last"].map { try createTestFile(in: temp, name: $0) }
            let taken = try createTestFile(in: output, name: "taken", content: "existing")
            let manager = OperationUndoManager()
            do {
                switch mode {
                case "fastCopy": _ = try await queue.performFastCopy(items: items, to: output, undoManager: manager)
                case "fastMove": _ = try await queue.performFastMove(items: items, to: output, undoManager: manager)
                case "copy": _ = try await queue.performCopy(items: items, to: output, undoManager: manager)
                default: _ = try await queue.performMove(items: items, to: output, undoManager: manager)
                }
                XCTFail("Stop reported success")
            } catch FileOperationError.cancelled {}
            XCTAssertTrue(manager.canUndo, mode)
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: output.path).sorted(), ["first", "taken"], mode)
            XCTAssertEqual(try Data(contentsOf: taken), Data("existing".utf8), mode)
            XCTAssertTrue(FileManager.default.fileExists(atPath: items[2].path), mode)
        }
    }

    func testCaseOnlyRenameUndoRedo() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let source = try createTestFile(in: temp, name: "Notes.md")
        let manager = OperationUndoManager()
        manager.groupsByEvent = false
        manager.beginUndoGrouping()
        _ = try await FileOperationQueue.shared.rename(item: .local(source), to: "notes.md", undoManager: manager)
        manager.endUndoGrouping()
        func names() throws -> [String] { try FileManager.default.contentsOfDirectory(atPath: temp.path) }
        XCTAssertEqual(try names(), ["notes.md"])
        manager.undo()
        XCTAssertEqual(try names(), ["Notes.md"])
        manager.redo()
        XCTAssertEqual(try names(), ["notes.md"])
        manager.undo()
        XCTAssertEqual(try names(), ["Notes.md"])
    }

    func testRepeatedLocalRedoAndOccupiedRename() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let prefix = "detours-redo-\(UUID().uuidString)"
        defer { cleanUpOwnedTrashEntries(prefix: prefix) }
        let queue = FileOperationQueue.shared
        let source = try createTestFile(in: temp, name: prefix, content: "source")
        let dest = try createTestFolder(in: temp, name: "output")
        let manager = OperationUndoManager()
        manager.groupsByEvent = false
        manager.beginUndoGrouping()
        let copies = try await queue.performCopy(items: [source], to: dest, undoManager: manager)
        manager.endUndoGrouping()
        let copy = try XCTUnwrap(copies.first)
        try Data("edited".utf8).write(to: copy)
        for _ in 0..<2 {
            manager.undo()
            XCTAssertFalse(FileManager.default.fileExists(atPath: copy.path))
            XCTAssertTrue(manager.canRedo)
            manager.redo()
            XCTAssertEqual(try Data(contentsOf: copy), Data("edited".utf8))
        }
        manager.beginUndoGrouping()
        let renamed = try await queue.rename(item: .local(copy), to: "renamed", undoManager: manager)
        manager.endUndoGrouping()
        manager.undo()
        manager.redo()
        XCTAssertTrue(FileManager.default.fileExists(atPath: renamed.path))
        manager.undo()
        let other = try createTestFile(in: dest, name: "renamed", content: "other")
        manager.redo()
        do {
            try await XCTUnwrap(manager.lastExecution).value
            XCTFail("Redo replaced an occupied name")
        } catch FileOperationError.destinationExists {}
        XCTAssertEqual(try Data(contentsOf: other), Data("other".utf8))
        XCTAssertEqual(try Data(contentsOf: copy), Data("edited".utf8))
    }

    func testConflictRestoreRedoKeepsCompetingFileFastLane() async throws {
        try await assertConflictRestoreRedoKeepsCompetingFile(heavy: false)
    }

    func testConflictRestoreRedoKeepsCompetingFileQueued() async throws {
        try await assertConflictRestoreRedoKeepsCompetingFile(heavy: true)
    }

    private func assertConflictRestoreRedoKeepsCompetingFile(heavy: Bool) async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let prefix = "detours-undo-\(UUID().uuidString)"
        defer { cleanUpOwnedTrashEntries(prefix: prefix) }
        let file = try createTestFile(in: temp, name: "\(prefix).txt", content: "deleted item")
        let manager = OperationUndoManager()
        manager.groupsByEvent = false
        manager.beginUndoGrouping()
        if heavy {
            try await FileOperationQueue.shared.performDelete(items: [file], undoManager: manager)
        } else {
            try await FileOperationQueue.shared.performFastDelete(items: [file], undoManager: manager)
        }
        manager.endUndoGrouping()
        try Data("competing item".utf8).write(to: file)

        manager.undo()
        try await XCTUnwrap(manager.lastExecution).value
        let restored = temp.appendingPathComponent("\(prefix) 2.txt")
        XCTAssertEqual(try String(contentsOf: restored, encoding: .utf8), "deleted item")
        XCTAssertTrue(manager.canRedo)
        manager.redo()
        try await XCTUnwrap(manager.lastExecution).value

        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "competing item")
        XCTAssertFalse(FileManager.default.fileExists(atPath: restored.path))
        manager.undo()
        XCTAssertEqual(try String(contentsOf: restored, encoding: .utf8), "deleted item")
    }

    func testRestoreRelativeLinkFromTrashPreservesItsTargetText() throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let prefix = "detours-link-\(UUID().uuidString)"
        defer { cleanUpOwnedTrashEntries(prefix: prefix) }
        let target = try createTestFile(in: temp, name: "target.txt", content: "target stays")
        let link = temp.appendingPathComponent(prefix)
        try FileManager.default.createSymbolicLink(atPath: link.path, withDestinationPath: "target.txt")
        var trashed: NSURL?
        try FileManager.default.trashItem(at: link, resultingItemURL: &trashed)
        let trashURL = try XCTUnwrap(trashed as URL?)

        XCTAssertNoThrow(try FileOperationQueue.shared.restoreFromTrashSync(items: [(link, trashURL)]))

        XCTAssertEqual(try FileManager.default.destinationOfSymbolicLink(atPath: link.path), "target.txt")
        XCTAssertEqual(try String(contentsOf: target, encoding: .utf8), "target stays")
    }

    func testTrashRestoreKeepsDanglingDestinationLinksAndFindsUnusedName() throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let file = try createTestFile(in: temp, name: "restored.txt", content: "deleted item")
        var trashed: NSURL?
        try FileManager.default.trashItem(at: file, resultingItemURL: &trashed)
        let trashURL = try XCTUnwrap(trashed as URL?)
        defer {
            if FileManager.default.fileExists(atPath: trashURL.path) {
                XCTAssertNoThrow(try FileManager.default.removeItem(at: trashURL))
            }
        }
        let numbered = temp.appendingPathComponent("restored 2.txt")
        try FileManager.default.createSymbolicLink(atPath: file.path, withDestinationPath: "missing-original")
        try FileManager.default.createSymbolicLink(atPath: numbered.path, withDestinationPath: "missing-numbered")

        let restored = try FileOperationQueue.shared.restoreFromTrashSync(items: [(file, trashURL)])

        XCTAssertEqual(restored, [temp.appendingPathComponent("restored 3.txt")])
        XCTAssertEqual(try FileManager.default.destinationOfSymbolicLink(atPath: file.path), "missing-original")
        XCTAssertEqual(try FileManager.default.destinationOfSymbolicLink(atPath: numbered.path), "missing-numbered")
        XCTAssertEqual(try String(contentsOf: restored[0], encoding: .utf8), "deleted item")
    }

    func testPartialTrashRestoreReportsActualRestoredDestination() throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let file = try createTestFile(in: temp, name: "restored.txt", content: "deleted item")
        var trashed: NSURL?
        try FileManager.default.trashItem(at: file, resultingItemURL: &trashed)
        let trashURL = try XCTUnwrap(trashed as URL?)
        defer {
            if FileManager.default.fileExists(atPath: trashURL.path) {
                XCTAssertNoThrow(try FileManager.default.removeItem(at: trashURL))
            }
        }
        try Data("competing item".utf8).write(to: file)
        let missing = temp.appendingPathComponent("missing")

        XCTAssertThrowsError(try FileOperationQueue.shared.restoreFromTrashSync(items: [(file, trashURL), (missing, missing)])) { error in
            guard case FileOperationError.partialFailure(let restored, _) = error else {
                return XCTFail("Expected a partial restoration result, got \(error)")
            }
            XCTAssertEqual(restored, [temp.appendingPathComponent("restored 2.txt")])
        }
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "competing item")
    }

    private func cleanUpOwnedTrashEntries(prefix: String) {
        let trash = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
        do {
            let entries = try FileManager.default.contentsOfDirectory(at: trash, includingPropertiesForKeys: nil)
            for entry in entries where entry.lastPathComponent.hasPrefix(prefix) {
                try FileManager.default.removeItem(at: entry)
            }
        } catch {
            XCTFail("Could not clean up this test's Trash entries: \(error)")
        }
    }

    func testDeleteUndo() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let file = try createTestFile(in: temp, name: "a.txt")
        let undoManager = OperationUndoManager()

        try await FileOperationQueue.shared.delete(items: [file], undoManager: undoManager)

        // File should be gone (in trash)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        XCTAssertTrue(undoManager.canUndo)

        // Undo the delete
        undoManager.undo()

        // Undo handlers complete their filesystem mutation synchronously.
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
    }

    func testDeleteUndoMultiple() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let file1 = try createTestFile(in: temp, name: "a.txt")
        let file2 = try createTestFile(in: temp, name: "b.txt")
        let file3 = try createTestFile(in: temp, name: "c.txt")
        let undoManager = OperationUndoManager()

        try await FileOperationQueue.shared.delete(items: [file1, file2, file3], undoManager: undoManager)

        // Files should be gone
        XCTAssertFalse(FileManager.default.fileExists(atPath: file1.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: file2.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: file3.path))

        // Undo
        undoManager.undo()

        // The complete selection is restored before undo() returns.
        XCTAssertTrue(FileManager.default.fileExists(atPath: file1.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: file2.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: file3.path))
    }

    func testCopyUndo() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let file = try createTestFile(in: temp, name: "a.txt")
        let dest = try createTestFolder(in: temp, name: "Dest")
        let undoManager = OperationUndoManager()

        let copied = try await FileOperationQueue.shared.copy(items: [file], to: dest, undoManager: undoManager)

        // Both original and copy should exist
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: copied[0].path))

        // Undo
        undoManager.undo()

        // The copied item is trashed before undo() returns.
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: copied[0].path))
        XCTAssertTrue(undoManager.canRedo)
        undoManager.redo()
        XCTAssertTrue(FileManager.default.fileExists(atPath: copied[0].path))
        XCTAssertTrue(undoManager.canUndo)
    }

    func testMoveUndo() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let file = try createTestFile(in: temp, name: "a.txt")
        let dest = try createTestFolder(in: temp, name: "Dest")
        let undoManager = OperationUndoManager()

        let moved = try await FileOperationQueue.shared.move(items: [file], to: dest, undoManager: undoManager)

        // File should be at destination, not at source
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: moved[0].path))

        // Undo
        undoManager.undo()

        // The move is reversed before undo() returns.
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: moved[0].path))
        XCTAssertTrue(undoManager.canRedo)
        undoManager.redo()
        XCTAssertTrue(FileManager.default.fileExists(atPath: moved[0].path))
        XCTAssertTrue(undoManager.canUndo)
    }

    func testFastCopyReplaceUndoRestoresDisplacedDestination() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let sourceDirectory = try createTestFolder(in: temp, name: "Source")
        let destinationDirectory = try createTestFolder(in: temp, name: "Destination")
        let source = try createTestFile(in: sourceDirectory, name: "same.txt", content: "new")
        let destination = try createTestFile(in: destinationDirectory, name: "same.txt", content: "original")
        let queue = FileOperationQueue.shared
        let undoManager = OperationUndoManager()
        queue.conflictChoiceOverrideForTesting = .replace
        defer { queue.conflictChoiceOverrideForTesting = nil }

        _ = try await queue.copy(items: [source], to: destinationDirectory, undoManager: undoManager)
        XCTAssertEqual(try String(contentsOf: destination, encoding: .utf8), "new")

        undoManager.undo()
        XCTAssertEqual(try String(contentsOf: destination, encoding: .utf8), "original")
        XCTAssertEqual(try String(contentsOf: source, encoding: .utf8), "new")
    }

    func testHeavyCopyReplaceFailureRollsBackDisplacedDestination() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let sourceDirectory = try createTestFolder(in: temp, name: "Source")
        let destinationDirectory = try createTestFolder(in: temp, name: "Destination")
        let source = sourceDirectory.appendingPathComponent("same.bin")
        try Data(repeating: 0x4E, count: 11 * 1_024 * 1_024).write(to: source)
        let destination = try createTestFile(in: destinationDirectory, name: "same.bin", content: "original")
        let queue = FileOperationQueue.shared
        queue.conflictChoiceOverrideForTesting = .replace
        queue.copyProgressCancellationProbeForTesting = { _ in true }
        defer {
            queue.conflictChoiceOverrideForTesting = nil
            queue.copyProgressCancellationProbeForTesting = nil
        }

        do {
            _ = try await queue.copy(items: [source], to: destinationDirectory)
            XCTFail("Expected replacement copy to fail")
        } catch let error as FileOperationError {
            guard case .cancelled = error else {
                return XCTFail("Expected cancellation after replacement displacement, got \(error)")
            }
        }

        XCTAssertEqual(try String(contentsOf: destination, encoding: .utf8), "original")
        XCTAssertTrue(FileManager.default.fileExists(atPath: source.path))
    }

    func testFastMoveReplaceCancellationRollsBackAndRetryUndoRestoresBothItems() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let sourceDirectory = try createTestFolder(in: temp, name: "Source")
        let destinationDirectory = try createTestFolder(in: temp, name: "Destination")
        let source = try createTestFile(in: sourceDirectory, name: "same.txt", content: "new")
        let destination = try createTestFile(in: destinationDirectory, name: "same.txt", content: "original")
        let queue = FileOperationQueue.shared
        let savedStart = queue.onOperationStart
        var heavyStarts = 0
        queue.onOperationStart = { _, _ in heavyStarts += 1 }
        queue.conflictChoiceOverrideForTesting = .replace
        queue.moveReplacementCancellationProbeForTesting = { true }
        queue.forceLocalDisplacementFallbackForTesting = true
        defer {
            queue.onOperationStart = savedStart
            queue.conflictChoiceOverrideForTesting = nil
            queue.moveReplacementCancellationProbeForTesting = nil
            queue.forceLocalDisplacementFallbackForTesting = false
        }

        do {
            _ = try await queue.move(items: [source], to: destinationDirectory)
            XCTFail("Expected fast replacement move cancellation")
        } catch let error as FileOperationError {
            guard case .cancelled = error else {
                return XCTFail("Expected cancellation after replacement displacement, got \(error)")
            }
        }
        XCTAssertEqual(heavyStarts, 0, "The small-file operation must use the fast lane")
        XCTAssertEqual(try String(contentsOf: source, encoding: .utf8), "new")
        XCTAssertEqual(try String(contentsOf: destination, encoding: .utf8), "original")
        XCTAssertTrue(try replacementFallbacks(in: destinationDirectory).isEmpty)

        queue.moveReplacementCancellationProbeForTesting = nil
        let undoManager = OperationUndoManager()
        _ = try await queue.move(items: [source], to: destinationDirectory, undoManager: undoManager)
        XCTAssertFalse(FileManager.default.fileExists(atPath: source.path))
        XCTAssertEqual(try String(contentsOf: destination, encoding: .utf8), "new")
        XCTAssertTrue(undoManager.canUndo)

        undoManager.undo()
        XCTAssertEqual(try String(contentsOf: source, encoding: .utf8), "new")
        XCTAssertEqual(try String(contentsOf: destination, encoding: .utf8), "original")
        XCTAssertTrue(try replacementFallbacks(in: destinationDirectory).isEmpty)
        XCTAssertEqual(heavyStarts, 0, "Retry and undo must remain on the fast lane")
    }

    private func replacementFallbacks(in directory: URL) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil
        ).filter { $0.lastPathComponent.hasPrefix(".detours-replacement-") }
    }

    func testHeavyMoveReplaceCancellationRollsBackAndRetryUndoRestoresBothItems() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }
        let sourceDirectory = try createTestFolder(in: temp, name: "Source")
        let destinationDirectory = try createTestFolder(in: temp, name: "Destination")
        let source = sourceDirectory.appendingPathComponent("same.bin")
        let newPayload = Data(repeating: 0x4E, count: 11 * 1_024 * 1_024)
        try newPayload.write(to: source)
        let destination = try createTestFile(in: destinationDirectory, name: "same.bin", content: "original")
        let queue = FileOperationQueue.shared
        let savedStart = queue.onOperationStart
        var heavyStarts = 0
        queue.onOperationStart = { _, _ in heavyStarts += 1 }
        queue.conflictChoiceOverrideForTesting = .replace
        queue.moveReplacementCancellationProbeForTesting = { true }
        defer {
            queue.onOperationStart = savedStart
            queue.conflictChoiceOverrideForTesting = nil
            queue.moveReplacementCancellationProbeForTesting = nil
        }

        do {
            _ = try await queue.move(items: [source], to: destinationDirectory)
            XCTFail("Expected heavy replacement move cancellation")
        } catch let error as FileOperationError {
            guard case .cancelled = error else {
                return XCTFail("Expected cancellation after replacement displacement, got \(error)")
            }
        }
        XCTAssertEqual(heavyStarts, 1, "The greater-than-10-MiB operation must use the heavy lane")
        XCTAssertEqual(try Data(contentsOf: source), newPayload)
        XCTAssertEqual(try String(contentsOf: destination, encoding: .utf8), "original")

        queue.moveReplacementCancellationProbeForTesting = nil
        let undoManager = OperationUndoManager()
        _ = try await queue.move(items: [source], to: destinationDirectory, undoManager: undoManager)
        XCTAssertFalse(FileManager.default.fileExists(atPath: source.path))
        XCTAssertEqual(try Data(contentsOf: destination), newPayload)
        XCTAssertTrue(undoManager.canUndo)

        undoManager.undo()
        XCTAssertEqual(try Data(contentsOf: source), newPayload)
        XCTAssertEqual(try String(contentsOf: destination, encoding: .utf8), "original")
        XCTAssertEqual(heavyStarts, 2, "Cancellation and retry must each enter the heavy lane")
    }

    func testDuplicateUndo() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let file = try createTestFile(in: temp, name: "a.txt")
        let undoManager = OperationUndoManager()

        let duplicates = try await FileOperationQueue.shared.duplicate(items: [file], undoManager: undoManager)

        // Both original and duplicate should exist
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: duplicates[0].path))

        // Undo
        undoManager.undo()

        // The duplicate is trashed before undo() returns.
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: duplicates[0].path))
        XCTAssertTrue(undoManager.canRedo)
        undoManager.redo()
        XCTAssertTrue(FileManager.default.fileExists(atPath: duplicates[0].path))
        XCTAssertTrue(undoManager.canUndo)
    }

    func testCreateFolderUndo() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let undoManager = OperationUndoManager()
        let folder = try await FileOperationQueue.shared.createFolder(in: temp, name: "NewFolder", undoManager: undoManager)

        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.path))

        // Undo
        undoManager.undo()

        // The folder is trashed before undo() returns.
        XCTAssertFalse(FileManager.default.fileExists(atPath: folder.path))
        XCTAssertTrue(undoManager.canRedo)
        undoManager.redo()
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.path))
        XCTAssertTrue(undoManager.canUndo)
    }

    func testRestoreConflict() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let file = try createTestFile(in: temp, name: "a.txt", content: "original")
        let undoManager = OperationUndoManager()

        try await FileOperationQueue.shared.delete(items: [file], undoManager: undoManager)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))

        // Create a new file with the same name
        _ = try createTestFile(in: temp, name: "a.txt", content: "new")

        // Undo - should create "a 2.txt" instead
        undoManager.undo()

        // Conflict resolution is complete before undo() returns.
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
        let conflictFile = temp.appendingPathComponent("a 2.txt")
        XCTAssertTrue(FileManager.default.fileExists(atPath: conflictFile.path))
    }

    func testMultipleUndos() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let fileA = try createTestFile(in: temp, name: "a.txt")
        let fileB = try createTestFile(in: temp, name: "b.txt")
        let undoManager = OperationUndoManager()

        // Delete A, then B
        try await FileOperationQueue.shared.delete(items: [fileA], undoManager: undoManager)
        try await FileOperationQueue.shared.delete(items: [fileB], undoManager: undoManager)

        XCTAssertFalse(FileManager.default.fileExists(atPath: fileA.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileB.path))

        // First undo should restore B (LIFO)
        undoManager.undo()
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileA.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: fileB.path))

        // Second undo should restore A
        undoManager.undo()
        XCTAssertTrue(FileManager.default.fileExists(atPath: fileA.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: fileB.path))
    }

    func testTabScopedUndo() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let file = try createTestFile(in: temp, name: "a.txt")
        let undoManager1 = OperationUndoManager()
        let undoManager2 = OperationUndoManager()

        // Register undo on undoManager1
        try await FileOperationQueue.shared.delete(items: [file], undoManager: undoManager1)

        // undoManager1 should have undo, undoManager2 should not
        XCTAssertTrue(undoManager1.canUndo)
        XCTAssertFalse(undoManager2.canUndo)
    }

    // MARK: - Synchronous Undo Tests

    func testUndoIsSynchronous() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let file = try createTestFile(in: temp, name: "a.txt")
        let undoManager = OperationUndoManager()

        try await FileOperationQueue.shared.delete(items: [file], undoManager: undoManager)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))

        // Undo should complete synchronously - no sleep needed
        undoManager.undo()

        // File should be restored IMMEDIATELY (synchronous undo)
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
    }

    func testRapidUndosDoNotRace() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let file1 = try createTestFile(in: temp, name: "a.txt")
        let file2 = try createTestFile(in: temp, name: "b.txt")
        let file3 = try createTestFile(in: temp, name: "c.txt")
        let undoManager = OperationUndoManager()

        // Delete all three files
        try await FileOperationQueue.shared.delete(items: [file1], undoManager: undoManager)
        try await FileOperationQueue.shared.delete(items: [file2], undoManager: undoManager)
        try await FileOperationQueue.shared.delete(items: [file3], undoManager: undoManager)

        XCTAssertFalse(FileManager.default.fileExists(atPath: file1.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: file2.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: file3.path))

        // Rapid-fire undos (no sleep between them)
        undoManager.undo()  // Restore file3
        undoManager.undo()  // Restore file2
        undoManager.undo()  // Restore file1

        // All files should be restored (synchronous, no race)
        XCTAssertTrue(FileManager.default.fileExists(atPath: file1.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: file2.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: file3.path))
    }

    func testCreateFolderWithoutUndoManager() async throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let undoManager = OperationUndoManager()

        // Create folder without passing undoManager
        let folder = try await FileOperationQueue.shared.createFolder(in: temp, name: "NewFolder", undoManager: nil)
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.path))

        // UndoManager should NOT have any undo action
        XCTAssertFalse(undoManager.canUndo)
    }

    func testTrashItemDirectlyForUndo() throws {
        let temp = try createTempDirectory()
        defer { cleanupTempDirectory(temp) }

        let file = try createTestFile(in: temp, name: "test.txt")
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))

        // Test that FileManager.trashItem works synchronously (used by our undo handlers)
        try FileManager.default.trashItem(at: file, resultingItemURL: nil)

        // File should be gone immediately (no async wait needed)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }
}
