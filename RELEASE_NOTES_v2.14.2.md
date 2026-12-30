# Gadalka Desktop v2.14.2 (2026-12-30)

Flagship multi-platform desktop release for **Gadalka.tv** (`https://app.gadalka.tv/`).

## Highlights

- **macOS Universal Native App (`arm64` + `x86_64`):**
  - Native Swift/AppKit + `WKWebView` window with obsidian titlebar (`#08070B`), minimum `420×720` / default `1180×820`
  - Persistent `WKWebsiteDataStore.default()` for seamless profile, session, chat, and offline storage
  - Built-in graceful offline screen with instant retry
  - Native menu bar with **Rituals** keyboard shortcuts (`⌘1` Tarot, `⌘2` Kumalak 41, `⌘3` Dream Journal, `⌘4` Private Chat, `⌘5` TV Mode)
  - Available via `brew tap Smolgrad/tap && brew install --cask gadalka`
- **Windows (`MSIX` + WinGet v1.6.0):**
  - Fresh `Gadalka-2.14.2-neutral.msix` (`Gadalka.tv.Gadalka.tvTarotDreams_q4w6z6r7nrpam`)
  - Complete WinGet v1.6.0 multi-file manifests (`version`, `installer`, `en-US`, `ru-RU`)
- **Linux (`.deb` + Flathub + Snap):**
  - Installable `Gadalka-2.14.2-linux.deb` launcher opening `https://app.gadalka.tv/` in standalone app mode with desktop quick actions
  - Validated Flathub manifest (`tv.gadalka.app.yaml`) and AppStream `metainfo.xml` (`18+` OARS metadata, HTTPS screenshots, 512×512 icon)
  - Snapcraft `core24` strict confinement manifest

## Checksums (`SHA-256`)

| Artifact | Platform | SHA-256 |
| --- | --- | --- |
| `Gadalka-2.14.2-macOS.dmg` | macOS Universal (`arm64` + `x86_64`) | `574a0cf6d1a4b5202d3e28650efee3c0fca3e13c06ad8e0096c4af9512be07d2` |
| `Gadalka-2.14.2-macOS.zip` | macOS Universal (`arm64` + `x86_64`) | `6cdaf3713b23279d56d88ca7b72daa37041c359b5c01b131c06bb0313c1e5869` |
| `Gadalka-2.14.2-neutral.msix` | Windows 10/11 (`neutral`) | `086b2299a8abade32550fa46646c778d9a5d74689fae81d521a2860fd652c0bb` |
| `Gadalka-2.14.2-linux.deb` | Debian / Ubuntu (`all`) | `65dbbf5a3b757112d720c370604438b20eb17aac0e9bc9e8e996bbf06e928006` |
