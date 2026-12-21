import ScreenSaver
import SwiftUI

/// Brim.saver: the chosen watch face, full screen. Brim writes the face and caption setting into
/// Contents/Resources/config.json when it installs or updates the saver.
@objc(BrimSaverView)
final class BrimSaverView: ScreenSaverView {
    private var host: NSView?

    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        animationTimeInterval = 1
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        let config = SaverConfig.load(from: Bundle(for: BrimSaverView.self))
        let view = NSHostingView(rootView: ShowcaseView(face: config.face, caption: config.caption && !isPreview))
        view.frame = bounds
        view.autoresizingMask = [.width, .height]
        addSubview(view)
        host = view
        if !isPreview {
            // legacyScreenSaver keeps old instances alive after the saver stops (macOS 14+); leave cleanly instead.
            DistributedNotificationCenter.default().addObserver(forName: Notification.Name("com.apple.screensaver.willstop"), object: nil, queue: .main) { _ in
                exit(0)
            }
        }
    }

    required init?(coder: NSCoder) { super.init(coder: coder) }

    override func draw(_ rect: NSRect) {
        NSColor.black.setFill(); rect.fill()
    }
    override func animateOneFrame() {}
    override var hasConfigureSheet: Bool { false }
    override var configureSheet: NSWindow? { nil }
}

