#!/bin/bash
# One plausible mutation at a time on ch6.gd, test_winter run (SV_FAST=1), file restored; in a snapshot worktree (build/wt) of the committed tree + the batch's files.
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
: > $LOG/mutate.log
run noyard 'const YARD_LOAVES: Array = [[14.5, 14.5], [9.5, 17.5]]' 'const YARD_LOAVES: Array = [[40.5, 40.5], [41.5, 40.5]]'
run nocarry '		S.carry("HALF A LOAF"),
' ''
run nohold 'S.walk(Ch4.hold_last_card({
			"objective": "TAKE RATIONS ROUND THE TENTS.",' 'S.walk(({
			"objective": "TAKE RATIONS ROUND THE TENTS.",'
run nosettle 'const SETTLE: float = 1.2' 'const SETTLE: float = 0.0'
run lateJack 'const JACK_CALL_AT: float = 0.4' 'const JACK_CALL_AT: float = 90.0'
run diceflag '"effects": {"standing": 4.0, "flags": {"comradeship": false}},' '"effects": {"standing": 4.0, "flags": {"comradeship": true}},'
run sharecost '"cost": Config.STORY.COST.SHARE,' '"cost": 4.0,'
run nocard62 '				w.data["cardQueued"] = true
				if sc["next"]' '				if sc["next"]'
run noisaac 'AND HIS FATHER ISAAC GETS HIS THRONE BACK.' 'AND HIS FATHER GETS HIS THRONE BACK.'
run noalexios 'I AM ALEXIOS. PUT MY FATHER' 'I AM THE PRINCE. PUT MY FATHER'
run cookfar 'const COOK_AT: Array = [27.2, 30.4]' 'const COOK_AT: Array = [4.5, 10.5]'
run noclear 'const TENT_CLEAR_RADIUS: float = 3.2' 'const TENT_CLEAR_RADIUS: float = 0.0'
echo finished >> $LOG/mutate.log
