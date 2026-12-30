#!/bin/sh
set -eu

BASE_URL="https://app.gadalka.tv/"
TARGET_URL="$BASE_URL"

case "${1:-}" in
  tarot)   TARGET_URL="https://app.gadalka.tv/tarot78/" ;;
  kumalak) TARGET_URL="https://app.gadalka.tv/kumalak/index.html" ;;
  dreams)  TARGET_URL="https://app.gadalka.tv/sonnik/" ;;
  chat)    TARGET_URL="https://app.gadalka.tv/chat" ;;
  tv)      TARGET_URL="https://app.gadalka.tv/tv/" ;;
  https://app.gadalka.tv/*) TARGET_URL="$1" ;;
esac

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
