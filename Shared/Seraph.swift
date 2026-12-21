import SwiftUI

/// Seraph: champagne-gold case with an engraved feather garland, mother-of-pearl dial with a gloria of
/// gold rays, a winged halo, a bank of cloud, and feathered hands. 28,800 vph (8 beats a second).
enum SeraphFace {
    static let art = FaceArt(dial: dial, motion: motion, glass: glass)

    static let deepGold = Color(0.58, 0.43, 0.19)
    static let gold = Color(0.86, 0.7, 0.4)
    static let paleGold = Color(1, 0.93, 0.74)
    static func d(_ g: WG) -> CGFloat { g.r - 7 }

    // MARK: Feather

    struct Feather {
        var outline = Path(), rachis = Path(), barbs = Path(), down = Path()
        var base = CGPoint.zero, tip = CGPoint.zero
    }

    /// A feather grown from `base` in direction `a` (0 = up, clockwise), curling by `bend` radians toward the tip.
    /// `lead` is the share of the width on the leading (left) side; `vaneStart` leaves the quill bare at the base.
    static func feather(_ g: WG, base: CGPoint, a: Double, len: CGFloat, width: CGFloat, bend: Double,
                        lead: CGFloat = 0.38, vaneStart: Double = 0.06, splits: [Double] = [], round: Double = 0.8, seed: UInt64 = 1) -> Feather {
        let n = 44
        var spine: [CGPoint] = [], dirs: [Double] = []
        var p = base
        for k in 0...n {
            let f = Double(k) / Double(n)
            let dir = a + bend * pow(f, 1.6)
            spine.append(p); dirs.append(dir)
            p = CGPoint(x: p.x + CGFloat(sin(dir)) * len / CGFloat(n), y: p.y - CGFloat(cos(dir)) * len / CGFloat(n))
        }
        var rnd = Seeded(seed)
        func half(_ k: Int) -> CGFloat {
            let f = Double(k) / Double(n)
            guard f > vaneStart else { return 0 }
            let u = (f - vaneStart) / (1 - vaneStart)
            var s = pow(sin(.pi * pow(u, round)), 0.55)
            for sp in splits { s *= 1 - 0.22 * exp(-pow((f - sp) / 0.025, 2)) }
            return width * CGFloat(s)
        }
        var right: [CGPoint] = [], left: [CGPoint] = []
        for k in 0...n {
            let w = half(k)
            right.append(g.off(spine[k], dirs[k], w * (1 - lead)))
            left.append(g.off(spine[k], dirs[k], -w * lead))
        }
        var fe = Feather(base: base, tip: spine[n])
        fe.outline.move(to: spine[0])
        for q in right { fe.outline.addLine(to: q) }
        for q in left.reversed() { fe.outline.addLine(to: q) }
        fe.outline.closeSubpath()
        fe.rachis.move(to: spine[0]); for q in spine.dropFirst() { fe.rachis.addLine(to: q) }
        // Barbs sweep from the shaft toward the tip; a few are skipped to suggest the natural splits.
        let vk = Int(vaneStart * Double(n)) + 1
        for k in vk..<(n - 1) {
            for sub in 0..<2 {
                let jitter = rnd.next()
                if jitter < 0.06 { continue }
                let k2 = min(n, k + 3 + sub)
                let t = CGFloat(sub) * 0.5
                let from = CGPoint(x: spine[k].x + (spine[k + 1].x - spine[k].x) * t, y: spine[k].y + (spine[k + 1].y - spine[k].y) * t)
                fe.barbs.move(to: from); fe.barbs.addLine(to: right[k2])
                fe.barbs.move(to: from); fe.barbs.addLine(to: left[k2])
            }
        }
        // Down at the base of the vane
        for j in 0..<7 {
            let k = vk + j / 2
            let side: CGFloat = j % 2 == 0 ? 1 : -1
            let from = spine[min(n, k)]
            let dir = dirs[min(n, k)]
            let to = g.off(g.pt(dir, -width * 0.15, from), dir, side * width * (0.7 + 0.1 * CGFloat(j)))
            let ctl = g.off(g.pt(dir, width * 0.4, from), dir, side * width * 0.9)
            fe.down.move(to: from); fe.down.addQuadCurve(to: to, control: ctl)
        }
        return fe
    }

