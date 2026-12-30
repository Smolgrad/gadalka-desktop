#!/bin/sh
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
