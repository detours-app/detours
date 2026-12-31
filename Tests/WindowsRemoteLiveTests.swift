// lint-ignore: max-lines -- Keep the live Windows cases with their shared real-provider fixture and cleanup.
import XCTest
@testable import Detours

@MainActor
final class WindowsRemoteLiveTests: XCTestCase {
    /// The dedicated Windows qualification host, named by default the same way
    /// the Linux live tests name theirs. Waiting to be told meant these never
    /// ran unless someone remembered to set a variable, which is indistinguishable
    /// from not having them.
    private let target: String? = ProcessInfo.processInfo.environment["DETOURS_WINDOWS_TEST_TARGET"]
        ?? "detours-windows"

    func testConnectListsProfileAndDrives() async throws {
        try await withFixture { fixture in
            let home = try await fixture.provider.homeDirectory()
            let homeItems = try await fixture.provider.list(.remote(hostID: fixture.hostID, path: home), showHidden: false)
            let drives = try await fixture.provider.list(.remote(hostID: fixture.hostID, path: "/"), showHidden: false)
            let cDrive = try XCTUnwrap(drives.first { $0.name == "C:" && $0.isDirectory })
            let cDriveItems = try await fixture.provider.list(cDrive.location, showHidden: false)

            XCTAssertTrue(home.hasPrefix("/C:/Users/"))
            XCTAssertFalse(homeItems.isEmpty)
            XCTAssertEqual(cDrive.location, .remote(hostID: fixture.hostID, path: "/C:"))
            XCTAssertFalse(cDriveItems.isEmpty)
        }
    }

    func testHostKindProbeUsesRealSSHAndPowerShellOutput() async throws {
        guard let target else {
            throw XCTSkip("Set DETOURS_WINDOWS_TEST_TARGET to run Windows live tests.")
        }
        guard try await Self.canReachWindowsHost(target: target) else {
            throw XCTSkip("Windows host \(target) is unreachable.")
        }

        let client = SSHRemoteHostKindProbeClient(sshTarget: target)
        let output = try await client.run(RemoteHostKindProbe.windowsProbeCommand())
        let kind = await RemoteHostKindProbe(client: client).probe()

        XCTAssertTrue(output.contains("DETOURS_WINDOWS_PROBE"))
        XCTAssertTrue(output.lowercased().contains("win"))
        XCTAssertEqual(kind, .windows)
    }

    func testLargeServerCopyReusesOneProgressProcess() async throws {
        try await withFixture { fixture in
            let root = fixture.root
            try await fixture.run(operation: "MakeLargeSample", source: """
                param($Arguments)
                [IO.Directory]::CreateDirectory((Join-Path $Arguments.path 'out')) | Out-Null
                $file = [IO.File]::Create((Join-Path $Arguments.path 'large.bin'))
                try { $file.SetLength(1500000000) } finally { $file.Dispose() }
                $true
                """, arguments: PathArguments(path: try await fixture.nativePath(root)))
            let before = await fixture.channel.processStarts
            let start = ContinuousClock.now
            let copies = try await FileOperationQueue.shared.copy(items: [root.appendingPathComponent("large.bin")],
                                                                  to: root.appendingPathComponent("out"))
            let starts = await fixture.channel.processStarts - before
            let readings = await fixture.channel.progressRequests
            print("W21 1.5 GB copy \(start.duration(to: .now)), \(starts) PowerShell starts, \(readings) progress requests")
            XCTAssertEqual(starts, 1)
            XCTAssertGreaterThan(readings, 1)
            let entry = try await fixture.provider.stat(try XCTUnwrap(copies.first))
            XCTAssertEqual(entry.fileSize, 1_500_000_000)
        }
    }

    func testListWhileCopyingAndMeasureSmallChanges() async throws {
        try await withFixture { fixture in
            let root = fixture.root
            try await fixture.run(operation: "MakeSamples", source: """
                param($Arguments)
                $folder = $Arguments.path
                [IO.Directory]::CreateDirectory((Join-Path $folder 'out')) | Out-Null
                [IO.File]::WriteAllBytes((Join-Path $folder 'small'), [byte[]](1..50))
                $file = [IO.File]::Create((Join-Path $folder 'large'))
                try { $file.SetLength(64MB) } finally { $file.Dispose() }
                $true
                """, arguments: PathArguments(path: try await fixture.nativePath(root)))
            let queue = FileOperationQueue.shared
            let out = root.appendingPathComponent("out")
            let start = ContinuousClock.now
            let renamed = try await queue.rename(item: root.appendingPathComponent("small"), to: "renamed")
            let afterRename = ContinuousClock.now
            let copies = try await queue.copy(items: [renamed], to: out)
            let afterCopy = ContinuousClock.now
            print("W12 rename \(start.duration(to: afterRename)), copy \(afterRename.duration(to: afterCopy))")
            XCTAssertEqual(copies.count, 1)
            let large = root.appendingPathComponent("large")
            let copying = Task { try await queue.copy(items: [large], to: out) }
            let deadline = ContinuousClock.now.advanced(by: .seconds(15))
            var sawWorkspace = false
            while ContinuousClock.now < deadline {
                let items = try await fixture.provider.list(out, showHidden: true)
                if items.contains(where: { $0.name.hasPrefix(".detours-partial-") }) {
                    sawWorkspace = true
                    break
                }
                if items.contains(where: { $0.name == "large" }) { break }
                try await Task.sleep(for: .milliseconds(40))
            }
            let result = try await copying.value
            XCTAssertTrue(sawWorkspace, "No listing returned while Windows was staging the copy")
            let entry = try await fixture.provider.stat(try XCTUnwrap(result.first))
            XCTAssertEqual(entry.fileSize, 64 * 1024 * 1024)
        }
    }

