#!/usr/bin/env bash
# Third queue: the web exports that the isolated profile could not find (the export templates are linked into the profile read-only).
cd /home/user/supervillained-vg1-mod1 || exit 1
R=SV-Bowl/Run; B=$R/baseline; L=$R/logs
export XDG_DATA_HOME=$PWD/build/xdg-baseline
run() { local n=$1; shift; local t0=$(date +%s)
  echo "### $n: $*" > $L/$n.log
  flock build/godot.lock "$@" >> $L/$n.log 2>&1; local rc=$?
  printf '%s\t%s\t%s\t%s\n' "$n" "$rc" "$(( $(date +%s)-t0 ))" "$*" >> $B/results.tsv; }
run 14b-build-web        npm run build
run 21b-smoke-greenzone-web npm run smoke:greenzone
run 22b-websmoke-full    npm run websmoke -- --full
echo done > $B/DONE3
