import Foundation
import os.log

enum WindowsRemoteProcessKiller {
    @discardableResult
    static func stop(
        pid: Int,
        sshTarget: String,
        controlDirectory: URL,
        hostTrust: SSHHostTrust,
        includingChildren: Bool = false
    ) async -> Bool {
        guard pid > 0 else { return false }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments = [
            "-o", "ControlMaster=auto",
            "-o", SSHControlSocket.option(controlDirectory, sshTarget),
            "-o", "ControlPersist=no",
        ] + hostTrust.sshArguments + [
            sshTarget, "powershell.exe", "-NoProfile", "-NonInteractive", "-Command",
            includingChildren
                ? "taskkill.exe /PID \(pid) /T /F; exit $LASTEXITCODE"
                : "Stop-Process -Id \(pid) -Force -ErrorAction SilentlyContinue",
        ]
        let worker = RemoteProcessWorker(process: process)
        do {
            try await worker.perform { worker in
                try hostTrust.prepareKnownHostsFile()
                try worker.start()
                worker.closeInput()
                let deadline = ContinuousClock.now.advanced(by: .seconds(10))
                while !(try worker.read(maximumBytes: 4096, timeout: ContinuousClock.now.duration(to: deadline))).isEmpty {}
                guard try worker.waitForExit(timeout: ContinuousClock.now.duration(to: deadline)) == 0 else {
                    worker.finishDiagnostics()
                    throw RemoteTransferError.processFailed(worker.diagnostics)
                }
            }
            return true
        } catch {
            Logger(subsystem: "com.detours", category: "remote-watch")
                .error("Remote process retirement failed: \(error.localizedDescription, privacy: .private)")
            return false
        }
    }
}
