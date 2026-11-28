import AppKit
import SwiftUI

/// The three looks. Swiss is the default; the others are user-selectable in View → Theme.
enum Theme: String, CaseIterable, Identifiable {
    case swiss, night, vinyl

    var id: String { rawValue }

    var title: String {
        switch self {
        case .swiss: "Swiss"
        case .night: "Night Shift"
        case .vinyl: "Vinyl"
        }
    }

    // MARK: Palette (hex so the same values feed CSS and native views)

    /// Progress, play button, highlights.
    var accentHex: String {
        switch self { case .swiss: "#E30613"; case .night: "#F4E6D6"; case .vinyl: "#FF5FAE" }
    }
    /// Text/icons drawn on top of the accent.
    var onAccentHex: String {
        switch self { case .swiss: "#FFFFFF"; case .night: "#2A0910"; case .vinyl: "#10155C" }
    }
    /// Background of the things we fully own: mini player, loading screen, icon.
    var surfaceHex: String {
        switch self { case .swiss: "#FFFFFF"; case .night: "#2A0910"; case .vinyl: "#1F2FD0" }
    }
    var inkHex: String {
        switch self { case .swiss: "#111111"; case .night: "#F6E9E2"; case .vinyl: "#FFFFFF" }
    }
    /// Selected item in YouTube Music's sidebar.
    var selectionHex: String {
        switch self { case .swiss: "#E30613"; case .night: "#3A0D16"; case .vinyl: "#1F2FD0" }
    }

    var accent: Color { Color(hex: accentHex) }
    var onAccent: Color { Color(hex: onAccentHex) }
    var surface: Color { Color(hex: surfaceHex) }
    var ink: Color { Color(hex: inkHex) }
    var isDark: Bool { self != .swiss }

    // MARK: Shape + type

    /// Corner radius for controls; nil means fully round.
    var controlRadius: CGFloat? { self == .swiss ? 0 : nil }
    var panelRadius: CGFloat {
        switch self { case .swiss: 0; case .night: 28; case .vinyl: 20 }
    }
    /// Opacity of secondary text (artist, times) on the theme surface.
    var secondaryOpacity: Double {
        switch self { case .swiss: 0.6; case .night: 0.7; case .vinyl: 0.75 }
    }
    /// Mini player play button: fill and glyph.
    var playFill: Color { self == .vinyl ? .white : accent }
    var playGlyph: Color { self == .vinyl ? surface : onAccent }

    var titleFont: Font {
        switch self {
        case .swiss: .system(size: 19, weight: .black)
        case .night: .system(size: 23, weight: .semibold, design: .serif).italic()
        case .vinyl: .system(size: 21, weight: .heavy, design: .rounded)
        }
    }
}

@MainActor
@Observable
final class ThemeStore {
    static let shared = ThemeStore()

    var current: Theme {
        didSet { UserDefaults.standard.set(current.rawValue, forKey: "theme") }
    }

    private init() {
        current = UserDefaults.standard.string(forKey: "theme").flatMap(Theme.init) ?? .swiss
    }
}

extension Color {
    init(hex: String) {
        self.init(nsColor: NSColor(hex: hex))
    }
}

extension NSColor {
    convenience init(hex: String) {
        let value = UInt32(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0
        self.init(srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
                  green: CGFloat((value >> 8) & 0xFF) / 255,
                  blue: CGFloat(value & 0xFF) / 255,
                  alpha: 1)
    }
}
