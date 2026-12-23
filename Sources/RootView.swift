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
        let shape = NotchShape(top: state.expanded ? 14 : 6, bottom: state.expanded ? 30 : 12)
        let theme = prefs.theme
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                Color.black
                if state.expanded {
                    Backdrop(player: player, show: prefs.artworkBackdrop)
                        .transition(.opacity)
                    ThemeLayer(theme: theme)
                    ExpandedView(state: state, player: player, clipboard: clipboard, timer: timer,
                                 calendar: calendar, system: system, prefs: prefs)
                        .padding(.horizontal, 14)
                        .transition(.asymmetric(insertion: .opacity.combined(with: .scale(scale: 0.97, anchor: .top)).animation(.spring(response: 0.45, dampingFraction: 0.85).delay(0.06)),
                                                removal: .opacity.animation(.easeIn(duration: 0.08))))
                } else if live {
                    LiveActivity(player: player, timer: timer, prefs: prefs, notch: state.notchSize)
                        .transition(.opacity)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(shape)
            // The bottom edge dissolves into the screen instead of ending in a hard line.
            .mask {
                if state.expanded {
                    LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 1 - 22 / size.height),
                                           .init(color: .black.opacity(0), location: 1)], startPoint: .top, endPoint: .bottom)
                } else { Color.black }
            }
            .background(shape.fill(.black).shadow(color: .black.opacity(state.expanded ? 0.35 : 0), radius: 22, y: 6)
                .mask(LinearGradient(colors: [.black, .black.opacity(state.expanded ? 0 : 1)], startPoint: .center, endPoint: .bottom)))
            .animation(.spring(response: 0.42, dampingFraction: 0.82), value: live)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
        .environment(\.brimAccent, theme.accent)
        .environment(\.brimTheme, theme)
    }
}

/// While music plays, a soft glow in the artwork's colours drifts behind the content and fades into
/// the notch's black. The notch itself stays black. It has no size of its own.
struct Backdrop: View {
    @ObservedObject var player: NowPlayingModel
    let show: Bool
    var body: some View {
        Color.clear
            .overlay(alignment: .bottomLeading) {
                if show, player.hasMedia, let art = player.backdrop {
                    Image(nsImage: art).resizable().interpolation(.high)
                        .frame(width: 420, height: 420)
                        .mask(RadialGradient(colors: [.black, .black.opacity(0.5), .clear], center: .center, startRadius: 0, endRadius: 210))
                        .opacity(player.isPlaying ? 0.42 : 0.2)
                        .phaseAnimator([false, true]) { v, on in
                            v.scaleEffect(on ? 1.15 : 0.95).offset(x: on ? 50 : -20, y: on ? 10 : 30)
                        } animation: { _ in .easeInOut(duration: 12) }
                        .offset(x: -110, y: 170)
                        .id(ObjectIdentifier(art))
                        .transition(.opacity.animation(.easeInOut(duration: 0.9)))
                }
            }
            .clipped()
            .animation(.easeInOut(duration: 0.8), value: player.isPlaying)
            .allowsHitTesting(false)
    }
}

/// Items grow out of a soft blur, one after another.
struct Bloom: ViewModifier {
    let delay: Double
    @Local private var shown = false
    func body(content: Content) -> some View {
        content
            .scaleEffect(shown ? 1 : 0.9)
            .blur(radius: shown ? 0 : 8)
            .opacity(shown ? 1 : 0)
            .onAppear { withAnimation(.spring(response: 0.6, dampingFraction: 0.78).delay(delay)) { shown = true } }
    }
}

extension View {
    func bloom(_ delay: Double = 0) -> some View { modifier(Bloom(delay: delay)) }
}

private struct BlurFade: ViewModifier {
    let active: Bool
    func body(content: Content) -> some View {
        content.blur(radius: active ? 10 : 0).opacity(active ? 0 : 1).scaleEffect(active ? 0.96 : 1)
    }
}

extension AnyTransition {
    static var blurFade: AnyTransition { .modifier(active: BlurFade(active: true), identity: BlurFade(active: false)) }
}

/// Collapsed state that hugs the notch: artwork/equalizer for music, countdown for the timer.
struct LiveActivity: View {
    @Environment(\.brimAccent) private var accent
    @ObservedObject var player: NowPlayingModel
    @ObservedObject var timer: TimerModel
    @ObservedObject var prefs: Prefs
    let notch: CGSize
    var body: some View {
        HStack {
            if player.isPlaying {
                Artwork(image: player.artwork, size: notch.height - 12, radius: 6)
            } else {
                Image(systemName: "timer").font(.system(size: 13, weight: .semibold)).foregroundStyle(accent)
            }
            Spacer()
            if timer.isRunning {
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    Text(TimerModel.format(timer.remaining(at: ctx.date)))
                        .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(accent)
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

    @Environment(\.brimAccent) private var accent

    var body: some View {
        let tabs = prefs.enabledTabs
        let current = tabs.contains(state.tab) ? state.tab : (tabs.first ?? .clock)
        VStack(spacing: 0) {
            HStack {
                HStack(spacing: 2) {
                    ForEach(tabs) { t in
                        Button { withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) { state.tab = t } } label: {
                            Image(systemName: t.symbol)
                                .font(.system(size: 11, weight: .semibold))
                                .symbolEffect(.bounce, value: current == t)
                                .foregroundStyle(current == t ? .white : .white.opacity(0.42))
                                .frame(width: 30, height: 21)
                                .background {
                                    if current == t {
                                        Capsule().fill(accent.opacity(0.28))
                                            .overlay(Capsule().strokeBorder(accent.opacity(0.45), lineWidth: 0.6))
                                            .shadow(color: accent.opacity(0.5), radius: 6)
                                            .matchedGeometryEffect(id: "tab", in: ns)
                                    }
                                }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(PressStyle())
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

            ZStack {
                switch current {
                case .home: OverviewPane(player: player, clipboard: clipboard, timer: timer, calendar: calendar, system: system, prefs: prefs)
                case .music: NowPlayingView(player: player, prefs: prefs)
                case .clock: ClockPane(prefs: prefs)
                case .calendar: CalendarPane(model: calendar)
                case .timer: TimerPane(model: timer)
                case .system: SystemPane(model: system)
                case .clipboard: ClipboardPane(model: clipboard)
                }
            }
            .id(current)
            .transition(.blurFade)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.bottom, 20)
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
