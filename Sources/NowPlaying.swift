import AppKit
import CoreImage
import SwiftUI

final class NowPlayingModel: ObservableObject {
    @Published var title = ""
    @Published var artist = ""
    @Published var album = ""
    @Published var duration: Double = 0
    @Published var isPlaying = false
    @Published var artwork: NSImage? { didSet { backdrop = artwork.map(Self.soften) } }
    /// A tiny copy of the artwork; scaled up it is a soft wash of its colours.
    @Published private(set) var backdrop: NSImage?
    @Published var accent: Color = .white
    @Published var bundleID: String?
    private(set) var elapsed: Double = 0
    private(set) var sampledAt = Date()
    private var rate: Double = 1

    private var process: Process?
    private var input: FileHandle?
    private var buffer = Data()
    private var stopped = false

    var hasMedia: Bool { !title.isEmpty }

    func position(at date: Date) -> Double {
        guard duration > 0 else { return 0 }
        let live = isPlaying ? date.timeIntervalSince(sampledAt) * rate : 0
        return min(max(elapsed + live, 0), duration)
    }

    // MARK: - Commands
    func toggle() { isPlaying.toggle(); rebase(); send("toggle") }
    func next() { send("next") }
    func previous() { send("prev") }
    func seek(to t: Double) { elapsed = t; sampledAt = Date(); objectWillChange.send(); send("seek \(t)") }
    func openSource() {
        guard let id = bundleID, let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }
    var sourceIcon: NSImage? {
        guard let id = bundleID, let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return nil }
        return NSWorkspace.shared.icon(forFile: url.path)
    }

    private func rebase() { elapsed = position(at: Date()); sampledAt = Date() }
    private func send(_ cmd: String) { input?.write((cmd + "\n").data(using: .utf8)!) }

    // MARK: - Adapter process
    func start() {
        guard !stopped, let lib = Bundle.main.path(forResource: "MediaAdapter", ofType: "dylib") else { return }
        let script = """
        use DynaLoader; my $h = DynaLoader::dl_load_file($ARGV[0], 0) or die; \
        my $s = DynaLoader::dl_find_symbol($h, "brim_stream") or die; \
        DynaLoader::dl_install_xsub("main::brim_stream", $s); &brim_stream;
        """
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        p.arguments = ["-e", script, lib]
        let out = Pipe(), inp = Pipe()
        p.standardOutput = out
        p.standardInput = inp
        p.standardError = FileHandle.nullDevice
        out.fileHandleForReading.readabilityHandler = { [weak self] h in
            let data = h.availableData
            if data.isEmpty { h.readabilityHandler = nil; return }
            self?.consume(data)
        }
        p.terminationHandler = { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { self?.start() }
        }
        do { try p.run(); process = p; input = inp.fileHandleForWriting } catch { NSLog("Brim: adapter failed: \(error)") }
    }

    func stop() { stopped = true; process?.terminate() }

    /// Sample track for screenshots, so nothing personal ends up in marketing images.
    func loadDemo() {
        stopped = true
        title = "Night Drive"; artist = "Lumen Coast"; album = "Afterglow"
        duration = 214; elapsed = 82; sampledAt = Date(); rate = 1; isPlaying = true
        bundleID = "com.apple.Music"
        let size = NSSize(width: 300, height: 300)
        let img = NSImage(size: size, flipped: false) { r in
            NSColor(red: 0.93, green: 0.42, blue: 0.24, alpha: 1).setFill(); r.fill()
            NSColor(red: 0.16, green: 0.12, blue: 0.3, alpha: 1).setFill()
            NSBezierPath(rect: NSRect(x: 0, y: 0, width: 300, height: 120)).fill()
            NSColor(red: 1, green: 0.85, blue: 0.55, alpha: 1).setFill()
            NSBezierPath(ovalIn: NSRect(x: 95, y: 70, width: 110, height: 110)).fill()
            NSColor(red: 0.16, green: 0.12, blue: 0.3, alpha: 1).setFill()
            for i in 0..<5 { NSBezierPath(rect: NSRect(x: 0, y: 112 - i * 9, width: 300, height: 4)).fill() }
            return true
        }
        artwork = img
        accent = Self.accent(of: img)
    }

    private func consume(_ data: Data) {
        buffer.append(data)
        while let nl = buffer.firstIndex(of: 0x0A) {
            let line = buffer[buffer.startIndex..<nl]
            buffer.removeSubrange(buffer.startIndex...nl)
            guard let obj = try? JSONSerialization.jsonObject(with: line) as? [String: Any] else { continue }
            var art: NSImage?? = nil
            if obj["artKey"] as? String == "" { art = .some(nil) }
            if let b64 = obj["art"] as? String, let d = Data(base64Encoded: b64) { art = .some(NSImage(data: d)) }
            let accent = art.map { $0.map(Self.accent(of:)) ?? .white }
            DispatchQueue.main.async { self.apply(obj, art: art, accent: accent) }
        }
    }

    private func apply(_ o: [String: Any], art: NSImage??, accent: Color?) {
        title = o["title"] as? String ?? ""
        artist = o["artist"] as? String ?? ""
        album = o["album"] as? String ?? ""
        duration = o["duration"] as? Double ?? 0
        isPlaying = (o["playing"] as? Bool ?? false) && hasMedia
        bundleID = o["bundle"] as? String
        let r = o["rate"] as? Double ?? 0
        rate = r > 0 ? r : 1
        elapsed = o["elapsed"] as? Double ?? 0
        sampledAt = (o["timestamp"] as? Double).map { Date(timeIntervalSince1970: $0) } ?? Date()
        if let art { artwork = art }
        if let accent { withAnimation(.easeInOut(duration: 0.6)) { self.accent = accent } }
    }

    /// Shrinks and blurs the artwork once, so the backdrop is a smooth wash wherever it is drawn.
    static func soften(_ img: NSImage) -> NSImage {
        var rect = NSRect(origin: .zero, size: img.size)
        guard let cg = img.cgImage(forProposedRect: &rect, context: nil, hints: nil) else { return img }
        let side: CGFloat = 96
        let small = CIImage(cgImage: cg).transformed(by: CGAffineTransform(scaleX: side / CGFloat(cg.width), y: side / CGFloat(cg.height)))
        let blurred = small.clampedToExtent().applyingGaussianBlur(sigma: 9).applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 1.5]).cropped(to: CGRect(x: 0, y: 0, width: side, height: side))
        guard let out = CIContext().createCGImage(blurred, from: CGRect(x: 0, y: 0, width: side, height: side)) else { return img }
        return NSImage(cgImage: out, size: NSSize(width: side, height: side))
    }

    /// Average colour of the artwork, lifted so it reads on black.
    static func accent(of img: NSImage) -> Color {
        var rect = NSRect(origin: .zero, size: img.size)
        guard let cg = img.cgImage(forProposedRect: &rect, context: nil, hints: nil) else { return .white }
        var px = [UInt8](repeating: 0, count: 4)
        guard let ctx = CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return .white }
        ctx.interpolationQuality = .medium
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        let c = NSColor(red: CGFloat(px[0]) / 255, green: CGFloat(px[1]) / 255, blue: CGFloat(px[2]) / 255, alpha: 1)
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        c.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        if s < 0.14 { return Color(white: 0.92) }
        return Color(hue: h, saturation: min(s * 1.25, 0.85), brightness: max(b, 0.9))
    }
}

