#!/usr/bin/env bash
# npm run trace -- --story=3.2 [--skill= --ending= --choice= --difficulty= --seed= --max=] [--steps=N] [--against=<jsonl>]
# npm run trace -- --greenzone [--inputs=<json>] [--steps=N] [--against=<jsonl>]
# A run of the game written step by step (godot/src/automation/trace.gd, `--runner=trace`, headless, 60 steps a
# second): one JSON line per step (the step, the scene's and the running step's kinds, the random draws, the player's
# place, the clock; a story run adds the sub-level, the meters, the flags, the metrics and the outcomes; the Green Zone
# its debug state), into build/traces/<name>.jsonl, where <name> is "story-<X.Y>", "greenzone" or
# "greenzone-<the inputs file's stem>". --story=X.Y plays the sub-level under the autopilot as the playtest does, on
# into the sub-levels after it; --greenzone plays the Green Zone walk (scripts/godot/inputs/*.json: scripted inputs).
# --steps: by default the last event's step of --inputs plus 50, or 3600. --against=<jsonl>: the run then compared with
# a trace made earlier (at another commit: a refactor that must not change behaviour) by scripts/godot/trace_diff.mjs,
# discrete fields exactly and the "d:" ones within 1e-6: the first step and field that differ, or "no difference".
# During the port (until phase 18) this compared the TypeScript game's trace with the Godot game's, step by step.
# Exit 0 when the run is written (and agrees with --against), 1 when it differs or failed, 2 on bad arguments.
set -uo pipefail
cd "$(dirname "$0")/../.."
GREENZONE=0 STORY="" INPUTS="" STEPS="" AGAINST="" PASS=()
for arg in "$@"; do
  case "$arg" in
    --greenzone) GREENZONE=1 ;;
    --story=*) STORY="${arg#--story=}"; PASS+=("$arg") ;;
    --inputs=*) INPUTS="${arg#--inputs=}" ;;
    --steps=*) STEPS="${arg#--steps=}" ;;
    --against=*) AGAINST="${arg#--against=}" ;;
    --skill=*|--ending=*|--choice=*|--difficulty=*|--seed=*|--max=*) PASS+=("$arg") ;;
    *) echo "trace: unknown argument \"$arg\""; exit 2 ;;
  esac
done
if [ "$GREENZONE" = 1 ] && [ -n "$STORY" ]; then echo "trace: --greenzone or --story=X.Y, not both"; exit 2; fi
if [ "$GREENZONE" = 0 ] && [ -z "$STORY" ]; then echo "trace: give --greenzone or --story=X.Y"; exit 2; fi
if [ -n "$INPUTS" ] && [ ! -f "$INPUTS" ]; then echo "trace: no file $INPUTS"; exit 2; fi
if [ -n "$AGAINST" ] && [ ! -f "$AGAINST" ]; then echo "trace: no file $AGAINST"; exit 2; fi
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
OUT="$PWD/build/traces/$NAME.jsonl"
GD_INPUTS=()
[ -n "$INPUTS" ] && GD_INPUTS+=("--inputs=$PWD/$INPUTS")
case "$INPUTS" in /*) GD_INPUTS=("--inputs=$INPUTS") ;; esac
if [ -n "$STORY" ]; then
  GD_RUN=(--runner=trace "${PASS[@]}" --auto=1)
else
  GD_RUN=(--runner=trace --greenzone --skip=game)
fi
LOG="$PWD/build/logs/trace-$NAME.log"
rm -f "$OUT"
timeout 1800 godot --headless --path godot --fixed-fps 60 --audio-driver Dummy -- "${GD_RUN[@]}" \
  "${GD_INPUTS[@]}" "--steps=$STEPS" "--out=$OUT" >"$LOG" 2>&1
CODE=$?
if [ "$CODE" != 0 ] || [ ! -f "$OUT" ]; then
  grep -E "error|ERROR|runner" "$LOG" | head -30
  echo "trace: the run failed (exit $CODE; log: $LOG)"
  exit 1
fi
grep -E "^runner " "$LOG" | tail -1
echo "trace: ${OUT#"$PWD"/} ($(grep -c . "$OUT") steps)"
if [ -n "$AGAINST" ]; then
  node scripts/godot/trace_diff.mjs "$AGAINST" "$OUT"
fi
