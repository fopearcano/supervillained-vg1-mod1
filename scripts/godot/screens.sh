#!/usr/bin/env bash
# npm run godot:screens -- [<scenario>...]: the Godot port's screenshots into docs/screens-godot/<scenario>.png, one
# Xvfb run each through scripts/godot/shot.sh (the screens runner, godot/src/automation/screens.gd). Without names,
# every scenario the runner lists (`--runner=screens --list`, headless). A name ending in -landscape runs sideways
# (the window 860x400, --landscape). Exit 0 when every shot was saved, else the first failure's exit code (shot.sh).
# Compare them with the TS's: npm run godot:compare -- <name>... (scripts/godot/side_by_side.py). A name starting with
# edition- plays the Green Zone test edition (--edition=greenzone, phase 06).
set -uo pipefail
cd "$(dirname "$0")/../.."
NAMES=("$@")
if [ ${#NAMES[@]} = 0 ]; then
  mapfile -t NAMES < <(timeout 120 godot --headless --path godot --audio-driver Dummy --fixed-fps 60 \
    -- --runner=screens --list 2>/dev/null | sed -n 's/^scenario //p')
  if [ ${#NAMES[@]} = 0 ]; then
    echo "screens: the screens runner listed no scenario (does godot/src/main.gd start the runners? npm run godot:prepare first)"
    exit 1
  fi
fi
OUT_DIR="$PWD/docs/screens-godot"
mkdir -p "$OUT_DIR"
FIRST=0
FAILED=()
for name in "${NAMES[@]}"; do
  ARGS=("--scenario=$name" "--out=$OUT_DIR/$name.png")
  case "$name" in *-landscape) ARGS+=(--landscape) ;; esac
  case "$name" in edition-*) ARGS+=(--edition=greenzone) ;; esac
  bash scripts/godot/shot.sh "${ARGS[@]}"
  CODE=$?
  if [ "$CODE" != 0 ]; then
    FAILED+=("$name")
    [ "$FIRST" != 0 ] || FIRST=$CODE
  fi
done
if [ ${#FAILED[@]} -gt 0 ]; then
  echo "screens: ${#FAILED[@]} of ${#NAMES[@]} failed: ${FAILED[*]}"
  exit "$FIRST"
fi
echo "screens: ${#NAMES[@]} shots in docs/screens-godot/"
