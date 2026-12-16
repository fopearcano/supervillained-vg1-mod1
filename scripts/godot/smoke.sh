#!/usr/bin/env bash
# npm run godot:smoke -- [<group>...]: the smoke runner (godot/src/automation/smoke.gd), headless (no Xvfb: nothing is
# drawn, every check reads the game's state): each group named in its own run (`--runner=smoke --group=<g>`), or one
# run of every group without names. Later phases add groups and the story's sub-levels. Exit 0 when every run passed,
# else the first failure's exit code (1 a check failed or an error was logged, 2 the runner gave no result, 124 the
# timeout). Run npm run godot:prepare first on a fresh clone.
set -uo pipefail
cd "$(dirname "$0")/../.."
run() {  # [--group=<g>]
  timeout 600 godot --headless --path godot --fixed-fps 60 --audio-driver Dummy -- --runner=smoke "$@"
}
FIRST=0
if [ $# = 0 ]; then
  run
  FIRST=$?
else
  for group in "$@"; do
    run "--group=$group"
    CODE=$?
    [ "$CODE" = 0 ] || [ "$FIRST" != 0 ] || FIRST=$CODE
  done
fi
[ "$FIRST" = 0 ] || echo "smoke: failed (exit $FIRST)"
exit "$FIRST"
