import AppKit
import Foundation

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: swift generate_icon.swift <output-icns-path> [source-image-path]\n", stderr)
    exit(1)
}

let outputIcnsPath = CommandLine.arguments[1]
let sourceImagePath: String? = CommandLine.arguments.count >= 3 ? CommandLine.arguments[2] : nil
let sourceImage: NSImage? = sourceImagePath.flatMap { NSImage(contentsOfFile: $0) }

if let sourceImagePath, sourceImage == nil {
    fputs("Warning: Could not load source icon image at \(sourceImagePath); falling back to vector artwork.\n", stderr)
}

let tempDir = FileManager.default.temporaryDirectory
    .appendingPathComponent("Scratchpad-\(UUID().uuidString).iconset", isDirectory: true)

try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
defer {
    try? FileManager.default.removeItem(at: tempDir)
}

func renderIcon(pixelSize: Int) -> Data? {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        return nil
    }

    rep.size = NSSize(width: pixelSize, height: pixelSize)
    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: rep)
    context?.imageInterpolation = .high
    NSGraphicsContext.current = context

    let size = CGFloat(pixelSize)
    // Standard macOS Big Sur / Sonoma / Sequoia App Icon grid proportions (~82.5% inner squircle)
    let margin = size * 0.088
    let cardRect = NSRect(x: margin, y: margin, width: size - margin * 2, height: size - margin * 2)
    let cornerRadius = cardRect.width * 0.2237
    let cardPath = NSBezierPath(roundedRect: cardRect, xRadius: cornerRadius, yRadius: cornerRadius)

    // Soft macOS icon drop shadow
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
    shadow.shadowOffset = NSSize(width: 0, height: -size * 0.022)
    shadow.shadowBlurRadius = size * 0.042
    shadow.set()

    // Base fill so the shadow renders cleanly under the clipped artwork
    NSColor(calibratedRed: 0.96, green: 0.94, blue: 0.90, alpha: 1.0).setFill()
    cardPath.fill()

    // Clear shadow for inner contents
    NSShadow().set()

    NSGraphicsContext.saveGraphicsState()
    cardPath.addClip()

    if let sourceImage {
        sourceImage.draw(
            in: cardRect,
            from: NSRect(origin: .zero, size: sourceImage.size),
            operation: .sourceOver,
            fraction: 1.0,
            respectFlipped: true,
            hints: [.interpolation: NSNumber(value: NSImageInterpolation.high.rawValue)]
        )
    } else {
        drawFallbackArtwork(in: cardRect, size: size)
    }

    // Subtle top specular highlight for native macOS polish
    let topHighlight = NSGradient(
        starting: NSColor.white.withAlphaComponent(0.14),
        ending: NSColor.white.withAlphaComponent(0.0)
    )
    let highlightRect = NSRect(
        x: cardRect.minX,
        y: cardRect.maxY - cardRect.height * 0.08,
        width: cardRect.width,
        height: cardRect.height * 0.08
    )
    topHighlight?.draw(in: highlightRect, angle: -90)

    NSGraphicsContext.restoreGraphicsState()

    // Crisp outer rim stroke
    NSColor.black.withAlphaComponent(0.14).setStroke()
    cardPath.lineWidth = max(1, size * 0.008)
    cardPath.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

func drawFallbackArtwork(in cardRect: NSRect, size: CGFloat) {
    // Warm ivory paper background
    let bgGradient = NSGradient(
        starting: NSColor(calibratedRed: 0.99, green: 0.98, blue: 0.94, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.94, green: 0.92, blue: 0.87, alpha: 1.0)
    )
    bgGradient?.draw(in: cardRect, angle: -90)

    // Slate-charcoal leather top binding strip
    let headerHeight = cardRect.height * 0.24
    let headerRect = NSRect(
        x: cardRect.minX,
        y: cardRect.maxY - headerHeight,
        width: cardRect.width,
        height: headerHeight
    )
    let headerGradient = NSGradient(
        starting: NSColor(calibratedRed: 0.25, green: 0.28, blue: 0.30, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.17, green: 0.19, blue: 0.21, alpha: 1.0)
    )
    headerGradient?.draw(in: headerRect, angle: -90)

    // Brushed gold accent seam
    let seamHeight = max(1, size * 0.016)
    let seamRect = NSRect(x: cardRect.minX, y: headerRect.minY - seamHeight, width: cardRect.width, height: seamHeight)
    let seamGradient = NSGradient(
        starting: NSColor(calibratedRed: 0.88, green: 0.72, blue: 0.42, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.72, green: 0.54, blue: 0.25, alpha: 1.0)
    )
    seamGradient?.draw(in: seamRect, angle: -90)

    // Ruled lines
    NSColor(calibratedRed: 0.65, green: 0.64, blue: 0.60, alpha: 0.35).setStroke()
    let lineCount = 6
    let spacing = (headerRect.minY - cardRect.minY) / CGFloat(lineCount + 1)
    for i in 1...lineCount {
        let y = headerRect.minY - CGFloat(i) * spacing
        let line = NSBezierPath()
        line.move(to: NSPoint(x: cardRect.minX, y: y))
        line.line(to: NSPoint(x: cardRect.maxX, y: y))
        line.lineWidth = max(1, size * 0.004)
        line.stroke()
    }

    // Soft terracotta left margin line
    let marginX = cardRect.minX + cardRect.width * 0.16
    NSColor(calibratedRed: 0.85, green: 0.42, blue: 0.38, alpha: 0.45).setStroke()
    let marginLine = NSBezierPath()
    marginLine.move(to: NSPoint(x: marginX, y: cardRect.minY))
    marginLine.line(to: NSPoint(x: marginX, y: headerRect.minY))
    marginLine.lineWidth = max(1, size * 0.005)
    marginLine.stroke()
}

let iconSpecs: [(name: String, pixels: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

for spec in iconSpecs {
    guard let pngData = renderIcon(pixelSize: spec.pixels) else {
        fputs("Failed to render \(spec.name)\n", stderr)
        exit(1)
    }
    let fileURL = tempDir.appendingPathComponent(spec.name)
    try pngData.write(to: fileURL)
}

let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", tempDir.path, "-o", outputIcnsPath]
try process.run()
process.waitUntilExit()

if process.terminationStatus != 0 {
    fputs("iconutil failed with status \(process.terminationStatus)\n", stderr)
    exit(process.terminationStatus)
}
