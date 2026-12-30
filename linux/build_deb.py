#!/usr/bin/env python3
"""
Reproducible Debian/Ubuntu (.deb) builder for Gadalka.tv Desktop Launcher (v2.15.1).
Includes System Tray / AppIndicator live lunar daemon (`gadalka-tv-tray`),
XDG Quick Actions (`Карта дня`, `Чат с Татьяной`, `Сонник`, `Кумалак 41`, `Таро 78`),
`gadalka://` URI handler, and multi-size hicolor icons (128/256/512).
Builds a standard ar archive with zero external dpkg-deb dependency.
"""
import hashlib
import io
import os
import tarfile
from pathlib import Path
from PIL import Image

ROOT = Path("/Users/vadim/.gemini/antigravity/scratch/gadalka-mobile-app")
LINUX_SRC = ROOT / "apps/desktop/linux"
ICON_SRC = ROOT / "apps/mobile/assets/icon.png"
FLATHUB_DIR = ROOT / "builds/desktop/flathub"
SNAP_DIR = ROOT / "builds/desktop/snap"
OUT_DIR = ROOT / "builds/desktop/debian"

VERSION = "2.15.1"
PACKAGE_NAME = "gadalka-tv"
DEB_PATH = OUT_DIR / f"Gadalka-{VERSION}-linux.deb"
FIXED_MTIME = 1798655100  # 2026-12-30T18:25:00Z

LAUNCHER_SCRIPT = """#!/bin/sh
set -eu

NO_TRAY=0
if [ "${1:-}" = "--no-tray" ]; then
  NO_TRAY=1
  shift
fi

if [ "${1:-}" = "tray" ]; then
  if command -v gadalka-tv-tray >/dev/null 2>&1; then
    exec gadalka-tv-tray
  fi
  exit 0
fi

BASE_URL="https://app.gadalka.tv/"
TARGET_URL="$BASE_URL"

case "${1:-}" in
  ""|today|gadalka://today*) TARGET_URL="https://app.gadalka.tv/" ;;
  chat|gadalka://chat*)      TARGET_URL="https://app.gadalka.tv/chat" ;;
  dreams|gadalka://dreams*)  TARGET_URL="https://app.gadalka.tv/sonnik/" ;;
  kumalak|gadalka://kumalak*) TARGET_URL="https://app.gadalka.tv/kumalak/index.html" ;;
  tarot|gadalka://tarot*)    TARGET_URL="https://app.gadalka.tv/tarot78/" ;;
  tv|gadalka://tv*)          TARGET_URL="https://app.gadalka.tv/tv/" ;;
  https://app.gadalka.tv/*)  TARGET_URL="$1" ;;
esac

# Auto-start System Tray / AppIndicator live lunar status in background (guarded by single-instance flock)
if [ "$NO_TRAY" -eq 0 ] && [ ! -f /.flatpak-info ]; then
  if command -v gadalka-tv-tray >/dev/null 2>&1; then
    (gadalka-tv-tray >/dev/null 2>&1 &) || true
  fi
fi

launch_app_window() {
  for bin in google-chrome-stable google-chrome chromium chromium-browser microsoft-edge-stable microsoft-edge brave-browser vivaldi-stable; do
    if command -v "$bin" >/dev/null 2>&1; then
      exec "$bin" --app="$TARGET_URL" --class=tv.gadalka.app --name=Gadalka
    fi
  done

  if command -v firefox >/dev/null 2>&1; then
    exec firefox --new-window "$TARGET_URL"
  fi

  if command -v xdg-open >/dev/null 2>&1; then
    exec xdg-open "$TARGET_URL"
  fi

  echo "Gadalka.tv: no supported browser found. Open $TARGET_URL manually." >&2
  exit 1
}

if [ -f /.flatpak-info ]; then
  if command -v xdg-open >/dev/null 2>&1; then
    exec xdg-open "$TARGET_URL"
  fi
fi

launch_app_window
"""

