import AppKit
import ImageIO
import PDFKit
import XCTest
@testable import Detours

@MainActor
final class DetoursScannedPDFPageTests: XCTestCase {
    func testSwitchingBetweenFullResolutionScansReusesDecodedPages() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let firstURL = directory.appendingPathComponent("first.pdf")
        let secondURL = directory.appendingPathComponent("second.pdf")
        let source = try XCTUnwrap(PDFDocument(data: scannedPDF(pixelWidth: 2479, pixelHeight: 3504)))
        source.insert(try XCTUnwrap(source.page(at: 0)?.copy() as? PDFPage), at: 1)
        XCTAssertTrue(source.write(to: firstURL))
        try FileManager.default.copyItem(at: firstURL, to: secondURL)
        let preview = DetoursPDFPreviewView()
        preview.frame = NSRect(x: 0, y: 0, width: 900, height: 700)
        try preview.load(firstURL)
        let document = try XCTUnwrap(preview.pdfView.document)
        let first = try XCTUnwrap(document.page(at: 0) as? DetoursScannedPDFPage)
        let second = try XCTUnwrap(document.page(at: 1) as? DetoursScannedPDFPage)
        preview.pdfView.go(to: second)

        try preview.load(secondURL)
        preview.pdfView.go(to: try XCTUnwrap(preview.pdfView.document?.page(at: 1)))
        try preview.load(firstURL)
        _ = try pixels(first, box: .mediaBox)
        _ = try pixels(second, box: .mediaBox)

