#!/bin/bash
# Runs the named unit test files in turn under the isolated profile: p12/t-<name>-<tag>.log each.
cd "$(dirname "$0")/../../.."
export XDG_DATA_HOME=$PWD/build/xdg-p12
tag=$1; shift
for t in "$@"; do
  flock build/godot.lock npm test -- $t > SV-Bowl/Run/p12/t-$t-$tag.log 2>&1
  echo "$t: $(grep -E '^[0-9]+ tests' SV-Bowl/Run/p12/t-$t-$tag.log | tail -1)" >> SV-Bowl/Run/p12/tests-$tag.summary
done
echo DONE >> SV-Bowl/Run/p12/tests-$tag.summary
