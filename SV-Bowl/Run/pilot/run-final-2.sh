#!/usr/bin/env bash
cd /home/user/supervillained-vg1-mod1 || exit 1
export XDG_DATA_HOME=$PWD/build/xdg-p01
while [ ! -f SV-Bowl/Run/pilot/DONE ]; do sleep 10; done
L=SV-Bowl/Run/logs; R=SV-Bowl/Run/pilot/results.tsv
run() { local n=$1; shift; local t0=$(date +%s); echo "### $n: $*" > $L/$n.log; flock build/godot.lock "$@" >> $L/$n.log 2>&1; printf '%s\t%s\t%s\t%s\n' "$n" "$?" "$(( $(date +%s)-t0 ))" "$*" >> $R; }
run 02-smoke-menus npm run smoke -- menus
run 02-verify-final npm run verify
echo done > SV-Bowl/Run/pilot/DONE2
