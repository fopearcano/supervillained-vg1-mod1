#!/bin/bash
# The framing's screenshots (build/shots, copied into p13/shots): the combined entry card, the endings, the Professor.
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p13
O=SV-Bowl/Run/p13/shots; mkdir -p $O
for s in story-entry ending-knight ending-witness story-professor; do
  flock build/godot.lock npm run -s shot -- --scenario=$s --out=$O/$s.png > $O/$s.log 2>&1; echo "$s exit $?"
done
for s in story-entry ending-knight ending-witness; do
  flock build/godot.lock npm run -s shot -- --scenario=$s-landscape --landscape --out=$O/$s-landscape.png > $O/$s-landscape.log 2>&1; echo "$s-landscape exit $?"
done
for sz in 216x384 192x310 341x211 320x198; do :; done
flock build/godot.lock npm run -s shot -- --scenario=story-entry --size=432x768 --out=$O/story-entry-432x768.png > $O/se2.log 2>&1; echo "story-entry 432x768 exit $?"
flock build/godot.lock npm run -s shot -- --scenario=story-entry-landscape --landscape --size=640x396 --out=$O/story-entry-landscape-640x396.png > $O/se3.log 2>&1; echo "story-entry-landscape 640x396 exit $?"
