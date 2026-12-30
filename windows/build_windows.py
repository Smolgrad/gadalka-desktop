#!/usr/bin/env python3
"""
Gadalka.tv v2.15.1 Windows MSIX + System Tray + Windows 11 Adaptive Card Widget Builder.
Produces a reproducible, Microsoft Store & WinGet compatible `neutral` MSIX package
supporting Windows 10 (19041+) and Windows 11 (21H2-26H1) without needing a Windows VM.
"""
import base64
import hashlib
import io
import json
import shutil
import struct
import zipfile
from pathlib import Path
from PIL import Image

ROOT = Path("/Users/vadim/.gemini/antigravity/scratch/gadalka-mobile-app")
WIN_SRC = ROOT / "apps/desktop/windows"
ICON_SRC = ROOT / "apps/mobile/assets/icon.png"
TEMPLATE_APPX = ROOT / "builds/msix_template/ClassicWindowsAppPackage.appx"
OUT_DIR = ROOT / "builds/desktop/winget"

VERSION = "2.15.1"
MSIX_VERSION = f"{VERSION}.0"
PACKAGE_ID = "Gadalka.tv.Gadalka.tvTarotDreams"
PUBLISHER_CN = "CN=F0A49481-AFE8-46C1-9E52-ADC4A2579BB2"
PUBLISHER_DISPLAY = "Gadalka.tv"
DISPLAY_NAME = "Gadalka.tv: Tarot & Dreams"
SHORT_NAME = "Gadalka"
DESCRIPTION = (
    "Calm daily reflection, Tarot 78, Kumalak 41, offline dream journal, "
    "2027 lunar calendar, live Windows tray (Ctrl+Shift+G), and Windows 11 Widgets Board card (18+)."
)
APP_URL = "https://app.gadalka.tv/"
BG_HEX = "#08070B"
OUT_MSIX = OUT_DIR / f"Gadalka-{VERSION}-neutral.msix"
WINGET_MANIFEST_DIR = OUT_DIR / f"manifests/g/Gadalka/GadalkaTV/{VERSION}"


def crx_app_id(manifest_id: str) -> str:
    h = hashlib.sha256(manifest_id.encode("utf-8")).digest()[:16]
    return "".join(chr(ord("a") + (b >> 4)) + chr(ord("a") + (b & 0x0F)) for b in h)


def xml_escape(s: str) -> str:
    return (
        s.replace("&", "&amp;")
        .replace("<", "&lt;")
        .replace(">", "&gt;")
        .replace('"', "&quot;")
        .replace("'", "&apos;")
    )


def generate_multi_size_ico(icon_img: Image.Image, dest_ico: Path) -> None:
    sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
    icon_img.save(dest_ico, format="ICO", sizes=sizes)


def validate_json_assets() -> None:
    for name in (
        "GadalkaDailyWidget.adaptivecard.json",
        "GadalkaDailyWidget.data.json",
        "GadalkaWidgetProvider.manifest.json",
    ):
        p = WIN_SRC / name
        data = json.loads(p.read_text(encoding="utf-8"))
        if name.endswith(".adaptivecard.json"):
            assert data.get("type") == "AdaptiveCard", f"Invalid AdaptiveCard type in {name}"
            assert data.get("version") == "1.6", f"Expected AdaptiveCard v1.6 in {name}"
            assert isinstance(data.get("body"), list) and len(data["body"]) >= 3
            assert isinstance(data.get("actions"), list) and len(data["actions"]) >= 2


