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
    }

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
    func windowDidExitFullScreen(_ notification: Notification) { webView.setFullScreen(false) }
}
