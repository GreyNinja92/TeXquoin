// Renders the TeXsuite app icon at every macOS size into an asset catalog.
// Usage: swift Tools/make-icon.swift App/Assets.xcassets/AppIcon.appiconset
//
// Three cards in the colours of the three apps, on a dark tile, the front one carrying the TeX logo.
import AppKit

func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func withState(_ body: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    body()
    NSGraphicsContext.restoreGraphicsState()
}

/// "TeX" with Knuth's proportions: the E dropped by half an ex and tucked in on both sides.
func texLogo(size: CGFloat, center: CGPoint) -> NSBezierPath {
    let font = NSFont(name: "Baskerville-SemiBold", size: size) ?? .boldSystemFont(ofSize: size)
    let path = CGMutablePath()
    var x: CGFloat = 0
    let layout: [(Character, kern: CGFloat, drop: CGFloat)] = [("T", 0, 0), ("E", -0.20, 0.215), ("X", -0.135, 0)]
    for (letter, kern, drop) in layout {
        x += kern * size
        var chars = Array(String(letter).utf16)
        var glyphs = [CGGlyph](repeating: 0, count: chars.count)
        CTFontGetGlyphsForCharacters(font as CTFont, &chars, &glyphs, chars.count)
        if let glyph = CTFontCreatePathForGlyph(font as CTFont, glyphs[0], nil) {
            path.addPath(glyph, transform: CGAffineTransform(translationX: x, y: -drop * size))
        }
        x += CGFloat(CTFontGetAdvancesForGlyphs(font as CTFont, .horizontal, glyphs, nil, 1))
    }
    let box = path.boundingBoxOfPath
    var move = CGAffineTransform(translationX: center.x - box.midX, y: center.y - box.midY)
    return NSBezierPath(cgPath: path.copy(using: &move) ?? path)
}

func render(px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: px, height: px)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let scale = CGFloat(px) / 1024
    let transform = NSAffineTransform()
    transform.scale(by: scale)
    transform.concat()

    let body = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tile = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
    func shadow(_ c: NSColor, _ blur: CGFloat, _ drop: CGFloat) {
        let s = NSShadow()
        s.shadowColor = c
        s.shadowBlurRadius = blur * scale
        s.shadowOffset = NSSize(width: 0, height: -drop * scale)
        s.set()
    }
    withState { shadow(.black.withAlphaComponent(0.28), 26, 12); color(0x1B2030).setFill(); tile.fill() }
    withState {
        tile.addClip()
        NSGradient(colors: [color(0x4A546E), color(0x2A3146), color(0x171B29)], atLocations: [0, 0.5, 1], colorSpace: .sRGB)!.draw(in: body, angle: -90)
        NSGradient(colors: [color(0xFFFFFF, 0.18), color(0xFFFFFF, 0)])!
            .draw(fromCenter: NSPoint(x: 330, y: 880), radius: 0, toCenter: NSPoint(x: 330, y: 880), radius: 600, options: [])
    }

    // Back to front: TeXset's cream, BibStudio's amber, TeXfolio's blue.
    let cards: [(y: CGFloat, width: CGFloat, colors: [NSColor])] = [
        (512, 430, [color(0xFFF6E6), color(0xEBDCBF)]),
        (424, 510, [color(0xFFD27A), color(0xE79A22)]),
        (222, 590, [color(0x5A9BFF), color(0x2F66EA), color(0x1B3FB8)]),
    ]
    for (i, card) in cards.enumerated() {
        let height: CGFloat = i == 2 ? 420 : 290
        let rect = CGRect(x: 512 - card.width / 2, y: card.y, width: card.width, height: height)
        let shape = NSBezierPath(roundedRect: rect, xRadius: 74, yRadius: 74)
        withState { shadow(.black.withAlphaComponent(0.42), 30, i == 2 ? -10 : -6); card.colors.last!.setFill(); shape.fill() }
        withState { shape.addClip(); NSGradient(colors: card.colors)!.draw(in: rect, angle: -90) }
        withState {
            let edge = NSBezierPath(roundedRect: rect.insetBy(dx: 2.5, dy: 2.5), xRadius: 71, yRadius: 71)
            edge.lineWidth = 5
            color(0xFFFFFF, 0.28).setStroke()
            edge.stroke()
        }
    }
    withState {
        shadow(color(0x0B1F6B, 0.45), 16, 7)
        NSColor.white.setFill()
        texLogo(size: px <= 32 ? 300 : 262, center: CGPoint(x: 512, y: 432)).fill()
    }
    withState {
        let edge = NSBezierPath(roundedRect: body.insetBy(dx: 3, dy: 3), xRadius: 182, yRadius: 182)
        edge.lineWidth = 6
        color(0xFFFFFF, 0.12).setStroke()
        edge.stroke()
    }
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.appiconset")
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
var images: [[String: String]] = []
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(base)x\(base)\(scale == 2 ? "@2x" : "").png"
        try render(px: base * scale).write(to: out.appendingPathComponent(name))
        images.append(["idiom": "mac", "size": "\(base)x\(base)", "scale": "\(scale)x", "filename": name])
    }
}
let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys]).write(to: out.appendingPathComponent("Contents.json"))
print("Wrote \(images.count) images to \(out.path)")
