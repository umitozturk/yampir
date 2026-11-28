import AppKit
import SwiftUI
import WebKit

/// Edge-to-edge window: transparent title bar, content under the traffic lights.
@MainActor
final class PlayerWindow: NSWindow, NSWindowDelegate {
    let webView: PlayerWebView
    private var loading: NSHostingView<LoadingView>?

    init(theme: Theme) {
        webView = PlayerWebView(theme: theme)
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 1200, height: 800),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        title = "Yampir"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isReleasedWhenClosed = false
        minSize = NSSize(width: 720, height: 480)
        appearance = NSAppearance(named: .darkAqua) // YouTube Music is dark-only
        backgroundColor = .black
        collectionBehavior.insert(.fullScreenPrimary)
        delegate = self

        let root = NSView()
        contentView = root
        pin(webView, in: root)

        let cover = NSHostingView(rootView: LoadingView(theme: theme))
        pin(cover, in: root)
        loading = cover

        // Remember size and position between launches.
        if !setFrameUsingName("YampirMainWindow") { center() }
        setFrameAutosaveName("YampirMainWindow")

        webView.load(URLRequest(url: URL(string: "https://music.youtube.com")!))
        placeTrafficLights()
    }

    // MARK: Traffic lights

    /// YouTube Music's top bar is 64pt tall; centre the traffic lights on it
    /// instead of leaving them in the default 28pt title bar.
    private static let barHeight: CGFloat = 64
    private static let lightsX: CGFloat = 20, lightsSpacing: CGFloat = 20

    private func placeTrafficLights() {
        let kinds: [NSWindow.ButtonType] = [.closeButton, .miniaturizeButton, .zoomButton]
        let buttons = kinds.compactMap { standardWindowButton($0) }
        guard let first = buttons.first, let container = first.superview?.superview,
              !styleMask.contains(.fullScreen) else { return }
        let h = first.frame.height
        let top = (Self.barHeight - h) / 2
        var frame = container.frame
        frame.size.height = top + h
        frame.origin.y = self.frame.height - frame.size.height
        container.frame = frame
        for (i, b) in buttons.enumerated() {
            b.setFrameOrigin(NSPoint(x: Self.lightsX + CGFloat(i) * Self.lightsSpacing, y: 0))
        }
    }

    // AppKit lays the title bar out again on these, so re-apply.
    func windowDidResize(_ notification: Notification) { placeTrafficLights() }
    func windowDidBecomeKey(_ notification: Notification) { placeTrafficLights() }
    func windowDidResignKey(_ notification: Notification) { placeTrafficLights() }

    private func pin(_ view: NSView, in root: NSView) {
        view.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(view)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            view.topAnchor.constraint(equalTo: root.topAnchor),
            view.bottomAnchor.constraint(equalTo: root.bottomAnchor),
        ])
    }

    func apply(theme: Theme) {
        webView.apply(theme: theme)
        loading?.rootView = LoadingView(theme: theme)
    }

    func hideLoading() {
        guard let cover = loading else { return }
        loading = nil
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.35
            cover.animator().alphaValue = 0
        }, completionHandler: {
            MainActor.assumeIsolated { cover.removeFromSuperview() }
        })
    }

    // Hide instead of close so playback continues.
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        orderOut(nil)
        return false
    }

    // No traffic lights in full screen, so drop the left padding.
    func windowDidEnterFullScreen(_ notification: Notification) { webView.setFullScreen(true) }
    func windowDidExitFullScreen(_ notification: Notification) {
        webView.setFullScreen(false)
        placeTrafficLights()
    }
}
