#!/bin/bash
# The autopilot's split of 7.4-7.6: fresh and armed, for the tree as it is (arg: label).
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p09
L=$1
exec 9>build/godot.lock; flock 9
SV_SPLIT=1 timeout 1500 npm test -- test_courtyard 2>&1 | grep -E "^SPLIT|^WALKS|tests,|FAIL|rror" > SV-Bowl/Run/p09/split-$L-fresh.log
SV_SPLIT=1 SV_KNIGHT=1 timeout 1500 npm test -- test_courtyard 2>&1 | grep -E "^SPLIT|^WALKS|tests,|FAIL|rror" > SV-Bowl/Run/p09/split-$L-knight.log
touch SV-Bowl/Run/p09/split-$L.done