        XCTAssertTrue(preview.pdfView.document === document)
        XCTAssertEqual(first.imageDecodeCount, 1)
        XCTAssertEqual(second.imageDecodeCount, 1)
    }

    func testScannedPageIsPreparedWhenNavigatedTo() throws {
        let directory = try createTempDirectory()
        defer { cleanupTempDirectory(directory) }
        let source = directory.appendingPathComponent("scan.pdf")
        let document = try XCTUnwrap(PDFDocument(data: scannedPDF()))
        let first = try XCTUnwrap(document.page(at: 0))
        for index in 1..<5 {
            document.insert(try XCTUnwrap(first.copy() as? PDFPage), at: index)
        }
        XCTAssertTrue(document.write(to: source))
        let preview = DetoursPDFPreviewView()
        preview.frame = NSRect(x: 0, y: 0, width: 900, height: 700)
        try preview.load(source)
        let last = try XCTUnwrap(preview.pdfView.document?.page(at: 4) as? DetoursScannedPDFPage)
        XCTAssertEqual(last.imageDecodeCount, 0)

        preview.pdfView.go(to: last)

        XCTAssertEqual(last.imageDecodeCount, 1)
        _ = try pixels(last, box: .mediaBox)
        XCTAssertEqual(last.imageDecodeCount, 1)
    }

    func testFullResolutionScanIsDecodedOnceAcrossDraws() throws {
        let document = try XCTUnwrap(PDFDocument(data: scannedPDF(pixelWidth: 2479, pixelHeight: 3504)))
        let delegate = DetoursPDFPreviewView()
        document.delegate = delegate
        let page = try XCTUnwrap(document.page(at: 0) as? DetoursScannedPDFPage)
        page.prepareScan()
        XCTAssertEqual(page.imageDecodeCount, 1)

        _ = try pixels(page, box: .mediaBox)
        _ = try pixels(page, box: .mediaBox)

        XCTAssertEqual(page.imageDecodeCount, 1, "Page tiles must reuse the full-resolution decoded scan")
    }

    func testScanKeepsOriginalTextGeometryAndPixels() throws {
        let data = try scannedPDF()
        let original = try XCTUnwrap(PDFDocument(data: data))
        let displayed = try XCTUnwrap(PDFDocument(data: data))
        let delegate = DetoursPDFPreviewView()
        displayed.delegate = delegate
        let page = try XCTUnwrap(displayed.page(at: 0) as? DetoursScannedPDFPage)
        page.prepareScan()

        XCTAssertTrue(page.hasPreparedScan)
        XCTAssertTrue(try XCTUnwrap(page.string).contains("Searchable scan"))
        XCTAssertEqual(page.bounds(for: .mediaBox), NSRect(x: 0, y: 0, width: 200, height: 300))
        try assertSamePixels(page, as: XCTUnwrap(original.page(at: 0)))
        try assertSamePixels(page, as: XCTUnwrap(original.page(at: 0)))
    }

    func testScanRetainsRotatedCropDrawing() throws {
        let data = try scannedPDF()
        let original = try XCTUnwrap(PDFDocument(data: data))
        let displayed = try XCTUnwrap(PDFDocument(data: data))
        let delegate = DetoursPDFPreviewView()
        displayed.delegate = delegate
        let page = try XCTUnwrap(displayed.page(at: 0) as? DetoursScannedPDFPage)
        let reference = try XCTUnwrap(original.page(at: 0))
        for item in [page, reference] {
            item.rotation = 90
            item.setBounds(NSRect(x: 10, y: 20, width: 160, height: 240), for: .cropBox)
        }
        page.prepareScan()
        XCTAssertTrue(page.hasPreparedScan)
        try assertSamePixels(page, as: reference, box: .cropBox)
    }

    func testVisibleTextAndVectorMarksKeepCompletePDFRendering() throws {
        for extra in ["BT /F1 15 Tf 20 20 Td (Visible label) Tj ET", "1 0 0 rg 30 30 40 40 re f"] {
            let data = try scannedPDF(extra: extra)
            let original = try XCTUnwrap(PDFDocument(data: data))
            let displayed = try XCTUnwrap(PDFDocument(data: data))
            let delegate = DetoursPDFPreviewView()
            displayed.delegate = delegate
            let page = try XCTUnwrap(displayed.page(at: 0) as? DetoursScannedPDFPage)
            page.prepareScan()
            XCTAssertFalse(page.hasPreparedScan)
            try assertSamePixels(page, as: XCTUnwrap(original.page(at: 0)))
        }
    }

    private func assertSamePixels(_ page: PDFPage, as reference: PDFPage,
                                  box: PDFDisplayBox = .mediaBox) throws {
        let actual = try pixels(page, box: box)
        let expected = try pixels(reference, box: box)
        let differences = zip(actual, expected).map { abs(Int($0) - Int($1)) }
        XCTAssertLessThan(Double(differences.reduce(0, +)) / Double(differences.count), 2)
    }

    private func pixels(_ page: PDFPage, box: PDFDisplayBox) throws -> [UInt8] {
        let context = try XCTUnwrap(CGContext(data: nil, width: 400, height: 600, bitsPerComponent: 8,
            bytesPerRow: 1600, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 400, height: 600))
        context.scaleBy(x: 2, y: 2)
        page.draw(with: box, to: context)
        let pointer = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        return Array(UnsafeBufferPointer(start: pointer, count: 1600 * 600))
    }

    private func scannedPDF(extra: String = "", pixelWidth: Int = 200, pixelHeight: Int = 300) throws -> Data {
        let bitmap = try XCTUnwrap(CGContext(data: nil, width: pixelWidth, height: pixelHeight, bitsPerComponent: 8,
            bytesPerRow: pixelWidth * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        bitmap.setFillColor(CGColor(gray: 1, alpha: 1))
        bitmap.fill(CGRect(x: 0, y: 0, width: pixelWidth, height: pixelHeight))
        bitmap.setFillColor(CGColor(red: 0.8, green: 0.1, blue: 0.5, alpha: 1))
        bitmap.fill(CGRect(x: 20, y: 190, width: 100, height: 60))
        let image = try XCTUnwrap(bitmap.makeImage())
        let encoded = NSMutableData()
        let destination = try XCTUnwrap(CGImageDestinationCreateWithData(encoded, "public.jpeg-2000" as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        let content = "q 0 0 200 300 re W n 200 0 0 300 0 0 cm /Im1 Do Q "
            + "q /GS1 gs BT /F1 12 Tf 10 10 Td (Searchable scan) Tj ET Q " + extra
        let objects: [Data] = [
            Data("<< /Type /Catalog /Pages 2 0 R >>".utf8),
            Data("<< /Type /Pages /Kids [3 0 R] /Count 1 >>".utf8),
            Data(("<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 300] /Contents 4 0 R "
                + "/Resources << /XObject << /Im1 5 0 R >> /Font << /F1 6 0 R >> "
                + "/ExtGState << /GS1 << /ca 0 >> >> >> >>").utf8),
            Data("<< /Length \(content.utf8.count) >>\nstream\n\(content)\nendstream".utf8),
            Data(("<< /Type /XObject /Subtype /Image /Width \(pixelWidth) /Height \(pixelHeight) /BitsPerComponent 8 "
                + "/ColorSpace /DeviceRGB /Filter /JPXDecode /Length \(encoded.length) >>\nstream\n").utf8)
                + (encoded as Data) + Data("\nendstream".utf8),
            Data("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>".utf8)
        ]
        var result = Data("%PDF-1.5\n".utf8)
        var offsets = [0]
        for (index, object) in objects.enumerated() {
            offsets.append(result.count)
            result.append(Data("\(index + 1) 0 obj\n".utf8) + object + Data("\nendobj\n".utf8))
        }
        let xref = result.count
        result.append(Data("xref\n0 \(offsets.count)\n0000000000 65535 f \n".utf8))
        for offset in offsets.dropFirst() { result.append(Data(String(format: "%010d 00000 n \n", offset).utf8)) }
        result.append(Data("trailer\n<< /Size \(offsets.count) /Root 1 0 R >>\nstartxref\n\(xref)\n%%EOF\n".utf8))
        return result
    }
}
