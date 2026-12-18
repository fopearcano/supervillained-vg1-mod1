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
# so. --jobs=N runs N at once (default 3; each run has its own XDG_DATA_HOME, so their user:// storages never meet;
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
if [ ${#NAMES[@]} = 0 ]; then
  if [ ${#FLAGS[@]} = 0 ]; then NAMES=("${SCENARIOS[@]}" "${TS_GROUPS[@]}"); else NAMES=("${TS_GROUPS[@]}"); fi
fi
OUT_DIR="$PWD/docs/screens-godot"
mkdir -p "$OUT_DIR"
RESULTS=$(mktemp -d)
# One run: its own XDG_DATA_HOME, its output kept and printed whole when it ends, its exit code in RESULTS.
one() {  # <index> <name>
  local k="$1" name="$2" xdg code
  local args=("--scenario=$name")
  if is_group "$name"; then
    args+=("--out=$OUT_DIR" "${FLAGS[@]}")
  else
    [ ${#FLAGS[@]} = 0 ] || { echo "screens: $name is a scenario of the runner: --art, --landscape and --size are for the TS scenarios (groups)" > "$RESULTS/$k.out"; echo 1 > "$RESULTS/$k.code"; return; }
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
running=0
for k in "${!NAMES[@]}"; do
  one "$k" "${NAMES[$k]}" &
  running=$((running + 1))
  if [ "$running" -ge "$JOBS" ]; then wait -n; running=$((running - 1)); fi
done
wait
FIRST=0
FAILED=()
for k in "${!NAMES[@]}"; do
  cat "$RESULTS/$k.out"
  code=$(cat "$RESULTS/$k.code" 2>/dev/null || echo 2)
  if [ "$code" != 0 ]; then
    FAILED+=("${NAMES[$k]}")
    [ "$FIRST" != 0 ] || FIRST=$code
  fi
done
rm -rf "$RESULTS"
if [ ${#FAILED[@]} -gt 0 ]; then
  echo "screens: ${#FAILED[@]} of ${#NAMES[@]} failed: ${FAILED[*]}"
  exit "$FIRST"
fi
echo "screens: ${#NAMES[@]} runs, their shots in docs/screens-godot/"
