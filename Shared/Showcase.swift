import SwiftUI

// The full-screen presentation used by the screen saver and the in-app preview: the watch on its strap,
// lit like a catalogue photograph, with a quiet caption. Everything scales from the screen height.

enum Backdrop { case dark, heaven, night, paper }
enum Strap { case bracelet, leather, alligator, rubber, rivets }

struct ShowcaseStyle {
    var backdrop: Backdrop
    var base: Color
    var spot: Color
    var strap: Strap
    var strapColor: Color
    var stitch: Color
    var metal: Gradient
    var cabochon: Color? = nil
    var ink: Color = .white
    var spec: String
}

extension WatchFace {
    var showcase: ShowcaseStyle {
        switch self {
        case .calibre:
            ShowcaseStyle(backdrop: .dark, base: Color(0.025, 0.03, 0.045), spot: Color(0.13, 0.16, 0.22), strap: .bracelet, strapColor: .gray,
                          stitch: .clear, metal: WG.steel, spec: "Open heart · Power reserve · Calibre B-01, 21,600 vph")
        case .seraph:
            ShowcaseStyle(backdrop: .heaven, base: Color(0.9, 0.9, 0.94), spot: .white, strap: .alligator, strapColor: Color(0.96, 0.94, 0.9),
                          stitch: Color(0.86, 0.72, 0.45), metal: WG.champagne, cabochon: Color(0.97, 0.95, 0.94), ink: Color(0.38, 0.29, 0.14),
                          spec: "Mother-of-pearl · Feathered hands · Calibre B-07, 28,800 vph")
        case .tourbillon:
            ShowcaseStyle(backdrop: .dark, base: Color(0.035, 0.028, 0.026), spot: Color(0.2, 0.14, 0.12), strap: .alligator, strapColor: Color(0.07, 0.065, 0.065),
                          stitch: Color(0.85, 0.6, 0.5), metal: WG.rose, cabochon: Color(0.75, 0.2, 0.25),
                          spec: "Flying tourbillon · Openworked movement · Calibre B-12T, 28,800 vph")
        case .guilloche:
            ShowcaseStyle(backdrop: .dark, base: Color(0.04, 0.05, 0.075), spot: Color(0.18, 0.21, 0.28), strap: .alligator, strapColor: Color(0.06, 0.09, 0.2),
                          stitch: Color(0.75, 0.78, 0.85), metal: WG.platinum, cabochon: Color(0.15, 0.25, 0.7),
                          spec: "Clous de Paris · Blued pomme hands · Calibre B-03, 21,600 vph")
        case .nocturne:
            ShowcaseStyle(backdrop: .night, base: Color(0.008, 0.012, 0.04), spot: Color(0.06, 0.08, 0.2), strap: .alligator, strapColor: Color(0.03, 0.05, 0.14),
                          stitch: Color(0.85, 0.72, 0.45), metal: WG.platinum, cabochon: Color(0.1, 0.2, 0.75),
                          spec: "Aventurine · Southern star chart · Calibre B-09, 28,800 vph")
        case .moonphase:
            ShowcaseStyle(backdrop: .dark, base: Color(0.02, 0.05, 0.04), spot: Color(0.09, 0.2, 0.15), strap: .alligator, strapColor: Color(0.3, 0.17, 0.09),
                          stitch: Color(0.85, 0.7, 0.45), metal: WG.gold, spec: "Moon phase · Yellow gold · Calibre B-05, 21,600 vph")
        case .panda:
            ShowcaseStyle(backdrop: .dark, base: Color(0.035, 0.035, 0.04), spot: Color(0.19, 0.19, 0.21), strap: .bracelet, strapColor: .gray,
                          stitch: .clear, metal: WG.steel, spec: "Chronograph · 24-hour sub-dial · Calibre B-04C, 28,800 vph")
        case .diver:
            ShowcaseStyle(backdrop: .dark, base: Color(0.01, 0.04, 0.06), spot: Color(0.04, 0.17, 0.22), strap: .rubber, strapColor: Color(0.07, 0.075, 0.08),
                          stitch: .clear, metal: WG.steel, spec: "300 m · Unidirectional bezel · Calibre B-02D, 21,600 vph")
        case .pilot:
            ShowcaseStyle(backdrop: .dark, base: Color(0.04, 0.04, 0.03), spot: Color(0.18, 0.17, 0.13), strap: .rivets, strapColor: Color(0.33, 0.21, 0.12),
                          stitch: Color(0.9, 0.85, 0.75), metal: WG.gunmetal, spec: "Flieger · Matte dial · Calibre B-06P, 21,600 vph")
        case .bauhaus:
            ShowcaseStyle(backdrop: .paper, base: Color(0.91, 0.9, 0.87), spot: Color(0.97, 0.96, 0.94), strap: .leather, strapColor: Color(0.08, 0.08, 0.08),
                          stitch: Color(0.2, 0.2, 0.2), metal: WG.steel, ink: Color(0.12, 0.12, 0.12),
                          spec: "Quartz · Mineral glass · Calibre B-Q1, one beat a second")
        }
    }
}

