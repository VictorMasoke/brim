import SwiftUI

// Three high-end faces: Émail (grand feu enamel), Météorite and Perpetual (calendar with moon).
// Hands and applied indices are faceted: each half is lit by where it points, so the light
// moves across the hands as they turn, like polished metal under a lamp.

typealias RGB = (Double, Double, Double)

func mix(_ a: RGB, _ b: RGB, _ t: Double) -> Color {
    let t = min(max(t, 0), 1)
    return Color(a.0 + (b.0 - a.0) * t, a.1 + (b.1 - a.1) * t, a.2 + (b.2 - a.2) * t)
}

extension WG {
    /// How strongly a surface facing `normal` (clock angle) catches light from the upper left.
    static func light(_ normal: Double) -> Double { 0.5 + 0.5 * cos(normal - (-Double.pi / 4)) }

    /// A dauphine hand: a long kite, widest near the root, split along its spine into two facets.
    func dauphine(_ ctx: inout GraphicsContext, _ a: Double, len: CGFloat, width w: CGFloat, tail: CGFloat,
                  dark: RGB, bright: RGB, waist: CGFloat = 0.2) {
        let back = pt(a, -tail), wide = pt(a, len * waist), tip = pt(a, len)
        var left = Path(), right = Path()
        left.move(to: back); left.addLine(to: off(wide, a, -w / 2)); left.addLine(to: tip); left.closeSubpath()
        right.move(to: back); right.addLine(to: off(wide, a, w / 2)); right.addLine(to: tip); right.closeSubpath()
        ctx.fill(left, with: mixShade(a - .pi / 2, dark, bright, left))
        ctx.fill(right, with: mixShade(a + .pi / 2, dark, bright, right))
    }

    /// A faceted baton (hand or applied index) from `from` to `to` along angle `a`.
    func baton(_ ctx: inout GraphicsContext, _ a: Double, from: CGFloat, to: CGFloat, width w: CGFloat,
               dark: RGB, bright: RGB, point: Bool = false) {
        let p0 = pt(a, from), p1 = pt(a, to), sh = pt(a, to - (point ? w * 1.1 : 0))
        var left = Path(), right = Path()
        left.move(to: p0); left.addLine(to: off(p0, a, -w / 2)); left.addLine(to: off(sh, a, -w / 2)); left.addLine(to: p1); left.closeSubpath()
        right.move(to: p0); right.addLine(to: off(p0, a, w / 2)); right.addLine(to: off(sh, a, w / 2)); right.addLine(to: p1); right.closeSubpath()
        ctx.fill(left, with: mixShade(a - .pi / 2, dark, bright, left))
        ctx.fill(right, with: mixShade(a + .pi / 2, dark, bright, right))
    }

    private func mixShade(_ normal: Double, _ dark: RGB, _ bright: RGB, _: Path) -> GraphicsContext.Shading {
        .color(mix(dark, bright, 0.15 + 0.85 * WG.light(normal)))
    }

    /// A recessed sub-dial with concentric "azurage" rings.
    func subdial(_ ctx: inout GraphicsContext, _ o: CGPoint, _ rad: CGFloat, base: RGB, ring: Color) {
        ctx.fill(circ(rad + 0.6, o), with: .color(.black.opacity(0.18)))
        ctx.fill(circ(rad, o), with: .radialGradient(Gradient(colors: [mix(base, (1, 1, 1), 0.08), mix(base, (0, 0, 0), 0.08)]),
                                                     center: CGPoint(x: o.x - rad * 0.3, y: o.y - rad * 0.4), startRadius: 0, endRadius: rad * 1.4))
        var az = Path()
        var k = rad * 0.94
        while k > rad * 0.12 { az.addPath(circ(k, o)); k -= 0.55 }
        ctx.stroke(az, with: .color(.black.opacity(0.06)), lineWidth: 0.22)
        ctx.stroke(circ(rad, o), with: .color(ring), lineWidth: 0.45)
        // Upper edge in shadow, lower lip catching light: it reads as cut into the dial.
        var lip = ctx
        lip.clip(to: circ(rad, o))
        lip.stroke(circ(rad + 0.4, CGPoint(x: o.x + 0.2, y: o.y + 0.6)), with: .color(.black.opacity(0.22)), lineWidth: 1.2)
    }
}

