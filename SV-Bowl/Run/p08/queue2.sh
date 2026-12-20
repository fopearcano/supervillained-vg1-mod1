#!/bin/bash
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p08
exec 9>build/godot.lock; flock 9
P=SV-Bowl/Run/p08
SV_CUES=1 timeout 900 npm test -- test_pierre 2>&1 | grep -E "^CUE|tests,|FAIL" > $P/cues-73.log
SV_SPLIT=1 timeout 1500 npm test -- test_pierre 2>&1 | grep -E "^SPLIT|^WALKS|tests,|FAIL|rror" > $P/split-after-fresh.log
SV_SPLIT=1 SV_KNIGHT=1 timeout 1500 npm test -- test_pierre 2>&1 | grep -E "^SPLIT|^WALKS|tests,|FAIL|rror" > $P/split-after-knight.log
touch $P/queue2.done
