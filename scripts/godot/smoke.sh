#!/usr/bin/env bash
# npm run smoke -- [--edition=greenzone] [<name>...]: the smoke runner (godot/src/automation/smoke.gd), headless
# (no Xvfb: nothing is drawn, every check reads the game's state); during the port the Godot side of the TS game's
# scripts/story-smoke.mjs.
# Without names (the TS's `npm run smoke`: every sub-level, then every group; phase 15): three runs, every sub-level of
# the full game in one (`--sub-levels`, as the TS's loop plays them in one page), then every group of the full game in
# another, then every group of the Green Zone test edition in a third (phase 06). With `--edition=greenzone` and no
# names: the edition's groups alone (main_green_zone.gd: menus-walk and walk, Smoke.EDITION_GROUPS).
# Names, each in a run of its own:
#   - a group (`--group=<g>`; `a,b` plays those in one game): npm run smoke -- progress menus
#   - a sub-level's id (`1.1`, `7.3`; `UI`, DEBUG > STORY UI's development sub-level; phase 07): played by skips as
#     scripts/story-smoke.mjs plays it (`--story=<id>`), and with `--auto` (or `--auto=1`, with `--skill=`, `--ending=`,
#     `--choice=`, `--seed=`, `--max=`) by the autopilot to its end: npm run smoke -- 1.1 1.2 / -- UI --auto
#   - `all`: every sub-level alone (`--sub-levels`, the first run of the default; `--auto` and its flags apply to it too)
# Exit 0 when every run passed, else the first failure's exit code (1 a check failed or an error was logged, 2 the
# runner gave no result, 124 the timeout). Run npm run prepare first on a fresh clone.
set -uo pipefail
cd "$(dirname "$0")/../.."
# Each run's time limit (s): the sub-levels run is the longest (every sub-level skipped through; much longer with --auto).
LIMIT=600
SUB_LEVELS_LIMIT=1800
run() {  # [--edition=greenzone] [--group=<g> | --story=<id> | --sub-levels] [story flags]
  timeout "$LIMIT" godot --headless --path godot --fixed-fps 60 --audio-driver Dummy -- --runner=smoke "$@"
}
sub_levels() {  # [--edition=greenzone] [story flags]
  local LIMIT=$SUB_LEVELS_LIMIT
  run "$@" --sub-levels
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
  if [ ${#EDITION[@]} = 0 ]; then
    sub_levels "${STORY_FLAGS[@]}"
    note $?
    run
    note $?
    run --edition=greenzone
    note $?
  else
    run "${EDITION[@]}"
    note $?
  fi
else
  for name in "${NAMES[@]}"; do
    if [ "$name" = all ]; then
      sub_levels "${EDITION[@]}" "${STORY_FLAGS[@]}"
    elif [[ "$name" =~ ^([0-9]+\.[0-9]+|UI)$ ]]; then
      run "${EDITION[@]}" "--story=$name" "${STORY_FLAGS[@]}"
    else
      run "${EDITION[@]}" "--group=$name"
    fi
    note $?
  done
fi
[ "$FIRST" = 0 ] || echo "smoke: failed (exit $FIRST)"
exit "$FIRST"
