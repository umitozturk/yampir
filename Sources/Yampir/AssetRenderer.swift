import AppKit
import SwiftUI

/// `Yampir --render-assets <dir>`: renders icons, the .iconset, mini players and
/// loading screens to PNG. Used by the build (app icon) and the website.
@MainActor
enum AssetRenderer {
    static func run(into dir: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)

        // App icon set (Swiss is the bundle icon).
        let iconset = dir.appendingPathComponent("AppIcon.iconset")
        try fm.createDirectory(at: iconset, withIntermediateDirectories: true)
        for base in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
                try write(AppIcon(theme: .swiss), scale: CGFloat(base * scale) / 1024, to: iconset.appendingPathComponent(name))
            }
        }

        let sample = NowPlaying()
        sample.setSample(title: "Dönence", artist: "Barış Manço",
                         artwork: render(SampleCover(), scale: 2) ?? NSImage(), position: 102, duration: 249, playing: true)
        let frozen = Date(timeIntervalSinceReferenceDate: 3.4)

        for theme in Theme.allCases {
            ThemeStore.shared.current = theme
            try write(AppIcon(theme: theme), scale: 0.5, to: dir.appendingPathComponent("icon-\(theme.rawValue).png"))
            try write(MiniPlayerView(nowPlaying: sample, controls: nil, frozenAt: frozen).padding(30),
                      scale: 2, to: dir.appendingPathComponent("mini-\(theme.rawValue).png"))
            try write(LoadingView(theme: theme, animated: false).frame(width: 960, height: 600),
                      scale: 1, to: dir.appendingPathComponent("loading-\(theme.rawValue).png"))
            for size in [16, 20, 24, 32, 40, 48, 64, 256] {
                try write(AppIcon(theme: theme, windows: true), scale: CGFloat(size) / 1024,
                          to: dir.appendingPathComponent("win-icon-\(theme.rawValue)-\(size).png"))
            }
            try write(LoadingView(theme: theme, animated: false, platform: "Windows").frame(width: 960, height: 600),
                      scale: 1, to: dir.appendingPathComponent("loading-\(theme.rawValue)-windows.png"))
        }
        ThemeStore.shared.current = .swiss
    }

    private static func render<V: View>(_ view: V, scale: CGFloat) -> NSImage? {
        let r = ImageRenderer(content: view)
        r.scale = scale
        return r.nsImage
    }

    private static func write<V: View>(_ view: V, scale: CGFloat, to url: URL) throws {
        let r = ImageRenderer(content: view)
        r.scale = scale
        guard let cg = r.cgImage else { throw CocoaError(.fileWriteUnknown) }
        let rep = NSBitmapImageRep(cgImage: cg)
        try rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}

/// Placeholder album cover for screenshots (no real artwork is shipped).
private struct SampleCover: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "#F7C6D4"), Color(hex: "#D23C77")], startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(Color(hex: "#FFF1E0")).frame(width: 120).offset(x: 50, y: -40)
            Rectangle().fill(Color(hex: "#7A1240")).frame(height: 70).offset(y: 95)
        }
        .frame(width: 256, height: 256)
        .clipped()
    }
}
