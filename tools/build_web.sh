#!/usr/bin/env bash
# 匯出網頁版到 build/web。用法：tools/build_web.sh <godot 執行檔> [版本號]
set -e
cd "$(dirname "$0")/.."
GODOT="$1"; VER="${2:-dev}"; OUT=build/web
rm -rf "$OUT"; mkdir -p "$OUT"; touch build/.gdignore
"$GODOT" --headless --path . --export-release "Web" "$OUT/index.html"
test -s "$OUT/index.pck" && test -s "$OUT/index.wasm"
cp web/ink_audio.js web/ink_save.js web/ink_view.js web/manifest.json web/kai.woff2 web/cover.jpg web/icon-192.png web/icon-512.png "$OUT/"
python3 tools/web_view.py "$OUT/index.js"
python3 tools/web_audio.py "$OUT/audio"
# 手機會快取舊檔：每次發佈給檔案一個新版本號
sed -i "s/window.INK_BUILD = \"dev\"/window.INK_BUILD = \"$VER\"/; s#src=\"ink_audio.js\"#src=\"ink_audio.js?v=$VER\"#; s#src=\"ink_view.js\"#src=\"ink_view.js?v=$VER\"#; s#src=\"ink_save.js\"#src=\"ink_save.js?v=$VER\"#; s#src=\"audio/sounds.js\"#src=\"audio/sounds.js?v=$VER\"#" "$OUT/index.html"
touch "$OUT/.nojekyll"
ls -la "$OUT"; du -sh "$OUT"
