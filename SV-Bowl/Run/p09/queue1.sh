#!/bin/bash
# smoke of 7.4-7.6 and the band group, the playtest of 7.4-7.6, then the lock: playtests/saves re-recorded, pixels listed.
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p09
L=SV-Bowl/Run/p09
exec 9>build/godot.lock; flock 9
timeout 1500 npm run smoke -- 7.4 7.5 7.6 > $L/smoke-74.log 2>&1; echo "smoke 7.4-7.6 exit $?" >> $L/queue1.out
timeout 1500 npm run smoke -- band > $L/smoke-band.log 2>&1; echo "smoke band exit $?" >> $L/queue1.out
timeout 1500 npm run playtest -- --from 7.4 --to 7.6 --out $L/playtest-7456.md > $L/playtest-7456.log 2>&1; echo "playtest 7.4-7.6 exit $?" >> $L/queue1.out
touch $L/queue1.done
