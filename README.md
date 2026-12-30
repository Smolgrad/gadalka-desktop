# Gadalka Desktop (`v2.14.2`)

Official desktop packaging, native macOS wrapper source, and store distribution manifests for the flagship **Gadalka.tv** application (<https://app.gadalka.tv/>).

*Intended for adults aged 18+ for calm daily reflection, cultural exploration, dream journaling, and entertainment.*

## Downloads & Package Managers (`v2.14.2`)

### macOS (Universal `arm64` + `x86_64`, macOS 13+)

- **Homebrew Cask:**
  ```bash
  brew tap Smolgrad/tap
  brew install --cask gadalka
  ```
- **Direct DMG:** [Gadalka-2.14.2-macOS.dmg](https://app.gadalka.tv/downloads/Gadalka-2.14.2-macOS.dmg)
  - SHA-256: `574a0cf6d1a4b5202d3e28650efee3c0fca3e13c06ad8e0096c4af9512be07d2`
- **Direct ZIP:** [Gadalka-2.14.2-macOS.zip](https://app.gadalka.tv/downloads/Gadalka-2.14.2-macOS.zip)
  - SHA-256: `6cdaf3713b23279d56d88ca7b72daa37041c359b5c01b131c06bb0313c1e5869`
- **Update Feed JSON:** <https://app.gadalka.tv/downloads/latest-mac.json>

### Windows 10/11 (MSIX + WinGet v1.6.0)

- **Direct MSIX (`neutral`):** [Gadalka-2.14.2-neutral.msix](https://app.gadalka.tv/downloads/Gadalka-2.14.2-neutral.msix)
  - SHA-256: `086B2299A8ABADE32550FA46646C778D9A5D74689FAE81D521A2860FD652C0BB`
  - PackageFamilyName: `Gadalka.tv.Gadalka.tvTarotDreams_q4w6z6r7nrpam`
- **WinGet Multi-File Manifests (`v1.6.0`):** `winget/manifests/g/Gadalka/GadalkaTV/2.14.2/`

### Linux (Debian/Ubuntu `.deb`, Flathub Flatpak, Snap Store)

- **Debian / Ubuntu `.deb` (`all`):** [Gadalka-2.14.2-linux.deb](https://app.gadalka.tv/downloads/Gadalka-2.14.2-linux.deb)
  - SHA-256: `65dbbf5a3b757112d720c370604438b20eb17aac0e9bc9e8e996bbf06e928006`
  ```bash
  curl -LO https://app.gadalka.tv/downloads/Gadalka-2.14.2-linux.deb
  sudo apt install ./Gadalka-2.14.2-linux.deb
  ```
- **Flathub Manifest & AppStream XML:** `flathub/` (`tv.gadalka.app`)
- **Snap Store (`core24`, strict):** `snap/snapcraft.yaml`

## Repository Structure

```text
├── macos/                  # Native Swift/AppKit + WKWebView macOS source & build script
├── linux/                  # Reproducible Debian/Ubuntu .deb packager
├── winget/                 # WinGet v1.6.0 multi-file manifests (en-US, ru-RU, installer, version)
├── flathub/                # Flathub Flatpak manifest, AppStream metainfo XML, desktop entry, 512px icon
├── snap/                   # Snapcraft core24 strict confinement manifest & GUI assets
└── RELEASE_NOTES_v2.14.2.md
```

## Links

- Web App & PWA: <https://app.gadalka.tv/>
- Privacy Policy: <https://app.gadalka.tv/privacy.html>
- Terms of Use: <https://app.gadalka.tv/terms.html>
- Support & Studio Hub: <https://app.gadalka.tv/developer/>
- Homebrew Tap: <https://github.com/Smolgrad/homebrew-tap>
