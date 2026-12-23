import SwiftUI

/// The big tab: a little of everything, in one glance.
struct OverviewPane: View {
    @ObservedObject var player: NowPlayingModel
    @ObservedObject var clipboard: ClipboardModel
    @ObservedObject var timer: TimerModel
    @ObservedObject var calendar: CalendarModel
    @ObservedObject var system: SystemModel
    @ObservedObject var prefs: Prefs
    @Environment(\.brimAccent) private var accent
    @Environment(\.brimTheme) private var theme

    var body: some View {
        VStack(spacing: 10) {
            header.bloom(0)
            HStack(spacing: 10) {
                MusicCard(player: player, prefs: prefs).frame(width: 330).bloom(0.04)
                WatchCard(prefs: prefs).frame(width: 196).bloom(0.08)
                AgendaCard(calendar: calendar).bloom(0.12)
            }
            .frame(height: 150)
            HStack(spacing: 10) {
                SystemCard(system: system).frame(width: 330).bloom(0.16)
                TimerCard(timer: timer).frame(width: 196).bloom(0.2)
                ClipCardMini(clipboard: clipboard).bloom(0.24)
            }
            .frame(height: 104)
        }
        .padding(.horizontal, 4)
        .onAppear { system.begin(); calendar.reload() }
        .onDisappear { system.end() }
    }

    private var header: some View {
        TimelineView(.everyMinute) { tl in
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(theme.greeting ?? Self.greeting(tl.date))
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [.white, accent], startPoint: .leading, endPoint: .trailing))
                Text(tl.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.5))
                Spacer()
                if theme != .standard {
                    Label(theme.title, systemImage: "sparkles")
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Capsule().fill(accent.opacity(0.18)))
                        .overlay(Capsule().strokeBorder(accent.opacity(0.35), lineWidth: 0.6))
                        .foregroundStyle(accent)
                }
            }
            .padding(.horizontal, 6)
        }
    }

    static func greeting(_ d: Date) -> String {
        switch Calendar.current.component(.hour, from: d) {
        case 5..<12: "Good morning"
        case 12..<17: "Good afternoon"
        case 17..<22: "Good evening"
        default: "Good night"
        }
    }
}

// MARK: - Cards

private struct MusicCard: View {
    @ObservedObject var player: NowPlayingModel
    @ObservedObject var prefs: Prefs
    @Environment(\.brimAccent) private var accent

    var body: some View {
        let tint = prefs.artworkTint && player.hasMedia ? player.accent : accent
        Card(padding: 12, tint: tint) {
            if player.hasMedia {
                HStack(spacing: 12) {
                    Button(action: player.openSource) {
                        Artwork(image: player.artwork, size: 104, radius: 14)
                            .background(Artwork(image: player.artwork, size: 104, radius: 14).blur(radius: 16).opacity(0.6).offset(y: 5))
                            .scaleEffect(player.isPlaying ? 1 : 0.93)
                            .animation(.spring(response: 0.45, dampingFraction: 0.7), value: player.isPlaying)
                    }
                    .buttonStyle(.plain)
                    VStack(alignment: .leading, spacing: 2) {
                        CardLabel(text: player.isPlaying ? "Now playing" : "Paused", symbol: "waveform", color: tint)
                        Text(player.title).font(.system(size: 14, weight: .semibold)).lineLimit(1).padding(.top, 3)
                        Text(player.artist.isEmpty ? player.album : player.artist).font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.55)).lineLimit(1)
                        Spacer(minLength: 4)
                        ProgressBar(player: player, tint: tint)
                        HStack(spacing: 22) {
                            Control(symbol: "backward.fill", size: 13, action: player.previous)
                            Control(symbol: player.isPlaying ? "pause.fill" : "play.fill", size: 19, action: player.toggle)
                            Control(symbol: "forward.fill", size: 13, action: player.next)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    CardLabel(text: "Now playing", symbol: "waveform", color: tint)
                    Spacer()
                    Image(systemName: "music.note.list").font(.system(size: 26, weight: .light)).foregroundStyle(.white.opacity(0.3))
                    Text("Play something and it shows up here").font(.system(size: 11.5)).foregroundStyle(.white.opacity(0.45))
                }
            }
        }
    }
}

