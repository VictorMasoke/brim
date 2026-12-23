import SwiftUI

/// Seasonal themes. Each one recolours Brim's accent and adds a living layer behind the notch's content.
enum Theme: String, CaseIterable, Identifiable {
    case standard, christmas, newYear, easter, independence, africaDay
    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: "Classic"
        case .christmas: "Christmas"
        case .newYear: "New Year"
        case .easter: "Easter"
        case .independence: "Independence Day"
        case .africaDay: "Africa Day"
        }
    }

    var blurb: String {
        switch self {
        case .standard: "Warm orange on black, no decorations."
        case .christmas: "Falling snow and twinkling lights. 1–26 December."
        case .newYear: "Fireworks in gold. 27 December – 6 January."
        case .easter: "Pastel eggs and petals drifting up. Around Easter Sunday."
        case .independence: "Zimbabwe's colours, a waving ribbon and confetti. Around 18 April."
        case .africaDay: "A sunrise glow and a woven band in Africa's colours. Around 25 May."
        }
    }

    var greeting: String? {
        switch self {
        case .standard: nil
        case .christmas: "Merry Christmas"
        case .newYear: "Happy New Year"
        case .easter: "Happy Easter"
        case .independence: "Happy Independence Day, Zimbabwe"
        case .africaDay: "Happy Africa Day"
        }
    }

    /// The main accent used across Brim.
    var accent: Color {
        switch self {
        case .standard: Color(1, 0.55, 0.16)
        case .christmas: Color(0.96, 0.33, 0.33)
        case .newYear: Color(0.98, 0.8, 0.38)
        case .easter: Color(0.75, 0.66, 1)
        case .independence: Color(1, 0.82, 0)
        case .africaDay: Color(0.98, 0.65, 0.12)
        }
    }

    /// Colours for decorations, in order of importance.
    var palette: [Color] {
        switch self {
        case .standard: [accent]
        case .christmas: [Color(0.96, 0.33, 0.33), Color(0.22, 0.72, 0.45), Color(1, 0.82, 0.4), .white]
        case .newYear: [Color(0.98, 0.8, 0.38), Color(1, 0.93, 0.75), Color(0.95, 0.55, 0.35), Color(0.7, 0.8, 1)]
        case .easter: [Color(1, 0.72, 0.8), Color(0.75, 0.66, 1), Color(0.62, 0.9, 0.77), Color(1, 0.9, 0.6), Color(0.6, 0.82, 1)]
        case .independence: [Color(0.19, 0.62, 0.23), Color(1, 0.82, 0), Color(0.83, 0, 0), Color(0.08, 0.08, 0.08), .white]
        case .africaDay: [Color(0.98, 0.65, 0.12), Color(0.78, 0.06, 0.18), Color(0, 0.48, 0.24), Color(1, 0.84, 0.3)]
        }
    }

    /// The theme for a day when Brim chooses automatically.
    static func automatic(on date: Date = Date()) -> Theme {
        let cal = Calendar(identifier: .gregorian)
        let k = cal.dateComponents([.year, .month, .day], from: date)
        guard let y = k.year, let m = k.month, let d = k.day else { return .standard }
        if m == 12 && d <= 26 { return .christmas }
        if (m == 12 && d >= 27) || (m == 1 && d <= 6) { return .newYear }
        if m == 4 && (11...19).contains(d) { return .independence }
        if m == 5 && (22...26).contains(d) { return .africaDay }
        if let easter = easterSunday(y), let start = cal.date(byAdding: .day, value: -3, to: easter),
           let end = cal.date(byAdding: .day, value: 2, to: easter) {
            let day = cal.startOfDay(for: date)
            if day >= start && day <= end { return .easter }
        }
        return .standard
    }

    /// Western Easter Sunday (Anonymous Gregorian algorithm).
    static func easterSunday(_ y: Int) -> Date? {
        let a = y % 19, b = y / 100, c = y % 100, d = b / 4, e = b % 4
        let f = (b + 8) / 25, g = (b - f + 1) / 3, h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31, day = (h + l - 7 * m + 114) % 31 + 1
        return Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: month, day: day))
    }
}

// MARK: - Accent in the environment

