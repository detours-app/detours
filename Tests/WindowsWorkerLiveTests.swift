import Foundation
import RemoteOperationSupport
import XCTest
@testable import Detours

final class WindowsWorkerLiveTests: XCTestCase {
    private struct Reply: Decodable {
        let pid: Int
        let memory: Int
        let text: String
    }

    private func channel() throws -> (PowerShellChannel, URL) {
        let control = URL(fileURLWithPath: "/tmp/w-" + UUID().uuidString.prefix(8))
        try FileManager.default.createDirectory(at: control, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        return (PowerShellChannel(hostID: UUID(), sshTarget: "detours-windows", controlDirectory: control), control)
    }

    private func external(_ script: String, channel: PowerShellChannel) async throws -> Data {
        try await channel.runIndependent(PowerShellScript(source: script), operation: "CheckWorker")
    }

    func testSeveralWindowsWatchesEndTogether() async throws {
        let (inspector, directory) = try channel()
        let host = UUID()
        let watches = WindowsWatchChannel(hostID: host, sshTarget: "detours-windows", controlDirectory: directory)
        do {
            for _ in 0..<3 {
                _ = try await watches.watch(.remote(hostID: host, path: "/C:"), nativePath: "C:\\") { _ in }
            }
            let pids = await watches.workerPIDsForTesting()
            XCTAssertEqual(Set(pids).count, 3)
            let start = ContinuousClock.now
            await watches.invalidateWorkers()
            let elapsed = start.duration(to: .now)
            print("RESULT three watchers stopped in \(elapsed)")
            XCTAssertLessThan(elapsed, .seconds(2))
            let ids = pids.map(String.init).joined(separator: ",")
            let gone = try await external("-not [bool](Get-Process -Id \(ids) -ErrorAction SilentlyContinue)", channel: inspector)
            XCTAssertEqual(String(bytes: gone, encoding: .utf8), "true")
            await watches.stop()
            await inspector.disconnect()
            try FileManager.default.removeItem(at: directory)
        } catch {
            await watches.stop()
            await inspector.disconnect()
            try FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    func testWatcherExitsWhenItsPipeClosesWithoutAStopCommand() async throws {
        struct Ack: Decodable { let pid: Int }
        let (inspector, directory) = try channel()
        let pipe = PowerShellProcessTransport(sshTarget: "detours-windows", controlDirectory: directory,
                                              hostTrust: SSHHostTrust(), executionMode: .persistent)
        do {
            try await pipe.start(dispatcherBase64: WindowsWatchChannel.dispatcherBase64)
            let registration = ["path": "C:\\", "watchID": UUID().uuidString, "id": "1"]
            try await pipe.sendFrame(RPCStreamHandler.encodeFrame(JSONEncoder().encode(registration)))
            let ack = try JSONDecoder().decode(Ack.self, from: await pipe.readFrame())
            await pipe.stop()
            let gone = try await external("-not [bool](Get-Process -Id \(ack.pid) -ErrorAction SilentlyContinue)", channel: inspector)
            XCTAssertEqual(String(bytes: gone, encoding: .utf8), "true")
            await inspector.disconnect()
            try FileManager.default.removeItem(at: directory)
        } catch {
            await pipe.stop()
            await inspector.disconnect()
            try FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    func testQuickOpenCancellationEndsTheRemoteWalk() async throws {
        let (client, directory) = try channel()
        do {
            let data = try await client.run(PowerShellScript(source: "$PID"), operation: "Identify")
            let pid = try JSONDecoder().decode(Int.self, from: data)
            let source = WindowsFindScripts.find
                .replacingOccurrences(of: "$activePath = $Arguments.root", with: "$activePath = $env:TEMP")
                .replacingOccurrences(
                    of: "$directory = $stack.Pop()", with: "$directory = $stack.Pop(); Start-Sleep -Seconds 15"
                )
            XCTAssertNotEqual(source, WindowsFindScripts.find)
            let script = try PowerShellScript(source: source, arguments: ["root": "C:\\", "query": "unused", "cap": "1"])
            let task = Task { try await client.run(script, operation: "Find") }
            while await client.inFlightOperationCountForTesting() == 0 { await Task.yield() }
            try await Task.sleep(for: .milliseconds(200))
            let start = ContinuousClock.now
            task.cancel()
            do {
                _ = try await task.value
                XCTFail("Cancelled walk returned results")
            } catch is CancellationError {}
            let elapsed = start.duration(to: .now)
            print("RESULT Quick Open cancellation in \(elapsed)")
            XCTAssertLessThan(elapsed, .seconds(2))
            let gone = try await external("-not [bool](Get-Process -Id \(pid) -ErrorAction SilentlyContinue)", channel: client)
            XCTAssertEqual(String(bytes: gone, encoding: .utf8), "true")
            await client.disconnect()
            try FileManager.default.removeItem(at: directory)
        } catch {
            await client.disconnect()
            try FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    func testIdleWorkerDeathBeforeNextRequest() async throws {
        let (client, directory) = try channel()
        do {
            let first = try await client.run(PowerShellScript(source: "$PID"), operation: "PID")
            let pid = try JSONDecoder().decode(Int.self, from: first)
            _ = try await external("Stop-Process -Id \(pid) -Force; $true", channel: client)
            let second = try await client.run(PowerShellScript(source: "$PID"), operation: "PID")
            XCTAssertNotEqual(first, second)
            await client.disconnect()
            try FileManager.default.removeItem(at: directory)
        } catch {
            await client.disconnect()
            try FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    func testRapidListings() async throws {
        let (client, directory) = try channel()
        let id = UUID()
        let provider = WindowsRemoteProvider(hostID: id, sshTarget: "detours-windows", channel: client)
        do {
            let home = try await provider.homeDirectory()
            let root = Location.remote(hostID: id, path: home)
            let slow = try PowerShellScript(source: WindowsRemoteProvider.listScript.replacingOccurrences(
                of: "Get-ChildItem", with: "Start-Sleep -Milliseconds 50\nGet-ChildItem"),
                arguments: PathArguments(path: WindowsPath(remotePath: home).nativePath ?? "", showHidden: false))
            let before = try await client.run(PowerShellScript(source: "$PID"), operation: "PID")
            let start = ContinuousClock.now
            for _ in 0..<10 {
                let old = Task { try await client.run(slow, operation: "List") }
                try await Task.sleep(for: .milliseconds(15))
                old.cancel()
                do { _ = try await old.value; XCTFail("Cancelled listing returned") } catch is CancellationError {}
                let entries = try await provider.list(root, showHidden: false)
                XCTAssertFalse(entries.isEmpty)
            }
            let elapsed = start.duration(to: .now)
            let after = try await client.run(PowerShellScript(source: "$PID"), operation: "PID")
            XCTAssertEqual(before, after)
            print("W12 ten rapid listings \(elapsed), reused \(before == after)")
            await client.disconnect()
            try FileManager.default.removeItem(at: directory)
        } catch {
            await client.disconnect()
            try FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    func testFiveHundredFramesAndRetirement() async throws {
        let (client, directory) = try channel()
        do {
            var samples: [Int] = []
            var pids = Set<Int>()
            for index in 1...500 {
                let size = index.isMultiple(of: 50) ? 1_048_576 : 1 << (index % 15)
                let text = String(repeating: "x", count: size) + String(index)
                let script = try PowerShellScript(source: """
                    param($Arguments)
                    @{pid=$PID; memory=[Diagnostics.Process]::GetCurrentProcess().WorkingSet64; text=$Arguments.text}
                    """, arguments: ["text": text])
                let data = try await client.run(script, operation: "Echo")
                let reply = try JSONDecoder().decode(Reply.self, from: data)
                XCTAssertTrue(reply.text == text, "Wrong reply at \(index)")
                pids.insert(reply.pid)
                samples.append(reply.memory)
            }
            print("Worker RSS bytes first, every 50, peak", samples[0], stride(from: 49, to: 500, by: 50).map { samples[$0] }, samples.max() ?? 0)
            XCTAssertEqual(pids.count, 1)
            let pid = try XCTUnwrap(pids.first)
            try await verifyFailure(client, pid: pid)
            try await verifyRetirement(client)
            await client.disconnect()
            try FileManager.default.removeItem(at: directory)
        } catch {
            await client.disconnect()
            try FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    private func verifyFailure(_ client: PowerShellChannel, pid: Int) async throws {
        let name = "detours-codex-" + UUID().uuidString
        let setup = """
            $folder = Join-Path $env:USERPROFILE '\(name)'
            $path = Join-Path $folder 'held.txt'
            """
        do {
            _ = try await client.run(PowerShellScript(source: setup + """

                [IO.Directory]::CreateDirectory($folder) | Out-Null
                Set-Location -LiteralPath $folder
                $global:held = [IO.File]::Open($path,'CreateNew','ReadWrite','None')
                throw 'Deliberate failure'
                """), operation: "Fail")
            XCTFail("Unexpected success")
        } catch PowerShellChannelError.remoteError(let message) {
            XCTAssertTrue(message.contains("Deliberate failure"))
        }
        let checked = try await external(setup + """

            if (Get-Process -Id \(pid) -ErrorAction SilentlyContinue) { throw 'Failed worker survived' }
            $moved = Join-Path $folder 'moved.txt'
            [IO.File]::Move($path,$moved)
            [IO.File]::Delete($moved)
            [IO.Directory]::Delete($folder)
            $true
            """, channel: client)
        XCTAssertEqual(String(bytes: checked, encoding: .utf8), "true")
    }

    private func verifyRetirement(_ client: PowerShellChannel) async throws {
        let (inspector, directory) = try channel()
        do {
            for mode in ["cancel", "loss", "quit"] {
                let data = try await client.run(PowerShellScript(source: "$PID"), operation: "Identify")
                let pid = try JSONDecoder().decode(Int.self, from: data)
                let task = Task {
                    try await client.run(PowerShellScript(source: "Start-Sleep -Seconds 30"), operation: "Block")
                }
                while await client.inFlightOperationCountForTesting() == 0 { await Task.yield() }
                try await Task.sleep(for: .milliseconds(100))
                switch mode {
                case "cancel": task.cancel()
                case "loss": await client.interruptForUITest()
                default: await client.disconnect()
                }
                do { _ = try await task.value; XCTFail("Blocked request succeeded") } catch {}
                let gone = try await external("-not [bool](Get-Process -Id \(pid) -ErrorAction SilentlyContinue)", channel: inspector)
                XCTAssertEqual(String(bytes: gone, encoding: .utf8), "true", mode)
            }
            await inspector.disconnect()
            try FileManager.default.removeItem(at: directory)
        } catch {
            await inspector.disconnect()
            try FileManager.default.removeItem(at: directory)
            throw error
        }
    }
}
