#!/usr/bin/env bash
cd /home/user/supervillained-vg1-mod1 || exit 1
export XDG_DATA_HOME=$PWD/build/xdg-p01
L=SV-Bowl/Run/logs; R=SV-Bowl/Run/pilot/results.tsv; : > $R
run() { local n=$1; shift; local t0=$(date +%s); echo "### $n: $*" > $L/$n.log; flock build/godot.lock "$@" >> $L/$n.log 2>&1; printf '%s\t%s\t%s\t%s\n' "$n" "$?" "$(( $(date +%s)-t0 ))" "$*" >> $R; }
run 01-verify-final        npm run verify
run 01-lock-check-final    npm run lock -- check
run 01-record-chapters-check npm run record-chapters -- --only=1.3 --literals=ch1 --check
echo done > SV-Bowl/Run/pilot/DONE
