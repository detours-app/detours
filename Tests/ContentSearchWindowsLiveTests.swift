import XCTest
import DetoursProcess
@testable import Detours

final class ContentSearchWindowsLiveTests: XCTestCase {
    private func fixture(_ body: (WindowsLiveFixture, WindowsContentSearchChannel) async throws -> Void) async throws {
        let host = try await WindowsLiveFixture(target: "detours-windows")
        let transfer = WindowsTransferChannel(sshTarget: host.target, powerShellChannel: host.channel, controlDirectory: host.controlDirectory)
        let channel = WindowsContentSearchChannel(target: host.target, control: host.controlDirectory, channel: host.channel,
                                                  transfer: transfer, tools: ContentExamples.bundle)
        do {
            try await body(host, channel)
        } catch {
            try await host.cleanup()
            throw error
        }
        try await host.cleanup()
    }

    func testReaderRepairAndCloudFiles() async throws {
        try await fixture { host, channel in
            let root = try await host.nativePath(host.root)
            let exe = channel.tools.appendingPathComponent("pdftotext.exe")
            let zip = channel.tools.appendingPathComponent("poppler-data.zip")
            let arguments = ["root": root, "id": UUID().uuidString, "exe": try ServerDeployer.sha256Hex(of: exe),
                             "zip": try ServerDeployer.sha256Hex(of: zip)]
            func run(_ source: String) async throws -> Data {
                let isolated = source.replacingOccurrences(of: "$env:USERPROFILE", with: "$Arguments.root")
                return try await host.run(operation: "ReaderRepair", source: isolated, arguments: arguments)
            }
            func prepare() async throws -> [String: String] {
                let reply = try await run(WindowsContentSearchScripts.prepare)
                return try JSONDecoder().decode([String: String].self, from: reply)
            }
            let initial = try await prepare()
            let folder = try XCTUnwrap(initial["folder"])
            let stage = try XCTUnwrap(initial["stage"])
            try await channel.transfer.stageSearchTool(exe, destination: stage + "\\pdftotext.exe")
            _ = try await run(WindowsContentSearchScripts.discardStage)
            let exists = try await host.run(operation: "CheckStage", source: "param($Arguments)\nTest-Path -LiteralPath $Arguments.path",
                                            arguments: ["path": stage])
            XCTAssertFalse(try JSONDecoder().decode(Bool.self, from: exists))
            _ = try await host.run(operation: "DamageFixture", source: #"""
            param($Arguments)
            [IO.Directory]::CreateDirectory($Arguments.path) | Out-Null
            [IO.File]::WriteAllText("$($Arguments.path)\pdftotext.exe","incomplete")
            $true
            """#, arguments: ["path": folder])
            let damaged = try await prepare()
            XCTAssertEqual(damaged["stage"], stage)
            try await channel.transfer.stageSearchTool(exe, destination: stage + "\\pdftotext.exe")
            try await channel.transfer.stageSearchTool(zip, destination: stage + "\\poppler-data.zip")
            _ = try await run(WindowsContentSearchScripts.install)
            let repaired = try await prepare()
            XCTAssertEqual(repaired, ["folder": folder])
            let result = try await host.run(operation: "CloudAttributes", source: #"""
            param($Arguments)
            Add-Type -TypeDefinition $Arguments.source -ReferencedAssemblies System,System.Core,System.Xml,System.IO.Compression,System.Web.Extensions,System.Xml.Linq
            $tag = [Convert]::ToUInt32('9000101A',16)
            $link = [Convert]::ToUInt32('A000000C',16)
            [DetoursSearch]::CloudState(0x400,$tag)
            [DetoursSearch]::CloudState(0x401400,$tag)
            [DetoursSearch]::CloudState(0x400,$link)
            """#, arguments: ["source": WindowsContentSearchScripts.engine])
            XCTAssertEqual(try JSONDecoder().decode([String].self, from: result), ["local", "offline", "link"])
        }
    }

    func testJunctionRoot() async throws {
        try await fixture { host, channel in
            let root = try await host.nativePath(host.root)
            _ = try await host.run(operation: "JunctionFixture", source: #"""
            param($Arguments)
            $dir = [IO.Directory]::CreateDirectory("$($Arguments.root)\real").FullName
            $other = [IO.Directory]::CreateDirectory("$($Arguments.root)\other").FullName
            [IO.File]::WriteAllText("$dir\note","needle")
            [IO.File]::WriteAllText("$other\excluded","needle")
            New-Item -ItemType Junction -Path "$dir\nested" -Target $other | Out-Null
            New-Item -ItemType Junction -Path "$($Arguments.root)\current" -Target $dir | Out-Null
            $true
            """#, arguments: ["root": root])
            let folder = host.root.appendingPathComponent("current")
            let request = FolderSearchRequest(root: folder, query: "needle", includeHidden: false)
            var matches = [Location]()
            for try await batch in channel.search(request, hostID: host.hostID) {
                matches += batch.compactMap(\.location)
            }
            XCTAssertEqual(matches, [folder.appendingPathComponent("note")])
        }
    }

    func testFirstTextMatchArrivesBeforePDFSetup() async throws {
        try await fixture { host, base in
            let root = try await host.nativePath(host.root)
            _ = try await host.run(operation: "FirstHit", source: #"""
            param($Arguments)
            [IO.File]::WriteAllText("$($Arguments.root)\example.txt","needle")
            [IO.File]::WriteAllText("$($Arguments.root)\sample.pdf","unreadable")
            $true
            """#, arguments: ["root": root])
            var channel = base
            channel.dispatcher = WindowsContentSearchScripts.script.replacingOccurrences(
                of: #"Write-Frame '{"needsReader":true}'"#,
                with: #"Write-Frame '{"error":"Reader requested"}'; return"#
            ).utf16LittleEndianData.base64EncodedString()
            let request = FolderSearchRequest(root: host.root, query: "needle", includeHidden: false)
            var matches = 0
            do {
                for try await batch in channel.search(request, hostID: host.hostID) {
                    matches += batch.filter { $0.event.match != nil }.count
                }
                XCTFail("No PDF reader request")
            } catch {
                XCTAssertTrue(error.localizedDescription.contains("Reader requested"), error.localizedDescription)
            }
            XCTAssertEqual(matches, 1)
        }
    }

    func testWindowsHostMatchesFixture() async throws {
        try await fixture { host, channel in
            let source = ContentExamples.folder.appendingPathComponent("files")
            let root = try await host.nativePath(host.root)
            let initial = try await host.run(operation: "ReaderState", source: #"""
            param($Arguments)
            [IO.Directory]::CreateDirectory((Join-Path $Arguments.root 'node_modules')) | Out-Null
            Test-Path -LiteralPath (Join-Path $env:USERPROFILE '.detours-tools')
            """#, arguments: ["root": root])
            print("RESULT tools present before search \(String(data: initial, encoding: .utf8) ?? "unknown")")
            for file in try FileManager.default.contentsOfDirectory(at: source, includingPropertiesForKeys: nil) {
                let relative = file.lastPathComponent == "node_modules" ? "node_modules/ignored" : file.lastPathComponent
                try await channel.transfer.stageSearchTool(source.appendingPathComponent(relative),
                                                           destination: root + "\\" + relative.replacingOccurrences(of: "/", with: "\\"))
            }
            try await ContentExamples.compare { query in
                let request = FolderSearchRequest(root: host.root, query: query, includeHidden: false)
                var events = [ContentSearchEvent]()
                for try await batch in channel.search(request, hostID: host.hostID) {
                    events += batch.map(\.event)
                }
                print("RESULT received \(events.count) events")
                return events
            }
        }
    }

    func testCancelEndsRemoteProcess() async throws {
        try await fixture { host, base in
            let root = try await host.nativePath(host.root)
            try await base.transfer.stageSearchTool(ContentExamples.folder.appendingPathComponent("files/kündung.pdf"), destination: root + "\\sample.pdf")
            _ = try await host.run(operation: "PDFCopies", source: #"""
            param($Arguments)
            1..250 | ForEach-Object { [IO.File]::Copy("$($Arguments.root)\sample.pdf","$($Arguments.root)\$_.pdf") }
            $true
            """#, arguments: ["root": root])
            for mode in ["before", "after", "withheld", "pdf"] {
                print("RESULT checking cancellation \(mode)")
                var channel = base
                let ack = "Write-Frame (@{pid = $PID} | ConvertTo-Json -Compress)"
                let marker = root + "\\" + mode + ".pid"
                let record = "[IO.File]::WriteAllText((Join-Path $request.root '\(mode).pid'),[string]$PID)\n"
                var script = WindowsContentSearchScripts.script.replacingOccurrences(of: ack, with: record +
                    (mode == "before" ? "Start-Sleep -Seconds 3\n" : "") + (mode == "withheld" ? "" : ack))
                if mode == "after" { script = script.replacingOccurrences(of: ack, with: ack + "\nStart-Sleep -Seconds 3") }
                channel.dispatcher = script.utf16LittleEndianData.base64EncodedString()
                let task = Task {
                    let request = FolderSearchRequest(root: host.root, query: "notice period", includeHidden: false)
                    for try await _ in channel.search(request, hostID: host.hostID) { try Task.checkCancellation() }
                }
                do {
                    try await self.wait(host, marker, mode == "pdf" ? "pdf" : "running")
                    task.cancel()
                    _ = await task.result
                    try await self.wait(host, marker, "stopped")
                } catch {
                    task.cancel()
                    _ = await task.result
                    throw error
                }
            }
        }
    }

    private func wait(_ host: WindowsLiveFixture, _ marker: String, _ expected: String) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(25))
        repeat {
            let data = try await host.run(operation: "CheckSearchProcess", source: #"""
            param($Arguments)
            if (!(Test-Path -LiteralPath $Arguments.marker)) { 'pending'; return }
            $searchID = [int][IO.File]::ReadAllText($Arguments.marker)
            $child = Get-Process -Name pdftotext -ErrorAction SilentlyContinue
            if ($child) { 'pdf' }
            elseif (Get-Process -Id $searchID -ErrorAction SilentlyContinue) { 'running' }
            else { 'stopped' }
            """#, arguments: ["marker": marker])
            if try JSONDecoder().decode(String.self, from: data) == expected { return }
            try await Task.sleep(for: .milliseconds(100))
        } while ContinuousClock.now < deadline
        throw RemoteProcessWorkerError.timedOut
    }
}

extension ContentSearchWindowsLiveTests {
    func testReaderPerformance() async throws {
        try await fixture { host, _ in
            let root = try await host.nativePath(host.root)
            let setup = #"""
            param($Arguments)
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $dir = $Arguments.root
            foreach ($kind in 'ascii','german','sheet') {
                $folder = [IO.Directory]::CreateDirectory("$dir\$kind").FullName
                if ($kind -eq 'sheet') { continue }
                $row = "2026-12-29 14:03:22 INFO worker[4182] Task finished, invoice 20417 sent to customer, 200 OK in 38 ms`n"
                if ($kind -eq 'german') { $row = "2026-12-29 14:03:22 INFO worker[4182] Rechnung 20417 für Zürich geprüft und an Kunden verschickt, 38 ms`n" }
                $writer = [IO.StreamWriter]::new("$folder\sample.log",$false,[Text.UTF8Encoding]::new($false))
                $block = $row * 10000
                while ($writer.BaseStream.Position -lt 100MB) { $writer.Write($block) }
                $writer.WriteLine("the Notice Period, KÜNDIGUNG in three months")
                $writer.Dispose()
            }
            [IO.Directory]::CreateDirectory("$dir\parts\xl\_rels") | Out-Null
            [IO.Directory]::CreateDirectory("$dir\parts\xl\worksheets") | Out-Null
            [IO.File]::WriteAllText("$dir\parts\xl\workbook.xml",'<workbook xmlns:r="urn:r"><sheet name="Test" r:id="a"/></workbook>')
            [IO.File]::WriteAllText("$dir\parts\xl\_rels\workbook.xml.rels",'<Relationship Id="a" Target="worksheets/sheet1.xml"/>')
            $writer = [IO.StreamWriter]::new("$dir\parts\xl\worksheets\sheet1.xml")
            $writer.Write('<worksheet>')
            $block = '<row><c t="inlineStr"><is><t>Rechnung für Zürich geprüft</t></is></c></row>' * 1000
            while ($writer.BaseStream.Position -lt 30MB) { $writer.Write($block) }
            $writer.Write('<row><c t="inlineStr"><is><t>notice period</t></is></c></row></worksheet>')
            $writer.Dispose()
            Add-Type -AssemblyName System.IO.Compression
            $zip = [IO.Compression.ZipFile]::Open("$dir\sheet\sample.xlsx",[IO.Compression.ZipArchiveMode]::Create)
            try {
                foreach ($name in 'xl/workbook.xml','xl/_rels/workbook.xml.rels','xl/worksheets/sheet1.xml') {
                    [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,"$dir/parts/$name",$name) | Out-Null
                }
            } finally { $zip.Dispose() }
            $true
            """#
            _ = try await host.run(operation: "CreateSearchExamples", source: setup, arguments: ["root": root])
            let measure = #"""
            param($Arguments)
            Add-Type -TypeDefinition $Arguments.code -ReferencedAssemblies System,System.Core,System.Xml,System.IO.Compression,System.Web.Extensions
            $watch = [Diagnostics.Stopwatch]::StartNew()
            $null = [DetoursSearch]::Run($Arguments.root,$Arguments.phrase,$false,"$($Arguments.root)\stop")
            $watch.Stop()
            @($watch.ElapsedMilliseconds,[Diagnostics.Process]::GetCurrentProcess().PeakWorkingSet64)
            """#
            for kind in ["ascii", "german", "sheet"] {
                for query in kind == "sheet" ? ["notice period"] : ["notice period", "kündigung"] {
                    let source = WindowsContentSearchScripts.engine.replacingOccurrences(of: "Console.OpenStandardOutput()", with: "Stream.Null")
                        .replacingOccurrences(of: "if (!search.cancelled) search.Flush();", with: "if(search.matched!=1) throw new IOException(); search.Flush();")
                    let script = try PowerShellScript(source: measure, arguments: ["code": source, "root": root + "\\" + kind, "phrase": query])
                    let worker = PowerShellProcessTransport(sshTarget: host.target, controlDirectory: host.controlDirectory, hostTrust: SSHHostTrust(), executionMode: .oneShot, responseTimeout: .seconds(120))
                    let data = try await PowerShellChannel(transport: worker).run(script, operation: "MeasureContentReader")
                    let numbers = try JSONDecoder().decode([Int].self, from: data)
                    print("RESULT \(kind) \(query) ms and peak bytes \(numbers)")
                    XCTAssertEqual(numbers.count, 2)
                }
            }
        }
    }
}
