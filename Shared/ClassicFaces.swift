import SwiftUI

// The original six faces, split into dial / motion / glass layers.

// MARK: - Calibre

/// Steel case, sunburst dial, power reserve, and an open heart at 6 showing the balance wheel (3 Hz),
/// escape wheel and gear train. The seconds hand ticks 6×/s like a 21,600 vph movement.
enum CalibreFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: { ctx, g, _ in g.glare(&ctx, g.r - 8) })
    static func heart(_ g: WG) -> (CGPoint, CGFloat) { let d = g.r - 8; return (CGPoint(x: g.c.x, y: g.c.y + d * 0.47), d * 0.27) }
    static let plate = Color(0.2, 0.17, 0.13)

    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let r = g.r, c = g.c
        g.drawCase(&ctx, WG.steel)
        ctx.stroke(g.circ(r - 4.5), with: .color(.black.opacity(0.55)), lineWidth: 1)
        ctx.fill(g.circ(r - 5), with: .color(Color(white: 0.07)))
        let d = r - 8
        ctx.fill(g.circ(d), with: .radialGradient(Gradient(colors: [Color(0.14, 0.18, 0.24), Color(0.04, 0.05, 0.08)]),
                                                  center: CGPoint(x: c.x, y: c.y - d * 0.25), startRadius: 0, endRadius: d * 1.15))
        var rays = Path()
        for i in 0..<240 { let a = Double(i) / 240 * 2 * .pi; rays.move(to: g.pt(a, d * 0.06)); rays.addLine(to: g.pt(a, d)) }
        ctx.stroke(rays, with: .color(.white.opacity(0.03)), lineWidth: 0.4)

        for i in 0..<60 where i % 5 != 0 {
            ctx.stroke(g.ray(Double(i) / 60 * 2 * .pi, d - 2, d - 5), with: .color(.white.opacity(0.35)), lineWidth: 0.7)
        }
        for i in 0..<240 where i % 4 != 0 {
            ctx.stroke(g.ray(Double(i) / 240 * 2 * .pi, d - 2, d - 3), with: .color(.white.opacity(0.15)), lineWidth: 0.25)
        }
        // Applied indices (6 open for the balance, 3 holds the date)
        for h in 0..<12 where h != 6 && h != 3 {
            let a = Double(h) / 12 * 2 * .pi
            let len: CGFloat = h % 3 == 0 ? d * 0.17 : d * 0.12
            for off in (h == 0 ? [-2.6, 2.6] : [0]) as [CGFloat] {
                let o = g.off(g.pt(a, d - 4), a, off), i = g.off(g.pt(a, d - 4 - len), a, off)
                var p = Path(); p.move(to: o); p.addLine(to: i)
                ctx.stroke(p, with: .color(Color(white: 0.25)), style: StrokeStyle(lineWidth: 3.6, lineCap: .butt))
                ctx.stroke(p, with: .color(Color(white: 0.93)), style: StrokeStyle(lineWidth: 2.2, lineCap: .butt))
                ctx.stroke(p, with: .color(Color(white: 0.6)), style: StrokeStyle(lineWidth: 0.25, lineCap: .butt))
            }
        }
        // Date window at 3
        let day = Calendar.current.component(.day, from: date)
        let dw = CGRect(x: c.x + d - 27, y: c.y - 6.5, width: 17, height: 13)
        ctx.fill(Path(roundedRect: dw.insetBy(dx: -1.2, dy: -1.2), cornerRadius: 2.5), with: .color(Color(white: 0.6)))
        ctx.fill(Path(roundedRect: dw, cornerRadius: 2), with: .color(Color(white: 0.95)))
        ctx.draw(Text("\(day)").font(.system(size: 9, weight: .bold, design: .serif)).foregroundStyle(.black), at: CGPoint(x: dw.midX, y: dw.midY))

        // Power reserve: drains through the day like an un-worn automatic
        let pr = CGPoint(x: c.x, y: c.y - d * 0.34), prR = d * 0.2
        for i in 0...6 {
            let a = (-60 + Double(i) * 20) * .pi / 180
            ctx.stroke(g.ray(a, prR, prR - (i % 3 == 0 ? 4 : 2.5), pr), with: .color(i == 0 ? Color.watchAccent : .white.opacity(0.6)), lineWidth: 0.8)
        }
        let secsToday = date.timeIntervalSince(Calendar.current.startOfDay(for: date))
        let reserve = 1 - secsToday / 86400 * 0.75
        ctx.stroke(g.ray((-60 + 120 * reserve) * .pi / 180, 0, prR - 1.5, pr), with: .color(.white.opacity(0.9)), style: StrokeStyle(lineWidth: 1, lineCap: .round))
        ctx.fill(g.circ(1.3, pr), with: .color(Color(white: 0.8)))
        ctx.draw(Text("RESERVE").font(.system(size: 4.5, weight: .semibold)).tracking(0.8).foregroundStyle(.white.opacity(0.5)),
                 at: CGPoint(x: pr.x, y: pr.y + 4))
        ctx.draw(Text("BRIM").font(.system(size: 7.5, weight: .semibold, design: .serif)).tracking(2.5).foregroundStyle(.white.opacity(0.75)),
                 at: CGPoint(x: c.x, y: c.y - d * 0.11))

        // Open heart frame and plate
        let (oc, or) = heart(g)
        ctx.fill(g.circ(or + 2.2, oc), with: .conicGradient(WG.steel, center: oc, angle: .degrees(40)))
        var h = ctx
        h.clip(to: g.circ(or, oc))
        h.fill(g.circ(or, oc), with: .color(plate))
        for x in stride(from: -or, through: or, by: or * 0.32) {
            for y in stride(from: -or, through: or, by: or * 0.32) {
                for k in 1...3 {
                    h.stroke(g.circ(or * 0.06 * CGFloat(k), CGPoint(x: oc.x + x, y: oc.y + y)), with: .color(.white.opacity(0.05)), lineWidth: 0.3)
                }
            }
        }
    }

    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 8, t = date.timeIntervalSinceReferenceDate
        let (oc, or) = heart(g)
        var heart = ctx
        heart.clip(to: g.circ(or, oc))
        let tick = floor(t * 6) / 6
        func wheel(_ o: CGPoint, _ radius: CGFloat, _ teeth: Int, _ angle: Double, _ color: Color) {
            heart.fill(g.gear(o, radius: radius, teeth: teeth, angle: angle, depth: radius * 0.14), with: .color(color))
            heart.fill(g.circ(radius * 0.72, o), with: .color(plate))
            var sp = Path()
            for k in 0..<5 { let a = angle + Double(k) * 2 * .pi / 5; sp.move(to: o); sp.addLine(to: g.pt(a, radius * 0.75, o)) }
            heart.stroke(sp, with: .color(color), lineWidth: max(radius * 0.13, 1))
            heart.fill(g.circ(radius * 0.2, o), with: .color(color))
            heart.fill(g.circ(radius * 0.08, o), with: .color(Color(0.75, 0.08, 0.2)))
        }
        wheel(g.pt(.pi * 0.78, or * 0.66, oc), or * 0.5, 16, t * 0.35, Color.gilt.opacity(0.9))
        wheel(g.pt(-.pi * 0.7, or * 0.7, oc), or * 0.42, 12, tick * 0.9, Color(white: 0.75))
        let theta = 1.2 * sin(2 * .pi * 3 * t)
        let br = or * 0.66
        var spring = Path()
        let breathe: Double = 1 + 0.05 * sin(2 * Double.pi * 3 * t)
        let springMax: Double = Double(br) * 0.55 * breathe
        for k in 0...160 {
            let f = Double(k) / 160
            let ang: Double = theta * 0.6 + f * 2 * Double.pi * 4.5
            let q = g.pt(ang, CGFloat(1.5 + f * springMax), oc)
            k == 0 ? spring.move(to: q) : spring.addLine(to: q)
        }
        heart.stroke(spring, with: .color(.white.opacity(0.55)), lineWidth: 0.35)
        heart.stroke(g.circ(br, oc), with: .color(.gilt), lineWidth: 2.4)
        heart.stroke(g.circ(br + 1, oc), with: .color(.white.opacity(0.3)), lineWidth: 0.3)
        var spokes = Path()
        for k in 0..<3 { let a = theta + Double(k) * 2 * .pi / 3; spokes.move(to: oc); spokes.addLine(to: g.pt(a, br, oc)) }
        heart.stroke(spokes, with: .color(.gilt), lineWidth: 1.1)
        for k in 0..<8 { heart.fill(g.circ(1.1, g.pt(theta + Double(k) * .pi / 4, br, oc)), with: .color(Color(white: 0.85))) }
        var cock = Path(); cock.move(to: g.pt(.pi * 0.25, or + 3, oc)); cock.addLine(to: oc)
        heart.stroke(cock, with: .color(Color(white: 0.72)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        heart.stroke(cock, with: .color(.white.opacity(0.35)), style: StrokeStyle(lineWidth: 0.4, lineCap: .round))
        g.jewel(&heart, oc, 1.4)
        g.screw(&heart, g.pt(.pi * 0.25, or * 0.72, oc), 1.5, slot: 0.6, blued: false)
        ctx.stroke(g.circ(or, oc), with: .color(.black.opacity(0.6)), lineWidth: 1)

        let tm = WatchTime(date, beats: 6)
        var hands = ctx
        hands.addFilter(.shadow(color: .black.opacity(0.65), radius: 2.5, x: 1, y: 2.5))
        func dauphine(_ a: Double, len: CGFloat, width w: CGFloat, tail: CGFloat) {
            let tip = g.pt(a, len), back = g.pt(a + .pi, tail), mid = g.pt(a, len * 0.16)
            var light = Path(); light.move(to: back); light.addLine(to: g.off(mid, a, -w / 2)); light.addLine(to: tip); light.closeSubpath()
            var dark = Path(); dark.move(to: back); dark.addLine(to: g.off(mid, a, w / 2)); dark.addLine(to: tip); dark.closeSubpath()
            hands.fill(light, with: .color(Color(white: 0.97)))
            hands.fill(dark, with: .color(Color(white: 0.62)))
        }
        dauphine(tm.hA, len: d * 0.52, width: 7.5, tail: 6)
        dauphine(tm.mA, len: d * 0.84, width: 6, tail: 7)
        hands.stroke(g.ray(tm.sA, -d * 0.24, d * 0.9), with: .color(.watchAccent), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
        hands.stroke(g.circ(2.6, g.pt(tm.sA + .pi, d * 0.17)), with: .color(.watchAccent), lineWidth: 1.2)
        hands.fill(g.circ(4.2), with: .conicGradient(WG.steel, center: g.c))
        ctx.fill(g.circ(2.2), with: .color(.watchAccent))
        ctx.fill(g.circ(0.9), with: .color(.black))
    }
}

/// Kept for the icon renderer.
struct MechanicalWatch: View {
    let date: Date
    var body: some View { WatchFaceView(face: .calibre, date: date) }
}

// MARK: - Bauhaus

enum BauhausFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: { ctx, g, _ in g.glare(&ctx, g.r - 4.5, strength: 0.18) })
    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 4.5
        g.drawCase(&ctx, WG.steel)
        ctx.fill(g.circ(d), with: .color(Color(0.95, 0.95, 0.93)))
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
    }
    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 4.5, t = WatchTime(date, beats: 1)
        var h = shadowed(ctx, 0.25)
        h.stroke(g.ray(t.hA, -d * 0.08, d * 0.5), with: .color(.black), style: StrokeStyle(lineWidth: 3, lineCap: .butt))
        h.stroke(g.ray(t.mA, -d * 0.1, d * 0.82), with: .color(.black), style: StrokeStyle(lineWidth: 2, lineCap: .butt))
        let red = Color(0.88, 0.16, 0.1)
        h.stroke(g.ray(t.sA, -d * 0.22, d * 0.88), with: .color(red), lineWidth: 0.8)
        h.fill(g.circ(2.6), with: .color(.black))
        ctx.fill(g.circ(1.4), with: .color(red))
    }
}

