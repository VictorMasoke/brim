import SwiftUI

enum WatchFace: String, CaseIterable, Identifiable {
    case calibre, bauhaus, diver, pilot, moonphase, panda
    var id: String { rawValue }
    var title: String {
        switch self {
        case .calibre: "Calibre"; case .bauhaus: "Bauhaus"; case .diver: "Diver"
        case .pilot: "Pilot"; case .moonphase: "Moonphase"; case .panda: "Panda"
        }
    }
    var blurb: String {
        switch self {
        case .calibre: "Open heart, power reserve, sunburst dial"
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
        case .bauhaus: Color(red: 0.9, green: 0.2, blue: 0.15)
        case .diver: Color(red: 1, green: 0.45, blue: 0.1)
        case .pilot: Color(white: 0.75)
        case .moonphase: Color(red: 0.92, green: 0.78, blue: 0.48)
        case .panda: Color(red: 0.95, green: 0.25, blue: 0.2)
        }
    }
    var next: WatchFace { let all = Self.allCases; return all[(all.firstIndex(of: self)! + 1) % all.count] }
}

struct WatchFaceView: View {
    let face: WatchFace
    let date: Date
    var body: some View {
        switch face {
        case .calibre: MechanicalWatch(date: date)
        case .bauhaus: BauhausWatch(date: date)
        case .diver: DiverWatch(date: date)
        case .pilot: PilotWatch(date: date)
        case .moonphase: MoonphaseWatch(date: date)
        case .panda: PandaWatch(date: date)
        }
    }
}

// MARK: - Shared geometry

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
    func ray(_ a: Double, _ from: CGFloat, _ to: CGFloat, _ o: CGPoint? = nil) -> Path {
        var p = Path(); p.move(to: pt(a, from, o)); p.addLine(to: pt(a, to, o)); return p
    }
    private func off(_ p: CGPoint, _ a: Double, _ w: CGFloat) -> CGPoint {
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

    static let steel = Gradient(colors: [Color(white: 0.92), Color(white: 0.4), Color(white: 0.8), Color(white: 0.3),
                                         Color(white: 0.75), Color(white: 0.45), Color(white: 0.92)])
    static let gunmetal = Gradient(colors: [Color(white: 0.42), Color(white: 0.16), Color(white: 0.34), Color(white: 0.12),
                                            Color(white: 0.3), Color(white: 0.18), Color(white: 0.42)])
    static let gold = Gradient(colors: [Color(red: 0.99, green: 0.89, blue: 0.62), Color(red: 0.6, green: 0.44, blue: 0.2),
                                        Color(red: 0.95, green: 0.8, blue: 0.5), Color(red: 0.5, green: 0.36, blue: 0.15),
                                        Color(red: 0.92, green: 0.78, blue: 0.48), Color(red: 0.99, green: 0.89, blue: 0.62)])

    func drawCase(_ ctx: inout GraphicsContext, _ g: Gradient) {
        var s = ctx
        s.addFilter(.shadow(color: .black.opacity(0.7), radius: 6, y: 3))
        s.fill(circ(r - 1), with: .conicGradient(g, center: c, angle: .degrees(-20)))
        ctx.stroke(circ(r - 3.5), with: .color(.black.opacity(0.5)), lineWidth: 0.8)
    }
    func label(_ ctx: inout GraphicsContext, _ s: String, size: CGFloat, weight: Font.Weight = .semibold,
               design: Font.Design = .default, tracking: CGFloat = 1.5, color: Color, at p: CGPoint) {
        ctx.draw(Text(s).font(.system(size: size, weight: weight, design: design)).tracking(tracking).foregroundStyle(color), at: p)
    }
}

/// Hand positions. `beats` = steps per second (1 quartz, 6 mechanical).
struct WatchTime {
    let h: Double, m: Double, s: Double, hour24: Double
    init(_ date: Date, beats: Double) {
        let k = Calendar.current.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
        let raw = Double(k.second!) + Double(k.nanosecond!) / 1e9
        s = floor(raw * beats) / beats
        m = Double(k.minute!) + raw / 60
        h = Double(k.hour! % 12) + m / 60
        hour24 = Double(k.hour!) + m / 60
    }
    var hA: Double { h / 12 * 2 * .pi }
    var mA: Double { m / 60 * 2 * .pi }
    var sA: Double { s / 60 * 2 * .pi }
}

