// Draws every image in the app with Core Graphics, so the artwork is original and reproducible.
// Run from the repo root (macOS):  swift Tools/GenerateArt.swift
import AppKit

let assets = "PlantDoctor/Resources/Assets.xcassets"
let samples = "PlantDoctor/Resources/SampleImages"
let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

func gradient(_ colors: [CGColor]) -> CGGradient { CGGradient(colorsSpace: sRGB, colors: colors as CFArray, locations: nil)! }

/// Draws in a y-up coordinate system and writes the result to disk.
func render(_ path: String, width: Int, height: Int, opaque: Bool, _ draw: (CGContext) -> Void) {
    let info = opaque ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: sRGB, bitmapInfo: info.rawValue)!
    ctx.interpolationQuality = .high
    draw(ctx)
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    let isJPEG = path.hasSuffix("jpg")
    let data = rep.representation(using: isJPEG ? .jpeg : .png, properties: isJPEG ? [.compressionFactor: 0.85] : [:])!
    try! FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
    try! data.write(to: URL(fileURLWithPath: path))
}

/// Leaf outline pointing up from (0,0) to (0,1), with a maximum half-width of `w`.
func leafPath(_ w: CGFloat) -> CGPath {
    let p = CGMutablePath()
    p.move(to: .zero)
    p.addCurve(to: CGPoint(x: 0, y: 1), control1: CGPoint(x: w * 1.45, y: 0.12), control2: CGPoint(x: w * 1.15, y: 0.72))
    p.addCurve(to: .zero, control1: CGPoint(x: -w * 1.15, y: 0.72), control2: CGPoint(x: -w * 1.45, y: 0.12))
    p.closeSubpath()
    return p
}

struct LeafStyle { var light: CGColor, dark: CGColor, vein: CGColor }
let fresh = LeafStyle(light: color(0x8EDB6B), dark: color(0x1F8A4C), vein: color(0xDDF7C4, 0.75))
let deep = LeafStyle(light: color(0x55B96A), dark: color(0x0E5F3B), vein: color(0xBFEBB8, 0.55))
let lime = LeafStyle(light: color(0xC4EE7E), dark: color(0x4DAE4A), vein: color(0xF3FFDB, 0.8))

/// `angle` is measured clockwise from straight up. `spots` runs clipped to the leaf, in unit space.
func drawLeaf(_ c: CGContext, at base: CGPoint, angle: CGFloat, length: CGFloat, w: CGFloat = 0.3, style: LeafStyle, spots: ((CGContext) -> Void)? = nil) {
    c.saveGState()
    c.translateBy(x: base.x, y: base.y); c.rotate(by: -angle * .pi / 180); c.scaleBy(x: length, y: length)
    let path = leafPath(w)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -length * 0.02), blur: length * 0.06, color: color(0x06331E, 0.35))
    c.addPath(path); c.setFillColor(style.dark); c.fillPath()
    c.restoreGState()
    c.saveGState()
    c.addPath(path); c.clip()
    c.drawLinearGradient(gradient([style.dark, style.light]), start: CGPoint(x: w, y: 0), end: CGPoint(x: -w * 0.6, y: 1), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    // The right half sits slightly in shade, which reads as a fold along the midrib.
    c.setFillColor(color(0x04301C, 0.16)); c.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
    spots?(c)
    c.setStrokeColor(style.vein); c.setLineCap(.round)
    for i in 1...7 {
        let y = CGFloat(i) * 0.115, reach = w * (1.05 - abs(y - 0.42))
        c.setLineWidth(0.0075)
        for side in [CGFloat(-1), 1] {
            c.move(to: CGPoint(x: 0, y: y))
            c.addQuadCurve(to: CGPoint(x: side * reach, y: y + 0.17), control: CGPoint(x: side * reach * 0.55, y: y + 0.04))
        }
        c.strokePath()
    }
    c.setLineWidth(0.016); c.move(to: .zero); c.addLine(to: CGPoint(x: 0, y: 0.94)); c.strokePath()
    c.drawRadialGradient(gradient([color(0xFFFFFF, 0.32), color(0xFFFFFF, 0)]), startCenter: CGPoint(x: -w * 0.45, y: 0.66), startRadius: 0, endCenter: CGPoint(x: -w * 0.45, y: 0.66), endRadius: 0.32, options: [])
    c.restoreGState()
    c.restoreGState()
}

