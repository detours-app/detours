import AppKit
import os.log
@preconcurrency import Quartz
import UniformTypeIdentifiers

// MARK: - Quick Look

extension FileListViewController {
    func toggleQuickLook() {
        if detoursPreviewWindow?.isPresented == true {
            closeDetoursPreviewWindow()
            return
        }

        guard let panel = QLPreviewPanel.shared() else { return }

        if panel.isVisible {
            clearQuickLookPreviewState()
            panel.orderOut(nil)
        } else if let remoteItem = selectedRemoteQuickLookItem() {
            startRemoteQuickLook(for: remoteItem, panel: panel)
        } else {
            startLocalQuickLookGeneration(urls: selectedURLs, panel: panel)
        }
    }

    private func startLocalQuickLookGeneration(urls: [URL], panel: QLPreviewPanel?) {
        guard let first = urls.first else { return }
        beginPreview(title: first.lastPathComponent, panel: panel, remote: false)
        let requestID = quickLookRequestID
        let generator = quickLookPreviewGenerator
        let theme = ThemeManager.shared.currentTheme
        let fontSize = ThemeManager.shared.fontSize
        let wrapLines = SettingsManager.shared.previewWrapLines
        quickLookGenerationTask = Task { @MainActor in
            var name = first.lastPathComponent
            do {
                var previews: [DetoursQuickLookItem] = []
                previews.reserveCapacity(urls.count)
                for url in urls {
                    name = url.lastPathComponent
                    try Task.checkCancellation()
                    if let error = FileOpenHelper.localReadError(url) { throw error }
                    let preview = try await generator.previewURL(for: DetoursPreviewRequest(
                        sourceURL: url,
                        displayName: url.lastPathComponent,
                        theme: theme,
                        fontSize: fontSize,
                        context: .local,
                        wrapLines: wrapLines
                    ))
                    previews.append(DetoursQuickLookItem(url: preview, title: url.lastPathComponent))
                }
                guard self.quickLookRequestID == requestID else { return }
                self.quickLookPanelDelay?.cancel()
                self.quickLookPreviewItems = previews
                self.quickLookGenerationTask = nil

                // Everything Detours can show goes in the window Detours owns, including images,
                // which it hands back unchanged. Sending those to the system panel instead meant
                // moving from a file to an image made the whole preview vanish and a different
                // window appear in its place.
                if let generated = previews.first,
                   let previewURL = generated.previewItemURL,
                   let sourceURL = urls.first,
                   Self.usesDetoursPreview(previewURL: previewURL, sourceURL: sourceURL) {
                    let frame = panel?.isVisible == true ? panel?.frame : nil
                    if panel?.isVisible == true, self.detoursPreviewWindow?.isPresented != true {
                        self.clearQuickLookPreviewState(cancelTasks: false)
                        panel?.orderOut(nil)
                    }
                    self.showDetoursPreview(
                        url: previewURL, title: generated.previewItemTitle ?? "", sourceURL: sourceURL, frame: frame
                    )
                    return
                }

                if let panel {
                    self.showSystemQuickLook(in: panel)
                }
            } catch is CancellationError {
                if self.quickLookRequestID == requestID {
                    self.quickLookGenerationTask = nil
                }
            } catch {
                guard self.quickLookRequestID == requestID else { return }
                self.showPreviewFailure(error, title: name)
            }
        }
    }

    /// Images and PDFs display directly in the Detours window. PDFKit supplies page thumbnails
    /// and renders annotations without the system Quick Look panel's low-resolution surfaces.
    static func isDisplayableWithoutGeneration(_ url: URL) -> Bool {
        guard let type = UTType(filenameExtension: url.pathExtension.lowercased()) else { return false }
        return type.conforms(to: .image) || type.conforms(to: .pdf)
    }

    static func usesDetoursPreview(previewURL: URL, sourceURL: URL) -> Bool {
        previewURL.standardizedFileURL != sourceURL.standardizedFileURL
            || isDisplayableWithoutGeneration(previewURL)
    }

