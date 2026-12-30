# Gadalka Desktop v2.15.0 (2026-12-30)

Flagship multi-platform desktop release for **Gadalka.tv** (`https://app.gadalka.tv/`), crafted for both the newest operating systems (macOS 26/27 Apple Silicon, Windows 11 24H2/25H2, Ubuntu 24.04+) and older computers (Intel Mac macOS 12+, Windows 10 19041+, older Ubuntu/Debian/XFCE/X11).

## Highlights

- **macOS Universal Native App (`arm64` + `x86_64`, macOS 12.0+):**
  - **Live Menu Bar Strip (`NSStatusBar`)**: displays real-time lunar day and Card of the Day directly in the macOS top bar (`✦ 22 л.д. · Умеренность`), updating automatically via `api.app.gadalka.tv` with accurate astronomical offline fallback
  - **Obsidian & Antique Gold Quick Popover**: 1-click preview of Card of the Day, Rune of the Day, Power Hour (`Час силы`), and 1-click primary button **«Написать Татьяне»**, plus quick links to Карта дня, Кумалак 41, and Сонник
  - **Global Hotkey `⌘⇧G`**: system-wide summon/hide from any app via native Carbon `RegisterEventHotKey` (zero Accessibility permission prompts)
  - **Native `UNUserNotificationCenter` Notifications**: daily morning Card of the Day & today's Power Hour reminders with foreground banner support
  - **`gadalka://` Deep Link Protocol**: `gadalka://today`, `gadalka://chat`, `gadalka://tarot`, `gadalka://kumalak`, `gadalka://dreams`, `gadalka://tv`
- **Windows 10 / Windows 11 (`MSIX` + WinGet v1.6.0):**
  - `Gadalka-2.15.0-neutral.msix` (`Gadalka.tv.Gadalka.tvTarotDreams_q4w6z6r7nrpam`, `10.0.19041.0`–`10.0.26100.0`)
  - Bundled **System Tray / Live Status helper** (`Assets/Tray/GadalkaTray.ps1` + `Start-GadalkaTray.cmd` + multi-size `Gadalka.ico`) with live lunar tooltip, dark obsidian/gold menu (**Карта дня**, **Чат с Татьяной**, **Кумалак 41**, **Таро 78**, **Сонник**), autostart toggle, and global hotkey **`Ctrl+Shift+G`**
  - Bundled **Adaptive Card v1.6 JSON** (`Assets/Widgets/GadalkaDailyWidget.adaptivecard.json`) for **Windows 11 Widgets Board** (`small`, `medium`, `large` responsive layouts)
- **Linux (`.deb` + Flathub + Snap):**
  - Installable `Gadalka-2.15.0-linux.deb` with auto-detected **System Tray / AppIndicator** daemon (`gadalka-tv-tray`: `AyatanaAppIndicator3` → `AppIndicator3` → `Gtk.StatusIcon`) showing live lunar day & Card of the Day
  - Clean `.desktop` entry with Quick Actions (**Карта дня**, **Чат с Татьяной**, **Сонник**, **Кумалак 41**, **Таро 78**, **Живая строка в трее**, **Вечерний режим (ТВ)**), `gadalka://` URI handler, and 128/256/512 hicolor icons

## Checksums (`SHA-256`)

| Artifact | Platform | Size | SHA-256 |
| --- | --- | ---: | --- |
| `Gadalka-2.15.0-macOS.dmg` | macOS Universal (`arm64` + `x86_64`, 12+) | 2,205,588 B | `1d1130483b2480549927ec44993c16e8fe63d0775c2c5ab3299a9a87f48eba4e` |
| `Gadalka-2.15.0-macOS.zip` | macOS Universal (`arm64` + `x86_64`, 12+) | 1,935,249 B | `b4f12f81b3a053ecf6bc464245d6b14fa6dfc8587c760b8b72479e360beeec59` |
| `Gadalka-2.15.0-neutral.msix` | Windows 10/11 (`neutral`) | 5,011,361 B | `6ee84d57f37c5de4933fa33327230fb472a5b94801ae91df1b6145a614481635` |
| `Gadalka-2.15.0-linux.deb` | Debian / Ubuntu (`all`) | 354,554 B | `26f68a9eca2500713ca064c6690ecad6c9381008fbe14e74d58902f21ce406fe` |