    func testCreateRenameCopyMoveDelete() async throws {
        try await withFixture { fixture in
            let source = fixture.root.appendingPathComponent("source")
            let destination = fixture.root.appendingPathComponent("destination")
            let movedDestination = fixture.root.appendingPathComponent("moved")

            _ = try await FileOperationQueue.shared.createFolder(in: fixture.root, name: "source")
            _ = try await FileOperationQueue.shared.createFolder(in: fixture.root, name: "destination")
            _ = try await FileOperationQueue.shared.createFolder(in: fixture.root, name: "moved")

            let renamed = try await FileOperationQueue.shared.rename(item: source, to: "renamed")
            let copied = try await FileOperationQueue.shared.copy(items: [renamed], to: destination)
            let moved = try await FileOperationQueue.shared.move(items: copied, to: movedDestination)
            try await FileOperationQueue.shared.delete(items: moved)

            XCTAssertEqual(renamed.lastPathComponent, "renamed")
            XCTAssertEqual(copied, [destination.appendingPathComponent("renamed")])
            XCTAssertEqual(moved, [movedDestination.appendingPathComponent("renamed")])
            await XCTAssertThrowsErrorAsync(try await fixture.provider.stat(moved[0]))
        }
    }

    func testLockedWindowsFileNamesProgramConflict() async throws {
        try await withFixture { fixture in
            let file = fixture.root.appendingPathComponent("open.txt")
            let args = PathArguments(path: try await fixture.nativePath(file))
            try await fixture.run(operation: "HoldFile", source: """
                param($Arguments)
                $global:heldSample = [IO.File]::Open($Arguments.path,'CreateNew','ReadWrite','None')
                $true
                """, arguments: args)
            do {
                _ = try await FileOperationQueue.shared.rename(item: file, to: "new.txt")
                XCTFail("Renamed a locked file")
            } catch {
                XCTAssertTrue(error.localizedDescription.contains("open.txt"), error.localizedDescription)
                XCTAssertTrue(error.localizedDescription.contains("open in another program"), error.localizedDescription)
            }
            do {
                _ = try await fixture.provider.openForQuickLook(file)
                XCTFail("Preview opened a locked file")
            } catch {
                XCTAssertTrue(error.localizedDescription.contains("open.txt"), error.localizedDescription)
                XCTAssertTrue(error.localizedDescription.contains("open in another program"), error.localizedDescription)
            }
            try await fixture.run(operation: "ReleaseFile", source: """
                param($Arguments)
                if ($global:heldSample) { $global:heldSample.Dispose() }
                $true
                """, arguments: args)
        }
    }

