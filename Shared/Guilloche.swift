import SwiftUI

/// Guilloché: platinum case with a fluted coin edge, a silver dial engine-turned in clous de Paris, a satin
/// chapter ring with italic numerals, a rosette-turned small seconds at 6 and blued "pomme" hands.
enum GuillocheFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: { ctx, g, _ in g.glare(&ctx, g.r - 6, strength: 0.16) })

    static let ink = Color(0.1, 0.14, 0.32)
    static func d(_ g: WG) -> CGFloat { g.r - 6 }
    static func sub(_ g: WG) -> (CGPoint, CGFloat) { let d = d(g); return (CGPoint(x: g.c.x, y: g.c.y + d * 0.43), d * 0.22) }
    static let blued = Gradient(colors: [Color(0.3, 0.42, 0.92), Color(0.1, 0.16, 0.55), Color(0.03, 0.05, 0.22)])

    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let c = g.c, r = g.r, d = d(g)
        // Case with coin edge
        g.drawCase(&ctx, WG.platinum)
        var flutes = Path(), flutesHi = Path()
        for i in 0..<220 {
            let a = Double(i) / 220 * 2 * .pi
            flutes.addPath(g.ray(a, r - 1.2, r - 3.6))
            flutesHi.addPath(g.ray(a + 0.008, r - 1.2, r - 3.6))
        }
        ctx.stroke(flutes, with: .color(.black.opacity(0.32)), lineWidth: 0.35)
        ctx.stroke(flutesHi, with: .color(.white.opacity(0.5)), lineWidth: 0.15)
        ctx.fill(g.circ(r - 4.2), with: .conicGradient(WG.platinum, center: c, angle: .degrees(150)))
        ctx.stroke(g.circ(d + 0.4), with: .color(.black.opacity(0.35)), lineWidth: 0.5)

        // Silver dial
        ctx.fill(g.circ(d), with: .radialGradient(Gradient(colors: [Color(0.93, 0.93, 0.94), Color(0.82, 0.82, 0.84)]),
                                                  center: CGPoint(x: c.x - d * 0.2, y: c.y - d * 0.3), startRadius: 0, endRadius: d * 1.3))
        // Satin chapter ring: fine concentric turning
        var turn = Path()
        var rr = d - 12.6
        while rr < d { turn.addPath(g.circ(rr)); rr += 0.32 }
        ctx.stroke(turn, with: .color(.white.opacity(0.35)), lineWidth: 0.09)

        // Clous de Paris inside
        let inner = d - 13.2
        var z = ctx
        z.clip(to: g.circ(inner))
        z.translateBy(x: c.x, y: c.y); z.rotate(by: .degrees(45)); z.translateBy(x: -c.x, y: -c.y)
        let cell: CGFloat = 2.15
        var top = Path(), right = Path(), bottom = Path(), left = Path(), ridge = Path()
        var y = c.y - inner
        while y < c.y + inner {
            var x = c.x - inner
            while x < c.x + inner {
                let tl = CGPoint(x: x, y: y), tr = CGPoint(x: x + cell, y: y)
                let bl = CGPoint(x: x, y: y + cell), br = CGPoint(x: x + cell, y: y + cell)
                let m = CGPoint(x: x + cell / 2, y: y + cell / 2)
                top.move(to: tl); top.addLine(to: tr); top.addLine(to: m); top.closeSubpath()
                right.move(to: tr); right.addLine(to: br); right.addLine(to: m); right.closeSubpath()
                bottom.move(to: br); bottom.addLine(to: bl); bottom.addLine(to: m); bottom.closeSubpath()
                left.move(to: bl); left.addLine(to: tl); left.addLine(to: m); left.closeSubpath()
                ridge.move(to: tl); ridge.addLine(to: br); ridge.move(to: tr); ridge.addLine(to: bl)
                x += cell
            }
            y += cell
        }
        z.fill(top, with: .color(Color(0.97, 0.97, 0.98)))
        z.fill(left, with: .color(Color(0.88, 0.88, 0.9)))
        z.fill(right, with: .color(Color(0.76, 0.76, 0.79)))
        z.fill(bottom, with: .color(Color(0.66, 0.66, 0.7)))
        z.stroke(ridge, with: .color(.white.opacity(0.25)), lineWidth: 0.06)
        // Light falling across the dial
        var sheen = ctx
        sheen.clip(to: g.circ(inner))
        sheen.fill(g.circ(inner), with: .linearGradient(Gradient(colors: [.white.opacity(0.28), .clear, .black.opacity(0.12)]),
                                                        startPoint: CGPoint(x: c.x - inner, y: c.y - inner), endPoint: CGPoint(x: c.x + inner, y: c.y + inner)))
        ctx.stroke(g.circ(inner), with: .color(.black.opacity(0.35)), lineWidth: 0.25)
        ctx.stroke(g.circ(inner + 0.4), with: .color(.white.opacity(0.7)), lineWidth: 0.2)

        // Chemin de fer and numerals
        ctx.stroke(g.circ(d - 1.8), with: .color(ink.opacity(0.85)), lineWidth: 0.25)
        ctx.stroke(g.circ(d - 4.4), with: .color(ink.opacity(0.85)), lineWidth: 0.25)
        var mins = Path()
        for i in 0..<60 { mins.addPath(g.ray(Double(i) / 60 * 2 * .pi, d - 1.8, d - 4.4)) }
        ctx.stroke(mins, with: .color(ink.opacity(0.8)), lineWidth: 0.2)
        for i in 0..<12 { ctx.fill(g.circ(0.55, g.pt(Double(i) / 12 * 2 * .pi, d - 3.1)), with: .color(ink)) }
        for n in 1...12 {
            let a = Double(n) / 12 * 2 * .pi
            var t = ctx
            t.draw(Text("\(n)").font(.system(size: 6.6, weight: .light, design: .serif).italic()).foregroundStyle(ink), at: g.pt(a, d - 8.6))
        }

        // Signature cartouche
        let sig = CGPoint(x: c.x, y: c.y - d * 0.36)
        let plaque = Path(ellipseIn: CGRect(x: sig.x - 9.5, y: sig.y - 3.6, width: 19, height: 7.2))
        var ps = shadowed(ctx, 0.25, radius: 0.5, x: 0.2, y: 0.4)
        ps.fill(plaque, with: .linearGradient(Gradient(colors: [Color(0.98, 0.98, 0.99), Color(0.84, 0.84, 0.87)]),
                                              startPoint: CGPoint(x: sig.x, y: sig.y - 3.6), endPoint: CGPoint(x: sig.x, y: sig.y + 3.6)))
        ctx.stroke(plaque, with: .color(ink.opacity(0.4)), lineWidth: 0.2)
        g.label(&ctx, "Brim", size: 5.2, weight: .regular, design: .serif, tracking: 0.6, italic: true, color: ink, at: sig)
        g.label(&ctx, "GUILLOCHÉ MAIN", size: 2.2, weight: .medium, design: .serif, tracking: 0.9, color: ink.opacity(0.7),
                at: CGPoint(x: c.x, y: sig.y + 6.2))
        g.label(&ctx, "Nº 0718", size: 1.8, weight: .regular, design: .serif, tracking: 0.4, color: ink.opacity(0.55),
                at: CGPoint(x: c.x + d * 0.42, y: c.y + d * 0.06))

        // Small seconds: sunk, rosette-turned
        let (sc, sr) = sub(g)
        var sunk = ctx
        sunk.addFilter(.shadow(color: .black.opacity(0.35), radius: 0.8, x: 0, y: -0.5))
        sunk.fill(g.circ(sr + 0.5, sc), with: .color(Color(0.8, 0.8, 0.83)))
        ctx.fill(g.circ(sr, sc), with: .radialGradient(Gradient(colors: [Color(0.93, 0.93, 0.95), Color(0.8, 0.8, 0.83)]),
                                                       center: CGPoint(x: sc.x - sr * 0.3, y: sc.y - sr * 0.4), startRadius: 0, endRadius: sr * 1.4))
        var ros = Path()
        for i in 0..<48 { ros.addPath(g.circ(sr * 0.42, g.pt(Double(i) / 48 * 2 * .pi, sr * 0.34, sc))) }
        var rc = ctx
        rc.clip(to: g.circ(sr * 0.8, sc))
        rc.stroke(ros, with: .color(Color(0.45, 0.46, 0.52, 0.55)), lineWidth: 0.1)
        ctx.stroke(g.circ(sr * 0.8, sc), with: .color(ink.opacity(0.6)), lineWidth: 0.18)
        var sticks = Path()
        for i in 0..<60 { sticks.addPath(g.ray(Double(i) / 60 * 2 * .pi, sr * 0.82, sr * (i % 5 == 0 ? 0.98 : 0.9), sc)) }
        ctx.stroke(sticks, with: .color(ink.opacity(0.85)), lineWidth: 0.15)
        for (i, s) in ["60", "20", "40"].enumerated() {
            ctx.draw(Text(s).font(.system(size: 2.4, weight: .regular, design: .serif).italic()).foregroundStyle(ink),
                     at: g.pt(Double(i) / 3 * 2 * .pi, sr * 0.62, sc))
        }
    }

    /// Breguet-style hand: slim tapered shaft with an open moon near the tip.
    static func pomme(_ g: WG, _ a: Double, len: CGFloat, ringAt: CGFloat, ringR: CGFloat, w: CGFloat, tail: CGFloat, o: CGPoint? = nil) -> Path {
        let o = o ?? g.c
        var p = Path()
        let base = g.pt(a, -tail, o), rIn = g.pt(a, ringAt - ringR, o), rOut = g.pt(a, ringAt + ringR, o), tip = g.pt(a, len, o)
        p.move(to: g.off(base, a, -w / 2)); p.addLine(to: g.off(rIn, a, -w * 0.3)); p.addLine(to: g.off(rIn, a, w * 0.3)); p.addLine(to: g.off(base, a, w / 2)); p.closeSubpath()
        p.move(to: g.off(rOut, a, -w * 0.3)); p.addLine(to: tip); p.addLine(to: g.off(rOut, a, w * 0.3)); p.closeSubpath()
        let rc = g.pt(a, ringAt, o)
        p.addPath(g.circ(ringR, rc))
        p.addPath(g.circ(ringR * 0.58, rc))
        return p
    }

    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = d(g), t = WatchTime(date, beats: 6)
        let (sc, sr) = sub(g)
        var s = shadowed(ctx, 0.35, radius: 0.5, x: 0.3, y: 0.7)
        let sa = t.sA
        s.stroke(g.ray(sa, -sr * 0.25, sr * 0.92, sc), with: .linearGradient(blued, startPoint: sc, endPoint: g.pt(sa, sr, sc)), lineWidth: 0.35)
        s.stroke(g.circ(0.9, g.pt(sa, -sr * 0.22, sc)), with: .color(Color(0.1, 0.2, 0.6)), lineWidth: 0.35)
        s.fill(g.circ(0.9, sc), with: .color(Color(0.12, 0.22, 0.65)))

        var h = shadowed(ctx, 0.4, radius: 1, x: 0.6, y: 1.4)
        let hour = pomme(g, t.hA, len: d * 0.56, ringAt: d * 0.42, ringR: d * 0.062, w: 1.6, tail: d * 0.12)
        let minute = pomme(g, t.mA, len: d * 0.86, ringAt: d * 0.7, ringR: d * 0.042, w: 1.25, tail: d * 0.14)
        for p in [hour, minute] {
            h.fill(p, with: .linearGradient(blued, startPoint: CGPoint(x: g.c.x - d * 0.5, y: g.c.y - d * 0.5), endPoint: CGPoint(x: g.c.x + d * 0.5, y: g.c.y + d * 0.5)),
                   style: FillStyle(eoFill: true))
        }
        h.fill(g.circ(2.4), with: .linearGradient(blued, startPoint: CGPoint(x: g.c.x - 2, y: g.c.y - 2), endPoint: CGPoint(x: g.c.x + 2, y: g.c.y + 2)))
        ctx.fill(g.circ(0.9), with: .color(Color(0.8, 0.82, 0.88)))
    }
}
