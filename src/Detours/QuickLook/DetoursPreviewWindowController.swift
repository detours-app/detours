import AppKit
import PDFKit
import QuartzCore
import WebKit

// lint-ignore: max-lines -- Preview surfaces share one window, loading state and keyboard lifecycle.

@MainActor
protocol DetoursPreviewWindowDelegate: AnyObject {
    func previewWindowDidRequestClose()
    func previewWindowDidRequestMoveSelection(down: Bool)
    func previewWindowDidRequestWrapToggle()
    func previewWindowDidRequestSystemPreview()
}

/// Shows previews Detours generates itself, instead of handing them to the system preview panel.
///
/// The system panel draws a blank white page before the preview document exists, which is seen as a
/// white rectangle every time a file is opened or moved between. That background belongs to the
/// panel, not to the document, so no amount of work on the document reaches it. Here the background
/// is the theme colour from the moment the window exists, and moving to the next file loads into the
/// same view, which keeps showing the previous file until the next one has drawn.
@MainActor
final class DetoursPreviewWindowController: NSWindowController {
    static let frameAutosaveName = "DetoursPreviewWindow"

    weak var previewDelegate: DetoursPreviewWindowDelegate?

    /// Two views, one shown and one loading. The loading view stays attached at zero opacity, then
    /// WebKit is asked to produce an image of its finished page. That image covers the swap while
    /// the live WebKit layer crosses real display refreshes, so its remote surface cannot flash.
    private lazy var visibleWebView = Self.makePreviewWebView(theme: currentTheme, chunkHandler: chunkHandler)
    private lazy var loadingWebView = Self.makePreviewWebView(theme: currentTheme, chunkHandler: chunkHandler)
    private(set) var hasPreparedWebViews = false
    private let pdfPreview = DetoursPDFPreviewView()
    private var hasShownAnything = false
    private var currentTheme: Theme
    /// The load that is actually a file being previewed. The views are also given blank pages, to
    /// warm them and to clear a retired one, and those must not be mistaken for a file arriving:
    /// they would stop the spinner and put a blank page on screen as though it were content.
    private var previewNavigation: WKNavigation?
    /// Identifies the current requested file independently of WKNavigation. A navigation can finish
    /// and start its drawn-frame wait just before an arrow key asks the same view to load another
    /// file; the generation keeps that stale readiness callback from revealing the newer load early.
    private var previewGeneration = 0
    private var readinessTask: Task<Void, Never>?
    private let snapshotCover = PreviewSnapshotView()
    private var snapshotCoverDisplayLink: CADisplayLink?
    private var snapshotCoverFramesRemaining = 0
    private(set) var hasUsedSnapshotCover = false
    private(set) var completedSnapshotHandoffFrames = 0
    private let chunkHandler = DetoursPreviewChunkHandler()
    /// Set while a preview has been asked for but the window is not on screen yet.
    private var waitingToAppear = false
    private let spinner = NSProgressIndicator()
    private let spinnerPlate: SpinnerPlate
    private var keyMonitor: Any?
    private var mouseMonitor: Any?
    /// PDFKit draws the selected thumbnail in the same grey whether or not the thumbnails have
    /// focus. This accent ring over it shows when Up and Down turn pages rather than files.
    private let pageFocusRing = PageFocusRingView()
    private var firstResponderObservation: NSKeyValueObservation?
    private var spinnerDelay: Timer?
    /// True while keyboard focus is in a multi-page PDF's page thumbnails, whether Tab or a click put
    /// it there. Up and Down then turn pages instead of moving through files.
    var isNavigatingPDFPages: Bool {
        guard canNavigatePDFPages, let focused = window?.firstResponder as? NSView else { return false }
        return focused.isDescendant(of: pdfPreview.thumbnails)
    }

    /// How long a preview may take before it is worth saying anything. Below this the file is on
    /// screen almost at once, and a spinner appearing and vanishing again is just a flicker.
    static let spinnerDelay: TimeInterval = 0.35

