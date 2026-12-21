import SwiftUI

extension Color {
    static let watchAccent = Color(red: 1, green: 0.55, blue: 0.16)
    static let gilt = Color(red: 0.86, green: 0.71, blue: 0.43)
}

struct ClockPane: View {
    @ObservedObject var prefs: Prefs
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { ctx in
            HStack(spacing: 30) {
                WatchFaceView(face: prefs.watchFace, date: ctx.date)
                    .frame(width: 148, height: 148)
                    .contentShape(Circle())
                    .onTapGesture { withAnimation(.easeInOut(duration: 0.25)) { prefs.watchFace = prefs.watchFace.next } }
                    .help("Click to change the watch face")
                DigitalReadout(date: ctx.date, use24h: prefs.use24h, accent: prefs.watchFace.accent)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
        }
    }
}

struct DigitalReadout: View {
    let date: Date
    let use24h: Bool
    var accent: Color = .watchAccent
    var body: some View {
        let cal = Calendar.current
        let sec = cal.component(.second, from: date)
        let hm = use24h ? date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
                        : date.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute(.twoDigits))
        VStack(alignment: .leading, spacing: 4) {
            Text(date.formatted(.dateTime.weekday(.wide)).uppercased())
                .font(.system(size: 10, weight: .semibold)).tracking(2)
                .foregroundStyle(accent)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(hm).font(.system(size: 46, weight: .thin, design: .rounded).monospacedDigit())
                Text(String(format: "%02d", sec))
                    .font(.system(size: 16, weight: .regular, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.4))
                if !use24h {
                    Text(cal.component(.hour, from: date) < 12 ? "AM" : "PM")
                        .font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.4))
                }
            }
            Text(date.formatted(.dateTime.day().month(.wide).year()))
                .font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.6))
            Text("Week \(cal.component(.weekOfYear, from: date)) · Day \(cal.ordinality(of: .day, in: .year, for: date) ?? 0)")
                .font(.system(size: 11)).foregroundStyle(.white.opacity(0.35))
                .padding(.top, 2)
        }
    }
}

/// A mechanical watch: steel case, sunburst dial, power reserve, and an open-heart window at 6
/// showing the balance wheel (3 Hz), escape wheel and gear train. The seconds hand ticks 6×/s
/// like a 21,600 bph movement instead of sweeping like quartz-smooth.
struct MechanicalWatch: View {
    let date: Date

