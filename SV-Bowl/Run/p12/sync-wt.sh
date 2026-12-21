#!/bin/bash
# The batch's changed files (tracked and new, not under SV-Bowl/) copied into the snapshot worktree build/wt.
R=/home/user/supervillained-vg1-mod1
cd $R
( git diff --name-only HEAD; git ls-files --others --exclude-standard ) | grep -v '^SV-Bowl/' | sort -u | while read f; do
  mkdir -p "build/wt/$(dirname "$f")"; cp "$f" "build/wt/$f"
done
