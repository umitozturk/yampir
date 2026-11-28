import Foundation

/// CSS + JS injected into music.youtube.com.
/// Selectors depend on YouTube's markup and may need updating when it changes.
enum Injected {
    static let baseCSS = """
    /* Make room for the traffic lights. */
    /* Room for the traffic lights: shift the whole left group, don't squeeze it (padding made the logo overflow into the search box). */
    html:not(.yampir-fullscreen) ytmusic-nav-bar .left-content { margin-left: 72px !important; flex-shrink: 0 !important; }
    /* YouTube reserves 100px on the right; keep the avatar near the window edge. */
    ytmusic-nav-bar .right-content { padding-right: 16px !important; }
    /* Native-feeling details. */
    html { -webkit-user-select: none; }
    input, textarea, [contenteditable] { -webkit-user-select: text; }
    ::-webkit-scrollbar { width: 8px; height: 8px; }
    ::-webkit-scrollbar-thumb { background: rgba(255,255,255,.18); border-radius: 4px; }
    ::-webkit-scrollbar-track { background: transparent; }
    """

    /// Accent colours for the current theme. Only colours and corners change;
    /// layout stays YouTube Music's own so updates on their side break little.
    static func themeCSS(_ t: Theme) -> String {
        let radius = t.controlRadius.map { "\(Int($0))px" } ?? "50%"
        var css = """
        :root { --yampir-accent: \(t.accentHex); --yampir-on-accent: \(t.onAccentHex); --yampir-selection: \(t.selectionHex); }
        ytmusic-player-bar, tp-yt-paper-slider#progress-bar, #progress-bar {
          --paper-slider-active-color: var(--yampir-accent) !important;
          --paper-slider-knob-color: var(--yampir-accent) !important;
          --paper-slider-knob-start-color: var(--yampir-accent) !important;
          --paper-slider-knob-start-border-color: var(--yampir-accent) !important;
        }
        #progress-bar #primaryProgress { background-color: var(--yampir-accent) !important; }
        #progress-bar .slider-knob-inner { background-color: var(--yampir-accent) !important; border-color: var(--yampir-accent) !important; }
        ytmusic-player-bar #play-pause-button { background-color: var(--yampir-accent) !important; border-radius: \(radius) !important; }
        ytmusic-player-bar #play-pause-button yt-icon,
        ytmusic-player-bar #play-pause-button .yt-icon-shape,
        ytmusic-player-bar #play-pause-button svg { color: var(--yampir-on-accent) !important; fill: var(--yampir-on-accent) !important; }
        ytmusic-chip-cloud-chip-renderer[is-selected] a,
        ytmusic-chip-cloud-chip-renderer[is-selected] .gradient-box { background: var(--yampir-accent) !important; color: var(--yampir-on-accent) !important; }
        ytmusic-guide-entry-renderer[active] tp-yt-paper-item { background-color: var(--yampir-selection) !important; }
        ::selection { background: var(--yampir-accent); color: var(--yampir-on-accent); }
        """
        if t == .night {
            css += """

            body, ytmusic-app, ytmusic-app-layout, #layout, #nav-bar-background, ytmusic-nav-bar,
            #guide-wrapper, #mini-guide-background, #guide-content, ytmusic-browse-response #background {
              background-color: #0B0305 !important;
              --ytmusic-general-background-a: #0B0305 !important;
              --ytmusic-general-background-c: #0B0305 !important;
            }
            ytmusic-player-bar { background-color: #1A070B !important; }
            """
        }
        return css
    }

    static func script(theme: Theme) -> String {
        """
        (() => {
          if (window.__yampir) return;
          const post = (name, body) => { try { window.webkit.messageHandlers[name].postMessage(body); } catch (_) {} };
          const style = (id, css) => {
            let s = document.getElementById(id);
            if (!s) { s = document.createElement('style'); s.id = id; (document.head || document.documentElement).appendChild(s); }
            s.textContent = css;
          };
          style('yampir-base', \(literal(baseCSS)));
          style('yampir-theme', \(literal(themeCSS(theme))));

          const video = () => document.querySelector('video');
          window.__yampir = {
            setTheme: css => style('yampir-theme', css),
            toggle: () => {
              const b = document.querySelector('ytmusic-player-bar #play-pause-button');
              if (b) return b.click();
              const v = video(); if (v) v.paused ? v.play() : v.pause();
            },
            next: () => document.querySelector('ytmusic-player-bar .next-button')?.click(),
            previous: () => document.querySelector('ytmusic-player-bar .previous-button')?.click(),
            seek: t => { const v = video(); if (v) v.currentTime = t; },
          };

          // Window dragging: report when the pointer is over an empty part of the top bar.
          const interactive = 'a,button,input,textarea,[role=button],[role=link],[role=tab],' +
            'ytmusic-search-box,tp-yt-paper-icon-button,yt-icon-button,ytmusic-settings-button,img';
          let lastDrag = null;
          const drag = v => { if (v !== lastDrag) { lastDrag = v; post('drag', v); } };
          document.addEventListener('mousemove', e => {
            const t = e.target;
            const inBar = !!(t.closest && t.closest('ytmusic-nav-bar, #nav-bar-background'));
            const onControl = !!(t.closest && t.closest(interactive));
            drag((inBar && !onControl) || (e.clientY < 28 && !onControl));
          }, { passive: true });
          document.addEventListener('mouseleave', () => drag(false));

          // Now playing: read the Media Session metadata YouTube Music already publishes.
          let lastKey = '';
          const send = force => {
            const v = video();
            const md = navigator.mediaSession && navigator.mediaSession.metadata;
            const art = md && md.artwork && md.artwork.length ? md.artwork[md.artwork.length - 1].src : '';
            const d = {
              title: md ? md.title : '', artist: md ? md.artist : '', album: md ? md.album : '', artwork: art,
              position: v ? v.currentTime : 0,
              duration: v && isFinite(v.duration) ? v.duration : 0,
              playing: !!(v && !v.paused && !v.ended),
            };
            const key = [d.title, d.artist, d.artwork, d.playing, Math.round(d.duration), Math.floor(d.position / 5)].join('|');
            if (force || key !== lastKey) { lastKey = key; post('nowPlaying', d); }
          };
          setInterval(() => send(false), 1000);
          ['play', 'pause', 'seeked', 'loadedmetadata', 'ended'].forEach(e =>
            document.addEventListener(e, () => setTimeout(() => send(true), 60), true));

          // Ready: the app shell has rendered (or we give up waiting).
          const t0 = Date.now();
          const ready = setInterval(() => {
            if (document.querySelector('ytmusic-player-bar, ytmusic-nav-bar') || Date.now() - t0 > 10000) {
              clearInterval(ready); post('ready', true);
            }
          }, 150);
        })();
        """
    }

    /// A string as a safe JavaScript literal.
    static func literal(_ s: String) -> String {
        let data = (try? JSONEncoder().encode(s)) ?? Data("\"\"".utf8)
        return String(decoding: data, as: UTF8.self)
    }
}
