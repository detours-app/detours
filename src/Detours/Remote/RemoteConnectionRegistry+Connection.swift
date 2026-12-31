import Foundation

extension RemoteConnectionRegistry {
    func createRemoteSession(for host: RemoteHost, owner: UUID) async throws -> RemoteConnectionResources {
        do {
            if let delay = UITestEnvironment.realRemoteConnectionDelay { try await Task.sleep(for: delay) }
            let kind = await RemoteHostKindProbe(client: SSHRemoteHostKindProbeClient(sshTarget: host.sshTarget)).resolve(cachedKind: host.kind)
            try Task.checkCancellation()
            if host.kind != kind { await RemoteHostStore.shared.updateKind(id: host.id, kind: kind) }
            let directory = SSHControlSocket.directory(for: host, in: controlDirectory)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
            let socket = SSHControlSocket(directory: directory, target: host.sshTarget)
            try socket.recordOwner()
            trackControlSocket(socket)
            let route = RemoteConnectionRoute(kind: kind)
            let resources: RemoteConnectionResources
            if route.usesWindowsProvider {
                resources = try await createWindowsSession(for: host, owner: owner, controlDirectory: directory)
            } else {
                guard route.deploysHelper else { throw RemoteFileProviderError.invalidResponse("Unsupported server kind.") }
                resources = try await createUnixSession(for: host, owner: owner, controlDirectory: directory)
            }
            return resources
        } catch {
            await failOpening(hostID: host.id, owner: owner, error: error)
            throw error
        }
    }

    private func createWindowsSession(for host: RemoteHost, owner: UUID, controlDirectory: URL) async throws -> RemoteConnectionResources {
        let channel = PowerShellChannel(hostID: host.id, sshTarget: host.sshTarget, controlDirectory: controlDirectory)
        let transport = WindowsHostSessionTransport(channel: channel)
        let session = RemoteHostSession(transport: transport) { state, generation in
            await RemoteConnectionStateStore.shared.setState(state, for: host.id, owner: owner, generation: generation)
        }
        await channel.bind(session: session)
        let transfer = WindowsTransferChannel(sshTarget: host.sshTarget, powerShellChannel: channel, controlDirectory: controlDirectory)
        let provider = WindowsRemoteProvider(hostID: host.id, channel: channel,
            transferChannel: transfer,
            watchChannel: WindowsWatchChannel(hostID: host.id, sshTarget: host.sshTarget, controlDirectory: controlDirectory),
            contentChannel: WindowsContentSearchChannel(target: host.sshTarget, control: controlDirectory, channel: channel,
                                                       transfer: transfer, tools: detoursServerBinaryDirectoryURL()))
        await transport.bind(provider: provider)
        try await registerSession(session, owner: owner, windowsChannel: channel,
            onDisconnect: { await provider.stopWatching() }, for: host.id)
        _ = try await session.ensureReady()
        let initialPath = try await provider.homeDirectory()
        _ = try await provider.list(.remote(hostID: host.id, path: initialPath), showHidden: false)
        return RemoteConnectionResources(provider: provider, homePath: initialPath, session: session)
    }

    private func createUnixSession(for host: RemoteHost, owner: UUID, controlDirectory: URL) async throws -> RemoteConnectionResources {
        let deploymentClient = SSHServerDeploymentClient(sshTarget: host.sshTarget)
        let deployer = ServerDeployer(client: deploymentClient, bundledBinaryDirectoryURL: detoursServerBinaryDirectoryURL())
        _ = try await deployer.deployIfNeeded(includeReaders: false)
        try Task.checkCancellation()
        let connection = SSHConnection(configuration: SSHConnectionConfiguration(hostID: host.id, sshTarget: host.sshTarget), controlDirectory: controlDirectory)
        let rawClient = SSHRemoteRPCClient(connection: connection)
        let client = RemoteSessionRPCClient(connection: connection, client: rawClient)
        let session = RemoteHostSession(transport: client) { state, generation in
            await RemoteConnectionStateStore.shared.setState(state, for: host.id, owner: owner, generation: generation)
        }
        let watcher = RemoteWatcherClient(hostID: host.id, rpcClient: client, session: session)
        await client.bind(session: session, watcher: watcher)
        await rawClient.setEventHandler { [weak watcher] envelope in Task { await watcher?.receive(envelope) } }
        let search = RemoteSearchChannel(sshTarget: host.sshTarget, controlDirectory: controlDirectory, session: session)
        let provider = RemoteFileProvider(hostID: host.id, rpcClient: client,
            transferChannel: RemoteTransferChannel(sshTarget: host.sshTarget, controlDirectory: controlDirectory, session: session), watcherClient: watcher,
            searchChannel: search)
        try await registerSession(session, owner: owner, for: host.id)
        _ = try await session.ensureReady()
        let initialPath = try await remoteHomeDirectory(sshTarget: host.sshTarget)
        do {
            _ = try await provider.list(.remote(hostID: host.id, path: initialPath), showHidden: false)
        } catch RemoteFileProviderError.notFound {
            throw RemoteHostSessionError.failed(.missingHome(initialPath))
        }
        await search.prepareReaders(deployer)
        return RemoteConnectionResources(provider: provider, homePath: initialPath, session: session)
    }

    /// Asks the host where the user's home directory is.
    ///
    /// Waiting on the ssh process runs on a dispatch queue rather than a Swift
    /// concurrency executor: every saved host is warmed at launch, so several of
    /// these waits overlap, and a slow host must not spend the concurrency
    /// pool's fixed thread budget.
    private func remoteHomeDirectory(sshTarget: String) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    let probe = RemoteHomeDirectoryProbe(sshTarget: sshTarget)
                    try probe.prepare()
                    let process = Process()
                    process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
                    process.arguments = probe.arguments()
                    let outputPipe = Pipe()
                    let errorPipe = Pipe()
                    process.standardOutput = outputPipe
                    process.standardError = errorPipe
                    try process.run()
                    process.waitUntilExit()
                    continuation.resume(returning: try probe.parse(
                        terminationStatus: process.terminationStatus,
                        stdout: outputPipe.fileHandleForReading.readDataToEndOfFile(),
                        stderr: errorPipe.fileHandleForReading.readDataToEndOfFile()
                    ))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func detoursServerBinaryDirectoryURL() -> URL {
        if let resourceURL = Bundle.main.resourceURL?.appendingPathComponent("Servers"),
           FileManager.default.fileExists(atPath: resourceURL.path) {
            return resourceURL
        }
        return URL(fileURLWithPath: "resources/Servers")
    }

}
