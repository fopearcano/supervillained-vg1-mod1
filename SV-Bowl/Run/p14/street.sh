#!/bin/bash
# the plan, the game's data, the copy, then 7.8 filmed upright (called) and sideways (silent), and the plan's tests
cd /home/user/supervillained-vg1-mod1; P=SV-Bowl/Run/p14; S=/tmp/claude-0/s/955472960712/scratchpad
python3 -I scripts/city/plan.py $S/city >/dev/null && python3 -I scripts/city/write.py $S/city && bash $P/measure/sync.sh | tail -1
rm -rf $P/film/n78 $P/film/n78L
timeout 110 $P/measure/film.sh wt-new n78 400x860 --from=7.8 --to=7.8 --only=7.8 --every=120 &
timeout 110 $P/measure/film.sh wt-new n78L 860x400 --from=7.8 --to=7.8 --only=7.8 --every=120 --ending=alpha &
timeout 115 bash $P/t/run.sh build/wt-new "$@" >/dev/null 2>&1 & wait
for t in "$@"; do grep -hE "^FAIL|expected|from the player|spots|failures" $P/t/$t.log | cut -c1-300; done
D=$P/film/n78/7.8; L=$P/film/n78L/7.8
python3 -I $P/measure/zoom.py $P/film/z78f.png 4 2 0,40,200,430 $(ls $D/*.png | sed -n '9,99p' | head -8)
python3 -I $P/measure/zoom.py $P/film/z78g.png 2 2 0,0,430,200 $(ls $L/*.png | sed -n '9,99p' | awk 'NR%2==1' | head -6)
