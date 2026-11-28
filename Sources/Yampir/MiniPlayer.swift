import AppKit
import SwiftUI

// MARK: View

struct MiniPlayerView: View {
    let nowPlaying: NowPlaying
    let controls: PlayerControls?
    var openApp: () -> Void = {}
    /// Fixed time for static renders (website screenshots); nil = live.
    var frozenAt: Date? = nil

    private var theme: Theme { ThemeStore.shared.current }

    var body: some View {
        let t = theme
        let shape = RoundedRectangle(cornerRadius: t.panelRadius, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            // Swiss: the cover bleeds to the panel edge like a poster; the others inset it.
            if t == .swiss { cover(t, size: 300) }
            VStack(alignment: .leading, spacing: t == .swiss ? 16 : 18) {
                if t != .swiss { cover(t, size: 256) }
                titles(t)
                progress(t)
                transport(t)
            }
            .padding(22)
        }
        .frame(width: 300)
        .foregroundStyle(t.ink)
        .background(t.surface, in: shape)
        .overlay(shape.strokeBorder(Color.white.opacity(t.isDark ? 0.08 : 0), lineWidth: 0.5))
    }

    // MARK: Artwork

    private func cover(_ t: Theme, size: CGFloat) -> some View {
        artwork(t, size: size)
            .onTapGesture(perform: openApp)
            .help("Open Yampir")
    }

    @ViewBuilder private func artwork(_ t: Theme, size: CGFloat) -> some View {
        let art = nowPlaying.artwork
        switch t {
        case .vinyl:
            spinning { angle in Record(art: art, angle: angle) }
                .frame(width: size, height: size)
        case .swiss, .night:
            ZStack {
                if let art {
                    Image(nsImage: art).resizable().scaledToFill()
                } else {
                    t.ink.opacity(0.06)
                    Image(nsImage: StatusGlyph.image(t)).resizable().frame(width: 40, height: 40).opacity(0.25)
                }
            }
            .frame(width: size, height: size)
            // Concentric with the panel: panel radius minus the 22pt inset.
            .clipShape(RoundedRectangle(cornerRadius: max(0, t.panelRadius - 22), style: .continuous))
            .clipped()
        }
    }

    @ViewBuilder private func spinning<C: View>(@ViewBuilder _ content: @escaping (Angle) -> C) -> some View {
        if let frozenAt {
            content(Self.angle(at: frozenAt))
        } else {
            TimelineView(.animation(paused: !nowPlaying.isPlaying)) { ctx in content(Self.angle(at: ctx.date)) }
        }
    }

