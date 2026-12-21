#!/bin/bash
# usage: t.sh <tag> <filter>...  each filter's npm test into p13/t-<filter>-<tag>.log
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p13
tag=$1; shift
for f in "$@"; do
  flock build/godot.lock npm test -- $f > SV-Bowl/Run/p13/t-$f-$tag.log 2>&1
  echo "$f exit $? $(grep -E 'tests?,|passed|failures' SV-Bowl/Run/p13/t-$f-$tag.log | tail -1)"
done
