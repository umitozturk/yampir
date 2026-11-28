import AppKit

/// Checks GitHub for a newer release. No auto-install: it points people to the release page.
@MainActor
final class Updater {
    private static let api = URL(string: "https://api.github.com/repos/umitozturk/yampir/releases/latest")!
    private static let skippedKey = "UpdaterNotifiedVersion"
    private var timer: Timer?

    private var current: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// Checks now, then once a day. Quiet unless there's something new it hasn't announced yet.
    func start() {
        check(manual: false)
        timer = Timer.scheduledTimer(withTimeInterval: 24 * 60 * 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.check(manual: false) }
        }
    }

    /// From the menu: always answers, even when up to date or offline.
    func checkNow() { check(manual: true) }

    private func check(manual: Bool) {
        Task {
            var request = URLRequest(url: Self.api)
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("Yampir", forHTTPHeaderField: "User-Agent")
            guard let (data, _) = try? await URLSession.shared.data(for: request),
                  let release = try? JSONDecoder().decode(Release.self, from: data) else {
                if manual { alert("Couldn't check for updates", "Check your internet connection and try again.") }
                return
            }
            let latest = release.tagName.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            guard Self.isNewer(latest, than: current) else {
                if manual { alert("Yampir is up to date", "You have the latest version, \(current).") }
                return
            }
            // Announce each version once on its own; the menu item always shows it.
            if !manual, UserDefaults.standard.string(forKey: Self.skippedKey) == latest { return }
            UserDefaults.standard.set(latest, forKey: Self.skippedKey)
            offer(latest, page: release.htmlURL)
        }
    }

    private func offer(_ version: String, page: URL) {
        let a = NSAlert()
        a.messageText = "Yampir \(version) is available"
        a.informativeText = "You have \(current). Download the new version and drag it to Applications to replace this one."
        a.addButton(withTitle: "Download")
        a.addButton(withTitle: "Later")
        NSApp.activate()
        if a.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(page) }
    }

    private func alert(_ title: String, _ text: String) {
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        NSApp.activate()
        a.runModal()
    }

    /// Numeric compare of dotted versions: 0.10.0 is newer than 0.9.1.
    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }
        let y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0
            if l != r { return l > r }
        }
        return false
    }

    private struct Release: Decodable {
        let tagName: String
        let htmlURL: URL
        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case htmlURL = "html_url"
        }
    }
}
