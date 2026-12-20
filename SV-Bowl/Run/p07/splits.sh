#!/bin/bash
# The autopilot's split of 6.1-6.3: fresh and armed, for the tree as it is (arg: label).
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p07
L=$1
exec 9>build/godot.lock; flock 9
SV_SPLIT=1 timeout 900 npm test -- test_winter_split 2>&1 | grep -E "^SPLIT|^WALKS|tests," > SV-Bowl/Run/p07/split-$L-fresh.log
SV_SPLIT=1 SV_KNIGHT=1 timeout 900 npm test -- test_winter_split 2>&1 | grep -E "^SPLIT|^WALKS|tests," > SV-Bowl/Run/p07/split-$L-knight.log
touch SV-Bowl/Run/p07/split-$L.done
