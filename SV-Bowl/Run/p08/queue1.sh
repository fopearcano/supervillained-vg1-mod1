#!/bin/bash
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p08
exec 9>build/godot.lock; flock 9
P=SV-Bowl/Run/p08
timeout 1700 npm run smoke -- 7.1 7.2 7.3 > $P/smoke-73.log 2>&1
timeout 1700 npm run smoke -- band > $P/smoke-band.log 2>&1
timeout 1700 npm run playtest -- --from 7.1 --to 7.3 --out $P/playtest-7x.md > $P/playtest-7x.log 2>&1
timeout 3000 npm test > $P/npm-test-1.log 2>&1
touch $P/queue1.done
