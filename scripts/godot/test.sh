#!/usr/bin/env bash
# npm run godot:test [-- <filter>]: the unit tests, headless (godot/tests/run_tests.gd runs every test_*() of
# godot/tests/unit/**/test_*.gd whose file name contains the filter). Exit 0 when all pass, 1 otherwise.
# Run npm run godot:prepare first on a fresh clone (the class_name globals come from the import).
set -euo pipefail
cd "$(dirname "$0")/../.."
if [ $# -gt 0 ]; then
  exec timeout 300 godot --headless --path godot -s res://tests/run_tests.gd -- "$@"
fi
exec timeout 300 godot --headless --path godot -s res://tests/run_tests.gd