    private func selectedRemoteQuickLookItem() -> FileItem? {
        guard selectedItems.count == 1,
              let item = selectedItems.first,
              !item.isNavigableFolder else {
            return nil
        }
        guard case .remote = item.location else { return nil }
        return item
    }

    /// A symlink previews the file it points at. The target's name drives the preview, since the
    /// link's own name may carry no extension at all.
    func resolveRemoteQuickLookSource(
        for item: FileItem,
        provider: any FileProvider
    ) async throws -> (location: Location, name: String, entry: LoadedFileEntry) {
        guard item.isSymbolicLink else {
            return (item.location, item.name, try await provider.stat(item.location))
        }
        do {
            let location = try await provider.readSymlink(item.location)
            return (location, location.lastPathComponent, try await provider.stat(location))
        } catch {
            throw Self.linkError(error, name: item.name)
        }
    }

    private func startRemoteQuickLook(for item: FileItem, panel: QLPreviewPanel) {
        guard let provider = currentRemoteProvider,
              case .remote(let hostID, _) = item.location else {
            return
        }

        if remoteQuickLookRequestLocation == item.location,
           remoteQuickLookTask != nil {
            return
        }

        beginPreview(title: item.name, panel: panel, remote: true)
        let requestID = quickLookRequestID
        remoteQuickLookRequestLocation = item.location

        remoteQuickLookTask = Task { @MainActor in
            do {
                let source = try await resolveRemoteQuickLookSource(for: item, provider: provider)
                try Task.checkCancellation()
                guard remoteQuickLookRequestLocation == item.location else { return }

                // A link to a folder has nothing to draw, like a folder selected directly.
                guard !source.entry.isDirectory, let byteCount = source.entry.fileSize else {
                    clearRemoteQuickLookState(cancelTask: false)
                    closeDetoursPreviewWindow()
                    view.window?.makeKeyAndOrderFront(nil)
                    view.window?.makeFirstResponder(tableView)
                    return
                }
                guard byteCount <= RemoteFileCache.quickLookMaximumBytes else {
                    let size = ByteCountFormatter.string(fromByteCount: byteCount, countStyle: .file)
                    showPreviewFailure(FileProblem(
                        "“\(item.name)” (\(size)) exceeds the 100 MB preview limit. Copy it to your Mac to open it."
                    ), title: item.name)
                    return
                }

                let previewURL = try RemoteFileCache.makeSessionFile(hostID: hostID, remotePath: source.location.path)
                try await provider.download(source.location, to: previewURL)
                try Task.checkCancellation()
                guard remoteQuickLookRequestLocation == item.location else { return }

                let generatedPreviewURL = try await quickLookPreviewGenerator.previewURL(for: DetoursPreviewRequest(
                    sourceURL: previewURL,
                    displayName: source.name,
                    theme: ThemeManager.shared.currentTheme,
                    fontSize: ThemeManager.shared.fontSize,
                    context: .remote,
                    wrapLines: SettingsManager.shared.previewWrapLines
                ))
                try Task.checkCancellation()
                guard remoteQuickLookRequestLocation == item.location else { return }

                quickLookPanelDelay?.cancel()
                quickLookPreviewItems = [DetoursQuickLookItem(url: generatedPreviewURL, title: source.name)]
                remoteQuickLookTask = nil
                hideRemoteQuickLookProgressOverlay()
                if Self.usesDetoursPreview(previewURL: generatedPreviewURL, sourceURL: previewURL) {
                    let frame = panel.isVisible ? panel.frame : nil
                    if panel.isVisible, detoursPreviewWindow?.isPresented != true {
                        panel.orderOut(nil)
                    }
                    self.showDetoursPreview(
                        url: generatedPreviewURL, title: source.name, sourceURL: previewURL, frame: frame
                    )
                    return
                }

                // Unsupported formats still need the system viewer. Retire the themed loading
                // shell only once the downloaded file is ready for that viewer.
                self.showSystemQuickLook(in: panel)
            } catch is CancellationError {
                if quickLookRequestID == requestID { remoteQuickLookTask = nil }
            } catch {
                guard quickLookRequestID == requestID, !Task.isCancelled else { return }
                showPreviewFailure(error, title: item.name)
            }
        }
    }

