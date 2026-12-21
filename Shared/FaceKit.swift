import SwiftUI

// Shared by Brim.app and Brim.saver. Every face is drawn in a 148-point design square and
// scaled as vectors, so it is equally crisp in the notch and across a 6K display.

extension Color {
    static let watchAccent = Color(red: 1, green: 0.55, blue: 0.16)
    static let gilt = Color(red: 0.86, green: 0.71, blue: 0.43)
    init(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) { self.init(.sRGB, red: r, green: g, blue: b, opacity: a) }
}

enum WatchFace: String, CaseIterable, Identifiable {
    case calibre, seraph, tourbillon, guilloche, nocturne, moonphase, panda, diver, pilot, bauhaus
    var id: String { rawValue }
    var title: String {
        switch self {
        case .calibre: "Calibre"; case .seraph: "Seraph"; case .tourbillon: "Tourbillon"; case .guilloche: "Guilloché"
        case .nocturne: "Nocturne"; case .bauhaus: "Bauhaus"; case .diver: "Diver"
        case .pilot: "Pilot"; case .moonphase: "Moonphase"; case .panda: "Panda"
        }
    }
    var blurb: String {
        switch self {
        case .calibre: "Open heart, power reserve, sunburst dial"
        case .seraph: "Pearl, wings and feathered hands"
        case .tourbillon: "Skeleton movement, cage turns each minute"
        case .guilloche: "Engine-turned silver, blued hands"
        case .nocturne: "Aventurine and tonight's southern sky"
        case .bauhaus: "Clean white dial, quartz tick"
        case .diver: "Rotating bezel and glowing markers"
        case .pilot: "Matte black with large numerals"
        case .moonphase: "Gold and green with today's moon"
        case .panda: "Chronograph with black sub-dials"
        }
    }
    /// Colour for the weekday label beside the watch.
    var accent: Color {
        switch self {
        case .calibre: .watchAccent
        case .seraph: Color(0.95, 0.83, 0.56)
        case .tourbillon: Color(0.93, 0.66, 0.55)
        case .guilloche: Color(0.45, 0.58, 0.95)
        case .nocturne: Color(0.98, 0.84, 0.5)
        case .bauhaus: Color(0.9, 0.2, 0.15)
        case .diver: Color(1, 0.45, 0.1)
        case .pilot: Color(white: 0.75)
        case .moonphase: Color(0.92, 0.78, 0.48)
        case .panda: Color(0.95, 0.25, 0.2)
        }
    }
    var next: WatchFace { let all = Self.allCases; return all[(all.firstIndex(of: self)! + 1) % all.count] }

    var art: FaceArt {
        switch self {
        case .calibre: CalibreFace.art
        case .seraph: SeraphFace.art
        case .tourbillon: TourbillonFace.art
        case .guilloche: GuillocheFace.art
        case .nocturne: NocturneFace.art
        case .bauhaus: BauhausFace.art
        case .diver: DiverFace.art
        case .pilot: PilotFace.art
        case .moonphase: MoonphaseFace.art
        case .panda: PandaFace.art
        }
    }
    /// How often the moving layer must redraw. Faces with a visible balance or cage need real frames.
    var frameInterval: Double {
        switch self {
        case .calibre, .tourbillon: 1.0 / 30
        case .bauhaus: 1.0 / 4
        case .seraph, .nocturne: 1.0 / 16
        default: 1.0 / 12
        }
    }
}

typealias FaceDraw = (inout GraphicsContext, WG, Date) -> Void

/// A face in three layers: the dial (static, redrawn once a minute), the moving parts, and the glass.
struct FaceArt {
    let dial: FaceDraw
    let motion: FaceDraw
    var glass: FaceDraw? = nil
    /// Optional static layer over the moving parts (bridges over wheels), with `hands` moving above it.
    var bridges: FaceDraw? = nil
    var hands: FaceDraw? = nil
}

let faceDesign: CGFloat = 148

extension GraphicsContext {
    /// Maps the canvas onto the 148-point design square, centred.
    mutating func design(_ size: CGSize) -> WG {
        let s = min(size.width, size.height)
        translateBy(x: (size.width - s) / 2, y: (size.height - s) / 2)
        scaleBy(x: s / faceDesign, y: s / faceDesign)
        return WG(CGSize(width: faceDesign, height: faceDesign))
    }
}