private struct AccentKey: EnvironmentKey { static let defaultValue = Color(1, 0.55, 0.16) }
private struct ThemeKey: EnvironmentKey { static let defaultValue = Theme.standard }
extension EnvironmentValues {
    var brimAccent: Color { get { self[AccentKey.self] } set { self[AccentKey.self] = newValue } }
    var brimTheme: Theme { get { self[ThemeKey.self] } set { self[ThemeKey.self] = newValue } }
}

// MARK: - The living layer

/// Decorations drawn behind the notch's content. Runs only while the notch is open.
struct ThemeLayer: View {
    let theme: Theme
    var body: some View {
        if theme != .standard {
            TimelineView(.animation(minimumInterval: 1.0 / 24)) { tl in
                Canvas { ctx, size in
                    let t = tl.date.timeIntervalSinceReferenceDate
                    switch theme {
                    case .christmas: Self.snow(&ctx, size, t, theme)
                    case .newYear: Self.fireworks(&ctx, size, t, theme)
                    case .easter: Self.spring(&ctx, size, t, theme)
                    case .independence: Self.flag(&ctx, size, t, theme)
                    case .africaDay: Self.sunrise(&ctx, size, t, theme)
                    case .standard: break
                    }
                }
            }
            .allowsHitTesting(false)
            .transition(.opacity)
        }
    }

    private static func rand(_ i: Int, _ salt: Int) -> Double {
        var x = UInt64(truncatingIfNeeded: i &* 7919 &+ salt &* 104_729 &+ 1)
        x ^= x << 13; x ^= x >> 7; x ^= x << 17
        return Double(x % 10_000) / 10_000
    }

