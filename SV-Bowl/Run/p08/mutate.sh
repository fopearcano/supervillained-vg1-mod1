#!/bin/bash
# One plausible mutation at a time on ch7.gd, test_pierre run (SV_FAST=1 where it matters), file restored; in a snapshot worktree
# (build/wt) of the committed tree + the batch's files (sync-wt.sh). Usage: mutate.sh <group>  (a, b, c)
R=/home/user/supervillained-vg1-mod1
W=$R/build/wt
cd $W
export XDG_DATA_HOME=$R/build/xdg-p08wt
F=godot/src/content/campaign/chapters/ch7.gd
LOG=$R/SV-Bowl/Run/p08
G=$LOG/ch7.good
cp $R/godot/src/content/campaign/chapters/ch7.gd $G
run() {
  name="$1"; shift
  cp $G $F
  python3 - "$@" <<'PY'
import sys
p='godot/src/content/campaign/chapters/ch7.gd'
t=open(p).read()
old,new=sys.argv[1],sys.argv[2]
assert t.count(old)>=1, 'mutation text not found'
open(p,'w').write(t.replace(old,new,1))
PY
  if [ $? -ne 0 ]; then echo "$name: MUTATION TEXT NOT FOUND" >> $LOG/mutate.log; return; fi
  timeout 1500 npm test -- test_pierre > $LOG/mut-$name.log 2>&1
  echo "$name: $(grep -c '^FAIL' $LOG/mut-$name.log) failing test(s): $(grep '^FAIL' $LOG/mut-$name.log | sed 's/FAIL test_pierre.gd:://' | cut -c1-70 | tr '\n' ' ')" >> $LOG/mutate.log
  cp $G $F
}
case "$1" in
a)
run nohold71 'S.walk(Ch4.hold_last_card({
			"objective": "LOOK AT WALLS, ROOFS AND DOMES.",' 'S.walk(({
			"objective": "LOOK AT WALLS, ROOFS AND DOMES.",'
run noarcs71 '"treatArcs": Ch7.LOOK_ARCS,' ''
run roofarc71 '[26.5, 61.0], [26.5, 58.6],' '[36.5, 61.0], [26.5, 58.6],'
run oldcard71 'S.card("NIKETAS CHONIATES", "THE CITY'"'"'S HISTORIAN"' 'S.card("NIKETAS CHONIATES", "A HISTORIAN"'
run shield72 '"objective": "HOLD BY THE BANNER. SHIELD UP.",' '"objective": "HOLD BY THE BANNER.",'
run survive72 '"survive": 18,' '"survive": 10,'
;;
b)
run noskip72 'if a == null:
					a = ctx.add_actor("v%d" % n, "varangian", marks[n], {"kind": "idle", "face": "S"})' 'if a == null:
					continue'
run nocarry72 '		S.carry("WORD FOR THE CAMP"),
' ''
run nowest72 '[3.5, 12.6], [3.5, 15.4], [3.5, 18.4], [3.5, 21.4], [4.2, 23.8],' ''
run noorder72 'S.call_fn(func(ctx: StoryScene) -> void: ctx.notice("TELL THE LAND CAMP. WATCH THE GATE.", C.yellow)),' 'S.call_fn(func(_ctx: StoryScene) -> void: pass),'
run yield0 'const YIELD_AT: float = 1.0' 'const YIELD_AT: float = 0.0'
run yieldlate 'const YIELD_AT: float = 1.0' 'const YIELD_AT: float = 2.4'
;;
c)
run nohold73 'const YIELD_HOLD: float = 1.0' 'const YIELD_HOLD: float = 0.0'
run noflanders 'ctx.say("FLANDERS FIRST!", SvProjection.Vec2.new(fv.gx, fv.gy), "#e8c040")' 'pass'
run reward73 '"supervillained": 15.0, "value": "Physical courage"' '"supervillained": 10.0, "value": "Physical courage"'
run oldpot '"objective": "LOOK AT THE POT OR RIDE TO THE CANAL.",' '"objective": "LOOK AT THE COOK'"'"'S POT, OR RIDE ON TO THE CANAL",'
run noyielded 'if sc["yielded"]:
			return
		sc["yielded"] = true' 'sc["yielded"] = true'
;;
esac
echo finished-$1 >> $LOG/mutate.log
