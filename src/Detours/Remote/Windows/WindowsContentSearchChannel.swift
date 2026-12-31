import DetoursProcess
import Foundation

struct WindowsContentSearchChannel: Sendable {
    let target: String
    let control: URL
    let channel: PowerShellChannel
    let transfer: WindowsTransferChannel
    let tools: URL
    var dispatcher = WindowsContentSearchScripts.dispatcher

    private struct Request: Encodable {
        let token: UUID
        let root: String
        let query: String
        let hidden: Bool
        let source: String
    }

    private struct Frame: Decodable {
        let pid: Int?
        let needsReader: Bool?
        let error: String?
        let done: Bool?
        let events: [ContentSearchEvent]?
    }

    func search(_ request: FolderSearchRequest, hostID: UUID) -> FolderSearchStream {
        FolderSearchStream { continuation in
            let stop = WindowsSearchStop(channel: self)
            let task = Task {
                do {
                    let lifetime = try await channel.acquireLifetime(.reader)
                    defer { lifetime?.release() }
                    let generation = try await channel.readyForAuxiliaryRequest()
                    let path = try WindowsPath(location: request.root, hostID: hostID)
                    guard let root = path.nativePath else { throw WindowsPathError.nativePathRequired(path.remotePath) }
                    try Task.checkCancellation()
                    let worker = PowerShellProcessTransport(sshTarget: target, controlDirectory: control, hostTrust: SSHHostTrust(),
                                                            executionMode: .persistent, responseTimeout: .seconds(30))
                    await stop.start(worker)
                    try await worker.start(dispatcherBase64: dispatcher)
                    let arguments = Request(token: stop.token, root: root, query: request.query, hidden: request.includeHidden,
                                            source: WindowsContentSearchScripts.engine)
                    try await worker.sendFrame(RPCStreamHandler.encodeFrame(JSONEncoder().encode(arguments)))
                    while true {
                        let data = try await worker.readFrame()
                        let frame = try JSONDecoder().decode(Frame.self, from: data)
                        if let pid = frame.pid { await stop.acknowledge(pid) }
                        if let error = frame.error { throw RemoteFileProviderError.invalidResponse(error) }
                        if frame.needsReader == true {
                            let folder: String
                            do { folder = try await prepareReader() } catch {
                                try Task.checkCancellation()
                                NSLog("Detours could not install the Windows PDF reader")
                                folder = ""
                            }
                            let reply = try JSONEncoder().encode(["folder": folder])
                            try await worker.sendFrame(RPCStreamHandler.encodeFrame(reply))
                        }
                        if let events = frame.events {
                            try await channel.validateAuxiliaryRequest(generation: generation)
                            continuation.yield(events.map(request.event))
                        }
                        if frame.done == true { break }
                    }
                    await stop.finish()
                    continuation.finish()
                } catch {
                    await stop.cancel()
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { reason in
                guard case .cancelled = reason else { return }
                Task {
                    await stop.cancel()
                    task.cancel()
                }
            }
        }
    }

    private func prepareReader() async throws -> String {
        let executable = tools.appendingPathComponent("pdftotext.exe")
        let archive = tools.appendingPathComponent("poppler-data.zip")
        let exeHash = try ServerDeployer.sha256Hex(of: executable)
        let zipHash = try ServerDeployer.sha256Hex(of: archive)
        let args = ["exe": exeHash, "zip": zipHash, "id": UUID().uuidString]
        do {
            let probe = try PowerShellScript(source: WindowsContentSearchScripts.prepare, arguments: args)
            let response = try await channel.runIndependent(probe, operation: "CheckPDFReader")
            let info = try JSONDecoder().decode([String: String].self, from: response)
            guard let folder = info["folder"] else { throw CocoaError(.fileReadUnknown) }
            if let stage = info["stage"] {
                try await transfer.stageSearchTool(executable, destination: stage + "\\pdftotext.exe")
                try await transfer.stageSearchTool(archive, destination: stage + "\\poppler-data.zip")
                let install = try PowerShellScript(source: WindowsContentSearchScripts.install, arguments: args)
                _ = try await channel.runIndependent(install, operation: "InstallPDFReader")
            }
            return folder
        } catch {
            // The upload task may already be cancelled. Send cleanup independently.
            await Task {
                do {
                    let cleanup = try PowerShellScript(source: WindowsContentSearchScripts.discardStage, arguments: args)
                    _ = try await channel.runIndependent(cleanup, operation: "DiscardPDFReaderStage")
                } catch { NSLog("Detours could not clear the Windows reader staging folder") }
            }.value
            throw error
        }
    }
}

actor WindowsSearchStop {
    nonisolated let token = UUID()
    private let channel: WindowsContentSearchChannel
    private var worker: (any PowerShellChannelTransport)?
    private var pid: Int?
    private var finished = false
    private var stopping = false

    init(channel: WindowsContentSearchChannel) { self.channel = channel }
    func start(_ worker: any PowerShellChannelTransport) { self.worker = worker }
    func acknowledge(_ pid: Int) { self.pid = pid }
    func finish() async {
        finished = true
        await worker?.stop()
    }

    func cancel() async {
        guard !finished, !stopping, let worker else { return }
        stopping = true
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while pid == nil && !finished && ContinuousClock.now < deadline && !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(50))
        }
        if finished { return }
        var stopped = false
        if let pid {
            stopped = await WindowsRemoteProcessKiller.stop(
                pid: pid, sshTarget: channel.target, controlDirectory: channel.control,
                hostTrust: SSHHostTrust(), includingChildren: true
            )
        }
        if !stopped {
            do {
                let script = try PowerShellScript(source: WindowsContentSearchScripts.stop, arguments: ["token": token.uuidString])
                _ = try await channel.channel.runIndependent(script, operation: "StopContentSearch")
            } catch { NSLog("Detours could not signal the Windows search") }
        }
        await worker.stop()
        finished = true
    }
}