    var isPresented: Bool { window?.isVisible ?? false }

    init(theme: Theme, frameAutosaveName: String = DetoursPreviewWindowController.frameAutosaveName) {
        currentTheme = theme

        let window = PreviewWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 700),
            // Not a full-size content view: the file's own heading sits at the top of the page, and
            // with content running under the titlebar it collided with the window buttons.
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.titlebarAppearsTransparent = true
        // The file name belongs in the titlebar, where a window title goes, rather than being drawn
        // into the page as well.
        window.titleVisibility = .visible
        window.isMovableByWindowBackground = true
        window.backgroundColor = theme.content
        window.isOpaque = true
        window.hidesOnDeactivate = false
        window.level = .floating
        window.isRestorable = false
        window.tabbingMode = .disallowed

        spinner.style = .spinning
        spinner.controlSize = .large
        spinner.isDisplayedWhenStopped = false
        spinner.translatesAutoresizingMaskIntoConstraints = false

        // The spinner sits over the file it is waiting on, and over a dense page of text it simply
        // disappears. It gets a plate of its own so it reads against anything behind it.
        spinnerPlate = SpinnerPlate.wrapping(spinner, theme: theme)
        spinnerPlate.isHidden = true

        let container = BackgroundView(color: theme.content)
        pdfPreview.isHidden = true
        container.addSubview(pdfPreview)
        NSLayoutConstraint.activate([
            pdfPreview.topAnchor.constraint(equalTo: container.topAnchor),
            pdfPreview.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            pdfPreview.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            pdfPreview.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        snapshotCover.translatesAutoresizingMaskIntoConstraints = false
        snapshotCover.imageScaling = .scaleAxesIndependently
        snapshotCover.isHidden = true
        snapshotCover.backgroundColor = theme.content
        container.addSubview(snapshotCover)
        NSLayoutConstraint.activate([
            snapshotCover.topAnchor.constraint(equalTo: container.topAnchor),
            snapshotCover.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            snapshotCover.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            snapshotCover.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        container.addSubview(spinnerPlate)
        NSLayoutConstraint.activate([
            spinnerPlate.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            spinnerPlate.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])
        window.contentView = container

        super.init(window: window)
        window.delegate = self
        pageFocusRing.color = theme.accent
        firstResponderObservation = window.observe(\.firstResponder) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.updatePageFocusRing() }
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(pdfPageDidChange(_:)), name: .PDFViewPageChanged, object: nil
        )
        // The preview is shown directly rather than through showWindow(_:), so engage frame
        // autosave on the adopted window and restore it explicitly. Center only the initial default;
        // subsequent controllers preserve the size and position the reader chose.
        window.setFrameAutosaveName(frameAutosaveName)
        if !window.setFrameUsingName(frameAutosaveName) {
            window.center()
        }
    }

    private func prepareWebViews() {
        guard !hasPreparedWebViews, let container = window?.contentView else { return }
        hasPreparedWebViews = true
        for web in [loadingWebView, visibleWebView] {
            web.alphaValue = 0
            web.navigationDelegate = self
            container.addSubview(web, positioned: .below, relativeTo: pdfPreview)
            NSLayoutConstraint.activate([
                web.topAnchor.constraint(equalTo: container.topAnchor),
                web.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                web.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                web.bottomAnchor.constraint(equalTo: container.bottomAnchor)
            ])
            web.loadHTMLString(Self.blankDocument(for: currentTheme), baseURL: nil)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func present(previewURL: URL, title: String, theme: Theme) {
        prepare(title: title, theme: theme)
        load(previewURL: previewURL)
    }

    /// Opens the themed shell while a remote file is still being downloaded. The delayed spinner
    /// supplies progress without ever borrowing the system Quick Look panel and its white page.
    func prepare(title: String, theme: Theme) {
        startWatchingKeys()
        applyTheme(theme)
        beginLoading()
        window?.title = title
        // A newly made window is not put on screen until it has something to show: either the file
        // itself, or the spinner once the wait is long enough to be worth showing. A window is
        // handed to the screen the moment it is ordered front, drawn or not, and an undrawn window
        // is white. That could only ever be seen on the first preview, because the window is made
        // once and reused after that, which is exactly when it was reported.
        window?.contentView?.layoutSubtreeIfNeeded()
        window?.displayIfNeeded()
        if window?.isVisible == true {
            window?.makeKeyAndOrderFront(nil)
        } else {
            // Put the window into the compositor at zero opacity first, then reveal the complete
            // window only after the page or spinner is ready. This hides the system's cold first
            // window frame while still giving WebKit a real window to render into.
            waitingToAppear = true
            window?.alphaValue = 0
            window?.makeKeyAndOrderFront(nil)
        }
    }

    /// Loads the next file into the same view. Nothing is torn down, so the view keeps showing the
    /// file it already has until the next one has drawn, with no blank stage between them.
    func update(previewURL: URL, title: String, theme: Theme) {
        applyTheme(theme)
        beginLoading()
        window?.title = title
        load(previewURL: previewURL)
    }

    /// Keys are taken before they are handed to any window.
    ///
    /// Claiming them on the window itself is too late: the web view treats the arrow keys as
    /// scrolling and space as paging, and it consumed them before the window's own handling ran, so
    /// the preview could be neither moved through nor closed. Page Up and Page Down are deliberately
    /// left alone so they still scroll the file being read.
    private func startWatchingKeys() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.window?.isKeyWindow == true else { return event }
            return self.handleKeyDown(event) ? nil : event
        }
        // A thumbnail is an image that never takes focus itself, so a click on one would leave
        // focus wherever it was. The thumbnail list takes it instead, as Tab would give it.
        mouseMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            self?.focusThumbnailsIfClicked(event)
            return event
        }
    }