struct ShowcaseView: View {
    let face: WatchFace
    var caption: Bool = true
    var body: some View {
        GeometryReader { geo in
            let W = geo.size.width, H = geo.size.height
            let D = min(H * 0.64, W * 0.56)
            let style = face.showcase
            ZStack {
                ShowcaseBackdrop(face: face, size: geo.size).equatable()
                ShowcaseAmbient(face: face).drawingGroup()
                ZStack {
                    StrapLayer(face: face, size: geo.size, diameter: D).equatable()
                    LiveFaceView(face: face).frame(width: D, height: D).drawingGroup()
                }
                .phaseAnimator([false, true]) { v, p in v.offset(x: p ? W * 0.012 : -W * 0.012) } animation: { _ in .easeInOut(duration: 53) }
                .phaseAnimator([false, true]) { v, p in v.offset(y: p ? H * 0.01 : -H * 0.012) } animation: { _ in .easeInOut(duration: 37) }
                if caption {
                    Caption(face: face, style: style, H: H)
                        .padding(.horizontal, W * 0.045).padding(.bottom, H * 0.06)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                }
            }
            .frame(width: W, height: H)
        }
        .ignoresSafeArea()
    }
}

private struct Caption: View {
    let face: WatchFace
    let style: ShowcaseStyle
    let H: CGFloat
    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: H * 0.006) {
                Text("BRIM").font(.system(size: H * 0.012, weight: .semibold)).tracking(H * 0.006).opacity(0.55)
                Text(face.title).font(.system(size: H * 0.052, weight: .light, design: .serif))
                Text(style.spec).font(.system(size: H * 0.0135, weight: .regular)).tracking(H * 0.0004).opacity(0.62)
            }
            Spacer()
            TimelineView(.everyMinute) { tl in
                Text(tl.date.formatted(.dateTime.weekday(.wide).day().month(.wide)).uppercased())
                    .font(.system(size: H * 0.012, weight: .medium)).tracking(H * 0.004).opacity(0.5)
            }
        }
        .foregroundStyle(style.ink)
    }
}

// MARK: - Backdrop (static)

