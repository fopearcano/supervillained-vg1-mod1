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
run door-range 's/const DOOR_RANGE: float = 6.0/const DOOR_RANGE: float = 0.5/' test_2_1_a_direct_run_overhears_egypt_once_in_view_and_sees_the_gate_go_back
run gate-stays 's/const GATE_STEP: float = 1.5/const GATE_STEP: float = 0.0/' test_2_1_a_direct_run_overhears_egypt_once_in_view_and_sees_the_gate_go_back
run visor-starts-up 's/ctx.visor = Config.STORY.VISOR.MAX),/ctx.visor = 0.0),/' test_2_1_has_one_card_the_professors_line_and_the_helm_down_before_he_moves
run vow-binds-late 's/if n >= 3:/if n >= 4:/' test_2_2_the_vow_binds_the_counts_turn_and_the_clerk_asks_on_both_answers
run no-wait 's/S.wait(1.6),/S.wait(0.1),/' test_2_2_the_vow_binds_the_counts_turn_and_the_clerk_asks_on_both_answers
run need-17 's/"need": 16,/"need": 17,/' test_2_2_the_alms_lie_in_six_pockets_sixteen_of_eighteen_and_one_toll
run no-toll 's/"at": SvProjection.Vec2.new(21.5, 17.5), "toll": true}/"at": SvProjection.Vec2.new(21.5, 17.5)}/' test_2_2_the_toll_stopped_by_a_bark_foiled_by_the_player_and_allowed
run knight-9 's/"supervillained": 8.0}/"supervillained": 9.0}/' test_2_3_the_kit_in_any_order_unlocks_the_knight_once_and_the_sword_waits
run taunt-far 's/const TAUNT_RANGE: float = 9.0/const TAUNT_RANGE: float = 0.5/' test_2_3_jack_taunts_once_on_the_approach_and_barks_send_the_gang_off
run no-arcs-2-2 's/"walk": {"treatArcs": ALMS_ARCS},/"walk": {},/' test_2_2_the_alms_lie_in_six_pockets_sixteen_of_eighteen_and_one_toll test_2_1_the_treats_are_laid_where_the_scene_reserved_them
run farm-arcs-gone 's/"walk": {"treatArcs": Ch2.FARM_ARCS},/"walk": {},/' test_2_3_the_supply_run_has_its_numbers_arcs_and_circuit
cp build/ch2.orig.gd $F
echo "restored: $(cmp -s $F build/ch2.orig.gd && echo yes)"