// MARK: - Diver

enum DiverFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: { ctx, g, _ in g.glare(&ctx, g.r - 4 - g.r * 0.17) })
    static let lume = Color(0.86, 0.95, 0.84)
    static let orange = Color(1, 0.45, 0.1)
    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let r = g.r
        g.drawCase(&ctx, WG.steel)
        let bez = r - 4, bw = r * 0.17, d = bez - bw
        ctx.fill(g.circ(bez), with: .color(Color(white: 0.07)))
        var knurl = Path()
        for i in 0..<120 { knurl.addPath(g.ray(Double(i) / 120 * 2 * .pi, r - 1.2, r - 3.2)) }
        ctx.stroke(knurl, with: .color(.black.opacity(0.35)), lineWidth: 0.35)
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
        ctx.fill(g.circ(d - 0.6), with: .radialGradient(Gradient(colors: [Color(0.05, 0.07, 0.09), Color(0.02, 0.03, 0.04)]),
                                                        center: g.c, startRadius: 0, endRadius: d))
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
    }
    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 4 - g.r * 0.17, t = WatchTime(date, beats: 6)
        var h = shadowed(ctx)
        h.fill(g.sword(t.hA, len: d * 0.52, width: d * 0.13, tail: d * 0.04), with: .color(Color(white: 0.92)))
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

