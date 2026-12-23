import AppKit
import SwiftUI

enum SettingsPane: String, CaseIterable {
    case general, tabs, watch, themes, clipboard, about, legal
    var title: String { switch self { case .general: "General"; case .tabs: "Tabs"; case .watch: "Watch"; case .themes: "Themes"; case .clipboard: "Clipboard"; case .about: "About"; case .legal: "Legal" } }
    var symbol: String {
        switch self {
        case .general: "gearshape"; case .tabs: "square.grid.2x2"; case .watch: "watch.analog"; case .themes: "sparkles"; case .clipboard: "doc.on.clipboard"
        case .about: "info.circle"; case .legal: "doc.text"
        }
    }
    @MainActor func view(state: NotchState, prefs: Prefs, clipboard: ClipboardModel, calendar: CalendarModel) -> AnyView {
        switch self {
        case .general: AnyView(GeneralSettings(state: state, prefs: prefs))
        case .tabs: AnyView(TabsSettings(prefs: prefs, calendar: calendar))
        case .watch: AnyView(WatchSettings(prefs: prefs))
        case .themes: AnyView(ThemeSettings(prefs: prefs))
        case .clipboard: AnyView(ClipboardSettings(prefs: prefs, clipboard: clipboard))
        case .about: AnyView(AboutSettings())
        case .legal: AnyView(LegalSettings())
        }
    }
}

struct GeneralSettings: View {
    @ObservedObject var state: NotchState
    @ObservedObject var prefs: Prefs
    var body: some View {
        Form {
            Section("Startup") {
                Toggle("Launch Brim at login", isOn: Binding(get: { state.launchAtLogin }, set: { _ in state.toggleLaunchAtLogin() }))
                Toggle("Show icon in menu bar", isOn: $prefs.showMenuBarIcon)
            }
            Section("Notch") {
                LabeledContent("Open delay") {
                    HStack {
                        Slider(value: $prefs.openDelay, in: 0...0.6).frame(width: 180)
                        Text(prefs.openDelay < 0.03 ? "Instant" : String(format: "%.1f s", prefs.openDelay))
                            .monospacedDigit().foregroundStyle(.secondary).frame(width: 56, alignment: .trailing)
                    }
                }
                Toggle("Haptic feedback on open", isOn: $prefs.haptics)
                Toggle("Show music and timer around the closed notch", isOn: $prefs.liveActivity)
            }
            Section("Now Playing") {
                Toggle("Tint controls with album artwork colour", isOn: $prefs.artworkTint)
                Toggle("Soft glow from the artwork while music plays", isOn: $prefs.artworkBackdrop)
            }
            Section("Timer") {
                Toggle("Play a sound when the timer ends", isOn: $prefs.timerSound)
            }
        }
        .formStyle(.grouped)
        .frame(width: 520, height: 540)
    }
}

struct ThemeSettings: View {
    @ObservedObject var prefs: Prefs
    var body: some View {
        let auto = Theme.automatic()
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Themes recolour Brim and add a living layer behind the open notch. The notch itself always stays black.")
                    .font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                ThemeRow(title: "Automatic", detail: "Follows the calendar. Today: \(auto.title).", theme: auto,
                         selected: prefs.themeMode == "auto") { prefs.themeMode = "auto" }
                ForEach(Theme.allCases) { t in
                    ThemeRow(title: t.title, detail: t.blurb, theme: t, selected: prefs.themeMode == t.rawValue) { prefs.themeMode = t.rawValue }
                }
            }
            .padding(20)
        }
        .frame(width: 560, height: 640)
    }
}

