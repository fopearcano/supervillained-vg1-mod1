#!/bin/bash
# run.sh <name> <runner args...>: the plans' runner in build/wt-plan, its own profile; output in build/plans/<name>
R=/home/user/supervillained-vg1-mod1; N=$1; shift
export XDG_DATA_HOME=$R/build/xdg-plan-$N; mkdir -p $XDG_DATA_HOME $R/build/plans/$N
timeout 2400 xvfb-run -a -s "-screen 0 1280x1024x24" godot --path $R/build/wt-plan/godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 860x400 -- --runner=plan --seed=1 --size=860x400 --landscape --out=$R/build/plans/$N "$@" > $R/build/plans/$N.log 2>&1
echo "$N exit $?"
