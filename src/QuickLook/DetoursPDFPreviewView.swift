import AppKit
import PDFKit

@MainActor
final class DetoursPDFPreviewView: NSView {
    let pdfView = PDFView()
    let thumbnails = PDFThumbnailView()
    private var thumbnailWidth: NSLayoutConstraint?

    init() {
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
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index), !page.annotations.isEmpty else { continue }
            let rendered = try renderedPage(page)
            document.removePage(at: index)
            document.insert(rendered, at: index)
        }
        pdfView.document = document
        thumbnails.isHidden = document.pageCount < 2
        thumbnailWidth?.constant = thumbnails.isHidden ? 0 : 110
        layoutSubtreeIfNeeded()
        pdfView.autoScales = true
        pdfView.layoutDocumentView()
    }

    func showFirstPage() {
        guard let page = pdfView.document?.page(at: 0) else { return }
        let bounds = page.bounds(for: pdfView.displayBox)
        pdfView.go(to: PDFDestination(page: page, at: NSPoint(x: bounds.minX, y: bounds.maxY)))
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
        pdfView.document = nil
    }

    func applyTheme(_ theme: Theme) {
        pdfView.backgroundColor = theme.content
        thumbnails.backgroundColor = theme.content
    }
}