/// One canvas, everything at `date`. Use for stills and renders.
struct WatchFaceView: View {
    let face: WatchFace
    let date: Date
    var body: some View {
        Canvas { ctx, size in
            let g = ctx.design(size), a = face.art
            a.dial(&ctx, g, date); a.motion(&ctx, g, date)
            a.bridges?(&ctx, g, date); a.hands?(&ctx, g, date)
            a.glass?(&ctx, g, date)
        }
    }
}

/// A running watch. The dial and glass are cached between minutes; only the hands and
/// movement redraw at `interval` (defaults to what the face needs).
struct LiveFaceView: View {
    let face: WatchFace
    var interval: Double? = nil
    private func moving(_ draw: @escaping FaceDraw) -> some View {
        TimelineView(.animation(minimumInterval: interval ?? face.frameInterval)) { tl in
            Canvas { ctx, size in
                let g = ctx.design(size)
                draw(&ctx, g, tl.date)
            }
        }
    }
    var body: some View {
        ZStack {
            TimelineView(.everyMinute) { tl in FaceLayer(face: face, layer: 0, minute: Int(tl.date.timeIntervalSince1970 / 60)).equatable() }
            moving(face.art.motion)
            if let hands = face.art.hands {
                TimelineView(.everyMinute) { tl in FaceLayer(face: face, layer: 1, minute: Int(tl.date.timeIntervalSince1970 / 60)).equatable() }
                moving(hands)
            }
            if face.art.glass != nil {
                TimelineView(.everyMinute) { tl in FaceLayer(face: face, layer: 2, minute: Int(tl.date.timeIntervalSince1970 / 60)).equatable() }
            }
        }
    }
}

private struct FaceLayer: View, Equatable {
    let face: WatchFace
    let layer: Int
    let minute: Int
    var body: some View {
        Canvas { ctx, size in
            let g = ctx.design(size)
            let date = Date(timeIntervalSince1970: Double(minute) * 60 + 1)
            switch layer {
            case 0: face.art.dial(&ctx, g, date)
            case 1: face.art.bridges?(&ctx, g, date)
            default: face.art.glass?(&ctx, g, date)
            }
        }
    }
}

// MARK: - Geometry

struct WG {
    let c: CGPoint
    let r: CGFloat
    init(_ size: CGSize) { r = min(size.width, size.height) / 2; c = CGPoint(x: size.width / 2, y: size.height / 2) }

    func pt(_ a: Double, _ l: CGFloat, _ o: CGPoint? = nil) -> CGPoint {
        let o = o ?? c
        return CGPoint(x: o.x + CGFloat(sin(a)) * l, y: o.y - CGFloat(cos(a)) * l)
    }
    func circ(_ rad: CGFloat, _ o: CGPoint? = nil) -> Path {
        let o = o ?? c
        return Path(ellipseIn: CGRect(x: o.x - rad, y: o.y - rad, width: rad * 2, height: rad * 2))
    }
    func ring(_ outer: CGFloat, _ inner: CGFloat, _ o: CGPoint? = nil) -> Path {
        var p = circ(outer, o); p.addPath(circ(inner, o)); return p
    }
    func ray(_ a: Double, _ from: CGFloat, _ to: CGFloat, _ o: CGPoint? = nil) -> Path {
        var p = Path(); p.move(to: pt(a, from, o)); p.addLine(to: pt(a, to, o)); return p
    }
    func off(_ p: CGPoint, _ a: Double, _ w: CGFloat) -> CGPoint {
        CGPoint(x: p.x + CGFloat(cos(a)) * w, y: p.y + CGFloat(sin(a)) * w)
    }
    /// Parallel-sided hand with a pointed tip.
    func sword(_ a: Double, len: CGFloat, width w: CGFloat, tail: CGFloat, shoulder: CGFloat = 0.84) -> Path {
        let back = pt(a, -tail), sh = pt(a, len * shoulder), tip = pt(a, len)
        var p = Path()
        p.move(to: off(back, a, -w / 2)); p.addLine(to: off(back, a, w / 2))
        p.addLine(to: off(sh, a, w / 2)); p.addLine(to: tip); p.addLine(to: off(sh, a, -w / 2))
        p.closeSubpath()
        return p
    }
    /// Leaf ("feuille") hand: a slim lens shape.
    func leaf(_ a: Double, len: CGFloat, width w: CGFloat, tail: CGFloat) -> Path {
        let back = pt(a, -tail), tip = pt(a, len), mid = pt(a, len * 0.42)
        var p = Path()
        p.move(to: back)
        p.addQuadCurve(to: tip, control: off(mid, a, w))
        p.addQuadCurve(to: back, control: off(mid, a, -w))
        return p
    }
    func triangle(_ a: Double, outer: CGFloat, inner: CGFloat, width w: CGFloat) -> Path {
        let o = pt(a, outer)
        var p = Path()
        p.move(to: off(o, a, -w / 2)); p.addLine(to: off(o, a, w / 2)); p.addLine(to: pt(a, inner)); p.closeSubpath()
        return p
    }
    /// Four-pointed sparkle.
    func star(_ o: CGPoint, _ rad: CGFloat, waist: CGFloat = 0.22, rot: Double = 0) -> Path {
        var p = Path()
        for i in 0..<8 {
            let q = pt(rot + Double(i) * .pi / 4, i % 2 == 0 ? rad : rad * waist, o)
            i == 0 ? p.move(to: q) : p.addLine(to: q)
        }
        p.closeSubpath()
        return p
    }
    func gear(_ o: CGPoint, radius: CGFloat, teeth: Int, angle: Double, depth: CGFloat) -> Path {
        var p = Path()
        let n = teeth * 4
        for i in 0..<n {
            let a = angle + Double(i) / Double(n) * 2 * .pi
            let q = pt(a, (i % 4 == 0 || i % 4 == 1) ? radius : radius - depth, o)
            i == 0 ? p.move(to: q) : p.addLine(to: q)
        }
        p.closeSubpath()
        return p
    }

