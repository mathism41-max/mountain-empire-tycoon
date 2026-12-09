#!/usr/bin/env bash
# Rend les maquettes HTML de ce dossier en PNG 1920 x 1080 avec Chrome sans écran (ui-ux, 2026-12-09).
# Usage (Git Bash) : bash docs/ui/maquettes/menus-v2/render.sh [fichier.html ...]
# Les polices sont celles livrées avec Roblox (content/fonts) : copiées dans fonts/ (non versionné, .gitignore).
set -euo pipefail
cd "$(dirname "$0")"
if [ ! -f fonts/Kalam-Regular.ttf ]; then
  src=$(ls -d "$LOCALAPPDATA"/Roblox/Versions/*/content/fonts | head -1)
  mkdir -p fonts
  for f in Kalam-Regular.ttf Merriweather-Regular.ttf Merriweather-Italic.ttf BuilderSans-Medium.otf BuilderSans-Bold.otf \
    BuilderSans-ExtraBold.otf SpecialElite-Regular.ttf Oswald-Bold.ttf Oswald-Regular.ttf JosefinSans-Regular.ttf \
    Montserrat-Black.ttf Montserrat-Bold.ttf PatrickHand-Regular.ttf; do cp "$src/$f" fonts/; done
fi
chrome="/c/Program Files/Google/Chrome/Application/chrome.exe"
files=("$@")
[ ${#files[@]} -eq 0 ] && files=(*.html)
for html in "${files[@]}"; do
  png="${html%.html}.png"
  win=$(cygpath -w "$PWD/$html")
  out=$(cygpath -w "$PWD/$png")
  "$chrome" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --window-size=1920,1080 --virtual-time-budget=3000 --screenshot="$out" "file:///${win//\\//}" >/dev/null 2>&1
  echo "rendu : $png"
done
