#!/bin/bash
# One plausible mutation at a time on ch6.gd, test_winter run (SV_FAST=1), file restored; in a snapshot worktree (build/wt) of the committed tree + the batch's files.
R=/home/user/supervillained-vg1-mod1
W=$R/build/wt2
cd $W
export XDG_DATA_HOME=$R/build/xdg-p07wt2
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

run sharecost '"cost": Config.STORY.COST.SHARE,' '"cost": 4.0,'
run nocard62 '				w.data["cardQueued"] = true
				if sc["next"]' '				if sc["next"]'
run noisaac 'AND HIS FATHER ISAAC GETS HIS THRONE BACK.' 'AND HIS FATHER GETS HIS THRONE BACK.'
run noalexios 'I AM ALEXIOS, SON OF ISAAC. PUT MY FATHER' 'I AM THE PRINCE. PUT MY FATHER'
run cookfar 'const COOK_AT: Array = [27.2, 30.4]' 'const COOK_AT: Array = [4.5, 10.5]'
run noclear 'const TENT_CLEAR_RADIUS: float = 3.2' 'const TENT_CLEAR_RADIUS: float = 0.0'
echo finished-b >> $LOG/mutate.log
