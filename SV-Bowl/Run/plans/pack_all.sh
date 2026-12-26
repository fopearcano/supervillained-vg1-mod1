#!/bin/bash
# pack_all.sh <the published page's files> <site dir>: every scene of the page from one whole recording. The site dir starts as a copy of the published page.
# Recordings first (rec.sh): new full --from=1.1 --to=ending (about 9 min); new alt21 --from=2.1 --to=2.1 --last=2.1 --bare=2.1; new alt71, alt74, alt78 the same
# way (--from=7.x --to=7.x --last=7.x); new bare73 --from=7.3 --to=7.3 --bare=7.3. Then texts.py <site dir>/plans.json, and read its figures against the new times.
set -e
A=$(realpath $1); O=$(realpath $2); H=$(dirname $(realpath $0)); B=/home/user/supervillained-vg1-mod1/build/plans; W=$(mktemp -d); trap 'rm -rf $W' EXIT
mkdir -p $W/full $W/75 $W/76 $O/plans
cp $B/new-full/*.png $W/full/; cp $B/new-alt21/bare-2.1-jerusalem.png $B/new-bare73/bare-7.3-plain.png $W/full/
python3 -I - $B $W <<'P'
import json, sys
B, W = sys.argv[1:]; J = lambda d: json.load(open(f'{B}/{d}/scenes.json')); full = J('new-full')
for i, d in (('2.1', 'new-alt21'), ('7.3', 'new-bare73')):
    next(e for e in full if e['id'] == i)['legs'][0]['bare'] = next(e for e in J(d) if e['id'] == i)['legs'][0]['bare']
json.dump(full, open(W + '/full/scenes.json', 'w'))
for i in ('7.5', '7.6'): json.dump([e for e in full if e['id'] == i], open(f"{W}/{i.replace('.', '')}/scenes.json", 'w'))
P
ln -s $W/full/7.5-city.png $W/75/; ln -s $W/full/7.6-palace.png $W/76/
python3 -I $H/refresh.py $W/full $O; python3 -I $H/scene21.py $W/full $B/new-alt21 $O
for n in 22 63 72 73; do python3 -I $H/scene$n.py $W/full $O; done
for n in 71 74 78; do python3 -I $H/scene$n.py $W/full $B/new-alt$n $O; done
python3 -I $H/scene75.py $W/75 $O; python3 -I $H/scene76.py $W/76 $O
python3 -I $H/keepalt.py $A $O; python3 -I $H/shares.py $O
