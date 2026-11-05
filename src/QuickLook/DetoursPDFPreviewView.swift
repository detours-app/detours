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
        thumbnails.layoutMode = .vertical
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
        pdfView.document = document
        thumbnails.isHidden = document.pageCount < 2
        thumbnailWidth?.constant = thumbnails.isHidden ? 0 : 110
        layoutSubtreeIfNeeded()
        pdfView.autoScales = true
        pdfView.layoutDocumentView()
    }

    func clear() {
        pdfView.document = nil
    }

    func applyTheme(_ theme: Theme) {
        pdfView.backgroundColor = theme.content
        thumbnails.backgroundColor = theme.content
    }
}
