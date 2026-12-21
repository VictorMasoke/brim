import AppKit
import SwiftUI
import ServiceManagement
import Combine

final class NotchState: ObservableObject {
    @Published var expanded = false
    @Published var notchSize = CGSize(width: 190, height: 32)
    @Published var tab: Tab = Tab(rawValue: UserDefaults.standard.string(forKey: "tab") ?? "") ?? .music {
        didSet { UserDefaults.standard.set(tab.rawValue, forKey: "tab") }
    }
    @Published var launchAtLogin = SMAppService.mainApp.status == .enabled
    var menuOpen = false
    var holdUntil = Date.distantPast

    var expandedSize: CGSize { CGSize(width: max(620, notchSize.width + 400), height: notchSize.height + 168) }
    func collapsedSize(live: Bool) -> CGSize {
        live ? CGSize(width: notchSize.width + 2 * (notchSize.height + 24), height: notchSize.height) : notchSize
    }

    func toggleLaunchAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch { NSLog("Brim: launch at login failed: \(error)") }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }
}

final class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    static private(set) var shared: AppDelegate!
    let state = NotchState()
    let prefs = Prefs.shared
    let player = NowPlayingModel()
    let clipboard = ClipboardModel()
    let timer = TimerModel()
    let calendar = CalendarModel()
    let system = SystemModel()
    private var panel: NotchPanel!
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private var settingsTabs: NSTabViewController?
    private var welcomeWindow: NSWindow?
    private var monitors: [Any] = []
    private var pendingWork: DispatchWorkItem?
    private var bag = Set<AnyCancellable>()
    private let canvas = CGSize(width: 820, height: 260)

    var isLive: Bool { prefs.liveActivity && (player.isPlaying || timer.isRunning) }

    func applicationDidFinishLaunching(_ note: Notification) {
        AppDelegate.shared = self
        buildMainMenu()
        if let i = CommandLine.arguments.firstIndex(of: "--make-icon"), i + 1 < CommandLine.arguments.count {
            IconRenderer.write(to: URL(fileURLWithPath: CommandLine.arguments[i + 1])); NSApp.terminate(nil); return
        }
        prefs.$showMenuBarIcon.sink { [weak self] on in DispatchQueue.main.async { self?.updateStatusItem(on) } }.store(in: &bag)
        timer.onFinish = { [weak self] in self?.peek(.timer) }

        if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), i + 1 < CommandLine.arguments.count {
            startNotch(); snapshot(to: URL(fileURLWithPath: CommandLine.arguments[i + 1])); return
        }
        if let i = CommandLine.arguments.firstIndex(of: "--shots"), i + 1 < CommandLine.arguments.count {
            marketingShots(to: URL(fileURLWithPath: CommandLine.arguments[i + 1])); return
        }
        if prefs.acceptedTerms < Prefs.termsVersion { showWelcome() } else { startNotch() }
    }

    func applicationWillTerminate(_ note: Notification) { player.stop() }

    // Reopening the app from Finder/Spotlight opens Settings, like other menu bar apps.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if prefs.acceptedTerms >= Prefs.termsVersion { showSettings() }
        return false
    }

    // MARK: - Notch
    private func startNotch() {
        guard panel == nil else { return }
        refreshInstalledSaver()
        panel = NotchPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.appearance = NSAppearance(named: .darkAqua)
        panel.level = .init(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.isMovable = false
        panel.ignoresMouseEvents = true
        panel.acceptsMouseMovedEvents = true
        let host = NSHostingView(rootView: RootView(state: state, player: player, clipboard: clipboard, timer: timer,
                                                    calendar: calendar, system: system, prefs: prefs))
        host.sizingOptions = []
        panel.contentView = host
        layout()
        panel.orderFrontRegardless()

        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in self?.layout() }
        NotificationCenter.default.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main) { [weak self] _ in self?.state.menuOpen = true }
        NotificationCenter.default.addObserver(forName: NSMenu.didEndTrackingNotification, object: nil, queue: .main) { [weak self] _ in
            self?.state.menuOpen = false; self?.track()
        }
        let mask: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged]
        if let g = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] _ in self?.track() }) { monitors.append(g) }
        if let l = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] e in self?.track(); return e }) { monitors.append(l) }
        player.start()
        clipboard.start()
        if let i = CommandLine.arguments.firstIndex(of: "--preview") {
            if i + 1 < CommandLine.arguments.count, let t = Tab(rawValue: CommandLine.arguments[i + 1]) { state.tab = t }
            state.menuOpen = true
            setExpanded(true)
        }
    }

    private var screen: NSScreen {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.main ?? NSScreen.screens[0]
    }

    private func layout() {
        let s = screen
        if s.safeAreaInsets.top > 0, let l = s.auxiliaryTopLeftArea, let r = s.auxiliaryTopRightArea {
            state.notchSize = CGSize(width: s.frame.width - l.width - r.width, height: s.safeAreaInsets.top)
        } else {
            state.notchSize = CGSize(width: 190, height: max(24, s.frame.maxY - s.visibleFrame.maxY))
        }
        panel?.setFrame(NSRect(x: s.frame.midX - canvas.width / 2, y: s.frame.maxY - canvas.height,
                               width: canvas.width, height: canvas.height), display: true)
    }

    /// Expand when the pointer reaches the notch, collapse once it leaves the panel.
    private func track() {
        guard let panel else { return }
        let p = NSEvent.mouseLocation
        let f = panel.frame
        let size = state.expanded ? state.expandedSize : state.collapsedSize(live: isLive)
        var hot = NSRect(x: f.midX - size.width / 2, y: f.maxY - size.height, width: size.width, height: size.height)
        hot = state.expanded ? hot.insetBy(dx: -14, dy: -14) : hot.insetBy(dx: -6, dy: -3)
        let inside = hot.contains(p)
        if inside { state.holdUntil = .distantPast }
        let held = state.expanded && Date() < state.holdUntil

        if inside == state.expanded || state.menuOpen || held { pendingWork?.cancel(); pendingWork = nil; return }
        guard pendingWork == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.pendingWork = nil
            self.setExpanded(inside)
        }
        pendingWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + (inside ? prefs.openDelay : 0.28), execute: work)
    }

    private func setExpanded(_ on: Bool) {
        withAnimation(.spring(response: 0.42, dampingFraction: on ? 0.78 : 0.9)) { state.expanded = on }
        panel.ignoresMouseEvents = !on
        if on && prefs.haptics { NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now) }
    }

    /// Open the notch on a tab for a few seconds without the pointer (e.g. timer finished).
    func peek(_ tab: Tab, seconds: Double = 5) {
        guard panel != nil else { return }
        if prefs.isEnabled(tab) { state.tab = tab }
        state.holdUntil = Date().addingTimeInterval(seconds)
        setExpanded(true)
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds + 0.05) { [weak self] in self?.track() }
    }

    // MARK: - Menus & windows
    private func buildMainMenu() {
        // Gives Settings/Welcome windows working ⌘W, ⌘Q and copy/paste.
        let main = NSMenu()
        let appItem = NSMenuItem(); main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Brim", action: #selector(openAbout), keyEquivalent: "").target = self
        appMenu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Brim", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        let editItem = NSMenuItem(); main.addItem(editItem)
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        let winItem = NSMenuItem(); main.addItem(winItem)
        let win = NSMenu(title: "Window")
        win.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        winItem.submenu = win
        NSApp.mainMenu = main
    }

    private func updateStatusItem(_ on: Bool) {
        if !on { if let s = statusItem { NSStatusBar.system.removeStatusItem(s) }; statusItem = nil; return }
        guard statusItem == nil else { return }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "watch.analog", accessibilityDescription: "Brim")
        let menu = NSMenu()
        menu.addItem(withTitle: "Open Notch", action: #selector(openNotch), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Preview Screen Saver", action: #selector(previewSaver), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",").target = self
        menu.addItem(withTitle: "About Brim", action: #selector(openAbout), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Brim", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        statusItem = item
    }

    @objc func openNotch() { peek(state.tab, seconds: 3) }
    @objc func openSettings() { showSettings() }
    @objc func previewSaver() { SaverPreview.shared.show(face: prefs.resolvedSaverFace, caption: prefs.saverCaption) }
    @objc func openAbout() { showSettings(pane: .about) }

    /// Keeps an installed screen saver at the same version as the app.
    func refreshInstalledSaver() {
        if SaverInstaller.isInstalled && SaverInstaller.needsUpdate { try? SaverInstaller.install() }
    }

    func showSettings(pane: SettingsPane = .general) {
        if settingsWindow == nil {
            let tabs = NSTabViewController()
            tabs.tabStyle = .toolbar
            for p in SettingsPane.allCases {
                let vc = NSHostingController(rootView: p.view(state: state, prefs: prefs, clipboard: clipboard, calendar: calendar))
                vc.sizingOptions = .preferredContentSize
                vc.title = p.title
                let item = NSTabViewItem(viewController: vc)
                item.label = p.title
                item.image = NSImage(systemSymbolName: p.symbol, accessibilityDescription: p.title)
                tabs.addTabViewItem(item)
            }
            let w = NSWindow(contentViewController: tabs)
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.toolbarStyle = .preference
            w.isReleasedWhenClosed = false
            w.center()
            settingsWindow = w
            settingsTabs = tabs
        }
        settingsTabs?.selectedTabViewItemIndex = SettingsPane.allCases.firstIndex(of: pane) ?? 0
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    private func showWelcome() {
        let vc = NSHostingController(rootView: WelcomeView(onAccept: { [weak self] in
            guard let self else { return }
            self.prefs.acceptedTerms = Prefs.termsVersion
            self.welcomeWindow?.close()
            self.welcomeWindow = nil
            self.startNotch()
            self.peek(.clock, seconds: 4)
        }, onShowLegal: { [weak self] in self?.showSettings(pane: .legal) }))
        let w = NSWindow(contentViewController: vc)
        w.styleMask = [.titled, .closable, .fullSizeContentView]
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        w.center()
        welcomeWindow = w
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: w, queue: .main) { [weak self] _ in
            // Closing the welcome window without agreeing quits, as the notch can't run without accepted terms.
            if let self, self.prefs.acceptedTerms < Prefs.termsVersion { NSApp.terminate(nil) }
        }
    }

    /// Captures real windows with demo data for the README and website.
    private func marketingShots(to dir: URL) {
        startNotch()
        player.stop(); player.loadDemo()
        clipboard.loadDemo()
        timer.set(minutes: 25)
        calendar.demo = true
        let cal = Calendar.current, today = cal.startOfDay(for: Date())
        func at(_ day: Int, _ h: Int, _ m: Int) -> Date { cal.date(byAdding: .minute, value: (day * 24 + h) * 60 + m, to: today)! }
        let now = Date()
        calendar.events = [
            DisplayEvent(id: "1", title: "Design review", start: now.addingTimeInterval(-900), end: now.addingTimeInterval(1800), allDay: false,
                         color: .blue, joinURL: URL(string: "https://meet.google.com/abc-defg-hij")),
            DisplayEvent(id: "2", title: "Lunch with Tari", start: now.addingTimeInterval(5400), end: now.addingTimeInterval(9000), allDay: false,
                         color: .orange, joinURL: nil),
            DisplayEvent(id: "3", title: "Release Brim 1.0", start: at(1, 10, 0), end: at(1, 11, 0), allDay: false,
                         color: .green, joinURL: URL(string: "https://zoom.us/j/123")),
        ]
        var steps: [(String, () -> Void)] = []
        steps.append(("live-music", { self.setExpanded(false) }))
        for t in Tab.allCases { steps.append(("tab-\(t.rawValue)", { self.state.tab = t; self.setExpanded(true) })) }
        steps.append(("live-timer", { self.setExpanded(false); self.player.isPlaying = false; self.timer.startPause() }))
        let wr = ImageRenderer(content: MechanicalWatch(date: cal.date(bySettingHour: 10, minute: 9, second: 36, of: now)!).frame(width: 340, height: 340))
        wr.scale = 2
        if let img = wr.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) {
            try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent("watch.png"))
        }
        try? FileManager.default.createDirectory(at: dir.appendingPathComponent("faces"), withIntermediateDirectories: true)
        for f in WatchFace.allCases {
            let fr = ImageRenderer(content: WatchFaceView(face: f, date: cal.date(bySettingHour: 10, minute: 9, second: 36, of: now)!).frame(width: 300, height: 300))
            fr.scale = 2
            if let img = fr.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) {
                try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent("faces/\(f.rawValue).png"))
            }
        }
        state.menuOpen = true   // keep the pointer from collapsing the panel
        @MainActor func run(_ i: Int) {
            guard i < steps.count else { return windowsShots(dir) }
            steps[i].1()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [self] in
                capture(panel, to: dir.appendingPathComponent(steps[i].0 + ".png")); run(i + 1)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { run(0) }
    }

    private func windowsShots(_ dir: URL) {
        timer.reset()
        showWelcome()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [self] in
            if let w = welcomeWindow { capture(w, to: dir.appendingPathComponent("welcome.png")); w.orderOut(nil) }
            var panes: [SettingsPane] = [.general, .tabs, .watch, .screensaver, .legal]
            @MainActor func next() {
                guard let p = panes.first else { settingsWindow?.orderOut(nil); saverShots(dir, WatchFace.allCases); return }
                panes.removeFirst()
                showSettings(pane: p)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [self] in
                    if let w = settingsWindow { capture(w, to: dir.appendingPathComponent("settings-\(p.rawValue).png")) }
                    next()
                }
            }
            next()
        }
    }

    /// Full-screen showcase renders for the website, one per face.
    private func saverShots(_ dir: URL, _ faces: [WatchFace]) {
        guard let f = faces.first else { NSApp.terminate(nil); return }
        try? FileManager.default.createDirectory(at: dir.appendingPathComponent("saver"), withIntermediateDirectories: true)
        let size = NSSize(width: 1600, height: 1000)
        let w = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        w.contentView = NSHostingView(rootView: ShowcaseView(face: f).frame(width: size.width, height: size.height))
        w.setFrameOrigin(NSPoint(x: -30000, y: 0)); w.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [self] in
            capture(w, to: dir.appendingPathComponent("saver/\(f.rawValue).png"))
            w.orderOut(nil)
            saverShots(dir, Array(faces.dropFirst()))
        }
    }

    /// Draws our own windows into PNGs (works without Screen Recording permission).
    private func captureSettings(_ panes: [SettingsPane], dir: URL) {
        guard let pane = panes.first else {
            state.tab = .clipboard; setExpanded(true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [self] in
                capture(panel, to: dir.appendingPathComponent("live-clipboard.png")); NSApp.terminate(nil)
            }
            return
        }
        showSettings(pane: pane)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [self] in
            if let w = settingsWindow { capture(w, to: dir.appendingPathComponent("settings-\(pane.rawValue).png")) }
            captureSettings(Array(panes.dropFirst()), dir: dir)
        }
    }

    private func capture(_ w: NSWindow, to url: URL) {
        guard let v = w.contentView?.superview ?? w.contentView, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { return }
        v.cacheDisplay(in: v.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }

    // MARK: - Off-screen snapshots for development (no Screen Recording permission needed)
    private func snapshot(to dir: URL) {
        func write<V: View>(_ view: V, _ name: String) {
            let r = ImageRenderer(content: view.environment(\.colorScheme, .dark))
            r.scale = 2
            if let img = r.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) {
                try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent(name + ".png"))
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [self] in
            state.expanded = true
            system.refresh()
            for (i, t) in Tab.allCases.enumerated() {
                state.tab = t
                write(RootView(state: state, player: player, clipboard: clipboard, timer: timer, calendar: calendar, system: system, prefs: prefs)
                    .frame(width: canvas.width, height: canvas.height).background(Color(white: 0.55)), "\(i)-\(t.rawValue)")
            }
            write(MechanicalWatch(date: Date()).frame(width: 300, height: 300).padding(20).background(Color.black), "watch-large")
            write(HStack(spacing: 8) { ForEach(self.clipboard.sorted.prefix(4)) { ClipCard(item: $0, model: self.clipboard) } }
                .padding(20).background(Color.black).foregroundStyle(.white), "cards")
            write(WelcomeView(onAccept: {}, onShowLegal: {}).background(Color(white: 0.12)), "welcome")
            captureSettings(SettingsPane.allCases, dir: dir)
        }
    }
}
