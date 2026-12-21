import AppKit
import SwiftUI

/// Installs Brim.saver into ~/Library/Screen Savers and keeps its config in step with Settings.
enum SaverInstaller {
    private static let queue = DispatchQueue(label: "brim.saver")
    static var bundled: URL? { Bundle.main.url(forResource: "Brim", withExtension: "saver") }
    static var installed: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Screen Savers/Brim.saver")
    }
    static var isInstalled: Bool { FileManager.default.fileExists(atPath: installed.path) }
    static var installedVersion: String? {
        Bundle(url: installed)?.infoDictionary?["CFBundleShortVersionString"] as? String
    }
    static var needsUpdate: Bool {
        guard let v = installedVersion, let b = bundled, let bv = Bundle(url: b)?.infoDictionary?["CFBundleShortVersionString"] as? String else { return false }
        return v != bv
    }

    enum Failure: LocalizedError {
        case missing, copy(String)
        var errorDescription: String? {
            switch self { case .missing: "The screen saver isn't inside this copy of Brim."; case .copy(let s): s }
        }
    }

    static func install() throws {
        guard let src = bundled else { throw Failure.missing }
        let fm = FileManager.default
        try? fm.createDirectory(at: installed.deletingLastPathComponent(), withIntermediateDirectories: true)
        do {
            if fm.fileExists(atPath: installed.path) { try fm.removeItem(at: installed) }
            try fm.copyItem(at: src, to: installed)
        } catch { throw Failure.copy(error.localizedDescription) }
        writeConfig()
        reloadEngine()
    }

    static func uninstall() {
        try? FileManager.default.trashItem(at: installed, resultingItemURL: nil)
        reloadEngine()
    }

    /// Rewrites the config if the saver is installed. Called whenever a saver setting changes.
    static func sync() {
        guard isInstalled else { return }
        let p = Prefs.shared
        let cfg = SaverConfig(face: p.resolvedSaverFace, caption: p.saverCaption)
        queue.async { write(cfg) }
    }

    private static func writeConfig() {
        let p = Prefs.shared
        write(SaverConfig(face: p.resolvedSaverFace, caption: p.saverCaption))
    }

    private static func write(_ cfg: SaverConfig) {
        let url = installed.appendingPathComponent("Contents/Resources/config.json")
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let data = try? JSONEncoder().encode(cfg) else { return }
        try? data.write(to: url)
        // Re-seal the bundle so the system still loads it after the edit.
        let sign = Process()
        sign.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
        sign.arguments = ["--force", "--sign", "-", installed.path]
        sign.standardOutput = FileHandle.nullDevice; sign.standardError = FileHandle.nullDevice
        try? sign.run()
        sign.waitUntilExit()
        reloadEngine()
    }

    /// The screen saver host caches loaded savers; quitting it makes the next start pick up changes.
    private static func reloadEngine() {
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.ScreenSaver.Engine.legacyScreenSaver") { app.terminate() }
        let k = Process()
        k.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        k.arguments = ["-q", "legacyScreenSaver"]
        try? k.run()
    }

    @MainActor static func openSystemSettings() {
        let urls = ["x-apple.systempreferences:com.apple.ScreenSaver-Settings.extension",
                    "x-apple.systempreferences:com.apple.preference.desktopscreeneffect"]
        for s in urls { if let u = URL(string: s), NSWorkspace.shared.open(u) { return } }
    }
}

/// Full-screen preview on every display. Any key, click or real mouse movement ends it.
@MainActor
final class SaverPreview {
    static let shared = SaverPreview()
    private var windows: [NSWindow] = []
    private var monitors: [Any] = []
    private var start = NSEvent.mouseLocation

