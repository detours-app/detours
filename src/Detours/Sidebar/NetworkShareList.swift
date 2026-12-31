import DetoursProcess
import Foundation
import os

enum NetworkShareList {
    static func shares(on url: URL, username: String, password: String) async throws -> [String] {
        try Task.checkCancellation()
        let server = try address(on: url, username: username)
        let invocation = PtyProcessInvocation(
            executable: "/usr/bin/smbutil", arguments: ["view", "-f", server],
            password: password, responses: [.password], minimumResponses: 0
        )

        // A stalled SMB connection can keep the child in the kernel even after SIGKILL.
        // Cancel the runner, but don't make the window wait for it to reap the process.
        let (stream, reply) = AsyncThrowingStream<[String], Error>.makeStream()
        let lookup = Task {
            do {
                // The runner's diagnostic tail alone can omit the first shares on a large server.
                let output = OSAllocatedUnfairLock(initialState: Data())
                let result = try await PtyProcessRunner().run(invocation) { chunk in
                    output.withLock { $0.append(chunk) }
                }
                let bytes = output.withLock { $0 }
                guard let text = String(data: bytes, encoding: .utf8) else {
                    throw NetworkMountError.unknown("Invalid share list encoding")
                }
                reply.yield(try parse(text, status: result.status))
                reply.finish()
            } catch let error as NetworkMountError {
                reply.finish(throwing: error)
            } catch {
                reply.finish(throwing: NetworkMountError.unknown("Could not list shares: \(error)"))
            }
        }
        let deadline = Task {
            try await Task.sleep(for: .seconds(15))
            reply.finish(throwing: NetworkMountError.serverUnreachable)
        }
        defer {
            lookup.cancel()
            deadline.cancel()
        }
        for try await shares in stream {
            try Task.checkCancellation()
            return shares
        }
        throw CancellationError()
    }

    static func address(on url: URL, username: String) throws -> String {
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~;")
        guard url.scheme?.lowercased() == "smb", url.password == nil,
              let host = url.host(percentEncoded: true), !host.isEmpty, !username.isEmpty,
              let user = username.addingPercentEncoding(withAllowedCharacters: allowed)
        else { throw NetworkMountError.invalidURL }
        let server = host.contains(":") && !host.hasPrefix("[") ? "[\(host)]" : host
        let port = url.port.map { ":\($0)" } ?? ""
        return "//\(user)@\(server)\(port)"
    }

    static func parse(_ output: String, status: Int32) throws -> [String] {
        switch status {
        case 77: throw NetworkMountError.authenticationFailed
        case 68: throw NetworkMountError.serverUnreachable
        case 0: break
        default: throw NetworkMountError.unknown("smbutil view exited with status \(status)")
        }

        let lines = output.split(whereSeparator: \.isNewline)
        guard let header = lines.firstIndex(where: { $0.split(separator: " ") == ["Share", "Type", "Comments"] }),
              let footer = lines.last, let count = Int(footer.prefix(while: \.isNumber)),
              footer == "\(count) shares listed",
              count == lines.count - header - 3,
              lines[header + 1].allSatisfy({ $0 == "-" }) else {
            throw NetworkMountError.unknown("Incomplete share list")
        }
        return try lines.dropFirst(header + 2).dropLast().compactMap(diskName)
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    private static func diskName(_ line: Substring) throws -> String? {
        // smbutil uses printf("%-48s%-8s%s"). The widths are minimum byte counts,
        // so a long name runs straight into the type without a separating space.
        let bytes = Array(line.utf8)
        guard bytes.count >= 56 else { throw NetworkMountError.unknown("Incomplete share row") }
        for offset in 48...(bytes.count - 8) {
            let field = bytes[offset..<(offset + 8)]
            if field.elementsEqual("Disk    ".utf8) {
                var end = offset
                while end > 0 && bytes[end - 1] == 32 { end -= 1 }
                guard let name = String(bytes: bytes[..<end], encoding: .utf8), !name.isEmpty else {
                    throw NetworkMountError.unknown("Missing share name")
                }
                return name.hasSuffix("$") ? nil : name
            }
            if field.elementsEqual("Pipe    ".utf8) || field.elementsEqual("Printer ".utf8)
                || field.elementsEqual("Comm    ".utf8) || field.elementsEqual("Unknown ".utf8) {
                return nil
            }
        }
        throw NetworkMountError.unknown("Unrecognised share type")
    }
}
