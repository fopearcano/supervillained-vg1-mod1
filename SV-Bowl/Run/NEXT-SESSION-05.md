# Starting prompt 05 (Sea, 4.1-4.3): what to paste and what to expect

Paste the kit's `Prompts/05-Sea.txt` body, plus this context (edit the SHAs if STATUS.md says otherwise). Model: Sonnet 5.5, High.

---
Execute only SV-Bowl prompt 05, whose full text is SV-Bowl/Prompts/05-Sea.txt in the repo (read it first). Do it locally on bowl-and-character and do not start 06.

Session context (read before the task; the kit text does not know it):
- Branch: bowl-and-character. HEAD should be dbb7138 ("Record the three pixel captures prompt 04 moved on purpose"), on top of 489ef1e (prompt 04), 51cd296 (03's captures), 3b679fe (03), 2126c77 (02's captures), 5314f6a (02), b11d17f (01), 63faa6f (the kit) and the accepted port a48eab3. All of it is pushed.
  FIRST, because a fresh container's clone can be behind the remote: git fetch origin bowl-and-character && git merge --ff-only origin/bowl-and-character, then git status --short --branch and git log --oneline -5. If HEAD still differs from dbb7138, or the merge refuses, or the worktree is dirty, stop and report. Work locally and commit on this branch; do not push, tag or merge unless I ask.
- SV-Bowl/ is TRACKED in HEAD. No commit of this batch may touch SV-Bowl/. Stage by explicit paths, never git add -A.
- SV-Bowl/Run/ is NOT in the clone. Restore it before anything else:
    git fetch origin bowl-run-notes
    git checkout origin/bowl-run-notes -- SV-Bowl/Run
    git reset -q SV-Bowl/Run
    grep -q 'SV-Bowl/Run/' .git/info/exclude || echo 'SV-Bowl/Run/' >> .git/info/exclude
  (The 117 MB reference build is not included; rebuild it only if a check needs it.) SV-Bowl/Run/README-RESTORE.md says the same, with more detail. The notes branch must end at prompt 04 (STATUS.md "Last prompt completed: 04 Venice"); if it does not, say so and stop.
- Read SV-Bowl/Run/STATUS.md first, then REVISION-LOG.md (entries 01 to 04), DRIFT.md, PLAYBACK-04.md. Add entry 05 to the log (start SHA and scope before any edit), keep new evidence in SV-Bowl/Run/p05/, update STATUS.md at the end. SV-Bowl/Run/ stays untracked; I will refresh the notes branch myself or ask you to.
- Human playtests: I will not playtest until the game works to the end. Do not ask for them or stop for them. Treat every comprehension, readability and duration claim as pending; never report a pass without an observation. The automated checks carry each batch.
- Isolated test profile: run every Godot command as
    export XDG_DATA_HOME=$PWD/build/xdg-p05; mkdir -p $XDG_DATA_HOME/godot; ln -sfn /root/.local/share/godot/export_templates $XDG_DATA_HOME/godot/export_templates
  and wrap each in flock build/godot.lock. Run npm install and npm run prepare first (fresh clone). Never edit godot/ while smoke, playtest, lock, trace, screens or verify runs. Wait for long commands with sleeps under 120 s, or the shell moves them to the background.
- Gates that exist now:
  * npm run record-chapters -- --only=<ids> [--meta=<id>] --literals=ch4 [--head] [--check] re-records a scene's frozen goldens (skeleton, text, literals; --head also takes the strings above the chapter's first sub-level). Any script change fails test_chapter_scripts.gd until you run it.
  * test_ch2_ch3_hooks.gd holds TS-recorded closure cases of levels 2 and 3 only. For level 4 look for the TS-recorded cases (grep the fixtures); if there are some, extend the same named-table approach (PICKS / RENAMED / ADDED_NOTICES / RETIRED_NOTICES / RETIRED), never edit a fixture. test_errand.gd (CHANGED_ON_PURPOSE) and test_forage.gd (CHANGED_ON_PURPOSE, the kit hideouts) compare with TS fixtures: name what you change there. test_venice_plan.gd's CHANGED_LINES and test_campaign.gd's UNSPOKEN_ON_PURPOSE are the tables a cut or rewritten line may also need (04 failed both; check them early with `npm test -- test_venice_plan test_campaign` style filters, one filter at a time).
  * test_venice_debt.gd (04) and test_vow_and_armour.gd (03) are the models for a scene test with the real script on a real stage, for the TOLL (_stage_toll, _coins, _pug, _toll; a toll staging walks him over other fares, so hold each phase to the numbers it starts from), the whole-scene check, the card-fit check and the split (SV_SPLIT=1). A say needs the autopilot (or a tap) to go on: give the pilot back between walks.
  * The walk options treatArcs (reserves Treat points on the stage's own count; the laying walk only) and treatClear (04: Treats within a radius of named points removed when a walk starts; for stealth walks) are opt-in; Helpers.follow_leader passes both through. A walk with a goal clears Treats within 2.5 tiles of it. A layout that shortens the autopilot's route is not an Extend route (03 reverted a farm layout, 04 reverted a fares-by-camps layout, both about 9% shorter): measure before and after with the split test (p04/split-before.txt is the model). Treat roads can add walking by the autopilot's clock (3.2: +7 s) without changing the layout.
  * A line that must be read while moving is a notice, not a popup: popups live 1.2 s and wrap at 150 px; a 50-character order races the reader. Check new notices with the fit test pattern (test_venice_debt.gd).
  * npm run verify is the gate (about 25 min; npm test alone about 15 min, its timeout is 1800 s). npm run lock -- check: the playtests, saves and all 51 captures are identical to docs/baselines/ at dbb7138. If your change moves the playtests or saves, re-record with npm run lock -- record playtest and explain in docs/baselines/README.md (History) and DECISIONS.md. Never record pixel baselines together with a game change: if captures differ by design, commit anyway, list them and ask me; I will answer in plain words.
- Known shortfall to keep in view (QA.md step 5): after 02, 03 and 04 the autopilot's walking time barely grew where the kit asks for Extend routes (their arcs add pickups, not seconds; 3.1 was flat); forced reading fell. Prefer real routes (a longer route across existing ground, a contested pickup, an interception) over arcs alone, and report measured active time separately from reading and pickups.
- Do not edit scenes outside the prompt's scope (1.x, 2.x, 3.x are done; 8.x and the rest belong to later prompts); the shared chapter-entry renderer and every `happens` card stay unchanged until prompt 13. 8.4 has no bowl on stage after its reload (12's job). The five errands share Errand.TOLL_LINES; its go line still opens with SIGNOR VILLANO. (the lawn dropped the title): decide that in the toll prompts (05 owns 4.x's bucket; 06 the bolts in 5.2), not by a shared change here unless the kit asks. The bucket's CLONG in 4.2 needs a sound distinct from the bell's `clang` (DRIFT C-toll-snd).

Then do the task exactly as the kit's prompt 05 says, run npm run verify on the tree you commit, make one scoped local commit, update SV-Bowl/Run/STATUS.md (last good revision = your SHA, next prompt = 06 Zara) and stop.
---

When 04 is pushed and the notes branch refreshed (done: README-RESTORE.md, last section), a fresh container starts from the right commit by itself; the `--ff-only` step is the safety net if it does not.
