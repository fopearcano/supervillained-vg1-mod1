# Baselines of the Godot locks

What the Godot game does and shows at a given commit, recorded by `npm run godot:lock -- record` in Godot's
deterministic harness (the runners of `godot/src/automation/`). They are the TS locks of `docs/baselines/`
(`scripts/lock.mjs`, `docs/baselines/README.md`) made for the Godot game in phase 15 of the port: from now on a Godot
change that must not change behaviour (a speed-up, a tidy-up, a refactor) is checked against them, as the TS
restructure was checked against `docs/baselines/`. `npm run godot:lock -- check` compares a fresh run with these files.

| File | Lock | What it is |
|---|---|---|
| `playtest-first.md`, `playtest-random.md` | playtest | `npm run godot:playtest` with skill 0.7, ending knight, seed 1; choices "first" and "random" (the TS lock's two runs) |
| `save-first.json`, `save-random.json` | save | the saved data (campaign, settings, records) at the end of those two runs |
| `captures.json` and `*.png` | pixels | one stepped capture per shot of the lock list (`godot/src/automation/captures.gd`, `scripts/lockCaptures.mjs` recipe for recipe), hashed (SHA-256 of the PNG), with the Math.random draws up to the shot |
| `renderer.txt` | pixels | the renderer the captures were drawn with (Godot's "OpenGL API ... Using Device ..." line) |

Recorded at the commit named in the last line of this file.

## Using them

```bash
npm run godot:lock -- check                       # all three locks (about 15 min: the two playtests side by side, then the captures)
npm run godot:lock -- check pixels                # the captures only (about 3 min, two at a time: SV_LOCK_JOBS)
npm run godot:lock -- check pixels --only title,glossary   # some shots, or some captures by their id (gz-flow)
npm run godot:lock -- check playtest save         # the two whole-campaign playtests
npm run godot:lock -- prove                       # everything twice, the two runs compared with each other
npm run godot:lock -- record pixels --only story-7.1      # record some captures again (and say why, below)
```

A failed check names each file that differs and the folder of the new run, so the PNGs can be compared by eye
(`python3 -I scripts/godot/side_by_side.py` puts a Godot capture next to its TS one; two Godot PNGs can be compared
the same way by hand). A difference is a change of behaviour: find it, or, if the change is wanted, record the
baselines again at the new commit and write why below.

`npm run godot:lock -- prove` runs everything twice and compares the two runs with each other (not with these files):
it checks the harness itself. It must pass before any baseline means anything.

## Rules

- **Same machine kind.** The captures come from Godot 4.8's Compatibility renderer (OpenGL 3) under Xvfb, drawn on the
  CPU by Mesa's llvmpipe (`renderer.txt`). Another Mesa, LLVM or CPU can round a few pixels differently: there, run
  `prove`, then `record pixels` at the same commit before any `check` (`check` prints a NOTE when the renderer differs).
  The playtest and save locks do not depend on the renderer; they use the platform's C library for the transcendental
  functions (`JsMath`: README of the port, D8), so another libm could move a value across a boundary in rare cases:
  record again there too if `prove` passes and `check` does not.
- **Load does not change the output** (every run is stepped: a slow machine only takes longer), but a run that passes
  its time limit fails (a playtest 1,800 s, a capture 300 s): run again on a quieter machine.
- **Never edit `godot/` while a lock runs** (each Godot run reads the scripts when it starts).
- **A recipe is part of its baseline.** Changing a step count, a batch or an input of a recipe (`captures.gd`, the
  `recipe_*` methods of `godot/src/automation/screens.gd`) changes its shots: record them again at the same commit
  (`npm run godot:lock -- record pixels --only <id>`), never together with a change of the game.
- **What the harness fixes:** Math.random is `SvRandom` seeded with 1 (mulberry32), seeded again where a recipe stands
  for a page the TS opens (`?skip=game`, `?story=`); the clock is fixed (`Runner.FIXED_NOW`, 1 January 2026, 12:00 UTC:
  the campaign's `savedAt`); the loop is stopped and time moves only by the runner's steps (`sv_step`, batches of at
  most 60 steps, each followed by one render, as the TS harness's `__sv.step`); a shot renders with `sv_step(0)`, which
  moves no clock (not even the render's own), so a shot taken or left out by `--only` changes nothing later; the render
  clocks move once per batch, so a recipe's batch sizes are part of its baseline; audio is locked (`AudioEngine.locked`:
  nothing plays, no audio clock); the window is 400 x 860 (`--resolution`, `--size`), a touch screen
  (`Display.touch_override`); every run starts on an empty storage of its own (`user://automation/<runner>/storage/`
  under an `XDG_DATA_HOME` of its own, so runs side by side never meet); `--fixed-fps 60`.
- **The draws are the TS's too.** Every capture is taken on the TS lock's page (`ScreensRunner._lock_page`), where its
  Math.random draws must equal `docs/baselines/captures.json`'s: a recipe that reached its shot at another count fails.
  So each Godot capture shows the TS lock's moment, and the playtests and saves equal the TS's baselines byte for byte
  (phase 14; checked again when these were recorded, below).
- **The owner's eye.** The pixels were recorded before the owner saw the side-by-side sheets (`docs/screens-godot/
  compare/`, phase 15). Screens he finds wrong are fixed by a later session, which records those captures again
  (`record pixels --only <ids>`) and writes why here.

## History

- **First record (phase 15, 2026-12-18).** Run A of `npm run godot:lock -- prove` (21.5 min; its run B byte-identical
  to it: the two playtests, the two saves and all 51 captures), on the game's code as phase 14 left it (no game file
  changed since `da416b0`; the lock's tools at `6396bf1`). The two playtest reports and the two saves are byte-identical
  to the TS's baselines (`docs/baselines/playtest-*.md`, `save-*.json`): 36 sub-levels, ending KNIGHT, 579,561 and
  582,175 Math.random draws, 36.3 and 36.1 min of game time. Every capture's draw count equals the TS lock's
  (`docs/baselines/captures.json`); the pixels are Godot's (side by side with the TS's in `docs/screens-godot/compare/`).
  `gz-walk-art-new` is the capture phase 15 added to the port (`recipe_gz_art_new`): 634 draws, as the TS's.

Recorded at `6396bf1`.