private func shadowed(_ ctx: GraphicsContext, _ o: Double = 0.55) -> GraphicsContext {
    var h = ctx; h.addFilter(.shadow(color: .black.opacity(o), radius: 2, x: 0.8, y: 2)); return h
}

// MARK: - Bauhaus

struct BauhausWatch: View {
    let date: Date
    var body: some View {
        Canvas { ctx, size in
            let g = WG(size), d = g.r - 4.5
            g.drawCase(&ctx, WG.steel)
            ctx.fill(g.circ(d), with: .color(Color(red: 0.95, green: 0.95, blue: 0.93)))
            for i in 0..<60 {
                let a = Double(i) / 60 * 2 * .pi, hour = i % 5 == 0
                ctx.stroke(g.ray(a, d - 3, d - (hour ? 9 : 5.5)), with: .color(.black.opacity(hour ? 0.85 : 0.5)), lineWidth: hour ? 1.3 : 0.6)
            }
            for n in 1...12 {
                ctx.draw(Text("\(n)").font(.system(size: d * 0.14, weight: .light)).foregroundStyle(Color.black.opacity(0.85)),
                         at: g.pt(Double(n) / 12 * 2 * .pi, d * 0.71))
            }
            g.label(&ctx, "BRIM", size: d * 0.085, weight: .medium, tracking: 2.5, color: .black.opacity(0.8), at: CGPoint(x: g.c.x, y: g.c.y - d * 0.34))
            g.label(&ctx, "bauhaus", size: d * 0.075, weight: .regular, tracking: 0.5, color: .black.opacity(0.45), at: CGPoint(x: g.c.x, y: g.c.y + d * 0.36))
            let t = WatchTime(date, beats: 1)
            var h = shadowed(ctx, 0.25)
            h.stroke(g.ray(t.hA, -d * 0.08, d * 0.5), with: .color(.black), style: StrokeStyle(lineWidth: 3, lineCap: .butt))
            h.stroke(g.ray(t.mA, -d * 0.1, d * 0.82), with: .color(.black), style: StrokeStyle(lineWidth: 2, lineCap: .butt))
            let red = Color(red: 0.88, green: 0.16, blue: 0.1)
            h.stroke(g.ray(t.sA, -d * 0.22, d * 0.88), with: .color(red), lineWidth: 0.8)
            h.fill(g.circ(2.6), with: .color(.black))
            ctx.fill(g.circ(1.4), with: .color(red))
        }
    }
}

// MARK: - Diver