private struct WatchCard: View {
    @ObservedObject var prefs: Prefs
    var body: some View {
        Card(padding: 10, tint: prefs.watchFace.accent) {
            HStack(spacing: 10) {
                LiveFaceView(face: prefs.watchFace)
                    .id(prefs.watchFace)
                    .frame(width: 96, height: 96)
                    .contentShape(Circle())
                    .onTapGesture { withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { prefs.watchFace = prefs.watchFace.next } }
                    .help("Click to change the watch face")
                    .transition(.scale(scale: 0.8).combined(with: .opacity))
                TimelineView(.periodic(from: .now, by: 1)) { tl in
                    VStack(alignment: .leading, spacing: 1) {
                        Text(tl.date.formatted(.dateTime.weekday(.abbreviated)).uppercased())
                            .font(.system(size: 9, weight: .bold)).tracking(1.4).foregroundStyle(prefs.watchFace.accent)
                        Text(tl.date.formatted(.dateTime.hour(prefs.use24h ? .twoDigits(amPM: .omitted) : .defaultDigits(amPM: .omitted)).minute(.twoDigits)))
                            .font(.system(size: 24, weight: .thin, design: .rounded).monospacedDigit())
                            .contentTransition(.numericText())
                        Text(tl.date.formatted(.dateTime.day().month(.abbreviated)))
                            .font(.system(size: 10.5, weight: .medium)).foregroundStyle(.white.opacity(0.5))
                        Text(prefs.watchFace.title).font(.system(size: 9.5)).foregroundStyle(.white.opacity(0.35)).padding(.top, 4)
                    }
                    .animation(.spring(response: 0.4), value: tl.date.timeIntervalSince1970.rounded(.down))
                }
            }
            .frame(maxHeight: .infinity)
        }
    }
}

private struct AgendaCard: View {
    @ObservedObject var calendar: CalendarModel
    @Environment(\.brimAccent) private var accent
    var body: some View {
        Card(padding: 12, tint: Color(0.45, 0.7, 1)) {
            VStack(alignment: .leading, spacing: 7) {
                CardLabel(text: "Up next", symbol: "calendar", color: Color(0.45, 0.7, 1))
                if !calendar.hasAccess {
                    Spacer()
                    Text("Allow calendar access in the Calendar tab to see your next events.")
                        .font(.system(size: 11)).foregroundStyle(.white.opacity(0.5)).fixedSize(horizontal: false, vertical: true)
                } else if calendar.events.isEmpty {
                    Spacer()
                    Label("Your next three days are clear", systemImage: "sparkles")
                        .font(.system(size: 11.5, weight: .medium)).foregroundStyle(.white.opacity(0.6))
                } else {
                    ForEach(Array(calendar.events.prefix(3).enumerated()), id: \.element.id) { i, e in
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 2).fill(e.color).frame(width: 3, height: 24)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(e.title).font(.system(size: 11.5, weight: .semibold)).lineLimit(1)
                                Text(Self.when(e)).font(.system(size: 9.5)).foregroundStyle(.white.opacity(0.5)).lineLimit(1)
                            }
                            Spacer(minLength: 2)
                            if let url = e.joinURL {
                                Button { NSWorkspace.shared.open(url) } label: {
                                    Image(systemName: "video.fill").font(.system(size: 9, weight: .bold))
                                        .frame(width: 22, height: 18).background(Capsule().fill(Color.green.opacity(0.85))).foregroundStyle(.black)
                                }
                                .buttonStyle(PressStyle())
                                .help("Join")
                            }
                        }
                        .bloom(0.14 + Double(i) * 0.05)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }
    static func when(_ e: DisplayEvent) -> String {
        if e.allDay { return Calendar.current.isDateInToday(e.start) ? "All day" : e.start.formatted(.dateTime.weekday(.wide)) }
        let now = Date()
        if e.start <= now && e.end > now { return "Now · until " + e.end.formatted(date: .omitted, time: .shortened) }
        let day = Calendar.current.isDateInToday(e.start) ? "" : (Calendar.current.isDateInTomorrow(e.start) ? "Tomorrow · " : e.start.formatted(.dateTime.weekday(.abbreviated)) + " · ")
        return day + e.start.formatted(date: .omitted, time: .shortened)
    }
}

private struct SystemCard: View {
    @ObservedObject var system: SystemModel
    @Environment(\.brimAccent) private var accent
    var body: some View {
        let gb = 1_073_741_824.0
        Card(padding: 12, tint: accent) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    CardLabel(text: "CPU", symbol: "cpu", color: accent)
                    Text("\(Int(system.cpu * 100))%").font(.system(size: 20, weight: .light, design: .rounded).monospacedDigit())
                        .contentTransition(.numericText())
                    Text(String(format: "%.1f GB in use", system.memoryUsed / gb)).font(.system(size: 9.5)).foregroundStyle(.white.opacity(0.5))
                    Text("↓ " + SystemModel.rate(system.netIn)).font(.system(size: 9.5).monospacedDigit()).foregroundStyle(.white.opacity(0.4))
                }
                .frame(width: 92, alignment: .leading)
                FlowChart(values: system.cpuHistory, tick: system.tick, color: accent)
            }
            .animation(.spring(response: 0.5), value: system.tick)
        }
    }
}

