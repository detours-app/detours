import Foundation

struct RemoteHomeDirectoryProbe {
    let sshTarget: String
    let hostTrust: SSHHostTrust

    init(sshTarget: String, hostTrust: SSHHostTrust = SSHHostTrust()) {
        self.sshTarget = sshTarget
        self.hostTrust = hostTrust
    }

    func prepare() throws {
        try hostTrust.prepareKnownHostsFile()
    }

    func arguments() -> [String] {
        [
            "-o", "BatchMode=yes",
            "-o", "ConnectTimeout=8",
        ] + hostTrust.independentArguments + [
            sshTarget,
            "printf %s \"$HOME\"",
        ]
    }

    func parse(terminationStatus: Int32, stdout: Data, stderr: Data) throws -> String {
        let output = String(data: stdout, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if terminationStatus == 0, !output.isEmpty {
            return output
        }

        let stderrText = String(data: stderr, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        throw RemoteFileProviderError.invalidResponse(
            stderrText.isEmpty ? "\(sshTarget) home directory" : stderrText
        )
    }
}