struct DiverWatch: View {
    let date: Date
    var body: some View {
        Canvas { ctx, size in
            let g = WG(size), r = g.r
            let lume = Color(red: 0.86, green: 0.95, blue: 0.84)
            let orange = Color(red: 1, green: 0.45, blue: 0.1)
            g.drawCase(&ctx, WG.steel)
            let bez = r - 4, bw = r * 0.17, d = bez - bw
            ctx.fill(g.circ(bez), with: .color(Color(white: 0.07)))
            let mid = bez - bw / 2
            for i in 0..<60 {
                let a = Double(i) / 60 * 2 * .pi
                if i == 0 {
                    ctx.fill(g.triangle(a, outer: bez - 2, inner: d + 2, width: bw * 0.9), with: .color(lume))
                } else if i % 10 == 0 {
                    ctx.draw(Text("\(i)").font(.system(size: bw * 0.52, weight: .bold)).foregroundStyle(.white), at: g.pt(a, mid))
                } else if i % 5 == 0 {
                    ctx.fill(g.circ(bw * 0.09, g.pt(a, mid)), with: .color(.white))
                } else if i < 15 {
                    ctx.stroke(g.ray(a, mid + bw * 0.18, mid - bw * 0.18), with: .color(.white.opacity(0.8)), lineWidth: 0.7)
                }
            }
            ctx.stroke(g.circ(d), with: .color(Color(white: 0.45)), lineWidth: 1.2)
            ctx.fill(g.circ(d - 0.6), with: .color(Color(red: 0.03, green: 0.04, blue: 0.05)))
            for i in 0..<60 where i % 5 != 0 {
                ctx.stroke(g.ray(Double(i) / 60 * 2 * .pi, d - 2, d - 4.5), with: .color(.white.opacity(0.45)), lineWidth: 0.6)
            }
            for h in 0..<12 {
                let a = Double(h) / 12 * 2 * .pi
                if h == 0 {
                    let tri = g.triangle(a, outer: d - 4, inner: d - 4 - d * 0.24, width: d * 0.2)
                    ctx.stroke(tri, with: .color(Color(white: 0.55)), lineWidth: 1.6); ctx.fill(tri, with: .color(lume))
                } else if h % 3 == 0 {
                    let p = g.ray(a, d - 4, d - 4 - d * 0.2)
                    ctx.stroke(p, with: .color(Color(white: 0.55)), style: StrokeStyle(lineWidth: d * 0.1))
                    ctx.stroke(p, with: .color(lume), style: StrokeStyle(lineWidth: d * 0.07))
                } else {
                    let dot = g.circ(d * 0.07, g.pt(a, d - 5 - d * 0.07))
                    ctx.stroke(dot, with: .color(Color(white: 0.55)), lineWidth: 1.4); ctx.fill(dot, with: .color(lume))
                }
            }
            g.label(&ctx, "BRIM", size: d * 0.1, weight: .bold, tracking: 2, color: .white, at: CGPoint(x: g.c.x, y: g.c.y - d * 0.36))
            g.label(&ctx, "AUTOMATIC", size: d * 0.055, color: .white.opacity(0.6), at: CGPoint(x: g.c.x, y: g.c.y - d * 0.25))
            g.label(&ctx, "DIVER 300M", size: d * 0.065, weight: .bold, tracking: 1, color: orange, at: CGPoint(x: g.c.x, y: g.c.y + d * 0.36))

            let t = WatchTime(date, beats: 6)
            var h = shadowed(ctx)
            let hour = g.sword(t.hA, len: d * 0.52, width: d * 0.13, tail: d * 0.04)
            h.fill(hour, with: .color(Color(white: 0.92)))
            h.fill(g.sword(t.hA, len: d * 0.47, width: d * 0.07, tail: -d * 0.08), with: .color(lume))
            h.fill(g.sword(t.mA, len: d * 0.84, width: d * 0.09, tail: d * 0.05), with: .color(Color(white: 0.92)))
            h.fill(g.sword(t.mA, len: d * 0.79, width: d * 0.045, tail: -d * 0.1), with: .color(lume))
            h.stroke(g.ray(t.sA, -d * 0.22, d * 0.9), with: .color(orange), lineWidth: 1.2)
            let lolly = g.circ(d * 0.065, g.pt(t.sA, d * 0.62))
            h.fill(lolly, with: .color(lume)); h.stroke(lolly, with: .color(orange), lineWidth: 1.2)
            h.fill(g.circ(3.4), with: .color(orange))
            ctx.fill(g.circ(1.2), with: .color(.black))
        }
    }
}

// MARK: - Pilot

struct PilotWatch: View {
    let date: Date
    var body: some View {
        Canvas { ctx, size in
            let g = WG(size), d = g.r - 5
            g.drawCase(&ctx, WG.gunmetal)
            ctx.fill(g.circ(d), with: .color(Color(white: 0.07)))
            for i in 0..<60 {
                let a = Double(i) / 60 * 2 * .pi, five = i % 5 == 0
                ctx.stroke(g.ray(a, d - 2, d - (five ? 7 : 4.5)), with: .color(.white.opacity(five ? 0.9 : 0.6)), lineWidth: five ? 1.4 : 0.7)
            }
            for n in 1...11 {
                ctx.draw(Text("\(n)").font(.system(size: d * 0.2, weight: .medium)).foregroundStyle(Color(white: 0.93)),
                         at: g.pt(Double(n) / 12 * 2 * .pi, d * 0.7))
            }
            ctx.fill(g.triangle(0, outer: d - 8, inner: d - 8 - d * 0.2, width: d * 0.16), with: .color(Color(white: 0.93)))
            for side in [-1.0, 1.0] { ctx.fill(g.circ(d * 0.028, g.pt(side * 0.16, d - 9)), with: .color(Color(white: 0.93))) }
            g.label(&ctx, "BRIM", size: d * 0.075, tracking: 2.5, color: .white.opacity(0.7), at: CGPoint(x: g.c.x, y: g.c.y - d * 0.34))
            g.label(&ctx, "PILOT", size: d * 0.06, color: .white.opacity(0.45), at: CGPoint(x: g.c.x, y: g.c.y + d * 0.36))

            let t = WatchTime(date, beats: 6)
            var h = shadowed(ctx, 0.7)
            h.fill(g.sword(t.hA, len: d * 0.52, width: d * 0.1, tail: d * 0.05, shoulder: 0.78), with: .color(Color(white: 0.94)))
            h.fill(g.sword(t.mA, len: d * 0.84, width: d * 0.07, tail: d * 0.06, shoulder: 0.84), with: .color(Color(white: 0.94)))
            h.stroke(g.ray(t.sA, -d * 0.22, d * 0.9), with: .color(Color(white: 0.94)), lineWidth: 0.9)
            h.fill(g.circ(3.2), with: .color(Color(white: 0.94)))
            ctx.fill(g.circ(1.2), with: .color(.black))
        }
    }
}

