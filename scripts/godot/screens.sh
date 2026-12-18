#!/usr/bin/env bash
# npm run godot:screens -- [<name>...] [--art=new] [--landscape] [--size=WxH] [--jobs=N]: the Godot port's screenshots,
# one Xvfb run each through scripts/godot/shot.sh (the screens runner, godot/src/automation/screens.gd).
#
# A name is one of two kinds (`--runner=screens --list` prints both, headless):
# - a scenario of the runner (`scenario <id>`: the lock captures' twins, the port's own sheets): one shot into
#   docs/screens-godot/<id>.png; a name ending in -landscape runs sideways (the window 860x400, --landscape); a name
#   starting with edition- plays the Green Zone test edition (--edition=greenzone, phase 06);
# - a scenario of scripts/screenshot.mjs (`group <name>`: m1, story7, progress...; phase 15), or `environments` /
#   `exits` (scripts/capture_environment_screens.mjs, scripts/captureExitLandmarks.mjs): every shot of it, in the
#   folders the TS scripts write under docs/screens/, here under docs/screens-godot/: with --landscape (SV_LANDSCAPE=1)
#   in landscape/, with --size=WxH (SV_VIEWPORT) in [landscape/]WxH/, with --art=new (SV_ART=new) in art-new/
#   (environments: environments/<bank>/ for both banks; exits: [landscape/]exits/ or exits-new/).
# Without names: every scenario and every group (upright); with --art, --landscape or --size and no names: every group
# so but `environments` (upright only in the TS, both banks in one run). --jobs=N runs N at once (default 3; each run has its own XDG_DATA_HOME, so their user:// storages never meet;
# every run is stepped and seeded, so the images do not depend on it). Exit 0 when every run passed, else the first
# failure's exit code (shot.sh). Compare them with the TS's: npm run godot:compare -- <name>... or -- --all
# (scripts/godot/side_by_side.py).
set -uo pipefail
cd "$(dirname "$0")/../.."
NAMES=()
FLAGS=()
JOBS=3
for arg in "$@"; do
  case "$arg" in
    --art=*|--size=*|--landscape) FLAGS+=("$arg") ;;
    --jobs=*) JOBS="${arg#--jobs=}" ;;
    --*) echo "screens: unknown option \"$arg\" (--art=new, --landscape, --size=WxH, --jobs=N)"; exit 1 ;;
    *) NAMES+=("$arg") ;;
  esac
done
[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || { echo "screens: --jobs=$JOBS is not a whole number above 0"; exit 1; }
LIST=$(timeout 120 godot --headless --path godot --audio-driver Dummy --fixed-fps 60 -- --runner=screens --list 2>/dev/null)
mapfile -t SCENARIOS < <(sed -n 's/^scenario //p' <<<"$LIST")
mapfile -t TS_GROUPS < <(sed -n 's/^group //p' <<<"$LIST")
if [ ${#SCENARIOS[@]} = 0 ]; then
  echo "screens: the screens runner listed no scenario (does godot/src/main.gd start the runners? npm run godot:prepare first)"
  exit 1
fi
is_group() { local g; for g in "${TS_GROUPS[@]}"; do [ "$g" = "$1" ] && return 0; done; return 1; }
is_scenario() { local g; for g in "${SCENARIOS[@]}"; do [ "$g" = "$1" ] && return 0; done; return 1; }
# The runs, each "s:<scenario>" or "g:<group>": a name both lists hold (couch, controls: a lock shot and a TS
# scenario) is both runs, the scenario's one shot (--out a .png) and the group's (--out its folder).
ITEMS=()
if [ ${#NAMES[@]} = 0 ]; then
  if [ ${#FLAGS[@]} = 0 ]; then
    for n in "${SCENARIOS[@]}"; do ITEMS+=("s:$n"); done
    for g in "${TS_GROUPS[@]}"; do ITEMS+=("g:$g"); done
  else
    # Every group so, but `environments`, which the TS's script only takes upright, in both banks at once.
    for g in "${TS_GROUPS[@]}"; do [ "$g" = environments ] || ITEMS+=("g:$g"); done
  fi
else
  for n in "${NAMES[@]}"; do
    if [ ${#FLAGS[@]} != 0 ]; then ITEMS+=("g:$n"); continue; fi
    is_scenario "$n" && ITEMS+=("s:$n")
    is_group "$n" && ITEMS+=("g:$n")
    is_scenario "$n" || is_group "$n" || ITEMS+=("s:$n")
  done
fi
OUT_DIR="$PWD/docs/screens-godot"
mkdir -p "$OUT_DIR"
RESULTS=$(mktemp -d)
# One run: its own XDG_DATA_HOME, its output kept and printed whole when it ends, its exit code in RESULTS.
one() {  # <index> <item>
  local k="$1" kind="${2%%:*}" name="${2#*:}" xdg code
  local args=("--scenario=$name")
  if [ "$kind" = g ]; then
    is_group "$name" || { echo "screens: $name is no TS scenario (group): --art, --landscape and --size are for those" > "$RESULTS/$k.out"; echo 1 > "$RESULTS/$k.code"; return; }
    args+=("--out=$OUT_DIR" "${FLAGS[@]}")
  else
    args+=("--out=$OUT_DIR/$name.png")
    case "$name" in *-landscape) args+=(--landscape) ;; esac
    case "$name" in edition-*) args+=(--edition=greenzone) ;; esac
  fi
  xdg=$(mktemp -d)
  XDG_DATA_HOME="$xdg" bash scripts/godot/shot.sh "${args[@]}" > "$RESULTS/$k.out" 2>&1
  code=$?
  rm -rf "$xdg"
  echo "$code" > "$RESULTS/$k.code"
}
# TS scenarios that write a file another one writes too run after every other run, in the TS's order, so the file
# holds what the TS's sequential run leaves there: `controls` after `progress` (both shoot p-options).
LAST=(g:controls)
is_last() { local g; for g in "${LAST[@]}"; do [ "$g" = "$1" ] && return 0; done; return 1; }
running=0
for k in "${!ITEMS[@]}"; do
  is_last "${ITEMS[$k]}" && continue
  one "$k" "${ITEMS[$k]}" &
  running=$((running + 1))
  if [ "$running" -ge "$JOBS" ]; then wait -n; running=$((running - 1)); fi
done
wait
for k in "${!ITEMS[@]}"; do
  is_last "${ITEMS[$k]}" && one "$k" "${ITEMS[$k]}"
done
FIRST=0
FAILED=()
for k in "${!ITEMS[@]}"; do
  cat "$RESULTS/$k.out"
  code=$(cat "$RESULTS/$k.code" 2>/dev/null || echo 2)
  if [ "$code" != 0 ]; then
    FAILED+=("${ITEMS[$k]#*:}")
    [ "$FIRST" != 0 ] || FIRST=$code
  fi
done
rm -rf "$RESULTS"
if [ ${#FAILED[@]} -gt 0 ]; then
  echo "screens: ${#FAILED[@]} of ${#ITEMS[@]} failed: ${FAILED[*]}"
  exit "$FIRST"
fi
echo "screens: ${#ITEMS[@]} runs, their shots in docs/screens-godot/"
