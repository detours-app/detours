import AppKit
import OSLog
import Sparkle

/// What Detours says when an update fails. Sparkle's own texts explain neither the cause nor the next step.
struct UpdateProblem: Equatable {
    let title: String
    let advice: String

    private static let logger = Logger(subsystem: "com.detours", category: "updates")
    private static let checkFailed = "Detours couldn’t check for updates"
    private static let downloadFailed = "Detours couldn’t download the new version"
    private static let installFailed = "Detours couldn’t install the new version"

    /// Sparkle uses the same codes for the list of versions and for the download, so the step decides what went wrong.
    enum Step { case starting, checking, downloading }

    init(_ error: Error, during step: Step) {
        let causes = Self.causes(of: error)
        Self.logger.error("Update failure: \(String(reflecting: causes), privacy: .private)")
        let codes = Set(causes.filter { $0.domain == SUSparkleErrorDomain }.compactMap { SUError(rawValue: OSStatus($0.code)) })
        if !codes.isDisjoint(with: [.runningFromDiskImageError, .runningTranslocated]) {
            title = "Detours can’t update itself from here"
            advice = "Move Detours to the Applications folder, open it there and try again."
            return
        }
        // An update that was downloaded earlier can fail without a new download.
        let isUnpacking = (3000..<5000).contains(causes.first?.code ?? 0) && causes.first?.domain == SUSparkleErrorDomain
        switch step == .checking && isUnpacking ? .downloading : step {
        case .starting:
            title = Self.checkFailed
            advice = "Something is wrong with this copy of Detours. Download it again from github.com/detours-app/detours/releases."
        case .checking:
            title = Self.checkFailed
            advice = Self.connectionAdvice(causes) ?? "The list of new versions isn’t available right now. Try again later."
        case .downloading:
            (title, advice) = Self.downloadProblem(codes, causes: causes)
        }
    }

    private static func downloadProblem(_ codes: Set<SUError>, causes: [NSError]) -> (String, String) {
        let isInstalling = codes.contains { (4000..<5000).contains($0.rawValue) }
        let isFull = causes.contains {
            ($0.domain == NSCocoaErrorDomain && $0.code == NSFileWriteOutOfSpaceError)
                || ($0.domain == NSPOSIXErrorDomain && $0.code == Int(ENOSPC))
        }
        if isFull {
            return (isInstalling ? installFailed : downloadFailed, "There isn’t enough space on your Mac. Free up space and try again.")
        }
        if !codes.isDisjoint(with: [.unarchivingError, .signatureError, .validationError]) {
            return ("Detours didn’t install the new version",
                    "The download is damaged or didn’t come from the makers of Detours. Try again later.")
        }
        if !codes.isDisjoint(with: [.installationWriteNoPermissionError, .authenticationFailure]) {
            return (installFailed, "You don’t have permission to replace the app. Ask the administrator of this Mac.")
        }
        if isInstalling { return (installFailed, "Quit Detours, open it again and check for updates once more.") }
        return (downloadFailed, connectionAdvice(causes) ?? "The download isn’t available right now. Try again later.")
    }

    private static func connectionAdvice(_ causes: [NSError]) -> String? {
        let codes = [
            NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost, NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed,
            NSURLErrorCannotConnectToHost, NSURLErrorTimedOut, NSURLErrorDataNotAllowed, NSURLErrorInternationalRoamingOff
        ]
        guard causes.contains(where: { $0.domain == NSURLErrorDomain && codes.contains($0.code) }) else { return nil }
        return "Check your internet connection and try again later."
    }

    @MainActor
    func show() {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = advice
        alert.addButton(withTitle: "OK")
        alert.runErrorModal()
    }

    private static func causes(of error: Error) -> [NSError] {
        var causes: [NSError] = []
        var next: NSError? = error as NSError
        while let cause = next, causes.count < 10 {
            causes.append(cause)
            next = cause.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        return causes
    }
}

/// Sparkle's standard windows with Detours' own error messages.
final class UpdateUserDriver: SPUStandardUserDriver {
    private var isDownloading = false

    override func showUpdateFound(
        with appcastItem: SUAppcastItem, state: SPUUserUpdateState, reply: @escaping (SPUUserUpdateChoice) -> Void
    ) {
        isDownloading = state.stage != .notDownloaded
        super.showUpdateFound(with: appcastItem, state: state, reply: reply)
    }

    override func showDownloadInitiated(cancellation: @escaping () -> Void) {
        isDownloading = true
        super.showDownloadInitiated(cancellation: cancellation)
    }

    override func showUpdaterError(_ error: any Error, acknowledgement: @escaping () -> Void) {
        let problem = UpdateProblem(error, during: isDownloading ? .downloading : .checking)
        dismissUpdateInstallation() // closes the progress window behind the message
        problem.show()
        acknowledgement()
    }

    override func dismissUpdateInstallation() {
        isDownloading = false
        super.dismissUpdateInstallation()
    }
}
