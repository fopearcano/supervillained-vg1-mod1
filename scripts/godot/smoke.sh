#!/usr/bin/env bash
# npm run godot:smoke -- [--edition=greenzone] [<group>...]: the smoke runner (godot/src/automation/smoke.gd), headless
# (no Xvfb: nothing is drawn, every check reads the game's state): each group named in its own run
# (`--runner=smoke --group=<g>`), or one run of every group without names. `--edition=greenzone` plays the Green Zone
# test edition (main_green_zone.gd: its groups are menus-walk and walk, Smoke.EDITION_GROUPS). Without arguments: every
# group of the full game in one run, then every group of the edition in another (phase 06). Later phases add groups.
# Phase 07, the story's sub-levels: a name that is a sub-level's id (`1.1`, `7.3`; `UI`, DEBUG > STORY UI's development
# sub-level) is played in a run of its own (`--story=<id>`: as scripts/story-smoke.mjs plays it, by skips), and with
# `--auto` (or `--auto=1`, with `--skill=`, `--ending=`, `--choice=`, `--seed=`, `--max=`) by the autopilot to its end:
#   npm run godot:smoke -- 1.1 1.2          npm run godot:smoke -- UI --auto
# Exit 0 when every run passed, else the first failure's exit code (1 a check failed or an error was logged, 2 the
# runner gave no result, 124 the timeout). Run npm run godot:prepare first on a fresh clone.
set -uo pipefail
cd "$(dirname "$0")/../.."
run() {  # [--edition=greenzone] [--group=<g>]
  timeout 600 godot --headless --path godot --fixed-fps 60 --audio-driver Dummy -- --runner=smoke "$@"
}
EDITION=()
NAMES=()
STORY_FLAGS=()
for arg in "$@"; do
  case "$arg" in
    --edition=*) EDITION=("$arg") ;;
    --auto) STORY_FLAGS+=("--auto=1") ;;
    --auto=*|--skill=*|--ending=*|--choice=*|--seed=*|--max=*) STORY_FLAGS+=("$arg") ;;
    *) NAMES+=("$arg") ;;
  esac
done
FIRST=0
note() { [ "$1" = 0 ] || [ "$FIRST" != 0 ] || FIRST=$1; }
if [ ${#NAMES[@]} = 0 ]; then
  run "${EDITION[@]}"
  note $?
  if [ ${#EDITION[@]} = 0 ]; then
    run --edition=greenzone
    note $?
  fi
else
  for name in "${NAMES[@]}"; do
    if [[ "$name" =~ ^([0-9]+\.[0-9]+|UI)$ ]]; then
      run "${EDITION[@]}" "--story=$name" "${STORY_FLAGS[@]}"
    else
      run "${EDITION[@]}" "--group=$name"
    fi
    note $?
  done
fi
[ "$FIRST" = 0 ] || echo "smoke: failed (exit $FIRST)"
exit "$FIRST"
