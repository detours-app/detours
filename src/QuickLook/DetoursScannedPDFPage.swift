import AppKit
import ImageIO
import os
import PDFKit

/// Scanned pages retain their original PDF text and geometry. Only the image drawing changes.
final class DetoursScannedPDFPage: PDFPage {
    // PDFKit's page factory does not initialize Swift stored properties on the page subclass.
    private final class DrawingState {
        let lock = NSLock()
        let key = UUID().uuidString
        var checkedScan = false
        var scan: PDFScanImage?
        var decodeCount = 0

        deinit {
            let key = key
            DetoursScannedPDFPage.images.withLock { $0.removeAll { $0.key == key } }
        }
    }
    private static let stateLock = NSLock()
    nonisolated(unsafe) private static var stateKey: UInt8 = 0

    private var drawingState: DrawingState {
        Self.stateLock.withLock {
            if let state = objc_getAssociatedObject(self, &Self.stateKey) as? DrawingState { return state }
            let state = DrawingState()
            objc_setAssociatedObject(self, &Self.stateKey, state, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            return state
        }
    }
    private struct CachedImage: Sendable {
        let key: String
        let image: CGImage
    }
    // Reuse full-resolution pixels across the page's tiles and its thumbnail.
    private static let images = OSAllocatedUnfairLock(initialState: [CachedImage]())

    func prepareScan() {
        _ = decodedScan()
    }

    var hasPreparedScan: Bool {
        let state = drawingState
        return state.lock.withLock { state.scan != nil }
    }

    var imageDecodeCount: Int {
        let state = drawingState
        return state.lock.withLock { state.decodeCount }
    }

    private func decodedScan() -> (PDFScanImage, CGImage)? {
        let state = drawingState
        state.lock.lock()
        defer { state.lock.unlock() }
        if !state.checkedScan {
            state.checkedScan = true
            if annotations.isEmpty, let pageRef {
                state.scan = PDFScanImage.read(pageRef)
            }
        }
        guard let scan = state.scan else { return nil }
        let key = state.key
        if let image = Self.images.withLock({ images -> CGImage? in
            guard let index = images.firstIndex(where: { $0.key == key }) else { return nil }
            let cached = images.remove(at: index)
            images.append(cached)
            return cached.image
        }) {
            return (scan, image)
        }
        guard let source = CGImageSourceCreateWithData(scan.data, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int,
              let decoded = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: max(width, height),
                kCGImageSourceShouldCacheImmediately: true
              ] as CFDictionary),
              decoded.width == width, decoded.height == height,
              let image = decoded.copy(colorSpace: scan.colorSpace) else { return nil }
        state.decodeCount += 1
        Self.images.withLock { images in
            images.append(CachedImage(key: key, image: image))
            var bytes = images.reduce(0) { $0 + $1.image.bytesPerRow * $1.image.height }
            while images.count > 1 && bytes > 256 * 1024 * 1024 {
                let removed = images.removeFirst()
                bytes -= removed.image.bytesPerRow * removed.image.height
            }
        }
        return (scan, image)
    }

    override func draw(with box: PDFDisplayBox, to context: CGContext) {
        guard let (scan, image) = decodedScan() else {
            super.draw(with: box, to: context)
            return
        }
        context.saveGState()
        transform(context, for: box)
        context.clip(to: scan.clip)
        context.concatenate(scan.transform)
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        context.restoreGState()
    }
}

private struct PDFScanImage {
    let data: CFData
    let colorSpace: CGColorSpace
    let transform: CGAffineTransform
    let clip: CGRect

    static func read(_ page: CGPDFPage) -> PDFScanImage? {
        let content = CGPDFContentStreamCreateWithPage(page)
        defer { CGPDFContentStreamRelease(content) }
        guard let table = CGPDFOperatorTableCreate() else { return nil }
        defer { CGPDFOperatorTableRelease(table) }
        let scan = PDFScanParser(bounds: page.getBoxRect(.mediaBox))
        scan.register(table)
        let scanner = CGPDFScannerCreate(content, table, Unmanaged.passUnretained(scan).toOpaque())
        defer { CGPDFScannerRelease(scanner) }
        guard CGPDFScannerScan(scanner), scan.valid, scan.stack.isEmpty else { return nil }
        return scan.image
    }
}