private struct ThemeRow: View {
    let title: String
    let detail: String
    let theme: Theme
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    Color.black
                    ThemeLayer(theme: theme)
                    Text(theme.greeting ?? "Brim").font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.accent)
                }
                .frame(width: 170, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 13, weight: .semibold))
                    Text(detail).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18)).foregroundStyle(selected ? Color.accentColor : .secondary)
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.primary.opacity(selected ? 0.08 : 0.03)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct TabsSettings: View {
    @ObservedObject var prefs: Prefs
    @ObservedObject var calendar: CalendarModel
    var body: some View {
        Form {
            Section {
                ForEach(Tab.allCases) { t in
                    Toggle(isOn: Binding(get: { prefs.isEnabled(t) }, set: { prefs.setEnabled(t, $0) })) {
                        HStack(spacing: 12) {
                            Image(systemName: t.symbol).font(.system(size: 14)).frame(width: 30, height: 30)
                                .background(RoundedRectangle(cornerRadius: 7).fill(Color.watchAccent.opacity(0.18)))
                                .foregroundStyle(Color.watchAccent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t.title)
                                Text(t.blurb).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .disabled(prefs.isEnabled(t) && prefs.enabledTabs.count == 1)
                }
            } header: {
                Text("Choose which tabs appear in the notch")
            } footer: {
                Text("At least one tab stays on.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Permissions") {
                LabeledContent("Calendar access") {
                    if calendar.hasAccess { Label("Allowed", systemImage: "checkmark.circle.fill").foregroundStyle(.green) }
                    else { Button("Allow…") { calendar.requestAccess() } }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 520, height: 560)
    }
}

struct WatchSettings: View {
    @ObservedObject var prefs: Prefs
    var body: some View {
        Form {
            Section {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                    ForEach(WatchFace.allCases) { f in FaceCard(face: f, selected: prefs.watchFace == f) { prefs.watchFace = f } }
                }
                .padding(.vertical, 4)
            } header: {
                Text("Watch face")
            } footer: {
                Text("Tip: click the watch in the notch to cycle through faces.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Time") {
                Toggle("24-hour time", isOn: $prefs.use24h)
            }
        }
        .formStyle(.grouped)
        .frame(width: 560, height: 700)
    }
}

struct FaceCard: View {
    let face: WatchFace
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                LiveFaceView(face: face, interval: 1).frame(width: 110, height: 110).padding(.top, 4)
                Text(face.title).font(.system(size: 12, weight: .semibold))
                Text(face.blurb).font(.caption2).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center).lineLimit(2).frame(height: 26, alignment: .top)
            }
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(selected ? Color.accentColor.opacity(0.14) : Color.clear))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(selected ? Color.accentColor : Color.secondary.opacity(0.2), lineWidth: selected ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(face.title) watch face")
    }
}

struct ClipboardSettings: View {
    @ObservedObject var prefs: Prefs
    @ObservedObject var clipboard: ClipboardModel
    @Local private var confirm = false
    var body: some View {
        Form {
            Section("History") {
                Picker("Keep up to", selection: $prefs.clipLimit) {
                    ForEach([20, 40, 100, 200], id: \.self) { Text("\($0) items").tag($0) }
                }
                Toggle("Keep copied images (in memory only)", isOn: $prefs.keepImages)
                Toggle("Ignore passwords and concealed items", isOn: $prefs.skipConcealed)
            }
            Section {
                LabeledContent("Stored items", value: "\(clipboard.items.count)")
                HStack {
                    Spacer()
                    Button("Clear History…", role: .destructive) { confirm = true }
                }
            } footer: {
                Text("Text history is saved only on this Mac in ~/Library/Application Support/Brim. Pinned items are kept until you clear everything.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 520, height: 380)
        .alert("Clear clipboard history?", isPresented: Binding(get: { confirm }, set: { confirm = $0 })) {
            Button("Clear Unpinned") { clipboard.clear() }
            Button("Clear Everything", role: .destructive) { clipboard.clearAll() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This can't be undone.") }
    }
}

struct AboutSettings: View {
    var body: some View {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        VStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 96, height: 96)
            Text("Brim").font(.system(size: 26, weight: .semibold))
            Text("Version \(v) (\(b))").font(.callout).foregroundStyle(.secondary)
            Text("A small, quiet notch for your Mac:\nnow playing, a mechanical watch, your calendar, a timer, system stats and clipboard history.")
                .multilineTextAlignment(.center).font(.callout).padding(.top, 4)
            HStack(spacing: 18) {
                Label("No network", systemImage: "wifi.slash")
                Label("No tracking", systemImage: "eye.slash")
                Label("Under 1 MB", systemImage: "leaf")
            }
            .font(.caption).foregroundStyle(.secondary).padding(.top, 6)
            HStack {
                Button("Terms of Service") { AppDelegate.shared?.showSettings(pane: .legal) }
                Button("Privacy Policy") { LegalSettings.startOnPrivacy = true; AppDelegate.shared?.showSettings(pane: .legal) }
                Button("Source on GitHub") { NSWorkspace.shared.open(Legal.repoURL) }
            }
            .padding(.top, 10)
            Text("© 2026 Brim. All rights reserved.").font(.caption2).foregroundStyle(.tertiary).padding(.top, 8)
        }
        .padding(30)
        .frame(width: 520, height: 420)
    }
}

struct LegalSettings: View {
    static var startOnPrivacy = false
    @Local private var doc = 0
    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: Binding(get: { doc }, set: { doc = $0 })) {
                Text("Terms of Service").tag(0)
                Text("Privacy Policy").tag(1)
            }
            .pickerStyle(.segmented).labelsHidden().frame(width: 300).padding(14)
            Divider()
            ScrollView {
                LegalText(markdown: doc == 0 ? Legal.terms : Legal.privacy).padding(22)
            }
        }
        .frame(width: 560, height: 520)
        .onAppear { if Self.startOnPrivacy { doc = 1; Self.startOnPrivacy = false } }
    }
}

/// Renders our small markdown subset: "## " headings and paragraphs with inline styling.
struct LegalText: View {
    let markdown: String
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(markdown.components(separatedBy: "\n\n").enumerated()), id: \.offset) { _, block in
                if block.hasPrefix("# ") {
                    Text(block.dropFirst(2)).font(.title2.weight(.semibold))
                } else if block.hasPrefix("## ") {
                    Text(block.dropFirst(3)).font(.headline).padding(.top, 6)
                } else {
                    Text((try? AttributedString(markdown: block, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(block))
                        .font(.callout).foregroundStyle(.primary.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct WelcomeView: View {
    let onAccept: () -> Void
    let onShowLegal: () -> Void
    @Local private var agreed = false

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 92, height: 92).padding(.top, 34)
            Text("Welcome to Brim").font(.system(size: 26, weight: .semibold)).padding(.top, 10)
            Text("Your notch, but useful.").foregroundStyle(.secondary).padding(.top, 2)
            VStack(alignment: .leading, spacing: 14) {
                feature("cursorarrow.motionlines", "Hover the notch", "Move the pointer to the notch to open Brim. Move away to close it.")
                feature("music.note", "Now Playing", "Controls for Spotify, Music, your browser and other players.")
                feature("watch.analog", "Watch, Calendar & Timer", "A mechanical watch, your next events and a focus timer.")
                feature("lock.shield", "Private by design", "Everything stays on this Mac. No accounts, no network.")
            }
            .padding(.horizontal, 44).padding(.top, 24)
            Spacer(minLength: 18)
            Divider()
            VStack(spacing: 12) {
                Toggle(isOn: Binding(get: { agreed }, set: { agreed = $0 })) {
                    HStack(spacing: 3) {
                        Text("I agree to the")
                        Button("Terms of Service and Privacy Policy", action: onShowLegal).buttonStyle(.link)
                    }
                }
                .toggleStyle(.checkbox)
                Button(action: onAccept) { Text("Get Started").frame(width: 200) }
                    .controlSize(.large).buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                    .disabled(!agreed)
            }
            .padding(20)
        }
        .frame(width: 480, height: 600)
    }

    private func feature(_ symbol: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.system(size: 18)).foregroundStyle(Color.watchAccent).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(text).font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Renders the app icon: the watch on a dark squircle with a notch at the top.
enum IconRenderer {
    @MainActor static func write(to url: URL) {
        let fixed = Calendar.current.date(bySettingHour: 10, minute: 9, second: 36, of: Date())!
        let view = ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 186, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.16), Color(white: 0.02)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 186, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 3))
                .frame(width: 824, height: 824)
            NotchShape(top: 18, bottom: 34).fill(.black).frame(width: 330, height: 70)
            MechanicalWatch(date: fixed).frame(width: 300, height: 300).scaleEffect(2).frame(width: 600, height: 600).padding(.top, 170)
        }
        .frame(width: 824, height: 824)
        .padding(100)
        let r = ImageRenderer(content: view)
        r.scale = 1
        if let img = r.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) {
            try? rep.representation(using: .png, properties: [:])?.write(to: url)
        }
    }
}
