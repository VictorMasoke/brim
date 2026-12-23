<div align="center">

<img src="docs/assets/icon-512.png" width="128" height="128" alt="Brim app icon">

# Brim: a lightweight notch app for macOS

**Turn the MacBook notch into an Overview of your day, Now Playing controls, seven fine watch faces, your calendar, a focus timer, live system graphs and clipboard history, dressed for the season with automatic holiday themes.**
Native Swift. About 6 MB. No tracking. Free.

[**Download for Mac**](https://github.com/VictorMasoke/brim/releases/latest/download/Brim.dmg) ·
[Website](https://victormasoke.github.io/brim/) ·
[Releases](https://github.com/VictorMasoke/brim/releases) ·
[Report an issue](https://github.com/VictorMasoke/brim/issues)

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-121A26?logo=apple&logoColor=white)
![Universal](https://img.shields.io/badge/Apple%20silicon%20%2B%20Intel-universal-121A26)
![Swift](https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AppKit-E8741E?logo=swift&logoColor=white)
![Size](https://img.shields.io/badge/size-~6%20MB-121A26)
[![Latest release](https://img.shields.io/github/v/release/VictorMasoke/brim?color=E8741E)](https://github.com/VictorMasoke/brim/releases/latest)

<img src="docs/assets/tab-music.png" width="820" alt="Brim open in the MacBook notch, showing Now Playing with album artwork, a progress bar and playback controls">

</div>

---

## Contents

- [What is Brim?](#what-is-brim)
- [Features](#features)
- [Watch faces](#watch-faces)
- [Themes](#themes)
- [Screenshots](#screenshots)
- [Download and install](#download-and-install)
- [Usage](#usage)
- [Settings](#settings)
- [Privacy](#privacy)
- [Performance](#performance)
- [Build from source](#build-from-source)
- [How it works](#how-it-works)
- [Project structure](#project-structure)
- [Releasing a new version](#releasing-a-new-version)
- [Roadmap](#roadmap)
- [FAQ](#faq)
- [Legal](#legal)

## What is Brim?

Brim is a **free, open-source macOS notch app**. It works like a Dynamic Island for the Mac. Move your pointer to the notch and it opens into a small panel. Move away and it closes. When music or a timer is running, the closed notch shows it quietly on either side.

It's built to be a **lightweight alternative to notch apps like Boring Notch**: one native binary with no dependencies, about 40 MB of memory when idle, and features that only do work while you're looking at them.

## Features

| | Tab | What it does |
|---|---|---|
| 🏠 | **Overview** | A bigger notch with everything at once: music with controls, your watch, the next three events, a live CPU graph, the focus timer and recent copies. Cards grow in with a soft blur. |
| 🎵 | **Now Playing** | Artwork, play/pause, skip and **drag-to-seek** for any player that reports to macOS: Spotify, Apple Music, Safari, Chrome, Arc, VLC and more. Controls take their colour from the album art. |
| ⌚ | **Watch** | **Seven watch faces** you can switch in Settings or by clicking the watch: Seraph (feathered hands over mother-of-pearl), Perpetual (rose gold calendar with day, date, month and today's moon), Émail (white enamel, blued steel hands), Météorite (crystal-patterned dial), Diver, Pilot and Bauhaus. Faceted hands catch the light as they turn. |
| 📅 | **Calendar** | This month at a glance plus your next three days of events. Meetings with Zoom, Google Meet, Teams, Webex or Whereby links get a one-click **Join** button. |
| ⏱ | **Focus timer** | Pomodoro-style presets (5–60 min) with ±1 min nudges. The countdown sits beside the closed notch, and the notch opens with a chime when time is up. |
| 📊 | **System** | Live scrolling graphs for CPU, every core, memory and network up and down, plus disk and battery rings, uptime and thermal state. Only read while it's on screen. |
| 📋 | **Clipboard history** | Recent copies as cards (text, links, code and images). Click to copy again, pin to keep. Copies that password managers mark as concealed are skipped. |

It's also a full Mac app:

- **Seasonal themes**: Christmas, New Year, Easter, Zimbabwe's Independence Day and Africa Day, switched on automatically around each date
- A soft **glow from the album art** behind the notch while music plays, and a bottom edge that dissolves into the screen
- Native **Settings** window (⌘,) with General, Tabs, Watch, Themes, Clipboard, About and Legal panes
- **Menu bar icon** (optional), **launch at login**, haptic feedback
- **Welcome screen** with Terms of Service and Privacy Policy on first launch
- Works on **Macs without a notch**: Brim draws a small notch at the top of the screen
- **Universal binary** for Apple silicon and Intel

## Watch faces

| | | | |
|:-:|:-:|:-:|:-:|
| <img src="docs/assets/faces/seraph.png" width="160" alt="Seraph watch face: mother-of-pearl dial, winged halo, clouds and feathered gold hands"><br>**Seraph** | <img src="docs/assets/faces/perpetual.png" width="160" alt="Perpetual watch face: rose gold, salmon dial, day, date and month sub-dials and a moon phase"><br>**Perpetual** | <img src="docs/assets/faces/email.png" width="160" alt="Émail watch face: white enamel dial, serif numerals and blued moon hands"><br>**Émail** | <img src="docs/assets/faces/meteorite.png" width="160" alt="Météorite watch face: grey crystalline dial with faceted steel hands"><br>**Météorite** |
| <img src="docs/assets/faces/diver.png" width="160" alt="Diver watch face with rotating bezel"><br>**Diver** | <img src="docs/assets/faces/pilot.png" width="160" alt="Pilot watch face with large numerals"><br>**Pilot** | <img src="docs/assets/faces/bauhaus.png" width="160" alt="Bauhaus minimalist watch face"><br>**Bauhaus** |  |

Choose a face in **Settings → Watch**, or click the watch in the notch to cycle through them. Each face is drawn in a 148-point design space and scaled as vectors. The still parts are cached and redrawn once a minute, and only the hands and the movement redraw each frame.

## Themes

Brim dresses up for the season. On **Automatic** (the default) it picks the theme from the date; you can also choose one, or turn them off, in **Settings → Themes**. The notch always stays black: the theme recolours the accent and adds a living layer behind your content.

| Theme | When | Look |
|---|---|---|
| Christmas | 1–26 December | Falling snow and a string of twinkling lights |
| New Year | 27 December – 6 January | Gold fireworks |
| Easter | Around Easter Sunday | Pastel eggs and petals drifting up |
| Independence Day | Around 18 April | Zimbabwe's colours: a waving ribbon and confetti |
| Africa Day | Around 25 May | A glowing horizon and a woven band |

<img src="docs/assets/themes/christmas.png" alt="Brim's Overview tab with the Christmas theme: snow and lights on black">

Want a clock as your screen saver? Try [Nguva](https://github.com/VictorMasoke/nguva), a free companion app from the same maker.

## Screenshots

| Overview | |
|---|---|
| <img src="docs/assets/tab-home.png" alt="Brim Overview tab with music, watch, agenda, CPU graph, timer and clipboard cards"> | |

| Watch | Calendar |
|---|---|
| <img src="docs/assets/tab-clock.png" alt="Brim watch tab with the Diver face and a digital readout"> | <img src="docs/assets/tab-calendar.png" alt="Brim calendar tab with month grid and upcoming meetings with Join buttons"> |
| **Timer** | **System** |
| <img src="docs/assets/tab-timer.png" alt="Brim focus timer tab with presets and a countdown ring"> | <img src="docs/assets/tab-system.png" alt="Brim system tab with live CPU, memory and network graphs, disk and battery gauges"> |
| **Clipboard** | **Closed notch** |
| <img src="docs/assets/tab-clipboard.png" alt="Brim clipboard history tab with copied text cards"> | <img src="docs/assets/live-music.png" alt="Closed notch showing album art and an equaliser"><br><img src="docs/assets/live-timer.png" alt="Closed notch showing a timer countdown"> |

<p align="center">
  <img src="docs/assets/settings-general.png" width="400" alt="Brim Settings window, General pane">
  <img src="docs/assets/welcome.png" width="370" alt="Brim welcome screen">
</p>

## Download and install

1. Download **[Brim.dmg](https://github.com/VictorMasoke/brim/releases/latest/download/Brim.dmg)** from the [latest release](https://github.com/VictorMasoke/brim/releases/latest).
2. Open it and drag **Brim** into **Applications**.
3. Brim isn't notarised by Apple yet, so the first time, **right-click Brim → Open**. Or run:
   ```sh
   xattr -dr com.apple.quarantine /Applications/Brim.app
   ```
4. Accept the terms on the welcome screen, then move your pointer to the notch.

**Requirements:** macOS 14 Sonoma or later, Apple silicon or Intel.

## Usage

| Action | How |
|---|---|
| Open Brim | Move the pointer to the notch |
| Close Brim | Move the pointer away |
| Switch tabs | Click the icons at the top left of the panel |
| Seek a track | Drag the progress bar |
| Open the playing app | Click the album artwork |
| Change watch face | Click the watch |
| Copy a clipboard item again | Click its card. Hover it to pin or delete. |
| Settings | `…` in the panel, the menu bar icon, or ⌘, |
| Quit | `…` → Quit Brim, or the menu bar icon |

## Settings

| Pane | Options |
|---|---|
| General | Launch at login · menu bar icon · open delay · haptics · show music/timer around the closed notch · artwork tint · artwork glow · 24-hour time · timer sound |
| Tabs | Turn each tab on or off · calendar permission |
| Watch | Choose from seven watch faces · 24-hour time |
| Themes | Automatic, Classic, Christmas, New Year, Easter, Independence Day or Africa Day, with live previews |
| Clipboard | History size (20–200) · keep images · ignore concealed items · clear history |
| About / Legal | Version, links, Terms of Service, Privacy Policy |

## Privacy

Brim **makes no network requests** and has no accounts, analytics or ads.

- Clipboard text is stored only in `~/Library/Application Support/Brim/clipboard.json`. Images stay in memory only.
- Calendar access is optional and read-only.
- Now Playing information is read live and never saved.

Read the full [Privacy Policy](https://victormasoke.github.io/brim/privacy.html).

## Performance

| | |
|---|---|
| App size | ~6 MB (universal) |
| Memory | ~40 MB idle |
| CPU | About 1% with the notch closed. With it open, roughly 5–15% depending on the tab and theme; graphs slide with a GPU offset instead of re-drawing, and nothing animates while closed. |
| Clipboard polling | `changeCount` check every 0.6 s, with timer tolerance |

## Build from source

You only need the **Xcode Command Line Tools**. Full Xcode is not required.

```sh
git clone https://github.com/VictorMasoke/brim.git
cd brim
./build.sh            # → build/Brim.app (universal)
./build.sh install    # copy to /Applications and launch
./build.sh release    # also make build/Brim-<version>.dmg and .zip
```

> The Command Line Tools ship without SwiftUI's macro plugin, so `@State` doesn't compile. View-local state uses the small `@Local` property wrapper in `Sources/Local.swift` instead.

Developer flags:

| Flag | Purpose |
|---|---|
| `--preview <tab>` | Keep the notch open on a tab |
| `--snapshot <dir>` | Render every tab and Settings pane to PNGs |
| `--shots <dir>` | Capture the README/website screenshots with demo data |
| `--make-icon <png>` | Render the 1024 px app icon |

## How it works

- **Notch window:** a borderless, non-activating `NSPanel` above the menu bar on every Space. Global mouse-move monitors decide when to open and close it. Mouse events pass straight through while it's closed.
- **Now Playing:** since macOS 15.4, MediaRemote only answers Apple-signed processes. `Adapter/MediaAdapter.m` is built as a dylib, loaded into `/usr/bin/perl` (a platform binary), and streams JSON lines back to the app. It takes `toggle`, `next`, `prev` and `seek <s>` commands on stdin. This is the same approach other notch apps use.
- **Watch:** each face is drawn in layers: a static dial (cached, redrawn once a minute), the moving parts and hands (a `TimelineView` at the rate the face needs), and the glass. The layers only exist while the Watch tab is visible.
- **Calendar:** EventKit, read-only. **System:** `host_statistics` and `host_processor_info` (per core), `getifaddrs` (network), IOKit power sources and volume resource values. Two minutes of history are kept while the tab is open.
- **Themes:** `Themes.swift` picks the theme from the date (Easter by the Gregorian computus) and draws its layer in a `Canvas` at 24 fps, only while the notch is open.
- **Artwork glow:** the album art is shrunk and blurred once with Core Image, then drifts slowly in a corner of the notch.

## Project structure

```
Adapter/MediaAdapter.m   MediaRemote bridge loaded into /usr/bin/perl
Sources/
  main.swift             App entry
  Notch.swift            App delegate, notch panel, hover logic, windows, menu bar item
  RootView.swift         Notch shape, artwork glow, bloom animations, header, live activity
  Overview.swift         The Overview tab and its cards
  Themes.swift           Seasonal themes and their animated layers
  NowPlaying.swift       Media model and Now Playing tab
  Clock.swift            Watch tab and digital readout
  CalendarTab.swift      EventKit model, month grid, events
  Timer.swift            Focus timer
  System.swift           CPU, cores, memory, network, disk, battery and the flowing charts
  Clipboard.swift        Clipboard history
  Settings.swift         Settings panes, welcome window, icon renderer
  Legal.swift            Terms of Service and Privacy Policy text
  Prefs.swift            Preferences and tab definitions
  Local.swift            @State replacement for the Command Line Tools
Shared/                  Watch faces and the drawing kit they share
  FaceKit.swift          Face list, layered rendering, geometry helpers
  ClassicFaces.swift     Bauhaus, Diver, Pilot
  HighEnd.swift          Perpetual, Émail, Météorite and the faceted hand helpers
  Seraph.swift           Seraph and the feather generator
docs/                    Website (GitHub Pages)
build.sh                 Build, install and release script
```

## Releasing a new version

1. Bump `CFBundleShortVersionString` and `CFBundleVersion` in `Info.plist`.
2. `./build.sh release`
3. `gh release create vX.Y.Z build/Brim-X.Y.Z.dmg build/Brim-X.Y.Z.zip` and upload a copy named `Brim.dmg`, so the website's download link always gets the latest version.

## Roadmap

- [ ] File shelf: drag files onto the notch to hold them
- [ ] Weather (optional, the only feature that would use the network)
- [ ] Quick notes
- [ ] World clocks
- [ ] Notarised builds and automatic updates

## FAQ

**Is Brim free?** Yes.

**Does it work without a notch?** Yes. It draws a small notch at the top centre of the screen.

**Which players work?** Anything that reports to macOS Now Playing: Spotify, Apple Music, Safari, Chrome, Arc, VLC, IINA and more.

**Why does macOS warn me on first launch?** Brim isn't notarised yet. Right-click → Open, or build it yourself from source.

**Does it slow my Mac down?** No. It sits at about 1% CPU while closed, and animations, graphs and themes only run while the notch is open.

## Legal

© 2026 Brim. All rights reserved. The source is published for transparency and personal builds; see the [Terms of Service](https://victormasoke.github.io/brim/terms.html).
Brim is not affiliated with Apple Inc. Mac and macOS are trademarks of Apple Inc. Brim uses private macOS frameworks that may change between macOS releases.

<sub>Keywords: macOS notch app, watch faces for Mac, perpetual calendar watch face, Christmas theme Mac, MacBook notch utility, Dynamic Island for Mac, now playing menu bar, Spotify notch controls, clipboard manager for Mac, pomodoro timer Mac, mechanical watch widget, Boring Notch alternative, SwiftUI notch.</sub>
