# Brim

A light, native notch app for macOS. Hover the notch to open it.

| Tab | What it does |
| --- | --- |
| Now Playing | Artwork, play/pause, skip and drag-to-seek for any player (Spotify, Music, browsers, VLC…). The tint comes from the album art. |
| Watch | A mechanical watch: steel case, sunburst dial, power reserve, and an open-heart window with the balance wheel beating at 3 Hz. The seconds hand ticks 6×/s like a 21,600 bph movement. |
| Calendar | This month plus your next 3 days of events, with a **Join** button for Zoom/Meet/Teams links. |
| Timer | A focus timer with presets. It counts down around the closed notch and pops open when done. |
| System | CPU, memory, disk and battery rings. They only update while the tab is open. |
| Clipboard | Recent copies as cards. Click one to copy it again, pin to keep it. Password-manager copies are skipped. |

When music or the timer is running, the closed notch shows artwork, an equalizer or a countdown.

It's a full Mac app: native Settings window (⌘,), menu bar icon, launch at login, a welcome screen with
Terms of Service and Privacy Policy, and an app icon. No network, no tracking. About 2.5 MB on disk,
about 40 MB of memory, and under 1% CPU when idle.

## Build

```sh
./build.sh           # → build/Brim.app
./build.sh install   # copy to /Applications and launch
```

Needs only the Xcode Command Line Tools. Their toolchain lacks SwiftUI's macro plugin, so view state
uses the small `@Local` wrapper in `Sources/Local.swift` instead of `@State`.

## How Now Playing works

Since macOS 15.4, MediaRemote only answers Apple-signed processes. `Adapter/MediaAdapter.m` is built as
a dylib, loaded into `/usr/bin/perl` (a platform binary), and streams JSON lines back to the app. It
takes `toggle`, `next`, `prev` and `seek <s>` commands on stdin.

## Development

- `Brim --preview <tab>` keeps the notch open on a tab.
- `Brim --snapshot <dir>` renders every tab, the Settings panes and the welcome screen to PNGs. No Screen Recording permission needed.
- `Brim --make-icon <png>` renders the 1024px icon. `AppIcon.icns` is built from it with `iconutil`.
