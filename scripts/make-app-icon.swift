import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let baseSizes = [16, 32, 128, 256, 512]
let green = NSColor(srgbRed: 0.03, green: 0.38, blue: 0.26, alpha: 1)
let darkGreen = NSColor(srgbRed: 0.01, green: 0.16, blue: 0.12, alpha: 1)
let mint = NSColor(srgbRed: 0.86, green: 1, blue: 0.73, alpha: 1)

for base in baseSizes {
    for scale in 1...2 {
        let pixels = base * scale
        let size = CGFloat(pixels)
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                                      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let bounds = NSRect(x: size * 0.06, y: size * 0.06, width: size * 0.88, height: size * 0.88)
        let tile = NSBezierPath(roundedRect: bounds, xRadius: size * 0.20, yRadius: size * 0.20)
        NSGradient(starting: darkGreen, ending: green)?.draw(in: tile, angle: 65)

        let symbol = NSAttributedString(string: "$", attributes: [
            .font: NSFont.systemFont(ofSize: size * 0.69, weight: .heavy),
            .foregroundColor: mint,
        ])
        let ink = symbol.boundingRect(with: NSSize(width: size, height: size), options: [.usesDeviceMetrics])
        symbol.draw(at: NSPoint(x: size / 2 - ink.midX, y: size / 2 - ink.midY))
        NSGraphicsContext.restoreGraphicsState()

        let suffix = scale == 2 ? "@2x" : ""
        let file = output.appendingPathComponent("icon_\(base)x\(base)\(suffix).png")
        try bitmap.representation(using: .png, properties: [:])!.write(to: file)
    }
}