    private static func angle(at date: Date) -> Angle {
        .degrees(date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10) * 36)
    }

    // MARK: Titles

    private func titles(_ t: Theme) -> some View {
        VStack(alignment: .leading, spacing: t == .swiss ? 6 : 4) {
            Group {
                if t == .swiss {
                    Text(title)
                        .font(.system(size: 30, weight: .black))
                        .textCase(.uppercase)
                        .tracking(-0.9)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                } else {
                    Text(title).font(t.titleFont).lineLimit(1)
                }
            }
            Text(nowPlaying.hasTrack ? nowPlaying.artist : "Pick something in Yampir")
                .font(.system(size: 13, weight: .medium, design: t == .vinyl ? .rounded : .default))
                .opacity(t.secondaryOpacity)
                .lineLimit(1)
        }
    }

    private var title: String { nowPlaying.hasTrack ? nowPlaying.title : "Nothing playing" }

    // MARK: Progress

    @ViewBuilder private func progress(_ t: Theme) -> some View {
        if let frozenAt {
            progressContent(t, at: frozenAt)
        } else {
            TimelineView(.periodic(from: .now, by: 1)) { ctx in progressContent(t, at: ctx.date) }
        }
    }

    private func progressContent(_ t: Theme, at date: Date) -> some View {
        let pos = frozenAt == nil ? nowPlaying.position(at: date) : nowPlaying.position
        let dur = nowPlaying.duration
        let fraction = dur > 0 ? pos / dur : 0
        return VStack(alignment: .leading, spacing: 7) {
            GeometryReader { g in
                let shape = RoundedRectangle(cornerRadius: t == .swiss ? 0 : 2, style: .continuous)
                ZStack(alignment: .leading) {
                    shape.fill(t.ink.opacity(t == .swiss ? 0.1 : 0.2))
                    shape.fill(t.accent).frame(width: g.size.width * fraction)
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onEnded { v in
                    guard dur > 0 else { return }
                    controls?.seek(to: max(0, min(1, v.location.x / g.size.width)) * dur)
                })
            }
            .frame(height: 4)

            HStack {
                Text(Self.time(pos))
                Spacer()
                Text(Self.time(dur))
            }
            .font(.system(size: 12, weight: .medium, design: t == .vinyl ? .rounded : .default).monospacedDigit())
            .opacity(t == .swiss ? 1 : t.secondaryOpacity)
        }
    }

    static func time(_ s: Double) -> String {
        let total = max(0, Int(s.rounded(.down)))
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    // MARK: Transport

    @ViewBuilder private func transport(_ t: Theme) -> some View {
        Group {
            if t == .swiss {
                // Three equal square cells on the grid; play is the red one.
                HStack(spacing: 2) {
                    cell(symbol: "backward.fill", fill: t.ink.opacity(0.1), glyph: t.ink) { controls?.previous() }
                    cell(symbol: nowPlaying.isPlaying ? "pause.fill" : "play.fill", fill: t.accent, glyph: .white) { controls?.togglePlay() }
                    cell(symbol: "forward.fill", fill: t.ink.opacity(0.1), glyph: t.ink) { controls?.next() }
                }
                .frame(height: 48)
            } else {
                HStack(spacing: 40) {
                    iconButton("backward.fill") { controls?.previous() }
                    Button { controls?.togglePlay() } label: {
                        ZStack {
                            Circle().fill(t.playFill)
                            playGlyph(t).foregroundStyle(t.playGlyph)
                        }
                        .frame(width: t == .night ? 48 : 52, height: t == .night ? 48 : 52)
                    }
                    .buttonStyle(.plain)
                    iconButton("forward.fill") { controls?.next() }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .disabled(!nowPlaying.hasTrack)
        .opacity(nowPlaying.hasTrack ? 1 : 0.4)
    }

    private func cell(symbol: String, fill: Color, glyph: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Rectangle().fill(fill)
                Image(systemName: symbol).font(.system(size: 17, weight: .bold)).foregroundStyle(glyph)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private func playGlyph(_ t: Theme) -> some View {
        if !nowPlaying.isPlaying {
            Image(systemName: "play.fill").font(.system(size: 20, weight: .bold)).offset(x: 2)
        } else {
            Image(systemName: "pause.fill").font(.system(size: 20, weight: .bold))
        }
    }

    private func iconButton(_ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 19, weight: .semibold)).frame(width: 36, height: 36).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: Menu bar item + panel

/// Borderless panels can't become key by default; this one can, so it closes on click-away.
private final class MiniPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor
final class MiniPlayerController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let panel: MiniPanel
    private var lastClosed = Date.distantPast
    private var clickMonitor: Any?

    init(nowPlaying: NowPlaying, controls: PlayerControls, openApp: @escaping () -> Void) {
        panel = MiniPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        super.init()

        var close: () -> Void = {}
        let host = NSHostingView(rootView: MiniPlayerView(nowPlaying: nowPlaying, controls: controls, openApp: { close(); openApp() }))
        close = { [weak self] in self?.hide() }
        panel.contentView = host
        panel.setContentSize(host.fittingSize)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.hide() }
        }

        statusItem.button?.target = self
        statusItem.button?.action = #selector(toggle)
        statusItem.button?.toolTip = "Yampir"
    }

    func apply(theme: Theme) {
        statusItem.button?.image = StatusGlyph.image(theme)
        if let host = panel.contentView { panel.setContentSize(host.fittingSize) }
    }

    @objc private func toggle() {
        if panel.isVisible { return hide() }
        // The click that closed the panel (resign key) also lands here; don't reopen.
        guard Date().timeIntervalSince(lastClosed) > 0.25 else { return }
        show()
    }

    private func show() {
        guard let button = statusItem.button, let buttonWindow = button.window else { return }
        if let host = panel.contentView { panel.setContentSize(host.fittingSize) }
        let anchor = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let size = panel.frame.size
        var x = anchor.midX - size.width / 2
        if let screen = buttonWindow.screen?.visibleFrame {
            x = min(max(x, screen.minX + 8), screen.maxX - size.width - 8)
        }
        panel.setFrameTopLeftPoint(NSPoint(x: x, y: anchor.minY - 6))
        panel.makeKeyAndOrderFront(nil)
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.hide() }
        }
    }

    private func hide() {
        guard panel.isVisible else { return }
        panel.orderOut(nil)
        lastClosed = Date()
        if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        clickMonitor = nil
    }
}
