#!/usr/bin/env python3
"""
Reproducible Debian/Ubuntu (.deb) builder for Gadalka.tv Desktop Launcher (v2.14.2).
Builds a standard ar archive containing debian-binary, control.tar.gz, and data.tar.gz
with zero external dpkg-deb dependency (works natively on macOS and Linux).
"""
import hashlib
import io
import os
import tarfile
import time
from pathlib import Path
from PIL import Image

ROOT = Path("/Users/vadim/.gemini/antigravity/scratch/gadalka-mobile-app")
ICON_SRC = ROOT / "apps/mobile/assets/icon.png"
FLATHUB_DIR = ROOT / "builds/desktop/flathub"
SNAP_DIR = ROOT / "builds/desktop/snap"
OUT_DIR = ROOT / "builds/desktop/debian"

VERSION = "2.14.2"
PACKAGE_NAME = "gadalka-tv"
DEB_PATH = OUT_DIR / f"Gadalka-{VERSION}-all.deb"
FIXED_MTIME = 1798627200  # 2026-12-30T10:40:00Z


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


def ensure_512_icons() -> bytes:
    img = Image.open(ICON_SRC).convert("RGBA").resize((512, 512), Image.LANCZOS)
    buf = io.BytesIO()
    img.save(buf, format="PNG", optimize=True)
    png_bytes = buf.getvalue()

    (FLATHUB_DIR / "tv.gadalka.app.png").write_bytes(png_bytes)
    (SNAP_DIR / "snap" / "gui").mkdir(parents=True, exist_ok=True)
    (SNAP_DIR / "snap" / "gui" / "gadalka.png").write_bytes(png_bytes)
    return png_bytes


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    icon_512 = ensure_512_icons()

    # Copy launcher & desktop into snap dir too so snapcraft.yaml is self-contained
    launcher_src = (FLATHUB_DIR / "gadalka.sh").read_bytes()
    (SNAP_DIR / "gadalka.sh").write_bytes(launcher_src)
    os.chmod(SNAP_DIR / "gadalka.sh", 0o755)
    os.chmod(FLATHUB_DIR / "gadalka.sh", 0o755)

    desktop_flathub = (FLATHUB_DIR / "tv.gadalka.app.desktop").read_text(encoding="utf-8")
    snap_desktop = desktop_flathub.replace("Icon=tv.gadalka.app", "Icon=${SNAP}/snap/gui/gadalka.png")
    (SNAP_DIR / "snap" / "gui" / "gadalka.desktop").write_text(snap_desktop, encoding="utf-8")

    # Prepare .deb payload files
    deb_launcher = launcher_src
    deb_desktop = (
        desktop_flathub
        .replace("Exec=gadalka %u", "Exec=/usr/bin/gadalka-tv %u")
        .replace("Exec=gadalka ", "Exec=/usr/bin/gadalka-tv ")
        .encode("utf-8")
    )
    metainfo_bytes = (FLATHUB_DIR / "tv.gadalka.app.metainfo.xml").read_bytes()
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
        ("usr/bin/gadalka-tv", deb_launcher, 0o755),
        ("usr/share/applications/tv.gadalka.app.desktop", deb_desktop, 0o644),
        ("usr/share/icons/hicolor/512x512/apps/tv.gadalka.app.png", icon_512, 0o644),
        ("usr/share/metainfo/tv.gadalka.app.metainfo.xml", metainfo_bytes, 0o644),
        ("usr/share/doc/gadalka-tv/copyright", copyright_bytes, 0o644),
    ]

    # Build data.tar.gz
    data_buf = io.BytesIO()
    with tarfile.open(fileobj=data_buf, mode="w:gz", format=tarfile.GNU_FORMAT) as tf:
        dirs = [
            "./",
            "./usr/",
            "./usr/bin/",
            "./usr/share/",
            "./usr/share/applications/",
            "./usr/share/icons/",
            "./usr/share/icons/hicolor/",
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
        f"Depends: xdg-utils\n"
        f"Recommends: chromium | google-chrome-stable | firefox\n"
        f"Section: utils\n"
        f"Priority: optional\n"
        f"Homepage: https://app.gadalka.tv/\n"
        f"Description: Calm daily reflection, dream journal, and 2027 lunar guide (18+)\n"
        f" Gadalka desktop launcher opens https://app.gadalka.tv/ in standalone\n"
        f" application mode with quick menu shortcuts for Tarot 78, Kumalak 41,\n"
        f" Dream Journal, Private Chat, and Evening Sanctuary TV mode.\n"
        f" Intended for adults aged 18+.\n"
    ).encode("utf-8")

    md5_lines = [
        f"{hashlib.md5(content).hexdigest()}  {rel_path}"
        for rel_path, content, _ in files_in_data
    ]
    md5sums_txt = ("\n".join(md5_lines) + "\n").encode("utf-8")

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

    postrm = postinst

    # Build control.tar.gz
    ctrl_buf = io.BytesIO()
    with tarfile.open(fileobj=ctrl_buf, mode="w:gz", format=tarfile.GNU_FORMAT) as tf:
        add_tar_dir(tf, "./")
        add_tar_bytes(tf, "./control", control_txt, 0o644)
        add_tar_bytes(tf, "./md5sums", md5sums_txt, 0o644)
        add_tar_bytes(tf, "./postinst", postinst, 0o755)
        add_tar_bytes(tf, "./postrm", postrm, 0o755)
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
