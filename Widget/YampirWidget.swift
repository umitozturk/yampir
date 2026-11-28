import SwiftUI
import WidgetKit

// Desktop widget: what's playing in Yampir, in the app's current look.
// Data comes from WidgetSnapshot, written by the app on every track or theme change.

struct Entry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
    let cover: NSImage?

    var theme: Theme { snapshot.flatMap { Theme(rawValue: $0.theme) } ?? .swiss }
    var isEmpty: Bool { (snapshot?.title ?? "").isEmpty }
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: .now, snapshot: WidgetSnapshot(title: "Dönence", artist: "Barış Manço", isPlaying: true, theme: "swiss", hasCover: false), cover: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(current())
    }

    // No schedule: the app asks WidgetKit to reload when something changes.
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [current()], policy: .never))
    }

    private func current() -> Entry {
        let snap = WidgetSnapshot.read()
        return Entry(date: .now, snapshot: snap, cover: snap?.hasCover == true ? WidgetSnapshot.readCover() : nil)
    }
}

struct NowPlayingWidgetView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let t = entry.theme
        Group {
            if entry.isEmpty {
                empty(t)
            } else if family == .systemSmall {
                small(t)
            } else {
                medium(t)
            }
        }
        .foregroundStyle(t.ink)
        .containerBackground(for: .widget) { t.surface }
    }

    // Small: cover on top, one line each of title and artist.
    private func small(_ t: Theme) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                cover(t).frame(width: 74, height: 74)
                Spacer(minLength: 0)
                playButton(t, size: 34)
            }
            Spacer(minLength: 0)
            titles(t, titleSize: 15, lines: 1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // Medium: cover left, titles and state right.
    private func medium(_ t: Theme) -> some View {
        HStack(spacing: 16) {
            cover(t).frame(maxHeight: .infinity).aspectRatio(1, contentMode: .fit)
            VStack(alignment: .leading, spacing: 0) {
                state(t)
                Spacer(minLength: 0)
                titles(t, titleSize: t == .swiss ? 20 : 18, lines: 2)
                Spacer(minLength: 8)
                transport(t)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private func titles(_ t: Theme, titleSize: CGFloat, lines: Int) -> some View {
        let title = entry.snapshot?.title ?? ""
        return VStack(alignment: .leading, spacing: 2) {
            Text(t == .swiss ? title.uppercased() : title)
                .font(font(t, size: titleSize))
                .lineLimit(lines)
                .minimumScaleFactor(0.8)
            Text(entry.snapshot?.artist ?? "")
                .font(.system(size: 12, weight: .medium))
                .opacity(t.secondaryOpacity)
                .lineLimit(1)
        }
    }

    private var playing: Bool { entry.snapshot?.isPlaying == true }

    // Previous, play/pause, next. Same shapes as the mini player: a red square in Swiss, round elsewhere.
    private func transport(_ t: Theme) -> some View {
        HStack(spacing: 18) {
            Button(intent: PreviousTrackIntent()) { glyph("backward.fill") }.buttonStyle(.plain)
            playButton(t, size: 36)
            Button(intent: NextTrackIntent()) { glyph("forward.fill") }.buttonStyle(.plain)
        }
    }

    private func glyph(_ name: String) -> some View {
        Image(systemName: name).font(.system(size: 15, weight: .bold)).frame(width: 28, height: 28).contentShape(Rectangle())
    }

    private func playButton(_ t: Theme, size: CGFloat) -> some View {
        Button(intent: TogglePlayIntent()) {
            ZStack {
                if t == .swiss { Rectangle().fill(t.accent) } else { Circle().fill(t.playFill) }
                Image(systemName: playing ? "pause.fill" : "play.fill")
                    .font(.system(size: size * 0.38, weight: .bold))
                    .foregroundStyle(t == .swiss ? Color.white : t.playGlyph)
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
    }

    private func state(_ t: Theme) -> some View {
        HStack(spacing: 6) {
            Image(systemName: playing ? "play.fill" : "pause.fill").font(.system(size: 9, weight: .bold))
            Text(playing ? "Now playing" : "Paused").font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(t == .swiss ? t.accent : t.ink.opacity(0.75))
    }

    private func font(_ t: Theme, size: CGFloat) -> Font {
        switch t {
        case .swiss: .system(size: size, weight: .black)
        case .night: .system(size: size + 2, weight: .semibold, design: .serif).italic()
        case .vinyl: .system(size: size, weight: .black).width(.expanded)
        }
    }

    @ViewBuilder private func cover(_ t: Theme) -> some View {
        if t == .vinyl {
            Record(art: entry.cover)
        } else {
            let radius: CGFloat = t == .swiss ? 0 : 10
            Group {
                if let img = entry.cover {
                    Image(nsImage: img).resizable().scaledToFill()
                } else {
                    t.ink.opacity(0.1)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        }
    }

    // Nothing playing yet: the look's mark and a hint.
    private func empty(_ t: Theme) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            mark(t).frame(width: 40, height: 40)
            Spacer(minLength: 0)
            Text("Yampir").font(font(t, size: 17))
            Text("Nothing playing").font(.system(size: 12)).opacity(t.secondaryOpacity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder private func mark(_ t: Theme) -> some View {
        switch t {
        case .swiss: SwissY().fill(t.accent)
        case .night: FangMark(color: t.ink)
        case .vinyl: Record()
        }
    }
}

struct NowPlayingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "app.yampir.now-playing", provider: Provider()) { entry in
            NowPlayingWidgetView(entry: entry)
        }
        .configurationDisplayName("Now Playing")
        .description("What's playing in Yampir.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct YampirWidgets: WidgetBundle {
    var body: some Widget { NowPlayingWidget() }
}
