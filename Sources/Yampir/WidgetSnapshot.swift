import AppKit
import Foundation

/// What the desktop widget shows. The app writes it; the widget extension reads it.
/// Shared through a plain folder because ad-hoc signing can't use an App Group.
struct WidgetSnapshot: Codable, Equatable {
    var title: String
    var artist: String
    var isPlaying: Bool
    var theme: String
    var hasCover: Bool

    /// ~/Library/Application Support/Yampir/Widget, using the real home even inside the widget's sandbox.
    static var folder: URL {
        let home = getpwuid(getuid()).flatMap { String(validatingCString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(fileURLWithPath: home).appendingPathComponent("Library/Application Support/Yampir/Widget", isDirectory: true)
    }
    static var dataURL: URL { folder.appendingPathComponent("now-playing.json") }
    static var coverURL: URL { folder.appendingPathComponent("cover.png") }

    static func read() -> WidgetSnapshot? {
        guard let data = try? Data(contentsOf: dataURL) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    static func readCover() -> NSImage? {
        NSImage(contentsOf: coverURL)
    }
}

/// Commands from the widget's buttons to the running app. A sandboxed widget may post
/// distributed notifications (name only, no payload), which is all a command needs.
enum PlayerCommand: String, CaseIterable {
    case toggle, next, previous

    var name: Notification.Name { Notification.Name("app.yampir.command.\(rawValue)") }

    func send() {
        DistributedNotificationCenter.default().postNotificationName(name, object: nil, userInfo: nil, deliverImmediately: true)
    }
}
