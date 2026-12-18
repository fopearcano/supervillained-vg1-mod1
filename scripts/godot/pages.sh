#!/usr/bin/env bash
# The Green Zone test edition's web build as GitHub Pages serves it (docs/godot-port/phases/17-platforms-release.md,
# step D; README, section 11, question 4): the preset "Web Green Zone" exported (scripts/godot/export.sh web-greenzone:
# the art synced, the edition's filter checked fresh), then copied into the folder the Pages workflow uploads,
#   build/pages/   index.html, index.js, index.wasm, index.pck, the PWA's index.manifest.json, index.service.worker.js,
#                  index.offline.html and its icons, the page's icons and boot splash; plus .nojekyll (Pages serves the
#                  files as they are).
# Phase 18 makes .github/workflows/pages-greenzone.yml run it (on a fresh runner: Godot and the web templates from
# scripts/godot/setup.sh, then this script) and upload build/pages/; until then it is run here, and the TS edition is
# what the page serves. A fresh clone is imported first (the class cache the export needs). Usage:
#   bash scripts/godot/pages.sh [--out DIR]    (default build/pages; DIR is emptied first)
set -euo pipefail
cd "$(dirname "$0")/../.."
OUT="$PWD/build/pages"
if [ "${1:-}" = "--out" ]; then OUT="$(realpath -m "${2:?pages: --out needs a folder}")"; fi
# OUT is emptied: only a folder of its own, below build/ (not build/ itself nor an export's folder) or outside the
# repository and not holding it.
case "$OUT/" in
  "$PWD/build/web/"*|"$PWD/build/web-greenzone/"*|"$PWD/build/web-debug/"*) echo "pages: refusing to empty $OUT"; exit 1 ;;
  "$PWD/build/"?*) ;;
  "$PWD/"*) echo "pages: refusing to empty $OUT (inside the repository: give a folder below build/)"; exit 1 ;;
  *) case "$PWD/" in "${OUT%/}/"*) echo "pages: refusing to empty $OUT (it holds the repository)"; exit 1 ;; esac ;;
esac
if [ ! -d godot/.godot ]; then
  python3 -I scripts/godot/sync_art.py | tail -1
  timeout 900 godot --headless --path godot --import >/dev/null 2>&1 || { echo "pages: the import failed"; exit 1; }
fi
bash scripts/godot/export.sh web-greenzone
SRC="$PWD/build/web-greenzone"
for f in index.html index.js index.wasm index.pck index.manifest.json index.service.worker.js index.offline.html; do
  [ -s "$SRC/$f" ] || { echo "pages: the export has no $f (the PWA must be on in \"Web Green Zone\")"; exit 1; }
done
rm -rf "$OUT"; mkdir -p "$OUT"
cp -R "$SRC"/. "$OUT"/
touch "$OUT/.nojekyll"
echo "pages: $(find "$OUT" -type f | wc -l) files, $(du -sh "$OUT" | cut -f1) in ${OUT#"$PWD"/} (the folder the Pages workflow uploads)"