// MARK: - Émail

enum EmailFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: glass)
    static let ink = Color(0.08, 0.08, 0.1)
    static let blueDark: RGB = (0.03, 0.07, 0.32)
    static let blueBright: RGB = (0.32, 0.52, 0.98)

    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 5.5
        g.drawCase(&ctx, WG.platinum)
        // Polished bevel between case and dial.
        ctx.fill(g.circ(d + 1.6), with: .conicGradient(WG.platinum, center: g.c, angle: .degrees(70)))
        // Fired enamel: warm white, a touch deeper towards the edge.
        ctx.fill(g.circ(d), with: .radialGradient(Gradient(colors: [Color(0.995, 0.99, 0.975), Color(0.97, 0.955, 0.925), Color(0.91, 0.89, 0.85)]),
                                                  center: CGPoint(x: g.c.x - d * 0.15, y: g.c.y - d * 0.2), startRadius: 0, endRadius: d * 1.15))
        // Railway minute track.
        ctx.stroke(g.circ(d - 3.2), with: .color(ink.opacity(0.85)), lineWidth: 0.35)
        ctx.stroke(g.circ(d - 6.4), with: .color(ink.opacity(0.85)), lineWidth: 0.35)
        var track = Path()
        for i in 0..<60 { track.addPath(g.ray(Double(i) / 60 * 2 * .pi, d - 3.2, d - 6.4)) }
        ctx.stroke(track, with: .color(ink.opacity(0.8)), lineWidth: 0.3)
        for i in stride(from: 0, to: 60, by: 5) {
            ctx.fill(g.circ(0.55, g.pt(Double(i) / 60 * 2 * .pi, d - 4.8)), with: .color(ink))
        }
        // Serif numerals, upright, the way enamel painters set them.
        for n in 1...12 where n != 6 {
            let a = Double(n) / 12 * 2 * .pi
            ctx.draw(Text("\(n)").font(.system(size: d * 0.15, weight: .light, design: .serif)).foregroundStyle(ink),
                     at: g.pt(a, d * 0.72))
        }
        // Small seconds at six.
        let so = CGPoint(x: g.c.x, y: g.c.y + d * 0.45), sr = d * 0.2
        ctx.stroke(g.circ(sr, so), with: .color(ink.opacity(0.85)), lineWidth: 0.3)
        ctx.stroke(g.circ(sr - 2.4, so), with: .color(ink.opacity(0.85)), lineWidth: 0.3)
        var st = Path()
        for i in 0..<60 { st.addPath(g.ray(Double(i) / 60 * 2 * .pi, sr, sr - (i % 5 == 0 ? 2.4 : 1.2), so)) }
        ctx.stroke(st, with: .color(ink.opacity(0.75)), lineWidth: 0.22)
        for (n, i) in [(60, 0), (20, 20), (40, 40)] {
            ctx.draw(Text("\(n)").font(.system(size: d * 0.055, weight: .light, design: .serif)).foregroundStyle(ink.opacity(0.85)),
                     at: g.pt(Double(i) / 60 * 2 * .pi, sr - 4.6, so))
        }
        g.label(&ctx, "BRIM", size: d * 0.085, weight: .regular, design: .serif, tracking: 3.2, color: ink, at: CGPoint(x: g.c.x, y: g.c.y - d * 0.38))
        g.label(&ctx, "Émail Grand Feu", size: d * 0.06, weight: .regular, design: .serif, tracking: 0.4, italic: true,
                color: ink.opacity(0.62), at: CGPoint(x: g.c.x, y: g.c.y - d * 0.27))
    }

    /// A slim hand with an open moon ring near the tip, in blued steel.
    static func moonHand(_ ctx: inout GraphicsContext, _ g: WG, _ a: Double, len: CGFloat, ringAt: CGFloat, ringR: CGFloat, w: CGFloat) {
        g.baton(&ctx, a, from: -len * 0.12, to: ringAt - ringR * 0.9, width: w, dark: blueDark, bright: blueBright)
        g.baton(&ctx, a, from: ringAt + ringR * 0.9, to: len, width: w * 0.85, dark: blueDark, bright: blueBright, point: true)
        let o = g.pt(a, ringAt)
        ctx.stroke(g.circ(ringR, o), with: .color(mix(blueDark, blueBright, 0.45)), lineWidth: w * 0.55)
        ctx.stroke(g.circ(ringR + w * 0.18, CGPoint(x: o.x - 0.15, y: o.y - 0.15)), with: .color(Color(0.6, 0.75, 1).opacity(0.35)), lineWidth: 0.2)
    }

    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 5.5, t = WatchTime(date, beats: 6)
        // Small seconds.
        let so = CGPoint(x: g.c.x, y: g.c.y + d * 0.45), sr = d * 0.2
        var s = shadowed(ctx, 0.3, radius: 0.8, x: 0.3, y: 0.8)
        let sa = t.sA
        let tip = g.pt(sa, sr - 1.2, so), back = g.pt(sa, -sr * 0.3, so)
        s.stroke(Path { $0.move(to: back); $0.addLine(to: tip) }, with: .color(mix(blueDark, blueBright, 0.4)), lineWidth: 0.45)
        s.fill(g.circ(0.9, so), with: .color(mix(blueDark, blueBright, 0.35)))
        // Hour and minute in blued steel.
        var h = shadowed(ctx, 0.35, radius: 1.4, x: 0.6, y: 1.6)
        moonHand(&h, g, t.hA, len: d * 0.56, ringAt: d * 0.4, ringR: d * 0.055, w: 1.5)
        var m = shadowed(ctx, 0.35, radius: 1.8, x: 0.8, y: 2.1)
        moonHand(&m, g, t.mA, len: d * 0.86, ringAt: d * 0.68, ringR: d * 0.045, w: 1.15)
        ctx.fill(g.circ(2.2), with: .radialGradient(Gradient(colors: [Color(0.45, 0.6, 1), Color(0.03, 0.06, 0.3)]),
                                                    center: CGPoint(x: g.c.x - 0.7, y: g.c.y - 0.7), startRadius: 0, endRadius: 3))
        ctx.fill(g.circ(0.6), with: .color(Color(0.85, 0.85, 0.85)))
    }

    static func glass(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 5.5
        // Enamel is glossy: one long soft reflection and a crisp window glint.
        g.glare(&ctx, d, strength: 0.22)
        var glint = ctx
        glint.clip(to: g.circ(d))
        glint.fill(Path(ellipseIn: CGRect(x: g.c.x - d * 0.62, y: g.c.y - d * 0.86, width: d * 0.36, height: d * 0.12)).applying(
            CGAffineTransform(translationX: -(g.c.x - d * 0.44), y: -(g.c.y - d * 0.8)).concatenating(CGAffineTransform(rotationAngle: -0.55))
                .concatenating(CGAffineTransform(translationX: g.c.x - d * 0.44, y: g.c.y - d * 0.8))),
                   with: .color(.white.opacity(0.35)))
    }
}