private struct TimerCard: View {
    @ObservedObject var timer: TimerModel
    @Environment(\.brimAccent) private var accent
    var body: some View {
        Card(padding: 10, tint: accent) {
            HStack(spacing: 10) {
                TimelineView(.periodic(from: .now, by: 0.5)) { ctx in
                    let rem = timer.remaining(at: ctx.date)
                    let frac = timer.duration > 0 ? rem / max(timer.duration, rem) : 0
                    ZStack {
                        Circle().stroke(.white.opacity(0.1), lineWidth: 4)
                        Circle().trim(from: 0, to: frac)
                            .stroke(accent, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .shadow(color: accent.opacity(0.6), radius: 4)
                            .animation(.linear(duration: 0.5), value: frac)
                        Text(TimerModel.format(rem)).font(.system(size: 13, weight: .medium, design: .rounded).monospacedDigit())
                    }
                    .frame(width: 66, height: 66)
                }
                VStack(alignment: .leading, spacing: 6) {
                    CardLabel(text: "Focus", symbol: "timer", color: accent)
                    Button { timer.startPause() } label: {
                        Label(timer.isRunning ? "Pause" : timer.isPaused ? "Resume" : "Start", systemImage: timer.isRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 10).frame(height: 24)
                            .background(Capsule().fill(.white)).foregroundStyle(.black)
                    }
                    .buttonStyle(PressStyle())
                }
            }
            .frame(maxHeight: .infinity)
        }
    }
}

private struct ClipCardMini: View {
    @ObservedObject var clipboard: ClipboardModel
    var body: some View {
        Card(padding: 12, tint: Color(0.7, 0.6, 1)) {
            VStack(alignment: .leading, spacing: 6) {
                CardLabel(text: "Clipboard", symbol: "doc.on.clipboard", color: Color(0.7, 0.6, 1))
                if clipboard.items.isEmpty {
                    Spacer()
                    Text("Copy something and it shows up here").font(.system(size: 11)).foregroundStyle(.white.opacity(0.45))
                } else {
                    ForEach(Array(clipboard.sorted.prefix(3).enumerated()), id: \.element.id) { i, item in
                        Button { clipboard.copy(item) } label: {
                            HStack(spacing: 6) {
                                Image(systemName: item.image != nil ? "photo" : item.isLink ? "link" : "text.alignleft")
                                    .font(.system(size: 9, weight: .semibold)).foregroundStyle(.white.opacity(0.45)).frame(width: 12)
                                Text(item.image != nil ? "Image" : item.text.trimmingCharacters(in: .whitespacesAndNewlines))
                                    .font(.system(size: 11)).lineLimit(1)
                                    .foregroundStyle(item.isLink ? Color(0.55, 0.75, 1) : .white.opacity(0.85))
                                Spacer(minLength: 0)
                                if clipboard.justCopied == item.id {
                                    Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)).foregroundStyle(.green)
                                        .transition(.scale.combined(with: .opacity))
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressStyle())
                        .help("Click to copy")
                        .bloom(0.26 + Double(i) * 0.05)
                    }
                    Spacer(minLength: 0)
                }
            }
            .animation(.spring(response: 0.35), value: clipboard.justCopied)
        }
    }
}
