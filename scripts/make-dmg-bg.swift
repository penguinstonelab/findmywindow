// Renders the DMG installer background image (1x and 2x) for FindMyWindow.
// Usage: swift scripts/make-dmg-bg.swift <out-dir>
// Produces bg.png (540x320) and bg@2x.png (1080x640); combine with tiffutil -cathidpicheck.
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

let canvasW: CGFloat = 540
let canvasH: CGFloat = 320

let leftCenter = NSPoint(x: 140, y: canvasH - 142)
let rightCenter = NSPoint(x: 400, y: canvasH - 142)

func render(scale: Int) -> Data {
    let pxW = Int(canvasW) * scale
    let pxH = Int(canvasH) * scale
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pxW,
        pixelsHigh: pxH,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: canvasW, height: canvasH)

    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    ctx.imageInterpolation = .high
    ctx.shouldAntialias = true
    NSGraphicsContext.current = ctx

    let bgRect = NSRect(x: 0, y: 0, width: canvasW, height: canvasH)
    NSGradient(
        starting: NSColor(srgbRed: 0.968, green: 0.978, blue: 0.995, alpha: 1),
        ending: NSColor(srgbRed: 0.912, green: 0.935, blue: 0.972, alpha: 1)
    )!.draw(in: bgRect, angle: -90)

    // Subtle stacked-window frames behind the FindMyWindow app icon.
    let frameOffsets: [(CGFloat, CGFloat, CGFloat)] = [(-18, 12, 0.14), (0, 0, 0.22), (18, -12, 0.14)]
    for (dx, dy, alpha) in frameOffsets {
        let r = NSRect(x: leftCenter.x - 56 + dx, y: leftCenter.y - 42 + dy, width: 112, height: 84)
        let path = NSBezierPath(roundedRect: r, xRadius: 14, yRadius: 14)
        path.lineWidth = 1.75
        NSColor(srgbRed: 0.18, green: 0.56, blue: 0.92, alpha: alpha).setStroke()
        path.stroke()
    }

    // Soft rounded drop-zone card behind the Applications icon.
    let dropW: CGFloat = 136
    let dropH: CGFloat = 148
    let dropRect = NSRect(
        x: rightCenter.x - dropW / 2,
        y: rightCenter.y - dropH / 2 - 11,
        width: dropW,
        height: dropH
    )
    let dropPath = NSBezierPath(roundedRect: dropRect, xRadius: 22, yRadius: 22)
    NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.62).setFill()
    dropPath.fill()
    dropPath.lineWidth = 1.5
    dropPath.setLineDash([5, 4], count: 2, phase: 0)
    NSColor(srgbRed: 0.45, green: 0.54, blue: 0.66, alpha: 0.42).setStroke()
    dropPath.stroke()

    // Center arrow pointing from FindMyWindow -> Applications.
    let arrowY = leftCenter.y
    let shaftStartX: CGFloat = 248
    let shaftEndX: CGFloat = 298
    let headTipX: CGFloat = 309
    let headHalfH: CGFloat = 13

    let arrowPath = NSBezierPath()
    arrowPath.move(to: NSPoint(x: shaftStartX, y: arrowY))
    arrowPath.line(to: NSPoint(x: shaftEndX, y: arrowY))
    arrowPath.move(to: NSPoint(x: headTipX - 15, y: arrowY + headHalfH))
    arrowPath.line(to: NSPoint(x: headTipX, y: arrowY))
    arrowPath.move(to: NSPoint(x: headTipX - 15, y: arrowY - headHalfH))
    arrowPath.line(to: NSPoint(x: headTipX, y: arrowY))
    arrowPath.lineWidth = 5.0
    arrowPath.lineCapStyle = .round
    arrowPath.lineJoinStyle = .round

    let glow = NSShadow()
    glow.shadowColor = NSColor(srgbRed: 0.14, green: 0.56, blue: 0.94, alpha: 0.28)
    glow.shadowBlurRadius = 10
    glow.shadowOffset = .zero
    glow.set()
    NSColor(srgbRed: 0.14, green: 0.52, blue: 0.90, alpha: 1).setStroke()
    arrowPath.stroke()

    NSShadow().set()

    let caption = "Drag FindMyWindow to Applications"
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 13, weight: .medium),
        .foregroundColor: NSColor(srgbRed: 0.31, green: 0.37, blue: 0.46, alpha: 0.92),
    ]
    let textSize = (caption as NSString).size(withAttributes: attrs)
    let textOrigin = NSPoint(x: (canvasW - textSize.width) / 2, y: 26)
    (caption as NSString).draw(at: textOrigin, withAttributes: attrs)

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

try! render(scale: 1).write(to: URL(fileURLWithPath: "\(outDir)/bg.png"))
try! render(scale: 2).write(to: URL(fileURLWithPath: "\(outDir)/bg@2x.png"))