    private func stopWatchingKeys() {
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        if let mouseMonitor {
            NSEvent.removeMonitor(mouseMonitor)
            self.mouseMonitor = nil
        }
    }

    private func focusThumbnailsIfClicked(_ event: NSEvent) {
        guard let window, event.window === window, canNavigatePDFPages,
              let focusable = pdfPreview.thumbnails.pageList else { return }
        let point = pdfPreview.thumbnails.convert(event.locationInWindow, from: nil)
        guard pdfPreview.thumbnails.bounds.contains(point) else { return }
        window.makeFirstResponder(focusable)
    }

    /// Starts waiting on a preview. Covers both halves of the wait: preparing the file, and the
    /// view reading it. Nothing is shown straight away, so a file that appears at once never
    /// flashes a spinner.
    func beginLoading() {
        guard !isShowingSpinner else { return }
        spinnerDelay?.invalidate()
        spinnerDelay = Timer.scheduledTimer(withTimeInterval: Self.spinnerDelay, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.showSpinner() }
        }
    }

    func endLoading() {
        spinnerDelay?.invalidate()
        spinnerDelay = nil
        isShowingSpinner = false
        spinnerPlate.isHidden = true
        spinner.stopAnimation(nil)
    }

    private(set) var isShowingSpinner = false

    private func showSpinner() {
        spinnerDelay = nil
        isShowingSpinner = true
        spinnerPlate.isHidden = false
        spinner.startAnimation(nil)
        // Long enough a wait that the window should be seen, and by now it has had time to draw.
        appearIfWaiting()
    }

    private func appearIfWaiting() {
        guard waitingToAppear else { return }
        waitingToAppear = false
        window?.contentView?.layoutSubtreeIfNeeded()
        window?.displayIfNeeded()
        window?.alphaValue = 1
    }

    func close(notifyingDelegate: Bool) {
        waitingToAppear = false
        readinessTask?.cancel()
        readinessTask = nil
        dismissSnapshotCover()
        previewGeneration &+= 1
        endLoading()
        stopWatchingKeys()
        pdfPreview.clear()
        pdfPreview.isHidden = true
        guard window?.isVisible == true else { return }
        if !notifyingDelegate {
            window?.delegate = nil
        }
        window?.orderOut(nil)
        window?.delegate = self
    }

    private static func makePreviewWebView(theme: Theme, chunkHandler: DetoursPreviewChunkHandler) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        // The rest of a long file is served to the page on request rather than carried inside it.
        configuration.setURLSchemeHandler(chunkHandler, forURLScheme: DetoursPreviewChunkHandler.scheme)
        configuration.suppressesIncrementalRendering = true
        let web = WKWebView(frame: NSRect(x: 0, y: 0, width: 900, height: 700), configuration: configuration)
        // A web view is white before it has drawn anything, whatever the page says, and setting a
        // colour on it afterwards does not help. Turning its own drawing off lets the theme colour
        // painted behind it show through instead. This is the accepted way to do it on this
        // platform and it was lost in an earlier rewrite of this file, which is what brought the
        // white back on every file.
        web.setValue(false, forKey: "drawsBackground")
        web.underPageBackgroundColor = theme.content
        web.allowsBackForwardNavigationGestures = false
        web.translatesAutoresizingMaskIntoConstraints = false
        web.wantsLayer = true
        web.layer?.backgroundColor = theme.content.cgColor
        return web
    }

    private func load(previewURL: URL) {
        readinessTask?.cancel()
        readinessTask = nil
        previewGeneration &+= 1
        previewNavigation = nil
        // Another file starts out moving through files. A web preview takes focus only once it has
        // drawn, so focus leaves the thumbnails now rather than turning the old PDF's pages meanwhile.
        if isNavigatingPDFPages {
            window?.makeFirstResponder(pdfPreview.pdfView)
        }
        if previewURL.pathExtension.lowercased() == "pdf" {
            do {
                try pdfPreview.load(previewURL)
                dismissSnapshotCover()
                if hasPreparedWebViews {
                    visibleWebView.alphaValue = 0
                    loadingWebView.alphaValue = 0
                }
                pdfPreview.isHidden = false
                hasShownAnything = true
                window?.contentView?.layoutSubtreeIfNeeded()
                pdfPreview.showFirstPage()
                appearIfWaiting()
                window?.makeFirstResponder(pdfPreview.pdfView)
                endLoading()
            } catch {
                endLoading()
                FileOperationQueue.shared.presentError(error)
            }
            return
        }
        prepareWebViews()
        // Only this preview's own folder may be served to the page.
        chunkHandler.directory = previewURL.deletingLastPathComponent()
        // Read access covers the preview's own folder so its stylesheets and scripts resolve.
        previewNavigation = loadingWebView.loadFileURL(
            previewURL,
            allowingReadAccessTo: previewURL.deletingLastPathComponent()
        )
    }

    /// Brings the freshly loaded file forward and retires the one it replaces.
    private func swapInLoadedView(snapshot: NSImage) {
        let retired = visibleWebView
        // takeSnapshot proves that WebKit can render the document, but the remote layer shown by the
        // window can still trail that render. Put the known-good image on top before changing either
        // web view. It is an ordinary AppKit image, so it does not depend on WebKit's compositor.
        snapshotCover.image = snapshot
        snapshotCover.isHidden = false
        hasUsedSnapshotCover = true
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0
            loadingWebView.alphaValue = 1
            loadingWebView.superview?.addSubview(loadingWebView, positioned: .above, relativeTo: retired)
            retired.alphaValue = 0
            snapshotCover.superview?.addSubview(snapshotCover, positioned: .above, relativeTo: loadingWebView)
            spinnerPlate.superview?.addSubview(spinnerPlate, positioned: .above, relativeTo: snapshotCover)
        }
        visibleWebView = loadingWebView
        loadingWebView = retired
        pdfPreview.isHidden = true
        pdfPreview.clear(keepingRecentDocuments: true)
        window?.makeFirstResponder(visibleWebView)
        hasShownAnything = true
        window?.contentView?.layoutSubtreeIfNeeded()
        window?.contentView?.displayIfNeeded()
        appearIfWaiting()
        beginSnapshotHandoff()
        // The retired view still holds the file it was showing. It is emptied to the theme colour
        // straight away, because the next file goes into this same view, and a view is finished
        // loading a moment before it has drawn: whatever it still held was appearing for an instant
        // as the previous file flashing back.
        loadingWebView.loadHTMLString(Self.blankDocument(for: currentTheme), baseURL: nil)
    }

    /// Keeps the rendered image over the live page until the live WebKit layer has been present for
    /// several actual refreshes of this window's display. Counting refreshes instead of dispatching
    /// after a guessed duration works at the display's real cadence and includes the high-resolution
    /// external display where the remote-layer race is observable.
    private func beginSnapshotHandoff() {
        snapshotCoverDisplayLink?.invalidate()
        snapshotCoverFramesRemaining = 6
        completedSnapshotHandoffFrames = 0
        let displayLink = snapshotCover.displayLink(
            target: self,
            selector: #selector(snapshotCoverDisplayLinkDidFire(_:))
        )
        snapshotCoverDisplayLink = displayLink
        displayLink.add(to: .main, forMode: .common)
    }

    @objc private func snapshotCoverDisplayLinkDidFire(_ displayLink: CADisplayLink) {
        guard displayLink === snapshotCoverDisplayLink else {
            displayLink.invalidate()
            return
        }
        snapshotCoverFramesRemaining -= 1
        completedSnapshotHandoffFrames += 1
        guard snapshotCoverFramesRemaining <= 0 else { return }
        dismissSnapshotCover()
    }

    private func dismissSnapshotCover() {
        snapshotCoverDisplayLink?.invalidate()
        snapshotCoverDisplayLink = nil
        snapshotCoverFramesRemaining = 0
        snapshotCover.isHidden = true
        snapshotCover.image = nil
    }

    private static func blankDocument(for theme: Theme) -> String {
        let hex = theme.content.usingColorSpace(.deviceRGB).map {
            String(
                format: "#%02X%02X%02X",
                Int(($0.redComponent * 255).rounded()),
                Int(($0.greenComponent * 255).rounded()),
                Int(($0.blueComponent * 255).rounded())
            )
        } ?? "#000000"
        return "<html><body style=\"margin:0;background:\(hex)\"></body></html>"
    }

    /// What is on screen, for tests: nothing until a file has crossed a drawn-frame boundary.
    var showsLoadedContent: Bool {
        hasShownAnything && (!pdfPreview.isHidden || (hasPreparedWebViews && visibleWebView.alphaValue == 1))
    }

    var previewWebViewsForTesting: [WKWebView] {
        prepareWebViews()
        return [visibleWebView, loadingWebView]
    }
    var visiblePreviewWebViewForTesting: WKWebView {
        prepareWebViews()
        return visibleWebView
    }
    var loadingPreviewWebViewForTesting: WKWebView {
        prepareWebViews()
        return loadingWebView
    }
    var isShowingSnapshotCoverForTesting: Bool { !snapshotCover.isHidden && snapshotCover.image != nil }

    fileprivate func finishLoad(in web: WKWebView, navigation: WKNavigation?) -> Bool {
        guard web === loadingWebView, navigation === previewNavigation, previewNavigation != nil else {
            return false
        }
        previewNavigation = nil
        let generation = previewGeneration
        readinessTask?.cancel()
        readinessTask = Task { @MainActor [weak self, weak web] in
            guard let web else { return }
            // didFinish means the resource load ended; it does not mean WebKit has rendered the
            // resulting page. Asking for a snapshot forces WebKit to produce a native image of its
            // current contents, and unlike requestAnimationFrame it also completes when an
            // opacity-zero view is being throttled by the compositor.
            let snapshot: NSImage
            do {
                snapshot = try await web.takeSnapshot(configuration: nil)
            } catch {
                guard
                    let self,
                    !Task.isCancelled,
                    generation == self.previewGeneration,
                    web === self.loadingWebView
                else { return }
                // A failed render is not readiness. Keep the current page (or the themed spinner on
                // first use) rather than exposing a frame WebKit could not turn into an image.
                self.readinessTask = nil
                return
            }
            guard
                let self,
                !Task.isCancelled,
                generation == self.previewGeneration,
                web === self.loadingWebView
            else { return }
            self.readinessTask = nil
            self.swapInLoadedView(snapshot: snapshot)
            self.endLoading()
        }
        return true
    }

    fileprivate func failLoad(in web: WKWebView, navigation: WKNavigation?) {
        guard web === loadingWebView, navigation === previewNavigation, previewNavigation != nil else {
            return
        }
        previewNavigation = nil
        readinessTask?.cancel()
        readinessTask = nil
        // A navigation failure has no rendered page to hand off. Keep the current page, or the
        // themed loading state on first use, rather than exposing WebKit's failed blank surface.
        endLoading()
    }

    /// True while the views hold nothing but the theme colour, for tests.
    var holdsOnlyBlankDocuments: Bool { !hasShownAnything }

    private func applyTheme(_ theme: Theme) {
        currentTheme = theme
        // The spinner takes its contrast from the appearance of the view it sits in, and the theme
        // can be dark while the system is light, so the container is told which it is.
        window?.contentView?.appearance = NSAppearance(named: theme.isDark ? .darkAqua : .aqua)
        spinnerPlate.apply(theme: theme)
        pdfPreview.applyTheme(theme)
        pageFocusRing.color = theme.accent
        snapshotCover.backgroundColor = theme.content
        if hasPreparedWebViews {
            for web in [visibleWebView, loadingWebView] {
                web.underPageBackgroundColor = theme.content
                web.layer?.backgroundColor = theme.content.cgColor
            }
        }
        window?.backgroundColor = theme.content
        (window?.contentView as? BackgroundView)?.color = theme.content
    }

    /// A PDF shows page thumbnails only when it has more than one page, and only then is there
    /// anything for Tab to move to.
    private var canNavigatePDFPages: Bool {
        !pdfPreview.isHidden && !pdfPreview.thumbnails.isHidden
            && (pdfPreview.pdfView.document?.pageCount ?? 0) > 1
    }

    /// Tab and Shift-Tab move between the two places the arrow keys can act: the files in the list
    /// and the pages of the PDF being shown. With only two stops, either direction reaches the other.
    private func togglePDFPageNavigation() -> Bool {
        if isNavigatingPDFPages {
            window?.makeFirstResponder(pdfPreview.pdfView)
            return true
        }
        guard canNavigatePDFPages, let thumbnails = pdfPreview.thumbnails.pageList else { return false }
        window?.makeFirstResponder(thumbnails)
        return true
    }

    @objc private func pdfPageDidChange(_ notification: Notification) {
        guard notification.object as? PDFView === pdfPreview.pdfView else { return }
        updatePageFocusRing()
    }

    /// Puts the accent ring over the current page's thumbnail while the thumbnails have focus, and
    /// takes it away otherwise. The ring lives in the page list, so it scrolls with the thumbnails.
    private func updatePageFocusRing() {
        guard isNavigatingPDFPages,
              let list = pdfPreview.thumbnails.pageList,
              let document = pdfPreview.pdfView.document,
              let page = pdfPreview.pdfView.currentPage else {
            pageFocusRing.removeFromSuperview()
            return
        }
        let indexPath = IndexPath(item: document.index(for: page), section: 0)
        let frame: NSRect
        if let item = list.item(at: indexPath)?.view {
            // PDFKit's grey ring sits four points outside the page image.
            let image = item.subviews.first { $0 is NSImageView } ?? item
            frame = list.convert(image.frame, from: item).insetBy(dx: -4, dy: -4)
        } else if let itemFrame = list.layoutAttributesForItem(at: indexPath)?.frame {
            frame = itemFrame
        } else {
            pageFocusRing.removeFromSuperview()
            return
        }
        if pageFocusRing.superview !== list {
            list.addSubview(pageFocusRing)
        }
        pageFocusRing.frame = frame
    }

    /// Where the accent ring is drawn in the page list, or nil when it is not shown, for tests.
    var pageFocusRingFrameForTesting: NSRect? {
        pageFocusRing.superview == nil ? nil : pageFocusRing.frame
    }

    private func turnPDFPage(down: Bool) {
        let pdfView = pdfPreview.pdfView
        if down, pdfView.canGoToNextPage {
            pdfView.goToNextPage(nil)
        } else if !down, pdfView.canGoToPreviousPage {
            pdfView.goToPreviousPage(nil)
        }
    }

    func handleKeyDown(_ event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .shift, .control, .option])
        switch event.keyCode {
        case 53, 49: // Escape, Space
            guard modifiers.isEmpty else { return false }
            previewDelegate?.previewWindowDidRequestClose()
            return true
        case 48: // Tab
            guard modifiers.isEmpty || modifiers == .shift else { return false }
            return togglePDFPageNavigation()
        case 126, 125: // Up arrow, Down arrow
            guard modifiers.isEmpty else { return false }
            let down = event.keyCode == 125
            if isNavigatingPDFPages {
                turnPDFPage(down: down)
            } else {
                previewDelegate?.previewWindowDidRequestMoveSelection(down: down)
            }
            return true
        case 13: // W
            guard modifiers == .option else { return false }
            previewDelegate?.previewWindowDidRequestWrapToggle()
            return true
        case 35: // P
            guard modifiers == .option else { return false }
            previewDelegate?.previewWindowDidRequestSystemPreview()
            return true
        default:
            return false
        }
    }
}