    static func g(_ stops: [(Double, Double, Double)]) -> Gradient { Gradient(colors: stops.map { Color($0.0, $0.1, $0.2) }) }
    static let steel = Gradient(colors: [Color(white: 0.92), Color(white: 0.4), Color(white: 0.8), Color(white: 0.3),
                                         Color(white: 0.75), Color(white: 0.45), Color(white: 0.92)])
    static let platinum = Gradient(colors: [Color(white: 0.97), Color(white: 0.58), Color(white: 0.9), Color(white: 0.5),
                                            Color(white: 0.86), Color(white: 0.62), Color(white: 0.97)])
    static let gunmetal = Gradient(colors: [Color(white: 0.42), Color(white: 0.16), Color(white: 0.34), Color(white: 0.12),
                                            Color(white: 0.3), Color(white: 0.18), Color(white: 0.42)])
    static let gold = g([(0.99, 0.89, 0.62), (0.6, 0.44, 0.2), (0.95, 0.8, 0.5), (0.5, 0.36, 0.15), (0.92, 0.78, 0.48), (0.99, 0.89, 0.62)])
    static let champagne = g([(1, 0.96, 0.84), (0.7, 0.56, 0.34), (0.99, 0.91, 0.72), (0.6, 0.46, 0.27), (0.96, 0.87, 0.66), (1, 0.96, 0.84)])
    static let rose = g([(0.99, 0.84, 0.76), (0.6, 0.36, 0.29), (0.94, 0.71, 0.61), (0.48, 0.28, 0.22), (0.9, 0.66, 0.56), (0.99, 0.84, 0.76)])

