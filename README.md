# Yampir

A tiny native Mac app for YouTube Music. Under 1 MB.

- Edge-to-edge window, real Mac menus, keeps playing when you close it
- Menu-bar mini player
- Media keys, AirPods and Control Center
- Three looks: Swiss (default), Night Shift, Vinyl — View → Theme

Website: https://umitozturk.github.io/yampir

Not affiliated with YouTube or Google. Yampir shows music.youtube.com in a native window; it doesn't download or modify streams.

## Build

Needs Xcode (Swift 6) and [just](https://github.com/casey/just).

```sh
just dev    # build build/Yampir.app and open it
just dmg    # build build/Yampir.dmg
just site-assets  # re-render icons and mini-player screenshots into docs/assets
```

Icons and screenshots are drawn in code (`Sources/Yampir/Artwork.swift`) and rendered with `Yampir --render-assets <dir>`.

## Release

```sh
just dmg
gh release create vX.Y.Z build/Yampir.dmg --title "Yampir X.Y.Z"
```

The website's download button points at the latest release's `Yampir.dmg`.