func stem(_ c: CGContext, from a: CGPoint, to b: CGPoint, bend: CGPoint, width: CGFloat) {
    c.setStrokeColor(color(0x2F8F4E)); c.setLineWidth(width); c.setLineCap(.round)
    c.move(to: a); c.addQuadCurve(to: b, control: bend); c.strokePath()
}

/// The potted plant shown on the launch screen, splash and onboarding. Design space is 1000 x 1000.
func drawPlant(_ c: CGContext) {
    let soil = CGPoint(x: 500, y: 330)
    c.saveGState() // soft ground shadow
    c.translateBy(x: 500, y: 62); c.scaleBy(x: 1, y: 0.13)
    c.drawRadialGradient(gradient([color(0x0B3D25, 0.34), color(0x0B3D25, 0)]), startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 300, options: [])
    c.restoreGState()

    let leaves: [(CGPoint, CGFloat, CGFloat, LeafStyle)] = [
        (CGPoint(x: 400, y: 470), -72, 330, deep), (CGPoint(x: 600, y: 470), 72, 330, deep),
        (CGPoint(x: 440, y: 560), -40, 390, deep), (CGPoint(x: 560, y: 560), 40, 390, deep),
        (CGPoint(x: 500, y: 560), 4, 420, fresh),
        (CGPoint(x: 425, y: 430), -55, 350, fresh), (CGPoint(x: 575, y: 430), 55, 350, fresh),
        (CGPoint(x: 462, y: 440), -20, 350, lime), (CGPoint(x: 540, y: 430), 24, 330, lime),
    ]
    for l in leaves { stem(c, from: soil, to: l.0, bend: CGPoint(x: (soil.x + l.0.x) / 2, y: l.0.y - 10), width: 13) }
    for l in leaves { drawLeaf(c, at: l.0, angle: l.1, length: l.2, style: l.3) }

    // Pot
    let body = CGMutablePath()
    body.move(to: CGPoint(x: 335, y: 320)); body.addLine(to: CGPoint(x: 665, y: 320)); body.addLine(to: CGPoint(x: 618, y: 100))
    body.addQuadCurve(to: CGPoint(x: 585, y: 72), control: CGPoint(x: 612, y: 72)); body.addLine(to: CGPoint(x: 415, y: 72))
    body.addQuadCurve(to: CGPoint(x: 382, y: 100), control: CGPoint(x: 388, y: 72)); body.closeSubpath()
    c.saveGState(); c.addPath(body); c.clip()
    c.drawLinearGradient(gradient([color(0xFFFFFF), color(0xF1F5EE), color(0xC9D6CB)]), start: CGPoint(x: 340, y: 0), end: CGPoint(x: 665, y: 0), options: [])
    c.drawLinearGradient(gradient([color(0x1D4A33, 0.28), color(0x1D4A33, 0)]), start: CGPoint(x: 0, y: 318), end: CGPoint(x: 0, y: 262), options: [])
    c.restoreGState()
    let rim = CGPath(roundedRect: CGRect(x: 312, y: 298, width: 376, height: 62), cornerWidth: 24, cornerHeight: 24, transform: nil)
    c.saveGState(); c.addPath(rim); c.clip()
    c.drawLinearGradient(gradient([color(0xFFFFFF), color(0xF6F9F4), color(0xD3DFD4)]), start: CGPoint(x: 312, y: 0), end: CGPoint(x: 688, y: 0), options: [])
    c.restoreGState()
}

// MARK: App icon