    // Snow drifting down with a gentle sway, and a string of lights along the top.
    static func snow(_ ctx: inout GraphicsContext, _ s: CGSize, _ t: Double, _ th: Theme) {
        for i in 0..<70 {
            let depth = 0.35 + rand(i, 1) * 0.65
            let speed = 9 + depth * 20
            let y = (rand(i, 2) * (s.height + 20) + t * speed).truncatingRemainder(dividingBy: s.height + 20) - 10
            let x = rand(i, 3) * s.width + sin(t * (0.4 + rand(i, 4)) + Double(i)) * 10 * depth
            let r = 0.8 + depth * 1.9
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                     with: .color(.white.opacity(0.18 + depth * 0.45)))
        }
        // Fairy lights on a soft wire.
        let n = 26
        var wire = Path()
        for k in 0...n {
            let x = s.width * Double(k) / Double(n), y = 3 + sin(Double(k) * 0.9) * 1.6
            k == 0 ? wire.move(to: CGPoint(x: x, y: y)) : wire.addLine(to: CGPoint(x: x, y: y))
        }
        ctx.stroke(wire, with: .color(.white.opacity(0.12)), lineWidth: 0.6)
        var bulbs: [(CGPoint, Color, Double)] = []
        for k in 0..<n {
            let x = s.width * (Double(k) + 0.5) / Double(n), y = 4.5 + sin((Double(k) + 0.5) * 0.9) * 1.6
            let tw = 0.45 + 0.55 * (0.5 + 0.5 * sin(t * (1.3 + rand(k, 9)) + Double(k) * 1.7))
            bulbs.append((CGPoint(x: x, y: y), th.palette[k % 3], tw))
        }
        // All the glows in one blurred layer, then the bulbs on top.
        ctx.drawLayer { layer in
            layer.addFilter(.blur(radius: 4))
            for (p, c, tw) in bulbs { layer.fill(Path(ellipseIn: CGRect(x: p.x - 5, y: p.y - 5, width: 10, height: 10)), with: .color(c.opacity(0.55 * tw))) }
        }
        for (p, c, tw) in bulbs {
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - 1.8, y: p.y - 1.8, width: 3.6, height: 3.6)), with: .color(c.opacity(0.6 + 0.4 * tw)))
        }
    }

    // Bursts that bloom, fall a little and fade, one after another.
    static func fireworks(_ ctx: inout GraphicsContext, _ s: CGSize, _ t: Double, _ th: Theme) {
        let period = 2.4
        for lane in 0..<4 {
            let local = t + Double(lane) * 0.61
            let cycle = Int(local / period), age = local.truncatingRemainder(dividingBy: period) / period
            let cx = (0.1 + rand(cycle * 4 + lane, 11) * 0.8) * s.width
            let cy = (0.25 + rand(cycle * 4 + lane, 12) * 0.4) * s.height
            let c = th.palette[(cycle + lane) % th.palette.count]
            let reach = (30 + rand(cycle, 13) * 30) * (1 - pow(1 - age, 3))
            let fade = max(0, 1 - age * 1.15)
            ctx.fill(Path(ellipseIn: CGRect(x: cx - reach * 0.6, y: cy - reach * 0.6, width: reach * 1.2, height: reach * 1.2)),
                     with: .radialGradient(Gradient(colors: [c.opacity(0.08 * fade), .clear]), center: CGPoint(x: cx, y: cy), startRadius: 0, endRadius: reach * 0.6))
            for k in 0..<28 {
                let a = Double(k) / 28 * 2 * .pi + rand(cycle, 14)
                let rr = reach * (0.8 + 0.2 * rand(k, cycle))
                let x = cx + cos(a) * rr, y = cy + sin(a) * rr + age * age * 14
                let tail = CGPoint(x: cx + cos(a) * rr * 0.82, y: cy + sin(a) * rr * 0.82 + age * age * 12)
                var p = Path(); p.move(to: tail); p.addLine(to: CGPoint(x: x, y: y))
                ctx.stroke(p, with: .color(c.opacity(0.75 * fade)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
                ctx.fill(Path(ellipseIn: CGRect(x: x - 1, y: y - 1, width: 2, height: 2)), with: .color(.white.opacity(0.8 * fade)))
            }
        }
        for i in 0..<30 {
            let tw = 0.5 + 0.5 * sin(t * (2 + rand(i, 21) * 3) + Double(i))
            let x = rand(i, 22) * s.width, y = rand(i, 23) * s.height
            ctx.fill(Path(ellipseIn: CGRect(x: x - 0.7, y: y - 0.7, width: 1.4, height: 1.4)), with: .color(th.palette[1].opacity(0.5 * tw)))
        }
    }

    // Pastel eggs and petals rising slowly.
    static func spring(_ ctx: inout GraphicsContext, _ s: CGSize, _ t: Double, _ th: Theme) {
        for i in 0..<22 {
            let speed = 6 + rand(i, 31) * 8
            let y = s.height + 20 - (rand(i, 32) * (s.height + 40) + t * speed).truncatingRemainder(dividingBy: s.height + 40)
            let x = rand(i, 33) * s.width + sin(t * 0.5 + Double(i)) * 12
            let c = th.palette[i % th.palette.count]
            var e = ctx
            e.translateBy(x: x, y: y)
            e.rotate(by: .radians(sin(t * 0.7 + Double(i)) * 0.4))
            if i % 3 == 0 {
                let w = 7 + rand(i, 34) * 5, h = w * 1.3
                let egg = Path(ellipseIn: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
                e.fill(egg, with: .color(c.opacity(0.4)))
                var band = Path(); band.move(to: CGPoint(x: -w / 2, y: 0)); band.addLine(to: CGPoint(x: w / 2, y: 0))
                e.clip(to: egg)
                e.stroke(band, with: .color(.white.opacity(0.4)), lineWidth: 1.2)
            } else {
                let r = 3 + rand(i, 35) * 3
                var petal = Path()
                petal.move(to: CGPoint(x: 0, y: -r))
                petal.addQuadCurve(to: CGPoint(x: 0, y: r), control: CGPoint(x: r, y: 0))
                petal.addQuadCurve(to: CGPoint(x: 0, y: -r), control: CGPoint(x: -r, y: 0))
                e.fill(petal, with: .color(c.opacity(0.35)))
            }
        }
    }

    // Zimbabwe: a waving ribbon in the flag's stripe order along the bottom, and falling confetti.
    static func flag(_ ctx: inout GraphicsContext, _ s: CGSize, _ t: Double, _ th: Theme) {
        let stripes = [th.palette[0], th.palette[1], th.palette[2], th.palette[3], th.palette[2], th.palette[1], th.palette[0]]
        let band: CGFloat = 2.4, base = s.height - 10
        for (k, c) in stripes.enumerated() {
            var p = Path()
            let off = CGFloat(k) * band - CGFloat(stripes.count) * band / 2
            for x in stride(from: 0.0, through: Double(s.width), by: 6) {
                let y = base + off + sin(x / 60 + t * 1.4) * 4
                x == 0 ? p.move(to: CGPoint(x: x, y: y)) : p.addLine(to: CGPoint(x: x, y: y))
            }
            ctx.stroke(p, with: .color(c.opacity(c == th.palette[3] ? 0.7 : 0.45)), lineWidth: band)
        }
        for i in 0..<36 {
            let speed = 14 + rand(i, 41) * 18
            let y = (rand(i, 42) * (s.height + 20) + t * speed).truncatingRemainder(dividingBy: s.height + 20) - 10
            let x = rand(i, 43) * s.width + sin(t * 1.1 + Double(i)) * 8
            let c = th.palette[i % 4 == 3 ? 4 : i % 4]
            var e = ctx
            e.translateBy(x: x, y: y)
            e.rotate(by: .radians(t * (1 + rand(i, 44) * 3) + Double(i)))
            e.scaleBy(x: 1, y: abs(cos(t * 2 + Double(i))) + 0.2)
            e.fill(Path(CGRect(x: -2, y: -1.2, width: 4, height: 2.4)), with: .color(c.opacity(0.55)))
        }
    }

    // A warm glow rising behind the content and a woven band of triangles and diamonds.
    static func sunrise(_ ctx: inout GraphicsContext, _ s: CGSize, _ t: Double, _ th: Theme) {
        // A thin glowing horizon just above the woven band; the notch stays black.
        let breathe = 0.7 + 0.3 * sin(t * 0.6)
        let hy = s.height - 16
        var horizon = Path(); horizon.move(to: CGPoint(x: s.width * 0.08, y: hy)); horizon.addLine(to: CGPoint(x: s.width * 0.92, y: hy))
        var glow = ctx
        glow.addFilter(.blur(radius: 5))
        glow.stroke(horizon, with: .linearGradient(Gradient(colors: [.clear, th.palette[0].opacity(0.55 * breathe), th.palette[1].opacity(0.45 * breathe), .clear]),
                                                   startPoint: CGPoint(x: s.width * 0.08, y: hy), endPoint: CGPoint(x: s.width * 0.92, y: hy)), lineWidth: 3)
        ctx.stroke(horizon, with: .linearGradient(Gradient(colors: [.clear, th.palette[3].opacity(0.7), .clear]),
                                                  startPoint: CGPoint(x: s.width * 0.08, y: hy), endPoint: CGPoint(x: s.width * 0.92, y: hy)), lineWidth: 0.6)
        let h: CGFloat = 8, y0 = s.height - h - 3
        let w: CGFloat = 12
        let shift = (t * 6).truncatingRemainder(dividingBy: Double(w * 4))
        var i = 0
        var x = -Double(w * 4) + shift
        while x < Double(s.width) + Double(w) {
            let c = th.palette[i % 3]
            var tri = Path()
            if i % 2 == 0 {
                tri.move(to: CGPoint(x: x, y: y0 + h)); tri.addLine(to: CGPoint(x: x + w / 2, y: y0)); tri.addLine(to: CGPoint(x: x + w, y: y0 + h))
            } else {
                tri.move(to: CGPoint(x: x, y: y0)); tri.addLine(to: CGPoint(x: x + w / 2, y: y0 + h)); tri.addLine(to: CGPoint(x: x + w, y: y0))
            }
            tri.closeSubpath()
            ctx.fill(tri, with: .color(c.opacity(0.42)))
            if i % 4 == 1 {
                let dmd = Path { p in
                    p.move(to: CGPoint(x: x + w / 2, y: y0 + 1.5)); p.addLine(to: CGPoint(x: x + w / 2 + 2, y: y0 + h / 2))
                    p.addLine(to: CGPoint(x: x + w / 2, y: y0 + h - 1.5)); p.addLine(to: CGPoint(x: x + w / 2 - 2, y: y0 + h / 2)); p.closeSubpath()
                }
                ctx.fill(dmd, with: .color(th.palette[3].opacity(0.7)))
            }
            x += Double(w) / 2
            i += 1
        }
        for k in 0..<24 {
            let y = s.height - (rand(k, 51) * s.height + t * (4 + rand(k, 52) * 5)).truncatingRemainder(dividingBy: s.height)
            let xk = rand(k, 53) * s.width
            ctx.fill(Path(ellipseIn: CGRect(x: xk - 0.8, y: y - 0.8, width: 1.6, height: 1.6)), with: .color(th.palette[3].opacity(0.45)))
        }
    }
}
