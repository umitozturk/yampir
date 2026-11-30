import SwiftUI

/// Shown over the window until YouTube Music has rendered.
struct LoadingView: View {
    let theme: Theme
    var animated = true
    /// Shown under the name on the Swiss poster; the Windows app's screens are rendered with "Windows".
    var platform = "macOS"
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

    // Poster: red block, the name on one line; letters turn white where they cross the red.
    private func swiss(_ size: CGSize) -> some View {
        let margin = max(24, size.width * 0.042)
        let type = size.width * 0.255
        let block = size.width * (resting ? 0.38 : 0.3)
        let ink = Color(hex: "#111111")

        func word(_ color: Color) -> some View {
            ZStack(alignment: .topLeading) {
                Text("YAMPIR")
                    .font(.system(size: type, weight: .black))
                    .tracking(-type * 0.045)
                    .foregroundStyle(color)
                    .fixedSize()
                    .offset(x: margin - type * 0.05, y: size.height - type * 0.86 - margin * 0.4)
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
        }

        return ZStack(alignment: .topLeading) {
            Rectangle().fill(theme.accent).frame(width: block, height: size.height)
            VStack(alignment: .leading, spacing: 2) {
                Text("Yampir").font(.system(size: 17, weight: .bold))
                Text("YouTube Music for \(platform)").font(.system(size: 17))
            }
            .foregroundStyle(ink)
            .offset(x: size.width * 0.38 + margin, y: margin + 14)
            word(ink)
            word(.white).mask(alignment: .topLeading) { Rectangle().frame(width: block, height: size.height) }
        }
        .animation(animated ? .easeInOut(duration: 1.2).repeatForever(autoreverses: true) : nil, value: on)
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    // The fangs, one slow drop from the right canine, and the name underneath.
    private func night(_ size: CGSize) -> some View {
        let w = min(size.width * 0.34, size.height * 0.5)
        let tip = FangMarkShape.rightTip(width: w)
        let drop = CGSize(width: w * 0.045, height: w * 0.065)
        return VStack(spacing: 0) {
            Spacer()
            ZStack(alignment: .topLeading) {
                FangMark(color: theme.accent).frame(width: w)
                Drop().fill(Color(hex: "#B3121B"))
                    .frame(width: drop.width, height: drop.height)
                    .offset(x: tip.x - drop.width / 2, y: tip.y + (animated && on ? w * 0.16 : w * 0.01))
                    .opacity(animated && on ? 0 : 1)
                    .animation(animated ? .easeIn(duration: 2.4).repeatForever(autoreverses: false) : nil, value: on)
            }
            .frame(width: w, height: w * FangMarkShape.aspect + w * 0.2, alignment: .topLeading)
            Spacer()
            Text("Yampir")
                .font(.system(size: 22, weight: .semibold, design: .serif).italic())
                .foregroundStyle(theme.ink.opacity(0.7))
                .padding(.bottom, max(28, size.height * 0.07))
        }
        .frame(width: size.width, height: size.height)
    }

    // A record half out of its sleeve, behind the name.
    private func vinyl(_ size: CGSize) -> some View {
        let s = size.height * 1.05
        let margin = max(24, size.width * 0.042)
        let type = size.width * 0.2
        return ZStack(alignment: .topLeading) {
            Record(angle: .degrees(on ? 360 : 30))
                .frame(width: s, height: s)
                .animation(animated ? .linear(duration: 3).repeatForever(autoreverses: false) : nil, value: on)
                .position(x: size.width * 0.78, y: size.height * 0.5)
            Text("yampir")
                .font(.system(size: type, weight: .black).width(.expanded))
                .tracking(-type * 0.04)
                .foregroundStyle(theme.ink)
                .fixedSize()
                .offset(x: margin - type * 0.04, y: size.height - type * 1.08 - margin * 0.3)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }
}
