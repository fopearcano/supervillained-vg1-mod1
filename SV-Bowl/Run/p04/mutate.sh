#!/usr/bin/env bash
# One plausible mutation at a time on godot/src (ch3.gd, forage.gd), the scene tests run, the file restored; inside one hold of the lock.
set -u
cd "$(dirname "$0")/../../.."
export XDG_DATA_HOME=$PWD/build/xdg-p04
CH=godot/src/content/campaign/chapters/ch3.gd
FG=godot/src/story/walk/forage.gd
cp $CH build/ch3.gd.orig; cp $FG build/forage.gd.orig
restore() { cp build/ch3.gd.orig $CH; cp build/forage.gd.orig $FG; }
trap restore EXIT
mut() { # name file old new
  python3 -I - "$2" "$3" "$4" <<'PY'
import sys
p,a,b=sys.argv[1:4]
t=open(p).read()
assert t.count(a)>=1, "mutation target missing: "+a
t=t.replace(a,b,1)
open(p,"w").write(t)
PY
}
run() {
  name=$1; shift
  restore
  if mut "$name" "$@"; then
    out=$(timeout 1500 npm test -- test_venice_debt 2>&1 | grep -E "^FAIL|tests,")
    echo "== $name: $(echo "$out" | tr '\n' ' ' | cut -c1-400)"
  else echo "== $name: MUTATION NOT APPLIED"; fi
  restore
}
run "M1 the seller walk keeps its treats" $CH '"treatClear": {"at": Ch3._along(Ch3._points([[60.5, 31.5]' '"treatClearX": {"at": Ch3._along(Ch3._points([[60.5, 31.5]'
run "M2 the CLONG is always over him" $CH 'ctx.say("CLONG.", bell if in_view else' 'ctx.say("CLONG.", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy) if in_view else'
run "M3 the Book comes after the look" $CH '		S.fx({"item": "THE WONDERS BOOK"}),
		S.card("WONDERS BOOK"' '		S.card("WONDERS BOOK"'
run "M4 the first Venetian is announced again" $CH '					ctx.say("SOB...", SvProjection.Vec2.new(v.gx, v.gy), C.cyan)
' '					ctx.say("SOB...", SvProjection.Vec2.new(v.gx, v.gy), C.cyan)
					ctx.notice("THE FIRST VENETIAN IS MOVED. HIS NEIGHBOUR LOOKS AT HIM", C.cyan)
'
run "M5 the fares have no toll" $CH '"toll": true},' '},'
run "M6 the bowl is not carried into the errand" $CH '		S.carry("COLLECTING BOWL"),
		Errand.errand(Ch3.FARES_ERRAND),' '		Errand.errand(Ch3.FARES_ERRAND),'
run "M7 sixteen of eighteen becomes seventeen" $CH '"need": 16,' '"need": 17,'
run "M8 an arc point inside the pug's range" $CH '[51.4, 22.0],' '[57.4, 18.0],'
run "M9 the clear is never applied" $FG 'if not walk.clear_at.is_empty():
		_clear_near(walk)' 'if false:
		_clear_near(walk)'
run "M10 the weeping pays 6" $CH 'ctx.apply({"sentiment": 5.0})' 'ctx.apply({"sentiment": 6.0})'
echo done