    func clearRemoteQuickLookState(cancelTask: Bool = true) {
        if cancelTask {
            remoteQuickLookTask?.cancel()
        }
        remoteQuickLookTask = nil
        remoteQuickLookRequestLocation = nil
        hideRemoteQuickLookProgressOverlay()
    }

    func clearQuickLookPreviewState(cancelTasks: Bool = true) {
        if cancelTasks {
            quickLookGenerationTask?.cancel()
        }
        quickLookGenerationTask = nil
        quickLookRequestID = UUID()
        quickLookPanelDelay?.cancel()
        quickLookPanelDelay = nil
        quickLookPreviewItems = []
        systemQuickLookFrame = nil
        clearRemoteQuickLookState(cancelTask: cancelTasks)
    }

    private func beginPreview(title: String, panel: QLPreviewPanel?, remote: Bool) {
        let previous = quickLookPreviewItems
        clearQuickLookPreviewState()
        detoursPreviewSourceURL = nil
        if let panel, panel.isVisible, detoursPreviewWindow?.isPresented != true {
            // Keep the complete system item during its arrow-key callback to avoid a white flash.
            quickLookPreviewItems = previous
            let request = quickLookRequestID
            quickLookPanelDelay = Task { @MainActor [weak self] in
                do { try await Task.sleep(for: .seconds(DetoursPreviewWindowController.spinnerDelay)) } catch { return }
                guard let self, self.quickLookRequestID == request, panel.isVisible else { return }
                // The panel still reports itself visible during the closing animation.
                // Once the spinner takes over, completion must not dismiss it again.
                let theme = ThemeManager.shared.currentTheme
                let controller = self.previewWindow(theme: theme)
                controller.window?.setFrame(panel.frame, display: false)
                controller.prepare(title: title, theme: theme)
                controller.showSpinner()
                panel.orderOut(nil)
            }
        } else if remote || detoursPreviewWindow?.isPresented == true {
            let theme = ThemeManager.shared.currentTheme
            previewWindow(theme: theme).prepare(title: title, theme: theme)
        }
    }

    private func showPreviewFailure(_ error: Error, title: String) {
        clearQuickLookPreviewState(cancelTasks: false)
        detoursPreviewSourceURL = nil
        let theme = ThemeManager.shared.currentTheme
        let controller = previewWindow(theme: theme)
        let needsHandoff = !controller.isPresented
        if needsHandoff || controller.window?.title != title { controller.prepare(title: title, theme: theme) }
        if needsHandoff, QLPreviewPanel.sharedPreviewPanelExists() { QLPreviewPanel.shared()?.orderOut(nil) }
        controller.showFailure(FileProblem.message(error, action: "preview", name: title))
    }

    private func showRemoteQuickLookProgressOverlay(in panel: QLPreviewPanel, byteCount: Int64) {
        hideRemoteQuickLookProgressOverlay()
        guard let contentView = panel.contentView else { return }

        let overlay = NSView()
        overlay.wantsLayer = true
        let theme = ThemeManager.shared.currentTheme
        overlay.layer?.backgroundColor = theme.content.cgColor
        overlay.translatesAutoresizingMaskIntoConstraints = false

        let progress = NSProgressIndicator()
        progress.style = .bar
        progress.isIndeterminate = false
        progress.minValue = 0
        progress.maxValue = Double(max(byteCount, 1))
        progress.doubleValue = 0
        progress.translatesAutoresizingMaskIntoConstraints = false
        progress.setAccessibilityLabel("Preview download progress")

        let label = NSTextField(labelWithString: "Downloading preview...")
        label.alignment = .center
        label.font = theme.uiFont(size: 12)
        label.textColor = theme.textSecondary
        label.translatesAutoresizingMaskIntoConstraints = false

        overlay.addSubview(progress)
        overlay.addSubview(label)
        contentView.addSubview(overlay)

        NSLayoutConstraint.activate([
            overlay.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            overlay.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            overlay.topAnchor.constraint(equalTo: contentView.topAnchor),
            overlay.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            progress.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
            progress.centerYAnchor.constraint(equalTo: overlay.centerYAnchor),
            progress.widthAnchor.constraint(equalToConstant: 260),

            label.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
            label.bottomAnchor.constraint(equalTo: progress.topAnchor, constant: -12),
        ])

        remoteQuickLookProgressOverlay = overlay
    }