// MARK: - Météorite

enum MeteoriteFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: { ctx, g, _ in g.glare(&ctx, g.r - 6, strength: 0.12) })
    static let steelDark: RGB = (0.36, 0.38, 0.41)
    static let steelBright: RGB = (0.99, 0.99, 1)

    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 6
        g.drawCase(&ctx, WG.platinum)
        ctx.fill(g.circ(d + 2), with: .conicGradient(WG.steel, center: g.c, angle: .degrees(40)))
        var dial = ctx
        dial.clip(to: g.circ(d))
        dial.fill(g.circ(d), with: .radialGradient(Gradient(colors: [Color(0.58, 0.59, 0.6), Color(0.4, 0.41, 0.43), Color(0.24, 0.25, 0.27)]),
                                                   center: CGPoint(x: g.c.x - d * 0.25, y: g.c.y - d * 0.3), startRadius: 0, endRadius: d * 1.3))
        // Widmanstätten pattern: three families of crystal bands crossing at 60°, broken and uneven.
        var rnd = Seeded(1847)
        var lights = [Path](repeating: Path(), count: 4), darks = [Path](repeating: Path(), count: 4)
        let widthsL: [CGFloat] = [3.2, 1.4, 4.6, 2.2], widthsD: [CGFloat] = [2.2, 4.6, 1.4, 3.2]
        for family in 0..<3 {
            let th = Double(family) * .pi / 3 + 0.26
            let dir = CGPoint(x: cos(th), y: sin(th)), nrm = CGPoint(x: -sin(th), y: cos(th))
            var off = -d * 1.1
            while off < d * 1.1 {
                off += 2.4 + CGFloat(rnd.next()) * 4.8
                var along = -d * 1.1
                let bucket = Int(rnd.next() * 4), lightBand = rnd.next() > 0.45
                while along < d * 1.1 {
                    let seg = 8 + CGFloat(rnd.next()) * 26, gap = CGFloat(rnd.next()) * 2.5
                    let a = CGPoint(x: g.c.x + nrm.x * off + dir.x * along, y: g.c.y + nrm.y * off + dir.y * along)
                    let b = CGPoint(x: a.x + dir.x * seg, y: a.y + dir.y * seg)
                    var p = Path(); p.move(to: a); p.addLine(to: b)
                    if lightBand { lights[bucket].addPath(p) } else { darks[bucket].addPath(p) }
                    along += seg + gap
                }
            }
        }
        for i in 0..<4 {
            dial.stroke(lights[i], with: .color(.white.opacity(0.035 + Double(i) * 0.015)), style: StrokeStyle(lineWidth: widthsL[i], lineCap: .butt))
            dial.stroke(darks[i], with: .color(.black.opacity(0.05 + Double(i) * 0.02)), style: StrokeStyle(lineWidth: widthsD[i], lineCap: .butt))
            // Bright kamacite edges along some bands.
            dial.stroke(lights[i], with: .color(.white.opacity(0.07)), style: StrokeStyle(lineWidth: 0.22, lineCap: .butt))
        }
        // Soft edge falloff so the pattern sits under the glass.
        dial.fill(g.circ(d), with: .radialGradient(Gradient(colors: [.clear, .black.opacity(0.35)]), center: g.c, startRadius: d * 0.6, endRadius: d))
        // Minute ring on a polished flange.
        ctx.stroke(g.circ(d - 0.4), with: .color(.white.opacity(0.35)), lineWidth: 0.5)
        var mins = Path()
        for i in 0..<60 where i % 5 != 0 { mins.addPath(g.ray(Double(i) / 60 * 2 * .pi, d - 1.5, d - 3.6)) }
        ctx.stroke(mins, with: .color(.white.opacity(0.7)), lineWidth: 0.35)
        // Applied, faceted indices with a cast shadow.
        var idx = shadowed(ctx, 0.5, radius: 0.9, x: 0.5, y: 1.1)
        for h in 0..<12 {
            let a = Double(h) / 12 * 2 * .pi
            if h == 0 {
                for s in [-1.0, 1.0] {
                    let o = g.off(g.pt(a, 0), a, CGFloat(s) * 2.6)
                    var p = idx
                    p.translateBy(x: o.x - g.c.x, y: o.y - g.c.y)
                    g.baton(&p, a, from: d - 17, to: d - 4.5, width: 3.2, dark: steelDark, bright: steelBright)
                }
            } else {
                g.baton(&idx, a, from: d - (h % 3 == 0 ? 17 : 14), to: d - 4.5, width: h % 3 == 0 ? 3.6 : 3, dark: steelDark, bright: steelBright)
            }
        }
        g.label(&ctx, "BRIM", size: d * 0.09, weight: .medium, tracking: 3, color: Color(white: 0.95), at: CGPoint(x: g.c.x, y: g.c.y - d * 0.4))
        g.label(&ctx, "MÉTÉORITE", size: d * 0.05, weight: .medium, tracking: 2, color: Color(white: 0.88).opacity(0.75), at: CGPoint(x: g.c.x, y: g.c.y + d * 0.42))
    }

    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 6, t = WatchTime(date, beats: 8)
        var h = shadowed(ctx, 0.55, radius: 1.5, x: 0.7, y: 1.8)
        g.dauphine(&h, t.hA, len: d * 0.56, width: d * 0.11, tail: d * 0.08, dark: steelDark, bright: steelBright)
        var m = shadowed(ctx, 0.55, radius: 2, x: 0.9, y: 2.4)
        g.dauphine(&m, t.mA, len: d * 0.88, width: d * 0.085, tail: d * 0.1, dark: steelDark, bright: steelBright, waist: 0.16)
        let red = Color(0.82, 0.12, 0.12)
        var s = shadowed(ctx, 0.5, radius: 2.2, x: 1, y: 2.8)
        s.stroke(g.ray(t.sA, -d * 0.24, d * 0.9), with: .color(red), lineWidth: 0.55)
        s.fill(g.circ(d * 0.035, g.pt(t.sA, -d * 0.2)), with: .color(red))
        s.fill(g.circ(2.4), with: .color(red))
        ctx.fill(g.circ(1), with: .color(Color(white: 0.85)))
    }
}

