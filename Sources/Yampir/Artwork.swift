import AppKit
import SwiftUI

// MARK: Shared shapes

/// Two fangs: straight from the gum line, then a curved taper to a point.
/// Night Shift's signature: icon, pause button, menu bar, loading screen.
struct Fangs: Shape {
    func path(in r: CGRect) -> Path {
        let bw = r.width * 0.4, h = r.height
        var p = Path()
        for x in [r.minX, r.maxX - bw] {
            p.move(to: CGPoint(x: x, y: r.minY))
            p.addLine(to: CGPoint(x: x + bw, y: r.minY))
            p.addLine(to: CGPoint(x: x + bw, y: r.minY + h * 0.42))
            p.addQuadCurve(to: CGPoint(x: x + bw * 0.5, y: r.maxY), control: CGPoint(x: x + bw, y: r.minY + h * 0.82))
            p.addQuadCurve(to: CGPoint(x: x, y: r.minY + h * 0.42), control: CGPoint(x: x, y: r.minY + h * 0.82))
            p.closeSubpath()
        }
        return p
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

/// A smiling upper lip with two canines near its ends: the Night Shift mark.
struct FangMark: View {
    var color: Color
    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let lip = Path { p in
                p.move(to: CGPoint(x: 0, y: 0))
                p.addQuadCurve(to: CGPoint(x: w, y: 0), control: CGPoint(x: w / 2, y: w * 0.22))
            }
            ZStack(alignment: .topLeading) {
                lip.stroke(color, style: StrokeStyle(lineWidth: w * 0.045, lineCap: .round))
                Canine().fill(color).frame(width: w * 0.15, height: w * 0.34).offset(x: w * 0.24, y: w * 0.06)
                Canine().fill(color).frame(width: w * 0.15, height: w * 0.34).scaleEffect(x: -1).offset(x: w * 0.61, y: w * 0.06)
            }
        }
        .aspectRatio(1 / 0.42, contentMode: .fit)
    }
}

/// A pink record. Grooves and label turn with `angle`; the sheen stays put like real light.
struct Record: View {
    var art: NSImage? = nil
    var angle: Angle = .zero

    /// Groove radii (fraction of diameter); the wider gaps read as track breaks.
    private static let grooves: [(CGFloat, Bool)] = [
        (0.56, false), (0.60, false), (0.64, false), (0.70, true), (0.74, false),
        (0.78, false), (0.85, true), (0.89, false), (0.93, false), (0.975, false),
    ]

    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                Circle().fill(Color(hex: "#FF5FAE"))
                ZStack {
                    ForEach(Self.grooves.indices, id: \.self) { i in
                        let (r, gap) = Self.grooves[i]
                        Circle().stroke(Color.black.opacity(gap ? 0.22 : 0.11), lineWidth: s * (gap ? 0.008 : 0.003))
                            .frame(width: s * r)
                    }
                    Group {
                        if let art {
                            Image(nsImage: art).resizable().scaledToFill()
                        } else {
                            Color.white
                        }
                    }
                    .frame(width: s * 0.5, height: s * 0.5)
                    .clipShape(Circle())
                }
                .rotationEffect(angle)
                Circle().fill(AngularGradient(
                    gradient: Gradient(stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .white.opacity(0.32), location: 0.06),
                        .init(color: .clear, location: 0.14),
                        .init(color: .clear, location: 1),
                    ]),
                    center: .center, angle: .degrees(-70)))
                Circle().fill(Color(hex: "#1F2FD0")).frame(width: s * 0.035)
            }
            .frame(width: s, height: s)
            .clipShape(Circle())
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: App icon

/// macOS icon on the standard 1024 grid: 824pt rounded square, soft shadow.
struct AppIcon: View {
    let theme: Theme
    private let shape = RoundedRectangle(cornerRadius: 185, style: .continuous)

    var body: some View {
        content
            .frame(width: 824, height: 824)
            .clipShape(shape)
            .shadow(color: .black.opacity(0.28), radius: 14, y: 10)
            .frame(width: 1024, height: 1024)
    }

    @ViewBuilder private var content: some View {
        switch theme {
        case .swiss:
            // The loading poster in miniature: red block, white field, one black Y cropped at the bottom.
            ZStack(alignment: .bottomLeading) {
                Color.white
                Color(hex: "#E30613").frame(width: 824 * 0.42)
                Text("Y")
                    .font(.system(size: 860, weight: .black))
                    .foregroundStyle(Color(hex: "#111111"))
                    .fixedSize()
                    .offset(x: 70, y: 200)
            }
            .frame(width: 824, height: 824, alignment: .bottomLeading)
        case .night:
            ZStack {
                theme.surface
                FangMark(color: Color(hex: "#F6E9E2")).frame(width: 560).offset(y: 20)
            }
        case .vinyl:
            ZStack {
                theme.surface
                Record().frame(width: 640, height: 640)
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
                NSBezierPath(roundedRect: NSRect(x: 2, y: 3, width: 14, height: 1.6), xRadius: 0.8, yRadius: 0.8).fill()
                for x: CGFloat in [4.6, 9.6] {
                    let p = NSBezierPath()
                    p.move(to: NSPoint(x: x, y: 4)); p.line(to: NSPoint(x: x + 3.8, y: 4))
                    p.line(to: NSPoint(x: x + 3.8, y: 8.5))
                    p.curve(to: NSPoint(x: x + 1.9, y: 15), controlPoint1: NSPoint(x: x + 3.8, y: 12), controlPoint2: NSPoint(x: x + 2.6, y: 14))
                    p.curve(to: NSPoint(x: x, y: 8.5), controlPoint1: NSPoint(x: x + 1.2, y: 14), controlPoint2: NSPoint(x: x, y: 12))
                    p.close(); p.fill()
                }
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