    private func hideRemoteQuickLookProgressOverlay() {
        remoteQuickLookProgressOverlay?.removeFromSuperview()
        remoteQuickLookProgressOverlay = nil
    }

    // MARK: - QLPreviewPanelDataSource

    nonisolated func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int {
        MainActor.assumeIsolated {
            Self.quickLookPreviewItemCount(
                remoteRequestActive: remoteQuickLookRequestLocation != nil,
                remotePreviewReady: !quickLookPreviewItems.isEmpty,
                selectedURLCount: selectedURLs.count,
                generatedPreviewCount: quickLookPreviewItems.count,
                generationActive: quickLookGenerationTask != nil
            )
        }
    }

    nonisolated func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> (any QLPreviewItem)! {
        MainActor.assumeIsolated {
            if !quickLookPreviewItems.isEmpty {
                guard index >= 0 && index < quickLookPreviewItems.count else { return nil }
                return quickLookPreviewItems[index]
            }
            if remoteQuickLookRequestLocation != nil || quickLookGenerationTask != nil {
                return nil
            }
            let urls = selectedURLs
            guard index >= 0 && index < urls.count else { return nil }
            return urls[index] as NSURL
        }
    }

    static func quickLookPreviewItemCount(
        remoteRequestActive: Bool,
        remotePreviewReady: Bool,
        selectedURLCount: Int,
        generatedPreviewCount: Int = 0,
        generationActive: Bool = false
    ) -> Int {
        if remoteRequestActive {
            return remotePreviewReady ? 1 : 0
        }
        if generationActive { return generatedPreviewCount }
        if generatedPreviewCount > 0 {
            return generatedPreviewCount
        }
        return selectedURLCount
    }

    // MARK: - QLPreviewPanelDelegate

    func windowDidMove(_ notification: Notification) {
        preserveSystemQuickLookFrame(notification)
    }

    func windowDidResize(_ notification: Notification) {
        preserveSystemQuickLookFrame(notification)
    }

    private func preserveSystemQuickLookFrame(_ notification: Notification) {
        guard let panel = notification.object as? QLPreviewPanel,
              let frame = systemQuickLookFrame,
              panel.frame != frame else { return }
        // Quick Look applies its document's preferred frame after loading, even after setFrame.
        panel.setFrame(frame, display: true)
    }

    func windowWillMove(_ notification: Notification) {
        systemQuickLookFrame = nil
    }

    func windowWillStartLiveResize(_ notification: Notification) {
        systemQuickLookFrame = nil
    }

    func windowWillEnterFullScreen(_ notification: Notification) {
        systemQuickLookFrame = nil
    }

