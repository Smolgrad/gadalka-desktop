#!/usr/bin/env python3
"""
Gadalka.tv v2.15.0 — Linux System Tray / AppIndicator Live Status Daemon.
Works across modern and older Linux desktops:
  1. AyatanaAppIndicator3 (Ubuntu 22.04/24.04+, Debian 12+, GNOME AppIndicator, KDE Plasma 6)
  2. AppIndicator3 (older Ubuntu 18.04/20.04, Linux Mint, Unity)
  3. Gtk.StatusIcon (XFCE, MATE, LXDE, i3, older X11 desktops)
  4. Graceful silent exit if headless / no GTK available (never breaks launcher).
"""
import datetime
import fcntl
import json
import math
import os
import shutil
import signal
import subprocess
import sys
import threading
import urllib.request
from pathlib import Path

APP_ID = "tv.gadalka.app"
DAILY_URL = "https://api.app.gadalka.tv/v1/daily"
TIMING_URL = "https://api.app.gadalka.tv/v1/daily/timing?market=ru"
REFRESH_INTERVAL_SEC = 1800
LOCK_PATH = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "gadalka-tv-tray.lock"

ARCANA = [
    ("Шут", "Один лёгкий и честный шаг откроет новую дорогу."),
    ("Маг", "В ваших руках уже есть всё нужное — соберите фокус на главном."),
    ("Жрица", "Не торопите события: верный ответ придёт в тишине."),
    ("Императрица", "Поберегите себя и окружите дом теплом."),
    ("Император", "Спокойный порядок и ясные границы дадут опору."),
    ("Иерофант", "Прислушайтесь к проверенной мудрости."),
    ("Влюблённые", "Откройте тёплый и честный диалог без спешки."),
    ("Колесница", "Соберите волю в единый вектор и смело двигайтесь вперёд."),
    ("Сила", "Мягкое терпение сегодня сильнее нажима."),
    ("Отшельник", "Полчаса тишины сделают решение очевидным."),
    ("Колесо Фортуны", "Ловите благой поворот обстоятельств."),
    ("Справедливость", "Взвешенное решение закрепит прочный результат."),
    ("Повешенный", "Новый взгляд и пауза сберегут ваши силы."),
    ("Смерть", "Отпустите отжившее — впереди светлое обновление."),
    ("Умеренность", "Спокойный ритм и терпение бережно соединят всё нужное."),
    ("Дьявол", "Сохраняйте ясность и внутреннюю свободу выбора."),
    ("Башня", "Освобождение от лишнего открывает прочный фундамент."),
    ("Звезда", "Верьте в дальнюю цель — день наполнен поддержкой."),
    ("Луна", "Проверяйте предчувствия мягко, без поспешных выводов."),
    ("Солнце", "Светлый день для добрых вестей и смелых планов."),
    ("Суд", "Прислушайтесь к внутреннему зову и важному шагу."),
    ("Мир", "Поблагодарите пройденный путь — открывается новый простор."),
]


def offline_snapshot() -> dict:
    now = datetime.datetime.now(datetime.timezone.utc)
    ref = datetime.datetime(2000, 1, 6, 18, 14, 0, tzinfo=datetime.timezone.utc)
    synodic = 29.53058867
    cycle = ((now - ref).total_seconds() / 86400.0) % synodic
    lunar_day = min(30, max(1, int(math.floor(cycle)) + 1))
    if lunar_day in (1, 29, 30):
        phase, power = "Новолуние", "10:00–12:00"
    elif lunar_day <= 13:
        phase, power = "Растущая Луна", "11:00–13:30"
    elif lunar_day <= 16:
        phase, power = "Полнолуние", "19:30–21:30"
    else:
        phase, power = "Убывающая Луна", "20:00–22:00"
    card_name, card_advice = ARCANA[(now.timetuple().tm_yday + lunar_day) % len(ARCANA)]
    return {
        "lunar_day": lunar_day,
        "phase": phase,
        "card_name": card_name,
        "card_advice": card_advice,
        "power_window": power,
    }


def fetch_snapshot() -> dict:
    snap = offline_snapshot()
    headers = {"User-Agent": "GadalkaDesktop/2.15.0 (Linux)"}
    try:
        req = urllib.request.Request(DAILY_URL, headers=headers)
        with urllib.request.urlopen(req, timeout=8) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        if isinstance(data.get("moon"), dict):
            snap["lunar_day"] = int(data["moon"].get("lunarDay", snap["lunar_day"]))
            snap["phase"] = str(data["moon"].get("phaseName", snap["phase"]))
        if isinstance(data.get("cardOfTheDay"), dict):
            snap["card_name"] = str(data["cardOfTheDay"].get("name", snap["card_name"]))
            snap["card_advice"] = str(data["cardOfTheDay"].get("advice", snap["card_advice"]))
    except Exception:
        pass
    try:
        req = urllib.request.Request(TIMING_URL, headers=headers)
        with urllib.request.urlopen(req, timeout=8) as resp:
            timing = json.loads(resp.read().decode("utf-8"))
        peak = timing.get("peakWindow")
        if isinstance(peak, dict) and peak.get("start") and peak.get("end"):
            snap["power_window"] = f"{peak['start']}–{peak['end']}"
    except Exception:
        pass
    return snap


