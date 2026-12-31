import AppKit

/// One slim status line at the bottom of each pane
/// Shows: host, item count, selection size, hidden file count, available disk space
/// While an operation runs, its text and progress bar appear at the trailing edge
final class StatusBarView: NSView {
    static let preferredHeight: CGFloat = 26
    static let fontSize: CGFloat = 11

    enum Mode {
        case normal
        case progress
        case paused
        case notice
        case completion
        case error
    }

    private(set) var mode: Mode = .normal

    // Normal mode views
    private let label = NSTextField(labelWithString: "")

    // Progress mode views
    private let progressBar = NSProgressIndicator()
    private let stopTransfer = NSButton(title: "Cancel", target: nil, action: nil)
    private var activityTrailing: NSLayoutConstraint?
    private var transferID: UUID?
    private let transferVerb = NSTextField(labelWithString: "")
    private let transferName = NSTextField(labelWithString: "")
    private let transferBytes = NSTextField(labelWithString: "")
    private let transferText = NSStackView()
    private let progressLabel = NSTextField(labelWithString: "")

    private enum Metrics {
        static let horizontalInset: CGFloat = 12
        static let progressWidth: CGFloat = 104
        static let progressSpacing: CGFloat = 8
        static let activitySpacing: CGFloat = 16
    }

    private var labelTrailingToEdge: NSLayoutConstraint?
    private var labelTrailingToActivity: NSLayoutConstraint?

    // State
    private var itemCount: Int = 0
    private var selectedCount: Int = 0
    private var hiddenCount: Int = 0
    private var selectionSize: Int64 = 0
    private var availableSpace: Int64 = 0
    private var contextLabel: String?
    private var completionWorkItem: DispatchWorkItem?
    let speedCalculator = TransferSpeedCalculator()

    private var isDestination = false
    var onProgressClick: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        let theme = ThemeManager.shared.currentTheme

        // Normal label
        label.font = theme.numericFont(size: Self.fontSize)
        label.textColor = theme.textSecondary
        label.maximumNumberOfLines = 1
        label.usesSingleLineMode = true
        label.lineBreakMode = .byTruncatingMiddle
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        addSubview(label)

