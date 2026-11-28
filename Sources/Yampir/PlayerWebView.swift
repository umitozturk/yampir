import AppKit
import WebKit

/// What the mini player, media keys and menus can ask the player to do.
@MainActor
protocol PlayerControls: AnyObject {
    func togglePlay()
    func next()
    func previous()
    func seek(to seconds: Double)
}

@MainActor
final class PlayerWebView: WKWebView, WKNavigationDelegate, WKUIDelegate, PlayerControls {
    var onNowPlaying: (([String: Any]) -> Void)?
    var onReady: (() -> Void)?

    /// Updated from page JS: true while the pointer is over an empty part of the top bar.
    private var isOverDragRegion = false

    /// Hosts that stay inside the app; any other link opens in the default browser.
    private static let internalHosts = ["music.youtube.com", "youtube.com", "google.com", "gstatic.com", "googleusercontent.com", "youtube-nocookie.com"]

    init(theme: Theme) {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default() // persistent cookies = stay signed in
        config.mediaTypesRequiringUserActionForPlayback = []
        super.init(frame: .zero, configuration: config)

        installScript(theme: theme)
        let handler = WeakMessageHandler(self)
        for name in ["drag", "nowPlaying", "ready"] {
            config.userContentController.add(handler, name: name)
        }
        navigationDelegate = self
        uiDelegate = self
        allowsBackForwardNavigationGestures = true
        underPageBackgroundColor = .clear
        setValue(false, forKey: "drawsBackground")
        // Google blocks sign-in from unknown embedded browsers; present as Safari.
        customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: Theme

    func apply(theme: Theme) {
        installScript(theme: theme) // so reloads keep the theme
        evaluateJavaScript("window.__yampir && window.__yampir.setTheme(\(Injected.literal(Injected.themeCSS(theme))))")
    }

    private func installScript(theme: Theme) {
        let controller = configuration.userContentController
        controller.removeAllUserScripts()
        controller.addUserScript(WKUserScript(source: Injected.script(theme: theme), injectionTime: .atDocumentEnd, forMainFrameOnly: true))
    }

    func setFullScreen(_ on: Bool) {
        evaluateJavaScript("document.documentElement.classList.toggle('yampir-fullscreen', \(on))")
    }

    // MARK: PlayerControls

    func togglePlay() { evaluateJavaScript("window.__yampir && window.__yampir.toggle()") }
    func next() { evaluateJavaScript("window.__yampir && window.__yampir.next()") }
    func previous() { evaluateJavaScript("window.__yampir && window.__yampir.previous()") }
    func seek(to seconds: Double) { evaluateJavaScript("window.__yampir && window.__yampir.seek(\(seconds))") }

    // MARK: Window dragging from the top bar

    override func mouseDown(with event: NSEvent) {
        guard isOverDragRegion, let window else { return super.mouseDown(with: event) }
        if event.clickCount == 2 {
            let action = UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick")
            action == "Minimize" ? window.performMiniaturize(nil) : window.performZoom(nil)
        } else {
            window.performDrag(with: event)
        }
    }

    fileprivate func receive(_ message: WKScriptMessage) {
        switch message.name {
        case "drag": isOverDragRegion = message.body as? Bool ?? false
        case "nowPlaying": if let body = message.body as? [String: Any] { onNowPlaying?(body) }
        case "ready": onReady?()
        default: break
        }
    }

    // MARK: Navigation

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // Fallback for pages without YouTube Music's shell (e.g. Google sign-in).
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in self?.onReady?() }
    }

    private static func isInternal(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else { return true }
        return internalHosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        if action.navigationType == .linkActivated, let url = action.request.url, !Self.isInternal(url) {
            NSWorkspace.shared.open(url)
            return decisionHandler(.cancel)
        }
        decisionHandler(.allow)
    }

    // target="_blank" links: external ones go to the browser, internal ones load here.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard let url = action.request.url else { return nil }
        if Self.isInternal(url) {
            webView.load(action.request)
        } else {
            NSWorkspace.shared.open(url)
        }
        return nil
    }
}

/// Avoids the retain cycle WKUserContentController creates with its handlers.
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: PlayerWebView?
    init(_ target: PlayerWebView) { self.target = target }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        MainActor.assumeIsolated { target?.receive(message) }
    }
}
