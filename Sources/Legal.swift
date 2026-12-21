import Foundation

enum Legal {
    static let repoURL = URL(string: "https://github.com/VictorMasoke/brim")!
    static let updated = "21 December 2026"

    static let terms = """
# Terms of Service

Last updated \(updated). Please read these terms before using Brim ("the App"). By installing or using the App you agree to them. If you do not agree, do not use the App.

## 1. Licence

You are granted a personal, non-exclusive, non-transferable, revocable licence to install and use the App on Macs that you own or control. You may not sell, rent, sublicense or redistribute the App, or present it as your own work, without written permission.

## 2. Acceptable use

You agree to use the App only for lawful purposes. You are responsible for anything you copy, store or display with it, including clipboard contents and calendar data.

## 3. What the App does

The App shows information from your Mac: the media that is playing, your calendars (only if you allow access), system statistics, and your clipboard history. It controls media playback only when you press its controls.

## 4. Use of system interfaces

To show what is playing, the App uses macOS interfaces that Apple does not publicly document, including the MediaRemote framework. Apple can change these at any time, so features may stop working after a macOS update. The App is not affiliated with, endorsed by or sponsored by Apple Inc. Mac, macOS and related marks are trademarks of Apple Inc.

## 5. Third-party content

Track titles, artwork and other media metadata belong to their owners and come from the apps you use. The App only displays them and claims no rights in them.

## 6. Updates

New versions may add, change or remove features. These terms may also change. If they change in a meaningful way, the App will ask you to accept them again before you continue.

## 7. No warranty

THE APP IS PROVIDED "AS IS" AND "AS AVAILABLE", WITHOUT WARRANTIES OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NON-INFRINGEMENT. There is no guarantee that the App will be error-free or uninterrupted, or that clipboard history will be preserved.

## 8. Limitation of liability

TO THE FULLEST EXTENT PERMITTED BY LAW, THE DEVELOPER IS NOT LIABLE FOR ANY INDIRECT, INCIDENTAL, SPECIAL OR CONSEQUENTIAL DAMAGES, OR FOR ANY LOSS OF DATA, PROFITS OR GOODWILL, ARISING FROM YOUR USE OF THE APP, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGES.

## 9. Termination

You may stop using the App at any time by quitting it and deleting it. Your licence ends automatically if you break these terms.

## 10. Contact

Send questions about these terms through the project's GitHub repository.
"""

    static let privacy = """
# Privacy Policy

Last updated \(updated). In short: **Brim does not collect, send or sell any of your data.** It has no accounts, analytics, advertising or network connections.

## What stays on your Mac

**Clipboard history.** Text you copy is saved only in `~/Library/Application Support/Brim/clipboard.json`. Images are kept in memory only and are gone when you quit. By default, items that password managers mark as concealed or transient are never recorded. You can clear the history at any time in Settings › Clipboard.

**Now Playing.** Track information and artwork are read from macOS while the App runs. They are never saved or sent anywhere.

**Calendar.** Only if you grant access, the App reads events for the next three days to show them in the notch. It never creates, changes or shares events. You can turn off access in System Settings › Privacy & Security › Calendars.

**System statistics.** CPU, memory, disk and battery figures are read locally only while the System tab is open.

**Preferences.** Your settings are stored in the standard macOS preferences system.

## Network

The App makes no network requests. Links you open from it, such as a meeting's Join button, open in your own browser or app.

## Children

The App does not knowingly collect information from anyone, including children.

## Changes

If this policy changes, the new version will appear here with an updated date, and you will be asked to review it.
"""
}
