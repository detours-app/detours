import AppKit
import Darwin
import PDFKit

@MainActor
final class DetoursPDFPreviewView: NSView {
    var pdfView: PDFView { surface.pdfView }
    var thumbnails: PDFThumbnailView { surface.thumbnails }
    var onPageFailure: (() -> Void)?
    private var surface = PDFSurface()
    private var currentDocument: CachedDocument?
    private var recentDocuments: [CachedDocument] = []
    private var isPreparingPages = false
    /// PDFKit draws the selected thumbnail in the same grey whether or not the thumbnails have
    /// focus. This accent ring over it shows when Up and Down turn pages rather than files.
    private let pageFocusRing = PageFocusRingView()
    private var firstResponderObservation: NSKeyValueObservation?

    private struct FileVersion: Equatable {
        let device: Int32
        let inode: UInt64
        let byteCount: Int64
        let modifiedSeconds: Int
        let modifiedNanoseconds: Int
        let changedSeconds: Int
        let changedNanoseconds: Int

        init(_ url: URL) throws {
            var info = stat()
            guard url.path.withCString({ fstatat(AT_FDCWD, $0, &info, 0) }) == 0 else {
                throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno), userInfo: [NSURLErrorKey: url])
            }
            device = info.st_dev
            inode = info.st_ino
            byteCount = info.st_size
            modifiedSeconds = info.st_mtimespec.tv_sec
            modifiedNanoseconds = info.st_mtimespec.tv_nsec
            changedSeconds = info.st_ctimespec.tv_sec
            changedNanoseconds = info.st_ctimespec.tv_nsec
        }
    }

    @MainActor
    private final class CachedDocument {
        let url: URL
        let version: FileVersion
        let document: PDFDocument
        let surface = PDFSurface()
        var preparedPages: Set<Int> = [0]

        init(url: URL, version: FileVersion, document: PDFDocument) {
            self.url = url
            self.version = version
            self.document = document
        }
    }

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        install(surface)
        NotificationCenter.default.addObserver(
            self, selector: #selector(pageDidChange(_:)), name: .PDFViewPageChanged, object: nil
        )
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        firstResponderObservation = window?.observe(\.firstResponder) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.updatePageFocusRing() }
        }
    }

    private func install(_ surface: PDFSurface) {
        guard surface.superview == nil else { return }
        addSubview(surface)
        NSLayoutConstraint.activate([
            surface.leadingAnchor.constraint(equalTo: leadingAnchor),
            surface.trailingAnchor.constraint(equalTo: trailingAnchor),
            surface.topAnchor.constraint(equalTo: topAnchor),
            surface.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        for name in [Notification.Name.PDFViewPageChanged, .PDFViewVisiblePagesChanged] {
            NotificationCenter.default.addObserver(
                self, selector: #selector(prepareVisiblePages(_:)), name: name, object: surface.pdfView
            )
        }
    }

    private func activate(_ next: PDFSurface) {
        guard surface !== next else { return }
        let background = pdfView.backgroundColor
        let thumbnailBackground = thumbnails.backgroundColor
        surface.isHidden = true
        surface = next
        install(surface)
        pdfView.backgroundColor = background
        thumbnails.backgroundColor = thumbnailBackground
        surface.isHidden = false
    }

    private func discardUnusedSurfaces() {
        for old in subviews.compactMap({ $0 as? PDFSurface }) {
            guard old !== surface, !recentDocuments.contains(where: { $0.surface === old }) else { continue }
            NotificationCenter.default.removeObserver(self, name: nil, object: old.pdfView)
            old.pdfView.document = nil
            old.removeFromSuperview()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func load(_ url: URL) throws {
        let key = url.standardizedFileURL
        let version = try FileVersion(key)
        recentDocuments.removeAll { $0.url == key && $0.version != version }
        let cached: CachedDocument
        if let index = recentDocuments.firstIndex(where: { $0.url == key }) {
            cached = recentDocuments.remove(at: index)
            (cached.document.page(at: 0) as? DetoursScannedPDFPage)?.prepareScan()
        } else {
            cached = CachedDocument(url: key, version: version, document: try prepareDocument(url))
        }
        recentDocuments.append(cached)
        while recentDocuments.count > 3 || recentDocuments.reduce(Int64(0), { $0 + $1.version.byteCount }) > 32 * 1024 * 1024 {
            recentDocuments.removeFirst()
        }
        isPreparingPages = true
        currentDocument = cached
        activate(cached.surface)
        thumbnails.isHidden = cached.document.pageCount < 2
        surface.thumbnailWidth.constant = thumbnails.isHidden ? 0 : 110
        layoutSubtreeIfNeeded()
        if !pdfView.autoScales { pdfView.autoScales = true }
        if pdfView.document == nil { pdfView.document = cached.document }
        discardUnusedSurfaces()
        isPreparingPages = false
        try renderVisiblePages()
    }

    private func prepareDocument(_ url: URL) throws -> PDFDocument {
        guard let document = PDFDocument(url: url), document.isLocked || document.pageCount > 0 else {
            throw CocoaError(.fileReadCorruptFile, userInfo: [NSURLErrorKey: url])
        }
        document.delegate = self
        (document.page(at: 0) as? DetoursScannedPDFPage)?.prepareScan()
        if let page = document.page(at: 0), needsRendering(page) {
            let rendered = try renderedPage(page)
            document.removePage(at: 0)
            document.insert(rendered, at: 0)
        }
        return document
    }

    func showFirstPage() {
        guard let page = pdfView.document?.page(at: 0) else { return }
        let bounds = page.bounds(for: pdfView.displayBox)
        pdfView.go(to: PDFDestination(page: page, at: NSPoint(x: bounds.minX, y: bounds.maxY)))
    }

    @objc private func prepareVisiblePages(_ notification: Notification) {
        guard let changed = notification.object as? PDFView, changed === pdfView else { return }
        do {
            try renderVisiblePages()
        } catch {
            onPageFailure?()
        }
    }

    private func needsRendering(_ page: PDFPage) -> Bool {
        page.annotations.contains { $0.type != "Link" }
    }

    private func renderVisiblePages() throws {
        guard !isPreparingPages, let cached = currentDocument,
              let document = pdfView.document, document === cached.document else { return }
        var pages = pdfView.visiblePages
        if let current = pdfView.currentPage { pages.append(current) }
        let indexes = Set(pages.map { document.index(for: $0) })
            .filter { $0 < document.pageCount && !cached.preparedPages.contains($0) }
        guard !indexes.isEmpty else { return }
        isPreparingPages = true
        defer { isPreparingPages = false }

        let destination = pdfView.currentDestination
        let destinationIndex = destination?.page.map { document.index(for: $0) }
        var changed = false
        for index in indexes.sorted() {
            guard let page = document.page(at: index) else { continue }
            (page as? DetoursScannedPDFPage)?.prepareScan()
            if needsRendering(page) {
                let rendered = try renderedPage(page)
                document.removePage(at: index)
                document.insert(rendered, at: index)
                changed = true
            }
            cached.preparedPages.insert(index)
        }
        guard changed else { return }
        pdfView.layoutDocumentView()
        if let destination, let destinationIndex,
           let page = document.page(at: destinationIndex) {
            pdfView.go(to: PDFDestination(page: page, at: destination.point))
        }
    }

    /// PDFView rasterizes annotation overlays at a lower resolution than its page tiles. Drawing
    /// them into a PDF context keeps their text and paths in the page's scalable display content.
    private func renderedPage(_ source: PDFPage) throws -> PDFPage {
        guard let drawingPage = source.copy() as? PDFPage else {
            throw CocoaError(.fileReadCorruptFile)
        }
        drawingPage.rotation = 0
        var mediaBox = source.bounds(for: .mediaBox)
        let data = NSMutableData()
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        context.beginPDFPage(nil)
        context.translateBy(x: mediaBox.minX, y: mediaBox.minY)
        context.interpolationQuality = .high
        context.setShouldAntialias(true)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        drawingPage.draw(with: .mediaBox, to: context)
        NSGraphicsContext.restoreGraphicsState()
        context.endPDFPage()
        context.closePDF()
        guard let document = PDFDocument(data: data as Data), let page = document.page(at: 0) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        page.rotation = source.rotation
        for box in [PDFDisplayBox.cropBox, .bleedBox, .trimBox, .artBox] {
            page.setBounds(source.bounds(for: box), for: box)
        }
        for annotation in source.annotations where annotation.type == "Link" {
            guard let link = annotation.copy() as? PDFAnnotation else {
                throw CocoaError(.fileReadCorruptFile)
            }
            page.addAnnotation(link)
        }
        return page
    }

    func clear(keepingRecentDocuments: Bool = false) {
        currentDocument = nil
        if !keepingRecentDocuments { recentDocuments.removeAll() }
        activate(PDFSurface())
        discardUnusedSurfaces()
    }

    func applyTheme(_ theme: Theme) {
        for content in subviews.compactMap({ $0 as? PDFSurface }) {
            content.pdfView.backgroundColor = theme.content
            content.thumbnails.backgroundColor = theme.content
        }
        pageFocusRing.color = theme.accent
    }

    // MARK: - Page navigation

    /// A PDF shows page thumbnails only when it has more than one page, and only then is there
    /// anything for the keyboard to move to.
    var canNavigatePages: Bool {
        !isHidden && !thumbnails.isHidden && (pdfView.document?.pageCount ?? 0) > 1
    }

    /// True while keyboard focus is in a multi-page PDF's page thumbnails, whether Tab or a click put
    /// it there. Up and Down then turn pages instead of moving through files.
    var isNavigatingPages: Bool {
        guard canNavigatePages, let focused = window?.firstResponder as? NSView else { return false }
        return focused.isDescendant(of: thumbnails)
    }

    /// Moves keyboard focus between the page and its thumbnails, the two places the arrow keys can
    /// act. Returns false when the document has no thumbnails to move to.
    func togglePageNavigation() -> Bool {
        if isNavigatingPages {
            window?.makeFirstResponder(pdfView)
            return true
        }
        guard canNavigatePages, let list = thumbnails.pageList else { return false }
        window?.makeFirstResponder(list)
        return true
    }

    /// Hands focus back to the page, so the arrow keys move through files again.
    func leavePageNavigation() {
        if isNavigatingPages {
            window?.makeFirstResponder(pdfView)
        }
    }

    /// A thumbnail is an image that never takes focus itself, so a click on one would leave focus
    /// wherever it was. The thumbnail list takes it instead, as Tab would give it.
    func focusPagesIfClicked(_ event: NSEvent) {
        guard let window, event.window === window, canNavigatePages,
              let list = thumbnails.pageList else { return }
        let point = thumbnails.convert(event.locationInWindow, from: nil)
        guard thumbnails.bounds.contains(point) else { return }
        window.makeFirstResponder(list)
    }

    func turnPage(down: Bool) {
        if down, pdfView.canGoToNextPage {
            pdfView.goToNextPage(nil)
        } else if !down, pdfView.canGoToPreviousPage {
            pdfView.goToPreviousPage(nil)
        }
    }

    /// Where the accent ring is drawn in the page list, or nil when it is not shown.
    var pageFocusRingFrame: NSRect? {
        pageFocusRing.superview == nil ? nil : pageFocusRing.frame
    }

    @objc private func pageDidChange(_ notification: Notification) {
        guard notification.object as? PDFView === pdfView else { return }
        updatePageFocusRing()
    }

    /// Puts the accent ring over the current page's thumbnail while the thumbnails have focus, and
    /// takes it away otherwise. The ring lives in the page list, so it scrolls with the thumbnails.
    private func updatePageFocusRing() {
        guard isNavigatingPages,
              let list = thumbnails.pageList,
              let document = pdfView.document,
              let page = pdfView.currentPage else {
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
}

extension DetoursPDFPreviewView: PDFDocumentDelegate {
    nonisolated func classForPage() -> AnyClass { DetoursScannedPDFPage.self }
}

@MainActor
private final class PDFSurface: NSView {
    let pdfView = PDFView()
    let thumbnails: PDFThumbnailView
    let thumbnailWidth: NSLayoutConstraint

    init() {
        let thumbnails = PDFThumbnailView()
        self.thumbnails = thumbnails
        thumbnailWidth = thumbnails.widthAnchor.constraint(equalToConstant: 110)
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        pdfView.translatesAutoresizingMaskIntoConstraints = false
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.autoScales = true
        pdfView.setAccessibilityIdentifier("pdfPreview")
        thumbnails.translatesAutoresizingMaskIntoConstraints = false
        thumbnails.pdfView = pdfView
        thumbnails.thumbnailSize = NSSize(width: 80, height: 110)
        thumbnails.allowsDragging = false
        thumbnails.setAccessibilityIdentifier("pdfPageThumbnails")
        addSubview(thumbnails)
        addSubview(pdfView)
        NSLayoutConstraint.activate([
            thumbnails.leadingAnchor.constraint(equalTo: leadingAnchor),
            thumbnails.topAnchor.constraint(equalTo: topAnchor),
            thumbnails.bottomAnchor.constraint(equalTo: bottomAnchor),
            thumbnailWidth,
            pdfView.leadingAnchor.constraint(equalTo: thumbnails.trailingAnchor),
            pdfView.trailingAnchor.constraint(equalTo: trailingAnchor),
            pdfView.topAnchor.constraint(equalTo: topAnchor),
            pdfView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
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
