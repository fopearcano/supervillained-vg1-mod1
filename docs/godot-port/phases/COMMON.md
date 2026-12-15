# What every phase does (start, method, end)

Each phase file names its own inputs, outputs, steps and checks; this is the frame around them. The prompt that
starts a session points here.

## Start

1. **Branch.** `git fetch origin godot-port`, then start the working branch this session was given from it:
   `git checkout -B <your working branch> origin/godot-port`. (Phase 00 is the exception: it creates `godot-port`.)
2. **Read, in this order:** `docs/godot-port/STATUS.md`; the root `CLAUDE.md` as it is on `godot-port` (it replaces the
   copy loaded when the session started, which came from the default branch, far behind); `docs/godot-port/README.md`;
   `godot/CLAUDE.md`; this file; the phase file. Read the TS files the phase lists before writing their ports; `FILES.md`
   has each one's target.
3. **Resume or begin.** If `STATUS.md` says this phase stopped part way, resume at the step it names. If it says the
   previous phase is not done, finish that phase first (its own phase file) and stop there.
4. **Tools.** `npm install`, `npm run godot:setup` (installs what is missing; 0 s when the environment did it), then
   `npm run godot:prepare`.
5. **Health check.** `npm run godot:verify` must pass before new work. If it fails, fix that first (it is the last
   session's leftover) and say so in the report.
6. **TS reference caught up.** Until phase 16, if `origin/claude/gifted-lovelace-ftvgq0` (or a branch `STATUS.md` names as
   carrying TS changes, such as an art delivery) has commits that `godot-port` lacks:
   - note `OLD=$(git rev-parse HEAD)`, then `git merge --no-ff <branch>` (never rebase: the merge keeps both histories);
   - conflicts: `src/`, `public/`, `assets/`, `tests/` and the TS tools take the TS side (`git checkout --theirs`); the
     kit's texts (`docs/art-brief/level3/chatgpt/`) are made again with `python3 -I scripts/art/chatgpt_kit.py` (its
     `BRANCH` stays `godot-port`); `DECISIONS.md`, `docs/BACKLOG.md` and the root `CLAUDE.md` keep both sides (the port's
     paragraph at the top of `CLAUDE.md` stays first); anything under `godot/`, `scripts/godot/` and `docs/godot-port/`
     keeps ours;
   - `git diff --name-only $OLD HEAD -- src`: every changed TS file whose `FILES.md` row is `done` goes back to
     `in progress`, its port is brought in line with the TS change (with its fixtures) in this session, and the row is set
     to `done` again;
   - `npm run godot:dump`, `npm run godot:bake`, `npm run godot:prepare`, `npm run godot:verify`, commit, and write it
     under "TS changes" in `STATUS.md`.
   Never edit `src/` otherwise: it is the reference. From phase 16 on, the TS game receives no code or map change: a
   change made to it elsewhere is not merged; tell the owner instead (art still arrives through the importer).
7. **The owner's remarks.** If the prompt ends with `Owner's remarks: ...`, copy them into `STATUS.md` ("The owner's
   answers" or "Open issues"). Fix in this session what belongs to a phase already done (a port that differs from the TS
   game is a bug of the port); write the rest where it belongs (a later phase's open issue, or `docs/BACKLOG.md` for a
   wish that changes the game, which waits for the switch-over), and answer each remark in the report.

## Method

- **Forward references first** (step A of every phase): list the classes the phase's TS files import; each must already be
  ported or stubbed (`FILES.md`, "Stubs"). GDScript refuses an unknown type, so `npm run godot:prepare` (which parses every
  `.gd`, tracked or not) fails otherwise. A missing one: write the stub `FILES.md` names, or add a row there if the plan
  missed it (the stub has the later file's path and `class_name`, only the members used, the TS behaviour for the cases
  this phase reaches, and `## STUB until phase NN` on its first line). Replace the stubs this phase owns.
- Port in the dependency order the phase file gives. For each TS file: read it whole, write its GDScript at the path
  `FILES.md` names (`## Port of src/<path>.ts` on top), then its fixtures (a dump file under `scripts/godot/dump/`, run by
  `npm run godot:dump`, in the harness's Chromium by default), then its tests (the TS test's `it()`s as `test_*` methods
  plus the fixture checks: `check_bits` for what must be exact, `check_near` for doubles that went through
  transcendental maths, scripted replays of many steps as traces; only the cases whose code exists), run them, and set its `FILES.md` row to `done (<commit>)` once
  committed.