// MARK: - Pilot

enum PilotFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: { ctx, g, _ in g.glare(&ctx, g.r - 5, strength: 0.07) })
    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 5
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
    }
    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 5, t = WatchTime(date, beats: 6)
        var h = shadowed(ctx, 0.7)
        h.fill(g.sword(t.hA, len: d * 0.52, width: d * 0.1, tail: d * 0.05, shoulder: 0.78), with: .color(Color(white: 0.94)))
        h.fill(g.sword(t.mA, len: d * 0.84, width: d * 0.07, tail: d * 0.06, shoulder: 0.84), with: .color(Color(white: 0.94)))
        h.stroke(g.ray(t.sA, -d * 0.22, d * 0.9), with: .color(Color(white: 0.94)), lineWidth: 0.9)
        h.fill(g.circ(3.2), with: .color(Color(white: 0.94)))
        ctx.fill(g.circ(1.2), with: .color(.black))
    }
}

// MARK: - Moonphase

enum MoonphaseFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: { ctx, g, _ in g.glare(&ctx, g.r - 4.5) })
    static let gold = Color(0.92, 0.78, 0.48)
    /// 0 = new moon, 0.5 = full moon.
    static func phase(_ date: Date) -> Double {
        let ref = Date(timeIntervalSince1970: 947_182_440) // new moon, 6 Jan 2000 18:14 UTC
        let x = date.timeIntervalSince(ref) / 86400 / 29.530588853
        return x - floor(x)
    }
    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 4.5
        g.drawCase(&ctx, WG.gold)
        ctx.fill(g.circ(d), with: .radialGradient(Gradient(colors: [Color(0.08, 0.27, 0.21), Color(0.02, 0.11, 0.08)]),
                                                  center: CGPoint(x: g.c.x, y: g.c.y - d * 0.2), startRadius: 0, endRadius: d * 1.1))
        var rays = Path()
        for i in 0..<200 { rays.addPath(g.ray(Double(i) / 200 * 2 * .pi, d * 0.05, d - 8)) }
        ctx.stroke(rays, with: .color(.white.opacity(0.025)), lineWidth: 0.35)
        ctx.stroke(g.circ(d - 3), with: .color(gold.opacity(0.75)), lineWidth: 0.5)
        ctx.stroke(g.circ(d - 7), with: .color(gold.opacity(0.75)), lineWidth: 0.5)
        for i in 0..<60 { ctx.stroke(g.ray(Double(i) / 60 * 2 * .pi, d - 3, d - 7), with: .color(gold.opacity(0.6)), lineWidth: 0.5) }
        let romans = ["XII", "I", "II", "III", "IIII", "V", "", "VII", "VIII", "IX", "X", "XI"]
        for (i, s) in romans.enumerated() where !s.isEmpty {
            ctx.draw(Text(s).font(.system(size: d * 0.12, weight: .regular, design: .serif)).foregroundStyle(gold),
                     at: g.pt(Double(i) / 12 * 2 * .pi, d * 0.74))
        }
        g.label(&ctx, "BRIM", size: d * 0.095, weight: .medium, design: .serif, tracking: 2.5, color: gold, at: CGPoint(x: g.c.x, y: g.c.y - d * 0.34))

        let mc = CGPoint(x: g.c.x, y: g.c.y + d * 0.42), mr = d * 0.21
        ctx.fill(g.circ(mr + 1.6, mc), with: .conicGradient(WG.gold, center: mc))
        var sky = ctx
        sky.clip(to: g.circ(mr, mc))
        let night = Color(0.05, 0.08, 0.24)
        sky.fill(g.circ(mr, mc), with: .color(night))
        for (x, y) in [(-0.6, -0.3), (0.55, -0.45), (0.7, 0.2), (-0.45, 0.4), (0.1, -0.7), (-0.8, 0.05)] {
            sky.fill(g.star(CGPoint(x: mc.x + CGFloat(x) * mr, y: mc.y + CGFloat(y) * mr), 0.9), with: .color(gold))
        }
        let mrm = mr * 0.6, p = phase(date)
        let moon = g.circ(mrm, mc)
        sky.fill(moon, with: .radialGradient(Gradient(colors: [Color(1, 0.94, 0.74), Color(0.9, 0.78, 0.5)]),
                                             center: CGPoint(x: mc.x - mrm * 0.3, y: mc.y - mrm * 0.3), startRadius: 0, endRadius: mrm * 1.3))
        for (x, y, s) in [(-0.3, -0.2, 0.18), (0.25, 0.15, 0.13), (0.05, 0.4, 0.1), (-0.2, 0.3, 0.08)] as [(CGFloat, CGFloat, CGFloat)] {
            sky.fill(g.circ(mrm * s, CGPoint(x: mc.x + x * mrm, y: mc.y + y * mrm)), with: .color(Color(0.8, 0.68, 0.42).opacity(0.5)))
        }
        let shift = p < 0.5 ? -4 * mrm * CGFloat(p) : 2 * mrm * CGFloat(2 - 2 * p)
        sky.fill(g.circ(mrm * 1.02, CGPoint(x: mc.x + shift, y: mc.y)), with: .color(night))
        g.label(&ctx, "MOONPHASE", size: d * 0.05, tracking: 1.2, color: gold.opacity(0.8), at: CGPoint(x: g.c.x, y: mc.y - mr - d * 0.07))
    }
    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 4.5, t = WatchTime(date, beats: 6)
        var h = shadowed(ctx, 0.6)
        h.fill(g.leaf(t.hA, len: d * 0.52, width: d * 0.075, tail: d * 0.06), with: .color(gold))
        h.fill(g.leaf(t.mA, len: d * 0.8, width: d * 0.06, tail: d * 0.07), with: .color(gold))
        ctx.stroke(g.ray(t.hA, d * 0.02, d * 0.48), with: .color(Color(0.6, 0.45, 0.2)), lineWidth: 0.25)
        ctx.stroke(g.ray(t.mA, d * 0.02, d * 0.76), with: .color(Color(0.6, 0.45, 0.2)), lineWidth: 0.25)
        h.stroke(g.ray(t.sA, -d * 0.2, d * 0.86), with: .color(gold), lineWidth: 0.7)
        h.fill(g.circ(2.6), with: .color(gold))
    }
}

