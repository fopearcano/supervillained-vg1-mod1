#!/bin/bash
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p09
L=SV-Bowl/Run/p09
exec 9>build/godot.lock; flock 9
npm run record-chapters -- --only=7.4,7.5,7.6 --literals=ch7 > $L/record-chapters-3.log 2>&1; echo "record-chapters exit $?" >> $L/queue3.out
timeout 1800 npm test -- test_courtyard > $L/tc-4.log 2>&1; echo "test_courtyard exit $?" >> $L/queue3.out
timeout 1800 npm test -- test_ch7_hooks > $L/hooks-4.log 2>&1; echo "test_ch7_hooks exit $?" >> $L/queue3.out
timeout 1800 npm test -- test_chapter_scripts > $L/scripts-4.log 2>&1; echo "test_chapter_scripts exit $?" >> $L/queue3.out
timeout 2400 npm run lock -- record playtest > $L/lock-record-playtest-2.log 2>&1; echo "lock record playtest exit $?" >> $L/queue3.out
timeout 2400 npm run lock -- check pixels > $L/lock-check-pixels-2.log 2>&1; echo "lock check pixels exit $?" >> $L/queue3.out
SV_SPLIT=1 timeout 1500 npm test -- test_courtyard 2>&1 | grep -E "^SPLIT|^WALKS|tests,|FAIL|rror" > $L/split-after2-fresh.log
touch $L/queue3.done
