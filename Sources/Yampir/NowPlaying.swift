import AppKit
import MediaPlayer

/// The current track, as reported by the page.
@MainActor
@Observable
final class NowPlaying {
    private(set) var title = ""
    private(set) var artist = ""
    private(set) var album = ""
    private(set) var artwork: NSImage?
    private(set) var duration: Double = 0
    private(set) var isPlaying = false
    private(set) var position: Double = 0
    private(set) var positionDate = Date()

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private var artworkURL = ""

    var hasTrack: Bool { !title.isEmpty }

    /// Position extrapolated between the page's (throttled) updates.
    func position(at date: Date) -> Double {
        guard isPlaying else { return position }
        return min(duration, position + max(0, date.timeIntervalSince(positionDate)))
    }

    func update(from d: [String: Any]) {
        title = d["title"] as? String ?? ""
        artist = d["artist"] as? String ?? ""
        album = d["album"] as? String ?? ""
        duration = d["duration"] as? Double ?? 0
        isPlaying = d["playing"] as? Bool ?? false
        position = d["position"] as? Double ?? 0
        positionDate = Date()
        loadArtwork(d["artwork"] as? String ?? "")
        onChange?()
    }

    /// Fixed sample data, used when rendering screenshots for the website.
    func setSample(title: String, artist: String, artwork: NSImage, position: Double, duration: Double, playing: Bool) {
        self.title = title
        self.artist = artist
        self.artwork = artwork
        self.position = position
        self.duration = duration
        isPlaying = playing
        positionDate = Date()
    }

    private func loadArtwork(_ urlString: String) {
        guard urlString != artworkURL else { return }
        artworkURL = urlString
        guard let url = URL(string: urlString) else { artwork = nil; return }
        Task {
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  urlString == artworkURL else { return }
            artwork = NSImage(data: data)
            onChange?()
        }
    }
}

/// Media keys, AirPods controls and the Now Playing widget in Control Center.
@MainActor
final class SystemNowPlaying {
    private let nowPlaying: NowPlaying

    init(nowPlaying: NowPlaying, controls: PlayerControls) {
        self.nowPlaying = nowPlaying
        let center = MPRemoteCommandCenter.shared()
        let np = nowPlaying
        center.togglePlayPauseCommand.addTarget { _ in
            Task { @MainActor in controls.togglePlay() }
            return .success
        }
        center.playCommand.addTarget { _ in
            Task { @MainActor in if !np.isPlaying { controls.togglePlay() } }
            return .success
        }
        center.pauseCommand.addTarget { _ in
            Task { @MainActor in if np.isPlaying { controls.togglePlay() } }
            return .success
        }
        center.nextTrackCommand.addTarget { _ in
            Task { @MainActor in controls.next() }
            return .success
        }
        center.previousTrackCommand.addTarget { _ in
            Task { @MainActor in controls.previous() }
            return .success
        }
        center.changePlaybackPositionCommand.addTarget { event in
            guard let e = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            let time = e.positionTime
            Task { @MainActor in controls.seek(to: time) }
            return .success
        }
    }

    func update() {
        let info = MPNowPlayingInfoCenter.default()
        guard nowPlaying.hasTrack else {
            info.nowPlayingInfo = nil
            info.playbackState = .stopped
            return
        }
        var dict: [String: Any] = [
            MPMediaItemPropertyTitle: nowPlaying.title,
            MPMediaItemPropertyArtist: nowPlaying.artist,
            MPMediaItemPropertyAlbumTitle: nowPlaying.album,
            MPMediaItemPropertyPlaybackDuration: nowPlaying.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: nowPlaying.position,
            MPNowPlayingInfoPropertyPlaybackRate: nowPlaying.isPlaying ? 1.0 : 0.0,
        ]
        if let image = nowPlaying.artwork {
            let art = image
            dict[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: art.size) { _ in art }
        }
        info.nowPlayingInfo = dict
        info.playbackState = nowPlaying.isPlaying ? .playing : .paused
    }
}