extension DetoursPreviewWindowController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        _ = finishLoad(in: webView, navigation: navigation)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        failLoad(in: webView, navigation: navigation)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        failLoad(in: webView, navigation: navigation)
    }
}

extension DetoursPreviewWindowController: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        previewDelegate?.previewWindowDidRequestClose()
    }
}

/// Paints the theme colour behind the web view so there is never an unpainted moment.
private final class BackgroundView: NSView {
    var color: NSColor {
        didSet { layer?.backgroundColor = color.cgColor }
    }

    init(color: NSColor) {
        self.color = color
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = color.cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// A local AppKit surface that carries WebKit's rendered snapshot across the remote-layer swap.
/// It never accepts a hit, so scrolling and keyboard interaction continue in the live web view.
private final class PreviewSnapshotView: NSImageView {
    var backgroundColor: NSColor {
        didSet { layer?.backgroundColor = backgroundColor.cgColor }
    }

    init() {
        backgroundColor = .clear
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = backgroundColor.cgColor
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// An accent outline that never takes a click, so the thumbnail under it still receives it.
private final class PageFocusRingView: NSView {
    var color: NSColor = .controlAccentColor {
        didSet { needsDisplay = true }
    }

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.borderWidth = 4
        layer?.cornerRadius = 5
    }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.borderColor = color.cgColor
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

private final class PreviewWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}

private extension NSView {
    /// The list of pages PDFKit keeps inside its thumbnail view. Focus goes to the list rather than
    /// the scroll view around it, which also accepts focus, so the selected page is drawn the way a
    /// focused list draws its selection.
    var pageList: NSCollectionView? {
        if let list = self as? NSCollectionView { return list }
        for subview in subviews {
            if let list = subview.pageList { return list }
        }
        return nil
    }
}
