#!/bin/bash
# mutate.sh <copy>: reads "name|file|test|old|new" from mut/<copy>.txt; one mutation at a time in build/<copy> (a throwaway copy of
# the repaired tree), the test file that must catch it run, the file restored from the main tree. Each old text occurs once.
R=/home/user/supervillained-vg1-mod1; C=$1; W=$R/build/$C; L=$R/SV-Bowl/Run/p14/mut
export XDG_DATA_HOME=$R/build/xdg-$C; mkdir -p $XDG_DATA_HOME; cd $W
while IFS='|' read -r name file t old new; do
  [ -z "$name" ] && continue
  cp $R/$file $W/$file
  if ! python3 -I - "$W/$file" "$old" "$new" <<'PY'
import sys
p,o,n=sys.argv[1:]; s=open(p).read(); assert s.count(o)==1, s.count(o); open(p,'w').write(s.replace(o,n))
PY
  then echo "$name: TEXT NOT FOUND ONCE" >> $L/mutate.log; cp $R/$file $W/$file; continue; fi
  timeout 900 godot --headless --path godot -s res://tests/run_tests.gd -- $t > $L/$name.log 2>&1
  echo "$name ($t): $(grep -c '^FAIL' $L/$name.log) failing: $(grep '^FAIL' $L/$name.log | sed 's/FAIL [a-z_0-9]*.gd:://' | cut -c1-70 | tr '\n' ' ')" >> $L/mutate.log
  cp $R/$file $W/$file
done < $L/$C.txt
echo "$C done" >> $L/mutate.log
