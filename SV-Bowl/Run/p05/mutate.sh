#!/bin/bash
# One plausible mutation at a time on ch4.gd, test_sea run, file restored; inside one hold of the lock.
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p05
F=godot/src/content/campaign/chapters/ch4.gd
G=SV-Bowl/Run/p05/ch4.good
run() {
  name="$1"; shift
  cp $G $F
  python3 - "$@" <<'PY'
import sys
p='godot/src/content/campaign/chapters/ch4.gd'
t=open(p).read()
old,new=sys.argv[1],sys.argv[2]
assert old in t, 'mutation text not found'
open(p,'w').write(t.replace(old,new,1))
PY
  timeout 1200 npm test -- test_sea > SV-Bowl/Run/p05/mut-$name.log 2>&1
  echo "$name: $(grep -c '^FAIL' SV-Bowl/Run/p05/mut-$name.log) failing test(s): $(grep '^FAIL' SV-Bowl/Run/p05/mut-$name.log | sed 's/FAIL test_sea.gd:://' | tr '\n' ' ')" >> SV-Bowl/Run/p05/mutate.log
  cp $G $F
}
: > SV-Bowl/Run/p05/mutate.log
exec 9>build/godot.lock; flock 9
run noclong '			ctx.say("CLONG.", SvProjection.Vec2.new(to.x, to.y), "#c8d0ff")' '			pass'
run nohorsecheck 'return absf(bs.x - hs.x) < 27.0 and bs.y <= hs.y + 1.0 and bs.y + 2.0 > hs.y - 31.0' 'return false'
run noholdcard '		if w.data.get("cardQueued", false):
			w.data["cardQueued"] = false
			return false
		return true' '		return true'
run waterbackwhole '"area": {"x": 20, "y": 36, "w": 17, "h": 18}' '"area": {"x": 20, "y": 17, "w": 17, "h": 38}'
run noorder 'ctx.say("BISCUIT, WATER, ROPE. TO THE GALLEYS, MAN.", SvProjection.Vec2.new(w.gx, w.gy), "#d8d4c8")' 'pass'
run knot 'const RUMOUR_AT: Array = [[7.5, 18.5], [12.5, 16.5], [11.5, 13.5], [7.5, 10.5]]' 'const RUMOUR_AT: Array = [[7.5, 11.5], [12.5, 10.5], [11.5, 8.5], [7.5, 9.5]]'
run shove2x '[1.0, 0.9, -0.9, 1.1], [-1.0, -0.9, 0.9, 1.1], [1.0, 1.5, -0.3, 1.1]' '[1.0, 0.9, -0.9, 2.2], [-1.0, -0.9, 0.9, 2.2], [1.0, 1.5, -0.3, 2.2]'
echo finished >> SV-Bowl/Run/p05/mutate.log
