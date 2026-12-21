#!/bin/bash
# The locks: record the playtests and saves, then list the captures that differ (pixels are NOT recorded).
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p09
L=SV-Bowl/Run/p09
exec 9>build/godot.lock; flock 9
timeout 2400 npm run lock -- record playtest > $L/lock-record-playtest.log 2>&1; echo "lock record playtest exit $?" >> $L/queue2.out
timeout 2400 npm run lock -- check pixels > $L/lock-check-pixels.log 2>&1; echo "lock check pixels exit $?" >> $L/queue2.out
touch $L/queue2.done
