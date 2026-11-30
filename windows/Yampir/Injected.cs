using System.Text.Json.Nodes;

namespace Yampir;

/// CSS + JS injected into music.youtube.com. Port of the Mac app's Injected.swift; the
/// differences are only window chrome (buttons on the right) and how messages reach the host.
/// Selectors depend on YouTube's markup and may need updating when it changes.
public static class Injected
{
    public const string BaseCss = """
        /* Room for the minimize / maximize / close buttons at the top right. */
        html:not(.yampir-fullscreen) ytmusic-nav-bar .right-content { padding-right: 150px !important; }
        /* Native-feeling details. */
        html { user-select: none; }
        input, textarea, [contenteditable] { user-select: text; }
        ::-webkit-scrollbar { width: 8px; height: 8px; }
        ::-webkit-scrollbar-thumb { background: rgba(255,255,255,.18); border-radius: 4px; }
        ::-webkit-scrollbar-track { background: transparent; }
        """;

    /// Accent colours for the current look. Only colours and corners change.
    public static string ThemeCss(Theme t)
    {
        var radius = t.ControlRadius() is int r ? $"{r}px" : "50%";
        var css = $$"""
            :root { --yampir-accent: {{t.Accent()}}; --yampir-on-accent: {{t.OnAccent()}}; --yampir-selection: {{t.Selection()}}; }
            ytmusic-player-bar, tp-yt-paper-slider#progress-bar, #progress-bar {
              --paper-slider-active-color: var(--yampir-accent) !important;
              --paper-slider-knob-color: var(--yampir-accent) !important;
              --paper-slider-knob-start-color: var(--yampir-accent) !important;
              --paper-slider-knob-start-border-color: var(--yampir-accent) !important;
            }
            #progress-bar #primaryProgress { background-color: var(--yampir-accent) !important; }
            #progress-bar .slider-knob-inner { background-color: var(--yampir-accent) !important; border-color: var(--yampir-accent) !important; }
            ytmusic-player-bar #play-pause-button { background-color: var(--yampir-accent) !important; border-radius: {{radius}} !important; }
            ytmusic-player-bar #play-pause-button yt-icon,
            ytmusic-player-bar #play-pause-button .yt-icon-shape,
            ytmusic-player-bar #play-pause-button svg { color: var(--yampir-on-accent) !important; fill: var(--yampir-on-accent) !important; }
            ytmusic-chip-cloud-chip-renderer[is-selected] a,
            ytmusic-chip-cloud-chip-renderer[is-selected] .gradient-box { background: var(--yampir-accent) !important; color: var(--yampir-on-accent) !important; }
            ytmusic-guide-entry-renderer[active] tp-yt-paper-item { background-color: var(--yampir-selection) !important; }
            ::selection { background: var(--yampir-accent); color: var(--yampir-on-accent); }
            """;
        if (t == Theme.Night)
        {
            css += """

                body, ytmusic-app, ytmusic-app-layout, #layout, #nav-bar-background, ytmusic-nav-bar,
                #guide-wrapper, #mini-guide-background, #guide-content, ytmusic-browse-response #background {
                  background-color: #0B0305 !important;
                  --ytmusic-general-background-a: #0B0305 !important;
                  --ytmusic-general-background-c: #0B0305 !important;
                }
                ytmusic-player-bar { background-color: #1A070B !important; }
                """;
        }
        return css;
    }

    public static string Script(Theme theme) => $$"""
        (() => {
          if (window.__yampir) return;
          const post = (type, body) => { try { window.chrome.webview.postMessage({ type, body }); } catch (_) {} };
          const style = (id, css) => {
            let s = document.getElementById(id);
            if (!s) { s = document.createElement('style'); s.id = id; (document.head || document.documentElement).appendChild(s); }
            s.textContent = css;
          };
          const apply = () => {
            style('yampir-base', {{Literal(BaseCss)}});
            style('yampir-theme', window.__yampirTheme || {{Literal(ThemeCss(theme))}});
          };
          if (document.head) apply(); else document.addEventListener('DOMContentLoaded', apply);

          const video = () => document.querySelector('video');
          window.__yampir = {
            setTheme: css => { window.__yampirTheme = css; style('yampir-theme', css); },
            toggle: () => {
              const b = document.querySelector('ytmusic-player-bar #play-pause-button');
              if (b) return b.click();
              const v = video(); if (v) v.paused ? v.play() : v.pause();
            },
            next: () => document.querySelector('ytmusic-player-bar .next-button')?.click(),
            previous: () => document.querySelector('ytmusic-player-bar .previous-button')?.click(),
            seek: t => { const v = video(); if (v) v.currentTime = t; },
          };

          // Window dragging: a press on an empty part of the top bar hands the drag to Windows,
          // so snapping and double-click to maximize behave like any title bar.
          const interactive = 'a,button,input,textarea,[role=button],[role=link],[role=tab],' +
            'ytmusic-search-box,tp-yt-paper-icon-button,yt-icon-button,ytmusic-settings-button,img';
          document.addEventListener('mousedown', e => {
            if (e.button !== 0) return;
            const t = e.target;
            const inBar = !!(t.closest && t.closest('ytmusic-nav-bar, #nav-bar-background'));
            const onControl = !!(t.closest && t.closest(interactive));
            // The window buttons float over the top right; a press there must never start a drag.
            if (e.clientX > window.innerWidth - 150) return;
            if (inBar && !onControl) { e.preventDefault(); post('drag', e.detail >= 2 ? 'double' : 'start'); }
          }, true);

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
        """;

    /// A string as a safe JavaScript literal (JSON string, AOT-safe).
    public static string Literal(string s) => JsonValue.Create(s).ToJsonString();
}
