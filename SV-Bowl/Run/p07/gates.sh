#!/bin/bash
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p07
tag=$1; shift
exec 9>build/godot.lock; flock 9
for t in "$@"; do
  timeout 1700 npm test -- $t > SV-Bowl/Run/p07/gate$tag-$t.log 2>&1
done
touch SV-Bowl/Run/p07/gates$tag.done
