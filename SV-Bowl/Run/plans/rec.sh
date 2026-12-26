#!/bin/bash
# rec.sh <tree> <name> <runner args...>: the plans' runner (plan.gd) in build/wt-<tree>; output in build/plans/<tree>-<name>. Several can run at once (four on four cores).
# A tree: git worktree add --detach build/wt-new HEAD; copy godot/.godot in, link node_modules, copy plan.gd to its godot/src/automation/, add
# "plan": "res://src/automation/plan.gd" to RUNNERS in its runner.gd, npm run prepare there. A second tree on the commit the page was made from (wt-old) shows what the game changed.
R=/home/user/supervillained-vg1-mod1; T=$1; N=$1-$2; shift 2
export XDG_DATA_HOME=$R/build/xdg-$N; mkdir -p $XDG_DATA_HOME $R/build/plans/$N
timeout 1500 xvfb-run -a -s "-screen 0 1280x1024x24" godot --path $R/build/wt-$T/godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 860x400 -- --runner=plan --seed=1 --size=860x400 --landscape --out=$R/build/plans/$N "$@" > $R/build/plans/$N.log 2>&1
echo "$N exit $? ${SECONDS}s"
