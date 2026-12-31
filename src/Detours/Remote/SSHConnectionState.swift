import Foundation

enum SSHConnectionFailureReason: Equatable, Sendable {
    case authentication(String)
    case missingHome(String)
    case hostKeyChanged
    case hostKeyUnverified
    case processExited(Int32)
    case timedOut
    case transport(String)
    case compatibility(String)
}

extension SSHConnectionFailureReason {
    var displayMessage: String { displayMessage(for: nil) }

    func displayMessage(for target: String?) -> String {
        let server = target.map { "“\($0)”" } ?? "the server"
        switch self {
        case .missingHome:
            return "Detours couldn’t find your home folder on \(server). Ask the server administrator to check your account."
        case .authentication:
            return "Couldn’t sign in to \(server). Check your username or ask the administrator to check your access."
        case .hostKeyUnverified:
            return "Detours could not verify the identity of \(server). Check the address with the administrator."
        case .hostKeyChanged:
            return "The server’s identity has changed. Confirm the new fingerprint with the administrator before reconnecting."
        case .processExited:
            return "The connection to \(server) closed. Reconnect and try again."
        case .timedOut:
            return "The server did not respond in time. Check your connection and try again."
        case .compatibility:
            return "This version of Detours can’t connect to \(server). Update Detours and reconnect."
        case .transport(let details):
            let text = details.lowercased()
            if text.contains("getaddrinfo") || text.contains("could not resolve hostname") ||
                text.contains("name or service not known") || text.contains("nodename nor servname") {
                if let target { return "No server called \(target) was found. Check the name." }
                return "The server name could not be found. Check the name."
            }
            if text.contains("connection refused") {
                return "The server refused the connection. Ask the administrator whether the server allows SSH connections."
            }
            if text.contains("timed out") || text.contains("timeout") || text.contains("no route to host") ||
                text.contains("network is unreachable") {
                return Self.timedOut.displayMessage
            }
            return "Detours lost its connection to \(server). Reconnect and try again."
        }
    }
}

enum SSHConnectionState: Equatable, Sendable {
    case disconnected
    case connecting
    case connected
    case reconnecting(attempt: Int, nextDelay: TimeInterval)
    case failed(reason: SSHConnectionFailureReason)
}

struct SSHConnectionStateChange: Sendable {
    let hostID: UUID
    let oldState: SSHConnectionState
    let newState: SSHConnectionState
}

extension Notification.Name {
    static let sshConnectionStateDidChange = Notification.Name("SSHConnectionStateDidChange")
}

enum SSHReconnectPolicy {
    static let delays: [TimeInterval] = [1, 2, 4, 8, 16]
    static let maximumTotalDelay: TimeInterval = 60

    static func delay(forAttempt attempt: Int) -> TimeInterval? {
        guard attempt > 0 else { return nil }
        return delays[min(attempt - 1, delays.count - 1)]
    }

    static func shouldContinue(afterElapsed elapsed: TimeInterval, nextDelay delay: TimeInterval) -> Bool {
        elapsed + delay <= maximumTotalDelay
    }

    static func isRetryable(_ reason: SSHConnectionFailureReason) -> Bool {
        switch reason {
        case .authentication, .hostKeyChanged, .hostKeyUnverified, .compatibility, .missingHome:
            return false
        case .processExited, .timedOut, .transport:
            return true
        }
    }
}
