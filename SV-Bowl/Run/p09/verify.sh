#!/bin/bash
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p09
exec 9>build/godot.lock; flock 9
timeout 6000 npm run verify > SV-Bowl/Run/p09/verify-final.log 2>&1; echo "verify exit $?" > SV-Bowl/Run/p09/verify.out
touch SV-Bowl/Run/p09/verify.done
