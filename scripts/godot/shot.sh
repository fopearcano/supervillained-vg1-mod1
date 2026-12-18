#!/usr/bin/env bash
# npm run godot:shot -- --scenario=<id> [--size=WxH] [--landscape] [--out=<path>]: one screenshot of the Godot port
# under Xvfb (docs/godot-port/SETUP.md, section 5: OpenGL 3, no audio, --fixed-fps 60), taken by the screens runner
# (godot/src/automation/screens.gd): the scenario's recipe steps the game and saves the logical view as a PNG.
#   --scenario=<id>  a scenario of ScreensRunner.SCENARIOS (options, controls, options-landscape, ...), or a TS
#                    scenario of ScreensRunner.TS_SCENARIOS (m1, story7, environments, exits: phase 15), whose shots go
#                    into the folder --out names, in the TS script's own subfolders
#   --size=WxH       the window (default 400x860, the TS's phone; 860x400 with --landscape)
#   --landscape      a phone held sideways (the window 860x400 unless --size says, the display counts as a touch screen)
#   --art=new|current  the art bank of the run (the TS's ?art= / SV_ART)
#   --out=<path>     the PNG (default build/shots/<id>.png; a relative path is taken from the repository root), or a
#                    folder (a path not ending in .png): every shot of the recipe saved there (a TS scenario's: in its
#                    subfolders)
#   --edition=greenzone  the Green Zone test edition (phase 06: main_green_zone.gd), as its presets' feature would
# The exit code is Godot's: 0 the shot was saved, 1 a check failed or an error was logged, 2 the runner gave no result,
# 3 no renderer (headless), 124 the timeout. On a failure the log's errors are printed (the log: build/logs/).
# Run npm run godot:prepare first on a fresh clone.
set -uo pipefail
cd "$(dirname "$0")/../.."
SCENARIO="" SIZE="" LANDSCAPE=0 OUT="" EDITION="" ART=""
for arg in "$@"; do
  case "$arg" in
    --scenario=*) SCENARIO="${arg#--scenario=}" ;;
    --size=*) SIZE="${arg#--size=}" ;;
    --landscape) LANDSCAPE=1 ;;
    --out=*) OUT="${arg#--out=}" ;;
    --edition=greenzone) EDITION="$arg" ;;
    --art=new|--art=current) ART="$arg" ;;
    *) echo "shot: unknown argument \"$arg\" (--scenario=<id> [--size=WxH] [--landscape] [--art=new|current] [--out=<path>] [--edition=greenzone])"; exit 1 ;;
  esac
done
[ -n "$SCENARIO" ] || { echo "shot: --scenario=<id> is missing"; exit 1; }
if [ -z "$SIZE" ]; then
  if [ "$LANDSCAPE" = 1 ]; then SIZE=860x400; else SIZE=400x860; fi
fi
[[ "$SIZE" =~ ^[1-9][0-9]*x[1-9][0-9]*$ ]] || { echo "shot: --size=$SIZE is not WxH"; exit 1; }
[ -n "$OUT" ] || OUT="build/shots/$SCENARIO.png"
case "$OUT" in /*) ;; *) OUT="$PWD/$OUT" ;; esac
FOLDER=0
[[ "$OUT" == *.png ]] || FOLDER=1
if [ "$FOLDER" = 1 ]; then mkdir -p "$OUT"; else mkdir -p "$(dirname "$OUT")"; fi
mkdir -p build/logs
# The log is named after the run (a TS scenario sideways or in another bank has a log of its own; a run into a folder,
# a TS scenario's, is not the one-shot scenario of the same name: couch, controls).
TAG="$SCENARIO"
[ "$FOLDER" = 1 ] && TAG="$TAG-group"
[ "$LANDSCAPE" = 1 ] && [[ "$SCENARIO" != *-landscape ]] && TAG="$TAG-landscape"
[ -n "$ART" ] && TAG="$TAG-${ART#--art=}"
[[ "$SIZE" != 400x860 && "$SIZE" != 860x400 ]] && TAG="$TAG-$SIZE"
LOG="$PWD/build/logs/shot-$TAG.log"
[ "$FOLDER" = 1 ] || rm -f "$OUT"
rm -f "$LOG"
EXTRA=()
[ "$LANDSCAPE" = 1 ] && EXTRA+=(--landscape)
[ -n "$EDITION" ] && EXTRA+=("$EDITION")
[ -n "$ART" ] && EXTRA+=("$ART")
# A TS scenario plays many pages: more time than one shot.
LIMIT=180
[ "$FOLDER" = 1 ] && LIMIT=900
timeout "$LIMIT" xvfb-run -a -s "-screen 0 1280x1024x24" godot --path godot --rendering-driver opengl3 \
  --audio-driver Dummy --fixed-fps 60 --resolution "$SIZE" --log-file "$LOG" \
  -- --runner=screens "--scenario=$SCENARIO" "--size=$SIZE" "${EXTRA[@]}" "--out=$OUT" >/dev/null 2>&1
CODE=$?
# The runner's own lines (its checks, the shot, the errors it counted, the result).
grep -E "^(  ok   |  FAIL |shot |runner |screens: |error logged: |\.\.\. and )" "$LOG" 2>/dev/null || true
if [ "$CODE" != 0 ]; then
  # The engine's and the scripts' errors as logged, with where they come from (a run cut short has no result line).
  grep -E -A3 "^(ERROR|SCRIPT ERROR|USER ERROR|USER SCRIPT ERROR)" "$LOG" 2>/dev/null | head -40 || true
  [ -f "$LOG" ] || echo "shot: Godot wrote no log (is it installed? npm run godot:setup)"
  echo "shot: $SCENARIO failed (exit $CODE; log: ${LOG#"$PWD"/})"
  exit "$CODE"
fi
[ "$FOLDER" = 1 ] || [ -s "$OUT" ] || { echo "shot: $SCENARIO exited 0 but wrote no ${OUT#"$PWD"/} (log: ${LOG#"$PWD"/})"; exit 1; }
echo "shot: $SCENARIO -> ${OUT#"$PWD"/}"