    func drawCase(_ ctx: inout GraphicsContext, _ g: Gradient) {
        var s = ctx
        s.addFilter(.shadow(color: .black.opacity(0.7), radius: 6, y: 3))
        s.fill(circ(r - 1), with: .conicGradient(g, center: c, angle: .degrees(-20)))
        ctx.stroke(circ(r - 1.3), with: .color(.white.opacity(0.35)), lineWidth: 0.4)
        ctx.stroke(circ(r - 3.5), with: .color(.black.opacity(0.5)), lineWidth: 0.8)
    }
    func label(_ ctx: inout GraphicsContext, _ s: String, size: CGFloat, weight: Font.Weight = .semibold,
               design: Font.Design = .default, tracking: CGFloat = 1.5, italic: Bool = false, color: Color, at p: CGPoint) {
        var f = Font.system(size: size, weight: weight, design: design)
        if italic { f = f.italic() }
        ctx.draw(Text(s).font(f).tracking(tracking).foregroundStyle(color), at: p)
    }
    /// Text set along a circle, centred on angle `a` (reads clockwise, upright at the top).
    func arcText(_ ctx: inout GraphicsContext, _ s: String, radius: CGFloat, at a: Double, size: CGFloat,
                 weight: Font.Weight = .medium, design: Font.Design = .default, spacing: Double, color: Color, flip: Bool = false) {
        let chars = Array(s)
        let start = a - spacing * Double(chars.count - 1) / 2 * (flip ? -1 : 1)
        for (i, ch) in chars.enumerated() {
            let ang = start + Double(i) * spacing * (flip ? -1 : 1)
            var t = ctx
            let p = pt(ang, radius)
            t.translateBy(x: p.x, y: p.y)
            t.rotate(by: .radians(ang + (flip ? .pi : 0)))
            t.draw(Text(String(ch)).font(.system(size: size, weight: weight, design: design)).foregroundStyle(color), at: .zero)
        }
    }
    /// A soft glare across the glass.
    func glare(_ ctx: inout GraphicsContext, _ d: CGFloat, strength: Double = 0.09) {
        var glass = ctx
        glass.clip(to: circ(d))
        glass.fill(Path(ellipseIn: CGRect(x: c.x - d * 1.1, y: c.y - d * 1.35, width: d * 1.9, height: d * 1.25)),
                   with: .linearGradient(Gradient(colors: [.white.opacity(strength), .white.opacity(0)]),
                                         startPoint: CGPoint(x: c.x - d, y: c.y - d), endPoint: CGPoint(x: c.x, y: c.y)))
    }
    /// Blued screw head with a slot.
    func screw(_ ctx: inout GraphicsContext, _ o: CGPoint, _ rad: CGFloat, slot: Double, blued: Bool = true) {
        let head = blued ? Gradient(colors: [Color(0.35, 0.5, 0.95), Color(0.06, 0.1, 0.35)]) : WG.steel
        ctx.fill(circ(rad, o), with: .radialGradient(head, center: CGPoint(x: o.x - rad * 0.4, y: o.y - rad * 0.4), startRadius: 0, endRadius: rad * 1.6))
        ctx.stroke(circ(rad, o), with: .color(.black.opacity(0.5)), lineWidth: 0.12)
        ctx.stroke(ray(slot, -rad * 0.85, rad * 0.85, o), with: .color(.black.opacity(0.7)), lineWidth: rad * 0.28)
    }
    /// Ruby jewel.
    func jewel(_ ctx: inout GraphicsContext, _ o: CGPoint, _ rad: CGFloat) {
        ctx.fill(circ(rad * 1.5, o), with: .color(Color(0.85, 0.82, 0.78)))
        ctx.fill(circ(rad, o), with: .radialGradient(Gradient(colors: [Color(1, 0.45, 0.55), Color(0.55, 0.02, 0.12)]),
                                                     center: CGPoint(x: o.x - rad * 0.3, y: o.y - rad * 0.3), startRadius: 0, endRadius: rad * 1.3))
        ctx.fill(circ(rad * 0.25, CGPoint(x: o.x - rad * 0.35, y: o.y - rad * 0.35)), with: .color(.white.opacity(0.8)))
    }
}

/// Hand positions. `beats` = steps per second (1 quartz, 6 or 8 mechanical).
struct WatchTime {
    let h: Double, m: Double, s: Double, raw: Double, hour24: Double
    init(_ date: Date, beats: Double) {
        let k = Calendar.current.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
        raw = Double(k.second!) + Double(k.nanosecond!) / 1e9
        s = floor(raw * beats) / beats
        m = Double(k.minute!) + raw / 60
        h = Double(k.hour! % 12) + m / 60
        hour24 = Double(k.hour!) + m / 60
    }
    var hA: Double { h / 12 * 2 * .pi }
    var mA: Double { m / 60 * 2 * .pi }
    var sA: Double { s / 60 * 2 * .pi }
}

func shadowed(_ ctx: GraphicsContext, _ o: Double = 0.55, radius: CGFloat = 2, x: CGFloat = 0.8, y: CGFloat = 2) -> GraphicsContext {
    var h = ctx; h.addFilter(.shadow(color: .black.opacity(o), radius: radius, x: x, y: y)); return h
}

/// Deterministic pseudo-random numbers so textures are identical on every redraw.
struct Seeded {
    private var s: UInt64
    init(_ seed: UInt64) { s = seed &* 0x9E3779B97F4A7C15 | 1 }
    mutating func next() -> Double {
        s ^= s << 13; s ^= s >> 7; s ^= s << 17
        return Double(s % 1_000_000) / 1_000_000
    }
}
