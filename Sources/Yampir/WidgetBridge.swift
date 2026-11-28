import AppKit
import WidgetKit

/// Writes the now-playing snapshot for the widget and asks WidgetKit to refresh,
/// but only when something the widget shows has changed.
@MainActor
final class WidgetBridge {
    private var last: WidgetSnapshot?
    private weak var lastCover: NSImage?
    private var observers: [NSObjectProtocol] = []
    private weak var controls: PlayerControls?

    /// Listens for the widget's buttons.
    init(controls: PlayerControls) {
        self.controls = controls
        let center = DistributedNotificationCenter.default()
        for command in PlayerCommand.allCases {
            observers.append(center.addObserver(forName: command.name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.run(command) }
            })
        }
    }

    private func run(_ command: PlayerCommand) {
        switch command {
        case .toggle: controls?.togglePlay()
        case .next: controls?.next()
        case .previous: controls?.previous()
        }
    }

    func update(_ np: NowPlaying, theme: Theme) {
        let snap = WidgetSnapshot(title: np.title, artist: np.artist, isPlaying: np.isPlaying,
                                  theme: theme.rawValue, hasCover: np.artwork != nil)
        let coverChanged = np.artwork !== lastCover
        guard snap != last || coverChanged else { return }
        last = snap
        lastCover = np.artwork

        let fm = FileManager.default
        try? fm.createDirectory(at: WidgetSnapshot.folder, withIntermediateDirectories: true)
        if coverChanged {
            if let art = np.artwork, let png = Self.png(art, side: 360) {
                try? png.write(to: WidgetSnapshot.coverURL, options: .atomic)
            } else {
                try? fm.removeItem(at: WidgetSnapshot.coverURL)
            }
        }
        if let data = try? JSONEncoder().encode(snap) {
            try? data.write(to: WidgetSnapshot.dataURL, options: .atomic)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Square, downscaled PNG: widgets refuse large images.
    private static func png(_ image: NSImage, side: Int) -> Data? {
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let s = image.size, crop = min(s.width, s.height)
        image.draw(in: NSRect(x: 0, y: 0, width: side, height: side),
                   from: NSRect(x: (s.width - crop) / 2, y: (s.height - crop) / 2, width: crop, height: crop),
                   operation: .copy, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])
    }
}
