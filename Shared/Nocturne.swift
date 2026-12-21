import SwiftUI

/// Nocturne: aventurine dial, diamond hour markers, and a southern star chart that turns with the real sky
/// (local sidereal time, longitude estimated from the time zone, so no location access). The seconds hand is a comet.
enum NocturneFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: { ctx, g, _ in g.glare(&ctx, g.r - 6, strength: 0.08) })

    static let gold = Color(0.95, 0.8, 0.5)
    static let deepGold = Color(0.7, 0.53, 0.26)
    static func d(_ g: WG) -> CGFloat { g.r - 6 }

    // Bright southern stars (RA hours, Dec degrees) and the lines between them.
    static let stars: [String: (Double, Double, Double)] = [
        // name: (ra, dec, magnitude-ish size 0…1)
        "Acrux": (12.443, -63.10, 0.9), "Mimosa": (12.795, -59.69, 0.85), "Gacrux": (12.519, -57.11, 0.8), "dCru": (12.252, -58.75, 0.5), "eCru": (12.356, -60.40, 0.35),
        "Rigil": (14.660, -60.83, 1), "Hadar": (14.064, -60.37, 0.9), "Menkent": (14.111, -36.37, 0.55), "gCen": (12.692, -48.96, 0.55),
        "eCen": (13.665, -53.47, 0.5), "zCen": (13.926, -47.29, 0.45), "dCen": (12.139, -50.72, 0.4),
        "aTrA": (16.811, -69.03, 0.65), "bTrA": (15.919, -63.43, 0.45), "gTrA": (15.315, -68.68, 0.45),
        "Canopus": (6.399, -52.70, 1), "Avior": (8.375, -59.51, 0.6), "Miaplacidus": (9.220, -69.72, 0.65), "Aspidiske": (9.285, -59.28, 0.5),
        "dVel": (8.745, -54.71, 0.5), "kVel": (9.368, -55.01, 0.45),
        "Achernar": (1.629, -57.24, 0.9), "Fomalhaut": (22.961, -29.62, 0.75), "Peacock": (20.427, -56.74, 0.6),
        "Alnair": (22.137, -46.96, 0.6), "bGru": (22.711, -46.88, 0.5), "gGru": (21.899, -37.36, 0.35),
        "Antares": (16.490, -26.43, 0.95), "sSco": (16.353, -25.59, 0.4), "dSco": (16.006, -22.62, 0.5), "bSco": (16.091, -19.81, 0.5),
        "pSco": (15.981, -26.11, 0.35), "tSco": (16.598, -28.22, 0.35), "eSco": (16.836, -34.29, 0.5), "mSco": (16.864, -38.05, 0.45),
        "zSco": (16.900, -42.36, 0.4), "hSco": (17.203, -43.24, 0.4), "thSco": (17.622, -43.00, 0.55), "iSco": (17.793, -40.13, 0.45),
        "kSco": (17.708, -39.03, 0.5), "Shaula": (17.560, -37.10, 0.7),
        "eSgr": (18.403, -34.38, 0.6), "dSgr": (18.350, -29.83, 0.45), "lSgr": (18.466, -25.42, 0.45), "phSgr": (18.761, -26.99, 0.4),
        "sSgr": (18.921, -26.30, 0.55), "tSgr": (19.116, -27.67, 0.4), "zSgr": (19.044, -29.88, 0.45), "gSgr": (18.097, -30.42, 0.4),
        "Betelgeuse": (5.919, 7.41, 0.9), "Rigel": (5.242, -8.20, 0.95), "Bellatrix": (5.419, 6.35, 0.6), "Saiph": (5.796, -9.67, 0.55),
        "Alnitak": (5.679, -1.94, 0.55), "Alnilam": (5.604, -1.20, 0.6), "Mintaka": (5.533, -0.30, 0.55),
        "Sirius": (6.752, -16.72, 1), "Mirzam": (6.378, -17.96, 0.5), "Adhara": (6.977, -28.97, 0.65), "Wezen": (7.140, -26.39, 0.55), "Aludra": (7.402, -29.30, 0.45),
        "sOct": (21.146, -88.96, 0.25),
    ]
    static let lines: [(String, String)] = [
        ("Gacrux", "Acrux"), ("dCru", "Mimosa"), ("Rigil", "Hadar"), ("Hadar", "eCen"), ("eCen", "gCen"), ("gCen", "dCen"), ("eCen", "zCen"), ("zCen", "Menkent"),
        ("aTrA", "bTrA"), ("bTrA", "gTrA"), ("gTrA", "aTrA"), ("Avior", "Aspidiske"), ("dVel", "kVel"),
        ("gGru", "Alnair"), ("Alnair", "bGru"),
        ("bSco", "dSco"), ("dSco", "pSco"), ("dSco", "sSco"), ("sSco", "Antares"), ("Antares", "tSco"), ("tSco", "eSco"), ("eSco", "mSco"),
        ("mSco", "zSco"), ("zSco", "hSco"), ("hSco", "thSco"), ("thSco", "iSco"), ("iSco", "kSco"), ("kSco", "Shaula"),
        ("gSgr", "dSgr"), ("dSgr", "eSgr"), ("eSgr", "gSgr"), ("dSgr", "lSgr"), ("lSgr", "phSgr"), ("phSgr", "dSgr"), ("phSgr", "sSgr"),
        ("sSgr", "tSgr"), ("tSgr", "zSgr"), ("zSgr", "phSgr"), ("zSgr", "eSgr"),
        ("Betelgeuse", "Bellatrix"), ("Betelgeuse", "Alnitak"), ("Bellatrix", "Mintaka"), ("Mintaka", "Alnilam"), ("Alnilam", "Alnitak"),
        ("Alnitak", "Saiph"), ("Mintaka", "Rigel"), ("Rigel", "Saiph"),
        ("Sirius", "Mirzam"), ("Sirius", "Wezen"), ("Wezen", "Adhara"), ("Wezen", "Aludra"),
    ]

    /// Local sidereal time in hours.
    static func lst(_ date: Date) -> Double {
        let jd = date.timeIntervalSince1970 / 86400 + 2_440_587.5
        let gmst = 18.697374558 + 24.06570982441908 * (jd - 2_451_545.0)
        let tz = TimeZone.current
        let std = Double(tz.secondsFromGMT(for: date)) - tz.daylightSavingTimeOffset(for: date)
        let lon = std / 3600 * 15
        let x = (gmst + lon / 15).truncatingRemainder(dividingBy: 24)
        return x < 0 ? x + 24 : x
    }

    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let c = g.c, r = g.r, d = d(g)
        g.drawCase(&ctx, WG.platinum)
        ctx.fill(g.circ(r - 4), with: .conicGradient(WG.gold, center: c, angle: .degrees(70)))
        ctx.fill(g.circ(d + 0.5), with: .color(Color(0.01, 0.02, 0.06)))

        // Aventurine
        let dialPath = g.circ(d)
        ctx.fill(dialPath, with: .radialGradient(Gradient(colors: [Color(0.07, 0.1, 0.3), Color(0.03, 0.05, 0.17), Color(0.01, 0.02, 0.08)]),
                                                 center: CGPoint(x: c.x, y: c.y - d * 0.15), startRadius: 0, endRadius: d * 1.05))
        var av = ctx
        av.clip(to: dialPath)
        var rnd = Seeded(2024)
        var buckets = Array(repeating: Path(), count: 8)
        for _ in 0..<1600 {
            let a = rnd.next() * 2 * .pi, l = CGFloat(sqrt(rnd.next())) * d
            let rad = CGFloat(0.04 + pow(rnd.next(), 3) * 0.26)
            let b = Int(rnd.next() * 4) + (rnd.next() > 0.7 ? 4 : 0)
            buckets[b].addPath(g.circ(rad, g.pt(a, l)))
        }
        for (i, p) in buckets.enumerated() {
            let o = 0.25 + Double(i % 4) * 0.2
            av.fill(p, with: .color(i < 4 ? Color(1, 0.86, 0.6, o) : Color(0.85, 0.9, 1, o)))
        }

        // Star chart
        let R = d * 0.64
        let turn = lst(date)
        func pos(_ ra: Double, _ dec: Double) -> CGPoint { g.pt((turn - ra) * 15 * .pi / 180, R * CGFloat((dec + 90) / 100)) }
        var chart = ctx
        chart.clip(to: g.circ(R))
        chart.fill(g.circ(R), with: .color(Color(0, 0.01, 0.05, 0.35)))
        // Milky Way and the Magellanic Clouds
        var milky = Path()
        let mw: [(Double, Double)] = [(5.6, 20), (6.6, -5), (7.4, -22), (8.3, -40), (9.6, -54), (11, -61), (12.5, -62.5), (14, -61), (15.3, -56), (16.4, -46),
                                      (17.3, -36), (18.2, -27), (19.2, -16), (20.2, -2)]
        for (i, p) in mw.enumerated() { i == 0 ? milky.move(to: pos(p.0, p.1)) : milky.addLine(to: pos(p.0, p.1)) }
        var haze = chart
        haze.addFilter(.blur(radius: 4))
        haze.stroke(milky, with: .color(Color(0.7, 0.75, 1, 0.16)), style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
        var core = chart
        core.addFilter(.blur(radius: 1.5))
        core.stroke(milky, with: .color(Color(0.85, 0.85, 1, 0.12)), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        for (ra, dec, s) in [(5.39, -69.75, 3.4), (0.88, -72.8, 2.2)] as [(Double, Double, CGFloat)] {
            haze.fill(g.circ(s, pos(ra, dec)), with: .color(Color(0.8, 0.85, 1, 0.4)))
        }
        // Declination rings and hour lines
        var grid = Path()
        for dec in stride(from: -80.0, through: 0, by: 20) { grid.addPath(g.circ(R * CGFloat((dec + 90) / 100))) }
        for h in 0..<12 { grid.addPath(g.ray((turn - Double(h) * 2) * 15 * .pi / 180, R * 0.1, R)) }
        chart.stroke(grid, with: .color(gold.opacity(0.1)), lineWidth: 0.12)
        var conLines = Path()
        for (a, b) in lines {
            guard let p = stars[a], let q = stars[b] else { continue }
            conLines.move(to: pos(p.0, p.1)); conLines.addLine(to: pos(q.0, q.1))
        }
        chart.stroke(conLines, with: .color(gold.opacity(0.42)), lineWidth: 0.16)
        var glow = chart
        glow.addFilter(.blur(radius: 0.7))
        for (_, s) in stars {
            let p = pos(s.0, s.1), m = CGFloat(s.2)
            glow.fill(g.circ(0.5 + m * 1.1, p), with: .color(Color(0.8, 0.86, 1, 0.5)))
            chart.fill(g.circ(0.18 + m * 0.42, p), with: .color(.white))
            if m >= 0.9 { chart.fill(g.star(p, 1.1 + m * 0.9, waist: 0.12), with: .color(.white.opacity(0.85))) }
        }
        ctx.stroke(g.circ(R), with: .color(gold.opacity(0.75)), lineWidth: 0.35)
        ctx.stroke(g.circ(R + 1.6), with: .color(gold.opacity(0.4)), lineWidth: 0.15)
        var sid = Path()
        for i in 0..<96 {
            let a = (turn - Double(i) / 4) * 15 * .pi / 180
            sid.addPath(g.ray(a, R, R + (i % 4 == 0 ? 1.6 : 0.8)))
        }
        ctx.stroke(sid, with: .color(gold.opacity(0.55)), lineWidth: 0.14)

        // Minute track, diamond markers
        var dots = Path()
        for i in 0..<60 where i % 5 != 0 { dots.addPath(g.circ(0.28, g.pt(Double(i) / 60 * 2 * .pi, d - 2.2))) }
        ctx.fill(dots, with: .color(gold.opacity(0.85)))
        for h in 0..<12 {
            let a = Double(h) / 12 * 2 * .pi
            if h == 0 {
                for off in [-0.05, 0.05] { diamond(&ctx, g, g.pt(a + off, d - 6), 1.7) }
            } else {
                diamond(&ctx, g, g.pt(a, d - 6), h % 3 == 0 ? 2 : 1.55)
            }
        }
        g.label(&ctx, "BRIM", size: 4.6, weight: .medium, design: .serif, tracking: 2.6, color: gold, at: CGPoint(x: c.x, y: c.y - d * 0.75))
        g.arcText(&ctx, "NOCTURNE · CIEL AUSTRAL", radius: R + 4, at: .pi, size: 2.2, weight: .medium, spacing: 0.055, color: gold.opacity(0.85), flip: true)
    }

    static func diamond(_ ctx: inout GraphicsContext, _ g: WG, _ p: CGPoint, _ rad: CGFloat) {
        var s = shadowed(ctx, 0.6, radius: 0.5, x: 0.2, y: 0.5)
        s.fill(g.circ(rad + 0.45, p), with: .conicGradient(WG.gold, center: p))
        ctx.fill(g.circ(rad, p), with: .radialGradient(Gradient(colors: [.white, Color(0.8, 0.86, 1), Color(0.45, 0.52, 0.75), Color(0.92, 0.95, 1)]),
                                                       center: CGPoint(x: p.x - rad * 0.3, y: p.y - rad * 0.35), startRadius: 0, endRadius: rad * 1.3))
        var facets = Path()
        var table = Path()
        for i in 0..<8 {
            let a = Double(i) / 8 * 2 * .pi
            facets.addPath(g.ray(a + .pi / 8, rad * 0.5, rad, p))
            let q = g.pt(a, rad * 0.5, p)
            i == 0 ? table.move(to: q) : table.addLine(to: q)
        }
        table.closeSubpath()
        ctx.stroke(facets, with: .color(Color(0.3, 0.38, 0.6, 0.6)), lineWidth: 0.08)
        ctx.stroke(table, with: .color(Color(0.3, 0.38, 0.6, 0.6)), lineWidth: 0.08)
        ctx.fill(g.star(CGPoint(x: p.x - rad * 0.3, y: p.y - rad * 0.3), rad * 0.7, waist: 0.12), with: .color(.white.opacity(0.9)))
    }

    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = d(g), t = WatchTime(date, beats: 16)
        var h = shadowed(ctx, 0.7, radius: 1.2, x: 0.5, y: 1.4)
        for (a, len, w) in [(t.hA, d * 0.5, d * 0.06), (t.mA, d * 0.82, d * 0.045)] as [(Double, CGFloat, CGFloat)] {
            let p = g.leaf(a, len: len, width: w, tail: d * 0.08)
            h.fill(p, with: .linearGradient(Gradient(colors: [Color(1, 0.93, 0.72), gold, deepGold]),
                                            startPoint: g.off(g.c, a, -w), endPoint: g.off(g.c, a, w)))
            ctx.stroke(g.ray(a, 0, len * 0.97), with: .color(deepGold.opacity(0.8)), lineWidth: 0.18)
        }
        // Comet seconds
        let cr = d * 0.86
        ctx.stroke(g.ray(t.sA, -d * 0.12, cr - 1.2), with: .color(gold.opacity(0.45)), lineWidth: 0.2)
        let span = 0.55
        for k in 0..<28 {
            let f = Double(k) / 28
            let a0 = t.sA - span * f, a1 = t.sA - span * (f + 1 / 28)
            var seg = Path()
            seg.addArc(center: g.c, radius: cr, startAngle: .radians(a0 - .pi / 2), endAngle: .radians(a1 - .pi / 2), clockwise: true)
            ctx.stroke(seg, with: .color(Color(1, 0.9, 0.7, 0.75 * (1 - f))), style: StrokeStyle(lineWidth: CGFloat(1.4 * (1 - f) + 0.1), lineCap: .round))
        }
        let head = g.pt(t.sA, cr)
        var glow = ctx
        glow.addFilter(.blur(radius: 1.6))
        glow.fill(g.circ(2.6, head), with: .color(Color(1, 0.9, 0.65, 0.8)))
        ctx.fill(g.star(head, 2.6, waist: 0.15, rot: t.sA), with: .color(.white))
        ctx.fill(g.circ(0.8, head), with: .color(.white))
        h.fill(g.circ(2.6), with: .conicGradient(WG.gold, center: g.c))
        ctx.fill(g.circ(0.9), with: .color(Color(0.05, 0.08, 0.25)))
    }
}
