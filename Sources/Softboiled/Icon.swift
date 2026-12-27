import AppKit
import ImageIO

/// Writes the centre square of an image as an .icns file.
func makeIcon(from source: String, to destination: String) -> Bool {
    guard let image = NSImage(contentsOfFile: source), let first = image.representations.first else { return false }
    let width = CGFloat(first.pixelsWide > 0 ? first.pixelsWide : 1024)
    let height = CGFloat(first.pixelsHigh > 0 ? first.pixelsHigh : 1024)
    image.size = NSSize(width: width, height: height)
    let side = min(width, height)
    let crop = NSRect(x: (width - side) / 2, y: (height - side) / 2, width: side, height: side)

    let sizes = [16, 32, 64, 128, 256, 512]
    let url = URL(fileURLWithPath: destination) as CFURL
    guard let icon = CGImageDestinationCreateWithURL(url, "com.apple.icns" as CFString, sizes.count, nil) else {
        return false
    }
    for size in sizes {
        guard
            let bitmap = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4,
                hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
            let context = NSGraphicsContext(bitmapImageRep: bitmap)
        else { return false }
        NSGraphicsContext.current = context
        context.imageInterpolation = .high
        // Apple's icon grid: an 824 px rounded square on a 1024 px canvas. macOS before 26 doesn't round icons itself.
        let unit = CGFloat(size) / 1024
        let frame = NSRect(x: 100 * unit, y: 100 * unit, width: 824 * unit, height: 824 * unit)
        NSBezierPath(roundedRect: frame, xRadius: 185 * unit, yRadius: 185 * unit).addClip()
        image.draw(in: frame, from: crop, operation: .copy, fraction: 1)
        guard let rendered = bitmap.cgImage else { return false }
        CGImageDestinationAddImage(icon, rendered, nil)
    }
    return CGImageDestinationFinalize(icon)
}
