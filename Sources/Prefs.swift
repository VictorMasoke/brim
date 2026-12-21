import Foundation
import SwiftUI

enum Tab: String, CaseIterable, Identifiable {
    case music, clock, calendar, timer, system, clipboard
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .music: "music.note"
        case .clock: "watch.analog"
        case .calendar: "calendar"
        case .timer: "timer"
        case .system: "gauge.with.dots.needle.33percent"
        case .clipboard: "doc.on.clipboard"
        }
    }
    var title: String {
        switch self {
        case .music: "Now Playing"
        case .clock: "Watch"
        case .calendar: "Calendar"
        case .timer: "Timer"
        case .system: "System"
        case .clipboard: "Clipboard"
        }
    }
    var blurb: String {
        switch self {
        case .music: "Artwork, playback controls and seeking for any player."
        case .clock: "Ten mechanical watch faces, from feathered hands to a tourbillon."
        case .calendar: "This month and your next events, with one-click Join."
        case .timer: "A focus timer that counts down in the notch."
        case .system: "CPU, memory, disk and battery at a glance."
        case .clipboard: "Recent copies. Click one to copy it again."
        }
    }
}

/// All user preferences, persisted to UserDefaults.
final class Prefs: ObservableObject {
    static let shared = Prefs()
    static let termsVersion = 1
    private static let d = UserDefaults.standard
    private static func get<T>(_ key: String, _ fallback: T) -> T { d.object(forKey: key) as? T ?? fallback }

    @Published var enabledTabs: [Tab] = (get("enabledTabs", Tab.allCases.map(\.rawValue)) as [String]).compactMap(Tab.init) {
        didSet { Self.d.set(enabledTabs.map(\.rawValue), forKey: "enabledTabs") }
    }
    @Published var openDelay: Double = get("openDelay", 0.06) { didSet { Self.d.set(openDelay, forKey: "openDelay") } }
    @Published var haptics: Bool = get("haptics", true) { didSet { Self.d.set(haptics, forKey: "haptics") } }
    @Published var showMenuBarIcon: Bool = get("showMenuBarIcon", true) { didSet { Self.d.set(showMenuBarIcon, forKey: "showMenuBarIcon") } }
    @Published var liveActivity: Bool = get("liveActivity", true) { didSet { Self.d.set(liveActivity, forKey: "liveActivity") } }
    @Published var artworkTint: Bool = get("artworkTint", true) { didSet { Self.d.set(artworkTint, forKey: "artworkTint") } }
    @Published var use24h: Bool = get("use24h", true) { didSet { Self.d.set(use24h, forKey: "use24h") } }
    @Published var clipLimit: Int = get("clipLimit", 40) { didSet { Self.d.set(clipLimit, forKey: "clipLimit") } }
    @Published var skipConcealed: Bool = get("skipConcealed", true) { didSet { Self.d.set(skipConcealed, forKey: "skipConcealed") } }
    @Published var keepImages: Bool = get("keepImages", true) { didSet { Self.d.set(keepImages, forKey: "keepImages") } }
    @Published var timerSound: Bool = get("timerSound", true) { didSet { Self.d.set(timerSound, forKey: "timerSound") } }
    @Published var watchFace: WatchFace = WatchFace(rawValue: get("watchFace", "calibre")) ?? .calibre {
        didSet { Self.d.set(watchFace.rawValue, forKey: "watchFace"); if saverFace == "match" { SaverInstaller.sync() } }
    }
    /// "match" follows the notch face; otherwise a WatchFace raw value.
    @Published var saverFace: String = get("saverFace", "match") { didSet { Self.d.set(saverFace, forKey: "saverFace"); SaverInstaller.sync() } }
    @Published var saverCaption: Bool = get("saverCaption", true) { didSet { Self.d.set(saverCaption, forKey: "saverCaption"); SaverInstaller.sync() } }
    var resolvedSaverFace: WatchFace { WatchFace(rawValue: saverFace) ?? watchFace }
    @Published var acceptedTerms: Int = get("acceptedTerms", 0) { didSet { Self.d.set(acceptedTerms, forKey: "acceptedTerms") } }

    func isEnabled(_ t: Tab) -> Bool { enabledTabs.contains(t) }
    func setEnabled(_ t: Tab, _ on: Bool) {
        if on { enabledTabs = Tab.allCases.filter { $0 == t || enabledTabs.contains($0) } }
        else if enabledTabs.count > 1 { enabledTabs.removeAll { $0 == t } }
    }
}