// MARK: - Perpetual

enum PerpetualFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: { ctx, g, _ in g.glare(&ctx, g.r - 6, strength: 0.14) })
    static let roseDark: RGB = (0.4, 0.19, 0.13)
    static let roseBright: RGB = (1, 0.88, 0.8)
    static let salmon: RGB = (0.95, 0.76, 0.66)
    static let ink = Color(0.36, 0.2, 0.16)

    /// 0 = new moon, 0.5 = full moon.
    static func phase(_ date: Date) -> Double {
        let ref = Date(timeIntervalSince1970: 947_182_440) // new moon, 6 Jan 2000 18:14 UTC
        let x = date.timeIntervalSince(ref) / 86400 / 29.530588853
        return x - floor(x)
    }

    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 6
        g.drawCase(&ctx, WG.rose)
        ctx.fill(g.circ(d + 2), with: .conicGradient(WG.rose, center: g.c, angle: .degrees(60)))
        // Salmon dial with a vertical satin brush.
        var dial = ctx
        dial.clip(to: g.circ(d))
        dial.fill(g.circ(d), with: .linearGradient(Gradient(colors: [mix(salmon, (1, 1, 1), 0.2), mix(salmon, (0, 0, 0), 0.0), mix(salmon, (0, 0, 0), 0.12)]),
                                                   startPoint: CGPoint(x: g.c.x, y: g.c.y - d), endPoint: CGPoint(x: g.c.x, y: g.c.y + d)))
        var brush = Path()
        var rnd = Seeded(77)
        var x = g.c.x - d
        while x < g.c.x + d { brush.move(to: CGPoint(x: x, y: g.c.y - d)); brush.addLine(to: CGPoint(x: x, y: g.c.y + d)); x += 0.45 + CGFloat(rnd.next()) * 0.5 }
        dial.stroke(brush, with: .color(.white.opacity(0.05)), lineWidth: 0.18)
        // Minute track.
        var mins = Path()
        for i in 0..<60 { mins.addPath(g.ray(Double(i) / 60 * 2 * .pi, d - 1.5, d - (i % 5 == 0 ? 4.2 : 3))) }
        ctx.stroke(mins, with: .color(ink.opacity(0.75)), lineWidth: 0.3)
        // Applied rose-gold batons.
        var idx = shadowed(ctx, 0.35, radius: 0.8, x: 0.4, y: 1)
        for h in 0..<12 where h % 3 != 0 {
            g.baton(&idx, Double(h) / 12 * 2 * .pi, from: d - 12, to: d - 5, width: 2.2, dark: roseDark, bright: roseBright)
        }

        let cal = Calendar(identifier: .gregorian)
        let k = cal.dateComponents([.weekday, .day, .month, .year], from: date)
        let sr = d * 0.2, off = d * 0.44
        let rose = Color(0.72, 0.46, 0.36)

        // Date at twelve.
        let top = CGPoint(x: g.c.x, y: g.c.y - off)
        g.subdial(&ctx, top, sr, base: salmon, ring: rose)
        var dt = Path()
        for i in 0..<31 { dt.addPath(g.ray(Double(i) / 31 * 2 * .pi, sr - 0.8, sr - (i % 5 == 0 ? 2.4 : 1.6), top)) }
        ctx.stroke(dt, with: .color(ink.opacity(0.7)), lineWidth: 0.25)
        for n in [5, 10, 15, 20, 25, 30] {
            ctx.draw(Text("\(n)").font(.system(size: d * 0.045, weight: .medium)).foregroundStyle(ink.opacity(0.85)),
                     at: g.pt(Double(n - 1) / 31 * 2 * .pi, sr - 4.4, top))
        }
        subHand(&ctx, g, top, Double((k.day ?? 1) - 1) / 31 * 2 * .pi, sr - 1.4)

        // Day at nine.
        let left = CGPoint(x: g.c.x - off, y: g.c.y)
        g.subdial(&ctx, left, sr, base: salmon, ring: rose)
        let days = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
        for (i, s) in days.enumerated() {
            let a = Double(i) / 7 * 2 * .pi
            ctx.stroke(g.ray(a, sr - 0.8, sr - 2, left), with: .color(ink.opacity(0.7)), lineWidth: 0.3)
            ctx.draw(Text(s).font(.system(size: d * 0.034, weight: .semibold)).foregroundStyle(ink.opacity(0.85)),
                     at: g.pt(a, sr - 4.3, left))
        }
        subHand(&ctx, g, left, Double((k.weekday ?? 1) - 1) / 7 * 2 * .pi, sr - 1.4)

        // Month (with leap-year cycle) at three.
        let right = CGPoint(x: g.c.x + off, y: g.c.y)
        g.subdial(&ctx, right, sr, base: salmon, ring: rose)
        let months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
        for (i, s) in months.enumerated() {
            let a = Double(i) / 12 * 2 * .pi
            ctx.stroke(g.ray(a, sr - 0.8, sr - 2, right), with: .color(ink.opacity(0.7)), lineWidth: 0.3)
            if i % 3 == 0 {
                ctx.draw(Text(s).font(.system(size: d * 0.036, weight: .semibold)).foregroundStyle(ink.opacity(0.85)),
                         at: g.pt(a, sr - 4.3, right))
            }
        }
        let leap = (k.year ?? 2026) % 4
        let lo = CGPoint(x: right.x, y: right.y + sr * 0.38)
        ctx.stroke(g.circ(sr * 0.26, lo), with: .color(ink.opacity(0.5)), lineWidth: 0.22)
        for i in 0..<4 { ctx.fill(g.circ(0.35, g.pt(Double(i) / 4 * 2 * .pi, sr * 0.26, lo)), with: .color(ink.opacity(i == 0 ? 0.9 : 0.5))) }
        var lh = shadowed(ctx, 0.3, radius: 0.3, x: 0.1, y: 0.3)
        lh.stroke(g.ray(Double(leap) / 4 * 2 * .pi, 0, sr * 0.22, lo), with: .color(rose), lineWidth: 0.4)
        subHand(&ctx, g, right, Double((k.month ?? 1) - 1) / 12 * 2 * .pi, sr - 1.4)

        // Moon phase at six.
        let mc = CGPoint(x: g.c.x, y: g.c.y + off), mr = sr
        ctx.fill(g.circ(mr + 1.2, mc), with: .conicGradient(WG.rose, center: mc))
        var sky = ctx
        sky.clip(to: g.circ(mr, mc))
        let night: RGB = (0.06, 0.09, 0.27)
        sky.fill(g.circ(mr, mc), with: .radialGradient(Gradient(colors: [mix(night, (0.2, 0.3, 0.6), 0.5), mix(night, (0, 0, 0), 0.2)]),
                                                       center: CGPoint(x: mc.x, y: mc.y - mr * 0.4), startRadius: 0, endRadius: mr * 1.3))
        var srnd = Seeded(91)
        for _ in 0..<14 {
            let p = CGPoint(x: mc.x + CGFloat(srnd.next() * 2 - 1) * mr, y: mc.y + CGFloat(srnd.next() * 2 - 1) * mr)
            sky.fill(g.star(p, 0.45 + CGFloat(srnd.next()) * 0.5), with: .color(Color(1, 0.85, 0.7).opacity(0.9)))
        }
        let mrm = mr * 0.58, p = phase(date)
        sky.fill(g.circ(mrm, mc), with: .radialGradient(Gradient(colors: [Color(1, 0.92, 0.82), Color(0.86, 0.66, 0.54)]),
                                                        center: CGPoint(x: mc.x - mrm * 0.3, y: mc.y - mrm * 0.3), startRadius: 0, endRadius: mrm * 1.3))
        for (x, y, s) in [(-0.3, -0.2, 0.18), (0.25, 0.15, 0.13), (0.05, 0.4, 0.1), (-0.2, 0.3, 0.08)] as [(CGFloat, CGFloat, CGFloat)] {
            sky.fill(g.circ(mrm * s, CGPoint(x: mc.x + x * mrm, y: mc.y + y * mrm)), with: .color(Color(0.75, 0.52, 0.42).opacity(0.45)))
        }
        let shift = p < 0.5 ? -4 * mrm * CGFloat(p) : 2 * mrm * CGFloat(2 - 2 * p)
        sky.fill(g.circ(mrm * 1.02, CGPoint(x: mc.x + shift, y: mc.y)), with: .color(mix(night, (0.1, 0.15, 0.4), 0.3)))
        sky.stroke(g.circ(mr - 0.3, CGPoint(x: mc.x + 0.2, y: mc.y + 0.5)), with: .color(.black.opacity(0.3)), lineWidth: 1)

        g.label(&ctx, "BRIM", size: d * 0.07, weight: .medium, design: .serif, tracking: 2.6, color: ink, at: CGPoint(x: g.c.x, y: g.c.y - d * 0.155))
        g.label(&ctx, "PERPETUAL", size: d * 0.038, weight: .semibold, tracking: 1.6, color: ink.opacity(0.7), at: CGPoint(x: g.c.x, y: g.c.y + d * 0.16))
    }

    /// A small rose-gold pointer in a sub-dial; cached with the dial because it only moves daily.
    static func subHand(_ ctx: inout GraphicsContext, _ g: WG, _ o: CGPoint, _ a: Double, _ len: CGFloat) {
        var hc = shadowed(ctx, 0.35, radius: 0.5, x: 0.25, y: 0.7)
        hc.translateBy(x: o.x - g.c.x, y: o.y - g.c.y)
        g.baton(&hc, a, from: -len * 0.22, to: len, width: 0.95, dark: roseDark, bright: roseBright, point: true)
        hc.fill(g.circ(1.1), with: .color(mix(roseDark, roseBright, 0.6)))
    }

    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = g.r - 6, t = WatchTime(date, beats: 6)
        var h = shadowed(ctx, 0.45, radius: 1.4, x: 0.7, y: 1.7)
        g.dauphine(&h, t.hA, len: d * 0.55, width: d * 0.09, tail: d * 0.07, dark: roseDark, bright: roseBright)
        var m = shadowed(ctx, 0.45, radius: 1.8, x: 0.9, y: 2.2)
        g.dauphine(&m, t.mA, len: d * 0.86, width: d * 0.07, tail: d * 0.09, dark: roseDark, bright: roseBright, waist: 0.16)
        ctx.fill(g.circ(2.4), with: .radialGradient(Gradient(colors: [Color(1, 0.88, 0.8), Color(0.55, 0.3, 0.22)]),
                                                    center: CGPoint(x: g.c.x - 0.8, y: g.c.y - 0.8), startRadius: 0, endRadius: 3.2))
        ctx.fill(g.circ(0.7), with: .color(Color(0.4, 0.22, 0.16)))
    }
}
