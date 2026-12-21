#!/usr/bin/env bash
# npm test [-- <filter>]: the unit tests, headless (godot/tests/run_tests.gd runs every test_*() of
# godot/tests/unit/**/test_*.gd whose file name contains the filter). Exit 0 when all pass, 1 otherwise.
# Run npm run prepare first on a fresh clone (the class_name globals come from the import). The timeout is 3600 s
# (SV_TEST_TIMEOUT overrides it): the whole suite took 4 min 43 s in phase 05 (its replays and traces), past the 300 s of phases 00 to 04,
# about 15 min on the cloud container by SV-Bowl prompt 03 (2,440 tests), past the 900 s it had, and a little over 30 min by SV-Bowl
# prompt 10 (2,560 tests: the scene tests play whole scenes), past the 1800 s it had (verify was killed at 2,546 tests, exit 124).
set -euo pipefail
cd "$(dirname "$0")/../.."
if [ $# -gt 0 ]; then
  exec timeout "${SV_TEST_TIMEOUT:-3600}" godot --headless --path godot -s res://tests/run_tests.gd -- "$@"
fi
exec timeout "${SV_TEST_TIMEOUT:-3600}" godot --headless --path godot -s res://tests/run_tests.gd
