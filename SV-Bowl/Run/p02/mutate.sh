#!/usr/bin/env bash
set -u
cd /home/user/supervillained-vg1-mod1
F=godot/src/content/campaign/chapters/ch1.gd
run() { # name, python edit
  cp build/ch1.gd.orig $F
  python3 - "$2" "$3" <<'PY'
import sys
p='godot/src/content/campaign/chapters/ch1.gd'
s=open(p).read()
old,new=sys.argv[1],sys.argv[2]
assert s.count(old)==1,(s.count(old),old)
open(p,'w').write(s.replace(old,new))
PY
  echo "== MUTANT $1"
  npm test -- test_park_and_lane 2>&1 | grep -E "FAIL|tests," | head -6
}
run "1.2 wait for the dog 1.1 -> 0.1" 'S.wait(1.1),' 'S.wait(0.1),'
run "1.1 Confusione's wait 0.9 -> 0.1" 'S.wait(0.9),' 'S.wait(0.1),'
run "1.5 thought after the card" 'S.say("zampano", "IF I WERE A KNIGHT, THEY'"'"'D LET ME DRINK."),
		S.wait(0.8),
		S.card("UNDER THE DESK", "THE HEM OF HIS FATHER'"'"'S TROUSERS BECOMES A SAIL.", {"color": "#f0d8a0"}),' 'S.wait(0.8),
		S.card("UNDER THE DESK", "THE HEM OF HIS FATHER'"'"'S TROUSERS BECOMES A SAIL.", {"color": "#f0d8a0"}),
		S.say("zampano", "IF I WERE A KNIGHT, THEY'"'"'D LET ME DRINK."),'
run "1.2 a lane treat in Jack's gap" '[8.8, 3.5], [9.4, 3.5], [10.0, 3.5]' '[7.6, 3.5], [9.4, 3.5], [10.0, 3.5]'
run "1.1 memory dropped" 'S.fx({"remembered": "THERE WAS A BUCKET, AND IT FELT LIKE A HELMET."}),' 'S.wait(0.0),'
run "1.5 thought only after the promise" 'S.say("zampano", "IF I WERE A KNIGHT, THEY'"'"'D LET ME DRINK."),' 'S.branch(func(s: Dictionary) -> bool: return s["flags"].get("ballPromise", false), [S.say("zampano", "IF I WERE A KNIGHT, THEY'"'"'D LET ME DRINK.")]),'
cp build/ch1.gd.orig $F
echo "== restored"; git diff --stat -- $F | tail -1
