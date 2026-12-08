import AppKit
import SwiftUI

enum ScratchpadIcons {
    /// Resolution-independent monochrome template icon depicting a spiral scratchpad with a pencil.
    static func menuBarImage(size: CGFloat = 18) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let scale = min(rect.width, rect.height) / 18.0
            ctx.saveGState()
            ctx.translateBy(x: rect.minX, y: rect.minY)
            ctx.scaleBy(x: scale, y: scale)

            NSColor.black.setStroke()
            NSColor.black.setFill()

            // Pad outline
            let padRect = NSRect(x: 2.2, y: 1.8, width: 11.4, height: 12.8)
            let padPath = NSBezierPath(roundedRect: padRect, xRadius: 2.2, yRadius: 2.2)
            padPath.lineWidth = 1.35
            padPath.stroke()

            // Top spiral binding rings
            for ringX in [4.9, 7.9, 10.9] {
                let ring = NSBezierPath()
                ring.move(to: NSPoint(x: ringX, y: 13.4))
                ring.line(to: NSPoint(x: ringX, y: 16.0))
                ring.lineWidth = 1.45
                ring.lineCapStyle = .round
                ring.stroke()
            }

            // Ruled lines inside the pad
            let lines: [(NSPoint, NSPoint)] = [
                (NSPoint(x: 4.5, y: 10.6), NSPoint(x: 11.2, y: 10.6)),
                (NSPoint(x: 4.5, y: 7.9), NSPoint(x: 9.7, y: 7.9)),
                (NSPoint(x: 4.5, y: 5.2), NSPoint(x: 7.5, y: 5.2)),
            ]
            for (start, end) in lines {
                let line = NSBezierPath()
                line.move(to: start)
                line.line(to: end)
                line.lineWidth = 1.15
                line.lineCapStyle = .round
                line.stroke()
            }

            // Diagonal pencil overlapping the bottom-right corner
            ctx.saveGState()
            ctx.translateBy(x: 12.6, y: 6.4)
            ctx.rotate(by: -CGFloat.pi / 4)

            // Pencil silhouette (pointing down-left in unrotated space -> along -Y here)
            let pencilPath = NSBezierPath()
            pencilPath.move(to: NSPoint(x: 0.0, y: -4.6))     // sharp tip
            pencilPath.line(to: NSPoint(x: 1.35, y: -2.4))    // right nib shoulder
            pencilPath.line(to: NSPoint(x: 1.35, y: 3.4))     // right barrel top
            pencilPath.curve(
                to: NSPoint(x: -1.35, y: 3.4),
                controlPoint1: NSPoint(x: 1.35, y: 4.3),
                controlPoint2: NSPoint(x: -1.35, y: 4.3)
            )
            pencilPath.line(to: NSPoint(x: -1.35, y: -2.4))   // left nib shoulder
            pencilPath.close()

            // Knock out underlying pad stroke so the pencil separates cleanly
            ctx.setBlendMode(.clear)
            pencilPath.lineWidth = 2.4
            pencilPath.lineJoinStyle = .round
            pencilPath.stroke()
            pencilPath.fill()

            // Fill crisp pencil
            ctx.setBlendMode(.normal)
            NSColor.black.setFill()
            pencilPath.fill()

            // Subtle collar cut line separating nib from barrel
            ctx.setBlendMode(.clear)
            let collar = NSBezierPath()
            collar.move(to: NSPoint(x: -1.5, y: -2.0))
            collar.line(to: NSPoint(x: 1.5, y: -2.0))
            collar.lineWidth = 0.85
            collar.stroke()

            ctx.restoreGState()
            ctx.restoreGState()
            return true
        }
        image.isTemplate = true
        return image
    }
}

struct ScratchpadGlyph: View {
    var size: CGFloat = 16

    var body: some View {
        Image(nsImage: ScratchpadIcons.menuBarImage(size: size))
            .renderingMode(.template)
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
    }
}