/// Accept one opaque scan plus invisible OCR. Anything else uses PDFKit's complete renderer.
private final class PDFScanParser {
    struct State {
        var transform = CGAffineTransform.identity
        var clip: CGRect
        var fillAlpha: CGFloat = 1
        var textMode: CGPDFInteger = 0
    }

    var state: State
    var stack: [State] = []
    var image: PDFScanImage?
    var valid = true
    private var rectangle: CGRect?

    init(bounds: CGRect) { state = State(clip: bounds) }

    private static func parser(_ info: UnsafeMutableRawPointer?) -> PDFScanParser {
        guard let info else { preconditionFailure("Missing PDF scan parser") }
        return Unmanaged<PDFScanParser>.fromOpaque(info).takeUnretainedValue()
    }

    func register(_ table: CGPDFOperatorTableRef) {
        CGPDFOperatorTableSetCallback(table, "q") { _, info in
            let parser = PDFScanParser.parser(info)
            parser.stack.append(parser.state)
        }
        CGPDFOperatorTableSetCallback(table, "Q") { _, info in
            let parser = PDFScanParser.parser(info)
            guard let state = parser.stack.popLast() else { parser.valid = false; return }
            parser.state = state
        }
        CGPDFOperatorTableSetCallback(table, "cm") { scanner, info in
            let parser = PDFScanParser.parser(info)
            guard let values = PDFScanParser.numbers(scanner, count: 6) else { parser.valid = false; return }
            let matrix = CGAffineTransform(a: values[0], b: values[1], c: values[2],
                                          d: values[3], tx: values[4], ty: values[5])
            parser.state.transform = matrix.concatenating(parser.state.transform)
        }
        CGPDFOperatorTableSetCallback(table, "re") { scanner, info in
            let parser = PDFScanParser.parser(info)
            guard parser.rectangle == nil, parser.state.transform.b == 0, parser.state.transform.c == 0,
                  let values = PDFScanParser.numbers(scanner, count: 4) else { parser.valid = false; return }
            parser.rectangle = CGRect(x: values[0], y: values[1], width: values[2], height: values[3])
                .applying(parser.state.transform)
        }
        for operation in ["W", "W*"] {
            CGPDFOperatorTableSetCallback(table, operation) { _, info in
                let parser = PDFScanParser.parser(info)
                guard let rectangle = parser.rectangle else { parser.valid = false; return }
                parser.state.clip = parser.state.clip.intersection(rectangle)
            }
        }
        CGPDFOperatorTableSetCallback(table, "n") { _, info in PDFScanParser.parser(info).rectangle = nil }
        CGPDFOperatorTableSetCallback(table, "gs") { scanner, info in
            PDFScanParser.parser(info).readGraphicsState(scanner)
        }
        CGPDFOperatorTableSetCallback(table, "Tr") { scanner, info in
            let parser = PDFScanParser.parser(info)
            if !CGPDFScannerPopInteger(scanner, &parser.state.textMode) { parser.valid = false }
        }
        for operation in ["Tj", "TJ", "'", "\""] {
            CGPDFOperatorTableSetCallback(table, operation) { _, info in
                let parser = PDFScanParser.parser(info)
                if parser.state.textMode != 3 && !(parser.state.textMode == 0 && parser.state.fillAlpha == 0) {
                    parser.valid = false
                }
            }
        }
        CGPDFOperatorTableSetCallback(table, "Do") { scanner, info in PDFScanParser.parser(info).readImage(scanner) }
        for operation in ["m", "l", "c", "v", "y", "h", "S", "s", "f", "F", "f*", "B", "B*",
                          "b", "b*", "sh", "BI", "BDC", "BMC", "EMC", "BX", "EX"] {
            CGPDFOperatorTableSetCallback(table, operation) { _, info in PDFScanParser.parser(info).valid = false }
        }
    }

