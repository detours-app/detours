import AppKit
import CoreImage.CIFilterBuiltins
import os.log

enum OpenWithApplicationIcon {
    private static let logger = Logger(subsystem: "com.detours", category: "open-with")

    static func image(from source: NSImage, isHighlighted: @escaping () -> Bool) -> NSImage {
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
            let highlighted = isHighlighted()
            shading.contrast = highlighted ? 0.6 : 0.85
            shading.brightness = highlighted ? 0.2 : 0.075
            let filter = CIFilter.colorMonochrome()
            filter.inputImage = shading.outputImage
            let accent = CIColor(cgColor: Theme.currentSnapshot().accent.cgColor)
            filter.color = highlighted ? CIColor(
                red: accent.red * 0.25 + 0.75,
                green: accent.green * 0.25 + 0.75,
                blue: accent.blue * 0.25 + 0.75
            ) : accent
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
