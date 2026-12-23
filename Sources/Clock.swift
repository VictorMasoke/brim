import SwiftUI

struct ClockPane: View {
    @ObservedObject var prefs: Prefs
    var body: some View {
        HStack(spacing: 30) {
            LiveFaceView(face: prefs.watchFace)
                .id(prefs.watchFace)
                .frame(width: 148, height: 148)
                .contentShape(Circle())
                .onTapGesture { withAnimation(.easeInOut(duration: 0.25)) { prefs.watchFace = prefs.watchFace.next } }
                .help("Click to change the watch face")
                .shadow(color: prefs.watchFace.accent.opacity(0.25), radius: 24)
                .bloom(0)
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                DigitalReadout(date: ctx.date, use24h: prefs.use24h, accent: prefs.watchFace.accent)
            }
            .bloom(0.08)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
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
                    .contentTransition(.numericText())
                Text(String(format: "%02d", sec))
                    .font(.system(size: 16, weight: .regular, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText(countsDown: false))
                    .animation(.spring(response: 0.35), value: sec)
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
