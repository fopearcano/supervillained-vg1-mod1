#!/bin/bash
# One plausible mutation at a time (ch7.gd, or rules.gd for `ending`), test_lamp run (SV_TEST: the test that must catch it), file restored;
# in the snapshot worktree build/wt (the committed base + the batch's files: sync-wt.sh). Usage: mutate.sh <group> (a, b). Copied from p10's.
R=/home/user/supervillained-vg1-mod1
W=$R/build/wt
cd $W
export XDG_DATA_HOME=$R/build/xdg-p11wt
mkdir -p $XDG_DATA_HOME
F=godot/src/content/campaign/chapters/ch7.gd
LOG=$R/SV-Bowl/Run/p11
G=$LOG/ch7.good
cp $R/godot/src/content/campaign/chapters/ch7.gd $G
run() {
  name="$1"; file="$2"; filt="$3"; shift 3
  cp $G $F
  python3 - "$file" "$@" <<'PY'
import sys
p=sys.argv[1]
t=open(p).read()
old,new=sys.argv[2],sys.argv[3]
assert t.count(old)>=1, 'mutation text not found'
open(p,'w').write(t.replace(old,new,1))
PY
  if [ $? -ne 0 ]; then echo "$name: MUTATION TEXT NOT FOUND" >> $LOG/mutate.log; return; fi
  SV_TEST="$filt" timeout 1800 npm test -- test_lamp > $LOG/mut-$name.log 2>&1
  echo "$name: $(grep -c '^FAIL' $LOG/mut-$name.log) failing test(s): $(grep '^FAIL' $LOG/mut-$name.log | sed 's/FAIL test_lamp.gd:://' | cut -c1-60 | tr '\n' ' ')" >> $LOG/mutate.log
  cp $G $F
  git checkout -q godot/src/systems/campaign/rules.gd
}
case "$1" in
a)
run noholdlamp $F every_card_is_heard 'S.walk(Ch4.hold_last_card({
			"objective": "PICK UP THE LAMP.",' 'S.walk(({
			"objective": "PICK UP THE LAMP.",'
run noholdlook $F every_card_is_heard 'S.walk(Ch4.hold_last_card({
			"objective": "REVISIT THE PEDESTAL AND COLUMN.",' 'S.walk(({
			"objective": "REVISIT THE PEDESTAL AND COLUMN.",'
run nowoman $F the_woman_of_the_courtyard '			{"name": "woman", "who": "householdWoman", "at": Ch7.WOMAN_IN_COURTYARD, "behavior": {"kind": "idle", "face": "player"}},
' ''
run womanstays $F the_woman_of_the_courtyard 'ctx.actor("woman").set_behavior({"kind": "idle", "face": "NW"})' 'ctx.actor("woman").set_behavior({"kind": "idle", "face": "player"})'
# (nodoor's first text also matched 7.4's call, which came first: the run was void; redone with 7.9's own comment line as the anchor.)
run nodoor $F the_woman_of_the_courtyard '			# Her gate, drawn as 7.4, 7.5 and 7.8 drew it.
			ctx.ensure_exit_landmark(Ch7.COURTYARD_DOOR, ctx.marker(Ch7.DOORWAY))),' '			pass),'
run nogap $F the_taunt_comes_once 'k.t = JsMath.max(k.t, Ch7.TAUNT_GAP)' 'pass'
run taunteveryframe $F the_taunt_comes_once '		w.data["taunted"] = true
		ctx.say_over' '		ctx.say_over'
run tauntovertoll $F a_toll_that_starts_first 'if a.foe.routed or k.phase != "ready":' 'if a.foe.routed:'
run modaltaunt $F the_run_in_order '		S.card("SACKS FOR THE SHIPS",' '		S.say("emperor", "(FROM THE ASHES, UNDER A DIFFERENT CROWN) SIGNOR VILLANO. YOU KNOW THE TOLL. EVEN NOW."),
		S.card("SACKS FOR THE SHIPS",'
run noarcs $F the_treats_lie '	hooks["treatArcs"] = Ch7.ASH_ARCS' '	pass'
;;
b)
run losttoll $F four_or_five '"(FROM THE DECK OF A SHIP, WAVING) EVERYONE PAYS, SIGNOR VILLANO. SOME PAY ME."' '"SIGNOR VILLANO. YOU KNOW THE TOLL."'
run keptatfour $F four_or_five 'if race.kept:' 'if race.kept or race.declared >= 4.0:'
run lostalways $F four_or_five 'if lost != 0.0 and not is_nan(lost):' 'if not is_nan(lost):'
run oldhold $F eighty_nine '"SUPERVILLAINED %s. %s SHORT OF %s. STAND." % [' '"HE CANNOT WAKE UP YET. SUPERVILLAINED %s: %s SHORT OF %s. WHAT HE IS AFRAID OF COMES TO MEET HIM. STAND." % ['
run noflash $F eighty_nine '		S.flash(),
	]' '	]'
run pastel $F eighty_nine '		S.flash(),
	]' '		S.card("", "THE PASTEL CITY NEVER LOADS", {"color": "#b070ff", "seconds": 2, "dim": 0.95}),
		S.flash(),
	]'
run nopilelamp $F the_run_in_order 'Helpers.place_object(ctx, "lamp", SvProjection.Vec2.new(p.x + Ch7.DECLARED_LAMP.x, p.y + Ch7.DECLARED_LAMP.y))),' 'pass),'
run nocoins $F the_run_in_order 'S.fx({"coins": 2.0}),' 'S.fx({"coins": 0.0}),'
run nocolumn $F the_run_in_order '"effects": {"flags": {"columnAgain": true}}},' '"effects": {"flags": {"columnAgain": false}}},'
run lampending godot/src/systems/campaign/rules.gd the_lamp_never_selects 'return "knight" if oath is String and oath == "enforced" else "alpha"' 'return "knight" if (oath is String and oath == "enforced") or (state["flags"] as Dictionary).get("lamp") == "declared" else "alpha"'
;;
esac
