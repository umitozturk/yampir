import AppKit
import WebKit

@MainActor
enum MainMenu {
    static func build(app: AppDelegate, webView: WKWebView) -> NSMenu {
        let main = NSMenu()

        main.addSubmenu("Yampir", [
            item("About Yampir", #selector(NSApplication.orderFrontStandardAboutPanel(_:))),
            item("Check for Updates…", #selector(AppDelegate.checkForUpdates(_:)), target: app),
            item("Open at Login", #selector(AppDelegate.toggleOpenAtLogin(_:)), target: app),
            .separator(),
            item("Hide Yampir", #selector(NSApplication.hide(_:)), "h"),
            item("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
            item("Show All", #selector(NSApplication.unhideAllApplications(_:))),
            .separator(),
            item("Quit Yampir", #selector(NSApplication.terminate(_:)), "q"),
        ])

        main.addSubmenu("Edit", [
            item("Undo", Selector(("undo:")), "z"),
            item("Redo", Selector(("redo:")), "z", [.command, .shift]),
            .separator(),
            item("Cut", #selector(NSText.cut(_:)), "x"),
            item("Copy", #selector(NSText.copy(_:)), "c"),
            item("Paste", #selector(NSText.paste(_:)), "v"),
            item("Select All", #selector(NSText.selectAll(_:)), "a"),
        ])

        let themes = NSMenu(title: "Theme")
        for theme in Theme.allCases {
            let entry = item(theme.title, #selector(AppDelegate.selectTheme(_:)), target: app)
            entry.representedObject = theme.rawValue
            themes.addItem(entry)
        }
        let themeItem = NSMenuItem(title: "Theme", action: nil, keyEquivalent: "")
        themeItem.submenu = themes

        main.addSubmenu("View", [
            item("Back", #selector(WKWebView.goBack(_:)), "[", target: webView),
            item("Forward", #selector(WKWebView.goForward(_:)), "]", target: webView),
            item("Reload", #selector(WKWebView.reload(_:)), "r", target: webView),
            .separator(),
            themeItem,
            .separator(),
            item("Enter Full Screen", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control]),
        ])

        main.addSubmenu("Controls", [
            // Same keys as the global shortcuts, so the menu shows people what works everywhere.
            item("Play", #selector(AppDelegate.togglePlay), "p", HotKeys.modifiers, target: app),
            item("Next", #selector(AppDelegate.nextTrack), arrow(NSRightArrowFunctionKey), HotKeys.modifiers, target: app),
            item("Previous", #selector(AppDelegate.previousTrack), arrow(NSLeftArrowFunctionKey), HotKeys.modifiers, target: app),
            .separator(),
            item("Shortcuts Work in All Apps", #selector(AppDelegate.toggleGlobalShortcuts(_:)), target: app),
        ])

        let window = main.addSubmenu("Window", [
            item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"),
            item("Zoom", #selector(NSWindow.performZoom(_:))),
            item("Close", #selector(NSWindow.performClose(_:)), "w"),
        ])
        NSApp.windowsMenu = window

        // Help → GitHub Issues, prefilled with version details.
        NSApp.helpMenu = main.addSubmenu("Help", [
            item("Report a Problem…", #selector(AppDelegate.reportProblem(_:)), target: app),
            item("Request a Feature…", #selector(AppDelegate.requestFeature(_:)), target: app),
            .separator(),
            item("Yampir Website", #selector(AppDelegate.openWebsite(_:)), target: app),
        ])

        return main
    }

    private static func arrow(_ key: Int) -> String {
        String(Character(UnicodeScalar(UInt16(key))!))
    }

    private static func item(_ title: String, _ action: Selector, _ key: String = "",
                             _ modifiers: NSEvent.ModifierFlags = .command, target: AnyObject? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        item.target = target
        return item
    }
}

private extension NSMenu {
    @discardableResult
    func addSubmenu(_ title: String, _ items: [NSMenuItem]) -> NSMenu {
        let submenu = NSMenu(title: title)
        items.forEach(submenu.addItem)
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        parent.submenu = submenu
        addItem(parent)
        return submenu
    }
}