    // MARK: Dial

    static func dial(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let c = g.c, r = g.r, d = d(g)

        // Case and bezel garland
        g.drawCase(&ctx, WG.champagne)
        ctx.stroke(g.circ(r - 6.3), with: .color(deepGold.opacity(0.7)), lineWidth: 0.35)
        var leaves = Path()
        for i in 0..<56 {
            let a = Double(i) / 56 * 2 * .pi
            let o = g.pt(a, r - 3.7)
            let dir = a + .pi / 2 + 0.35
            let tip = g.pt(dir, 1.9, o), back = g.pt(dir, -1.9, o)
            leaves.move(to: back)
            leaves.addQuadCurve(to: tip, control: g.off(o, dir, 0.9))
            leaves.addQuadCurve(to: back, control: g.off(o, dir, -0.5))
        }
        ctx.fill(leaves, with: .color(paleGold.opacity(0.55)))
        ctx.stroke(leaves, with: .color(deepGold.opacity(0.75)), lineWidth: 0.18)

        // Mother-of-pearl
        let dialPath = g.circ(d)
        ctx.fill(g.circ(d + 0.8), with: .color(deepGold.opacity(0.6)))
        ctx.fill(dialPath, with: .radialGradient(Gradient(colors: [Color(1, 0.995, 0.975), Color(0.97, 0.95, 0.93), Color(0.88, 0.86, 0.85)]),
                                                 center: CGPoint(x: c.x, y: c.y - d * 0.1), startRadius: 0, endRadius: d))
        var mop = ctx
        mop.clip(to: dialPath)
        var sheen = mop
        sheen.addFilter(.blur(radius: 7))
        let blobs: [(CGFloat, CGFloat, CGFloat, Color)] = [
            (-0.45, -0.25, 0.55, Color(1, 0.8, 0.88, 0.45)), (0.5, 0.15, 0.6, Color(0.76, 0.86, 1, 0.45)),
            (-0.15, 0.55, 0.5, Color(0.8, 1, 0.9, 0.35)), (0.25, -0.55, 0.45, Color(1, 0.9, 0.7, 0.4)),
            (-0.7, 0.35, 0.35, Color(0.88, 0.8, 1, 0.35)), (0.7, -0.45, 0.3, Color(0.8, 1, 0.95, 0.3)),
        ]
        for (x, y, s, col) in blobs {
            sheen.fill(Path(ellipseIn: CGRect(x: c.x + x * d - s * d, y: c.y + y * d - s * d * 0.7, width: s * d * 2, height: s * d * 1.4)), with: .color(col))
        }
        var flames = mop
        flames.addFilter(.blur(radius: 1.2))
        var rnd = Seeded(7)
        for _ in 0..<18 {
            var p = Path()
            let y0 = c.y - d + CGFloat(rnd.next()) * d * 2, amp = CGFloat(2 + rnd.next() * 5), ph = rnd.next() * 6
            for k in 0...40 {
                let x = c.x - d + CGFloat(k) / 40 * d * 2
                let y = y0 + amp * CGFloat(sin(Double(k) / 40 * 5 + ph)) + CGFloat(k) * 0.25
                k == 0 ? p.move(to: CGPoint(x: x, y: y)) : p.addLine(to: CGPoint(x: x, y: y))
            }
            flames.stroke(p, with: .color(rnd.next() > 0.5 ? .white.opacity(0.5) : Color(1, 0.85, 0.9, 0.3)), lineWidth: CGFloat(0.6 + rnd.next() * 1.4))
        }

        // Gloria: alternating straight and flaming rays
        var straight = Path(), wavy = Path()
        for i in 0..<120 {
            let a = Double(i) / 120 * 2 * .pi
            if i % 2 == 0 {
                let w = 0.006
                straight.move(to: g.pt(a, d * 0.12)); straight.addLine(to: g.pt(a - w, d * 0.92)); straight.addLine(to: g.pt(a + w, d * 0.92)); straight.closeSubpath()
            } else {
                for k in 0...30 {
                    let f = Double(k) / 30
                    let q = g.pt(a + 0.012 * sin(f * 14), d * CGFloat(0.12 + f * 0.62))
                    k == 0 ? wavy.move(to: q) : wavy.addLine(to: q)
                }
            }
        }
        let fade = GraphicsContext.Shading.radialGradient(Gradient(colors: [gold.opacity(0.55), gold.opacity(0.18), gold.opacity(0)]),
                                                         center: c, startRadius: d * 0.1, endRadius: d * 0.95)
        mop.fill(straight, with: fade)
        mop.stroke(wavy, with: fade, lineWidth: 0.22)

        // Stars scattered in the heavens
        var srnd = Seeded(42)
        for _ in 0..<34 {
            let a = srnd.next() * 2 * .pi, l = CGFloat(0.2 + srnd.next() * 0.65) * d
            let p = g.pt(a, l)
            let s = CGFloat(0.35 + srnd.next() * 0.9)
            mop.fill(g.star(p, s, waist: 0.18, rot: 0), with: .color(gold.opacity(0.45 + srnd.next() * 0.45)))
        }

        // Clouds
        clouds(&mop, g, d)

        // Chapter ring: rails, minute track and pearls
        let rail = deepGold.opacity(0.65)
        ctx.stroke(g.circ(d - 1.6), with: .color(rail), lineWidth: 0.3)
        ctx.stroke(g.circ(d - 6.2), with: .color(rail), lineWidth: 0.3)
        var mins = Path()
        for i in 0..<60 where i % 5 != 0 { mins.addPath(g.ray(Double(i) / 60 * 2 * .pi, d - 1.6, d - 6.2)) }
        ctx.stroke(mins, with: .color(deepGold.opacity(0.6)), lineWidth: 0.22)
        for i in 0..<240 where i % 4 != 0 {
            ctx.fill(g.circ(0.12, g.pt(Double(i) / 240 * 2 * .pi, d - 3.9)), with: .color(deepGold.opacity(0.5)))
        }
        for i in 0..<12 {
            let p = g.pt(Double(i) / 12 * 2 * .pi, d - 3.9)
            pearl(&ctx, g, p, 1.25)
        }

        // Hour markers: sparkles, Roman numerals at the quarters
        for h in 0..<12 {
            let a = Double(h) / 12 * 2 * .pi
            if h % 3 == 0 {
                let s = h == 0 ? "XII" : h == 3 ? "III" : h == 6 ? "VI" : "IX"
                var t = shadowed(ctx, 0.25, radius: 0.4, x: 0.2, y: 0.4)
                t.draw(Text(s).font(.system(size: 8.2, weight: .regular, design: .serif)).tracking(-0.2).foregroundStyle(deepGold),
                       at: g.pt(a, d - 12.5))
            } else {
                let p = g.pt(a, d - 11)
                var t = shadowed(ctx, 0.3, radius: 0.5, x: 0.2, y: 0.5)
                t.fill(g.star(p, 2.9, waist: 0.16), with: .linearGradient(Gradient(colors: [paleGold, gold, deepGold]),
                                                                       startPoint: CGPoint(x: p.x - 2, y: p.y - 2), endPoint: CGPoint(x: p.x + 2, y: p.y + 2)))
                ctx.fill(g.star(p, 1.4, waist: 0.2, rot: .pi / 4), with: .color(.white.opacity(0.7)))
            }
        }

        // Winged halo
        wings(&ctx, g, d)
        let hc = CGPoint(x: c.x, y: c.y - d * 0.43), hr = d * 0.105
        var glow = ctx
        glow.addFilter(.blur(radius: 3))
        glow.stroke(g.circ(hr * 1.05, hc), with: .color(Color(1, 0.86, 0.5, 0.75)), lineWidth: 2.4)
        glow.fill(g.circ(hr * 2.2, hc), with: .radialGradient(Gradient(colors: [Color(1, 0.95, 0.75, 0.5), Color(1, 0.95, 0.75, 0)]),
                                                              center: hc, startRadius: hr * 1.05, endRadius: hr * 2.2))
        var hrays = Path()
        for i in 0..<36 { hrays.addPath(g.ray(Double(i) / 36 * 2 * .pi, hr * 1.25, hr * (i % 2 == 0 ? 1.9 : 1.55), hc)) }
        ctx.stroke(hrays, with: .color(gold.opacity(0.6)), lineWidth: 0.18)
        var hs = shadowed(ctx, 0.3, radius: 0.6, x: 0.2, y: 0.6)
        hs.stroke(g.circ(hr, hc), with: .conicGradient(WG.champagne, center: hc, angle: .degrees(30)), lineWidth: 1.25)
        ctx.stroke(g.circ(hr + 0.55, hc), with: .color(.white.opacity(0.75)), lineWidth: 0.18)
        ctx.stroke(g.circ(hr - 0.6, hc), with: .color(deepGold.opacity(0.6)), lineWidth: 0.15)

        // Signature
        g.label(&ctx, "BRIM", size: 6.6, weight: .medium, design: .serif, tracking: 3.2, color: deepGold, at: CGPoint(x: c.x, y: c.y + d * 0.2))
        g.label(&ctx, "SERAPH", size: 3.1, weight: .regular, design: .serif, tracking: 2.2, color: deepGold.opacity(0.85), at: CGPoint(x: c.x, y: c.y + d * 0.275))
        g.label(&ctx, "ad astra per alas", size: 2.6, weight: .regular, design: .serif, tracking: 0.3, italic: true,
                color: deepGold.opacity(0.7), at: CGPoint(x: c.x, y: c.y - d * 0.25))
    }

