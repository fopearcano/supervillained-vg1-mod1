#!/bin/bash
# filmall.sh <jobs>: every level of the repaired tree, upright (u) and sideways (l); 1.0 is not autoplayed
R=/home/user/supervillained-vg1-mod1/SV-Bowl/Run/p14; F=$R/measure/film.sh
export F
{
S=2.2,3.1,3.2,4.2,5.2,6.1,7.3,7.4,7.8,7.9
for v in u:400x860 l:860x400; do t=${v%:*}; z=${v#*:}
 echo "$F wt-new $t-l1 $z --from=1.1 --to=1.5 --strip=1.3,1.5 --every=20"
 echo "$F wt-new $t-l2 $z --from=2.1 --to=2.3 --strip=2.2 --every=30"
 echo "$F wt-new $t-l3 $z --from=3.1 --to=3.4 --strip=3.2 --every=30"
 echo "$F wt-new $t-l4 $z --from=4.1 --to=4.3 --strip=4.2 --every=30"
 echo "$F wt-new $t-l5 $z --from=5.1 --to=5.5 --strip=5.2 --every=30"
 echo "$F wt-new $t-l6 $z --from=6.1 --to=6.3 --strip=6.1 --every=30"
 echo "$F wt-new $t-l7 $z --from=7.1 --to=7.5 --strip=7.3 --every=30"
 echo "$F wt-new $t-l7b $z --from=7.6 --to=7.9 --strip=7.8,7.9 --every=30"
 echo "$F wt-new $t-l8 $z --from=8.1 --to=8.4 --strip=8.3 --every=20"
 echo "$F wt-new $t-l7w $z --from=7.7 --to=8.4 --only=7.8,7.9,8.2,8.4 --ending=alpha --choice=last"
done
} > $R/film/jobs.txt
: > $R/film/done.log
xargs -P $1 -I{} bash -c '{} >> '$R'/film/done.log' < $R/film/jobs.txt
echo ALL >> $R/film/done.log
