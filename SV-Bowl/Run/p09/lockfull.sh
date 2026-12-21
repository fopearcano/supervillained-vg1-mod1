#!/bin/bash
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p09
exec 9>build/godot.lock; flock 9
timeout 3000 npm run lock -- check > SV-Bowl/Run/p09/lock-check-full.log 2>&1; echo "lock check exit $?" > SV-Bowl/Run/p09/lockfull.out
touch SV-Bowl/Run/p09/lockfull.done
