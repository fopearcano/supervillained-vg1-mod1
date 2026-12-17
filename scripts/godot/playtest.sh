#!/usr/bin/env bash
# npm run godot:playtest -- [--skill=0.7] [--ending=knight|alpha] [--choice=first|last|random] [--difficulty=...]
#   [--seed=N|off] [--from=1.1] [--to=X.Y] [--max=420] [--action-min=150] [--out=<report.md>] [--save=<save.json>]
# The Godot playtest (godot/src/automation/playtest.gd, phase 09): the story's autopilot plays the campaign headless,
# stepped as fast as the CPU goes, and writes the report in the TS's format (scripts/playtest.mjs). The flags are the
# TS script's, written `--flag=value` (a flag given as `--flag value`, the TS's form, is taken too); `--out` and
# `--save` are relative to the repository root. Exit 0, or 1 (a sub-level not finished, a page error, no ending without
# --to; scripts/playtest.mjs's rule), 2 (the runner gave no result), 124 (the timeout). Run npm run godot:prepare first
# on a fresh clone. Compare a report with the baselines: npm run godot:compare-playtest -- <report> <baseline>.
set -uo pipefail
cd "$(dirname "$0")/../.."
ROOT=$(pwd)
PASS=()
args=("$@")
k=0
while [ $k -lt ${#args[@]} ]; do
  a="${args[$k]}"
  case "$a" in
    --*=*) flag="${a%%=*}"; value="${a#*=}" ;;
    --*)
      flag="$a"; value=""
      next="${args[$((k + 1))]:-}"
      if [ -n "$next" ] && [[ "$next" != --* ]]; then value="$next"; k=$((k + 1)); else value="true"; fi ;;
    *) echo "playtest: unexpected argument '$a'"; exit 1 ;;
  esac
  case "$flag" in
    --out|--save) [[ "$value" = /* ]] || value="$ROOT/$value"; mkdir -p "$(dirname "$value")" ;;
  esac
  PASS+=("$flag=$value")
  k=$((k + 1))
done
# 25 minutes of wall clock is the TS's own limit (playtest.gd gives up then); the timeout is past it.
timeout 1800 godot --headless --path godot --fixed-fps 60 --audio-driver Dummy -- --runner=playtest "${PASS[@]}"
