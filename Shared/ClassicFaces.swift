import SwiftUI

// Bauhaus, Diver and Pilot, split into dial / motion / glass layers.

/// The hero watch used for the app icon and marketing stills.
struct MechanicalWatch: View {
    let date: Date
    var face: WatchFace = .perpetual
    var body: some View { WatchFaceView(face: face, date: date) }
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

