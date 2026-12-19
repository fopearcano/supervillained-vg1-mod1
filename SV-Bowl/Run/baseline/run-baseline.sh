#!/usr/bin/env bash
# SV-Bowl prompt 00: the untouched baseline at 63faa6f, sequential, each Godot command under flock build/godot.lock.
# Outputs: SV-Bowl/Run/baseline/ (reports, saves), SV-Bowl/Run/logs/ (logs). results.tsv: step, exit, seconds.
cd /home/user/supervillained-vg1-mod1 || exit 1
R=SV-Bowl/Run; B=$R/baseline; L=$R/logs
export XDG_DATA_HOME=$PWD/build/xdg-baseline
run() { # name, command...
  local n=$1; shift
  local t0=$(date +%s)
  echo "### $n: $*" > $L/$n.log
  flock build/godot.lock "$@" >> $L/$n.log 2>&1
  local rc=$?
  printf '%s\t%s\t%s\t%s\n' "$n" "$rc" "$(( $(date +%s)-t0 ))" "$*" >> $B/results.tsv
}
: > $B/results.tsv
run 01-verify            npm run verify
run 02-lock-check        npm run lock -- check
run 03-playtest-first-knight   npm run playtest -- --skill=0.7 --ending=knight --choice=first --seed=1 --out=$B/playtest-first-knight.md --save=$B/save-first-knight.json
run 04-playtest-first-alpha    npm run playtest -- --skill=0.7 --ending=alpha  --choice=first --seed=1 --out=$B/playtest-first-alpha.md  --save=$B/save-first-alpha.json
run 05-playtest-pre13-save     npm run playtest -- --skill=0.7 --ending=knight --choice=first --seed=1 --from=1.1 --to=1.2 --out=$B/playtest-1.1-1.2.md --save=$B/save-after-1.2.json
run 06-playtest-1.3-skill0.7   npm run playtest -- --skill=0.7 --ending=knight --choice=first --seed=1 --from=1.3 --to=1.3 --out=$B/playtest-1.3-skill0.7.md --save=$B/save-after-1.3-skill0.7.json
run 07-playtest-1.3-skill0.3   npm run playtest -- --skill=0.3 --ending=knight --choice=random --seed=1 --from=1.3 --to=1.3 --out=$B/playtest-1.3-skill0.3-random.md --save=$B/save-after-1.3-skill0.3.json
run 08-playtest-8.3-8.4-knight npm run playtest -- --skill=0.7 --ending=knight --choice=first --seed=1 --from=8.3 --to=8.4 --out=$B/playtest-8.3-8.4-knight.md
run 09-playtest-8.3-8.4-alpha  npm run playtest -- --skill=0.7 --ending=alpha --choice=first --seed=1 --from=8.3 --to=8.4 --out=$B/playtest-8.3-8.4-alpha.md
run 10-smoke-scenes      npm run smoke -- 1.2 1.3 1.5 8.3 8.4
run 11-smoke-groups      npm run smoke -- progress menus keys controls walk toll trick kit
run 12-smoke-edition     npm run smoke -- --edition=greenzone
run 13-smoke-1.3-auto    npm run smoke -- 1.3 --auto --seed=1
run 14-build-web         npm run build
echo done > $B/DONE
