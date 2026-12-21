import SwiftUI
import AppKit

/// The notch silhouette: concave flares at the top edge, rounded bottom corners.
struct NotchShape: Shape {
    var top: CGFloat
    var bottom: CGFloat
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { .init(top, bottom) }
        set { top = newValue.first; bottom = newValue.second }
    }
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        p.move(to: CGPoint(x: 0, y: 0))
        p.addQuadCurve(to: CGPoint(x: top, y: top), control: CGPoint(x: top, y: 0))
        p.addLine(to: CGPoint(x: top, y: h - bottom))
        p.addQuadCurve(to: CGPoint(x: top + bottom, y: h), control: CGPoint(x: top, y: h))
        p.addLine(to: CGPoint(x: w - top - bottom, y: h))
        p.addQuadCurve(to: CGPoint(x: w - top, y: h - bottom), control: CGPoint(x: w - top, y: h))
        p.addLine(to: CGPoint(x: w - top, y: top))
        p.addQuadCurve(to: CGPoint(x: w, y: 0), control: CGPoint(x: w - top, y: 0))
        p.closeSubpath()
        return p
    }
}

struct RootView: View {
    @ObservedObject var state: NotchState
    @ObservedObject var player: NowPlayingModel
    @ObservedObject var clipboard: ClipboardModel
    @ObservedObject var timer: TimerModel
    @ObservedObject var calendar: CalendarModel
    @ObservedObject var system: SystemModel
    @ObservedObject var prefs: Prefs

    var body: some View {
        let live = prefs.liveActivity && (player.isPlaying || timer.isRunning)
        let size = state.expanded ? state.expandedSize : state.collapsedSize(live: live)
        let shape = NotchShape(top: state.expanded ? 14 : 6, bottom: state.expanded ? 26 : 12)
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                Color.black
                if state.expanded {
                    ExpandedView(state: state, player: player, clipboard: clipboard, timer: timer,
                                 calendar: calendar, system: system, prefs: prefs)
                        .padding(.horizontal, 14)
                        .transition(.asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.22).delay(0.08)),
                                                removal: .opacity.animation(.easeIn(duration: 0.08))))
                } else if live {
                    LiveActivity(player: player, timer: timer, prefs: prefs, notch: state.notchSize)
                        .transition(.opacity)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(shape)
            .background(shape.fill(.black).shadow(color: .black.opacity(state.expanded ? 0.55 : 0), radius: 18, y: 8))
            .animation(.spring(response: 0.42, dampingFraction: 0.82), value: live)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
    }
}

/// Collapsed state that hugs the notch: artwork/equalizer for music, countdown for the timer.
struct LiveActivity: View {
    @ObservedObject var player: NowPlayingModel
    @ObservedObject var timer: TimerModel
    @ObservedObject var prefs: Prefs
    let notch: CGSize
    var body: some View {
        HStack {
            if player.isPlaying {
                Artwork(image: player.artwork, size: notch.height - 12, radius: 6)
            } else {
                Image(systemName: "timer").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.watchAccent)
            }
            Spacer()
            if timer.isRunning {
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    Text(TimerModel.format(timer.remaining(at: ctx.date)))
                        .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Color.watchAccent)
                }
            } else {
                Equalizer(color: prefs.artworkTint ? player.accent : .white, playing: player.isPlaying)
                    .frame(width: 16, height: notch.height * 0.4)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: notch.height)
    }
}

struct Equalizer: View {
    let color: Color
    let playing: Bool
    @Local private var phase = false
    private let speeds: [Double] = [0.42, 0.31, 0.5, 0.37]
    var body: some View {
        HStack(alignment: .center, spacing: 2) {
            ForEach(0..<4, id: \.self) { i in
                Capsule().fill(color)
                    .scaleEffect(y: phase && playing ? [1, 0.45, 0.85, 0.6][i] : [0.35, 1, 0.3, 0.95][i])
                    .animation(.easeInOut(duration: speeds[i]).repeatForever(autoreverses: true), value: phase)
            }
        }
        .onAppear { phase = true }
    }
}

struct ExpandedView: View {
    @ObservedObject var state: NotchState
    @ObservedObject var player: NowPlayingModel
    @ObservedObject var clipboard: ClipboardModel
    @ObservedObject var timer: TimerModel
    @ObservedObject var calendar: CalendarModel
    @ObservedObject var system: SystemModel
    @ObservedObject var prefs: Prefs
    @Namespace private var ns

    var body: some View {
        let tabs = prefs.enabledTabs
        let current = tabs.contains(state.tab) ? state.tab : (tabs.first ?? .clock)
        VStack(spacing: 0) {
            HStack {
                HStack(spacing: 1) {
                    ForEach(tabs) { t in
                        Button { withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { state.tab = t } } label: {
                            Image(systemName: t.symbol)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(current == t ? .white : .white.opacity(0.42))
                                .frame(width: 28, height: 20)
                                .background {
                                    if current == t { Capsule().fill(.white.opacity(0.13)).matchedGeometryEffect(id: "tab", in: ns) }
                                }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help(t.title)
                    }
                }
                Spacer()
                if let b = system.battery {
                    HStack(spacing: 4) {
                        Text("\(b.percent)%").font(.system(size: 10, weight: .semibold).monospacedDigit())
                        Image(systemName: b.symbol).font(.system(size: 12))
                            .foregroundStyle(b.charging ? .green : (b.percent <= 20 ? .red : .white))
                    }
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.trailing, 6)
                }
                Menu {
                    Button("Settings…") { AppDelegate.shared.showSettings() }
                    Toggle("Launch at Login", isOn: Binding(get: { state.launchAtLogin }, set: { _ in state.toggleLaunchAtLogin() }))
                    Divider()
                    Button("About Brim") { AppDelegate.shared.showSettings(pane: .about) }
                    Button("Quit Brim") { NSApp.terminate(nil) }
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 12, weight: .bold)).foregroundStyle(.white.opacity(0.5))
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }
            .padding(.horizontal, 8)
            .frame(height: state.notchSize.height)

            Group {
                switch current {
                case .music: NowPlayingView(player: player, prefs: prefs)
                case .clock: ClockPane(prefs: prefs)
                case .calendar: CalendarPane(model: calendar)
                case .timer: TimerPane(model: timer)
                case .system: SystemPane(model: system)
                case .clipboard: ClipboardPane(model: clipboard)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.bottom, 14)
            .padding(.top, 6)
        }
        .onAppear { system.refreshBattery() }
    }
}

struct Artwork: View {
    let image: NSImage?
    let size: CGFloat
    let radius: CGFloat
    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().interpolation(.high).aspectRatio(contentMode: .fill)
            } else {
                ZStack {
                    Color.white.opacity(0.08)
                    Image(systemName: "music.note").font(.system(size: size * 0.38, weight: .medium)).foregroundStyle(.white.opacity(0.45))
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}
