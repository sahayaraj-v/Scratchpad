import AppKit
import Foundation

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: swift generate_icon.swift <output-icns-path>\n", stderr)
    exit(1)
}

let outputIcnsPath = CommandLine.arguments[1]
let tempDir = FileManager.default.temporaryDirectory
    .appendingPathComponent("TinyTextEditor-\(UUID().uuidString).iconset", isDirectory: true)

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
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let size = CGFloat(pixelSize)
    let margin = size * 0.08
    let cardRect = NSRect(x: margin, y: margin, width: size - margin * 2, height: size - margin * 2)
    let cornerRadius = cardRect.width * 0.22

    // Subtle drop shadow
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
    shadow.shadowOffset = NSSize(width: 0, height: -size * 0.025)
    shadow.shadowBlurRadius = size * 0.045
    shadow.set()

    // Base rounded squircle card (warm paper)
    let cardPath = NSBezierPath(roundedRect: cardRect, xRadius: cornerRadius, yRadius: cornerRadius)
    let bgGradient = NSGradient(
        starting: NSColor(calibratedRed: 1.0, green: 0.99, blue: 0.96, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.95, green: 0.93, blue: 0.89, alpha: 1.0)
    )
    bgGradient?.draw(in: cardPath, angle: -90)

    // Clear shadow for inner elements
    NSShadow().set()

    // Clip to card for header band
    NSGraphicsContext.saveGraphicsState()
    cardPath.addClip()

    let headerHeight = cardRect.height * 0.24
    let headerRect = NSRect(
        x: cardRect.minX,
        y: cardRect.maxY - headerHeight,
        width: cardRect.width,
        height: headerHeight
    )
    let headerGradient = NSGradient(
        starting: NSColor(calibratedRed: 0.99, green: 0.78, blue: 0.24, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.95, green: 0.65, blue: 0.14, alpha: 1.0)
    )
    headerGradient?.draw(in: headerRect, angle: -90)

    // Subtle divider under header
    NSColor(calibratedRed: 0.85, green: 0.56, blue: 0.10, alpha: 0.45).setFill()
    NSRect(x: cardRect.minX, y: headerRect.minY, width: cardRect.width, height: max(1, size * 0.008)).fill()

    NSGraphicsContext.restoreGraphicsState()

    // Crisp outer border
    NSColor.black.withAlphaComponent(0.10).setStroke()
    cardPath.lineWidth = max(1, size * 0.012)
    cardPath.stroke()

    // Ruled note lines
    let lineStartX = cardRect.minX + cardRect.width * 0.14
    let lineEndX = cardRect.maxX - cardRect.width * 0.14
    let lineColor = NSColor(calibratedRed: 0.62, green: 0.64, blue: 0.68, alpha: 0.45)
    lineColor.setStroke()

    let lineCount = 4
    let bodyTop = headerRect.minY - cardRect.height * 0.14
    let lineSpacing = cardRect.height * 0.14
    for i in 0..<lineCount {
        let y = bodyTop - CGFloat(i) * lineSpacing
        let endX = (i == lineCount - 1) ? (lineStartX + (lineEndX - lineStartX) * 0.62) : lineEndX
        let line = NSBezierPath()
        line.move(to: NSPoint(x: lineStartX, y: y))
        line.line(to: NSPoint(x: endX, y: y))
        line.lineWidth = max(1, size * 0.022)
        line.lineCapStyle = .round
        line.stroke()
    }

    // Accent dot/pen nib indicator in header
    let dotSize = size * 0.045
    let dotRect = NSRect(
        x: cardRect.minX + cardRect.width * 0.14,
        y: headerRect.midY - dotSize / 2,
        width: dotSize,
        height: dotSize
    )
    NSColor.white.withAlphaComponent(0.85).setFill()
    NSBezierPath(ovalIn: dotRect).fill()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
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