    func show(face: WatchFace, caption: Bool) {
        guard windows.isEmpty else { return }
        for screen in NSScreen.screens {
            let w = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false, screen: screen)
            w.level = .screenSaver
            w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            w.backgroundColor = .black
            w.isReleasedWhenClosed = false
            w.contentView = NSHostingView(rootView: ShowcaseView(face: face, caption: caption))
            w.setFrame(screen.frame, display: true)
            w.alphaValue = 0
            w.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { $0.duration = 0.6; w.animator().alphaValue = 1 }
            windows.append(w)
        }
        NSApp.activate(ignoringOtherApps: true)
        windows.first?.makeKey()
        NSCursor.hide()
        start = NSEvent.mouseLocation
        // Ignore the click that started the preview.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [self] in
            guard !windows.isEmpty else { return }
            let mask: NSEvent.EventTypeMask = [.keyDown, .leftMouseDown, .rightMouseDown, .mouseMoved, .scrollWheel]
            monitors.append(NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] e in self?.handle(e); return nil } as Any)
            if let g = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] e in Task { @MainActor in self?.handle(e) } }) { monitors.append(g) }
        }
    }

    private func handle(_ e: NSEvent) {
        if e.type == .mouseMoved {
            let p = NSEvent.mouseLocation
            if hypot(p.x - start.x, p.y - start.y) < 24 { return }
        }
        close()
    }

    func close() {
        guard !windows.isEmpty else { return }
        monitors.forEach { NSEvent.removeMonitor($0) }; monitors = []
        NSCursor.unhide()
        let ws = windows; windows = []
        NSAnimationContext.runAnimationGroup({ $0.duration = 0.3; ws.forEach { $0.animator().alphaValue = 0 } }) {
            Task { @MainActor in ws.forEach { $0.orderOut(nil) } }
        }
    }
}

struct ScreenSaverSettings: View {
    @ObservedObject var prefs: Prefs
    @Local var installed = SaverInstaller.isInstalled
    @Local var message: String? = nil
    var body: some View {
        Form {
            Section {
                ShowcaseView(face: prefs.resolvedSaverFace, caption: prefs.saverCaption)
                    .id("\(prefs.resolvedSaverFace.rawValue)\(prefs.saverCaption)")
                    .frame(width: 496, height: 310)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.black.opacity(0.25)))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                HStack {
                    Button { SaverPreview.shared.show(face: prefs.resolvedSaverFace, caption: prefs.saverCaption) } label: {
                        Label("Preview Full Screen", systemImage: "play.fill")
                    }
                    Spacer()
                    Text("Any key or click ends the preview.").font(.caption).foregroundStyle(.secondary)
                }
            }
            Section("Appearance") {
                Picker("Watch face", selection: $prefs.saverFace) {
                    Text("Same as the notch (\(prefs.watchFace.title))").tag("match")
                    Divider()
                    ForEach(WatchFace.allCases) { Text($0.title).tag($0.rawValue) }
                }
                Toggle("Show the name and date", isOn: $prefs.saverCaption)
            }
            Section {
                LabeledContent("Status") {
                    Text(installed ? (SaverInstaller.needsUpdate ? "Installed, update available" : "Installed") : "Not installed")
                        .foregroundStyle(installed ? .primary : .secondary)
                }
                HStack {
                    if installed {
                        Button(SaverInstaller.needsUpdate ? "Update" : "Reinstall") { install() }
                        Button("Remove") { SaverInstaller.uninstall(); installed = SaverInstaller.isInstalled; message = "Moved to the Bin." }
                    } else {
                        Button("Install Screen Saver") { install() }.keyboardShortcut(.defaultAction)
                    }
                    Spacer()
                    Button("Open Screen Saver Settings…") { SaverInstaller.openSystemSettings() }
                }
                if let message { Text(message).font(.caption).foregroundStyle(.secondary) }
            } header: {
                Text("macOS screen saver")
            } footer: {
                Text("Installs Brim for your user only, in ~/Library/Screen Savers. Then choose Brim under Screen Saver in System Settings. Changes made here apply the next time it starts.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 560, height: 750)
    }

    private func install() {
        do {
            try SaverInstaller.install()
            installed = true
            message = "Installed. Choose Brim in System Settings → Screen Saver."
            SaverInstaller.openSystemSettings()
        } catch {
            message = error.localizedDescription
        }
    }
}
