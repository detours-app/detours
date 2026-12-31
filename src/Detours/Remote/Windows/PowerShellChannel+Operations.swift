import Foundation
import RemoteOperationSupport

extension PowerShellChannel {
    func runOperation(_ arguments: WindowsOperationArguments, operation: String) async throws -> Data {
        let script = try PowerShellScript(source: WindowsOperationScripts.protocolScript, arguments: arguments)
        let identity: OperationRequestIdentity?
        switch arguments.request {
        case .sealIngress(let value): identity = value
        case .shared(let request):
            switch request {
            case .status, .cancel: return try await runIndependent(script, operation: operation)
            case .prepareUpload(let value, _), .prepareCopy(let value), .prepareImportedTree(let value), .prepareArchive(let value, _), .execute(let value):
                identity = value
            default: identity = nil
            }
        default: identity = nil
        }
        guard let identity else { return try await run(script, operation: operation) }
        _ = try await readyForAuxiliaryRequest()
        let progress = RemoteMeasuredProgress()
        let status = try PowerShellScript(source: WindowsOperationScripts.protocolScript,
            arguments: WindowsOperationArguments(.status(identity)))
        let monitorID = UUID()
        let monitor = Task {
            do {
                while !Task.isCancelled {
                    try await Task.sleep(for: .seconds(1))
                    let response = try await self.progressReading(status, operation: "OperationProgress", monitor: monitorID)
                    guard case .status(let snapshot) = try OperationReply.decode(response),
                          snapshot.id == identity.id, snapshot.account == identity.account,
                          snapshot.epoch == identity.epoch, snapshot.intentDigest == identity.intentDigest else {
                        throw PowerShellChannelError.invalidResponse("Unverified operation progress")
                    }
                    if let measured = snapshot.receipt?.measuredBytes { progress.record(measured) }
                }
            } catch {
                if !Task.isCancelled { progress.fail(error) }
            }
        }
        do {
            let data = try await run(script, operation: operation, progress: progress)
            monitor.cancel()
            await monitor.value
            await stopProgress(monitorID)
            return data
        } catch {
            monitor.cancel()
            await monitor.value
            await stopProgress(monitorID)
            try Task.checkCancellation()
            try progress.check()
            throw error
        }
    }
}