def write_winget_manifests(sha256_upper: str) -> None:
    WINGET_MANIFEST_DIR.mkdir(parents=True, exist_ok=True)

    (WINGET_MANIFEST_DIR / "Gadalka.GadalkaTV.yaml").write_text(
        f"""# Created with Gadalka.tv Desktop Packager v{VERSION}
# yaml-language-server: $schema=https://aka.ms/winget-manifest.version.1.6.0.schema.json

PackageIdentifier: Gadalka.GadalkaTV
PackageVersion: {VERSION}
DefaultLocale: en-US
ManifestType: version
ManifestVersion: 1.6.0
""",
        encoding="utf-8",
    )

    (WINGET_MANIFEST_DIR / "Gadalka.GadalkaTV.installer.yaml").write_text(
        f"""# Created with Gadalka.tv Desktop Packager v{VERSION}
# yaml-language-server: $schema=https://aka.ms/winget-manifest.installer.1.6.0.schema.json

PackageIdentifier: Gadalka.GadalkaTV
PackageVersion: {VERSION}
Platform:
  - Windows.Universal
MinimumOSVersion: 10.0.19041.0
InstallerType: msix
PackageFamilyName: Gadalka.tv.Gadalka.tvTarotDreams_q4w6z6r7nrpam
ReleaseDate: 2026-12-30
Installers:
  - Architecture: neutral
    InstallerUrl: https://app.gadalka.tv/downloads/Gadalka-{VERSION}-neutral.msix
    InstallerSha256: {sha256_upper}
ManifestType: installer
ManifestVersion: 1.6.0
""",
        encoding="utf-8",
    )

    (WINGET_MANIFEST_DIR / "Gadalka.GadalkaTV.locale.en-US.yaml").write_text(
        f"""# Created with Gadalka.tv Desktop Packager v{VERSION}
# yaml-language-server: $schema=https://aka.ms/winget-manifest.defaultLocale.1.6.0.schema.json

PackageIdentifier: Gadalka.GadalkaTV
PackageVersion: {VERSION}
PackageLocale: en-US
Publisher: Gadalka.tv
PublisherUrl: https://app.gadalka.tv/
PublisherSupportUrl: https://app.gadalka.tv/developer/
PrivacyUrl: https://app.gadalka.tv/privacy.html
Author: Gadalka.tv
PackageName: Gadalka
PackageUrl: https://app.gadalka.tv/
License: Proprietary
LicenseUrl: https://app.gadalka.tv/terms.html
Copyright: Copyright (c) 2026 Gadalka.tv. All rights reserved.
ShortDescription: Calm daily reflection, offline dream symbol journal, live tray, and 2027 lunar guide (18+).
Description: >-
  Gadalka is a calm personal cultural reflection workspace combining 78-card Tarot spreads,
  traditional Kazakh 41-stone Kumalak, an offline-friendly dream symbol journal, the 2027 lunar
  calendar, Windows 10/11 live System Tray with Ctrl+Shift+G quick summon, Windows 11 Widgets Board
  Adaptive Card template, Evening Sanctuary TV mode, and private consultations inside one uncluttered app.
  Intended for adults aged 18+ for personal reflection and entertainment.
Moniker: gadalka
Tags:
  - dream-journal
  - kumalak
  - lunar-calendar
  - reflection
  - tarot
  - widgets
ReleaseNotes: >-
  Gadalka v{VERSION} for Windows 10/11: added native first-party anonymous product telemetry
  (zero PII, zero third-party SDKs) across the Windows System Tray helper, alongside live lunar
  status, global Ctrl+Shift+G hotkey, obsidian-and-gold quick menu, and Windows 11 Widgets Board
  Adaptive Card v1.6 template.
ReleaseNotesUrl: https://github.com/Smolgrad/gadalka-desktop/releases/tag/v{VERSION}
ManifestType: defaultLocale
ManifestVersion: 1.6.0
""",
        encoding="utf-8",
    )

    (WINGET_MANIFEST_DIR / "Gadalka.GadalkaTV.locale.ru-RU.yaml").write_text(
        f"""# Created with Gadalka.tv Desktop Packager v{VERSION}
# yaml-language-server: $schema=https://aka.ms/winget-manifest.locale.1.6.0.schema.json

PackageIdentifier: Gadalka.GadalkaTV
PackageVersion: {VERSION}
PackageLocale: ru-RU
Publisher: Gadalka.tv
PublisherUrl: https://app.gadalka.tv/
PublisherSupportUrl: https://app.gadalka.tv/developer/
PrivacyUrl: https://app.gadalka.tv/privacy.html
Author: Gadalka.tv
PackageName: Гадалка (Gadalka.tv)
PackageUrl: https://app.gadalka.tv/
License: Проприетарная лицензия
LicenseUrl: https://app.gadalka.tv/terms.html
Copyright: Copyright (c) 2026 Gadalka.tv. Все права защищены.
ShortDescription: Карта дня, лунный календарь 2027, живой трей (Ctrl+Shift+G), виджет Windows 11, Таро и Кумалак 41 (18+).
Description: >-
  Гадалка (Gadalka.tv) — спокойное пространство для ежедневного самопознания на Windows 10 и Windows 11:
  расклады Таро 78, традиционный казахский Кумалак на 41 камушек, офлайн-сонник, лунный календарь 2027,
  живой статус лунного дня в системном трее с горячей клавишей Ctrl+Shift+G, карточка для панели виджетов
  Windows 11 и приватный чат с Татьяной. Предназначено для пользователей старше 18 лет.
Tags:
  - дневник-снов
  - кумалак
  - лунный-календарь
  - сонник
  - таро
  - виджеты
ReleaseNotes: >-
  Выпуск v{VERSION} для Windows 10/11: встроена анонимная first-party продуктовая телеметрия
  самообучения 360° (0 ПДн, 0 сторонних трекеров) в системный трей, а также живой статус лунного дня,
  быстрое меню (Карта дня, Чат с Татьяной, Кумалак 41), глобальная клавиша Ctrl+Shift+G и
  Adaptive Card v1.6 для Windows 11 Widgets Board.
ReleaseNotesUrl: https://github.com/Smolgrad/gadalka-desktop/releases/tag/v{VERSION}
ManifestType: locale
ManifestVersion: 1.6.0
""",
        encoding="utf-8",
    )