struct NowPlayingView: View {
    @ObservedObject var player: NowPlayingModel
    @ObservedObject var prefs: Prefs

    var body: some View {
        if !player.hasMedia {
            VStack(spacing: 8) {
                Image(systemName: "waveform").font(.system(size: 26, weight: .light)).foregroundStyle(.white.opacity(0.3))
                Text("Nothing playing").font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.45))
            }
        } else {
            HStack(spacing: 18) {
                Button(action: player.openSource) {
                    ZStack(alignment: .bottomTrailing) {
                        Artwork(image: player.artwork, size: 112, radius: 16)
                            .background(Artwork(image: player.artwork, size: 112, radius: 16).blur(radius: 22).opacity(0.55).offset(y: 6))
                            .scaleEffect(player.isPlaying ? 1 : 0.92)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: player.isPlaying)
                        if let icon = player.sourceIcon {
                            Image(nsImage: icon).resizable().frame(width: 26, height: 26).offset(x: 7, y: 7)
                        }
                    }
                }
                .buttonStyle(.plain)
                .help("Open source app")
                .bloom(0)

                VStack(alignment: .leading, spacing: 0) {
                    Text(player.title).font(.system(size: 16, weight: .semibold)).lineLimit(1)
                    Text(player.artist.isEmpty ? player.album : player.artist)
                        .font(.system(size: 13)).foregroundStyle(.white.opacity(0.55)).lineLimit(1)
                        .padding(.top, 2)
                    Spacer(minLength: 10)
                    ProgressBar(player: player, tint: prefs.artworkTint ? player.accent : .white)
                    Spacer(minLength: 8)
                    HStack(spacing: 34) {
                        Control(symbol: "backward.fill", size: 17, action: player.previous)
                        Control(symbol: player.isPlaying ? "pause.fill" : "play.fill", size: 24, action: player.toggle)
                        Control(symbol: "forward.fill", size: 17, action: player.next)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.vertical, 6)
                .bloom(0.08)
            }
            .padding(.horizontal, 10)
        }
    }
}

struct Control: View {
    let symbol: String
    let size: CGFloat
    let action: () -> Void
    @Local private var hover = false
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 36, height: 30)
                .background(Circle().fill(.white.opacity(hover ? 0.1 : 0)).frame(width: 38, height: 38))
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .onHover { hover = $0 }
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.86 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct ProgressBar: View {
    @ObservedObject var player: NowPlayingModel
    let tint: Color
    @Local private var drag: Double?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { ctx in
            let pos = drag ?? player.position(at: ctx.date)
            let frac = player.duration > 0 ? pos / player.duration : 0
            VStack(spacing: 5) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.14))
                        Capsule().fill(tint).frame(width: max(4, geo.size.width * frac))
                    }
                    .frame(height: drag == nil ? 4 : 7)
                    .frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { v in drag = min(max(v.location.x / geo.size.width, 0), 1) * player.duration }
                        .onEnded { _ in if let d = drag { player.seek(to: d) }; drag = nil })
                    .animation(.easeOut(duration: 0.15), value: drag == nil)
                }
                .frame(height: 10)
                HStack {
                    Text(fmt(pos))
                    Spacer()
                    Text("-" + fmt(max(player.duration - pos, 0)))
                }
                .font(.system(size: 10, weight: .medium).monospacedDigit())
                .foregroundStyle(.white.opacity(0.4))
            }
        }
    }

    private func fmt(_ t: Double) -> String {
        let s = Int(t.rounded(.down))
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60)
    }
}