DESKTOP_TEMPLATE = """[Desktop Entry]
Version=1.5
Type=Application
Name=Gadalka
Name[ru]=Гадалка
GenericName=Daily Reflection & Dream Journal
GenericName[ru]=Карта дня, Сонник, Таро и Кумалак 41
Comment=Calm daily reflection, Card of the Day, Tarot, Kumalak 41, offline dream journal, and 2027 lunar guide (18+)
Comment[ru]=Карта дня, лунный календарь 2027, Сонник, Таро 78, Кумалак 41 и личный чат с Татьяной (18+)
Exec={exec_cmd} %u
Icon={icon_ref}
Terminal=false
Categories=Utility;
Keywords=Tarot;Dreams;Kumalak;Lunar;Calendar;Journal;Reflection;Gadalka;Таро;Сонник;Кумалак;
MimeType=x-scheme-handler/gadalka;
StartupNotify=true
StartupWMClass=tv.gadalka.app
Actions=Today;Chat;Dreams;Kumalak;Tarot;Tray;TVMode;

[Desktop Action Today]
Name=Card of the Day
Name[ru]=Карта дня
Exec={exec_cmd} today

[Desktop Action Chat]
Name=Chat with Tatiana
Name[ru]=Чат с Татьяной
Exec={exec_cmd} chat

[Desktop Action Dreams]
Name=Dream Journal
Name[ru]=Сонник
Exec={exec_cmd} dreams

[Desktop Action Kumalak]
Name=Kumalak 41
Name[ru]=Кумалак 41
Exec={exec_cmd} kumalak

[Desktop Action Tarot]
Name=Tarot 78
Name[ru]=Таро 78
Exec={exec_cmd} tarot

[Desktop Action Tray]
Name=Live Lunar Tray Indicator
Name[ru]=Живая строка в трее
Exec={exec_cmd} tray

[Desktop Action TVMode]
Name=Evening Sanctuary (TV Mode)
Name[ru]=Вечерний режим (ТВ)
Exec={exec_cmd} tv
"""

AUTOSTART_TRAY_DESKTOP = """[Desktop Entry]
Type=Application
Name=Gadalka Live Lunar Tray
Name[ru]=Гадалка — Живая строка лунного дня
Comment=Shows live lunar day and Card of the Day in the Linux system tray
Exec=/usr/bin/gadalka-tv-tray
Icon=tv.gadalka.app
Terminal=false
X-GNOME-Autostart-enabled=true
NoDisplay=true
"""


def ar_entry(name: str, data: bytes, mtime: int = FIXED_MTIME, mode: int = 0o100644) -> bytes:
    header = (
        f"{name:<16}"
        f"{mtime:<12}"
        f"{0:<6}"
        f"{0:<6}"
        f"{oct(mode)[2:]:<8}"
        f"{len(data):<10}"
        "`\n"
    ).encode("ascii")
    assert len(header) == 60
    pad = b"\n" if len(data) % 2 == 1 else b""
    return header + data + pad


def add_tar_bytes(tf: tarfile.TarFile, arcname: str, data: bytes, mode: int) -> None:
    ti = tarfile.TarInfo(name=arcname)
    ti.size = len(data)
    ti.mode = mode
    ti.uid = 0
    ti.gid = 0
    ti.uname = "root"
    ti.gname = "root"
    ti.mtime = FIXED_MTIME
    tf.addfile(ti, io.BytesIO(data))


def add_tar_dir(tf: tarfile.TarFile, arcname: str, mode: int = 0o755) -> None:
    ti = tarfile.TarInfo(name=arcname)
    ti.type = tarfile.DIRTYPE
    ti.mode = mode
    ti.uid = 0
    ti.gid = 0
    ti.uname = "root"
    ti.gname = "root"
    ti.mtime = FIXED_MTIME
    tf.addfile(ti)


def render_png(size: int) -> bytes:
    img = Image.open(ICON_SRC).convert("RGBA").resize((size, size), Image.LANCZOS)
    buf = io.BytesIO()
    img.save(buf, format="PNG", optimize=True)
    return buf.getvalue()


