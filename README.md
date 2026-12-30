# Gadalka Desktop (`v2.15.1`)

Official desktop packaging, native macOS/Windows/Linux sources, live OS widgets & tray companions, first-party anonymous product telemetry (0 PII), and store distribution manifests for the flagship **Gadalka.tv** application (<https://app.gadalka.tv/>).

*Intended for adults aged 18+ for calm daily reflection, cultural exploration, dream journaling, and entertainment.*

## Downloads & Package Managers (`v2.15.1`)

### macOS (Universal `arm64` + `x86_64`, macOS 12 Monterey – macOS 27+)

- **Features:** Live Menu Bar lunar strip (`NSStatusBar` + obsidian/gold popover with Card of the Day, Power Hour, 1-click «Написать Татьяне»), global hotkey `⌘⇧G` (zero Accessibility prompts), native `UNUserNotificationCenter` reminders, `gadalka://` deep links, and native zero-PII first-party product telemetry (`GadalkaTelemetry.swift`).
- **Homebrew Cask:**
  ```bash
  brew tap Smolgrad/tap
  brew install --cask gadalka
  ```
- **Direct DMG:** [Gadalka-2.15.1-macOS.dmg](https://app.gadalka.tv/downloads/Gadalka-2.15.1-macOS.dmg) (Alias: [Gadalka-latest-macOS.dmg](https://app.gadalka.tv/downloads/Gadalka-latest-macOS.dmg))
  - Size: `2,251,834` bytes · SHA-256: `5d51f5998debafb0c4336bcf11313b5b91ff65d816df2066d1ae43c1e0a19722`
- **Direct ZIP:** [Gadalka-2.15.1-macOS.zip](https://app.gadalka.tv/downloads/Gadalka-2.15.1-macOS.zip) (Alias: [Gadalka-latest-macOS.zip](https://app.gadalka.tv/downloads/Gadalka-latest-macOS.zip))
  - Size: `1,967,219` bytes · SHA-256: `78bd64e60e8da0a9839faad7710ed37adf8b810cf7cdae19d89b4093cb803bdb`
- **Update Feed JSON:** <https://app.gadalka.tv/downloads/latest-mac.json>

### Windows 10 / Windows 11 (MSIX + WinGet v1.6.0 + System Tray + Widgets Board)

- **Features:** Live System Tray helper (`Ctrl+Shift+G` global hotkey, obsidian/gold quick menu, lunar day tooltip, autostart toggle, zero-PII first-party telemetry) + **Adaptive Card v1.6 JSON** for Windows 11 Widgets Board.
- **Direct MSIX (`neutral`):** [Gadalka-2.15.1-neutral.msix](https://app.gadalka.tv/downloads/Gadalka-2.15.1-neutral.msix) (Alias: [Gadalka-latest-neutral.msix](https://app.gadalka.tv/downloads/Gadalka-latest-neutral.msix))
  - Size: `5,013,965` bytes · SHA-256: `1dae7e1ce659ddd759f7b59edaeac22405f3bb6b0260bf90366b81bfe41b10ba`
  - PackageFamilyName: `Gadalka.tv.Gadalka.tvTarotDreams_q4w6z6r7nrpam`
- **WinGet Multi-File Manifests (`v1.6.0`):** `winget/manifests/g/Gadalka/GadalkaTV/2.15.1/`

### Linux (Debian/Ubuntu `.deb`, Flathub Flatpak, Snap Store)

- **Features:** Auto-detected System Tray / AppIndicator daemon (`AyatanaAppIndicator3` → `AppIndicator3` → `Gtk.StatusIcon`) showing live lunar day & Card of the Day, clean `.desktop` Quick Actions (**Карта дня**, **Чат с Татьяной**, **Сонник**, **Кумалак 41**, **Таро 78**), `gadalka://` URI handler, and zero-PII first-party telemetry.
- **Debian / Ubuntu `.deb` (`all`):** [Gadalka-2.15.1-linux.deb](https://app.gadalka.tv/downloads/Gadalka-2.15.1-linux.deb) (Alias: [Gadalka-latest-linux.deb](https://app.gadalka.tv/downloads/Gadalka-latest-linux.deb))
  - Size: `355,928` bytes · SHA-256: `ebe07ed9f949ab22b81da2b2172ad88ace6df5c3d8374703a31976315b42ab11`
  ```bash
  curl -LO https://app.gadalka.tv/downloads/Gadalka-2.15.1-linux.deb
  sudo apt install ./Gadalka-2.15.1-linux.deb
  ```
