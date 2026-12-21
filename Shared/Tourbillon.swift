import SwiftUI

/// Tourbillon: rose-gold case, smoked sapphire chapter ring and an openworked movement. Ruthenium bridges with
/// Côtes de Genève, blued screws and rubies over the barrel and gear train; a flying tourbillon at 6 whose cage
/// turns once a minute around a 4 Hz balance. Seconds are read from the cage.
enum TourbillonFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: glass, bridges: bridges, hands: hands)

    static let roseGold = Color(0.93, 0.68, 0.57)
    static let roseDeep = Color(0.6, 0.36, 0.28)
    static let plate = Color(0.075, 0.075, 0.085)
    static func d(_ g: WG) -> CGFloat { g.r - 6 }
    static func barrel(_ g: WG) -> (CGPoint, CGFloat) { let d = d(g); return (CGPoint(x: g.c.x, y: g.c.y - d * 0.43), d * 0.25) }
    static func cage(_ g: WG) -> (CGPoint, CGFloat) { let d = d(g); return (CGPoint(x: g.c.x, y: g.c.y + d * 0.44), d * 0.3) }
    static func third(_ g: WG) -> CGPoint { let d = d(g); return g.pt(-1.98, d * 0.47) }
    static func fourth(_ g: WG) -> CGPoint { let d = d(g); return g.pt(1.98, d * 0.47) }

    // MARK: Dial: plate, apertures, chapter ring

    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let c = g.c, r = g.r, d = d(g)
        g.drawCase(&ctx, WG.rose)
        ctx.stroke(g.circ(r - 4.6), with: .color(roseDeep.opacity(0.9)), lineWidth: 0.4)
        ctx.fill(g.circ(d + 0.6), with: .color(Color(0.02, 0.02, 0.02)))

        // Movement plate with perlage
        ctx.fill(g.circ(d), with: .radialGradient(Gradient(colors: [Color(0.13, 0.13, 0.15), plate]), center: c, startRadius: 0, endRadius: d))
        var perl = ctx
        perl.clip(to: g.circ(d))
        let step: CGFloat = 4.2
        var y = c.y - d, row = 0
        while y < c.y + d {
            var x = c.x - d + (row % 2 == 0 ? 0 : step / 2)
            while x < c.x + d {
                let o = CGPoint(x: x, y: y)
                perl.fill(g.circ(2.6, o), with: .radialGradient(Gradient(colors: [Color(white: 1, opacity: 0.07), Color(white: 1, opacity: 0.01), Color(white: 0, opacity: 0.12)]),
                                                                 center: CGPoint(x: o.x - 0.6, y: o.y - 0.6), startRadius: 0, endRadius: 2.8))
                x += step
            }
            y += step * 0.85; row += 1
        }
        // Tourbillon aperture: polished ring with a seconds scale, fixed fourth wheel inside
        let (tc, tr) = cage(g)
        ctx.fill(g.circ(tr + 2.8, tc), with: .conicGradient(WG.rose, center: tc, angle: .degrees(60)))
        ctx.fill(g.circ(tr, tc), with: .color(Color(0.01, 0.01, 0.012)))
        var sc = Path()
        for i in 0..<60 { sc.addPath(g.ray(Double(i) / 60 * 2 * .pi, tr + 2.4, tr + (i % 5 == 0 ? 0.9 : 1.6), tc)) }
        ctx.stroke(sc, with: .color(Color(0.25, 0.12, 0.08)), lineWidth: 0.22)
        ctx.fill(g.gear(tc, radius: tr - 0.4, teeth: 72, angle: 0, depth: 0.7), with: .color(Color(0.55, 0.56, 0.6)))
        ctx.fill(g.circ(tr - 1.4, tc), with: .color(Color(0.015, 0.015, 0.02)))

        // Barrel seat
        let (bc, br) = barrel(g)
        ctx.fill(g.circ(br + 1, bc), with: .color(.black))

        // Smoked sapphire chapter ring, applied rose-gold indices
        let ring = g.ring(d, d - 9.5)
        ctx.fill(ring, with: .color(Color(0.04, 0.04, 0.05, 0.92)), style: FillStyle(eoFill: true))
        ctx.stroke(g.circ(d - 9.5), with: .color(roseGold.opacity(0.7)), lineWidth: 0.35)
        var mins = Path(), fifths = Path()
        for i in 0..<60 where i % 5 != 0 { mins.addPath(g.ray(Double(i) / 60 * 2 * .pi, d - 1, d - 3.2)) }
        for i in 0..<300 where i % 5 != 0 { fifths.addPath(g.ray(Double(i) / 300 * 2 * .pi, d - 1, d - 1.9)) }
        ctx.stroke(mins, with: .color(.white.opacity(0.75)), lineWidth: 0.3)
        ctx.stroke(fifths, with: .color(.white.opacity(0.3)), lineWidth: 0.12)
        for h in 0..<12 {
            let a = Double(h) / 12 * 2 * .pi
            for off in (h == 0 ? [-1.5, 1.5] : [0]) as [CGFloat] {
                let o = g.off(g.pt(a, d - 1.6), a, off), i = g.off(g.pt(a, d - 8.6), a, off)
                var p = Path(); p.move(to: o); p.addLine(to: i)
                var s = shadowed(ctx, 0.6, radius: 0.5, x: 0.2, y: 0.5)
                s.stroke(p, with: .color(roseDeep), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                ctx.stroke(p, with: .linearGradient(Gradient(colors: [Color(1, 0.88, 0.8), roseGold, roseDeep]),
                                                    startPoint: g.off(o, a, -1), endPoint: g.off(o, a, 1)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            }
        }
        g.arcText(&ctx, "BRIM", radius: d - 5.6, at: -0.28, size: 3, weight: .semibold, spacing: 0.06, color: roseGold)
        g.arcText(&ctx, "SQUELETTE", radius: d - 5.6, at: 0.3, size: 2.4, weight: .medium, spacing: 0.045, color: .white.opacity(0.55))
        g.arcText(&ctx, "TOURBILLON", radius: d - 5.3, at: .pi, size: 2.6, weight: .medium, spacing: 0.05, color: roseGold.opacity(0.9), flip: true)
    }

    // MARK: Moving train under the bridges

    static func wheel(_ ctx: inout GraphicsContext, _ g: WG, _ o: CGPoint, _ rad: CGFloat, teeth: Int, angle: Double,
                      spokes: Int = 5, color: Color = Color(0.85, 0.66, 0.38)) {
        let rim = g.gear(o, radius: rad, teeth: teeth, angle: angle, depth: max(0.5, rad * 0.07))
        var s = shadowed(ctx, 0.6, radius: 0.8, x: 0.3, y: 0.8)
        s.fill(rim, with: .linearGradient(Gradient(colors: [Color(0.98, 0.84, 0.6), color, Color(0.55, 0.38, 0.18)]),
                                          startPoint: CGPoint(x: o.x - rad, y: o.y - rad), endPoint: CGPoint(x: o.x + rad, y: o.y + rad)))
        var cut = Path()
        cut.addPath(g.circ(rad * 0.8, o))
        ctx.fill(cut, with: .color(Color(0.01, 0.01, 0.015)))
        // Curved spokes
        var sp = Path()
        for k in 0..<spokes {
            let a = angle + Double(k) / Double(spokes) * 2 * .pi
            sp.move(to: g.pt(a, rad * 0.18, o))
            sp.addQuadCurve(to: g.pt(a + 0.45, rad * 0.82, o), control: g.pt(a + 0.05, rad * 0.55, o))
        }
        ctx.stroke(sp, with: .color(color), style: StrokeStyle(lineWidth: max(0.5, rad * 0.11), lineCap: .round))
        ctx.stroke(sp, with: .color(.white.opacity(0.35)), lineWidth: max(0.12, rad * 0.025))
        ctx.fill(g.circ(rad * 0.24, o), with: .color(color))
        ctx.stroke(g.circ(rad * 0.79, o), with: .color(.white.opacity(0.25)), lineWidth: 0.15)
    }

    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = d(g), t = date.timeIntervalSinceReferenceDate
        let tm = WatchTime(date, beats: 8)
        let tick = floor(t * 8) / 8

        // Barrel: drum, mainspring visible through the openwork, ratchet on top
        let (bc, br) = barrel(g)
        let drum = -t / 28_800 * 2 * .pi
        wheel(&ctx, g, bc, br, teeth: 64, angle: drum, spokes: 0, color: Color(0.8, 0.6, 0.34))
        var spring = Path()
        for k in 0...360 {
            let f = Double(k) / 360
            let q = g.pt(drum + f * 2 * .pi * 7, br * CGFloat(0.26 + f * 0.5), bc)
            k == 0 ? spring.move(to: q) : spring.addLine(to: q)
        }
        ctx.stroke(spring, with: .color(Color(0.72, 0.74, 0.78)), lineWidth: 0.42)
        ctx.stroke(spring, with: .color(.white.opacity(0.4)), lineWidth: 0.12)
        let ratchet = t / 3600 * 2 * .pi
        var saw = Path()
        let rr = br * 0.34
        for i in 0..<30 {
            let a = ratchet + Double(i) / 30 * 2 * .pi
            let q1 = g.pt(a, rr, bc), q2 = g.pt(a + 2 * .pi / 30, rr * 0.86, bc)
            i == 0 ? saw.move(to: q1) : saw.addLine(to: q1)
            saw.addLine(to: q2)
        }
        saw.closeSubpath()
        ctx.fill(saw, with: .conicGradient(WG.platinum, center: bc, angle: .radians(ratchet)))
        var sun = Path()
        for i in 0..<48 { sun.addPath(g.ray(ratchet + Double(i) / 48 * 2 * .pi, rr * 0.25, rr * 0.82, bc)) }
        ctx.stroke(sun, with: .color(.black.opacity(0.18)), lineWidth: 0.1)

        // Gear train: centre wheel (hours), third and fourth wheels
        wheel(&ctx, g, g.c, d * 0.2, teeth: 80, angle: tm.mA, spokes: 5)
        wheel(&ctx, g, third(g), d * 0.14, teeth: 60, angle: -t / 450 * 2 * .pi, spokes: 4)
        wheel(&ctx, g, fourth(g), d * 0.14, teeth: 56, angle: tick / 60 * 2 * .pi * 1.6, spokes: 4)

        // Flying tourbillon cage
        let (tc, tr) = cage(g)
        let cageA = tm.raw / 60 * 2 * .pi
        var cageCtx = ctx
        cageCtx.clip(to: g.circ(tr - 1.4, tc))
        cageCtx.translateBy(x: tc.x, y: tc.y)
        cageCtx.rotate(by: .radians(cageA))
        cageCtx.translateBy(x: -tc.x, y: -tc.y)
        // Lower cage frame
        cageCtx.stroke(g.circ(tr * 0.78, tc), with: .color(Color(0.62, 0.64, 0.7)), lineWidth: 0.9)
        // Escape wheel and pallet fork orbit with the cage
        let ew = g.pt(.pi * 0.62, tr * 0.5, tc)
        var esc = Path()
        let ea = tick * 2 * .pi / 15 * 0.5
        for i in 0..<15 {
            let a = ea + Double(i) / 15 * 2 * .pi
            esc.move(to: g.pt(a, tr * 0.06, ew)); esc.addLine(to: g.pt(a + 0.1, tr * 0.17, ew)); esc.addLine(to: g.pt(a + 0.28, tr * 0.18, ew))
        }
        cageCtx.stroke(esc, with: .color(Color(0.8, 0.82, 0.88)), lineWidth: 0.3)
        cageCtx.fill(g.circ(tr * 0.05, ew), with: .color(Color(0.8, 0.82, 0.88)))
        let theta = 1.15 * sin(2 * .pi * 4 * t)
        let pf = g.pt(.pi * 0.62, tr * 0.27, tc)
        let rock = 0.12 * sin(2 * .pi * 4 * t)
        var fork = Path()
        fork.move(to: g.pt(.pi * 0.62 + .pi + rock, tr * 0.12, pf)); fork.addLine(to: g.pt(.pi * 0.62 + rock, tr * 0.16, pf))
        fork.move(to: g.pt(.pi * 0.62 + .pi * 0.5 + rock, tr * 0.12, pf)); fork.addLine(to: g.pt(.pi * 0.62 - .pi * 0.5 + rock, tr * 0.12, pf))
        cageCtx.stroke(fork, with: .color(Color(0.75, 0.77, 0.82)), style: StrokeStyle(lineWidth: 0.5, lineCap: .round))
        g.jewel(&cageCtx, g.pt(.pi * 0.62 + .pi * 0.5 + rock, tr * 0.12, pf), 0.35)
        g.jewel(&cageCtx, g.pt(.pi * 0.62 - .pi * 0.5 + rock, tr * 0.12, pf), 0.35)
        // Balance with hairspring and timing screws
        let bal = tr * 0.46
        var hs = Path()
        let breathe = 1 + 0.06 * sin(2 * Double.pi * 4 * t)
        for k in 0...200 {
            let f = Double(k) / 200
            let q = g.pt(theta * 0.5 + f * 2 * .pi * 9, CGFloat(0.6 + f * Double(bal) * 0.72 * breathe), tc)
            k == 0 ? hs.move(to: q) : hs.addLine(to: q)
        }
        cageCtx.stroke(hs, with: .color(Color(0.55, 0.65, 0.95, 0.85)), lineWidth: 0.12)
        cageCtx.stroke(g.circ(bal, tc), with: .color(Color(0.92, 0.74, 0.45)), lineWidth: 1.1)
        cageCtx.stroke(g.circ(bal + 0.45, tc), with: .color(.white.opacity(0.35)), lineWidth: 0.12)
        var arms = Path()
        for k in 0..<2 { arms.addPath(g.ray(theta + Double(k) * .pi, 0, bal, tc)) }
        cageCtx.stroke(arms, with: .color(Color(0.92, 0.74, 0.45)), lineWidth: 0.55)
        for k in 0..<10 {
            g.screw(&cageCtx, g.pt(theta + Double(k) / 10 * 2 * .pi, bal + 0.9, tc), 0.42, slot: theta + Double(k), blued: false)
        }
        // Upper cage: three lyre arms; one ends in the seconds pointer
        for k in 0..<3 {
            let a = Double(k) / 3 * 2 * .pi
            var arm = Path()
            arm.move(to: g.pt(a - 0.5, tr * 0.12, tc))
            arm.addCurve(to: g.pt(a, tr * 0.9, tc), control1: g.pt(a - 0.9, tr * 0.5, tc), control2: g.pt(a - 0.25, tr * 0.8, tc))
            arm.move(to: g.pt(a + 0.5, tr * 0.12, tc))
            arm.addCurve(to: g.pt(a, tr * 0.9, tc), control1: g.pt(a + 0.9, tr * 0.5, tc), control2: g.pt(a + 0.25, tr * 0.8, tc))
            var s = shadowed(cageCtx, 0.6, radius: 0.6, x: 0.2, y: 0.6)
            s.stroke(arm, with: .color(Color(0.82, 0.84, 0.9)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))
            cageCtx.stroke(arm, with: .color(.white.opacity(0.55)), lineWidth: 0.2)
            g.screw(&cageCtx, g.pt(a, tr * 0.86, tc), 0.6, slot: a + 0.4)
        }
        cageCtx.fill(g.triangle(0, outer: tr - 1.6, inner: tr * 0.88, width: 1.4), with: .color(Color(0.95, 0.4, 0.3)))
        cageCtx.stroke(g.circ(tr * 0.14, tc), with: .color(Color(0.82, 0.84, 0.9)), lineWidth: 0.7)
        g.jewel(&cageCtx, tc, 0.75)
    }

    // MARK: Bridges

    static func bridges(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let c = g.c, d = d(g)
        let (bc, br) = barrel(g)
        var paths: [(Path, CGFloat)] = []
        var barrelBridge = Path()
        barrelBridge.move(to: g.pt(-1.2, d - 9)); barrelBridge.addQuadCurve(to: g.pt(1.2, d - 9), control: CGPoint(x: bc.x, y: bc.y - br * 0.35))
        paths.append((barrelBridge, 5.2))
        var centre = Path()
        centre.move(to: CGPoint(x: bc.x, y: bc.y - br * 0.3)); centre.addLine(to: c)
        paths.append((centre, 3.2))
        for side in [-1.0, 1.0] {
            var arm = Path()
            arm.move(to: c); arm.addQuadCurve(to: g.pt(side * 2.02, d - 9), control: g.pt(side * 1.85, d * 0.5))
            paths.append((arm, 3.4))
        }
        var shape = Path()
        for (p, w) in paths { shape.addPath(p.strokedPath(StrokeStyle(lineWidth: w, lineCap: .round))) }
        var clip = ctx
        clip.clip(to: g.circ(d - 9.5))
        var s = shadowed(clip, 0.75, radius: 1.6, x: 0.6, y: 1.6)
        s.fill(shape, with: .color(Color(0.27, 0.28, 0.31)))
        var stripes = clip
        stripes.clip(to: shape)
        let bandW: CGFloat = 2.6
        stripes.translateBy(x: c.x, y: c.y); stripes.rotate(by: .degrees(-28)); stripes.translateBy(x: -c.x, y: -c.y)
        var k: CGFloat = -1.5 * d
        while k < 1.5 * d {
            let band = Path(CGRect(x: c.x + k, y: c.y - 1.5 * d, width: bandW, height: 3 * d))
            stripes.fill(band, with: .linearGradient(Gradient(colors: [Color(0.22, 0.23, 0.26), Color(0.44, 0.45, 0.49), Color(0.34, 0.35, 0.38), Color(0.23, 0.24, 0.27)]),
                                                     startPoint: CGPoint(x: c.x + k, y: 0), endPoint: CGPoint(x: c.x + k + bandW, y: 0)))
            k += bandW
        }
        // Polished bevels
        for (p, w) in paths {
            let edge = p.strokedPath(StrokeStyle(lineWidth: w, lineCap: .round))
            clip.stroke(edge, with: .linearGradient(Gradient(colors: [Color(white: 0.95), Color(white: 0.45), Color(white: 0.85)]),
                                                     startPoint: CGPoint(x: c.x - d, y: c.y - d), endPoint: CGPoint(x: c.x + d, y: c.y + d)), lineWidth: 0.35)
        }
        // Jewels and screws
        g.jewel(&ctx, bc, 0.9)
        g.jewel(&ctx, third(g), 0.65)
        g.jewel(&ctx, fourth(g), 0.6)
        for (a, l) in [(-1.2, d - 11), (1.2, d - 11), (-2.02, d - 11), (2.02, d - 11)] as [(Double, CGFloat)] {
            g.screw(&ctx, g.pt(a, l), 1.05, slot: a * 3)
        }
        g.screw(&ctx, CGPoint(x: bc.x - br * 0.55, y: bc.y - br * 0.18), 0.9, slot: 0.4)
        g.screw(&ctx, CGPoint(x: bc.x + br * 0.55, y: bc.y - br * 0.18), 0.9, slot: 1.2)
    }

    // MARK: Hands: openworked rose-gold swords

    static func hands(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = d(g), t = WatchTime(date, beats: 8)
        for (a, len, w) in [(t.hA, d * 0.52, 6.0), (t.mA, d * 0.86, 4.6)] as [(Double, CGFloat, CGFloat)] {
            var hand = g.sword(a, len: len, width: w, tail: d * 0.08, shoulder: 0.8)
            hand.addPath(g.sword(a, len: len * 0.88, width: w * 0.5, tail: -d * 0.09, shoulder: 0.8))
            var s = shadowed(ctx, 0.7, radius: 1.4, x: 0.6, y: 1.6)
            s.fill(hand, with: .linearGradient(Gradient(colors: [Color(1, 0.88, 0.8), roseGold, roseDeep]),
                                               startPoint: g.off(g.c, a, -w), endPoint: g.off(g.c, a, w)), style: FillStyle(eoFill: true))
            ctx.stroke(g.ray(a, d * 0.1, len * 0.95), with: .color(.white.opacity(0.35)), lineWidth: 0.12)
        }
        var s = shadowed(ctx, 0.6, radius: 1, x: 0.3, y: 1)
        s.fill(g.circ(3), with: .conicGradient(WG.rose, center: g.c))
        g.jewel(&ctx, g.c, 0.7)
    }

    static func glass(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        g.glare(&ctx, d(g), strength: 0.1)
    }
}
