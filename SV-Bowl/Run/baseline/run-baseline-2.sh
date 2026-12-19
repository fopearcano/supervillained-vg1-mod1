#!/usr/bin/env bash
# Second queue of the prompt-00 baseline (starts after the first writes baseline/DONE). Same rules.
cd /home/user/supervillained-vg1-mod1 || exit 1
R=SV-Bowl/Run; B=$R/baseline; L=$R/logs; T=$R/baseline/traces
export XDG_DATA_HOME=$PWD/build/xdg-baseline
mkdir -p $T
while [ ! -f $B/DONE ]; do sleep 10; done
run() { local n=$1; shift; local t0=$(date +%s)
  echo "### $n: $*" > $L/$n.log
  flock build/godot.lock "$@" >> $L/$n.log 2>&1; local rc=$?
  printf '%s\t%s\t%s\t%s\n' "$n" "$rc" "$(( $(date +%s)-t0 ))" "$*" >> $B/results.tsv; }
run 15-playtest-1.1-1.3-refuse npm run playtest -- --skill=0.7 --ending=knight --choice=last --seed=1 --from=1.1 --to=1.3 --out=$B/playtest-1.1-1.3-choice-last.md --save=$B/save-after-1.3-choice-last.json
run 16-trace-1.3  npm run trace -- --story=1.3 --seed=1 --max=420
cp build/traces/story-1.3.jsonl $T/ 2>/dev/null
run 17-trace-8.3  npm run trace -- --story=8.3 --seed=1 --max=420
cp build/traces/story-8.3.jsonl $T/ 2>/dev/null
run 18-trace-1.5  npm run trace -- --story=1.5 --seed=1 --max=420
cp build/traces/story-1.5.jsonl $T/ 2>/dev/null
run 19-trace-gz-ambush npm run trace -- --greenzone --inputs=scripts/godot/inputs/greenzone-ambush.json
cp build/traces/greenzone-greenzone-ambush.jsonl $T/ 2>/dev/null
run 20-trace-gz-walk   npm run trace -- --greenzone --inputs=scripts/godot/inputs/greenzone-walk.json
cp build/traces/greenzone-greenzone-walk.jsonl $T/ 2>/dev/null
run 21-smoke-greenzone-web npm run smoke:greenzone
run 22-websmoke-full   npm run websmoke -- --full
echo done > $B/DONE2
