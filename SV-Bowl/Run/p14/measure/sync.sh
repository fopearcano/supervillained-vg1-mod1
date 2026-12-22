#!/bin/bash
# The main tree's changed files (not under SV-Bowl/) copied into build/wt-new.
cd /home/user/supervillained-vg1-mod1
( git diff --name-only HEAD; git ls-files --others --exclude-standard ) | grep -v '^SV-Bowl/' | sort -u | while read f; do cp "$f" "build/wt-new/$f"; done