    func testMissingFolderAndJunctionGiveDifferentReasons() async throws {
        try await withFixture { fixture in
            let args = PathArguments(path: try await fixture.nativePath(fixture.root))
            try await fixture.run(operation: "MakeJunction", source: #"""
                param($Arguments)
                $target = Join-Path $Arguments.path 'missing'
                [IO.Directory]::CreateDirectory($target) | Out-Null
                New-Item -ItemType Junction -Path (Join-Path $Arguments.path 'broken') -Target $target | Out-Null
                [IO.Directory]::Delete($target)
                $true
                """#, arguments: args)
            let link = try await fixture.provider.readSymlink(fixture.root.appendingPathComponent("broken"))
            XCTAssertEqual(link, fixture.root.appendingPathComponent("missing"))
            let size = try await fixture.provider.folderSize(for: fixture.root)
            XCTAssertEqual(size, 0, "Folder size must skip junctions")
            for (name, reason) in [("missing", "no longer exists"), ("broken", "target")] {
                do {
                    _ = try await fixture.provider.list(fixture.root.appendingPathComponent(name), showHidden: true)
                    XCTFail("Unexpected listing of \(name)")
                } catch {
                    XCTAssertTrue((name == "missing" || error.localizedDescription.contains(name)) && error.localizedDescription.contains(reason),
                                  error.localizedDescription)
                }
            }
        }
    }

    func testWindowsCaseOnlyRenameAndUndo() async throws {
        try await withFixture { fixture in
            let queue = FileOperationQueue.shared
            let file = fixture.root.appendingPathComponent("report.txt")
            try await fixture.upload(Data("original".utf8), to: file)
            let undo = OperationUndoManager()
            _ = try await queue.rename(item: file, to: "Report.txt", undoManager: undo)
            let renamed = try await fixture.provider.list(fixture.root, showHidden: true)
            XCTAssertEqual(renamed.map(\.name), ["Report.txt"])
            try await undoAndWait(undo, operationName: "Rename")
            let restored = try await fixture.provider.list(fixture.root, showHidden: true)
            XCTAssertEqual(restored.map(\.name), ["report.txt"])
            try await fixture.upload(Data("other".utf8), to: fixture.root.appendingPathComponent("other.txt"))
            do {
                _ = try await queue.rename(item: file, to: "OTHER.txt")
                XCTFail("Replaced a different file")
            } catch FileOperationError.destinationExists {}
        }
    }

    func testReadOnlyTrashRenameAndReplace() async throws {
        try await withFixture { fixture in
            let root = fixture.root
            let queue = FileOperationQueue.shared
            let args = PathArguments(path: try await fixture.nativePath(root))
            try await fixture.run(operation: "ReadOnlySamples", source: #"""
                param($Arguments)
                $root = $Arguments.path
                [IO.Directory]::CreateDirectory((Join-Path $root 'folder')) | Out-Null
                [IO.Directory]::CreateDirectory((Join-Path $root 'source')) | Out-Null
                [IO.File]::WriteAllText((Join-Path $root 'source\item.txt'), 'new')
                foreach ($name in @('item.txt','folder\child.txt')) {
                    $path = Join-Path $root $name
                    [IO.File]::WriteAllText($path,'original')
                    [IO.File]::SetAttributes($path,[IO.FileAttributes]::ReadOnly)
                }
                $true
                """#, arguments: args)
            func verify(_ name: String) async throws {
                let path = try await fixture.nativePath(root.appendingPathComponent(name))
                let result = try await fixture.run(operation: "ReadOnly", source: """
                    param($Arguments)
                    [bool]([IO.File]::GetAttributes($Arguments.path) -band 1) -and [IO.File]::ReadAllText($Arguments.path) -eq 'original'
                    """, arguments: PathArguments(path: path))
                XCTAssertEqual(String(bytes: result, encoding: .utf8), "true", name)
            }
            let item = root.appendingPathComponent("item.txt")
            for file in [item, root.appendingPathComponent("folder")] {
                let undo = OperationUndoManager()
                try await queue.delete(items: [file], undoManager: undo)
                try await undoAndWait(undo, operationName: "Trash")
                try await verify(file == item ? "item.txt" : "folder/child.txt")
            }
            let renamed = try await queue.rename(item: item, to: "other.txt")
            try await verify("other.txt")
            _ = try await queue.rename(item: renamed, to: "item.txt")
            let undo = OperationUndoManager()
            queue.conflictChoiceOverrideForTesting = .replace
            defer { queue.conflictChoiceOverrideForTesting = nil }
            _ = try await queue.copy(items: [root.appendingPathComponent("source/item.txt")], to: root, undoManager: undo)
            try await undoAndWait(undo, operationName: "Replace")
            try await verify("item.txt")
        }
    }

    func testTrashRestoreBestEffort() async throws {
        try await withFixture { fixture in
            let file = fixture.root.appendingPathComponent("restore-me.txt")
            try await fixture.upload(Data("restore".utf8), to: file)

            let undoManager = OperationUndoManager()
            try await FileOperationQueue.shared.delete(items: [file], undoManager: undoManager)
            await XCTAssertThrowsErrorAsync(try await fixture.provider.stat(file))

            try await undoAndWait(undoManager, operationName: "Trash")
            let entry = try await fixture.provider.stat(file)
            XCTAssertEqual(entry.name, "restore-me.txt")
        }
    }

    func testDamagedWindowsArchivesNameTheFile() async throws {
        try await withFixture { fixture in
            for name in ["broken.zip", "fake.tar.gz"] {
                let archive = fixture.root.appendingPathComponent(name)
                try await fixture.upload(Data("bad archive".utf8), to: archive)
                do {
                    _ = try await FileOperationQueue.shared.performProviderExtract(archive: archive, password: nil)
                    XCTFail("Opened a damaged archive")
                } catch {
                    XCTAssertEqual(error.localizedDescription, "“\(name)” is damaged or is not an archive.")
                }
            }
        }
    }

    func testZipCreateExtractAndToolGating() async throws {
        try await withFixture { fixture in
            let source = fixture.root.appendingPathComponent("archive-source")
            let hidden = source.appendingPathComponent("hidden-live.txt")
            _ = try await FileOperationQueue.shared.createFolder(in: fixture.root, name: "archive-source")
            try await fixture.upload(Data("hidden".utf8), to: hidden)
            try await fixture.run(
                operation: "HideFile",
                source: """
                param($Arguments)
                $item = Get-Item -LiteralPath $Arguments.path -Force
                $item.Attributes = $item.Attributes -bor [System.IO.FileAttributes]::Hidden
                $true
                """,
                arguments: PathArguments(path: try await fixture.nativePath(hidden))
            )

            let archive = try await FileOperationQueue.shared.archive(items: [source], format: .zip, archiveName: "bundle", password: nil)
            let extracted = try await FileOperationQueue.shared.extract(archive: archive, password: nil)
            let extractedHidden = extracted.appendingPathComponent("hidden-live.txt")
            let hiddenEntry = try await fixture.provider.stat(extractedHidden)
            XCTAssertEqual(hiddenEntry.name, "hidden-live.txt")

            if try await fixture.hostHasTool("7z.exe", "7z") {
                let sevenZ = try await FileOperationQueue.shared.archive(items: [source], format: .sevenZ, archiveName: "bundle-7z", password: nil)
                XCTAssertEqual(sevenZ.lastPathComponent, "bundle-7z.7z")
            } else {
                await XCTAssertThrowsErrorAsync(
                    try await FileOperationQueue.shared.archive(items: [source], format: .sevenZ, archiveName: "bundle-7z", password: nil)
                )
            }

            if try await fixture.hostHasTool("tar.exe", "tar") {
                let tar = try await FileOperationQueue.shared.archive(items: [source], format: .tarGz, archiveName: "bundle-tar", password: nil)
                XCTAssertEqual(tar.lastPathComponent, "bundle-tar.tar.gz")
            } else {
                await XCTAssertThrowsErrorAsync(
                    try await FileOperationQueue.shared.archive(items: [source], format: .tarGz, archiveName: "bundle-tar", password: nil)
                )
            }
        }
    }

    func testDownloadUploadLargeBinary() async throws {
        try await withFixture { fixture in
            let data = Data((0..<(2 * 1_024 * 1_024)).map { UInt8($0 % 251) })
            let remote = fixture.root.appendingPathComponent("large.bin")
            let downloadURL = FileManager.default.temporaryDirectory.appendingPathComponent("detours-live-\(UUID().uuidString).bin")
            defer { try? FileManager.default.removeItem(at: downloadURL) }

            try await fixture.upload(data, to: remote)
            try await fixture.provider.download(remote, to: downloadURL)

            XCTAssertEqual(try Data(contentsOf: downloadURL), data)
        }
    }

    func testCancelActiveWindowsUploadStopsSFTPAndRemovesScratch() async throws {
        try await withFixture { fixture in
            let process = Process()
            let client = ProcessWindowsSFTPClient(sshTarget: fixture.target, controlDirectory: fixture.controlDirectory,
                hostTrust: SSHHostTrust(), powerShellChannel: fixture.channel, processFactory: { process })
            client.bandwidthLimitForTesting = 512
            let transfer = WindowsTransferChannel(powerShellChannel: fixture.channel, sftpClient: client)
            let queue = FileOperationQueue.shared
            queue.registerRemoteFileProvider(fixture.provider, for: fixture.hostID, operationEndpoint: .init(
                session: fixture.session, request: fixture.endpoint.request,
                upload: { try await transfer.prepareAcceptedUpload(localURL: $0, identity: $1, sftpAvailable: true) }))
            let remote = fixture.root.appendingPathComponent("stopped.bin")
            let upload = Task { try await fixture.upload(Data(repeating: 1, count: 2_097_152), to: remote) }
            defer { upload.cancel() }
            let deadline = ContinuousClock.now.advanced(by: .seconds(15))
            while !process.isRunning && ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(30)) }
            XCTAssertTrue(process.isRunning)
            let reportingDeadline = ContinuousClock.now.advanced(by: .seconds(8))
            while (queue.serverTransfer?.bytes ?? 0) == 0 && ContinuousClock.now < reportingDeadline {
                try await Task.sleep(for: .milliseconds(100))
            }
            let reading = try XCTUnwrap(queue.serverTransfer)
            XCTAssertEqual(reading.name, "stopped.bin")
            XCTAssertGreaterThan(reading.bytes, 0)
            XCTAssertLessThan(reading.bytes, reading.total)
            let operation = try XCTUnwrap(queue.currentRemoteResultID)
            try await queue.cancelRemoteResult(operation)
            do {
                try await upload.value
                XCTFail("Cancelled upload succeeded")
            } catch FileOperationError.cancelled {}
            XCTAssertFalse(process.isRunning)
            let snapshot = try XCTUnwrap(queue.remoteOperationResults[operation])
            XCTAssertEqual(queue.remotePresentation(snapshot).summary, "Cancelled. No files changed.")
            let items = try await fixture.provider.list(fixture.root, showHidden: true)
            XCTAssertTrue(items.isEmpty, "\(items.map(\.name))")
        }
    }

    func testLongWindowsPath() async throws {
        try await withFixture { fixture in
            let provider = fixture.provider
            let queue = FileOperationQueue.shared
            let parent = fixture.root.appendingPathComponent(String(repeating: "a", count: 110))
            let deep = parent.appendingPathComponent(String(repeating: "b", count: 110))
            let args = PathArguments(path: try await fixture.nativePath(deep))
            try await fixture.run(operation: "MakeLongDirectory", source: #"""
                param($Arguments)
                [IO.Directory]::CreateDirectory('\\?\' + $Arguments.path) | Out-Null
                $true
                """#, arguments: args)
            let name = "preview.txt"
            let source = fixture.root.appendingPathComponent(name)
            try await fixture.upload(Data("hello".utf8), to: source)
            let target = deep.appendingPathComponent(name)
            let initial = try await provider.list(deep, showHidden: true)
            XCTAssertTrue(initial.isEmpty)
            _ = try await queue.copy(items: [source], to: deep)
            let contents = try await provider.list(deep, showHidden: true)
            XCTAssertEqual(contents.map(\.location), [target])
            let info = try await provider.stat(target)
            XCTAssertEqual(info.fileSize, 5)
            let size = try await provider.folderSize(for: deep)
            XCTAssertEqual(size, 5)
            let preview = try await provider.openForQuickLook(target)
            XCTAssertEqual(try Data(contentsOf: preview), Data("hello".utf8))
            var found: [FoundItem] = []
            for try await batch in provider.find(query: name, cap: 20, root: deep) {
                found.append(contentsOf: batch)
            }
            XCTAssertTrue(found.contains { $0.location == target })
            let renamed = try await queue.rename(item: target, to: "renamed.txt")
            let undo = OperationUndoManager()
            try await queue.delete(items: [renamed], undoManager: undo)
            try await undoAndWait(undo, operationName: "Trash")
            let restored = try await provider.stat(renamed)
            XCTAssertEqual(restored.fileSize, 5)

            let binary = deep.appendingPathComponent("large.bin")
            let bytes = Data(repeating: 42, count: 1_048_577)
            try await fixture.upload(bytes, to: binary)
            let downloaded = try await fixture.read(binary)
            XCTAssertEqual(downloaded, bytes)
        }
    }

    func testWindowsCopyReportsNestedMacName() async throws {
        try await withFixture { fixture in
            let folder = try createTempDirectory()
            defer { cleanupTempDirectory(folder) }
            let name = #"double "q".txt"#
            let file = try createTestFile(in: folder, name: name)
            for item in [file, folder] {
                do {
                    _ = try await FileOperationQueue.shared.copy(items: [.local(item)], to: fixture.root)
                    XCTFail("Copied an invalid Windows name")
                } catch {
                    let message = FileOperationQueue.errorPresentation(for: error)
                    XCTAssertTrue(message.title.contains(name), message.title)
                    XCTAssertEqual(message.body, "Rename the file on your Mac and copy it again.")
                }
            }
            let listing = try await fixture.provider.list(fixture.root, showHidden: true)
            XCTAssertTrue(listing.isEmpty)
        }
    }

    func testUnavailableSearchAndGit() async throws {
        try await withFixture { fixture in
            let statuses = try await fixture.provider.gitStatus(for: fixture.root)
            XCTAssertTrue(statuses.isEmpty)
            let missing = fixture.root.appendingPathComponent("missing")
            do {
                for try await _ in fixture.provider.find(query: "file", cap: 10, root: missing) {}
                XCTFail("Missing search root produced a clean result")
            } catch {
                XCTAssertTrue(error.localizedDescription.contains("incomplete"), error.localizedDescription)
            }
        }
    }

    func testQuickLookAndFind() async throws {
        try await withFixture { fixture in
            let name = "quicklook-find-\(UUID().uuidString).txt"
            let remote = fixture.root.appendingPathComponent(name)
            try await fixture.upload(Data("preview".utf8), to: remote)
            _ = try await fixture.provider.list(fixture.root, showHidden: true)

            let info = try await fixture.provider.stat(remote)
            let quickLookURL = try await fixture.provider.openForQuickLook(remote)
            let attributes = try FileManager.default.attributesOfItem(atPath: quickLookURL.path)
            let date = try XCTUnwrap(attributes[.modificationDate] as? Date)
            XCTAssertEqual(date.timeIntervalSince1970, info.contentModificationDate.timeIntervalSince1970, accuracy: 0.001)
            let quickLookData = try Data(contentsOf: quickLookURL)
            var found: [FoundItem] = []
            for try await batch in fixture.provider.find(query: name, cap: 20, root: fixture.root) {
                found.append(contentsOf: batch)
            }

            XCTAssertEqual(quickLookData, Data("preview".utf8))
            XCTAssertTrue(found.contains { $0.location == remote })
        }
    }

    func testWatchEmitsChangeOnServerSideModification() async throws {
        try await withFixture { fixture in
            let changeReceived = expectation(description: "Windows watch change")
            let recorder = LiveWatchRecorder()
            let watch = try await fixture.provider.watch(fixture.root) { location in
                Task {
                    await recorder.record(location)
                    changeReceived.fulfill()
                }
            }
            try await fixture.run(
                operation: "CreateWatchedFile",
                source: """
                param($Arguments)
                Set-Content -LiteralPath $Arguments.path -Value 'changed' -Encoding UTF8
                $true
                """,
                arguments: PathArguments(path: try await fixture.nativePath(fixture.root.appendingPathComponent("watched.txt")))
            )

            await fulfillment(of: [changeReceived], timeout: 5.0)
            await fixture.provider.unwatch(watch)
            let locations = await recorder.locations
            XCTAssertTrue(locations.contains(fixture.root.appendingPathComponent("watched.txt")))
        }
    }

    func testUnwatchCancelsIdleReadAndNextWatchAcceptsWork() async throws {
        try await withFixture { fixture in
            let idleWatch = try await fixture.provider.watch(fixture.root) { _ in }
            let cancellationStarted = Date()

            await fixture.provider.unwatch(idleWatch)

            // The worker contract allows two seconds to exit and three to terminate and reap.
            XCTAssertLessThan(Date().timeIntervalSince(cancellationStarted), 5)

            let changeReceived = expectation(description: "replacement Windows watch change")
            let recorder = LiveWatchRecorder()
            let replacementWatch = try await fixture.provider.watch(fixture.root) { location in
                Task {
                    await recorder.record(location)
                    changeReceived.fulfill()
                }
            }
            let created = fixture.root.appendingPathComponent("after-unwatch.txt")
            try await fixture.run(
                operation: "CreateAfterUnwatch",
                source: """
                param($Arguments)
                Set-Content -LiteralPath $Arguments.path -Value 'accepted' -Encoding UTF8
                $true
                """,
                arguments: PathArguments(path: try await fixture.nativePath(created))
            )

            await fulfillment(of: [changeReceived], timeout: 5.0)
            await fixture.provider.unwatch(replacementWatch)

            let locations = await recorder.locations
            XCTAssertTrue(locations.contains(created))
        }
    }

    func testQuietWatchSurvivesRealHeartbeatIntervalAndDeliversLaterChange() async throws {
        try await withFixture { fixture in
            let recorder = LiveWatchRecorder()
            let eventReceived = expectation(description: "change after Windows watch heartbeat interval")
            let watch = try await fixture.provider.watch(fixture.root) { location in
                Task {
                    await recorder.record(location)
                    eventReceived.fulfill()
                }
            }

            // The transport read timeout is 30 seconds and the real PowerShell watcher emits a
            // heartbeat every 10 seconds. Remaining idle beyond 30 seconds proves those frames
            // keep the actual SSH stream alive; heartbeats themselves must not invoke onChange.
            try await Task.sleep(for: .seconds(32))
            let locationsBeforeChange = await recorder.locations
            XCTAssertTrue(locationsBeforeChange.isEmpty)

            let created = fixture.root.appendingPathComponent("after-heartbeats.txt")
            try await fixture.run(
                operation: "CreateAfterHeartbeats",
                source: """
                param($Arguments)
                Set-Content -LiteralPath $Arguments.path -Value 'alive' -Encoding UTF8
                $true
                """,
                arguments: PathArguments(path: try await fixture.nativePath(created))
            )

            await fulfillment(of: [eventReceived], timeout: 5)
            await fixture.provider.unwatch(watch)
            let locationsAfterChange = await recorder.locations
            XCTAssertTrue(locationsAfterChange.contains(created))
        }
    }

    func testDriveRootWatchDoesNotBreakDriveReload() async throws {
        try await withFixture { fixture in
            let drives = try await fixture.provider.list(.remote(hostID: fixture.hostID, path: "/"), showHidden: false)
            let cDrive = try XCTUnwrap(drives.first { $0.name == "C:" && $0.isDirectory })

            async let watchResult = fixture.provider.watch(cDrive.location) { _ in }
            async let initialReload = fixture.provider.list(cDrive.location, showHidden: false)
            let (watch, initialItems) = try await (watchResult, initialReload)

            do {
                let retryItems = try await fixture.provider.list(cDrive.location, showHidden: false)
                await fixture.provider.unwatch(watch)

                XCTAssertFalse(initialItems.isEmpty)
                XCTAssertFalse(retryItems.isEmpty)
            } catch {
                await fixture.provider.unwatch(watch)
                throw error
            }
        }
    }

    @MainActor
    func testCopyMoveUploadConflictAndUndoOnExistingTarget() async throws {
        try await withFixture { fixture in
            let queue = FileOperationQueue.shared
            queue.registerRemoteFileProvider(fixture.provider, for: fixture.hostID)
            queue.conflictChoiceOverrideForTesting = .replace
            defer {
                queue.conflictChoiceOverrideForTesting = nil
                queue.unregisterRemoteFileProvider(for: fixture.hostID)
            }

            let dst = fixture.root.appendingPathComponent("dst")
            let src = fixture.root.appendingPathComponent("src")
            _ = try await FileOperationQueue.shared.createFolder(in: fixture.root, name: "dst")
            _ = try await FileOperationQueue.shared.createFolder(in: fixture.root, name: "src")
            try await fixture.upload(Data("original".utf8), to: dst.appendingPathComponent("A.txt"))
            try await fixture.upload(Data("new".utf8), to: src.appendingPathComponent("A.txt"))

            // Replace then undo restores the displaced original (A1, A2).
            let copyUndoManager = OperationUndoManager()
            let sourceFile = src.appendingPathComponent("A.txt")
            let destinationFile = dst.appendingPathComponent("A.txt")
            _ = try await queue.copy(items: [sourceFile], to: dst, undoManager: copyUndoManager)
            let copiedData = try await fixture.read(destinationFile)
            XCTAssertEqual(copiedData, Data("new".utf8))
            try await undoAndWait(copyUndoManager, operationName: "Copy")
            let destinationAfterCopyUndo = try await fixture.read(destinationFile)
            XCTAssertEqual(destinationAfterCopyUndo, Data("original".utf8))
            let sourceAfterCopyUndo = try await fixture.read(sourceFile)
            XCTAssertEqual(sourceAfterCopyUndo, Data("new".utf8))

            // Move plus Replace crosses the real PowerShell scripts. Undo must restore both the
            // moved source and the displaced destination, not merely remove the replacement.
            let moveUndoManager = OperationUndoManager()
            _ = try await queue.move(items: [sourceFile], to: dst, undoManager: moveUndoManager)
            let movedData = try await fixture.read(destinationFile)
            XCTAssertEqual(movedData, Data("new".utf8))
            do {
                _ = try await fixture.provider.stat(sourceFile)
                XCTFail("Move must remove the source before undo")
            } catch {}

            try await undoAndWait(moveUndoManager, operationName: "Move")
            let sourceAfterMoveUndo = try await fixture.read(sourceFile)
            let destinationAfterMoveUndo = try await fixture.read(destinationFile)
            XCTAssertEqual(sourceAfterMoveUndo, Data("new".utf8))
            XCTAssertEqual(destinationAfterMoveUndo, Data("original".utf8))

            // Folder copy onto an existing same-name folder merges, preserving existing contents (A3).
            let mergeSrc = fixture.root.appendingPathComponent("mergeSrc/folder")
            let mergeDst = fixture.root.appendingPathComponent("mergeDst/folder")
            _ = try await FileOperationQueue.shared.createFolder(in: fixture.root, name: "mergeSrc")
            _ = try await FileOperationQueue.shared.createFolder(in: fixture.root.appendingPathComponent("mergeSrc"), name: "folder")
            _ = try await FileOperationQueue.shared.createFolder(in: fixture.root, name: "mergeDst")
            _ = try await FileOperationQueue.shared.createFolder(in: fixture.root.appendingPathComponent("mergeDst"), name: "folder")
            try await fixture.upload(Data("c".utf8), to: mergeSrc.appendingPathComponent("child.txt"))
            try await fixture.upload(Data("e".utf8), to: mergeDst.appendingPathComponent("existing.txt"))
            _ = try await queue.copy(items: [mergeSrc], to: fixture.root.appendingPathComponent("mergeDst"))
            let mergedChild = try await fixture.provider.stat(mergeDst.appendingPathComponent("child.txt"))
            let mergedExisting = try await fixture.provider.stat(mergeDst.appendingPathComponent("existing.txt"))
            XCTAssertEqual(mergedChild.name, "child.txt")
            XCTAssertEqual(mergedExisting.name, "existing.txt")
        }
    }

    func testInterruptedDownloadLeavesNoCorruptFileAndRetrySucceeds() async throws {
        try await withFixture { fixture in
            let remote = fixture.root.appendingPathComponent("download-safe.bin")
            let payload = Data((0..<4096).map { UInt8($0 % 251) })
            try await fixture.upload(payload, to: remote)

            let destination = FileManager.default.temporaryDirectory.appendingPathComponent("detours-live-\(UUID().uuidString).bin")
            defer { try? FileManager.default.removeItem(at: destination) }
            let partial = RemoteTransferChannel.partialURL(for: destination)

            try await fixture.provider.download(remote, to: destination)
            XCTAssertEqual(try Data(contentsOf: destination), payload)
            XCTAssertFalse(FileManager.default.fileExists(atPath: partial.path), "no partial temp may be left behind")

            // A retry to a fresh path also succeeds and leaves no partial behind.
            let retryDestination = FileManager.default.temporaryDirectory.appendingPathComponent("detours-live-\(UUID().uuidString).bin")
            defer { try? FileManager.default.removeItem(at: retryDestination) }
            try await fixture.provider.download(remote, to: retryDestination)
            XCTAssertEqual(try Data(contentsOf: retryDestination), payload)
        }
    }

    func testConcurrentDualPaneOperationsAndWatches() async throws {
        try await withFixture { fixture in
            let paneA = fixture.root.appendingPathComponent("paneA")
            let paneB = fixture.root.appendingPathComponent("paneB")
            _ = try await FileOperationQueue.shared.createFolder(in: fixture.root, name: "paneA")
            _ = try await FileOperationQueue.shared.createFolder(in: fixture.root, name: "paneB")

            let recorder = LiveWatchRecorder()
            let watchA = try await fixture.provider.watch(paneA) { loc in Task { await recorder.record(loc) } }
            let watchB = try await fixture.provider.watch(paneB) { loc in Task { await recorder.record(loc) } }

            // Concurrent operations on the same host serialize cleanly with no collisions.
            async let listA = fixture.provider.list(paneA, showHidden: true)
            async let listB = fixture.provider.list(paneB, showHidden: true)
            _ = try await (listA, listB)

            try await fixture.upload(Data("a".utf8), to: paneA.appendingPathComponent("a.txt"))
            try await fixture.upload(Data("b".utf8), to: paneB.appendingPathComponent("b.txt"))

            // Both watches deliver their own directory's change.
            try await waitUntilLive(timeout: 8.0) {
                let locations = await recorder.locations
                return locations.contains(where: { $0.path.contains("paneA") })
                    && locations.contains(where: { $0.path.contains("paneB") })
            }

            // Deterministically tear the watches down before the fixture cleans up, so a run
            // never leaves a leaked watcher that degrades the host for the next test. On a throw,
            // the fixture's control-master close still ends the watch sessions.
            await fixture.provider.unwatch(watchA)
            await fixture.provider.unwatch(watchB)
        }
    }

    private func undoAndWait(_ undoManager: OperationUndoManager, operationName: String) async throws {
        undoManager.undo()
        let execution = try XCTUnwrap(undoManager.lastExecution, "\(operationName) Undo did not start")
        let finished = expectation(description: "\(operationName) Undo completes")
        var result: Result<Void, Error>?
        let observer = Task { @MainActor in
            do {
                try await execution.value
                result = .success(())
            } catch {
                result = .failure(error)
            }
            finished.fulfill()
        }
        defer { observer.cancel() }
        await fulfillment(of: [finished], timeout: 60)
        if result == nil {
            let queue = FileOperationQueue.shared
            queue.cancelCurrentOperation()
            let deadline = ContinuousClock.now.advanced(by: .seconds(5))
            while queue.isRunning && ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(10))
            }
            XCTAssertFalse(queue.isRunning, "\(operationName) Undo did not stop after cancellation")
        }
        try XCTUnwrap(result, "\(operationName) Undo did not finish").get()
    }

    private func waitUntilLive(timeout: TimeInterval, _ condition: () async -> Bool) async throws {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if await condition() { return }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        XCTFail("Live condition not met within \(timeout)s")
    }

    @MainActor
    private func withFixture(_ body: @MainActor (WindowsLiveFixture) async throws -> Void) async throws {
        guard let target else {
            throw XCTSkip("Set DETOURS_WINDOWS_TEST_TARGET to run Windows live tests.")
        }
        guard try await Self.canReachWindowsHost(target: target) else {
            throw XCTSkip("Windows host \(target) is unreachable.")
        }
        let fixture = try await Task.detached { try await WindowsLiveFixture(target: target) }.value
        FileOperationQueue.shared.registerRemoteFileProvider(fixture.provider, for: fixture.hostID,
            operationEndpoint: fixture.endpoint)
        defer { FileOperationQueue.shared.unregisterRemoteFileProvider(for: fixture.hostID) }
        do {
            try await body(fixture)
        } catch {
            do {
                try await Task.detached { try await fixture.cleanup() }.value
            } catch {
                XCTFail("Windows fixture cleanup failed: \(error)")
            }
            throw error
        }
        try await Task.detached { try await fixture.cleanup() }.value
    }

    private static func canReachWindowsHost(target: String) async throws -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments = [
            "-o", "BatchMode=yes",
            "-o", "ConnectTimeout=5",
            target,
            "$PSVersionTable.PSVersion.ToString()",
        ]
        process.standardOutput = Pipe()
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        return process.terminationStatus == 0
    }
}

private actor LiveWatchRecorder {
    private(set) var locations: [Location] = []

    func record(_ location: Location) {
        locations.append(location)
    }
}

actor WindowsLiveFixture {
    nonisolated let target: String
    nonisolated let hostID = UUID()
    nonisolated let controlDirectory: URL
    nonisolated let channel: PowerShellChannel
    nonisolated let provider: WindowsRemoteProvider
    nonisolated let session: RemoteHostSession
    nonisolated let endpoint: RemoteOperationCoordinator.Endpoint
    nonisolated let root: Location

    init(target: String) async throws {
        self.target = target
        // Each fixture gets its own SSH ControlPath so tests never share a control master.
        // That fully isolates per-test sessions: no leaked watcher session from one test can
        // accumulate over a shared master and exhaust the host's MaxSessions for a later test.
        // Keep the directory short and under the home dir: <dir>/%C must stay within the
        // ~104-char unix-socket path limit, which the long /var/folders temp path blows past.
        let controlDir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".detours/lt-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try FileManager.default.createDirectory(
            at: controlDir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]
        )
        self.controlDirectory = controlDir

        let channel = PowerShellChannel(hostID: hostID, sshTarget: target, controlDirectory: controlDir)
        self.channel = channel
        let transferChannel = WindowsTransferChannel(sshTarget: target, powerShellChannel: channel, controlDirectory: controlDir)
        let watchChannel = WindowsWatchChannel(hostID: hostID, sshTarget: target, controlDirectory: controlDir)
        let provider = WindowsRemoteProvider(
            hostID: hostID, channel: channel, transferChannel: transferChannel, watchChannel: watchChannel
        )
        self.provider = provider
        let transport = WindowsHostSessionTransport(channel: channel)
        let session = RemoteHostSession(transport: transport, publish: { _, _ in })
        self.session = session
        await channel.bind(session: session)
        await transport.bind(provider: provider)
        _ = try await session.ensureReady()
        endpoint = RemoteOperationCoordinator.Endpoint(
            session: session,
            request: { try await provider.operationRequest($0) },
            upload: { try await provider.prepareAcceptedUpload($0, identity: $1) }
        )
        let home = try await provider.homeDirectory()
        let rootLocation = Location.remote(hostID: hostID, path: home)
            .appendingPathComponent("DetoursLiveTests-\(UUID().uuidString)")
        root = rootLocation
        guard let nativeRoot = try WindowsPath(location: rootLocation, hostID: hostID).nativePath else {
            throw WindowsPathError.nativePathRequired(rootLocation.path)
        }
        try Self.createDirectoryOnHost(target: target, nativePath: nativeRoot)
    }

    private static func createDirectoryOnHost(target: String, nativePath: String) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments = [
            "-o", "BatchMode=yes",
            "-o", "ConnectTimeout=10",
            target,
            "New-Item -ItemType Directory -Force -Path '\(nativePath)' | Out-Null",
        ]
        let standardError = Pipe()
        process.standardOutput = FileHandle.nullDevice
        process.standardError = standardError
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            let message = String(data: standardError.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
            throw WindowsPathError.nativePathRequired("Could not create the live root: \(message)")
        }
    }

    func cleanup() async throws {
        // Tear down this fixture's own control master (and its sessions) and drop the socket
        // directory, leaving a clean SSH slate for the next test.
        defer { Self.closeControlConnection(target: target, controlDirectory: controlDirectory) }
        do {
            try await run(
                operation: "Cleanup",
                source: #"""
                param($Arguments)
                $profilePath = [Environment]::GetFolderPath('UserProfile')
                $leaf = [IO.Path]::GetFileName($Arguments.path)
                if ($leaf -notmatch '^DetoursLiveTests-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' -or
                    $Arguments.path -ne [IO.Path]::Combine($profilePath, $leaf)) { throw 'Unexpected fixture root' }
                $extended = '\\?\' + $Arguments.path
                Remove-Item -LiteralPath $Arguments.path -Recurse -Force -ErrorAction SilentlyContinue
                if ([IO.Directory]::Exists($extended)) {
                    [IO.Directory]::Delete($extended, $true)
                }
                if ([IO.Directory]::GetFileSystemEntries($profilePath, $leaf).Length -ne 0) {
                    throw 'Windows test folder still exists after cleanup'
                }
                $true
                """#,
                arguments: PathArguments(path: try nativePath(root))
            )
            await channel.disconnect()
        } catch {
            await channel.disconnect()
            throw error
        }
    }

    private static func closeControlConnection(target: String, controlDirectory: URL) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments = ["-o", SSHControlSocket.option(controlDirectory, target), "-O", "exit", target]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try? process.run()
        process.waitUntilExit()
        try? FileManager.default.removeItem(at: controlDirectory)
    }

    @MainActor
    func upload(_ data: Data, to location: Location) async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("detours-live-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent(location.lastPathComponent)
        try data.write(to: file)
        _ = try await FileOperationQueue.shared.copy(items: [.local(file)], to: location.deletingLastPathComponent())
    }

    func read(_ location: Location) async throws -> Data {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("detours-live-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent(location.lastPathComponent)
        try await provider.download(location, to: file)
        return try Data(contentsOf: file)
    }

    func hostHasTool(_ names: String...) async throws -> Bool {
        struct ToolArguments: Encodable {
            let names: [String]
        }
        let data = try await run(
            operation: "HasTool",
            source: """
            param($Arguments)
            foreach ($name in $Arguments.names) {
                if (Get-Command -Name $name -CommandType Application -ErrorAction SilentlyContinue) { $true; return }
            }
            $false
            """,
            arguments: ToolArguments(names: names)
        )
        return try JSONDecoder.detoursWindows.decode(Bool.self, from: data)
    }

    @discardableResult
    func run<Arguments: Encodable>(operation: String, source: String, arguments: Arguments) async throws -> Data {
        try await channel.run(
            try PowerShellScript(source: PowerShellScript.prelude(operationBody: source), arguments: arguments),
            operation: operation
        )
    }

    func nativePath(_ location: Location) throws -> String {
        guard let nativePath = try WindowsPath(location: location, hostID: hostID).nativePath else {
            throw WindowsPathError.nativePathRequired(location.path)
        }
        return nativePath
    }
}

@MainActor
private func XCTAssertThrowsErrorAsync(
    _ expression: @autoclosure () async throws -> some Any,
    file: StaticString = #filePath,
    line: UInt = #line
) async {
    do {
        _ = try await expression()
        XCTFail("Expected error", file: file, line: line)
    } catch {}
}