    nonisolated func previewPanel(_ panel: QLPreviewPanel!, handle event: NSEvent!) -> Bool {
        guard let event else { return false }
        // Handle arrow keys to navigate the file list while Quick Look is open
        if event.type == .keyDown {
            let keyCode = event.keyCode
            // Option-W while previewing: the panel is in front, so the key is claimed here rather
            // than left to the menu, and the preview is rebuilt with the new setting.
            let modifiers = event.modifierFlags.intersection([.command, .shift, .control, .option])
            if modifiers == .option, event.charactersIgnoringModifiers?.lowercased() == "w" {
                MainActor.assumeIsolated {
                    SettingsManager.shared.previewWrapLines.toggle()
                    refreshQuickLookPanel()
                }
                return true
            }
            // Up (126), Down (125) arrow keys - navigate selection
            if keyCode == 126 || keyCode == 125 {
                MainActor.assumeIsolated {
                    let current = tableView.selectedRow
                    let rowCount = tableView.numberOfRows
                    if keyCode == 126 && current > 0 {
                        // Up arrow
                        tableView.selectRowIndexes(IndexSet(integer: current - 1), byExtendingSelection: false)
                        tableView.scrollRowToVisible(current - 1)
                    } else if keyCode == 125 && current < rowCount - 1 {
                        // Down arrow
                        tableView.selectRowIndexes(IndexSet(integer: current + 1), byExtendingSelection: false)
                        tableView.scrollRowToVisible(current + 1)
                    }
                }
                return true
            }
        }
        return false
    }

    // MARK: - Detours-owned preview window

    private func showDetoursPreview(url: URL, title: String, sourceURL: URL?, frame: NSRect? = nil) {
        systemQuickLookFrame = nil
        detoursPreviewSourceURL = sourceURL
        let theme = ThemeManager.shared.currentTheme
        if let existing = detoursPreviewWindow, existing.isPresented {
            existing.update(previewURL: url, title: title, theme: theme)
            return
        }
        let controller = previewWindow(theme: theme)
        if let frame {
            controller.window?.setFrame(frame, display: false)
        }
        controller.present(previewURL: url, title: title, theme: theme)
    }

    private func previewWindow(theme: Theme) -> DetoursPreviewWindowController {
        if let existing = detoursPreviewWindow { return existing }
        let controller = DetoursPreviewWindowController(theme: theme)
        if let window = controller.window, let ownerFrame = view.window?.frame {
            window.setFrameOrigin(NSPoint(
                x: ownerFrame.midX - window.frame.width / 2,
                y: ownerFrame.midY - window.frame.height / 2
            ))
        }
        controller.previewDelegate = self
        detoursPreviewWindow = controller
        return controller
    }

    private func showSystemQuickLook(in panel: QLPreviewPanel) {
        let frame = detoursPreviewWindow?.isPresented == true ? detoursPreviewWindow?.window?.frame : nil
        detoursPreviewWindow?.close(notifyingDelegate: false)
        detoursPreviewSourceURL = nil
        if !panel.isVisible {
            panel.makeKeyAndOrderFront(nil)
        }
        if let frame {
            systemQuickLookFrame = frame
        }
        panel.reloadData()
        if let frame {
            panel.setFrame(frame, display: true)
        }
    }

    func closeDetoursPreviewWindow() {
        guard let controller = detoursPreviewWindow, controller.isPresented else { return }
        controller.close(notifyingDelegate: false)
        clearQuickLookPreviewState()
        detoursPreviewSourceURL = nil
    }

    @objc func applicationWillResignActive(_ notification: Notification) {
        closePreviewsForDeactivation()
    }

    /// Closes both preview surfaces and abandons any preview still being prepared, so nothing
    /// reappears when Detours is brought back. Focus is left alone: ordering the file list's window
    /// forward now would pull it over the app that is becoming active.
    func closePreviewsForDeactivation() {
        detoursPreviewWindow?.close(notifyingDelegate: false)
        detoursPreviewSourceURL = nil
        clearQuickLookPreviewState()
        // Never create the shared panel just to close it.
        if QLPreviewPanel.sharedPreviewPanelExists() {
            QLPreviewPanel.shared()?.orderOut(nil)
        }
    }

    /// Hands the file being previewed to the macOS panel, for the times its viewer is the better
    /// one: page thumbnails for a document, or a format Detours draws more plainly than macOS does.
    ///
    /// This is a choice about the file in front of you, not a mode. Moving to another file previews
    /// it the usual way again.
    func openInSystemPreview() {
        guard let sourceURL = detoursPreviewSourceURL else { return }
        openInSystemPreview(sourceURL)
    }