    var body: some View {
        Canvas { ctx, size in
            let r = min(size.width, size.height) / 2
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let t = date.timeIntervalSinceReferenceDate
            func pt(_ a: Double, _ l: CGFloat, from o: CGPoint) -> CGPoint {
                CGPoint(x: o.x + CGFloat(sin(a)) * l, y: o.y - CGFloat(cos(a)) * l)
            }
            func pt(_ a: Double, _ l: CGFloat) -> CGPoint { pt(a, l, from: c) }
            func circ(_ rad: CGFloat, at o: CGPoint) -> Path { Path(ellipseIn: CGRect(x: o.x - rad, y: o.y - rad, width: rad * 2, height: rad * 2)) }
            func circ(_ rad: CGFloat) -> Path { circ(rad, at: c) }
            func gear(at o: CGPoint, radius: CGFloat, teeth: Int, angle: Double, depth: CGFloat) -> Path {
                var p = Path()
                for i in 0..<(teeth * 2) {
                    let a = angle + Double(i) / Double(teeth * 2) * 2 * .pi
                    let q = pt(a, i % 2 == 0 ? radius : radius - depth, from: o)
                    i == 0 ? p.move(to: q) : p.addLine(to: q)
                }
                p.closeSubpath()
                return p
            }
            let steel = Gradient(colors: [Color(white: 0.92), Color(white: 0.4), Color(white: 0.8), Color(white: 0.3),
                                          Color(white: 0.75), Color(white: 0.45), Color(white: 0.92)])

            // Case, bezel and rehaut
            var cased = ctx
            cased.addFilter(.shadow(color: .black.opacity(0.7), radius: 6, y: 3))
            cased.fill(circ(r - 1), with: .conicGradient(steel, center: c, angle: .degrees(-20)))
            ctx.stroke(circ(r - 4.5), with: .color(.black.opacity(0.55)), lineWidth: 1)
            ctx.fill(circ(r - 5), with: .color(Color(white: 0.07)))
            let d = r - 8 // dial radius
            ctx.fill(circ(d), with: .radialGradient(Gradient(colors: [Color(red: 0.14, green: 0.18, blue: 0.24),
                                                                      Color(red: 0.04, green: 0.05, blue: 0.08)]),
                                                    center: CGPoint(x: c.x, y: c.y - d * 0.25), startRadius: 0, endRadius: d * 1.15))
            var rays = Path()
            for i in 0..<160 { let a = Double(i) / 160 * 2 * .pi; rays.move(to: pt(a, d * 0.06)); rays.addLine(to: pt(a, d)) }
            ctx.stroke(rays, with: .color(.white.opacity(0.03)), lineWidth: 0.6)

            // Chapter ring: minute track
            for i in 0..<60 where i % 5 != 0 {
                let a = Double(i) / 60 * 2 * .pi
                var p = Path(); p.move(to: pt(a, d - 2)); p.addLine(to: pt(a, d - 5))
                ctx.stroke(p, with: .color(.white.opacity(0.35)), lineWidth: 0.7)
            }
            // Applied indices (6 is left open for the balance window, 3 holds the date)
            for h in 0..<12 where h != 6 {
                let a = Double(h) / 12 * 2 * .pi
                let len: CGFloat = h % 3 == 0 ? d * 0.17 : d * 0.12
                let offsets: [CGFloat] = h == 0 ? [-2.6, 2.6] : [0]
                for off in offsets {
                    let perp = CGPoint(x: CGFloat(cos(a)) * off, y: CGFloat(sin(a)) * off)
                    var p = Path()
                    let o = pt(a, d - 4), i = pt(a, d - 4 - len)
                    p.move(to: CGPoint(x: o.x + perp.x, y: o.y + perp.y)); p.addLine(to: CGPoint(x: i.x + perp.x, y: i.y + perp.y))
                    if h == 3 { continue }
                    ctx.stroke(p, with: .color(Color(white: 0.25)), style: StrokeStyle(lineWidth: 3.6, lineCap: .butt))
                    ctx.stroke(p, with: .color(Color(white: 0.93)), style: StrokeStyle(lineWidth: 2.2, lineCap: .butt))
                }
            }
            // Date window at 3
            let day = Calendar.current.component(.day, from: date)
            let dw = CGRect(x: c.x + d - 27, y: c.y - 6.5, width: 17, height: 13)
            ctx.fill(Path(roundedRect: dw.insetBy(dx: -1.2, dy: -1.2), cornerRadius: 2.5), with: .color(Color(white: 0.6)))
            ctx.fill(Path(roundedRect: dw, cornerRadius: 2), with: .color(Color(white: 0.95)))
            ctx.draw(Text("\(day)").font(.system(size: 9, weight: .bold, design: .serif)).foregroundStyle(.black),
                     at: CGPoint(x: dw.midX, y: dw.midY))

            // Power reserve (top): drains through the day like an un-worn automatic
            let pr = CGPoint(x: c.x, y: c.y - d * 0.34)
            let prR = d * 0.2
            for i in 0...6 {
                let a = (-60 + Double(i) * 20) * .pi / 180
                var p = Path(); p.move(to: pt(a, prR, from: pr)); p.addLine(to: pt(a, prR - (i % 3 == 0 ? 4 : 2.5), from: pr))
                ctx.stroke(p, with: .color(i == 0 ? Color.watchAccent : .white.opacity(0.6)), lineWidth: 0.8)
            }
            let secsToday = date.timeIntervalSince(Calendar.current.startOfDay(for: date))
            let reserve = 1 - secsToday / 86400 * 0.75
            var prHand = Path(); prHand.move(to: pr); prHand.addLine(to: pt((-60 + 120 * reserve) * .pi / 180, prR - 1.5, from: pr))
            ctx.stroke(prHand, with: .color(.white.opacity(0.9)), style: StrokeStyle(lineWidth: 1, lineCap: .round))
            ctx.draw(Text("RESERVE").font(.system(size: 4.5, weight: .semibold)).tracking(0.8).foregroundStyle(.white.opacity(0.5)),
                     at: CGPoint(x: pr.x, y: pr.y + 4))
            ctx.draw(Text("BRIM").font(.system(size: 7.5, weight: .semibold, design: .serif)).tracking(2.5).foregroundStyle(.white.opacity(0.75)),
                     at: CGPoint(x: c.x, y: c.y - d * 0.11))

            // Open heart at 6
            let oc = CGPoint(x: c.x, y: c.y + d * 0.47), or = d * 0.27
            ctx.fill(circ(or + 2.2, at: oc), with: .conicGradient(steel, center: oc, angle: .degrees(40)))
            var heart = ctx
            heart.clip(to: circ(or, at: oc))
            heart.fill(circ(or, at: oc), with: .color(Color(red: 0.2, green: 0.17, blue: 0.13)))
            for i in 0..<5 { heart.stroke(circ(or * CGFloat(i + 1) / 5, at: CGPoint(x: oc.x - or * 0.3, y: oc.y - or * 0.2)),
                                          with: .color(.white.opacity(0.04)), lineWidth: 1.4) } // perlage
            let tick = floor(t * 6) / 6
            // Gear train: spoked wheels so they read as wheels, not blobs
            let plate = Color(red: 0.2, green: 0.17, blue: 0.13)
            func wheel(at o: CGPoint, radius: CGFloat, teeth: Int, angle: Double, color: Color) {
                heart.fill(gear(at: o, radius: radius, teeth: teeth, angle: angle, depth: radius * 0.14), with: .color(color))
                heart.fill(circ(radius * 0.72, at: o), with: .color(plate))
                var sp = Path()
                for k in 0..<5 { let a = angle + Double(k) * 2 * .pi / 5; sp.move(to: o); sp.addLine(to: pt(a, radius * 0.75, from: o)) }
                heart.stroke(sp, with: .color(color), lineWidth: max(radius * 0.13, 1))
                heart.fill(circ(radius * 0.2, at: o), with: .color(color))
                heart.fill(circ(radius * 0.08, at: o), with: .color(Color(red: 0.75, green: 0.08, blue: 0.2)))
            }
            wheel(at: pt(.pi * 0.78, or * 0.66, from: oc), radius: or * 0.5, teeth: 16, angle: t * 0.35, color: Color.gilt.opacity(0.9))
            wheel(at: pt(-.pi * 0.7, or * 0.7, from: oc), radius: or * 0.42, teeth: 12, angle: tick * 0.9, color: Color(white: 0.75))
            // Balance wheel oscillating at 3 Hz with ~140° amplitude
            let theta = 1.2 * sin(2 * .pi * 3 * t)
            let br = or * 0.66
            var spring = Path()
            let breathe: Double = 1 + 0.05 * sin(2 * Double.pi * 3 * t)
            let springMax: Double = Double(br) * 0.55 * breathe
            for k in 0...120 {
                let f = Double(k) / 120
                let ang: Double = theta * 0.6 + f * 2 * Double.pi * 4.5
                let len = CGFloat(1.5 + f * springMax)
                let q = pt(ang, len, from: oc)
                k == 0 ? spring.move(to: q) : spring.addLine(to: q)
            }
            heart.stroke(spring, with: .color(.white.opacity(0.55)), lineWidth: 0.5)
            heart.stroke(circ(br, at: oc), with: .color(.gilt), lineWidth: 2.4)
            var spokes = Path()
            for k in 0..<3 { let a = theta + Double(k) * 2 * .pi / 3; spokes.move(to: oc); spokes.addLine(to: pt(a, br, from: oc)) }
            heart.stroke(spokes, with: .color(.gilt), lineWidth: 1.1)
            for k in 0..<8 { heart.fill(circ(1.1, at: pt(theta + Double(k) * .pi / 4, br, from: oc)), with: .color(Color(white: 0.85))) }
            // Balance cock with ruby jewel
            var cock = Path(); cock.move(to: pt(.pi * 0.25, or + 3, from: oc)); cock.addLine(to: oc)
            heart.stroke(cock, with: .color(Color(white: 0.72)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            heart.fill(circ(2, at: oc), with: .color(Color(red: 0.75, green: 0.08, blue: 0.2)))
            heart.fill(circ(1.6, at: pt(.pi * 0.25, or * 0.72, from: oc)), with: .color(Color(white: 0.35)))
            ctx.stroke(circ(or, at: oc), with: .color(.black.opacity(0.6)), lineWidth: 1)

            // Hands
            let comps = Calendar.current.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
            let rawS = Double(comps.second!) + Double(comps.nanosecond!) / 1e9
            let s = floor(rawS * 6) / 6
            let m = Double(comps.minute!) + rawS / 60
            let h = Double(comps.hour! % 12) + m / 60

            var hands = ctx
            hands.addFilter(.shadow(color: .black.opacity(0.65), radius: 2.5, x: 1, y: 2.5))
            func dauphine(_ a: Double, len: CGFloat, width w: CGFloat, tail: CGFloat) {
                let perp = CGPoint(x: CGFloat(cos(a)) * w / 2, y: CGFloat(sin(a)) * w / 2)
                let tip = pt(a, len), back = pt(a + .pi, tail), mid = pt(a, len * 0.16)
                var light = Path(); light.move(to: back); light.addLine(to: CGPoint(x: mid.x - perp.x, y: mid.y - perp.y)); light.addLine(to: tip); light.closeSubpath()
                var dark = Path(); dark.move(to: back); dark.addLine(to: CGPoint(x: mid.x + perp.x, y: mid.y + perp.y)); dark.addLine(to: tip); dark.closeSubpath()
                hands.fill(light, with: .color(Color(white: 0.97)))
                hands.fill(dark, with: .color(Color(white: 0.62)))
            }
            dauphine(h / 12 * 2 * .pi, len: d * 0.52, width: 7.5, tail: 6)
            dauphine(m / 60 * 2 * .pi, len: d * 0.84, width: 6, tail: 7)
            let sa = s / 60 * 2 * .pi
            var sec = Path(); sec.move(to: pt(sa + .pi, d * 0.24)); sec.addLine(to: pt(sa, d * 0.9))
            hands.stroke(sec, with: .color(.watchAccent), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            hands.stroke(circ(2.6, at: pt(sa + .pi, d * 0.17)), with: .color(.watchAccent), lineWidth: 1.2)
            hands.fill(circ(4.2), with: .conicGradient(steel, center: c))
            ctx.fill(circ(2.2), with: .color(.watchAccent))
            ctx.fill(circ(0.9), with: .color(.black))

            // Sapphire glare
            var glass = ctx
            glass.clip(to: circ(d))
            glass.fill(Path(ellipseIn: CGRect(x: c.x - d * 1.1, y: c.y - d * 1.35, width: d * 1.9, height: d * 1.25)),
                       with: .linearGradient(Gradient(colors: [.white.opacity(0.09), .white.opacity(0)]),
                                             startPoint: CGPoint(x: c.x - d, y: c.y - d), endPoint: CGPoint(x: c.x, y: c.y)))
        }
    }
}
