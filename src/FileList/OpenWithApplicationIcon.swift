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
            let sourceImage = CIImage(cgImage: input)
            let outlines = CIFilter.lineOverlay()
            outlines.inputImage = sourceImage.composited(over: CIImage(color: .white).cropped(to: sourceImage.extent))
            outlines.nrNoiseLevel = 0.07
            outlines.nrSharpness = 0.71
            outlines.edgeIntensity = 1
            outlines.threshold = 0.03
            outlines.contrast = 50
            let highlighted = isHighlighted()
            let accent = CIColor(cgColor: Theme.currentSnapshot().accent.cgColor)
            let color = highlighted ? CIColor(
                red: accent.red * 0.25 + 0.75,
                green: accent.green * 0.25 + 0.75,
                blue: accent.blue * 0.25 + 0.75
            ) : accent
            let filter = CIFilter.colorMatrix()
            filter.inputImage = outlines.outputImage
            filter.rVector = CIVector(x: 0, y: 0, z: 0, w: 0)
            filter.gVector = CIVector(x: 0, y: 0, z: 0, w: 0)
            filter.bVector = CIVector(x: 0, y: 0, z: 0, w: 0)
            filter.biasVector = CIVector(x: color.red, y: color.green, z: color.blue, w: 0)
            guard let output = filter.outputImage else {
                logger.error("Could not outline an Open With application icon")
                return false
            }
            return NSCIImageRep(ciImage: output).draw(in: rect)
        }
        image.cacheMode = .never
        return image
    }
}
