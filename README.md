# Yampir - A tiny app for YouTube Music, on Mac and Windows.

- Edge-to-edge window, media keys, global play/pause shortcut, stays signed in
- Mac: real Mac menus, menu-bar mini player, desktop widget, keeps playing when you close it
- Three looks: Swiss (default), Night Shift, Vinyl — View → Theme on the Mac

Website: https://umitozturk.github.io/yampir

Not affiliated with YouTube or Google. Yampir shows music.youtube.com in a native window; it doesn't download or modify streams.

## Build

Mac: needs Xcode (Swift 6) and [just](https://github.com/casey/just).

```sh
just dev    # build build/Yampir.app and open it
just dmg    # build build/Yampir.dmg
just site-assets  # re-render icons and mini-player screenshots into docs/assets
```

Windows (`windows/`): C# WinUI 3 + WebView2, built by GitHub Actions (`.github/workflows/windows.yml`) into `Yampir-Setup-x64.exe` and `Yampir-Setup-arm64.exe`. `just windows-assets` re-renders its loading screens.

Icons and screenshots are drawn in code (`Sources/Yampir/Artwork.swift`) and rendered with `Yampir --render-assets <dir>`.

## Release

Bump the version in `Resources/Info.plist` and `windows/Yampir/Yampir.csproj`, then:

```sh
just dmg
git tag -a vX.Y.Z -m "Yampir X.Y.Z" && git push origin vX.Y.Z
gh release create vX.Y.Z build/Yampir.dmg --title "Yampir X.Y.Z"
```

Pushing the tag builds the Windows installers and attaches them to the release. The website's download buttons point at the latest release's files.

## License

[GPL-3.0](LICENSE). You can use, change and share Yampir; copies and changed versions must stay open source under the same license.
