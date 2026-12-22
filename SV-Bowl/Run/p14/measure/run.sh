#!/bin/bash
# run.sh <tree wt|wt-base> <name> <ending> <choice>: one whole campaign measured (own XDG dir).
R=/home/user/supervillained-vg1-mod1; M=$R/SV-Bowl/Run/p14/measure
export XDG_DATA_HOME=$R/build/xdg-m-$1-$2; mkdir -p $XDG_DATA_HOME
timeout 1500 godot --headless --path $R/build/$1/godot --fixed-fps 60 --audio-driver Dummy -- --runner=measure --seed=1 --ending=$3 --choice=$4 --out=$M/$1-$2.json > $M/$1-$2.log 2>&1
echo "$1 $2 exit $?" >> $M/done.log
