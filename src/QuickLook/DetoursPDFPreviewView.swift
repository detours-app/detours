import AppKit
import PDFKit

@MainActor
final class DetoursPDFPreviewView: NSView {
    let pdfView = PDFView()
    let thumbnails = PDFThumbnailView()
    private var thumbnailWidth: NSLayoutConstraint?
    private var preparedPages: Set<Int> = []
    private var isPreparingPages = false

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        pdfView.translatesAutoresizingMaskIntoConstraints = false
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.autoScales = true
        pdfView.setAccessibilityIdentifier("pdfPreview")
        for name in [Notification.Name.PDFViewPageChanged, .PDFViewVisiblePagesChanged] {
            NotificationCenter.default.addObserver(
                self, selector: #selector(prepareVisiblePages), name: name, object: pdfView
            )
        }

        thumbnails.translatesAutoresizingMaskIntoConstraints = false
        thumbnails.pdfView = pdfView
        thumbnails.thumbnailSize = NSSize(width: 80, height: 110)
        thumbnails.allowsDragging = false
        thumbnails.setAccessibilityIdentifier("pdfPageThumbnails")

        addSubview(thumbnails)
        addSubview(pdfView)
        let width = thumbnails.widthAnchor.constraint(equalToConstant: 110)
        thumbnailWidth = width
        NSLayoutConstraint.activate([
            thumbnails.leadingAnchor.constraint(equalTo: leadingAnchor),
            thumbnails.topAnchor.constraint(equalTo: topAnchor),
            thumbnails.bottomAnchor.constraint(equalTo: bottomAnchor),
            width,
            pdfView.leadingAnchor.constraint(equalTo: thumbnails.trailingAnchor),
            pdfView.trailingAnchor.constraint(equalTo: trailingAnchor),
            pdfView.topAnchor.constraint(equalTo: topAnchor),
            pdfView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func load(_ url: URL) throws {
        guard let document = PDFDocument(url: url) else {
            throw CocoaError(.fileReadCorruptFile, userInfo: [NSURLErrorKey: url])
        }
        document.delegate = self
        (document.page(at: 0) as? DetoursScannedPDFPage)?.prepareScan()
        if let page = document.page(at: 0), needsRendering(page) {
            let rendered = try renderedPage(page)
            document.removePage(at: 0)
            document.insert(rendered, at: 0)
        }
        preparedPages = [0]
        isPreparingPages = true
        thumbnails.isHidden = document.pageCount < 2
        thumbnailWidth?.constant = thumbnails.isHidden ? 0 : 110
        layoutSubtreeIfNeeded()
        pdfView.autoScales = true
        pdfView.document = document
        isPreparingPages = false
        try renderVisiblePages()
    }

    func showFirstPage() {
        guard let page = pdfView.document?.page(at: 0) else { return }
        let bounds = page.bounds(for: pdfView.displayBox)
        pdfView.go(to: PDFDestination(page: page, at: NSPoint(x: bounds.minX, y: bounds.maxY)))
    }

    @objc private func prepareVisiblePages() {
        do {
            try renderVisiblePages()
        } catch {
            FileOperationQueue.shared.presentError(error)
        }
    }

    private func needsRendering(_ page: PDFPage) -> Bool {
        page.annotations.contains { $0.type != "Link" }
    }

    private func renderVisiblePages() throws {
        guard !isPreparingPages, let document = pdfView.document else { return }
        var pages = pdfView.visiblePages
        if let current = pdfView.currentPage { pages.append(current) }
        let indexes = Set(pages.map { document.index(for: $0) })
            .filter { $0 < document.pageCount && !preparedPages.contains($0) }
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
            preparedPages.insert(index)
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

    func clear() {
        preparedPages.removeAll()
        pdfView.document = nil
    }

    func applyTheme(_ theme: Theme) {
        pdfView.backgroundColor = theme.content
        thumbnails.backgroundColor = theme.content
    }
}

extension DetoursPDFPreviewView: PDFDocumentDelegate {
    nonisolated func classForPage() -> AnyClass { DetoursScannedPDFPage.self }
}