        // Progress bar (horizontal, small)
        progressBar.style = .bar
        progressBar.controlSize = .small
        progressBar.isIndeterminate = false
        progressBar.minValue = 0
        progressBar.maxValue = 1
        progressBar.doubleValue = 0
        progressBar.isHidden = true
        addSubview(progressBar)
        stopTransfer.isHidden = true
        stopTransfer.bezelStyle = .inline
        stopTransfer.controlSize = .small
        stopTransfer.target = self
        stopTransfer.action = #selector(cancelTransfer)
        stopTransfer.translatesAutoresizingMaskIntoConstraints = false
        stopTransfer.setAccessibilityIdentifier("cancelServerTransfer")
        addSubview(stopTransfer)
        activityTrailing = progressBar.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Metrics.horizontalInset)
        activityTrailing?.isActive = true

        transferText.orientation = .horizontal
        transferText.spacing = 0
        transferText.isHidden = true
        transferText.translatesAutoresizingMaskIntoConstraints = false
        addSubview(transferText)
        for field in [transferVerb, transferName, transferBytes] {
            field.font = theme.numericFont(size: Self.fontSize)
            field.textColor = ChromeContrast.chromeSecondaryText(for: theme)
            field.lineBreakMode = .byTruncatingMiddle
            field.setContentCompressionResistancePriority(field === transferName ? .defaultLow : .defaultHigh, for: .horizontal)
            transferText.addArrangedSubview(field)
        }
        let preferredWidth = progressBar.widthAnchor.constraint(equalToConstant: Metrics.progressWidth)
        preferredWidth.priority = .init(500)

        // Progress label
        progressLabel.font = theme.numericFont(size: Self.fontSize)
        progressLabel.textColor = theme.textSecondary
        progressLabel.alignment = .right
        progressLabel.lineBreakMode = .byTruncatingMiddle
        progressLabel.setContentHuggingPriority(.defaultHigh, for: .horizontal)
        progressLabel.setContentCompressionResistancePriority(.defaultLow - 1, for: .horizontal)
        progressLabel.isHidden = true
        addSubview(progressLabel)

        // Layout
        label.translatesAutoresizingMaskIntoConstraints = false
        progressBar.translatesAutoresizingMaskIntoConstraints = false
        progressLabel.translatesAutoresizingMaskIntoConstraints = false

        labelTrailingToEdge = label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Metrics.horizontalInset)
        labelTrailingToActivity = label.trailingAnchor.constraint(
            lessThanOrEqualTo: progressLabel.leadingAnchor,
            constant: -Metrics.activitySpacing
        )

        NSLayoutConstraint.activate([
            // Summary at the leading edge
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Metrics.horizontalInset),
            labelTrailingToEdge!,
            label.centerYAnchor.constraint(equalTo: centerYAnchor),

            // Activity at the trailing edge: text, then the bar
            stopTransfer.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Metrics.horizontalInset),
            stopTransfer.centerYAnchor.constraint(equalTo: centerYAnchor),
            preferredWidth,
            transferName.widthAnchor.constraint(greaterThanOrEqualToConstant: 24),
            progressBar.widthAnchor.constraint(greaterThanOrEqualToConstant: 28),
            transferText.trailingAnchor.constraint(equalTo: progressBar.leadingAnchor, constant: -Metrics.progressSpacing),
            transferText.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: Metrics.horizontalInset),
            transferText.centerYAnchor.constraint(equalTo: centerYAnchor),
            progressBar.centerYAnchor.constraint(equalTo: centerYAnchor),

            progressLabel.trailingAnchor.constraint(equalTo: progressBar.leadingAnchor, constant: -Metrics.progressSpacing),
            progressLabel.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: Metrics.horizontalInset),
            progressLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])

        // Accessibility
        label.setAccessibilityIdentifier("operationStatus")
        progressBar.setAccessibilityRole(.progressIndicator)
        progressBar.setAccessibilityLabel("File progress")
        progressLabel.setAccessibilityRole(.staticText)

        // Click handler
        let click = NSClickGestureRecognizer(target: self, action: #selector(handleClick))
        addGestureRecognizer(click)

        // Observe theme changes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleThemeChange),
            name: ThemeManager.themeDidChange,
            object: nil
        )
    }

    @objc private func handleThemeChange() {
        applyThemeColors()
    }

    private func applyThemeColors() {
        let theme = ThemeManager.shared.currentTheme
        label.font = theme.numericFont(size: Self.fontSize)
        progressLabel.font = theme.numericFont(size: Self.fontSize)
        for field in [transferVerb, transferName, transferBytes] {
            field.font = progressLabel.font
            field.textColor = ChromeContrast.chromeSecondaryText(for: theme)
        }

        switch mode {
        case .normal:
            label.textColor = ChromeContrast.chromeSecondaryText(for: theme)
        case .progress:
            progressLabel.textColor = ChromeContrast.chromeSecondaryText(for: theme)
        case .paused, .notice:
            label.textColor = ChromeContrast.chromeSecondaryText(for: theme)
        case .completion:
            label.textColor = ChromeContrast.statusCompletionText(for: theme)
        case .error:
            label.textColor = ChromeContrast.statusErrorText(for: theme)
        }

        needsDisplay = true
    }

    /// Shows or hides the trailing activity and lets the summary use the freed width
    @objc private func cancelTransfer() {
        guard let transferID else { return }
        Task { @MainActor in
            do { try await FileOperationQueue.shared.cancelRemoteResult(transferID) } catch {
                FileOperationQueue.shared.presentError(error)
            }
        }
    }

    private func setActivityVisible(_ visible: Bool) {
        if progressBar.isIndeterminate {
            progressBar.stopAnimation(nil)
            progressBar.isIndeterminate = false
        }
        transferID = nil
        transferText.isHidden = true
        stopTransfer.isHidden = true
        activityTrailing?.constant = -Metrics.horizontalInset
        progressLabel.toolTip = nil
        progressBar.isHidden = !visible
        progressLabel.isHidden = !visible
        // Release the outgoing trailing rule first; the two cannot hold together.
        let incoming = visible ? labelTrailingToActivity : labelTrailingToEdge
        let outgoing = visible ? labelTrailingToEdge : labelTrailingToActivity
        outgoing?.isActive = false
        incoming?.isActive = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let theme = ThemeManager.shared.currentTheme
        theme.header.setFill()
        bounds.fill()

        // Draw top border
        theme.hairline.setStroke()
        let path = NSBezierPath()
        path.move(to: NSPoint(x: 0, y: bounds.height))
        path.line(to: NSPoint(x: bounds.width, y: bounds.height))
        path.lineWidth = 1
        path.stroke()
    }

    // MARK: - Public API

    func showProgress(_ progress: FileOperationProgress, isDestination: Bool = false) {
        completionWorkItem?.cancel()
        completionWorkItem = nil
        mode = .progress
        self.isDestination = isDestination

        speedCalculator.reset()

        label.isHidden = false
        updateLabel()
        setActivityVisible(true)

        applyThemeColors()
        label.textColor = ChromeContrast.chromeSecondaryText(for: ThemeManager.shared.currentTheme)
        updateProgressViews(progress)
    }

    func updateProgress(_ progress: FileOperationProgress) {
        guard case .progress = mode else { return }
        updateProgressViews(progress)
    }

    func showPaused(message: String) {
        showNeutralMessage(message, mode: .paused)
    }

    private func showNeutralMessage(_ message: String, mode: Mode) {
        completionWorkItem?.cancel()
        completionWorkItem = nil
        self.mode = mode

        setActivityVisible(false)
        label.isHidden = false

        label.stringValue = message
        label.textColor = ChromeContrast.chromeSecondaryText(for: ThemeManager.shared.currentTheme)
        label.lineBreakMode = .byTruncatingMiddle
        needsDisplay = true

        postAccessibilityAnnouncement(message)
    }

    func showRemoteResult(_ result: RemoteOperationPresentation, onExpiry: (() -> Void)? = nil) {
        let message = result.summary
        if result.active {
            if result.canCancel, let transfer = result.transfer {
                completionWorkItem?.cancel()
                mode = .paused
                // Hiding the button between mouse-down and mouse-up drops the click.
                if transferID != result.id {
                    setActivityVisible(true)
                    transferID = result.id
                    label.isHidden = true
                    labelTrailingToActivity?.isActive = false
                    progressLabel.isHidden = true
                    transferText.isHidden = false
                    stopTransfer.isHidden = false
                    activityTrailing?.constant = -Metrics.horizontalInset - stopTransfer.intrinsicContentSize.width - Metrics.progressSpacing
                }
                transferVerb.stringValue = (transfer.finishing ? "Finishing" : transfer.verb) + " "
                transferName.stringValue = transfer.name
                transferBytes.stringValue = String(message.dropFirst(transferVerb.stringValue.count + transfer.name.count))
                transferText.toolTip = message
                progressBar.isIndeterminate = transfer.finishing
                if transfer.finishing { progressBar.startAnimation(nil) }
                progressBar.setAccessibilityLabel(message)
                progressBar.doubleValue = transfer.fraction
                return
            }
            if mode != .paused || label.stringValue != message { showPaused(message: message) }
            return
        }
        let selections = result.selections
        if result.snapshot.cancelledUnchanged {
            showNeutralMessage(message, mode: .notice)
        } else if result.needsCheck || selections.contains(where: { $0.unknown || (!$0.completed && !$0.skipped) }) {
            showError(message: message, announcement: message)
        } else if selections.contains(where: \.skipped) {
            showNeutralMessage(message, mode: .notice)
        } else {
            showCompletion(message: message, onExpiry: onExpiry)
        }
    }

    func showCompletion(message: String, onExpiry: (() -> Void)? = nil) {
        completionWorkItem?.cancel()
        mode = .completion

        setActivityVisible(false)
        label.isHidden = false

        label.stringValue = message
        label.textColor = ChromeContrast.statusCompletionText(for: ThemeManager.shared.currentTheme)
        needsDisplay = true

        postAccessibilityAnnouncement(message)

        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.showNormal()
            onExpiry?()
        }
        completionWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0, execute: workItem)
    }

    func showError(message: String, announcement: String? = nil) {
        completionWorkItem?.cancel()
        completionWorkItem = nil
        mode = .error

        setActivityVisible(false)
        label.isHidden = false

        label.stringValue = message.split(whereSeparator: { $0.isNewline }).joined(separator: " ")
        label.textColor = ChromeContrast.statusErrorText(for: ThemeManager.shared.currentTheme)
        label.lineBreakMode = .byTruncatingMiddle
        needsDisplay = true

        postAccessibilityAnnouncement(announcement ?? message)
    }

    private func postAccessibilityAnnouncement(_ message: String) {
        let userInfo: [NSAccessibility.NotificationUserInfoKey: Any] = [
            .announcement: message,
            .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ]
        NSAccessibility.post(element: self, notification: .announcementRequested, userInfo: userInfo)
    }

    func showNormal() {
        completionWorkItem?.cancel()
        completionWorkItem = nil
        mode = .normal

        setActivityVisible(false)
        label.isHidden = false

        label.textColor = ChromeContrast.chromeSecondaryText(for: ThemeManager.shared.currentTheme)
        label.lineBreakMode = .byTruncatingMiddle
        updateLabel()
        applyThemeColors()
        needsDisplay = true
    }

    func update(
        itemCount: Int,
        selectedCount: Int,
        hiddenCount: Int,
        selectionSize: Int64,
        availableSpace: Int64,
        contextLabel: String? = nil
    ) {
        self.itemCount = itemCount
        self.selectedCount = selectedCount
        self.hiddenCount = hiddenCount
        self.selectionSize = selectionSize
        self.availableSpace = availableSpace
        self.contextLabel = contextLabel

        if mode == .normal || mode == .progress {
            updateLabel()
        }
    }

    // MARK: - Private

    @objc private func handleClick(_ sender: Any?) {
        switch mode {
        case .progress, .paused, .notice, .error, .completion:
            onProgressClick?()
        case .normal:
            break
        }
    }

    private func updateProgressViews(_ progress: FileOperationProgress) {
        let fraction = progress.fractionCompleted

        // Update progress bar
        if progress.totalCount == 0 && progress.bytesTotal == 0 {
            // Indeterminate
            if !progressBar.isIndeterminate {
                progressBar.isIndeterminate = true
                progressBar.startAnimation(nil)
            }
        } else {
            if progressBar.isIndeterminate {
                progressBar.isIndeterminate = false
                progressBar.stopAnimation(nil)
            }
            progressBar.doubleValue = fraction
        }

        // Update speed calculator with bytes
        if progress.bytesTotal > 0 {
            speedCalculator.addSample(bytesCompleted: progress.bytesCompleted)
        }

        // Format progress text
        progressLabel.stringValue = formatProgressText(progress)
        progressBar.setAccessibilityLabel(progressLabel.stringValue)
    }

    func formatProgressText(_ progress: FileOperationProgress) -> String {
        let verb: String
        if isDestination, progress.operation.destinationURL != nil {
            verb = "Receiving"
        } else {
            verb = progress.operation.verb
        }
        let count = progress.operation.itemCount
        let itemWord = count == 1 ? "item" : "items"

        // Indeterminate: "Scanning..."
        if progress.totalCount == 0 && progress.bytesTotal == 0 {
            return "Scanning..."
        }

        // Byte-level progress: "Copying 1 item · 47% · 2.1 GB of 4.5 GB · 16 MB/s · 3 min left"
        if progress.bytesTotal > 0 {
            let percent = Int(progress.fractionCompleted * 100)
            let completed = formatSize(progress.bytesCompleted)
            let total = formatSize(progress.bytesTotal)
            var text = "\(verb) \(count) \(itemWord) · \(percent)% · \(completed) of \(total)"

            if let speed = speedCalculator.currentSpeed, speed > 0 {
                text += " · \(formatSpeed(speed))"
                let remaining = Double(progress.bytesTotal - progress.bytesCompleted)
                let seconds = remaining / speed
                if seconds >= 1 {
                    text += " · \(formatETA(seconds))"
                }
            }

            return text
        }

        // Item-count progress: "Moving 3 items · 2 of 5"
        return "\(verb) \(count) \(itemWord) · \(progress.completedCount) of \(progress.totalCount)"
    }

    private func updateLabel() {
        var parts: [String] = []

        if let contextLabel, !contextLabel.isEmpty {
            parts.append(contextLabel)
        }

        // Item count and selection
        if selectedCount > 0 {
            parts.append("\(selectedCount) of \(itemCount) selected")
        } else {
            let itemWord = itemCount == 1 ? "item" : "items"
            parts.append("\(itemCount) \(itemWord)")
        }

        // Selection size (only when items selected)
        if selectedCount > 0 && selectionSize > 0 {
            parts.append("\(formatSize(selectionSize)) selected")
        }

        // Hidden file count
        if hiddenCount > 0 {
            let hiddenWord = hiddenCount == 1 ? "hidden" : "hidden"
            parts.append("\(hiddenCount) \(hiddenWord)")
        }

        // Available disk space
        if availableSpace > 0 {
            parts.append("\(formatSize(availableSpace)) available")
        }

        label.stringValue = parts.joined(separator: "  ·  ")
    }

    private func formatSize(_ size: Int64) -> String {
        if size < 1000 {
            return "\(size) B"
        } else if size < 1_000_000 {
            let kb = Double(size) / 1000
            return String(format: "%.0f KB", kb)
        } else if size < 1_000_000_000 {
            let mb = Double(size) / 1_000_000
            return String(format: "%.0f MB", mb)
        } else if size < 1_000_000_000_000 {
            let gb = Double(size) / 1_000_000_000
            return String(format: "%.1f GB", gb)
        } else {
            let tb = Double(size) / 1_000_000_000_000
            return String(format: "%.1f TB", tb)
        }
    }

    private func formatETA(_ seconds: Double) -> String {
        if seconds < 60 {
            return "\(Int(seconds)) sec left"
        } else if seconds < 3600 {
            let min = Int(seconds / 60)
            return "\(min) min left"
        } else {
            let hr = Int(seconds / 3600)
            let min = Int((seconds.truncatingRemainder(dividingBy: 3600)) / 60)
            return min > 0 ? "\(hr) hr \(min) min left" : "\(hr) hr left"
        }
    }

    private func formatSpeed(_ bytesPerSecond: Double) -> String {
        if bytesPerSecond < 1_000_000 {
            return String(format: "%.0f KB/s", bytesPerSecond / 1000)
        } else if bytesPerSecond < 1_000_000_000 {
            return String(format: "%.0f MB/s", bytesPerSecond / 1_000_000)
        } else {
            return String(format: "%.1f GB/s", bytesPerSecond / 1_000_000_000)
        }
    }
}

// MARK: - Transfer Speed Calculator

/// Calculates transfer speed from bytes over a rolling 2-second window
final class TransferSpeedCalculator {
    private struct Sample {
        let timestamp: CFAbsoluteTime
        let bytes: Int64
    }

    private var samples: [Sample] = []
    private let windowDuration: CFAbsoluteTime = 2.0
    var now: () -> CFAbsoluteTime = CFAbsoluteTimeGetCurrent

    var currentSpeed: Double? {
        pruneOldSamples()
        guard samples.count >= 2 else { return nil }

        let oldest = samples.first!
        let newest = samples.last!
        let elapsed = newest.timestamp - oldest.timestamp

        guard elapsed >= 0.5 else { return nil }

        let bytesDelta = Double(newest.bytes - oldest.bytes)
        guard bytesDelta > 0 else { return nil }

        return bytesDelta / elapsed
    }

    func addSample(bytesCompleted: Int64) {
        let timestamp = now()
        samples.append(Sample(timestamp: timestamp, bytes: bytesCompleted))
        pruneOldSamples()
    }

    func reset() {
        samples.removeAll()
    }

    private func pruneOldSamples() {
        let cutoff = now() - windowDuration
        samples.removeAll { $0.timestamp < cutoff }
    }
}