struct ShowcaseBackdrop: View, Equatable {
    let face: WatchFace
    let size: CGSize
    var body: some View {
        Canvas { ctx, size in
            let s = face.showcase
            let W = size.width, H = size.height
            let full = Path(CGRect(origin: .zero, size: size))
            let c = CGPoint(x: W / 2, y: H * 0.46)
            switch s.backdrop {
            case .heaven:
                ctx.fill(full, with: .linearGradient(Gradient(stops: [
                    .init(color: Color(0.47, 0.6, 0.84), location: 0), .init(color: Color(0.72, 0.79, 0.92), location: 0.3),
                    .init(color: Color(0.97, 0.93, 0.9), location: 0.62), .init(color: Color(1, 0.88, 0.74), location: 1),
                ]), startPoint: .zero, endPoint: CGPoint(x: 0, y: H)))
                // Light pouring from above
                var rays = ctx
                rays.addFilter(.blur(radius: H * 0.012))
                let src = CGPoint(x: W * 0.5, y: -H * 0.25)
                for i in 0..<18 {
                    let a = -0.62 + Double(i) / 17 * 1.24
                    let w = 0.018 + 0.02 * abs(sin(Double(i) * 2.3))
                    var p = Path()
                    p.move(to: src)
                    p.addLine(to: CGPoint(x: src.x + CGFloat(sin(a - w)) * H * 1.6, y: src.y + CGFloat(cos(a - w)) * H * 1.6))
                    p.addLine(to: CGPoint(x: src.x + CGFloat(sin(a + w)) * H * 1.6, y: src.y + CGFloat(cos(a + w)) * H * 1.6))
                    p.closeSubpath()
                    rays.fill(p, with: .linearGradient(Gradient(colors: [Color(1, 0.98, 0.9, 0.38), Color(1, 0.97, 0.9, 0)]),
                                                       startPoint: src, endPoint: CGPoint(x: src.x, y: H * 0.95)))
                }
                ctx.fill(full, with: .radialGradient(Gradient(colors: [Color(1, 0.98, 0.9, 0.85), Color(1, 0.96, 0.88, 0)]),
                                                     center: c, startRadius: 0, endRadius: H * 0.62))
                // Cloud banks
                var clouds = ctx
                clouds.addFilter(.blur(radius: H * 0.022))
                var rnd = Seeded(5)
                for row in 0..<3 {
                    let y = H * (0.82 + CGFloat(row) * 0.09)
                    var x = -W * 0.1
                    while x < W * 1.1 {
                        let rad = H * CGFloat(0.09 + rnd.next() * 0.08 + Double(row) * 0.03)
                        let col = row == 0 ? Color(1, 0.93, 0.86, 0.9) : Color(1, 0.97, 0.94, 0.95)
                        clouds.fill(Path(ellipseIn: CGRect(x: x - rad, y: y - rad * 0.6, width: rad * 2, height: rad * 1.2)), with: .color(col))
                        x += rad * CGFloat(1.1 + rnd.next() * 0.5)
                    }
                }
                for (x, y, w) in [(0.08, 0.2, 0.22), (0.9, 0.16, 0.26), (0.95, 0.55, 0.18), (0.04, 0.6, 0.16)] as [(CGFloat, CGFloat, CGFloat)] {
                    clouds.fill(Path(ellipseIn: CGRect(x: W * x - H * w, y: H * y - H * w * 0.3, width: H * w * 2, height: H * w * 0.6)),
                                with: .color(.white.opacity(0.55)))
                }
            case .night:
                ctx.fill(full, with: .color(s.base))
                ctx.fill(full, with: .radialGradient(Gradient(colors: [s.spot, s.base.opacity(0)]), center: c, startRadius: 0, endRadius: H * 0.75))
                var neb = ctx
                neb.addFilter(.blur(radius: H * 0.06))
                neb.fill(Path(ellipseIn: CGRect(x: W * 0.62, y: -H * 0.1, width: W * 0.5, height: H * 0.5)), with: .color(Color(0.25, 0.15, 0.45, 0.25)))
                neb.fill(Path(ellipseIn: CGRect(x: -W * 0.1, y: H * 0.55, width: W * 0.45, height: H * 0.5)), with: .color(Color(0.08, 0.2, 0.4, 0.3)))
            case .paper:
                ctx.fill(full, with: .color(s.base))
                ctx.fill(full, with: .radialGradient(Gradient(colors: [s.spot, s.base]), center: c, startRadius: 0, endRadius: H * 0.8))
                ctx.fill(Path(ellipseIn: CGRect(x: W * 0.78, y: H * 0.12, width: H * 0.16, height: H * 0.16)), with: .color(Color(0.88, 0.2, 0.14, 0.9)))
                ctx.fill(Path(CGRect(x: W * 0.06, y: H * 0.18, width: H * 0.012, height: H * 0.3)), with: .color(Color(0.1, 0.1, 0.1, 0.85)))
                ctx.fill(Path(CGRect(x: W * 0.06, y: H * 0.18, width: H * 0.18, height: H * 0.012)), with: .color(Color(0.1, 0.1, 0.1, 0.85)))
                var tri = Path()
                tri.move(to: CGPoint(x: W * 0.86, y: H * 0.88)); tri.addLine(to: CGPoint(x: W * 0.96, y: H * 0.88)); tri.addLine(to: CGPoint(x: W * 0.91, y: H * 0.78))
                ctx.fill(tri, with: .color(Color(0.95, 0.75, 0.1, 0.9)))
            case .dark:
                ctx.fill(full, with: .color(s.base))
                ctx.fill(full, with: .radialGradient(Gradient(colors: [s.spot, s.base.opacity(0)]), center: CGPoint(x: c.x, y: c.y - H * 0.08),
                                                     startRadius: 0, endRadius: H * 0.72))
                // A soft surface the watch rests above
                ctx.fill(Path(ellipseIn: CGRect(x: W * 0.15, y: H * 0.72, width: W * 0.7, height: H * 0.5)),
                         with: .radialGradient(Gradient(colors: [s.spot.opacity(0.35), .clear]), center: CGPoint(x: W / 2, y: H * 0.97), startRadius: 0, endRadius: W * 0.35))
            }
            // Vignette
            ctx.fill(full, with: .radialGradient(Gradient(colors: [.clear, .black.opacity(s.backdrop == .heaven || s.backdrop == .paper ? 0.12 : 0.55)]),
                                                 center: c, startRadius: H * 0.45, endRadius: max(W, H) * 0.85))
        }
    }
}

