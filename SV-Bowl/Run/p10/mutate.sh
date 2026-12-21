#!/bin/bash
# One plausible mutation at a time (ch7.gd, or rules.gd for `ending`), test_oath run, file restored; in a snapshot worktree (build/wt) of the
# committed tree + the batch's files (sync-wt.sh). Usage: mutate.sh <group>  (a, b)
R=/home/user/supervillained-vg1-mod1
W=$R/build/wt
cd $W
export XDG_DATA_HOME=$R/build/xdg-p10wt
mkdir -p $XDG_DATA_HOME
F=godot/src/content/campaign/chapters/ch7.gd
LOG=$R/SV-Bowl/Run/p10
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
  SV_TEST="$filt" timeout 1800 npm test -- test_oath > $LOG/mut-$name.log 2>&1
  echo "$name: $(grep -c '^FAIL' $LOG/mut-$name.log) failing test(s): $(grep '^FAIL' $LOG/mut-$name.log | sed 's/FAIL test_oath.gd:://' | cut -c1-60 | tr '\n' ' ')" >> $LOG/mutate.log
  cp $G $F
  git checkout -q godot/src/systems/campaign/rules.gd
}
case "$1" in
a)
run oldoath $F 7_7_the_run_in_order 'BRING IN EVERYTHING YOU TAKE, AND DECLARE IT. NO HAND ON A WOMAN, A PRIEST OR A NUN. SWEAR ON THE SAINTS.' 'SWEAR IT ON THE SAINTS. EVERYTHING TAKEN IS BROUGHT IN AND DECLARED. NO HAND ON A WOMAN. NO HAND ON A PRIEST OR A NUN.'
run treatsvoice $F 7_7_the_two_guides '"objective": "FOLLOW HIS VOICE IN.", "forage": false, ' '"objective": "FOLLOW HIS VOICE IN.", '
run treatsrattle $F 7_7_the_two_guides '"objective": "FOLLOW THE RATTLE OF HIS MAIL.",
					"forage": false,' '"objective": "FOLLOW THE RATTLE OF HIS MAIL.",'
run treatsgate $F 7_7_the_two_guides '"objective": "LOOK AT ALEAUME'"'"'S SLEEVE OR GO TO THE GATE.",
			"forage": false,' '"objective": "LOOK AT ALEAUME'"'"'S SLEEVE OR GO TO THE GATE.",'
run goalshown $F 7_7_the_two_guides '"goal": {"reach": "2", "radius": 0.9, "hidden": true, "landmark"' '"goal": {"reach": "2", "radius": 0.9, "landmark"'
run guideflip $F 7_7_the_two_guides 'return (s["flags"] as Dictionary).get("comradeship") == true,' 'return (s["flags"] as Dictionary).get("comradeship") != true,'
run oldfriday $F 7_7_the_run_in_order 'HE HAS HEARD THAT BEFORE. SUNDAY: THE BISHOPS ABSOLVE THEM.' 'SUNDAY: THE BISHOPS ABSOLVE THEM.'
run nocloth $F 7_7_the_cloth 'ctx.notice("EVERYTHING BROUGHT IN: LIKE THE BOLT OF CLOTH AT ZARA", C.yellow)' 'pass'
run nofoot $F 7_7_the_foot '{"lost": {"sentiment": 6.0}}' '{"lost": {"sentiment": 0.0}}'
run oldrattle $F 7_7_the_two_guides 'S.say("voice", "ONLY THE RATTLE OF MAIL."),' 'S.say("confusione", "BROTHER! THIS WAY! I OWE YOU HALF A LOAF. FOLLOW MY VOICE."),'
;;
b)
run clock14 $F 7_8_the_timeout_boundary 'if not sc["called"] and w.time > 16:' 'if not sc["called"] and w.time > 14:'
run clockge $F 7_8_the_timeout_boundary 'if not sc["called"] and w.time > 16:' 'if not sc["called"] and w.time > 12:'
run noclear $F 7_8_the_street_is_bare 'Forage.clear_near(ctx, o["stand"], Ch7.OATH_BARE)),' 'pass),'
run lullforage $F 7_8_the_street_is_bare '"action": "CALL",
			"forage": false,' '"action": "CALL",'
run pilgrimknight $F 7_8_a_call_in_a_lull 'S.say("pilgrim", "HE IS RIGHT. WE SWORE. LET HER GO, JACK.")' 'S.say("knight", "HE IS RIGHT. WE SWORE. LET HER GO, JACK.")'
run saidnothing $F 7_8_noisy 'S.say("voice", "ZAMPANO HEARD EVERY WORD NIKETAS SAID.")' 'S.say("voice", "ZAMPANO SAID NOTHING. HE HEARD EVERY WORD.")'
run swapmemory $F 7_8_noisy '"remembered": "\"YOU SWORE AN OATH! LET HER GO!\" (NIKETAS, OVERHEARD)"' '"remembered": "NO HAND ON A WOMAN! YOU SWORE! (IN HIS OWN WORDS)"'
run weakcall $F 7_8_a_call_in_a_lull '"supervillained": 15.0, "grace": 5.0, "standing": -6.0' '"supervillained": 10.0, "grace": 5.0, "standing": -6.0'
run greekfamily $F 7_8_jack_is_in_our 'ctx.add_actor("family", "householdWoman"' 'ctx.add_actor("family", "greek"'
run nojackname $F 7_8_the_run_in_order 'JACK, ONE OF OUR KNIGHTS, DRAGS A GIRL FROM THE GROUP.' 'ONE OF THE KNIGHTS DRAGS A GIRL FROM THE GROUP.'
run costblocks $F 7_8_a_call_with_low 'if not CampaignRules.spend(ctx.state, "sentiment", Config.STORY.COST.OATH_BARK):
					ctx.notice("IT TAKES ALL HE HAS LEFT", C.orange)' 'if false:
					ctx.notice("IT TAKES ALL HE HAS LEFT", C.orange)'
run ending godot/src/systems/campaign/rules.gd the_ending_follows 'return "knight" if oath is String and oath == "enforced" else "alpha"' 'return "knight" if (oath is String and oath == "enforced") or float((state["belly"] as Dictionary).get("treats", 0)) > 100.0 else "alpha"'
;;
c)
run treatsgate2 $F 7_7_the_two_guides '"objective": "LOOK AT ALEAUME'"'"'S SLEEVE OR GO TO THE GATE.",
			"forage": false,' '"objective": "LOOK AT ALEAUME'"'"'S SLEEVE OR GO TO THE GATE.",'
run lullforage2 $F 7_8_complete_silence '"action": "CALL",
			"forage": false,' '"action": "CALL",'
;;
d)
run nofoot2 $F 7_7_the_run_in_order '{"lost": {"sentiment": 6.0}}' '{"lost": {"sentiment": 0.0}}'
;;
esac
echo finished-$1 >> $LOG/mutate.log