- Follow `godot/CLAUDE.md`, "Porting rules", to the letter: `JsMath` for rounding and every `Math.*` function (logic
  and drawing alike),
  `SvRandom.random()` in place of every `Math.random()` at the same place, `StableSort`, number text ported call by call
  (`JsMath.to_fixed`, `JsNumber.to_str`) and saves through `JsJson`, no `Vector2` in logic, typed code, kinds, no logic
  in `_process`, no random draw in `_draw()`. After each file, count: the GDScript file has as many `SvRandom.random()`
  calls as the TS has `Math.random()`, and as many `JsMath.round(` as the TS has `Math.round(`.
- Behaviour first: port the TS as it is, bugs included. An improvement goes into `docs/BACKLOG.md`, section "After the
  Godot switch-over" (create it the first time), never into the port.
- Commit after each step of the phase file whose checks pass (`npm run godot:verify` green), and push (below). Never push
  a red check.
- **Two sessions expected** (phases 02, 03, 05, 07, 08 and 11, said at the top of their files): at the checkpoint the
  phase file names, commit, push, and write in `STATUS.md` "in progress (step X done)" and what comes next, even if the
  session goes on. Any phase may need a second session; the prompt is the same.
- Independent files may be split among parallel agents if the session has them; one agent then reviews every port side
  by side with its TS file before the commit.
- Before the last commit of the phase, review the diff of the files ported against their TS twins (members, order of
  statements, random draws, rounding, sort, constants), and run every acceptance check of the phase file again.

## If the session runs out of room

Commit and push what passes, then write in `STATUS.md`, "Where the last session stopped": the phase, the last step
that passed, what is half done, the next action. Set the phase row to `in progress (step X)`. Tell the owner in the
report to paste the same prompt into a new session.

## End

1. **Checks.** Every acceptance check of the phase file, with its exact command; `npm run godot:verify` last. When the
   phase added TS-side tools (`scripts/godot/`, `package.json`), also `npm test` and `npm run build` (the TS game must
   stay green).
2. **Update** in the same commit:
   - `docs/godot-port/STATUS.md`: "Now" (current phase = the next one, next prompt), the phase row (`done` or
     `done with open items`, sessions, last commit, what the owner was sent), "Where the last session stopped" (cleared),
     "Parity", "Open issues", "Deviations", the session log; the counts of files and tests ported;
   - `docs/godot-port/FILES.md`: every row ported (`done (<commit>)`), stubs written or replaced, real targets where they
     changed;
   - `godot/CLAUDE.md`: any convention learned on the way;
   - `DECISIONS.md`: an entry for every deviation, new dependency or decision the phase took (newest at the bottom);
   - `docs/BACKLOG.md`: improvements and bugs found, under "After the Godot switch-over";
   - `docs/godot-port/README.md`: only if a mapping or a command changed.
3. **Commit** `Godot port NN: <what>` (the harness adds its trailer; no session links or model names in the text).
4. **Push** `godot-port` first, then the working branch: `git push origin HEAD:godot-port` (a fast-forward), then
   `git push origin HEAD`. If `godot-port` refuses (someone pushed, such as an art import): `git fetch origin godot-port`,
   `git merge origin/godot-port` (the conflict rules of "Start", step 6), `npm run godot:verify`, commit, and push both
   again. Never rebase commits that were pushed, never force-push either branch.
5. **Send the owner** what the phase file lists, with `SendUserFile` (an APK as `attach`, screenshots and sheets as
   `render`), and a short report in plain words: what was ported, what to try on the phone (a short list of actions),
   what is open, any question (with the default the next sessions follow), and the next prompt to paste.

## Never

- Edit `src/` (the TS reference) except by merging TS changes as in "Start", step 6.
- Change gameplay, story, text, tuning, maps or art during the port.
- Port a maths library or chase an ulp: `JsMath` wraps Godot's transcendental functions and the checks allow a few ulps
  (README, D8, and section 6). A difference beyond the tolerance is a port bug; one inside it is not.
- Commit `godot/art/` (copied art), `godot/.godot/`, `build/` or anything secret (the port's debug keystore is not a
  secret: README, D10).
- Run two port sessions at once, run an art import while a port session runs, rebase pushed commits, or force-push.