// MARK: - Moonphase

struct MoonphaseWatch: View {
    let date: Date
    /// 0 = new moon, 0.5 = full moon.
    static func phase(_ date: Date) -> Double {
        let ref = Date(timeIntervalSince1970: 947_182_440) // new moon, 6 Jan 2000 18:14 UTC
        let x = date.timeIntervalSince(ref) / 86400 / 29.530588853
        return x - floor(x)
    }
    var body: some View {
        Canvas { ctx, size in
            let g = WG(size), d = g.r - 4.5
            let gold = Color(red: 0.92, green: 0.78, blue: 0.48)
            g.drawCase(&ctx, WG.gold)
            ctx.fill(g.circ(d), with: .radialGradient(Gradient(colors: [Color(red: 0.08, green: 0.27, blue: 0.21), Color(red: 0.02, green: 0.11, blue: 0.08)]),
                                                     center: CGPoint(x: g.c.x, y: g.c.y - d * 0.2), startRadius: 0, endRadius: d * 1.1))
            ctx.stroke(g.circ(d - 3), with: .color(gold.opacity(0.75)), lineWidth: 0.5)
            ctx.stroke(g.circ(d - 7), with: .color(gold.opacity(0.75)), lineWidth: 0.5)
            for i in 0..<60 { ctx.stroke(g.ray(Double(i) / 60 * 2 * .pi, d - 3, d - 7), with: .color(gold.opacity(0.6)), lineWidth: 0.5) }
            let romans = ["XII", "I", "II", "III", "IIII", "V", "", "VII", "VIII", "IX", "X", "XI"]
            for (i, s) in romans.enumerated() where !s.isEmpty {
                ctx.draw(Text(s).font(.system(size: d * 0.12, weight: .regular, design: .serif)).foregroundStyle(gold),
                         at: g.pt(Double(i) / 12 * 2 * .pi, d * 0.74))
            }
            g.label(&ctx, "BRIM", size: d * 0.095, weight: .medium, design: .serif, tracking: 2.5, color: gold, at: CGPoint(x: g.c.x, y: g.c.y - d * 0.34))

            // Moon window at 6
            let mc = CGPoint(x: g.c.x, y: g.c.y + d * 0.42), mr = d * 0.21
            ctx.fill(g.circ(mr + 1.6, mc), with: .conicGradient(WG.gold, center: mc))
            var sky = ctx
            sky.clip(to: g.circ(mr, mc))
            let night = Color(red: 0.05, green: 0.08, blue: 0.24)
            sky.fill(g.circ(mr, mc), with: .color(night))
            for (x, y) in [(-0.6, -0.3), (0.55, -0.45), (0.7, 0.2), (-0.45, 0.4), (0.1, -0.7), (-0.8, 0.05)] {
                sky.fill(g.circ(0.55, CGPoint(x: mc.x + CGFloat(x) * mr, y: mc.y + CGFloat(y) * mr)), with: .color(gold))
            }
            let mrm = mr * 0.6, p = Self.phase(date)
            sky.fill(g.circ(mrm, mc), with: .color(Color(red: 0.98, green: 0.9, blue: 0.66)))
            let shift = p < 0.5 ? -4 * mrm * CGFloat(p) : 2 * mrm * CGFloat(2 - 2 * p)
            sky.fill(g.circ(mrm * 1.02, CGPoint(x: mc.x + shift, y: mc.y)), with: .color(night))
            g.label(&ctx, "MOONPHASE", size: d * 0.05, tracking: 1.2, color: gold.opacity(0.8), at: CGPoint(x: g.c.x, y: mc.y - mr - d * 0.07))

            let t = WatchTime(date, beats: 6)
            var h = shadowed(ctx, 0.6)
            h.fill(g.leaf(t.hA, len: d * 0.52, width: d * 0.075, tail: d * 0.06), with: .color(gold))
            h.fill(g.leaf(t.mA, len: d * 0.8, width: d * 0.06, tail: d * 0.07), with: .color(gold))
            h.stroke(g.ray(t.sA, -d * 0.2, d * 0.86), with: .color(gold), lineWidth: 0.7)
            h.fill(g.circ(2.6), with: .color(gold))
        }
    }
}

