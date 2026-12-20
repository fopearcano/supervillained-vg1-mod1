#!/bin/bash
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p08
exec 9>build/godot.lock; flock 9
timeout 3000 npm run lock -- record playtest > SV-Bowl/Run/p08/lock-record-playtest.log 2>&1
touch SV-Bowl/Run/p08/lockrec.done