def open_action(action: str) -> None:
    launcher = shutil.which("gadalka-tv") or shutil.which("gadalka") or "/usr/bin/gadalka-tv"
    if os.path.exists(launcher):
        subprocess.Popen([launcher, "--no-tray", action], start_new_session=True)
    else:
        url_map = {
            "today": "https://app.gadalka.tv/",
            "chat": "https://app.gadalka.tv/chat",
            "dreams": "https://app.gadalka.tv/sonnik/",
            "kumalak": "https://app.gadalka.tv/kumalak/index.html",
            "tarot": "https://app.gadalka.tv/tarot78/",
            "tv": "https://app.gadalka.tv/tv/",
        }
        subprocess.Popen(["xdg-open", url_map.get(action, "https://app.gadalka.tv/")], start_new_session=True)


def notify_desktop(snap: dict) -> None:
    if shutil.which("notify-send"):
        title = f"✦ {snap['lunar_day']} л.д. · {snap['card_name']}"
        body = f"Час силы: {snap['power_window']}\n{snap['card_advice']}"
        subprocess.Popen(
            ["notify-send", "-a", "Gadalka", "-i", APP_ID, title, body],
            start_new_session=True,
        )


def acquire_single_instance_lock():
    try:
        fp = open(LOCK_PATH, "w")
        fcntl.flock(fp.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        fp.write(str(os.getpid()))
        fp.flush()
        return fp
    except OSError:
        return None


def main() -> int:
    if "--print-status" in sys.argv:
        snap = fetch_snapshot()
        print(f"✦ {snap['lunar_day']} л.д. · {snap['card_name']} · Час силы {snap['power_window']}")
        return 0

    lock_fp = acquire_single_instance_lock()
    if lock_fp is None:
        return 0

    try:
        import gi
        gi.require_version("Gtk", "3.0")
        from gi.repository import GLib, Gtk
    except Exception:
        return 0

    indicator_mod = None
    for mod_name in ("AyatanaAppIndicator3", "AppIndicator3"):
        try:
            gi.require_version(mod_name, "0.1")
            indicator_mod = getattr(__import__("gi.repository", fromlist=[mod_name]), mod_name)
            break
        except Exception:
            continue

    state = {"snap": offline_snapshot()}

    menu = Gtk.Menu()
    item_header = Gtk.MenuItem(label="✦ Gadalka.tv")
    item_header.set_sensitive(False)
    item_power = Gtk.MenuItem(label="Час силы: загрузка…")
    item_power.set_sensitive(False)

    def mk_item(label: str, cb) -> Gtk.MenuItem:
        mi = Gtk.MenuItem(label=label)
        mi.connect("activate", lambda *_: cb())
        return mi

    menu.append(item_header)
    menu.append(item_power)
    menu.append(Gtk.SeparatorMenuItem())
    menu.append(mk_item("Карта дня", lambda: open_action("today")))
    menu.append(mk_item("✦ Чат с Татьяной", lambda: open_action("chat")))
    menu.append(mk_item("Сонник", lambda: open_action("dreams")))
    menu.append(mk_item("Кумалак 41", lambda: open_action("kumalak")))
    menu.append(mk_item("Таро 78", lambda: open_action("tarot")))
    menu.append(mk_item("Вечерний режим (ТВ)", lambda: open_action("tv")))
    menu.append(Gtk.SeparatorMenuItem())
    menu.append(mk_item("Показать уведомление дня", lambda: notify_desktop(state["snap"])))
    item_refresh = Gtk.MenuItem(label="Обновить лунный ритм")
    menu.append(item_refresh)
    menu.append(Gtk.SeparatorMenuItem())
    menu.append(mk_item("Выход из трея", Gtk.main_quit))
    menu.show_all()

    indicator = None
    status_icon = None
    if indicator_mod is not None:
        indicator = indicator_mod.Indicator.new(
            APP_ID,
            APP_ID,
            indicator_mod.IndicatorCategory.APPLICATION_STATUS,
        )
        indicator.set_status(indicator_mod.IndicatorStatus.ACTIVE)
        indicator.set_menu(menu)
    else:
        status_icon = Gtk.StatusIcon.new_from_icon_name(APP_ID)
        status_icon.connect("activate", lambda *_: open_action("today"))
        status_icon.connect("popup-menu", lambda icon, btn, t: menu.popup(None, None, None, None, btn, t))

    def apply_snapshot(snap: dict) -> bool:
        state["snap"] = snap
        short_card = snap["card_name"][:14] + ("…" if len(snap["card_name"]) > 14 else "")
        bar_label = f"✦ {snap['lunar_day']} л.д. · {short_card}"
        item_header.set_label(f"✦ {snap['lunar_day']} л.д. ({snap['phase']}) · {snap['card_name']}")
        item_power.set_label(f"Час силы: {snap['power_window']}")
        if indicator is not None:
            try:
                indicator.set_label(bar_label, "✦ 30 л.д. · Умеренность")
                indicator.set_title(f"Gadalka · {bar_label}")
            except Exception:
                pass
        elif status_icon is not None:
            status_icon.set_tooltip_text(f"Gadalka · {snap['lunar_day']} л.д. · {snap['card_name']} · {snap['power_window']}")
        return False

    def trigger_refresh(*_args) -> bool:
        def worker():
            snap = fetch_snapshot()
            GLib.idle_add(apply_snapshot, snap)
        threading.Thread(target=worker, daemon=True).start()
        return True

    item_refresh.connect("activate", lambda *_: trigger_refresh())
    apply_snapshot(state["snap"])
    trigger_refresh()
    GLib.timeout_add_seconds(REFRESH_INTERVAL_SEC, trigger_refresh)

    signal.signal(signal.SIGINT, signal.SIG_DFL)
    Gtk.main()
    return 0


if __name__ == "__main__":
    sys.exit(main())