    func openInSystemPreview(_ sourceURL: URL) {
        guard let panel = QLPreviewPanel.shared() else { return }
        let title = sourceURL.lastPathComponent
        quickLookRequestID = UUID()
        quickLookPreviewItems = [DetoursQuickLookItem(url: sourceURL, title: title)]
        showSystemQuickLook(in: panel)
    }

    var canOpenInSystemPreview: Bool {
        detoursPreviewSourceURL != nil && detoursPreviewWindow?.isPresented == true
    }

    func refreshQuickLookPanel() {
        if let previewWindow = detoursPreviewWindow, previewWindow.isPresented {
            if let remoteItem = selectedRemoteQuickLookItem(),
               let panel = QLPreviewPanel.shared() {
                startRemoteQuickLook(for: remoteItem, panel: panel)
                return
            }
            clearRemoteQuickLookState()
            let urls = selectedURLs
            guard !urls.isEmpty else {
                // A remote folder has no local URL and is deliberately not downloaded as a file.
                // Closing here is the only valid preview state. Starting the spinner before the
                // empty local-generation call returns would leave it running forever.
                closeDetoursPreviewWindow()
                view.window?.makeKeyAndOrderFront(nil)
                view.window?.makeFirstResponder(tableView)
                return
            }
            startLocalQuickLookGeneration(urls: urls, panel: QLPreviewPanel.shared())
            return
        }
        guard let panel = QLPreviewPanel.shared(), panel.isVisible else { return }
        if let remoteItem = selectedRemoteQuickLookItem() {
            startRemoteQuickLook(for: remoteItem, panel: panel)
            return
        }
        clearRemoteQuickLookState()
        startLocalQuickLookGeneration(urls: selectedURLs, panel: panel)
    }

    // MARK: - Quick Look Test Hooks

    func startLocalQuickLookGenerationForTesting(urls: [URL]) {
        startLocalQuickLookGeneration(urls: urls, panel: nil)
    }

    func prepareRemoteQuickLookPreviewForTesting(downloadedURL: URL, displayName: String) async throws {
        let generated = try await quickLookPreviewGenerator.previewURL(for: DetoursPreviewRequest(
            sourceURL: downloadedURL,
            displayName: displayName,
            theme: ThemeManager.shared.currentTheme,
            fontSize: ThemeManager.shared.fontSize,
            context: .remote,
            wrapLines: SettingsManager.shared.previewWrapLines
        ))
        quickLookPreviewItems = [DetoursQuickLookItem(url: generated, title: displayName)]
    }

    var quickLookPreviewURLsForTesting: [URL] {
        quickLookPreviewItems.compactMap(\.previewItemURL)
    }

    var quickLookPreviewTitlesForTesting: [String] {
        quickLookPreviewItems.compactMap(\.previewItemTitle)
    }

    var quickLookGenerationTaskIsActiveForTesting: Bool {
        quickLookGenerationTask != nil
    }
}

// MARK: - DetoursPreviewWindowDelegate

extension FileListViewController: DetoursPreviewWindowDelegate {
    func previewWindowDidRequestSystemPreview() {
        openInSystemPreview()
    }

    func previewWindowDidRequestClose() {
        detoursPreviewWindow?.close(notifyingDelegate: false)
        detoursPreviewSourceURL = nil
        clearQuickLookPreviewState()
        view.window?.makeKeyAndOrderFront(nil)
        view.window?.makeFirstResponder(tableView)
    }

    func previewWindowDidRequestMoveSelection(down: Bool) {
        let current = tableView.selectedRow
        let rowCount = tableView.numberOfRows
        let target = down ? current + 1 : current - 1
        guard target >= 0, target < rowCount else { return }
        tableView.selectRowIndexes(IndexSet(integer: target), byExtendingSelection: false)
        tableView.scrollRowToVisible(target)
    }

    func previewWindowDidRequestWrapToggle() {
        SettingsManager.shared.previewWrapLines.toggle()
        refreshQuickLookPanel()
    }
}
