#!/bin/bash
# One plausible mutation at a time on ch2.gd, the matching tests of test_vow_and_armour.gd run (via a scratch file made by
# build/mkscratch.py), the file restored. Run inside one hold of the lock: flock build/godot.lock bash SV-Bowl/Run/p03/mutate.sh
cd /home/user/supervillained-vg1-mod1
export XDG_DATA_HOME=$PWD/build/xdg-p03
F=godot/src/content/campaign/chapters/ch2.gd
cp $F build/ch2.orig.gd
run() { # name, sed expr, tests...
  local name="$1"; local expr="$2"; shift 2
  cp build/ch2.orig.gd $F
  sed -i "$expr" $F
  if cmp -s $F build/ch2.orig.gd; then echo "MUTANT $name: NOT APPLIED"; return; fi
  python3 -I build/mkscratch.py "$@"
  out=$(bash scripts/godot/test.sh test_zz_scratch2 2>&1 | grep -E "tests, [0-9]+ failures")
  echo "MUTANT $name: $out"
  cp build/ch2.orig.gd $F
}
run gate-stays 's/const GATE_STEP: float = 1.5/const GATE_STEP: float = 0.0/' test_2_1_a_direct_run_overhears_egypt_once_in_view_and_sees_the_gate_go_back _in_view
cp build/ch2.orig.gd $F
echo "restored: $(cmp -s $F build/ch2.orig.gd && echo yes)"
