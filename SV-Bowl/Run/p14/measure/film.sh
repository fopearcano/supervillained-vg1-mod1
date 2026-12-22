#!/bin/bash
# film.sh <tree> <outdir name> <size WxH> <runner args...>
R=/home/user/supervillained-vg1-mod1; T=$1; N=$2; S=$3; shift 3
export XDG_DATA_HOME=$R/build/xdg-film-$N; mkdir -p $XDG_DATA_HOME
L=""; [ ${S%x*} -gt ${S#*x} ] && L=--landscape
timeout 1500 xvfb-run -a -s "-screen 0 1280x1024x24" godot --path $R/build/$T/godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution $S -- --runner=film --seed=1 --size=$S $L --out=$R/SV-Bowl/Run/p14/film/$N "$@" > $R/SV-Bowl/Run/p14/film-$N.log 2>&1
echo "$N exit $?"
