#!/bin/bash
R=/home/user/supervillained-vg1-mod1
W=$R/build/wt
cd $W
export XDG_DATA_HOME=$R/build/xdg-p07wt
export SV_FAST=1
F=godot/src/content/campaign/chapters/ch6.gd
G=$R/SV-Bowl/Run/p07/ch6.good2
LOG=$R/SV-Bowl/Run/p07
run() {
  name="$1"; shift
  cp $G $F
  python3 - "$@" <<'PY'
import sys
p='godot/src/content/campaign/chapters/ch6.gd'
t=open(p).read()
old,new=sys.argv[1],sys.argv[2]
assert old in t, 'mutation text not found'
open(p,'w').write(t.replace(old,new,1))
PY
  if [ $? -ne 0 ]; then echo "$name: MUTATION TEXT NOT FOUND" >> $LOG/mutate.log; return; fi
  timeout 1500 npm test -- test_winter > $LOG/mut-$name.log 2>&1
  echo "$name: $(grep -c '^FAIL' $LOG/mut-$name.log) failing test(s): $(grep '^FAIL' $LOG/mut-$name.log | sed 's/FAIL test_winter.gd:://' | tr '\n' ' ')" >> $LOG/mutate.log
  cp $G $F
}
run clueback 'const FIRST_CLUE_AT: Array = [27.7, 31.2]' 'const FIRST_CLUE_AT: Array = [4.5, 10.5]'
run diceflag '"effects": {"standing": 4.0, "flags": {"comradeship": false}},' '"effects": {"standing": 4.0, "flags": {"comradeship": true}},'
echo finished-c >> $LOG/mutate.log
