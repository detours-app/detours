import AppKit
import CoreImage.CIFilterBuiltins
import os.log

enum OpenWithApplicationIcon {
    private static let logger = Logger(subsystem: "com.detours", category: "open-with")

    static func image(from source: NSImage) -> NSImage {
        let raster = NSImage(size: NSSize(width: 32, height: 32), flipped: false) { rect in
            source.draw(in: rect)
            return true
        }
        let image = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
            guard let input = raster.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                logger.error("Could not read an Open With application icon")
                return false
            }
            let shading = CIFilter.colorControls()
            shading.inputImage = CIImage(cgImage: input)
            shading.contrast = 0.6
            shading.brightness = 0.2
            let filter = CIFilter.colorMonochrome()
            filter.inputImage = shading.outputImage
            filter.color = CIColor(cgColor: Theme.currentSnapshot().accent.cgColor)
            filter.intensity = 1
            guard let output = filter.outputImage else {
                logger.error("Could not tint an Open With application icon")
                return false
            }
            return NSCIImageRep(ciImage: output).draw(in: rect)
        }
        image.cacheMode = .never
        return image
    }
}
