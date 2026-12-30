# Gadalka Desktop v2.15.1 (2026-12-30)

Maintenance & product intelligence release for **Gadalka.tv** (`https://app.gadalka.tv/`), adding native **first-party anonymous self-learning product telemetry (360°)** across macOS, Windows, and Linux — with **zero PII** and **zero third-party trackers or SDKs**.

## What's New in v2.15.1

- **Native First-Party Anonymous Product Telemetry (360°, 0 PII):**
  - **macOS (`GadalkaTelemetry.swift`):** non-blocking batched event queue (`api.app.gadalka.tv/v1/analytics`), screen dwell timing, anonymous per-launch session ID, and graceful flush on app termination — zero third-party SDKs, zero personal identifiers.
  - **Windows (`Assets/Tray/GadalkaTray.ps1`):** lightweight async `Send-GadalkaTelemetry` helper inside the System Tray daemon with `GadalkaDesktop/2.15.1 (Windows)` user-agent and non-blocking event delivery.
  - **Linux (`gadalka-tv-tray`):** background threaded batched telemetry inside the System Tray / AppIndicator daemon with graceful flush on exit and `GadalkaDesktop/2.15.1 (Linux)` user-agent.
  - **Shared WebView Helper (`shared/gadalka-telemetry.js`):** universal zero-PII telemetry script with automatic email/phone/JWT token scrubbing and `sendBeacon` flush on hide.
- **Includes All v2.15.0 Native OS Features:**
  - **macOS Universal (`arm64` + `x86_64`, macOS 12.0+):** Live Menu Bar lunar strip (`NSStatusBar`), Obsidian & Antique Gold Quick Popover, global hotkey `⌘⇧G`, native `UNUserNotificationCenter` notifications, and `gadalka://` deep links.
  - **Windows 10/11 (`neutral` MSIX + WinGet v1.6.0):** System Tray helper with global `Ctrl+Shift+G` hotkey + Windows 11 Widgets Board Adaptive Card v1.6 template.
  - **Linux (`.deb` + Flathub + Snap):** Auto-detected System Tray / AppIndicator (`AyatanaAppIndicator3` → `AppIndicator3` → `Gtk.StatusIcon`), `.desktop` Quick Actions, `gadalka://` URI handler, and updated AppStream metadata.

## Checksums (`SHA-256`)

| Artifact | Platform | Size | SHA-256 |
| --- | --- | ---: | --- |
| `Gadalka-2.15.1-macOS.dmg` | macOS Universal (`arm64` + `x86_64`, 12+) | 2,251,834 B | `5d51f5998debafb0c4336bcf11313b5b91ff65d816df2066d1ae43c1e0a19722` |
| `Gadalka-2.15.1-macOS.zip` | macOS Universal (`arm64` + `x86_64`, 12+) | 1,967,219 B | `78bd64e60e8da0a9839faad7710ed37adf8b810cf7cdae19d89b4093cb803bdb` |
| `Gadalka-2.15.1-neutral.msix` | Windows 10/11 (`neutral`) | 5,013,965 B | `1dae7e1ce659ddd759f7b59edaeac22405f3bb6b0260bf90366b81bfe41b10ba` |
| `Gadalka-2.15.1-linux.deb` | Debian / Ubuntu (`all`) | 355,928 B | `ebe07ed9f949ab22b81da2b2172ad88ace6df5c3d8374703a31976315b42ab11` |