// MARK: - Ambient motion: falling feathers and motes, twinkling stars, dust in the light

struct ShowcaseAmbient: View {
    let face: WatchFace
    var body: some View {
        if face.showcase.backdrop == .paper { Color.clear } else {
            TimelineView(.animation(minimumInterval: 1.0 / 24)) { tl in
                Canvas { ctx, size in draw(&ctx, size, tl.date.timeIntervalSinceReferenceDate) }
            }
        }
    }

    func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let W = size.width, H = size.height
        let g = WG(size)
        func hash(_ i: Int, _ k: Int) -> Double { var r = Seeded(UInt64(i * 7919 + k * 104_729 + 1)); return r.next() }
        switch face.showcase.backdrop {
        case .heaven:
            // Golden motes rising
            for i in 0..<70 {
                let speed = 0.008 + hash(i, 1) * 0.012
                let p = (t * speed + hash(i, 2)).truncatingRemainder(dividingBy: 1)
                let x = W * CGFloat(hash(i, 3)) + CGFloat(sin(t * 0.3 + Double(i))) * W * 0.01
                let y = H * CGFloat(1.05 - p * 1.1)
                let tw = 0.5 + 0.5 * sin(t * (1 + hash(i, 4) * 2) + Double(i))
                let rad = H * CGFloat(0.0012 + hash(i, 5) * 0.0025)
                ctx.fill(g.circ(rad * 3, CGPoint(x: x, y: y)), with: .radialGradient(Gradient(colors: [Color(1, 0.9, 0.6, 0.55 * tw), .clear]),
                                                                                    center: CGPoint(x: x, y: y), startRadius: 0, endRadius: rad * 3))
                ctx.fill(g.circ(rad * 0.6, CGPoint(x: x, y: y)), with: .color(Color(1, 0.97, 0.85, 0.9 * tw)))
            }
            // Feathers drifting down
            for i in 0..<4 {
                let period = 26.0 + Double(i) * 5
                let cyc = (t / period + Double(i) * 0.27)
                let p = cyc - floor(cyc), n = Int(floor(cyc))
                let lane = 0.1 + 0.8 * hash(i, n)
                let x = W * CGFloat(lane) + CGFloat(sin(t * 0.7 + Double(i) * 2)) * W * 0.035
                let y = H * CGFloat(-0.15 + p * 1.3)
                let a = 0.9 + 0.55 * sin(t * 0.9 + Double(i) * 1.7) + (hash(i, n + 9) > 0.5 ? .pi : 0)
                let len = H * CGFloat(0.07 + hash(i, n + 3) * 0.05)
                let f = SeraphFace.feather(g, base: CGPoint(x: x, y: y), a: a, len: len, width: len * 0.16, bend: 0.3,
                                           lead: 0.36, vaneStart: 0.14, splits: [0.5], round: 0.8, seed: UInt64(i + 1))
                var s = ctx
                s.addFilter(.shadow(color: Color(0.3, 0.3, 0.5, 0.18), radius: H * 0.004, y: H * 0.004))
                s.fill(f.outline, with: .linearGradient(Gradient(colors: [Color(0.9, 0.9, 0.95), .white]), startPoint: f.base, endPoint: f.tip))
                ctx.stroke(f.barbs, with: .color(Color(0.55, 0.6, 0.75, 0.25)), lineWidth: H * 0.0004)
                ctx.stroke(f.down, with: .color(.white.opacity(0.9)), lineWidth: H * 0.0006)
                ctx.stroke(f.rachis, with: .color(Color(0.85, 0.75, 0.55)), lineWidth: H * 0.0012)
            }
        case .night:
            for i in 0..<220 {
                let x = W * CGFloat(hash(i, 1)), y = H * CGFloat(hash(i, 2))
                let tw = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(t * (0.6 + hash(i, 3) * 2.4) + Double(i)), 3)
                let rad = H * CGFloat(0.0006 + pow(hash(i, 4), 4) * 0.0022)
                ctx.fill(g.circ(rad, CGPoint(x: x, y: y)), with: .color(Color(0.85, 0.9, 1, tw)))
                if hash(i, 4) > 0.94 {
                    ctx.fill(g.star(CGPoint(x: x, y: y), rad * 5, waist: 0.1), with: .color(Color(0.9, 0.93, 1, tw * 0.7)))
                }
            }
            // An occasional shooting star
            let cycle = 23.0, p = (t / cycle) - floor(t / cycle), n = Int(floor(t / cycle))
            if p < 0.06 {
                let f = p / 0.06
                let sx = W * CGFloat(0.1 + hash(n, 1) * 0.6), sy = H * CGFloat(0.05 + hash(n, 2) * 0.25)
                let ex = sx + W * 0.25, ey = sy + H * 0.12
                let hx = sx + (ex - sx) * CGFloat(f), hy = sy + (ey - sy) * CGFloat(f)
                var tail = Path(); tail.move(to: CGPoint(x: hx - (ex - sx) * 0.25, y: hy - (ey - sy) * 0.25)); tail.addLine(to: CGPoint(x: hx, y: hy))
                ctx.stroke(tail, with: .linearGradient(Gradient(colors: [.clear, Color(1, 0.95, 0.85, 0.9 * (1 - f))]),
                                                       startPoint: CGPoint(x: hx - (ex - sx) * 0.25, y: hy - (ey - sy) * 0.25), endPoint: CGPoint(x: hx, y: hy)),
                           lineWidth: H * 0.0015)
            }
        case .dark:
            let tint = face.showcase.spot
            for i in 0..<40 {
                let p = (t * (0.004 + hash(i, 1) * 0.006) + hash(i, 2)).truncatingRemainder(dividingBy: 1)
                let x = W * CGFloat(0.2 + hash(i, 3) * 0.6) + CGFloat(sin(t * 0.2 + Double(i))) * W * 0.02
                let y = H * CGFloat(1 - p)
                let rad = H * CGFloat(0.0008 + hash(i, 4) * 0.0015)
                let fade = sin(p * .pi)
                ctx.fill(g.circ(rad, CGPoint(x: x, y: y)), with: .color(tint.opacity(0.9 * fade)))
                ctx.fill(g.circ(rad * 0.5, CGPoint(x: x, y: y)), with: .color(.white.opacity(0.35 * fade)))
            }
        case .paper: break
        }
    }
}

