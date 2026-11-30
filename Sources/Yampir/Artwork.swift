import AppKit
import SwiftUI

// MARK: Swiss

/// Bold geometric Y with flat top and bottom. The stem is centred in the rect.
struct SwissY: Shape {
    func path(in r: CGRect) -> Path {
        let w = r.width * 0.26
        let fork = CGPoint(x: r.midX, y: r.minY + r.height * 0.46)
        var stroke = Path()
        stroke.move(to: CGPoint(x: r.minX, y: r.minY - w))
        stroke.addLine(to: fork)
        stroke.addLine(to: CGPoint(x: r.maxX, y: r.minY - w))
        stroke.move(to: fork)
        stroke.addLine(to: CGPoint(x: r.midX, y: r.maxY + w))
        let thick = stroke.strokedPath(StrokeStyle(lineWidth: w, lineCap: .square, lineJoin: .miter))
        return thick.intersection(Path(r))
    }
}

// MARK: Night Shift

/// A sagging upper lip and two canines, drawn as one continuous shape.
struct FangMarkShape: Shape {
    static let aspect: CGFloat = 0.66 // height / width

    func path(in r: CGRect) -> Path {
        let w = r.width
        let band = w * 0.075, sag = w * 0.12
        let y0 = r.minY + band / 2
        func lipY(_ x: CGFloat) -> CGFloat {
            let t = (x - r.minX) / w
            return y0 + 4 * t * (1 - t) * sag
        }
        var lip = Path()
        lip.move(to: CGPoint(x: r.minX + band / 2, y: lipY(r.minX + band / 2)))
        lip.addQuadCurve(to: CGPoint(x: r.maxX - band / 2, y: lipY(r.maxX - band / 2)),
                         control: CGPoint(x: r.midX, y: y0 + 2 * sag))
        var shape = lip.strokedPath(StrokeStyle(lineWidth: band, lineCap: .round))

        let cw = w * 0.17, ch = w * 0.5
        for cx in [r.minX + w * 0.33, r.minX + w * 0.67] {
            let top = lipY(cx) - band * 0.2
            var canine = Canine().path(in: CGRect(x: cx - cw / 2, y: top, width: cw, height: ch))
            if cx > r.midX {
                canine = canine.applying(CGAffineTransform(translationX: 2 * cx, y: 0).scaledBy(x: -1, y: 1))
            }
            shape = shape.union(canine)
        }
        return shape
    }

    /// Tip of the right canine, in points for a mark of the given width.
    static func rightTip(width w: CGFloat) -> CGPoint {
        let band = w * 0.075, sag = w * 0.12, t: CGFloat = 0.67
        let top = band / 2 + 4 * t * (1 - t) * sag - band * 0.2
        return CGPoint(x: w * 0.67 - w * 0.17 * 0.06, y: top + w * 0.5)
    }
}

/// A single canine: wide at the gum, curving to a point.
struct Canine: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addCurve(to: CGPoint(x: r.midX + r.width * 0.06, y: r.maxY),
                   control1: CGPoint(x: r.maxX, y: r.minY + r.height * 0.55),
                   control2: CGPoint(x: r.midX + r.width * 0.25, y: r.maxY - r.height * 0.12))
        p.addCurve(to: CGPoint(x: r.minX, y: r.minY),
                   control1: CGPoint(x: r.minX + r.width * 0.12, y: r.maxY - r.height * 0.3),
                   control2: CGPoint(x: r.minX, y: r.minY + r.height * 0.45))
        p.closeSubpath()
        return p
    }
}

struct FangMark: View {
    var color: Color
    var body: some View {
        FangMarkShape().fill(color).aspectRatio(1 / FangMarkShape.aspect, contentMode: .fit)
    }
}

/// A falling drop.
struct Drop: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addCurve(to: CGPoint(x: r.midX, y: r.maxY),
                   control1: CGPoint(x: r.midX + r.width * 0.15, y: r.minY + r.height * 0.35),
                   control2: CGPoint(x: r.maxX + r.width * 0.1, y: r.maxY))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY),
                   control1: CGPoint(x: r.minX - r.width * 0.1, y: r.maxY),
                   control2: CGPoint(x: r.midX - r.width * 0.15, y: r.minY + r.height * 0.35))
        return p
    }
}

// MARK: Vinyl

/// A pink record. Grooves and label turn with `angle`.
/// The label shows album art when given, otherwise Yampir's own printed label.
struct Record: View {
    var art: NSImage? = nil
    var angle: Angle = .zero

    static let pink = Color(hex: "#FF5FAE")
    static let cream = Color(hex: "#FFF1E0")
    static let cobalt = Color(hex: "#1F2FD0")

