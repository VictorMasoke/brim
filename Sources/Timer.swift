import AppKit
import SwiftUI

final class TimerModel: ObservableObject {
    @Published var duration: TimeInterval = UserDefaults.standard.object(forKey: "timerDuration") as? Double ?? 25 * 60 {
        didSet { UserDefaults.standard.set(duration, forKey: "timerDuration") }
    }
    @Published private(set) var endDate: Date?
    @Published private(set) var pausedRemaining: TimeInterval?
    var onFinish: (() -> Void)?
    private var alarm: Timer?

    var isRunning: Bool { endDate != nil }
    var isPaused: Bool { pausedRemaining != nil }

    func remaining(at d: Date) -> TimeInterval {
        if let endDate { return max(endDate.timeIntervalSince(d), 0) }
        return pausedRemaining ?? duration
    }

    func set(minutes: Double) { guard !isRunning else { return }; duration = minutes * 60; pausedRemaining = nil }
    func nudge(_ minutes: Double) {
        if let e = endDate { endDate = e.addingTimeInterval(minutes * 60); schedule() }
        else { duration = min(max(duration + minutes * 60, 60), 99 * 60); pausedRemaining = nil }
    }

    func startPause() {
        if let e = endDate { pausedRemaining = max(e.timeIntervalSinceNow, 0); endDate = nil; alarm?.invalidate() }
        else { endDate = Date().addingTimeInterval(pausedRemaining ?? duration); pausedRemaining = nil; schedule() }
    }

    func reset() { endDate = nil; pausedRemaining = nil; alarm?.invalidate() }

    private func schedule() {
        alarm?.invalidate()
        guard let e = endDate else { return }
        let t = Timer(fire: e, interval: 0, repeats: false) { [weak self] _ in self?.finish() }
        RunLoop.main.add(t, forMode: .common)
        alarm = t
    }

    private func finish() {
        endDate = nil; pausedRemaining = nil
        if Prefs.shared.timerSound { NSSound(named: "Glass")?.play() }
        onFinish?()
    }

    static func format(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.up))
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

struct TimerPane: View {
    @Environment(\.brimAccent) private var accent
    @ObservedObject var model: TimerModel
    private let presets: [Double] = [5, 10, 15, 25, 45, 60]

    var body: some View {
        HStack(spacing: 30) {
            TimelineView(.periodic(from: .now, by: 0.25)) { ctx in
                let rem = model.remaining(at: ctx.date)
                let frac = model.duration > 0 ? rem / max(model.duration, rem) : 0
                ZStack {
                    Circle().stroke(.white.opacity(0.1), lineWidth: 6)
                    Circle().trim(from: 0, to: frac)
                        .stroke(accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.25), value: frac)
                    VStack(spacing: 2) {
                        Text(TimerModel.format(rem)).font(.system(size: 28, weight: .light, design: .rounded).monospacedDigit())
                        Text(model.isRunning ? "FOCUS" : model.isPaused ? "PAUSED" : "READY")
                            .font(.system(size: 8, weight: .bold)).tracking(1.5).foregroundStyle(.white.opacity(0.4))
                    }
                }
                .frame(width: 128, height: 128)
            }

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 6) {
                    ForEach(presets, id: \.self) { m in
                        let on = !model.isRunning && !model.isPaused && model.duration == m * 60
                        Button { model.set(minutes: m) } label: {
                            Text("\(Int(m))m").font(.system(size: 11, weight: .semibold))
                                .frame(width: 38, height: 24)
                                .background(Capsule().fill(on ? accent.opacity(0.9) : .white.opacity(0.08)))
                                .foregroundStyle(on ? .black : .white.opacity(model.isRunning ? 0.3 : 0.8))
                        }
                        .buttonStyle(PressStyle())
                        .disabled(model.isRunning)
                    }
                }
                HStack(spacing: 10) {
                    Button { model.startPause() } label: {
                        Label(model.isRunning ? "Pause" : model.isPaused ? "Resume" : "Start",
                              systemImage: model.isRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 112, height: 34)
                            .background(Capsule().fill(.white))
                            .foregroundStyle(.black)
                    }
                    .buttonStyle(PressStyle())
                    pill("arrow.counterclockwise", help: "Reset") { model.reset() }
                    pill("minus", help: "1 minute less") { model.nudge(-1) }
                    pill("plus", help: "1 minute more") { model.nudge(1) }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
    }

    private func pill(_ symbol: String, help: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 12, weight: .bold))
                .frame(width: 34, height: 34).background(Circle().fill(.white.opacity(0.1)))
        }
        .buttonStyle(PressStyle())
        .help(help)
    }
}
