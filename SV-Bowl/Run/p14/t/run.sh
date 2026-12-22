#!/usr/bin/env bash
# run.sh <tree> <stem>... : test files in parallel, one profile each; logs beside this file
R=/home/user/supervillained-vg1-mod1; T=$1; shift
for t in "$@"; do ( cd $R/$T; XDG_DATA_HOME=$R/build/xdg-t-$t timeout 900 godot --headless --path godot -s res://tests/run_tests.gd -- $t > $R/SV-Bowl/Run/p14/t/$t.log 2>&1; echo "$t exit $? $(tail -3 $R/SV-Bowl/Run/p14/t/$t.log | grep -E 'tests,')" >> $R/SV-Bowl/Run/p14/t/done.log ) & done; wait