    static func pearl(_ ctx: inout GraphicsContext, _ g: WG, _ p: CGPoint, _ rad: CGFloat) {
        var s = shadowed(ctx, 0.25, radius: 0.3, x: 0.15, y: 0.3)
        s.fill(g.circ(rad, p), with: .radialGradient(Gradient(colors: [.white, Color(0.96, 0.93, 0.92), Color(0.78, 0.74, 0.76)]),
                                                     center: CGPoint(x: p.x - rad * 0.35, y: p.y - rad * 0.35), startRadius: 0, endRadius: rad * 1.5))
        ctx.stroke(g.circ(rad, p), with: .color(gold.opacity(0.8)), lineWidth: 0.15)
    }

    static func clouds(_ ctx: inout GraphicsContext, _ g: WG, _ d: CGFloat) {
        let c = g.c
        var bank = ctx
        bank.clip(to: g.circ(d - 6.4))
        bank.addFilter(.blur(radius: 0.3))
        var rnd = Seeded(99)
        // Back to front: each row lower and fuller, each puff shaded as a sphere of vapour.
        let rows: [(y: CGFloat, from: CGFloat, step: CGFloat, size: CGFloat)] = [
            (0.5, -0.92, 0.155, 0.13), (0.6, -0.86, 0.2, 0.17), (0.74, -0.8, 0.24, 0.21), (0.92, -0.75, 0.3, 0.27),
        ]
        for (ri, row) in rows.enumerated() {
            var x = row.from
            var puffs: [(CGPoint, CGFloat)] = []
            while x <= -row.from + 0.01 {
                let jy = CGFloat(rnd.next() - 0.5) * 0.05, js = CGFloat(0.85 + rnd.next() * 0.3)
                puffs.append((CGPoint(x: c.x + x * d, y: c.y + (row.y + jy) * d), row.size * js * d))
                x += row.step
            }
            if ri == 0 {
                var rim = bank
                rim.addFilter(.blur(radius: 0.5))
                for (p, s) in puffs { rim.fill(g.circ(s, CGPoint(x: p.x, y: p.y - 0.7)), with: .color(Color(0.96, 0.8, 0.5))) }
            }
            var under = bank
            under.addFilter(.shadow(color: Color(0.4, 0.42, 0.6, 0.3), radius: 2.2, y: 1.2))
            for (p, s) in puffs { under.fill(g.circ(s, p), with: .color(Color(0.86, 0.88, 0.95))) }
            for (p, s) in puffs {
                bank.fill(g.circ(s, p), with: .radialGradient(Gradient(colors: [.white, Color(0.97, 0.97, 1), Color(0.86, 0.87, 0.95), Color(0.78, 0.79, 0.9)]),
                                                              center: CGPoint(x: p.x - s * 0.35, y: p.y - s * 0.45), startRadius: 0, endRadius: s * 1.45))
            }
            // Warm light catching the tops
            var lit = bank
            lit.addFilter(.blur(radius: 0.8))
            for (p, s) in puffs {
                lit.fill(g.circ(s * 0.45, CGPoint(x: p.x - s * 0.3, y: p.y - s * 0.45)), with: .color(Color(1, 0.98, 0.92, 0.85)))
            }
        }
    }

