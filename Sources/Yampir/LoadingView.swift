import SwiftUI

/// Shown over the window until YouTube Music has rendered.
struct LoadingView: View {
    let theme: Theme
    var animated = true
    @State private var on = false

    var body: some View {
        GeometryReader { g in
            ZStack {
                theme.surface
                switch theme {
                case .swiss: swiss(g.size)
                case .night: night(g.size)
                case .vinyl: vinyl(g.size)
                }
            }
            .frame(width: g.size.width, height: g.size.height)
            .clipped()
        }
        .ignoresSafeArea()
        .onAppear { if animated { on = true } }
    }

    private var resting: Bool { !animated || on }

    // Poster: red block, the full name on one line cropped off the right, a small caption block.
    private func swiss(_ size: CGSize) -> some View {
        let margin = max(24, size.width * 0.042)
        let type = size.width * 0.255
        let ink = Color(hex: "#111111")
        return ZStack(alignment: .topLeading) {
            Rectangle().fill(theme.accent)
                .frame(width: size.width * (resting ? 0.38 : 0.3), height: size.height)
                .animation(animated ? .easeInOut(duration: 1.2).repeatForever(autoreverses: true) : nil, value: on)
            VStack(alignment: .leading, spacing: 3) {
                Text("Yampir").font(.system(size: 13, weight: .bold))
                Text("YouTube Music for macOS").font(.system(size: 13))
                Rectangle().frame(width: 150, height: 1).padding(.top, 8)
            }
            .foregroundStyle(ink)
            .offset(x: size.width * 0.38 + margin, y: margin + 16)
            Text("YAMPIR")
                .font(.system(size: type, weight: .black))
                .tracking(-type * 0.045)
                .foregroundStyle(ink)
                .fixedSize()
                .offset(x: margin - type * 0.05, y: size.height - type * 0.86 - margin * 0.4)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    // The fangs, large, with one slow drop from the right canine.
    private func night(_ size: CGSize) -> some View {
        let w = min(size.width, size.height) * 0.62
        return ZStack(alignment: .topLeading) {
            FangMark(color: theme.accent).frame(width: w)
            Circle().fill(Color(hex: "#B3121B"))
                .frame(width: w * 0.022, height: w * 0.03)
                .offset(x: w * 0.675 - w * 0.011, y: w * 0.4 + (animated && on ? w * 0.12 : w * 0.015))
                .opacity(animated ? (on ? 0 : 1) : 1)
                .animation(animated ? .easeIn(duration: 2.4).repeatForever(autoreverses: false) : nil, value: on)
        }
        .frame(width: w, height: w * 0.6, alignment: .topLeading)
    }

    // A record peeking out of the bottom-right corner, like a sleeve.
    private func vinyl(_ size: CGSize) -> some View {
        let s = size.width * 0.78
        return Record(angle: .degrees(on ? 360 : 30))
            .frame(width: s, height: s)
            .animation(animated ? .linear(duration: 3).repeatForever(autoreverses: false) : nil, value: on)
            .position(x: size.width * 0.84, y: size.height * 0.92)
    }
}
