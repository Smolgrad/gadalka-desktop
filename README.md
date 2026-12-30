# Gadalka Desktop (`v2.15.0`)

Official desktop packaging, native macOS/Windows/Linux sources, live OS widgets & tray companions, and store distribution manifests for the flagship **Gadalka.tv** application (<https://app.gadalka.tv/>).

*Intended for adults aged 18+ for calm daily reflection, cultural exploration, dream journaling, and entertainment.*

## Downloads & Package Managers (`v2.15.0`)

### macOS (Universal `arm64` + `x86_64`, macOS 12 Monterey – macOS 27+)

- **Features:** Live Menu Bar lunar strip (`NSStatusBar` + obsidian/gold popover with Card of the Day, Power Hour, 1-click «Написать Татьяне»), global hotkey `⌘⇧G` (zero Accessibility prompts), native `UNUserNotificationCenter` reminders, `gadalka://` deep links.
- **Homebrew Cask:**
  ```bash
  brew tap Smolgrad/tap
  brew install --cask gadalka
  ```
- **Direct DMG:** [Gadalka-2.15.0-macOS.dmg](https://app.gadalka.tv/downloads/Gadalka-2.15.0-macOS.dmg) (Alias: [Gadalka-latest-macOS.dmg](https://app.gadalka.tv/downloads/Gadalka-latest-macOS.dmg))
  - Size: `2,205,588` bytes · SHA-256: `1d1130483b2480549927ec44993c16e8fe63d0775c2c5ab3299a9a87f48eba4e`
- **Direct ZIP:** [Gadalka-2.15.0-macOS.zip](https://app.gadalka.tv/downloads/Gadalka-2.15.0-macOS.zip) (Alias: [Gadalka-latest-macOS.zip](https://app.gadalka.tv/downloads/Gadalka-latest-macOS.zip))
  - Size: `1,935,249` bytes · SHA-256: `b4f12f81b3a053ecf6bc464245d6b14fa6dfc8587c760b8b72479e360beeec59`
- **Update Feed JSON:** <https://app.gadalka.tv/downloads/latest-mac.json>

### Windows 10 / Windows 11 (MSIX + WinGet v1.6.0 + System Tray + Widgets Board)

- **Features:** Live System Tray helper (`Ctrl+Shift+G` global hotkey, obsidian/gold quick menu, lunar day tooltip, autostart toggle) + **Adaptive Card v1.6 JSON** for Windows 11 Widgets Board.
- **Direct MSIX (`neutral`):** [Gadalka-2.15.0-neutral.msix](https://app.gadalka.tv/downloads/Gadalka-2.15.0-neutral.msix) (Alias: [Gadalka-latest-neutral.msix](https://app.gadalka.tv/downloads/Gadalka-latest-neutral.msix))
  - Size: `5,011,361` bytes · SHA-256: `6ee84d57f37c5de4933fa33327230fb472a5b94801ae91df1b6145a614481635`
  - PackageFamilyName: `Gadalka.tv.Gadalka.tvTarotDreams_q4w6z6r7nrpam`
- **WinGet Multi-File Manifests (`v1.6.0`):** `winget/manifests/g/Gadalka/GadalkaTV/2.15.0/`

### Linux (Debian/Ubuntu `.deb`, Flathub Flatpak, Snap Store)

- **Features:** Auto-detected System Tray / AppIndicator daemon (`AyatanaAppIndicator3` → `AppIndicator3` → `Gtk.StatusIcon`) showing live lunar day & Card of the Day, clean `.desktop` Quick Actions (**Карта дня**, **Чат с Татьяной**, **Сонник**, **Кумалак 41**, **Таро 78**), `gadalka://` URI handler.
- **Debian / Ubuntu `.deb` (`all`):** [Gadalka-2.15.0-linux.deb](https://app.gadalka.tv/downloads/Gadalka-2.15.0-linux.deb) (Alias: [Gadalka-latest-linux.deb](https://app.gadalka.tv/downloads/Gadalka-latest-linux.deb))
  - Size: `354,554` bytes · SHA-256: `26f68a9eca2500713ca064c6690ecad6c9381008fbe14e74d58902f21ce406fe`
  ```bash
  curl -LO https://app.gadalka.tv/downloads/Gadalka-2.15.0-linux.deb
  sudo apt install ./Gadalka-2.15.0-linux.deb
  ```
