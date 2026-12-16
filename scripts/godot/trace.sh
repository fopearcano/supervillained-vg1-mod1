#!/usr/bin/env bash
# npm run godot:trace -- --greenzone [--inputs=<json>] [--steps=N] [--skip-ts]   (docs/godot-port/README.md, section 6,
# tier 2; phases/05-green-zone-play.md, step E): the same run in both engines, step by step, then compared.
#   1. the TS side: node scripts/godot/ts_trace.mjs (the harness's Chromium, seed 1) -> build/traces/ts-<name>.jsonl
#   2. the Godot side: --runner=trace (godot/src/automation/trace.gd, headless) -> build/traces/godot-<name>.jsonl
#   3. node scripts/godot/trace_diff.mjs: the first step and field that differ (discrete fields exactly, "d:" ones
#      within 1e-6), or "no difference, N steps".
# <name> is "greenzone" or "greenzone-<the inputs file's stem>" ("greenzone-greenzone-ambush"), "story-<X.Y>" for a
# sub-level. --steps: by default the last event's step of --inputs plus 50 (an input file ends where its run should:
# scripts/godot/route_inputs.mjs), or 3600 with no inputs. --skip-ts: reuse the TS trace already in build/traces/
# (it must have as many steps). --story=X.Y (phase 07): both sides play the sub-level under the autopilot as the
# playtest does (the Godot side: --runner=trace --story=X.Y --auto=1 with the same --skill, --ending, --choice,
# --difficulty, --seed, --max; godot/src/automation/trace.gd), on into the next sub-levels of the ported chapters.
# Exit 0 when the traces agree, 1 when they differ or a side failed, 2 on bad arguments.
set -uo pipefail
cd "$(dirname "$0")/../.."
GREENZONE=0 STORY="" INPUTS="" STEPS="" SKIP_TS=0 PASS=()
for arg in "$@"; do
  case "$arg" in
    --greenzone) GREENZONE=1 ;;
    --story=*) STORY="${arg#--story=}"; PASS+=("$arg") ;;
    --inputs=*) INPUTS="${arg#--inputs=}" ;;
    --steps=*) STEPS="${arg#--steps=}" ;;
    --skip-ts) SKIP_TS=1 ;;
    --skill=*|--ending=*|--choice=*|--difficulty=*|--seed=*|--max=*) PASS+=("$arg") ;;
    *) echo "trace: unknown argument \"$arg\""; exit 2 ;;
  esac
done
if [ "$GREENZONE" = 1 ] && [ -n "$STORY" ]; then echo "trace: --greenzone or --story=X.Y, not both"; exit 2; fi
if [ "$GREENZONE" = 0 ] && [ -z "$STORY" ]; then echo "trace: give --greenzone or --story=X.Y"; exit 2; fi
if [ -n "$INPUTS" ] && [ ! -f "$INPUTS" ]; then echo "trace: no file $INPUTS"; exit 2; fi
if [ -z "$STEPS" ]; then
  if [ -n "$INPUTS" ]; then
    STEPS=$(node -e "const e = JSON.parse(require('fs').readFileSync(process.argv[1], 'utf8')); \
      process.stdout.write(String((e.length ? Math.max(...e.map((x) => x.step)) : 0) + 50))" "$INPUTS") || exit 2
  else
    STEPS=3600
  fi
fi
[[ "$STEPS" =~ ^[1-9][0-9]*$ ]] || { echo "trace: --steps=$STEPS is not a whole number above 0"; exit 2; }
if [ -n "$STORY" ]; then
  NAME="story-$STORY"
else
  NAME="greenzone"
  [ -n "$INPUTS" ] && NAME="greenzone-$(basename "$INPUTS" .json)"
fi
mkdir -p build/traces build/logs
TS="$PWD/build/traces/ts-$NAME.jsonl"
GD="$PWD/build/traces/godot-$NAME.jsonl"
INPUT_ARGS=()
[ -n "$INPUTS" ] && INPUT_ARGS+=("--inputs=$INPUTS")

if [ "$SKIP_TS" = 1 ] && [ -f "$TS" ] && [ "$(grep -c . "$TS")" = "$STEPS" ]; then
  echo "trace: the TS side reused ($TS, $STEPS steps)"
else
  [ "$SKIP_TS" = 1 ] && echo "trace: no TS trace of $STEPS steps to reuse: running it"
  if [ "$GREENZONE" = 1 ]; then
    node scripts/godot/ts_trace.mjs --greenzone "${INPUT_ARGS[@]}" "--steps=$STEPS" "--out=$TS" || { echo "trace: the TS side failed"; exit 1; }
  else
    node scripts/godot/ts_trace.mjs "${PASS[@]}" "${INPUT_ARGS[@]}" "--steps=$STEPS" "--out=$TS" || { echo "trace: the TS side failed"; exit 1; }
  fi
fi
GD_INPUTS=()
[ -n "$INPUTS" ] && GD_INPUTS+=("--inputs=$PWD/$INPUTS")
case "$INPUTS" in /*) GD_INPUTS=("--inputs=$INPUTS") ;; esac
LOG="$PWD/build/logs/trace-$NAME.log"
rm -f "$GD"
if [ -n "$STORY" ]; then
  GD_RUN=(--runner=trace "${PASS[@]}" --auto=1)
else
  GD_RUN=(--runner=trace --greenzone --skip=game)
fi
timeout 1800 godot --headless --path godot --fixed-fps 60 --audio-driver Dummy -- "${GD_RUN[@]}" \
  "${GD_INPUTS[@]}" "--steps=$STEPS" "--out=$GD" >"$LOG" 2>&1
CODE=$?
if [ "$CODE" != 0 ] || [ ! -f "$GD" ]; then
  grep -E "error|ERROR|runner" "$LOG" | head -30
  echo "trace: the Godot side failed (exit $CODE; log: $LOG)"
  exit 1
fi
grep -E "^runner " "$LOG" | tail -1
node scripts/godot/trace_diff.mjs "$TS" "$GD"
