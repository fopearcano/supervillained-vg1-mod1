#!/bin/bash
# One plausible mutation at a time on ch5.gd, test_zara run, file restored; inside one hold of the lock.
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p06
F=godot/src/content/campaign/chapters/ch5.gd
G=SV-Bowl/Run/p06/ch5.good
run() {
  name="$1"; shift
  cp $G $F
  python3 - "$@" <<'PY'
import sys
p='godot/src/content/campaign/chapters/ch5.gd'
t=open(p).read()
old,new=sys.argv[1],sys.argv[2]
assert old in t, 'mutation text not found'
open(p,'w').write(t.replace(old,new,1))
PY
  timeout 1500 npm test -- test_zara > SV-Bowl/Run/p06/mut-$name.log 2>&1
  echo "$name: $(grep -c '^FAIL' SV-Bowl/Run/p06/mut-$name.log) failing test(s): $(grep '^FAIL' SV-Bowl/Run/p06/mut-$name.log | sed 's/FAIL test_zara.gd:://' | tr '\n' ' ')" >> SV-Bowl/Run/p06/mutate.log
  cp $G $F
}
: > SV-Bowl/Run/p06/mutate.log
exec 9>build/godot.lock; flock 9
run teleport '		S.move_async("marshal", "7", 2.2),
' ''
run claimcut 'S.walk(Ch4.hold_last_card({
			"objective": "HEAR THE ABBOT, MARSHAL AND VENETIAN.",' 'S.walk(({
			"objective": "HEAR THE ABBOT, MARSHAL AND VENETIAN.",'
run oneyard 'const YARD_BOLTS: Array = [[19.5, 17.5], [27.5, 19.5]]' 'const YARD_BOLTS: Array = [[19.5, 17.5], [15.5, 30.5]]'
run notoll '{"who": "bagnaskiz", "at": SvProjection.Vec2.new(23.5, 18.5), "toll": true},' '{"who": "bagnaskiz", "at": SvProjection.Vec2.new(23.5, 18.5)},'
run nosword '				"swordCost": {"grace": -1.0},
				"swordCostText": "A SWORD ON A CHRISTIAN, AT ZARA: THE FORBIDDEN THING",
				"knockedText": "UP AGAIN. BARK THEM BACK OR RAISE THE SHIELD AND PUSH THROUGH.",' '				"knockedText": "UP AGAIN. BARK THEM BACK OR RAISE THE SHIELD AND PUSH THROUGH.",'
run honesttext '"honest": "THE BARONS WINCED AT EVERY WORD.",' '"honest": "THE BARONS NODDED. NOBODY DID ANYTHING.",'
run stubback 'const STUB_AT: Array = [5.2, 11.8]' 'const STUB_AT: Array = [10.4, 7.2]'
run nocarry '		S.carry("THE LAST ROLLED SAIL"),
		S.call_fn(func(ctx: StoryScene) -> void:
			var m: Actor = ctx.actor("sailmaker")' '		S.call_fn(func(ctx: StoryScene) -> void:
			var m: Actor = ctx.actor("sailmaker")'
run farchalk 'if Helpers.dist_to(ctx, ctx.marker("1")) > 1.5:' 'if Helpers.dist_to(ctx, ctx.marker("1")) > 9.0:'
run heap '[27.5, 11.0], [33.5, 10.5], [39.5, 11.0], [43.5, 11.5], [43.5, 16.0], [44.0, 21.0]]' '[27.5, 11.0], [28.5, 11.0], [29.5, 11.0], [43.5, 11.5], [43.5, 16.0], [44.0, 21.0]]'
run dissentcost '"cost": Config.STORY.COST.SPEAK_UP,' '"cost": 5.0,'
echo finished >> SV-Bowl/Run/p06/mutate.log