enum IconKind { case light, dark, tinted }
func drawIcon(_ c: CGContext, _ kind: IconKind) {
    let full = CGRect(x: 0, y: 0, width: 1024, height: 1024)
    switch kind {
    case .light: c.drawLinearGradient(gradient([color(0x9BE36F), color(0x2FB567), color(0x0B7A4B)]), start: CGPoint(x: 200, y: 1024), end: CGPoint(x: 824, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    case .dark: c.drawLinearGradient(gradient([color(0x1B3A2B), color(0x0A1711)]), start: CGPoint(x: 0, y: 1024), end: CGPoint(x: 0, y: 0), options: [])
    case .tinted: c.setFillColor(color(0x000000)); c.fill(full)
    }
    let front: [CGColor], back: [CGColor], cross: CGColor
    switch kind {
    case .light: front = [color(0xDDF8D2), color(0xFFFFFF)]; back = [color(0xFFFFFF, 0.28), color(0xFFFFFF, 0.5)]; cross = color(0x17935A)
    case .dark: front = [color(0x2BA864), color(0xA6EC7C)]; back = [color(0x57C97E, 0.28), color(0xA6EC7C, 0.45)]; cross = color(0x0C2318)
    case .tinted: front = [color(0xB8B8B8), color(0xFFFFFF)]; back = [color(0x5A5A5A), color(0x7C7C7C)]; cross = color(0x1A1A1A)
    }
    // Two overlapping translucent leaves growing from one point, with a medical cross on the front leaf.
    func iconLeaf(_ angle: CGFloat, _ length: CGFloat, _ w: CGFloat, _ colors: [CGColor], shadow: Bool) {
        c.saveGState()
        c.translateBy(x: 488, y: 180); c.rotate(by: -angle * .pi / 180); c.scaleBy(x: length, y: length)
        if shadow && kind != .tinted {
            c.saveGState(); c.setShadow(offset: CGSize(width: 0, height: -14), blur: 46, color: color(0x053D24, 0.4))
            c.addPath(leafPath(w)); c.setFillColor(colors[0]); c.fillPath(); c.restoreGState()
        }
        c.addPath(leafPath(w)); c.clip()
        c.drawLinearGradient(gradient(colors), start: .zero, end: CGPoint(x: 0, y: 1), options: [])
        c.restoreGState()
    }
    iconLeaf(-38, 560, 0.34, back, shadow: false)
    iconLeaf(24, 730, 0.36, front, shadow: true)
    c.saveGState()
    c.translateBy(x: 488, y: 180); c.rotate(by: -24 * .pi / 180); c.translateBy(x: 0, y: 345); c.rotate(by: 24 * .pi / 180)
    c.setFillColor(cross)
    c.addPath(CGPath(roundedRect: CGRect(x: -34, y: -108, width: 68, height: 216), cornerWidth: 30, cornerHeight: 30, transform: nil))
    c.fillPath()
    c.addPath(CGPath(roundedRect: CGRect(x: -108, y: -34, width: 216, height: 68), cornerWidth: 30, cornerHeight: 30, transform: nil))
    c.fillPath()
    c.restoreGState()
}

// MARK: Sample leaves (illustrations, not real photos)

/// Small seeded generator so the images are identical on every run.
struct Seeded: RandomNumberGenerator { var s: UInt64; mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; return s ^ (s >> 31) } }

func spots(_ seed: UInt64, count: Int, radius: ClosedRange<CGFloat>, colors: [CGColor]) -> (CGContext) -> Void {
    { c in
        var g = Seeded(s: seed)
        for _ in 0..<count {
            let x = CGFloat.random(in: -0.26...0.26, using: &g), y = CGFloat.random(in: 0.1...0.85, using: &g), r = CGFloat.random(in: radius, using: &g)
            for (i, col) in colors.enumerated() {
                let k = r * (1 - CGFloat(i) / CGFloat(colors.count))
                c.setFillColor(col); c.fillEllipse(in: CGRect(x: x - k, y: y - k * 0.9, width: 2 * k, height: 1.8 * k))
            }
        }
    }
}

func sample(_ name: String, background: [CGColor], style: LeafStyle, w: CGFloat, angle: CGFloat, spots: ((CGContext) -> Void)?) {
    render("\(samples)/\(name).jpg", width: 900, height: 900, opaque: true) { c in
        c.drawLinearGradient(gradient(background), start: CGPoint(x: 0, y: 900), end: CGPoint(x: 900, y: 0), options: [])
        let r = angle * .pi / 180
        let base = CGPoint(x: 450 - sin(r) * 370, y: 450 - cos(r) * 370)
        stem(c, from: CGPoint(x: base.x - sin(r) * 70, y: base.y - cos(r) * 70), to: base, bend: base, width: 14)
        drawLeaf(c, at: base, angle: angle, length: 740, w: w, style: style, spots: spots)
    }
}

// MARK: Write everything

func writeJSON(_ path: String, _ text: String) {
    try! FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
    try! text.write(toFile: path, atomically: true, encoding: .utf8)
}
let info = "\"info\" : { \"author\" : \"xcode\", \"version\" : 1 }"
writeJSON("\(assets)/Contents.json", "{ \(info) }\n")

let icon = "\(assets)/AppIcon.appiconset"
for (name, kind) in [("icon-light", IconKind.light), ("icon-dark", .dark), ("icon-tinted", .tinted)] {
    render("\(icon)/\(name).png", width: 1024, height: 1024, opaque: true) { drawIcon($0, kind) }
}
func iconEntry(_ file: String, _ look: String?) -> String {
    let appearance = look.map { "\"appearances\" : [ { \"appearance\" : \"luminosity\", \"value\" : \"\($0)\" } ], " } ?? ""
    return "    { \(appearance)\"filename\" : \"\(file).png\", \"idiom\" : \"universal\", \"platform\" : \"ios\", \"size\" : \"1024x1024\" }"
}
writeJSON("\(icon)/Contents.json", "{\n  \"images\" : [\n" + [iconEntry("icon-light", nil), iconEntry("icon-dark", "dark"), iconEntry("icon-tinted", "tinted")].joined(separator: ",\n") + "\n  ],\n  \(info)\n}\n")

let plant = "\(assets)/LaunchPlant.imageset"
for scale in [2, 3] {
    render("\(plant)/plant@\(scale)x.png", width: 260 * scale, height: 260 * scale, opaque: false) { c in
        c.scaleBy(x: CGFloat(260 * scale) / 1000, y: CGFloat(260 * scale) / 1000); drawPlant(c)
    }
}
writeJSON("\(plant)/Contents.json", "{\n  \"images\" : [\n    { \"idiom\" : \"universal\", \"scale\" : \"1x\" },\n    { \"filename\" : \"plant@2x.png\", \"idiom\" : \"universal\", \"scale\" : \"2x\" },\n    { \"filename\" : \"plant@3x.png\", \"idiom\" : \"universal\", \"scale\" : \"3x\" }\n  ],\n  \(info)\n}\n")

func colorSet(_ name: String, light: (String, String, String), dark: (String, String, String)) {
    func entry(_ c: (String, String, String)) -> String { "\"color\" : { \"color-space\" : \"srgb\", \"components\" : { \"alpha\" : \"1.000\", \"blue\" : \"\(c.2)\", \"green\" : \"\(c.1)\", \"red\" : \"\(c.0)\" } }, \"idiom\" : \"universal\"" }
    writeJSON("\(assets)/\(name).colorset/Contents.json", "{\n  \"colors\" : [\n    { \(entry(light)) },\n    { \"appearances\" : [ { \"appearance\" : \"luminosity\", \"value\" : \"dark\" } ], \(entry(dark)) }\n  ],\n  \(info)\n}\n")
}
// Keep these in step with Theme.swift.
colorSet("AccentColor", light: ("0x12", "0x7A", "0x46"), dark: ("0x6F", "0xD8", "0x8F"))
colorSet("LaunchBackground", light: ("0xEA", "0xF6", "0xE6"), dark: ("0x0B", "0x17", "0x11"))

let paper = [color(0xF3F1EC), color(0xD9D5CB)], slate = [color(0xB9C0C4), color(0x8C959B)]
sample("sample_leaf_1", background: paper, style: fresh, w: 0.3, angle: 20, spots: nil)
sample("sample_leaf_2", background: slate, style: deep, w: 0.32, angle: -25, spots: spots(7, count: 13, radius: 0.025...0.065, colors: [color(0xD9C44A, 0.75), color(0x7A4A1E), color(0xA9743A), color(0x4A2A10)]))
sample("sample_leaf_3", background: paper, style: fresh, w: 0.28, angle: 35, spots: spots(21, count: 42, radius: 0.008...0.02, colors: [color(0xC9651B), color(0xF0A13A)]))
sample("sample_leaf_4", background: slate, style: deep, w: 0.34, angle: 10, spots: spots(33, count: 26, radius: 0.03...0.08, colors: [color(0xFFFFFF, 0.28), color(0xFFFFFF, 0.4)]))
sample("sample_leaf_5", background: paper, style: deep, w: 0.3, angle: -15, spots: spots(5, count: 6, radius: 0.08...0.15, colors: [color(0x6B7A35, 0.6), color(0x3A2A18, 0.92), color(0x23190F)]))
sample("sample_leaf_6", background: slate, style: LeafStyle(light: color(0xF1E36B), dark: color(0x7FAE3C), vein: color(0x2E7D32, 0.8)), w: 0.27, angle: 28, spots: nil)
print("Artwork written")