// MARK: - Panda chronograph

struct PandaWatch: View {
    let date: Date
    var body: some View {
        Canvas { ctx, size in
            let g = WG(size), d = g.r - 4.5
            let red = Color(red: 0.9, green: 0.15, blue: 0.1)
            g.drawCase(&ctx, WG.steel)
            ctx.fill(g.circ(d), with: .color(Color(white: 0.95)))
            for i in 0..<240 where i % 4 != 0 || i % 20 == 0 {
                let a = Double(i) / 240 * 2 * .pi, five = i % 20 == 0
                ctx.stroke(g.ray(a, d - 2, d - (five ? 6 : 3.5)), with: .color(.black.opacity(five ? 0.9 : 0.4)), lineWidth: five ? 1.1 : 0.4)
            }
            let t = WatchTime(date, beats: 6)
            let sr = d * 0.24
            for (center, label, angle, ticks) in [(CGPoint(x: g.c.x - d * 0.42, y: g.c.y), "60", t.sA, 12),
                                                  (CGPoint(x: g.c.x + d * 0.42, y: g.c.y), "24", t.hour24 / 24 * 2 * .pi, 8)] {
                ctx.fill(g.circ(sr + 0.8, center), with: .color(Color(white: 0.6)))
                ctx.fill(g.circ(sr, center), with: .color(Color(white: 0.08)))
                for k in 0..<(ticks * 2) {
                    ctx.stroke(g.ray(Double(k) / Double(ticks * 2) * 2 * .pi, sr - 1.5, sr - (k % 2 == 0 ? 4 : 2.5), center),
                               with: .color(.white.opacity(0.8)), lineWidth: 0.5)
                }
                ctx.draw(Text(label).font(.system(size: sr * 0.3, weight: .semibold)).foregroundStyle(.white.opacity(0.7)),
                         at: CGPoint(x: center.x, y: center.y - sr * 0.45))
                ctx.stroke(g.ray(angle, -sr * 0.2, sr * 0.85, center), with: .color(.white), style: StrokeStyle(lineWidth: 1, lineCap: .round))
                ctx.fill(g.circ(1.5, center), with: .color(.white))
            }
            for h in 0..<12 where h != 3 && h != 9 {
                let a = Double(h) / 12 * 2 * .pi
                for off in (h == 0 ? [-0.035, 0.035] : [0.0]) {
                    ctx.stroke(g.ray(a + off, d - 5, d - 5 - d * 0.13), with: .color(.black), lineWidth: 2.2)
                }
            }
            g.label(&ctx, "BRIM", size: d * 0.09, weight: .bold, tracking: 2, color: .black, at: CGPoint(x: g.c.x, y: g.c.y - d * 0.38))
            g.label(&ctx, "CHRONOGRAPH", size: d * 0.05, color: .black.opacity(0.55), at: CGPoint(x: g.c.x, y: g.c.y - d * 0.27))
            g.label(&ctx, "AUTOMATIC", size: d * 0.05, color: red, at: CGPoint(x: g.c.x, y: g.c.y + d * 0.4))

            var h = shadowed(ctx, 0.35)
            for (a, len, w) in [(t.hA, d * 0.5, 4.2), (t.mA, d * 0.82, 3.2)] {
                h.stroke(g.ray(a, -d * 0.08, len), with: .color(.black), style: StrokeStyle(lineWidth: w, lineCap: .round))
                ctx.stroke(g.ray(a, len * 0.35, len - 1.5), with: .color(.white), lineWidth: w * 0.35)
            }
            // Chronograph seconds rests at 12, as on a real watch that isn't timing.
            h.stroke(g.ray(0, -d * 0.22, d * 0.92), with: .color(red), lineWidth: 0.9)
            h.stroke(g.circ(2.4, g.pt(0, -d * 0.16)), with: .color(red), lineWidth: 1)
            h.fill(g.circ(3), with: .color(.black))
            ctx.fill(g.circ(1.3), with: .color(red))
        }
    }
}