// MARK: - Panda chronograph

enum PandaFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: { ctx, g, _ in g.glare(&ctx, g.r - 4.5, strength: 0.14) })
    static let red = Color(0.9, 0.15, 0.1)
    static func subs(_ g: WG) -> [CGPoint] { let d = g.r - 4.5; return [CGPoint(x: g.c.x - d * 0.42, y: g.c.y), CGPoint(x: g.c.x + d * 0.42, y: g.c.y)] }
    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 4.5
        g.drawCase(&ctx, WG.steel)
        ctx.fill(g.circ(d), with: .color(Color(white: 0.95)))
        for i in 0..<240 where i % 4 != 0 || i % 20 == 0 {
            let a = Double(i) / 240 * 2 * .pi, five = i % 20 == 0
            ctx.stroke(g.ray(a, d - 2, d - (five ? 6 : 3.5)), with: .color(.black.opacity(five ? 0.9 : 0.4)), lineWidth: five ? 1.1 : 0.4)
        }
        let sr = d * 0.24
        for (i, center) in subs(g).enumerated() {
            let label = ["60", "24"][i], ticks = [12, 8][i]
            ctx.fill(g.circ(sr + 0.8, center), with: .color(Color(white: 0.6)))
            ctx.fill(g.circ(sr, center), with: .color(Color(white: 0.08)))
            for k in 1...6 { ctx.stroke(g.circ(sr * CGFloat(k) / 7, center), with: .color(.white.opacity(0.035)), lineWidth: 0.5) }
            for k in 0..<(ticks * 2) {
                ctx.stroke(g.ray(Double(k) / Double(ticks * 2) * 2 * .pi, sr - 1.5, sr - (k % 2 == 0 ? 4 : 2.5), center),
                           with: .color(.white.opacity(0.8)), lineWidth: 0.5)
            }
            ctx.draw(Text(label).font(.system(size: sr * 0.3, weight: .semibold)).foregroundStyle(.white.opacity(0.7)),
                     at: CGPoint(x: center.x, y: center.y - sr * 0.45))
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
    }
    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 4.5, t = WatchTime(date, beats: 6), sr = d * 0.24
        for (center, angle) in zip(subs(g), [t.sA, t.hour24 / 24 * 2 * .pi]) {
            ctx.stroke(g.ray(angle, -sr * 0.2, sr * 0.85, center), with: .color(.white), style: StrokeStyle(lineWidth: 1, lineCap: .round))
            ctx.fill(g.circ(1.5, center), with: .color(.white))
        }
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