    static func wings(_ ctx: inout GraphicsContext, _ g: WG, _ d: CGFloat) {
        let hy = g.c.y - d * 0.43
        let fill = GraphicsContext.Shading.color(.white)
        for s in [-1.0, 1.0] {
            let root = CGPoint(x: g.c.x + CGFloat(s) * d * 0.07, y: hy + d * 0.04)
            var layer: [Feather] = []
            // Primaries: long flight feathers fanned upward and out
            for i in 0..<9 {
                let a = s * (0.42 + Double(i) * 0.12)
                let base = g.pt(s * 1.35, d * 0.025 * CGFloat(i), root)
                let len = d * (0.36 + 0.08 * CGFloat(sin(Double(i) / 8 * .pi * 0.9 + 0.3)))
                layer.append(feather(g, base: base, a: a, len: len, width: len * 0.15, bend: -s * 0.35,
                                     lead: 0.32, vaneStart: 0.04, splits: [0.45 + 0.04 * Double(i % 3)], round: 0.75, seed: UInt64(10 + i)))
            }
            // Secondaries
            var secondaries: [Feather] = []
            for j in 0..<7 {
                let a = s * (1.05 + Double(j) * 0.13)
                let base = g.pt(s * 1.5, d * 0.02 * CGFloat(j), root)
                let len = d * (0.24 - 0.01 * CGFloat(j))
                secondaries.append(feather(g, base: base, a: a, len: len, width: len * 0.2, bend: -s * 0.25,
                                           lead: 0.35, vaneStart: 0.03, splits: [0.55], round: 0.7, seed: UInt64(30 + j)))
            }
            // Coverts: short rounded feathers over the roots
            var coverts: [Feather] = []
            for j in 0..<8 {
                let a = s * (0.75 + Double(j) * 0.14)
                let base = g.pt(s * 1.4, d * 0.018 * CGFloat(j), root)
                let len = d * 0.125
                coverts.append(feather(g, base: base, a: a, len: len, width: len * 0.34, bend: -s * 0.15,
                                       lead: 0.45, vaneStart: 0.02, round: 0.6, seed: UInt64(50 + j)))
            }
            var marginals: [Feather] = []
            for j in 0..<6 {
                let a = s * (0.9 + Double(j) * 0.2)
                let base = g.pt(s * 1.3, d * 0.012 * CGFloat(j), root)
                marginals.append(feather(g, base: base, a: a, len: d * 0.06, width: d * 0.06 * 0.42, bend: 0, lead: 0.5, vaneStart: 0.01, round: 0.55, seed: UInt64(70 + j)))
            }
            for group in [layer, secondaries, coverts, marginals] {
                for f in group {
                    var sh = ctx
                    sh.addFilter(.shadow(color: Color(0.35, 0.3, 0.45, 0.28), radius: 0.9, x: 0, y: 0.5))
                    sh.fill(f.outline, with: .linearGradient(Gradient(colors: [Color(0.86, 0.87, 0.93), .white, Color(1, 0.99, 0.96)]),
                                                             startPoint: f.base, endPoint: f.tip))
                    ctx.stroke(f.barbs, with: .color(Color(0.5, 0.55, 0.7, 0.22)), lineWidth: 0.08)
                    ctx.stroke(f.rachis, with: .color(Color(0.82, 0.72, 0.5)), lineWidth: 0.22)
                    ctx.stroke(f.outline, with: .color(gold.opacity(0.55)), lineWidth: 0.12)
                }
            }
            _ = fill
        }
    }