def main() -> None:
    validate_json_assets()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    layout_dir = OUT_DIR / f"_layout_{OUT_MSIX.stem}"
    if layout_dir.exists():
        shutil.rmtree(layout_dir)

    (layout_dir / "Images").mkdir(parents=True, exist_ok=True)
    (layout_dir / "Assets" / "Tray").mkdir(parents=True, exist_ok=True)
    (layout_dir / "Assets" / "Widgets").mkdir(parents=True, exist_ok=True)

    icon_img = Image.open(ICON_SRC).convert("RGBA")
    r = int(BG_HEX.lstrip("#")[0:2], 16)
    g = int(BG_HEX.lstrip("#")[2:4], 16)
    b = int(BG_HEX.lstrip("#")[4:6], 16)
    bg_rgba = (r, g, b, 255)

    with zipfile.ZipFile(TEMPLATE_APPX, "r") as zt:
        (layout_dir / "resources.pri").write_bytes(zt.read("resources.pri"))
        for info in zt.infolist():
            if info.filename.startswith("Images/") and info.filename.endswith(".png"):
                im_t = Image.open(io.BytesIO(zt.read(info.filename)))
                w, h = im_t.size
                if w == h:
                    out_im = icon_img.resize((w, h), Image.LANCZOS)
                else:
                    out_im = Image.new("RGBA", (w, h), bg_rgba)
                    side = int(min(w, h) * 0.72)
                    ic = icon_img.resize((side, side), Image.LANCZOS)
                    out_im.paste(ic, ((w - side) // 2, (h - side) // 2), ic)
                out_im.save(layout_dir / info.filename, "PNG", optimize=True)

    # Copy Windows Tray helper + multi-size .ico + Windows 11 Widgets Adaptive Card assets
    generate_multi_size_ico(icon_img, layout_dir / "Assets/Tray/Gadalka.ico")
    shutil.copy2(WIN_SRC / "GadalkaTray.ps1", layout_dir / "Assets/Tray/GadalkaTray.ps1")
    shutil.copy2(WIN_SRC / "Start-GadalkaTray.cmd", layout_dir / "Assets/Tray/Start-GadalkaTray.cmd")
    shutil.copy2(
        WIN_SRC / "GadalkaDailyWidget.adaptivecard.json",
        layout_dir / "Assets/Widgets/GadalkaDailyWidget.adaptivecard.json",
    )
    shutil.copy2(
        WIN_SRC / "GadalkaDailyWidget.data.json",
        layout_dir / "Assets/Widgets/GadalkaDailyWidget.data.json",
    )
    shutil.copy2(
        WIN_SRC / "GadalkaWidgetProvider.manifest.json",
        layout_dir / "Assets/Widgets/GadalkaWidgetProvider.manifest.json",
    )

    edge_app_id = crx_app_id(APP_URL)
    appx_manifest = f"""<?xml version="1.0" encoding="utf-8"?>
<Package
  xmlns="http://schemas.microsoft.com/appx/manifest/foundation/windows10"
  xmlns:uap="http://schemas.microsoft.com/appx/manifest/uap/windows10"
  xmlns:uap10="http://schemas.microsoft.com/appx/manifest/uap/windows10/10"
  xmlns:build="http://schemas.microsoft.com/developer/appx/2015/build"
  IgnorableNamespaces="uap uap10 build">
  <Identity Name="{xml_escape(PACKAGE_ID)}" Publisher="{xml_escape(PUBLISHER_CN)}" Version="{xml_escape(MSIX_VERSION)}" ProcessorArchitecture="neutral" />
  <Properties>
    <DisplayName>{xml_escape(DISPLAY_NAME)}</DisplayName>
    <PublisherDisplayName>{xml_escape(PUBLISHER_DISPLAY)}</PublisherDisplayName>
    <Logo>Images\\StoreLogo.png</Logo>
  </Properties>
  <Dependencies>
    <TargetDeviceFamily Name="Windows.Universal" MinVersion="10.0.19041.0" MaxVersionTested="10.0.26100.0" />
    <uap10:HostRuntimeDependency Name="Microsoft.MicrosoftEdge.Stable" Publisher="CN=Microsoft Corporation, O=Microsoft Corporation, L=Redmond, S=Washington, C=US" MinVersion="1.0.0.0" />
  </Dependencies>
  <Resources>
    <Resource Language="en-us" />
  </Resources>
  <Applications>
    <Application Id="App" uap10:HostId="PWA" uap10:Parameters="--app-id={edge_app_id} --ip-edge-aumid=Microsoft.MicrosoftEdge.Stable_8wekyb3d8bbwe!MSEDGE --app-fallback-url={xml_escape(APP_URL)} --display-mode=standalone --windows-store-app">
      <uap:VisualElements DisplayName="{xml_escape(DISPLAY_NAME)}" Description="{xml_escape(DESCRIPTION)}" BackgroundColor="{xml_escape(BG_HEX)}" Square150x150Logo="Images\\Square150x150Logo.png" Square44x44Logo="Images\\Square44x44Logo.png">
        <uap:DefaultTile Wide310x150Logo="Images\\Wide310x150Logo.png" Square71x71Logo="Images\\SmallTile.png" Square310x310Logo="Images\\LargeTile.png" ShortName="{xml_escape(SHORT_NAME)}" />
        <uap:SplashScreen Image="Images\\SplashScreen.png" BackgroundColor="{xml_escape(BG_HEX)}" />
      </uap:VisualElements>
    </Application>
  </Applications>
  <Capabilities>
    <Capability Name="internetClient" />
  </Capabilities>
  <build:Metadata>
    <build:Item Name="PWABuilder" Value="f1942deb-3436-4ccd-bcf7-87abc78105b7" />
    <build:Item Name="GadalkaDesktopFeatures" Value="Windows11WidgetsAdaptiveCard16;WindowsTrayCtrlShiftG;FirstPartyAnonymousTelemetry360" />
  </build:Metadata>
</Package>
"""
    (layout_dir / "AppxManifest.xml").write_bytes(appx_manifest.encode("utf-8"))

    payload_files = []
    for p in sorted(layout_dir.rglob("*")):
        if p.is_file() and p.name not in ("AppxBlockMap.xml", "[Content_Types].xml"):
            rel_posix = p.relative_to(layout_dir).as_posix()
            rel_win = rel_posix.replace("/", "\\")
            payload_files.append((p, rel_posix, rel_win))

    bm_lines = [
        '<?xml version="1.0" encoding="UTF-8" standalone="no"?>',
        '<BlockMap xmlns="http://schemas.microsoft.com/appx/2010/blockmap" HashMethod="http://www.w3.org/2001/04/xmlenc#sha256">',
    ]
    for p, rel_posix, rel_win in payload_files:
        data = p.read_bytes()
        lfh_size = 30 + len(rel_posix.encode("utf-8"))
        bm_lines.append(f'  <File Name="{rel_win}" Size="{len(data)}" LfhSize="{lfh_size}">')
        for i in range(0, len(data), 65536):
            chunk = data[i : i + 65536]
            h_b64 = base64.b64encode(hashlib.sha256(chunk).digest()).decode("ascii")
            bm_lines.append(f'    <Block Hash="{h_b64}"/>')
        bm_lines.append("  </File>")
    bm_lines.append("</BlockMap>")
    blockmap_bytes = ("\r\n".join(bm_lines) + "\r\n").encode("utf-8")

    content_types_bytes = """<?xml version="1.0" encoding="UTF-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="cmd" ContentType="text/plain" />
  <Default Extension="ico" ContentType="image/x-icon" />
  <Default Extension="json" ContentType="application/json" />
  <Default Extension="png" ContentType="image/png" />
  <Default Extension="pri" ContentType="application/octet-stream" />
  <Default Extension="ps1" ContentType="text/plain" />
  <Default Extension="xml" ContentType="application/xml" />
  <Override PartName="/AppxManifest.xml" ContentType="application/vnd.ms-appx.manifest+xml" />
  <Override PartName="/AppxBlockMap.xml" ContentType="application/vnd.ms-appx.blockmap+xml" />
</Types>
""".encode("utf-8")

    with zipfile.ZipFile(OUT_MSIX, "w", compression=zipfile.ZIP_STORED) as zf:
        for p, rel_posix, _ in payload_files:
            zi = zipfile.ZipInfo(rel_posix, date_time=(2026, 12, 30, 20, 40, 0))
            zi.compress_type = zipfile.ZIP_STORED
            zi.extra = b""
            zf.writestr(zi, p.read_bytes())
        for meta_name, meta_bytes in [
            ("AppxBlockMap.xml", blockmap_bytes),
            ("[Content_Types].xml", content_types_bytes),
        ]:
            zi = zipfile.ZipInfo(meta_name, date_time=(2026, 12, 30, 20, 40, 0))
            zi.compress_type = zipfile.ZIP_STORED
            zi.extra = b""
            zf.writestr(zi, meta_bytes)

    # Verify zero extra bytes in Local File Headers (required by MSIX AppxBlockMap LfhSize)
    raw_zip = OUT_MSIX.read_bytes()
    pos = 0
    while raw_zip[pos : pos + 4] == b"PK\x03\x04":
        comp_size, _, name_len, extra_len = struct.unpack("<IIHH", raw_zip[pos + 18 : pos + 30])
        assert extra_len == 0, f"Non-zero extra field at offset {pos}"
        pos = pos + 30 + name_len + comp_size

    shutil.rmtree(layout_dir, ignore_errors=True)

    sha256 = hashlib.sha256(raw_zip).hexdigest()
    write_winget_manifests(sha256.upper())
    print(f"OK: {OUT_MSIX} ({len(raw_zip)} bytes) sha256={sha256}")


if __name__ == "__main__":
    main()
