#!/bin/bash
# One plausible mutation at a time on ch7.gd, test_courtyard run, file restored; in a snapshot worktree (build/wt) of the committed tree +
# the batch's files (sync-wt.sh). Usage: mutate.sh <group>  (a, b, c)
R=/home/user/supervillained-vg1-mod1
W=$R/build/wt
cd $W
export XDG_DATA_HOME=$R/build/xdg-p09wt
mkdir -p $XDG_DATA_HOME
F=godot/src/content/campaign/chapters/ch7.gd
LOG=$R/SV-Bowl/Run/p09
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
  timeout 1800 npm test -- test_courtyard > $LOG/mut-$name.log 2>&1
  echo "$name: $(grep -c '^FAIL' $LOG/mut-$name.log) failing test(s): $(grep '^FAIL' $LOG/mut-$name.log | sed 's/FAIL test_courtyard.gd:://' | cut -c1-70 | tr '\n' ' ')" >> $LOG/mutate.log
  cp $G $F
}
case "$1" in
a)
run nohold74 'S.walk(Ch4.hold_last_card({
			"objective": "EXPLORE THE CITY. LOOK AROUND.",' 'S.walk(({
			"objective": "EXPLORE THE CITY. LOOK AROUND.",'
run noarcs74 '"treatArcs": Ch7.CORNER_ARCS + Ch7.VISIT_ARCS,' ''
run farcorner '[50.5, 42.4], [47.0, 43.4], [46.5, 45.8]' '[50.5, 42.4], [47.0, 33.4], [46.5, 45.8]'
run watson0 'w.time < 0.8:' 'w.time < 0.0:'
run nomaylook 'S.say("niketas", "YOU MAY LOOK. YOUR PRINCE PROMISED THEM OUR MONEY. LOOK WHILE IT IS HERE."),' 'S.say("niketas", "YOUR PRINCE PROMISED THEM OUR MONEY. LOOK WHILE IT IS HERE."),'
run nowoman74 '{"name": "woman", "who": "householdWoman", "at": SvProjection.Vec2.new(41.1, 49.4), "face": "E"},' ''
;;
b)
run nodoor74 'S.call_fn(func(ctx: StoryScene) -> void: ctx.ensure_exit_landmark(Ch7.COURTYARD_DOOR, ctx.marker(Ch7.DOORWAY))),' 'S.call_fn(func(_ctx: StoryScene) -> void: pass),'
run nohold75 '		S.walk(Ch4.hold_last_card({
			"objective": "CARRY ALEXIOS IV'"'"'S FIRST PAYMENT OUT OF THE PALACE.",' '		S.walk(({
			"objective": "CARRY ALEXIOS IV'"'"'S FIRST PAYMENT OUT OF THE PALACE.",'
run noarcs75 '"treatArcs": Ch7.CORNER_ARCS,' ''
run mobdeaf 'const MOB_HEARS: float = 5.6' 'const MOB_HEARS: float = 1.0'
run mobinway 'SvProjection.Vec2.new(66.9, 46.4), SvProjection.Vec2.new(68.1, 47.4)' 'SvProjection.Vec2.new(66.9, 42.6), SvProjection.Vec2.new(68.1, 47.4)'
run nofog75 'ctx.fog = Config.STORY.SMOKE
			# Where the fire starts' 'ctx.fog = 0.0
			# Where the fire starts'
;;
c)
run noforage76a '"goal": {"reach": "4", "radius": 1},
			# A quiet walk: nothing in the throne room to turn aside for (no Treats).
			"forage": false,' '"goal": {"reach": "4", "radius": 1},'
run noforage76b '"goal": {"reach": "S", "radius": 1, "landmark": Ch7.PALACE_DOOR},
			"forage": false,' '"goal": {"reach": "S", "radius": 1, "landmark": Ch7.PALACE_DOOR},'
run oldprince 'S.say("prince", "..."),' 'S.say("prince", "(ALEXIOS IV) ..."),'
run usurperwho 'ctx.add_actor("usurper", "bagnaskizEmperor"' 'ctx.add_actor("usurper", "prince"'
run gatessmall 'S.card("THE GATES CLOSE", "", {' 'S.card("THE GATES CLOSE", "TO THE PILGRIMS", {'
run oldchallenge 'WE ARE NO LONGER YOUR FRIENDS."),' 'FROM NOW ON WE ARE NO LONGER YOUR FRIENDS. THAT IS OUR CHALLENGE."),'
;;
esac
echo finished-$1 >> $LOG/mutate.log
