# Starting prompt 04 (Venice, 3.1-3.4): what to paste and what to expect

Paste the kit's `Prompts/04-Venice.txt` body, plus this context (edit the SHAs if STATUS.md says otherwise). Model: Sonnet 5.5, High.

---
Execute only SV-Bowl prompt 04, whose full text is SV-Bowl/Prompts/04-Venice.txt in the repo (read it first). Do it locally on bowl-and-character and do not start 05.

Session context (read before the task):
- Branch: bowl-and-character. HEAD should be the SHA that `SV-Bowl/Run/STATUS.md` names as "Last good revision" (03: 3b679fe, then 51cd296), on top of 2126c77 (02's captures), 5314f6a (02), b11d17f (01), 63faa6f (the kit), a48eab3 (the port).
  FIRST, because a fresh container's clone can be behind the remote: `git fetch origin bowl-and-character && git merge --ff-only origin/bowl-and-character`, then `git status --short --branch` and `git log --oneline -5`. If HEAD still differs from STATUS.md's SHA, or the merge refuses, stop and report.
- SV-Bowl/ is TRACKED in HEAD. No commit of this batch may touch SV-Bowl/. Stage by explicit paths, never git add -A.
- SV-Bowl/Run/ is NOT in the clone: restore it first, exactly as `README-RESTORE.md` says (it is in the notes branch; if the notes branch ends before STATUS.md's last prompt, say so).
- Read SV-Bowl/Run/STATUS.md first, then REVISION-LOG.md (entries 01, 02, 03), DRIFT.md, PLAYBACK-03.md. Add entry 04 to the log (start SHA and scope before any edit), keep evidence in SV-Bowl/Run/p04/, update STATUS.md at the end. SV-Bowl/Run/ stays untracked.
- The human playtests have NOT happened and the owner has deferred them until the game works to the end: do not ask for them or stop for them; every comprehension, readability and duration claim stays pending, never a pass.
- Isolated profile: `export XDG_DATA_HOME=$PWD/build/xdg-p04; mkdir -p $XDG_DATA_HOME/godot; ln -sfn /root/.local/share/godot/export_templates $XDG_DATA_HOME/godot/export_templates`; every Godot command under `flock build/godot.lock`. `npm install` and `npm run prepare` first (fresh clone). Never edit godot/ while smoke, playtest, lock, trace, screens or verify runs. NOTE: wait for a long command with short sleeps (< 120 s each) or it is moved to the background.
- Gates that exist now:
  * `npm run record-chapters -- --only=<ids> [--meta=<id>] --literals=ch3 [--head] [--check]` re-records a scene's frozen goldens; ch3's strings above 3.1 (its errands' tables) need `--head`. Any script change fails test_chapter_scripts.gd until you run it.
  * `test_ch2_ch3_hooks.gd` holds the TS-recorded closure cases of levels 2 and 3 with named tables (PICKS / RENAMED / ADDED_NOTICES / RETIRED): extend them for 3.x, never edit the fixture. `test_errand.gd` (CHANGED_ON_PURPOSE) and `test_forage.gd` (CHANGED_ON_PURPOSE, the kit hideouts) compare with TS fixtures: name what you change there.
  * `test_vow_and_armour.gd` is the model for a scene test with the real script on a real stage and for the TOLL (stopped by a bark, foiled by reaching it first, allowed, kept over a knockdown): `_stage_toll`, `_coins`, `_pug`, `_toll`. `SV_SPLIT=1` runs its measurement, `SV_SLOW=1` its whole-scene checks. 3.2's toll is on the lido with its own foes: reuse the pattern.
  * The walk option `treatArcs` (forage.gd) reserves Treat points on the stage's own count; a walk with a goal clears Treats within 2.5 tiles of it. A layout that shortens the autopilot's route is not an Extend route (03 measured it: a farm layout by pockets was 9% shorter and reverted); measure with the split test before and after (`p03/split-before.txt` is the model).
  * `npm run verify` is the gate (about 30 min; `npm test` alone 15 min, its timeout is 1800 s now). `npm run lock -- check`: the playtests, saves and captures are identical to docs/baselines/ at 03's commit EXCEPT two pixel captures that wait for the owner's OK (`story-2.1-helm`, `story-2.3-second-pickup`) unless STATUS.md says they were recorded. If your change moves the playtests or saves, re-record with `npm run lock -- record playtest` and explain in docs/baselines/README.md (History) and DECISIONS.md. Never record pixel baselines together with a game change: if captures differ by design, commit anyway as 02 and 03 did, list them, and ask the owner.
- Known shortfall to keep in view (QA.md step 5): after 02 and 03 the autopilot's walking time barely grew (their arcs add pickups, not seconds); forced reading fell. Prefer real routes (a longer route across existing ground, a contested pickup, an interception) over arcs alone, measure before/after with the split test, and report active time separately from reading and pickups.
- Do not edit scenes outside the prompt's scope (1.x, 2.x and 8.x are done or belong to later prompts); the shared chapter-entry renderer stays unchanged until prompt 13. 8.4 has no bowl on stage after its reload (12's job).

Then do the task exactly as the kit's prompt 04 says, run npm run verify on the tree you commit, make one scoped local commit, update SV-Bowl/Run/STATUS.md and stop.
---

When 03 is pushed (`git push origin bowl-and-character`) and the notes branch refreshed (README-RESTORE.md, last section), a fresh container starts from the right commit by itself; the `--ff-only` step is the safety net if it does not.
