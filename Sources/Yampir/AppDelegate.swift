import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    private var window: PlayerWindow!
    private let nowPlaying = NowPlaying()
    private var system: SystemNowPlaying!
    private var mini: MiniPlayerController!
    private var widget: WidgetBridge!
    private let updater = Updater()
    private var hotKeys: HotKeys!

    private var player: PlayerWebView { window.webView }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let theme = ThemeStore.shared.current
        window = PlayerWindow(theme: theme)
        system = SystemNowPlaying(nowPlaying: nowPlaying, controls: player)
        mini = MiniPlayerController(nowPlaying: nowPlaying, controls: player) { [weak self] in self?.showWindow() }

        widget = WidgetBridge(controls: player)
        hotKeys = HotKeys(controls: player)
        player.onNowPlaying = { [weak self] data in self?.nowPlaying.update(from: data) }
        player.onReady = { [weak self] in self?.window.hideLoading() }
        nowPlaying.onChange = { [weak self] in
            guard let self else { return }
            system.update()
            widget.update(nowPlaying, theme: ThemeStore.shared.current)
        }

        NSApp.mainMenu = MainMenu.build(app: self, webView: player)
        apply(theme)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        updater.start()
    }

    @objc func checkForUpdates(_ sender: Any?) { updater.checkNow() }
    @objc func toggleOpenAtLogin(_ sender: Any?) { LoginItem.toggle() }
    @objc func reportProblem(_ sender: Any?) { Support.reportProblem() }
    @objc func requestFeature(_ sender: Any?) { Support.requestFeature() }
    @objc func openWebsite(_ sender: Any?) { Support.openWebsite() }
    @objc func toggleGlobalShortcuts(_ sender: Any?) { hotKeys.isEnabled.toggle() }

    // Closing the window only hides it, so music keeps playing.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    // Clicking the Dock icon brings the window back.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { showWindow() }
        return true
    }

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let menu = NSMenu()
        if nowPlaying.hasTrack {
            let current = NSMenuItem(title: "\(nowPlaying.title) — \(nowPlaying.artist)", action: nil, keyEquivalent: "")
            current.isEnabled = false
            menu.addItem(current)
            menu.addItem(.separator())
        }
        for (title, action) in [(nowPlaying.isPlaying ? "Pause" : "Play", #selector(togglePlay)),
                                ("Next", #selector(nextTrack)), ("Previous", #selector(previousTrack))] {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            menu.addItem(item)
        }
        return menu
    }

    func showWindow() {
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    // MARK: Theme

    @objc func selectTheme(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let theme = Theme(rawValue: raw) else { return }
        ThemeStore.shared.current = theme
        apply(theme)
    }

    private func apply(_ theme: Theme) {
        window.apply(theme: theme)
        mini.apply(theme: theme)
        // Swiss uses the bundle's icon; the others swap the Dock icon while running.
        NSApp.applicationIconImage = theme == .swiss ? nil : IconRenderer.image(theme, size: 512)
        widget.update(nowPlaying, theme: theme)
    }

    // MARK: Playback

    @objc func togglePlay() { player.togglePlay() }
    @objc func nextTrack() { player.next() }
    @objc func previousTrack() { player.previous() }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if item.action == #selector(selectTheme(_:)) {
            item.state = (item.representedObject as? String) == ThemeStore.shared.current.rawValue ? .on : .off
        }
        if item.action == #selector(toggleOpenAtLogin(_:)) { item.state = LoginItem.isEnabled ? .on : .off }
        if item.action == #selector(toggleGlobalShortcuts(_:)) { item.state = hotKeys.isEnabled ? .on : .off }
        if item.action == #selector(togglePlay) {
            item.title = nowPlaying.isPlaying ? "Pause" : "Play"
        }
        return true
    }
}
