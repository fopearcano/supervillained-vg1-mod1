#!/bin/bash
# One plausible mutation at a time (ch8.gd), test_homecoming run (SV_TEST: the test that must catch it), file restored; in the
# snapshot worktree build/wt (the committed base + the batch's files: sync-wt.sh). Each mutation's text must occur ONCE in the file.
# Usage: mutate.sh <group> (a, b, c). Copied from p11's.
R=/home/user/supervillained-vg1-mod1
W=$R/build/wt
cd $W
export XDG_DATA_HOME=$R/build/xdg-p12wt
mkdir -p $XDG_DATA_HOME
F=godot/src/content/campaign/chapters/ch8.gd
LOG=$R/SV-Bowl/Run/p12
G=$LOG/ch8.good
cp $R/godot/src/content/campaign/chapters/ch8.gd $G
run() {
  name="$1"; file="$2"; filt="$3"; shift 3
  cp $G $F
  python3 - "$file" "$@" <<'PY'
import sys
p=sys.argv[1]
t=open(p).read()
old,new=sys.argv[2],sys.argv[3]
n=t.count(old)
assert n==1, 'mutation text found %d times' % n
open(p,'w').write(t.replace(old,new,1))
PY
  if [ $? -ne 0 ]; then echo "$name: MUTATION TEXT NOT FOUND ONCE" >> $LOG/mutate.log; return; fi
  SV_TEST="$filt" timeout 1800 npm test -- test_homecoming > $LOG/mut-$name.log 2>&1
  echo "$name: $(grep -c '^FAIL' $LOG/mut-$name.log) failing test(s): $(grep '^FAIL' $LOG/mut-$name.log | sed 's/FAIL test_homecoming.gd:://' | cut -c1-60 | tr '\n' ' ')" >> $LOG/mutate.log
  cp $G $F
}
case "$1" in
a)
run longdemand $F the_demand_and_the_paw 'ctx.say("YOU KNOW THE TOLL.", Ch8.LAWN_STAND, Ch8.GANG)' 'ctx.say("SIGNOR VILLANO. THE PAW. YOU KNOW THE TOLL.", Ch8.LAWN_STAND, Ch8.GANG)'
run nopaw $F the_demand_and_the_paw '					bag.play_action("eat", 1.4)
' ''
run oldmodal $F the_demand_and_the_paw '		S.call_fn(func(ctx: StoryScene) -> void: beside.call(ctx, false)),' '		S.say("voice", "THROUGH THE OPEN DOOR, THE BOWL. EXACTLY WHERE WATSON LEFT IT."),
		S.call_fn(func(ctx: StoryScene) -> void: beside.call(ctx, false)),'
run barkwins $F no_bark_and_no_press 'and not flinch and JsMath.hypot(bag.gx - p.gx, bag.gy - p.gy) <= Ch8.YIELD_NEAR:' 'and JsMath.hypot(bag.gx - p.gx, bag.gy - p.gy) <= Ch8.YIELD_NEAR:'
run nowait $F the_friends_wait 'beside.call(ctx, true)' 'beside.call(ctx, false)'
run noclear $F the_pug_clears_the_path '					w.data["yieldT"] = w.time
' '					w.data["yieldT"] = w.time
					w.complete = true
'
run noman $F the_pug_clears_the_path '					ctx.say_over(watson, "MAN. HE STEPPED ASIDE.", Ch8.GANG)
' ''
run drinkfar $F drink_far_and_near 'if bowl == null or Helpers.dist_to(ctx, SvProjection.Vec2.new(bowl.gx, bowl.gy)) > 1.6:' 'if bowl == null or Helpers.dist_to(ctx, SvProjection.Vec2.new(bowl.gx, bowl.gy)) > 2.6:'
run twicepay $F drink_far_and_near '		S.fx({"supervillained": 25.0, "value": "Resistance", "flags": {"lawnHeld": true}}),' '		S.fx({"supervillained": 25.0, "value": "Resistance", "flags": {"lawnHeld": true}}),
		S.fx({"supervillained": 25.0, "value": "Resistance", "flags": {"lawnHeld": true}}),'
run notitle $F drink_far_and_near '		S.card("SUPER\nVILLAINED", "", {"above": "YOU HAVE BEEN", "color": C.hotPink, "seconds": 3.4, "dim": 0.85, "flash": true}),
' ''
;;
b)
run nobowl $F the_bowl_is_on_the_reloaded 'return Helpers.place_object(ctx, "bowl", Ch8.LAWN_RIM)' 'return null'
run twobowls $F the_bowl_is_on_the_reloaded '			return e
	return Helpers.place_object' '			pass
	return Helpers.place_object'
run nosip $F the_next_dog_drinks '			dog.play_action("eat", Ch8.SIP)
' ''
run crowddog $F the_next_dog_drinks 'ctx.add_actor("dog", "sbrimbrulon", Ch8.DOG_FROM' 'ctx.add_actor("dog", "crowdC", Ch8.DOG_FROM'
run noframe $F the_next_dog_drinks '			ctx.world.camera_target = view
' ''
run caption $F the_next_dog_drinks '		S.wait(Ch8.SIP_HOLD),' '		S.wait(Ch8.SIP_HOLD),
		S.say("voice", "ANOTHER DOG DRINKS. SANTINA WAITS."),'
run nosipwait $F the_next_dog_drinks '		S.move("dog", Ch8.SIP_AT, Ch8.DOG_SPEED),
' ''
run noforks $F the_long_way_round '"at": Ch8.LONG_WAY_FORKS, "count": 22}' '"count": 34}'
run forage84 $F the_long_way_round '			"walk": {"forage": false},' '			"walk": {},'
run nogomona $F the_gate_the_push '			S.call_fn(func(ctx: StoryScene) -> void: ctx.say_over(ctx.actor("gomona"), "UGH. THE BARKER.", Ch8.BULLY)),
' ''
run ranoffalways $F the_gate_the_push '.get("santinaBall") == "ranOff"' '.get("santinaBall") != "kept"'
run pushanywhere $F the_gate_the_push 'if ball == null or Helpers.dist_to(ctx, SvProjection.Vec2.new(ball.gx, ball.gy)) > 1.4:' 'if ball == null:'
;;
c)
run saidnothing $F credits_the_right_voice '"...THAT WAS NIKETAS. HIS DOORWAY. HIS WORDS."' '"...THAT WAS NIKETAS. IT WAS HIS DOORWAY. I SAID NOTHING."'
run lampold $F credits_the_right_voice '"I KEPT THE LAMP. IT IS NOT HERE. IT WAS NEVER MINE."' '"I KEPT THE LAMP. IT WAS NEVER MINE."'
run bothquotes $F credits_the_right_voice 'return (s["flags"] as Dictionary).get("oath") == "enforced",' 'return (s["flags"] as Dictionary).get("oath") != "silent",'
run noflash81 $F one_loss_card '		S.sound("glitch"),
		S.flash(),
		S.walk({' '		S.sound("glitch"),
		S.walk({'
run oldpaws $F one_loss_card '"HE CAN ONLY KEEP WHAT HE CAN TELL."' '"THE SCRAPS RUN OUT LIKE WATER. NOTHING CAN BE CARRIED OUT OF A DREAM. ONLY WHAT HE CAN TELL."'
;;
esac