    /// Groove radii (fraction of diameter); the heavier rings read as track breaks.
    private static let grooves: [(CGFloat, Bool)] = [
        (0.5, false), (0.55, false), (0.61, true), (0.66, false), (0.71, false),
        (0.79, true), (0.84, false), (0.89, false), (0.95, false),
    ]

    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                Circle().fill(Self.pink)
                ZStack {
                    ForEach(Self.grooves.indices, id: \.self) { i in
                        let (r, gap) = Self.grooves[i]
                        Circle().stroke(Color(hex: "#9C1758").opacity(gap ? 0.5 : 0.22), lineWidth: s * (gap ? 0.007 : 0.0035))
                            .frame(width: s * r)
                    }
                    label(s)
                }
                .rotationEffect(angle)
                Circle().fill(Self.cobalt).frame(width: s * 0.03)
            }
            .frame(width: s, height: s)
            .clipShape(Circle())
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder private func label(_ s: CGFloat) -> some View {
        let d = s * 0.4
        if let art {
            Image(nsImage: art).resizable().scaledToFill()
                .frame(width: d, height: d).clipShape(Circle())
        } else {
            ZStack {
                Circle().fill(Self.cream)
                // The "y" sits in the upper half so the spindle hole never cuts into it.
                Text("y")
                    .font(.system(size: d * 0.34, weight: .black).width(.expanded))
                    .foregroundStyle(Self.cobalt)
                    .offset(y: -d * 0.27)
            }
            .frame(width: d, height: d)
        }
    }
}

// MARK: App icon

/// macOS icon on the standard 1024 grid: 824pt rounded square, soft shadow.
/// `windows`: the same artwork filling the whole square (Windows icons have no margin or shadow).
struct AppIcon: View {
    let theme: Theme
    var windows = false
    private let shape = RoundedRectangle(cornerRadius: 185, style: .continuous)

    var body: some View {
        if windows {
            content
                .frame(width: 824, height: 824)
                .clipShape(RoundedRectangle(cornerRadius: 150, style: .continuous))
                .scaleEffect(1024 / 824)
                .frame(width: 1024, height: 1024)
        } else {
            mac
        }
    }

    private var mac: some View {
        content
            .frame(width: 824, height: 824)
            .overlay(
                // Faint material: a lit top edge, as on Apple's flat icons.
                shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0)],
                                                  startPoint: .top, endPoint: .center), lineWidth: 5)
                    .blendMode(.plusLighter)
            )
            .clipShape(shape)
            .compositingGroup()
            .shadow(color: .black.opacity(0.28), radius: 14, y: 10)
            .frame(width: 1024, height: 1024)
    }

    @ViewBuilder private var content: some View {
        switch theme {
        case .swiss:
            // Red block ends exactly at the centre of the Y's stem; the Y is cropped at the bottom.
            let split: CGFloat = 824 * 0.42
            let yWidth: CGFloat = 520
            ZStack(alignment: .topLeading) {
                Color(hex: "#FAFAF8")
                Color(hex: "#E30613").frame(width: split)
                SwissY().fill(Color(hex: "#111111"))
                    .frame(width: yWidth, height: 660)
                    .offset(x: split - yWidth / 2, y: 196)
            }
            .frame(width: 824, height: 824, alignment: .topLeading)
            .clipped()
        case .night:
            ZStack {
                theme.surface
                FangMark(color: Color(hex: "#F6E9E2")).frame(width: 600).offset(y: 24)
            }
        case .vinyl:
            ZStack {
                theme.surface
                Record().frame(width: 650, height: 650)
            }
        }
    }
}

@MainActor
enum IconRenderer {
    static func image(_ theme: Theme, size: CGFloat) -> NSImage {
        let renderer = ImageRenderer(content: AppIcon(theme: theme))
        renderer.scale = size / 1024
        return renderer.nsImage ?? NSImage()
    }
}

// MARK: Menu bar glyph (template image, adapts to light/dark menu bar)

enum StatusGlyph {
    static func image(_ theme: Theme) -> NSImage {
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { r in
            NSColor.black.setFill()
            NSColor.black.setStroke()
            switch theme {
            case .swiss:
                let p = NSBezierPath()
                p.lineWidth = 2.6
                p.move(to: NSPoint(x: 4, y: 3)); p.line(to: NSPoint(x: 9, y: 9.5)); p.line(to: NSPoint(x: 14, y: 3))
                p.move(to: NSPoint(x: 9, y: 9.5)); p.line(to: NSPoint(x: 9, y: 15.5))
                p.stroke()
            case .night:
                let mark = FangMarkShape().path(in: CGRect(x: 1, y: 4, width: 16, height: 16 * FangMarkShape.aspect))
                NSBezierPath(cgPath: mark.cgPath).fill()
            case .vinyl:
                let p = NSBezierPath(ovalIn: r.insetBy(dx: 2, dy: 2))
                p.append(NSBezierPath(ovalIn: r.insetBy(dx: 7.2, dy: 7.2)))
                p.windingRule = .evenOdd
                p.fill()
            }
            return true
        }
        img.isTemplate = true
        return img
    }
}
