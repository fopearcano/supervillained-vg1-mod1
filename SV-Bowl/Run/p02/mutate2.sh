#!/usr/bin/env bash
cd /home/user/supervillained-vg1-mod1
F=godot/src/content/campaign/chapters/ch1.gd
echo "== original"; npm test -- test_park_and_lane 2>&1 | grep -E "FAIL|tests,"
sed -i 's/S.wait(1.1),/S.wait(0.1),/' $F
echo "== MUTANT wait 0.1"; npm test -- test_park_and_lane 2>&1 | grep -E "FAIL|tests,"
cp build/ch1.gd.orig $F
git diff --stat -- $F | tail -1
