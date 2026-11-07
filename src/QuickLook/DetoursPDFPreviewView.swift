import AppKit
import Darwin
import PDFKit

@MainActor
final class DetoursPDFPreviewView: NSView {
    let pdfView = PDFView()
    let thumbnails = PDFThumbnailView()
    private var thumbnailWidth: NSLayoutConstraint?
    private var currentDocument: CachedDocument?
    private var recentDocuments: [CachedDocument] = []
    private var isPreparingPages = false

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

    private final class CachedDocument {
        let url: URL
        let version: FileVersion
        let document: PDFDocument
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
        thumbnails.isHidden = cached.document.pageCount < 2
        thumbnailWidth?.constant = thumbnails.isHidden ? 0 : 110
        layoutSubtreeIfNeeded()
        pdfView.autoScales = true
        pdfView.document = cached.document
        isPreparingPages = false
        try renderVisiblePages()
    }

    private func prepareDocument(_ url: URL) throws -> PDFDocument {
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
        return document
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
        pdfView.document = nil
        if !keepingRecentDocuments { recentDocuments.removeAll() }
    }

    func applyTheme(_ theme: Theme) {
        pdfView.backgroundColor = theme.content
        thumbnails.backgroundColor = theme.content
    }
}

extension DetoursPDFPreviewView: PDFDocumentDelegate {
    nonisolated func classForPage() -> AnyClass { DetoursScannedPDFPage.self }
}
