#!/usr/bin/env bash
# npm run prepare (docs/godot-port/SETUP.md, section 2): Godot's import (the .godot/ cache: class_name globals,
# imported textures, the .gd.uid files) of the project and its committed art (godot/art/, with its .import files since
# the switch-over), then every .gd under godot/, tracked or not, parsed with --check-only (the import exits 0 even with
# broken scripts). Needed after a fresh clone, a new, renamed or deleted class_name, and new art (then commit the
# .import files Godot wrote beside it). Exit 1 on a failure.
# `prepare` is also npm's lifecycle name: a bare `npm install` or `npm ci` runs it after installing. There it does
# nothing (Godot may not be installed yet: `npm run setup` comes after `npm install`); `npm run prepare` runs it.
set -euo pipefail
cd "$(dirname "$0")/../.."
case "${npm_command:-}" in
  install|ci) echo "prepare: skipped by npm ${npm_command} (run npm run prepare once Godot is set up: npm run setup)"; exit 0 ;;
esac
mkdir -p build
python3 -I scripts/godot/sync_art.py | tail -1

LOG="$PWD/build/godot-import.log"
if ! timeout 900 godot --headless --path godot --import >"$LOG" 2>&1; then
  tail -30 "$LOG"; echo "prepare: the import failed (log: build/godot-import.log)"; exit 1
fi
grep -E "^(ERROR|SCRIPT ERROR|USER ERROR)" "$LOG" | head -20 || true
echo "prepare: imported (log: build/godot-import.log)"

# Every script, new ones too: a script is untracked until git add, and a parse error must not slip past the gate.
# Read NUL-separated (git quotes a name with an accent otherwise), only what is on disk (a file deleted but still in
# the index is not a script), and never an empty list: the project has scripts, so none means git failed.
LIST="$PWD/build/godot-scripts.lst"
git ls-files -z --cached --others --exclude-standard -- 'godot/*.gd' >"$LIST"
SCRIPTS=()
while IFS= read -r -d '' f; do
  if [ -f "$f" ]; then SCRIPTS+=("${f#godot/}"); fi
done <"$LIST"
if [ ${#SCRIPTS[@]} -eq 0 ]; then echo "prepare: no .gd file found under godot/ (did git ls-files fail?)"; exit 1; fi
mapfile -d '' -t SCRIPTS < <(printf '%s\0' "${SCRIPTS[@]}" | sort -z -u)
parse() {  # one script; prints PARSE ERROR and Godot's message on failure
  local out
  if ! out=$(timeout 60 godot --headless --path godot --check-only -s "res://$1" 2>&1); then
    printf 'PARSE ERROR %s\n%s\n' "$1" "$(grep -E 'ERROR|error' <<<"$out" | head -5)"; return 1
  fi
}
export -f parse
FAILED=0
printf '%s\0' "${SCRIPTS[@]}" | xargs -0 -n 1 -P 4 bash -c 'parse "$0"' || FAILED=1
if [ "$FAILED" != 0 ]; then echo "prepare: parse errors (above)"; exit 1; fi
echo "prepare: ${#SCRIPTS[@]} scripts parsed, no parse error"