def update_metainfo_v2151() -> bytes:
    metainfo_path = FLATHUB_DIR / "tv.gadalka.app.metainfo.xml"
    text = metainfo_path.read_text(encoding="utf-8")
    if f'version="{VERSION}"' not in text:
        release_block = f"""  <releases>
    <release version="{VERSION}" date="2026-12-30">
      <url type="details">https://github.com/Smolgrad/gadalka-desktop/releases/tag/v{VERSION}</url>
      <description>
        <p>Gadalka {VERSION} introduces native first-party anonymous product telemetry across Linux, macOS, and Windows.</p>
        <ul>
          <li>Built-in privacy-first anonymous product telemetry (zero PII, zero third-party SDKs or trackers) to continuously improve daily rituals and desktop ergonomics</li>
          <li>Non-blocking batched event delivery in the Linux System Tray / AppIndicator daemon with graceful flush on exit</li>
          <li>Includes all v2.15.0 live lunar tray status, desktop Quick Actions, and gadalka:// deep-link enhancements</li>
        </ul>
      </description>
    </release>"""
        text = text.replace("  <releases>", release_block, 1)
        text = text.replace("Key features included in Gadalka 2.15.0:", f"Key features included in Gadalka {VERSION}:")
        text = text.replace("Key features included in Gadalka 2.14.2:", f"Key features included in Gadalka {VERSION}:")
        metainfo_path.write_text(text, encoding="utf-8")
    return metainfo_path.read_bytes()


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    FLATHUB_DIR.mkdir(parents=True, exist_ok=True)
    (SNAP_DIR / "snap" / "gui").mkdir(parents=True, exist_ok=True)

    icon_128 = render_png(128)
    icon_256 = render_png(256)
    icon_512 = render_png(512)

    # Sync Flathub and Snap helper assets
    (FLATHUB_DIR / "tv.gadalka.app.png").write_bytes(icon_512)
    (SNAP_DIR / "snap" / "gui" / "gadalka.png").write_bytes(icon_512)

    launcher_bytes = LAUNCHER_SCRIPT.encode("utf-8")
    (FLATHUB_DIR / "gadalka.sh").write_bytes(launcher_bytes)
    (SNAP_DIR / "gadalka.sh").write_bytes(launcher_bytes)
    os.chmod(FLATHUB_DIR / "gadalka.sh", 0o755)
    os.chmod(SNAP_DIR / "gadalka.sh", 0o755)

    flathub_desktop = DESKTOP_TEMPLATE.format(exec_cmd="gadalka", icon_ref="tv.gadalka.app")
    (FLATHUB_DIR / "tv.gadalka.app.desktop").write_text(flathub_desktop, encoding="utf-8")

    snap_desktop = DESKTOP_TEMPLATE.format(exec_cmd="gadalka", icon_ref="${SNAP}/snap/gui/gadalka.png")
    (SNAP_DIR / "snap" / "gui" / "gadalka.desktop").write_text(snap_desktop, encoding="utf-8")

    snapcraft_path = SNAP_DIR / "snapcraft.yaml"
    if snapcraft_path.exists():
        sc = (
            snapcraft_path.read_text(encoding="utf-8")
            .replace("version: '2.14.2'", f"version: '{VERSION}'")
            .replace("version: '2.15.0'", f"version: '{VERSION}'")
        )
        snapcraft_path.write_text(sc, encoding="utf-8")

    deb_desktop = DESKTOP_TEMPLATE.format(exec_cmd="/usr/bin/gadalka-tv", icon_ref="tv.gadalka.app").encode("utf-8")
    tray_bytes = (LINUX_SRC / "gadalka-tray.py").read_bytes()
    autostart_bytes = AUTOSTART_TRAY_DESKTOP.encode("utf-8")
    metainfo_bytes = update_metainfo_v2151()

    copyright_bytes = (
        "Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/\n"
        "Upstream-Name: Gadalka\n"
        "Upstream-Contact: Gadalka.tv <https://app.gadalka.tv/developer/>\n"
        "Source: https://github.com/Smolgrad/gadalka-desktop\n\n"
        "Files: *\n"
        "Copyright: 2026 Gadalka.tv\n"
        "License: Proprietary\n"
        " See https://app.gadalka.tv/terms.html and https://app.gadalka.tv/privacy.html.\n"
    ).encode("utf-8")

    files_in_data = [
        ("etc/xdg/autostart/tv.gadalka.app-tray.desktop", autostart_bytes, 0o644),
        ("usr/bin/gadalka-tv", launcher_bytes, 0o755),
        ("usr/bin/gadalka-tv-tray", tray_bytes, 0o755),
        ("usr/share/applications/tv.gadalka.app.desktop", deb_desktop, 0o644),
        ("usr/share/icons/hicolor/128x128/apps/tv.gadalka.app.png", icon_128, 0o644),
        ("usr/share/icons/hicolor/256x256/apps/tv.gadalka.app.png", icon_256, 0o644),
        ("usr/share/icons/hicolor/512x512/apps/tv.gadalka.app.png", icon_512, 0o644),
        ("usr/share/metainfo/tv.gadalka.app.metainfo.xml", metainfo_bytes, 0o644),
        ("usr/share/doc/gadalka-tv/copyright", copyright_bytes, 0o644),
    ]

    data_buf = io.BytesIO()
    with tarfile.open(fileobj=data_buf, mode="w:gz", format=tarfile.GNU_FORMAT) as tf:
        dirs = [
            "./",
            "./etc/",
            "./etc/xdg/",
            "./etc/xdg/autostart/",
            "./usr/",
            "./usr/bin/",
            "./usr/share/",
            "./usr/share/applications/",
            "./usr/share/icons/",
            "./usr/share/icons/hicolor/",
            "./usr/share/icons/hicolor/128x128/",
            "./usr/share/icons/hicolor/128x128/apps/",
            "./usr/share/icons/hicolor/256x256/",
            "./usr/share/icons/hicolor/256x256/apps/",
            "./usr/share/icons/hicolor/512x512/",
            "./usr/share/icons/hicolor/512x512/apps/",
            "./usr/share/metainfo/",
            "./usr/share/doc/",
            "./usr/share/doc/gadalka-tv/",
        ]
        for d in dirs:
            add_tar_dir(tf, d)
        for rel_path, content, mode in files_in_data:
            add_tar_bytes(tf, "./" + rel_path, content, mode)
    data_tar_gz = data_buf.getvalue()

    installed_kb = max(1, (sum(len(c) for _, c, _ in files_in_data) + 1023) // 1024)
    control_txt = (
        f"Package: {PACKAGE_NAME}\n"
        f"Version: {VERSION}\n"
        f"Architecture: all\n"
        f"Maintainer: Gadalka.tv <https://app.gadalka.tv/developer/>\n"
        f"Installed-Size: {installed_kb}\n"
        f"Depends: xdg-utils, python3\n"
        f"Recommends: chromium | google-chrome-stable | firefox, python3-gi, gir1.2-ayatanaappindicator3-0.1 | gir1.2-appindicator3-0.1, libnotify-bin\n"
        f"Section: utils\n"
        f"Priority: optional\n"
        f"Homepage: https://app.gadalka.tv/\n"
        f"Description: Calm daily reflection, live lunar tray, dream journal, and 2027 lunar guide (18+)\n"
        f" Gadalka desktop launcher opens https://app.gadalka.tv/ in standalone\n"
        f" application mode with an auto-detected System Tray / AppIndicator live\n"
        f" lunar bar, desktop quick actions (Card of the Day, Chat with Tatiana,\n"
        f" Dream Journal, Kumalak 41, Tarot 78), and gadalka:// protocol support.\n"
        f" Intended for adults aged 18+.\n"
    ).encode("utf-8")

    md5_lines = [
        f"{hashlib.md5(content).hexdigest()}  {rel_path}"
        for rel_path, content, _ in files_in_data
    ]
    md5sums_txt = ("\n".join(md5_lines) + "\n").encode("utf-8")

    conffiles_txt = b"/etc/xdg/autostart/tv.gadalka.app-tray.desktop\n"

    postinst = (
        "#!/bin/sh\n"
        "set -e\n"
        "if command -v update-desktop-database >/dev/null 2>&1; then\n"
        "  update-desktop-database -q /usr/share/applications || true\n"
        "fi\n"
        "if command -v gtk-update-icon-cache >/dev/null 2>&1; then\n"
        "  gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true\n"
        "fi\n"
        "exit 0\n"
    ).encode("utf-8")

    ctrl_buf = io.BytesIO()
    with tarfile.open(fileobj=ctrl_buf, mode="w:gz", format=tarfile.GNU_FORMAT) as tf:
        add_tar_dir(tf, "./")
        add_tar_bytes(tf, "./conffiles", conffiles_txt, 0o644)
        add_tar_bytes(tf, "./control", control_txt, 0o644)
        add_tar_bytes(tf, "./md5sums", md5sums_txt, 0o644)
        add_tar_bytes(tf, "./postinst", postinst, 0o755)
        add_tar_bytes(tf, "./postrm", postinst, 0o755)
    control_tar_gz = ctrl_buf.getvalue()

    debian_binary = b"2.0\n"
    deb_bytes = (
        b"!<arch>\n"
        + ar_entry("debian-binary", debian_binary)
        + ar_entry("control.tar.gz", control_tar_gz)
        + ar_entry("data.tar.gz", data_tar_gz)
    )
    DEB_PATH.write_bytes(deb_bytes)
    sha256 = hashlib.sha256(deb_bytes).hexdigest()
    print(f"OK: {DEB_PATH} ({len(deb_bytes)} bytes) sha256={sha256}")


if __name__ == "__main__":
    main()
