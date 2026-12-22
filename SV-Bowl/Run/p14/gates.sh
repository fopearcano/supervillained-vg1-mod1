#!/bin/bash
# the export and silent-ending gates, one after another, in the clean copy build/wt-gate (own profile)
R=/home/user/supervillained-vg1-mod1; G=$R/SV-Bowl/Run/p14/gates; cd $R/build/wt-gate; export XDG_DATA_HOME=$R/build/xdg-gate
one() { n=$1; shift; "$@" > $G/$n.log 2>&1; echo "$n exit $? $(date +%T)" >> $G/done.log; }
one prepare npm run prepare
one playtest-silent npm run playtest -- --ending alpha --choice first --out $G/playtest-silent.md
one websmoke-full npm run websmoke -- --full
one websmoke-greenzone npm run smoke:greenzone
one apk npm run android:apk
echo ALL >> $G/done.log