    // MARK: Hands

    static func motion(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = d(g), t = WatchTime(date, beats: 8)
        let hour = feather(g, base: g.pt(t.hA, -d * 0.07), a: t.hA, len: d * 0.6, width: d * 0.1, bend: 0.16,
                           lead: 0.36, vaneStart: 0.2, splits: [0.62], round: 0.8, seed: 3)
        let minute = feather(g, base: g.pt(t.mA, -d * 0.09), a: t.mA, len: d * 0.92, width: d * 0.074, bend: 0.12,
                             lead: 0.36, vaneStart: 0.16, splits: [0.48, 0.74], round: 0.85, seed: 5)
        for f in [hour, minute] {
            var s = ctx
            s.addFilter(.shadow(color: Color(0.25, 0.18, 0.08, 0.45), radius: 1.6, x: 0.6, y: 1.8))
            s.fill(f.outline, with: .linearGradient(Gradient(colors: [Color(0.72, 0.53, 0.24), Color(0.98, 0.87, 0.6), Color(1, 0.95, 0.82)]),
                                                    startPoint: f.base, endPoint: f.tip))
            ctx.stroke(f.barbs, with: .color(Color(0.55, 0.38, 0.14, 0.5)), lineWidth: 0.1)
            ctx.stroke(f.down, with: .color(Color(0.98, 0.9, 0.7, 0.8)), lineWidth: 0.16)
            ctx.stroke(f.outline, with: .color(Color(0.5, 0.35, 0.12, 0.8)), lineWidth: 0.16)
            ctx.stroke(f.rachis, with: .color(Color(0.55, 0.4, 0.15)), style: StrokeStyle(lineWidth: 0.75, lineCap: .round))
            ctx.stroke(f.rachis, with: .color(Color(1, 0.96, 0.84)), style: StrokeStyle(lineWidth: 0.32, lineCap: .round))
        }
        // Seconds: a gold needle with a star at the tip and a little halo for a counterweight
        var s = shadowed(ctx, 0.35, radius: 1, x: 0.4, y: 1.2)
        let sa = t.sA
        s.stroke(g.ray(sa, -d * 0.12, d * 0.86), with: .color(Color(0.8, 0.62, 0.3)), lineWidth: 0.4)
        let tip = g.pt(sa, d * 0.88)
        s.fill(g.star(tip, 2.4, waist: 0.2, rot: sa), with: .color(Color(0.92, 0.76, 0.42)))
        ctx.fill(g.star(tip, 1, waist: 0.3, rot: sa + .pi / 4), with: .color(.white.opacity(0.85)))
        let halo = g.pt(sa, -d * 0.17)
        s.stroke(g.circ(2.3, halo), with: .color(Color(0.92, 0.76, 0.42)), lineWidth: 0.6)
        ctx.stroke(g.circ(2.65, halo), with: .color(.white.opacity(0.6)), lineWidth: 0.12)
        // Hub
        s.fill(g.circ(2.8), with: .conicGradient(WG.champagne, center: g.c))
        pearl(&ctx, g, g.c, 1.3)
    }

    static func glass(_ ctx: inout GraphicsContext, _ g: WG, _ date: Date) {
        let d = d(g)
        g.glare(&ctx, d, strength: 0.22)
        var v = ctx
        v.clip(to: g.circ(d))
        v.stroke(g.circ(d - 0.4), with: .color(Color(0.5, 0.38, 0.2, 0.18)), lineWidth: 0.9)
    }
}
