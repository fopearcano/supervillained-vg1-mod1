#!/bin/bash
# One plausible mutation at a time, the test file that must catch it run (one filter), the file restored; in the snapshot
# worktree build/wt (the committed base + the batch's files: sync-wt.sh). Each mutation's text must occur ONCE in its file.
# Model: p12/mutate.sh. Usage: mutate.sh
R=/home/user/supervillained-vg1-mod1
W=$R/build/wt
cd $W
export XDG_DATA_HOME=$R/build/xdg-p13wt
mkdir -p $XDG_DATA_HOME
LOG=$R/SV-Bowl/Run/p13
run() {
  name="$1"; file="$2"; tfile="$3"; shift 3
  cp $R/$file $W/$file
  python3 - "$W/$file" "$@" <<'PY'
import sys
p=sys.argv[1]
t=open(p).read()
old,new=sys.argv[2],sys.argv[3]
n=t.count(old)
assert n==1, 'mutation text found %d times' % n
open(p,'w').write(t.replace(old,new,1))
PY
  if [ $? -ne 0 ]; then echo "$name: MUTATION TEXT NOT FOUND ONCE" >> $LOG/mutate.log; cp $R/$file $W/$file; return; fi
  timeout 3000 npm test -- $tfile > $LOG/mut-$name.log 2>&1
  echo "$name ($tfile): $(grep -c '^FAIL' $LOG/mut-$name.log) failing test(s): $(grep '^FAIL' $LOG/mut-$name.log | sed 's/FAIL [a-z_]*.gd:://' | cut -c1-70 | tr '\n' ' ')" >> $LOG/mutate.log
  cp $R/$file $W/$file
}
FL=godot/src/core/flow/story_flow.gd
SC=godot/src/core/flow/story_cards.gd
EN=godot/src/content/campaign/endings.gd
run nochapter $FL test_story_flow 'var with_chapter: bool = with_chapter_card and sub.green_zone == 0' 'var with_chapter: bool = false'
run alwaysopener $FL test_story_flow 'var with_chapter: bool = with_chapter_card and sub.green_zone == 0' 'var with_chapter: bool = sub.green_zone == 0'
run greyground $FL test_story_flow 'var ground: int = 0x140a24 if sub.green_zone != 0 or with_chapter else 0x0a0a14' 'var ground: int = 0x140a24 if sub.green_zone != 0 else 0x0a0a14'
run nointro $SC test_framing '		{"text": Names.with_names(ch.intro, C.white), "color": C.white, "gap": 16.0},
' ''
run gracemix $EN test_framing 'str(notes["high"]) if tier == "high" else str(notes["mid"]) if tier == "mid" else str(notes["low"])' 'str(notes["high"]) if tier == "high" else str(notes["low"]) if tier == "mid" else str(notes["mid"])'
run fondgt $EN test_framing 'str(notes["fond"]) if st >= Config.STORY.STANDING.FOND' 'str(notes["fond"]) if st > Config.STORY.STANDING.FOND'
run onebody $SC test_framing 'var lines: String = str(body["knight"]) if e == "knight" else str(body["alpha"])' 'var lines: String = str(body["knight"])'
run fonddrink $EN test_framing '"fond": "THE CAMP REMEMBERS HIM FONDLY.",' '"fond": "THE CAMP REMEMBERS HIM FONDLY. THE DOGS AT THE FENCES WATCH HIM DRINK.",'
run kitopening godot/src/content/campaign/chapters/ch2.gd test_framing '"THE FOURTH CRUSADE. DREAMING, ZAMPANO TAKES CLARI'"'"'S PLACE."' '"THE FOURTH CRUSADE. IN HIS DREAM ZAMPANO TAKES CLARI'"'"'S PLACE."'
run preview84 godot/src/content/campaign/chapters/ch8.gd test_framing '"CARRY THE BALL. EAT 27 TREATS ON THE WAY."' '"CARRY THE BALL. EAT 27 TREATS ON THE WAY. THEN, AT HER GATE, ANOTHER DOG AT THE BOWL."'
run thoughtcard godot/src/content/campaign/chapters/ch1.gd test_framing '"FIND YOUR BED UNDER THE DESK."' '"FIND YOUR BED UNDER THE DESK. IF I WERE A KNIGHT, THEY'"'"'D LET ME DRINK."'
run lineafterdrink godot/src/content/campaign/chapters/ch8.gd test_story_flow '		S.wait(Ch8.SIP_HOLD),' '		S.wait(Ch8.SIP_HOLD),
		S.say("santina", "WELL?"),'
run summarytable godot/src/content/campaign/chapters/ch5.gd test_summary '"CLIMB THE LADDER. DODGE THE STONES."' '"CLIMB THE LADDER AND DODGE THE STONES."'
echo "done" >> $LOG/mutate.log