    private static func numbers(_ scanner: CGPDFScannerRef, count: Int) -> [CGFloat]? {
        var values = [CGFloat](repeating: 0, count: count)
        for index in (0..<count).reversed() {
            guard CGPDFScannerPopNumber(scanner, &values[index]) else { return nil }
        }
        return values
    }

    private func readGraphicsState(_ scanner: CGPDFScannerRef) {
        var name: UnsafePointer<CChar>?
        var dictionary: CGPDFDictionaryRef?
        let content = CGPDFScannerGetContentStream(scanner)
        guard CGPDFScannerPopName(scanner, &name), let name,
              let object = CGPDFContentStreamGetResource(content, "ExtGState", name),
              CGPDFObjectGetValue(object, .dictionary, &dictionary), let dictionary else {
            valid = false
            return
        }
        // Only alpha is relevant to the accepted invisible OCR. Reject masks, blending and transfers.
        CGPDFDictionaryApplyFunction(dictionary, { key, _, info in
            if !["Type", "ca"].contains(String(cString: key)) { PDFScanParser.parser(info).valid = false }
        }, Unmanaged.passUnretained(self).toOpaque())
        var alpha: CGPDFReal = 1
        if CGPDFDictionaryGetNumber(dictionary, "ca", &alpha) { state.fillAlpha = alpha }
    }

    private func readImage(_ scanner: CGPDFScannerRef) {
        var name: UnsafePointer<CChar>?
        var stream: CGPDFStreamRef?
        let content = CGPDFScannerGetContentStream(scanner)
        guard image == nil, state.fillAlpha == 1, CGPDFScannerPopName(scanner, &name), let name,
              let object = CGPDFContentStreamGetResource(content, "XObject", name),
              CGPDFObjectGetValue(object, .stream, &stream), let stream,
              let dictionary = CGPDFStreamGetDictionary(stream),
              Self.name(dictionary, "Subtype") == "Image", Self.name(dictionary, "Filter") == "JPXDecode",
              Self.isUnmasked(dictionary), let colorSpace = Self.colorSpace(dictionary) else {
            valid = false
            return
        }
        var format = CGPDFDataFormat.raw
        guard let data = CGPDFStreamCopyData(stream, &format), format == .JPEG2000 else {
            valid = false
            return
        }
        image = PDFScanImage(data: data, colorSpace: colorSpace, transform: state.transform, clip: state.clip)
    }

    private static func name(_ dictionary: CGPDFDictionaryRef, _ key: String) -> String? {
        var value: UnsafePointer<CChar>?
        guard CGPDFDictionaryGetName(dictionary, key, &value), let value else { return nil }
        return String(cString: value)
    }

    private static func isUnmasked(_ dictionary: CGPDFDictionaryRef) -> Bool {
        for key in ["Mask", "SMask", "Decode", "ImageMask", "SMaskInData"] {
            var object: CGPDFObjectRef?
            if CGPDFDictionaryGetObject(dictionary, key, &object) { return false }
        }
        return true
    }

    private static func colorSpace(_ dictionary: CGPDFDictionaryRef) -> CGColorSpace? {
        if name(dictionary, "ColorSpace") == "DeviceRGB" { return CGColorSpaceCreateDeviceRGB() }
        var array: CGPDFArrayRef?
        var kind: UnsafePointer<CChar>?
        var profile: CGPDFStreamRef?
        var format = CGPDFDataFormat.raw
        guard CGPDFDictionaryGetArray(dictionary, "ColorSpace", &array), let array,
              CGPDFArrayGetName(array, 0, &kind), let kind, String(cString: kind) == "ICCBased",
              CGPDFArrayGetStream(array, 1, &profile), let profile,
              let data = CGPDFStreamCopyData(profile, &format) else { return nil }
        return CGColorSpace(iccData: data)
    }
}
