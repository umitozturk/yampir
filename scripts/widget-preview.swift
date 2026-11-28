// Renders the medium widget in every look to <out>/widget-<theme>.png for the website.
// Built by scripts/render-widgets.sh together with the widget's own sources.
import SwiftUI
import WidgetKit

@main struct WidgetPreview {
    @MainActor static func main() throws {
        let out = URL(fileURLWithPath: CommandLine.arguments[1])
        let cover = NSImage(size: NSSize(width: 256, height: 256), flipped: false) { r in
            NSGradient(colors: [NSColor(red: 0.97, green: 0.78, blue: 0.83, alpha: 1),
                                NSColor(red: 0.82, green: 0.24, blue: 0.47, alpha: 1)])!.draw(in: r, angle: -45)
            NSColor(red: 1, green: 0.95, blue: 0.88, alpha: 1).setFill()
            NSBezierPath(ovalIn: NSRect(x: 118, y: 120, width: 110, height: 110)).fill()
            NSColor(red: 0.48, green: 0.07, blue: 0.25, alpha: 1).setFill()
            NSBezierPath(rect: NSRect(x: 0, y: 0, width: 256, height: 70)).fill()
            return true
        }
        for theme in Theme.allCases {
            let entry = Entry(date: .now, snapshot: WidgetSnapshot(title: "Dönence", artist: "Barış Manço", isPlaying: true,
                                                                   theme: theme.rawValue, hasCover: true), cover: cover)
            let tile = NowPlayingWidgetView(entry: entry, family: .systemMedium)
                .padding(16)
                .frame(width: 364, height: 170)
                .background(theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
                .padding(24)
            let r = ImageRenderer(content: tile)
            r.scale = 2
            guard let cg = r.cgImage else { throw CocoaError(.fileWriteUnknown) }
            try NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])!
                .write(to: out.appendingPathComponent("widget-\(theme.rawValue).png"))
        }
    }
}
