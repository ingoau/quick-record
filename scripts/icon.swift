import AppKit

// Render the same mark at each macOS icon size, including Retina variants.
let directory = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                                     bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                     colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        let context = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.current = context
        let factor = CGFloat(pixels) / 1024
        context.cgContext.scaleBy(x: factor, y: factor)
        let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
                                xRadius: 186, yRadius: 186)
        context.cgContext.setShadow(offset: CGSize(width: 0, height: -12 * factor),
                                    blur: 18 * factor, color: NSColor.black.withAlphaComponent(0.28).cgColor)
        NSColor.systemRed.setFill()
        tile.fill()
        context.cgContext.setShadow(offset: .zero, blur: 0, color: nil)
        NSGradient(colors: [
            NSColor(srgbRed: 0.80, green: 0.04, blue: 0.22, alpha: 1),
            NSColor(srgbRed: 1.00, green: 0.21, blue: 0.24, alpha: 1),
            NSColor(srgbRed: 1.00, green: 0.46, blue: 0.28, alpha: 1)
        ])!.draw(in: tile, angle: 82)
        tile.lineWidth = 5
        NSColor.white.withAlphaComponent(0.22).setStroke()
        tile.stroke()
        NSColor.white.setFill()
        for (index, height) in [110, 254, 460, 294, 390, 190, 94].enumerated() {
            let rect = NSRect(x: 512 + CGFloat(index - 3) * 88 - 30, y: 512 - CGFloat(height) / 2,
                              width: 60, height: CGFloat(height))
            NSBezierPath(roundedRect: rect, xRadius: 30, yRadius: 30).fill()
        }
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: directory.appendingPathComponent(name))
    }
}