// MARK: - Strap, lugs and crown (static)

struct StrapLayer: View, Equatable {
    let face: WatchFace
    let size: CGSize
    let diameter: CGFloat
    var body: some View {
        Canvas { ctx, size in
            let s = face.showcase
            let r = diameter / 2, c = CGPoint(x: size.width / 2, y: size.height / 2)
            let S = diameter * 0.5
            let g = WG(size)

            // Contact shadow of the whole watch
            var shadow = ctx
            shadow.addFilter(.blur(radius: diameter * 0.05))
            let dark = s.backdrop == .heaven || s.backdrop == .paper ? 0.28 : 0.75
            shadow.fill(Path(roundedRect: CGRect(x: c.x - S * 0.42, y: -size.height * 0.1, width: S * 0.84, height: size.height * 1.2), cornerRadius: S * 0.1)
                            .offsetBy(dx: diameter * 0.015, dy: diameter * 0.03), with: .color(.black.opacity(dark * 0.45)))
            shadow.fill(g.circ(r * 1.02, CGPoint(x: c.x + diameter * 0.02, y: c.y + diameter * 0.06)), with: .color(.black.opacity(dark)))

            for dir in [-1.0, 1.0] {
                let y0 = c.y + CGFloat(dir) * r * 0.82
                let y1 = dir < 0 ? -size.height * 0.05 : size.height * 1.05
                strap(&ctx, g, s, centerX: c.x, from: y0, to: y1, width: S, dir: CGFloat(dir), scale: diameter)
            }
            // Lugs: curved horns growing out of the case
            let lw = S * 0.12
            for dir in [-1.0, 1.0] {
                for side in [-1.0, 1.0] {
                    let sd = CGFloat(side), dd = CGFloat(dir)
                    let x0 = c.x + sd * S / 2
                    let yIn = c.y + dd * r * 0.6, yOut = c.y + dd * r * 1.17
                    var lug = Path()
                    lug.move(to: CGPoint(x: x0, y: yIn))
                    lug.addLine(to: CGPoint(x: x0, y: yOut - dd * lw * 0.4))
                    lug.addQuadCurve(to: CGPoint(x: x0 + sd * lw * 0.55, y: yOut), control: CGPoint(x: x0, y: yOut))
                    lug.addQuadCurve(to: CGPoint(x: x0 + sd * lw * 1.1, y: yOut - dd * lw * 0.35), control: CGPoint(x: x0 + sd * lw * 1.1, y: yOut))
                    lug.addCurve(to: CGPoint(x: x0 + sd * lw * 2.6, y: yIn), control1: CGPoint(x: x0 + sd * lw * 1.15, y: c.y + dd * r * 0.98),
                                 control2: CGPoint(x: x0 + sd * lw * 1.9, y: c.y + dd * r * 0.8))
                    lug.closeSubpath()
                    var ls = ctx
                    ls.addFilter(.shadow(color: .black.opacity(0.4), radius: diameter * 0.008, y: diameter * 0.006))
                    ls.fill(lug, with: .linearGradient(s.metal, startPoint: CGPoint(x: x0, y: 0), endPoint: CGPoint(x: x0 + sd * lw * 1.4, y: 0)))
                    var hl = Path()
                    hl.move(to: CGPoint(x: x0 + sd * lw * 0.45, y: yIn)); hl.addLine(to: CGPoint(x: x0 + sd * lw * 0.45, y: yOut - dd * lw * 0.3))
                    ctx.stroke(hl, with: .color(.white.opacity(0.45)), lineWidth: diameter * 0.003)
                    ctx.stroke(lug, with: .color(.black.opacity(0.25)), lineWidth: diameter * 0.001)
                }
            }
            // Crown at 3
            let cw = diameter * 0.06, ch = diameter * 0.13
            let crown = CGRect(x: c.x + r * 0.95, y: c.y - ch / 2, width: cw, height: ch)
            var cs = ctx
            cs.addFilter(.shadow(color: .black.opacity(0.5), radius: diameter * 0.006, y: diameter * 0.005))
            cs.fill(Path(roundedRect: CGRect(x: c.x + r * 0.9, y: c.y - ch * 0.22, width: cw * 0.8, height: ch * 0.44), cornerRadius: ch * 0.05),
                    with: .linearGradient(s.metal, startPoint: CGPoint(x: 0, y: c.y - ch * 0.22), endPoint: CGPoint(x: 0, y: c.y + ch * 0.22)))
            cs.fill(Path(roundedRect: crown, cornerRadius: cw * 0.22),
                    with: .linearGradient(s.metal, startPoint: CGPoint(x: 0, y: crown.minY), endPoint: CGPoint(x: 0, y: crown.maxY)))
            var knurl = Path()
            var y = crown.minY + ch * 0.06
            while y < crown.maxY - ch * 0.04 { knurl.move(to: CGPoint(x: crown.minX + cw * 0.15, y: y)); knurl.addLine(to: CGPoint(x: crown.maxX, y: y)); y += ch * 0.045 }
            ctx.stroke(knurl, with: .color(.black.opacity(0.3)), lineWidth: diameter * 0.0015)
            if let cab = s.cabochon {
                let p = CGPoint(x: crown.maxX - cw * 0.05, y: crown.midY), cr = ch * 0.22
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - cr * 0.45, y: p.y - cr, width: cr * 0.9, height: cr * 2)),
                         with: .radialGradient(Gradient(colors: [.white, cab, cab.opacity(0.7)]), center: CGPoint(x: p.x, y: p.y - cr * 0.4), startRadius: 0, endRadius: cr * 1.4))
            }
        }
    }

    func strap(_ ctx: inout GraphicsContext, _ g: WG, _ s: ShowcaseStyle, centerX x: CGFloat, from y0: CGFloat, to y1: CGFloat,
               width S: CGFloat, dir: CGFloat, scale D: CGFloat) {
        let far = S * 0.9
        var body = Path()
        body.move(to: CGPoint(x: x - S / 2, y: y0)); body.addLine(to: CGPoint(x: x + S / 2, y: y0))
        body.addLine(to: CGPoint(x: x + far / 2, y: y1)); body.addLine(to: CGPoint(x: x - far / 2, y: y1)); body.closeSubpath()
        let lo = min(y0, y1), hi = max(y0, y1)
        func halfW(_ y: CGFloat) -> CGFloat { let f = abs(y - y0) / abs(y1 - y0); return (S + (far - S) * f) / 2 }
        var clip = ctx
        clip.clip(to: body)
        let across = GraphicsContext.Shading.linearGradient(Gradient(colors: [.black.opacity(0.35), .clear, .white.opacity(0.06), .clear, .black.opacity(0.35)]),
                                                           startPoint: CGPoint(x: x - S / 2, y: 0), endPoint: CGPoint(x: x + S / 2, y: 0))
        switch s.strap {
        case .bracelet:
            clip.fill(body, with: .color(Color(0.1, 0.1, 0.11)))
            let L = S * 0.3
            var y = y0
            while (dir < 0 ? y > y1 - L : y < y1 + L) {
                let top = dir < 0 ? y - L : y
                let hw = halfW(y)
                let outerW = hw * 0.62
                for side in [-1.0, 1.0] {
                    let rx = side < 0 ? x - hw : x + hw - outerW
                    let rect = CGRect(x: rx + D * 0.002, y: top + D * 0.002, width: outerW - D * 0.004, height: L - D * 0.004)
                    clip.fill(Path(roundedRect: rect, cornerRadius: D * 0.004),
                              with: .linearGradient(Gradient(colors: [Color(white: 0.55), Color(white: 0.82), Color(white: 0.6)]),
                                                    startPoint: CGPoint(x: rect.minX, y: 0), endPoint: CGPoint(x: rect.maxX, y: 0)))
                    var brush = Path()
                    var by = rect.minY + D * 0.002
                    while by < rect.maxY { brush.move(to: CGPoint(x: rect.minX, y: by)); brush.addLine(to: CGPoint(x: rect.maxX, y: by)); by += D * 0.0025 }
                    clip.stroke(brush, with: .color(.white.opacity(0.08)), lineWidth: D * 0.0007)
                }
                let mid = CGRect(x: x - hw + outerW + D * 0.002, y: top + D * 0.002, width: 2 * hw - 2 * outerW - D * 0.004, height: L - D * 0.004)
                let midShift = (dir < 0 ? -L / 2 : L / 2)
                let midRect = mid.offsetBy(dx: 0, dy: midShift * 0)
                clip.fill(Path(roundedRect: midRect, cornerRadius: D * 0.006),
                          with: .linearGradient(Gradient(colors: [Color(white: 0.95), Color(white: 0.55), Color(white: 0.9), Color(white: 0.5)]),
                                                startPoint: CGPoint(x: midRect.minX, y: midRect.minY), endPoint: CGPoint(x: midRect.maxX, y: midRect.maxY)))
                y += dir * L
            }
        case .rubber:
            clip.fill(body, with: .color(s.strapColor))
            var ribs = Path(), shine = Path()
            var y = lo
            while y < hi {
                ribs.move(to: CGPoint(x: x - S, y: y)); ribs.addLine(to: CGPoint(x: x + S, y: y))
                shine.move(to: CGPoint(x: x - S, y: y + D * 0.003)); shine.addLine(to: CGPoint(x: x + S, y: y + D * 0.003))
                y += S * 0.075
            }
            clip.stroke(ribs, with: .color(.black.opacity(0.6)), lineWidth: D * 0.004)
            clip.stroke(shine, with: .color(.white.opacity(0.07)), lineWidth: D * 0.002)
            clip.fill(Path(CGRect(x: x - S * 0.12, y: lo, width: S * 0.24, height: hi - lo)), with: .color(.black.opacity(0.25)))
        case .leather, .rivets, .alligator:
            clip.fill(body, with: .color(s.strapColor))
            if s.strap == .alligator {
                var rnd = Seeded(UInt64(dir > 0 ? 3 : 4))
                var y = y0
                while (dir < 0 ? y > y1 : y < y1) {
                    let hgt = S * CGFloat(0.085 + rnd.next() * 0.04) * (1 + abs(y - y0) / D * 0.2)
                    let top = dir < 0 ? y - hgt : y
                    let hw = halfW(y)
                    let cols: [CGFloat] = [-1, -0.8, -0.58, -0.3, 0.02, 0.32, 0.6, 0.81, 1]
                    for k in 0..<(cols.count - 1) {
                        let jx = CGFloat(rnd.next() - 0.5) * S * 0.05
                        let x0 = x + cols[k] * hw + (k == 0 ? 0 : jx), x1 = x + cols[k + 1] * hw
                        let rect = CGRect(x: x0 + D * 0.003, y: top + D * 0.003, width: x1 - x0 - D * 0.006, height: hgt - D * 0.006)
                        guard rect.width > 0 else { continue }
                        let scale = Path(roundedRect: rect, cornerRadius: min(rect.width, rect.height) * 0.35)
                        clip.fill(scale, with: .linearGradient(Gradient(colors: [.white.opacity(0.1), .clear, .black.opacity(0.12)]),
                                                               startPoint: CGPoint(x: rect.minX, y: rect.minY), endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
                        clip.stroke(scale, with: .color(.black.opacity(0.2)), lineWidth: D * 0.0014)
                    }
                    y += dir * hgt
                }
            } else {
                var rnd = Seeded(11)
                var grain = Path()
                for _ in 0..<900 {
                    let gy = lo + CGFloat(rnd.next()) * (hi - lo), gx = x + CGFloat(rnd.next() - 0.5) * S
                    grain.addPath(g.circ(D * 0.0012, CGPoint(x: gx, y: gy)))
                }
                clip.fill(grain, with: .color(.black.opacity(0.18)))
            }
            clip.fill(body, with: across)
            // Stitching along both edges
            for side in [-1.0, 1.0] {
                var st = Path()
                st.move(to: CGPoint(x: x + CGFloat(side) * (S / 2 - S * 0.08), y: y0))
                st.addLine(to: CGPoint(x: x + CGFloat(side) * (far / 2 - S * 0.08), y: y1))
                clip.stroke(st, with: .color(s.stitch.opacity(0.9)), style: StrokeStyle(lineWidth: D * 0.0035, lineCap: .round, dash: [D * 0.014, D * 0.01]))
            }
            if s.strap == .rivets {
                for side in [-1.0, 1.0] {
                    let p = CGPoint(x: x + CGFloat(side) * S * 0.26, y: y0 + dir * S * 0.28)
                    clip.fill(g.circ(S * 0.045, p), with: .radialGradient(s.metal, center: CGPoint(x: p.x - S * 0.01, y: p.y - S * 0.01), startRadius: 0, endRadius: S * 0.06))
                }
            }
        }
        // Edge bevel and the shadow where the strap meets the case
        clip.stroke(body, with: .color(.black.opacity(0.4)), lineWidth: D * 0.006)
        clip.fill(Path(CGRect(x: x - S, y: dir < 0 ? y0 - D * 0.06 : y0, width: 2 * S, height: D * 0.06)),
                  with: .linearGradient(Gradient(colors: [.black.opacity(0.45), .clear]), startPoint: CGPoint(x: 0, y: y0), endPoint: CGPoint(x: 0, y: y0 + dir * D * 0.06)))
    }
}
