# Baselines of the locks

What the game does and shows at a given commit, recorded by `npm run lock -- record` (`scripts/godot/lock.mjs`) in
Godot's deterministic harness (the runners of `godot/src/automation/`). A change that must not change behaviour (a
speed-up, a tidy-up, a refactor) is checked against them: `npm run lock -- check` compares a fresh run with these
files. They were made in phase 15 of the port as the Godot twin of the TypeScript game's locks (its `scripts/lock.mjs`
and its own `docs/baselines/`, kept under the tag `web-ts-final`), and moved here from `docs/baselines-godot/` at the
switch-over (port phase 18), when they took the TypeScript game's place.

| File | Lock | What it is |
|---|---|---|
| `playtest-first.md`, `playtest-random.md` | playtest | `npm run playtest` with skill 0.7, ending knight, seed 1; choices "first" and "random" (the TypeScript game's lock's two runs) |
| `save-first.json`, `save-random.json` | save | the saved data (campaign, settings, records) at the end of those two runs |
| `captures.json` and `*.png` | pixels | one stepped capture per shot of the lock list (`godot/src/automation/captures.gd`, made recipe for recipe from the TypeScript game's `scripts/lockCaptures.mjs`), hashed (SHA-256 of the PNG), with the Math.random draws (`SvRandom`) up to the shot |
| `renderer.txt` | pixels | the renderer the captures were drawn with (Godot's "OpenGL API ... Using Device ..." line) |

Recorded at the commit named in the last line of this file.

## Using them

```bash
npm run lock -- check                       # all three locks (7 to 15 min by the load: the captures, then the two playtests side by side)
npm run lock -- check pixels                # the captures only (about 3 min, two at a time: SV_LOCK_JOBS)
npm run lock -- check pixels --only title,glossary   # some shots, or some captures by their id (gz-flow)
npm run lock -- check playtest save         # the two whole-campaign playtests
npm run lock -- prove                       # everything twice, the two runs compared with each other
npm run lock -- record pixels --only story-7.1      # record some captures again (and say why, below)
```

A failed check names each file that differs and the folder of the new run, so the PNGs can be compared by eye with
the ones here. A difference is a change of behaviour: find it, or, if the change is wanted, record the baselines again
at the new commit and write why below.

One playtest by hand, compared with its baseline at the level of outcomes (not byte for byte):
`npm run playtest -- --skill=0.7 --ending=knight --choice=first --seed=1 --out=build/PLAYTEST-1.md`, then
`npm run compare-playtest -- build/PLAYTEST-1.md docs/baselines/playtest-first.md` (`--save=<file>` and
`npm run compare-save -- <file> docs/baselines/save-first.json` for the save).

`npm run lock -- prove` runs everything twice and compares the two runs with each other (not with these files): it
checks the harness itself. It must pass before any baseline means anything.

## Rules

- **Same machine kind.** The captures come from Godot 4.8's Compatibility renderer (OpenGL 3) under Xvfb, drawn on the
  CPU by Mesa's llvmpipe (`renderer.txt`). Another Mesa, LLVM or CPU can round a few pixels differently: there, run
  `prove`, then `record pixels` at the same commit before any `check` (`check` prints a NOTE when the renderer differs).
  The playtest and save locks do not depend on the renderer; they use the platform's C library for the transcendental
  functions (`JsMath`: `docs/godot-port/README.md`, D8), so another libm could move a value across a boundary in rare
  cases: record again there too if `prove` passes and `check` does not.
- **Load does not change the output** (every run is stepped: a slow machine only takes longer), but a run that passes
  its time limit fails (a playtest 1,800 s, a capture 300 s): run again on a quieter machine.
- **Never edit `godot/` while a lock runs** (each Godot run reads the scripts when it starts).
- **A recipe is part of its baseline.** Changing a step count, a batch or an input of a recipe (`captures.gd`, the
  `recipe_*` methods of `godot/src/automation/screens.gd`) changes its shots: record them again at the same commit
  (`npm run lock -- record pixels --only <id>`), never together with a change of the game.
- **What the harness fixes:** Math.random is `SvRandom` seeded with 1 (mulberry32), seeded again where a recipe stands
  for a page the TypeScript game opened (`?skip=game`, `?story=`); the clock is fixed (`Runner.FIXED_NOW`, 1 January
  2026, 12:00 UTC: the campaign's `savedAt`); the loop is stopped and time moves only by the runner's steps (`sv_step`,
  batches of at most 60 steps, each followed by one render, as the TypeScript game's harness stepped with
  `__sv.step`); a shot renders with `sv_step(0)`, which moves no clock (not even the render's own), so a shot taken or
  left out by `--only` changes nothing later; the render clocks move once per batch, so a recipe's batch sizes are
  part of its baseline; audio is locked (`AudioEngine.locked`: nothing plays, no audio clock); the window is 400 x 860
  (`--resolution`, `--size`), a touch screen (`Display.touch_override`); every run starts on an empty storage of its
  own (`user://automation/<runner>/storage/` under an `XDG_DATA_HOME` of its own, so runs side by side never meet);
  `--fixed-fps 60`.
- **The draws are recorded too.** Every capture is taken on the lock's page (`ScreensRunner._lock_page`), and its
  Math.random draws up to the shot are in `captures.json`: the screens runner prints the lock's count beside its own,
  with DIFFERENT when they differ, and `check` fails a capture whose draws changed. During the port these counts were
  the TypeScript game's, so each capture showed the TypeScript lock's moment, and the playtests and saves equalled the
  TypeScript game's baselines byte for byte (phase 14; checked again when these were recorded, below).
- **The owner's eye.** The pixels were recorded before the owner saw the side-by-side sheets of the port (phase 15;
  the sheets are under the tag `web-ts-final`). Screens he finds wrong are fixed by a later session, which records
  those captures again (`record pixels --only <ids>`) and writes why here.

## History

- **First record (phase 15, 2026-12-18).** Run A of the locks' `prove` (21.5 min; its run B byte-identical to it: the
  two playtests, the two saves and all 51 captures), on the game's code as phase 14 left it (no game file changed since
  `da416b0`; the lock's tools at `6396bf1`). The two playtest reports and the two saves are byte-identical to the
  TypeScript game's baselines (its `docs/baselines/playtest-*.md`, `save-*.json`, under the tag): 36 sub-levels, ending
  KNIGHT, 579,561 and 582,175 Math.random draws, 36.3 and 36.1 min of game time. Every capture's draw count equals the
  TypeScript lock's (its `captures.json`); the pixels are Godot's (side by side with the TypeScript game's in
  `docs/screens-godot/compare/`, under the tag). `gz-walk-art-new` is the capture phase 15 added to the port
  (`recipe_gz_art_new`): 634 draws, as the TypeScript game's.
- **The switch-over (port phase 18).** Moved from `docs/baselines-godot/` to `docs/baselines/` (the TypeScript game's
  baselines are under the tag `web-ts-final`); the recorded files unchanged.
- **Scene 1.3 became the bowl pilot (SV-Bowl prompt 01, 2026-12-19).** `playtest-first.md`, `playtest-random.md`,
  `save-first.json` and `save-random.json` were recorded again (`npm run lock -- record playtest`); the 51 captures are
  unchanged (`check pixels` held: no capture shows 1.3). Why they moved, all from the one scene: (1) 1.3 no longer asks
  the paw question on the ordinary path (it is an optional exchange for a deliberate return to the pug), so the autopilot
  no longer takes it: `pawOffered` and its 3 Supervillained are gone from both saves, and every later Supervillained in the
  report is 3 higher (the dream's cap at 99 is reached at 7.8); (2) the scene's Math.random draws changed (its walks, the
  prank, the Treat arcs laid with the stage), and every scene after it draws from a shifted global stream, so their
  forage, restarts and a ladder outcome (5.2 won, not won rough) differ a little; (3) 1.3 itself: 10 s (walk 10) against
  22 s (walk 16): the old walk included about 7 s of the old pilot standing in the hedge gap (the pilot is fixed), and
  the 8 say lines, the ask and the two cards (about 100 words) are gone, so the autopilot's 1.3 now eats 10 Treats of the
  arcs. Game time 36.5 min against 36.3; 36 sub-levels, ending KNIGHT, no page error. The fixtures re-recorded for it
  (`tests/fixtures/campaign/{skeleton,text}/1.3.json`, `literals/ch1.json`'s 1.3 part) were written by
  `npm run record-chapters`; `test_ch1_hooks.gd` retires the TS-recorded "1.3-lane" case (its fixture is untouched) in
  favour of `test_bowl_pilot.gd`. DECISIONS.md, "The bowl pilot".

Recorded at `6396bf1`, and again for `playtest` and `save` for the bowl pilot (see the last entry above: the commit
that carries it).
- **Scenes 1.0, 1.1, 1.2, 1.4 and 1.5 were rewritten (SV-Bowl prompt 02, 2026-12-19).** `playtest-first.md`, `playtest-random.md`,
  `save-first.json` and `save-random.json` were recorded again (`npm run lock -- record playtest`). The pixels were **not**: `check
  pixels` holds for 44 of the 51 captures and fails for seven, all from this batch's visible copy and Treats: `gz-card` (1.0's story
  entry card is one cue now), `story-1.1-visor` and `story-1.1-walking` (the objective WALK TO THE IVY GATE. KEEP YOUR HEAD UP. and the
  lawn's Treats are in the frame), `story-pause` and `story-pause-resumed` (1.2's pause over the dark-corner walk: its objective copy),
  `story-snap` and `story-professor` (1.5: Math.random draws 378 -> 366 and 602 -> 590, the lines and the HOME card that are gone;
  the snap's pixels too). They are recorded again only on the owner's OK and apart from the game change (`npm run lock -- record
  pixels --only gz-card,story-1.1-visor,story-1.1-walking,story-pause,story-pause-resumed,story-snap,story-professor`). Why the playtests moved:
  (1) 1.1, 1.2 and 1.4 lose their cards and lines (about 170 words of forced reading) and 1.1 and 1.2 lay Treat arcs, so the autopilot
  eats 10 Treats in 1.1 (0) and 11 in 1.2 (5): level 1 is 63 s against 65 and its action time 34 s against 30; (2) the Treats it
  eats carry digestion into 1.3, where it now squats once (1.3 is 15 s, walk 15, against 10): the scene itself is unchanged; (3)
  every scene after draws from a shifted stream, so levels 2 to 8 move by -11 to +4 s, a kit piece more is found (9/12, "pennon") and the
  save gains it; game time 36.1 min against 36.5, no page error, ending KNIGHT. The chapter fixtures it needed were written by `npm run
  record-chapters` (`--meta=1.0` is new); `test_ch1_hooks.gd` keeps all its TS-recorded cases with named, deliberate differences.
  DECISIONS.md, "The park and the neighbourhood".
- **The seven captures of prompt 02 recorded (SV-Bowl, 2026-12-19, the owner's OK, a commit of its own).** `npm run lock -- record
  pixels --only gz-card,story-1.1-visor,story-1.1-walking,story-pause,story-pause-resumed,story-snap,story-professor`, run on the
  commit that rewrote 1.0, 1.1, 1.2, 1.4 and 1.5 and on nothing else: the new 1.0 entry card, the objectives WALK TO THE IVY GATE.
  KEEP YOUR HEAD UP. and DARK CORNER. WALK WITHOUT STOPPING OR CHARGING., the lawn's Treats, and 1.5 without its HOME card (draws
  378 -> 366 and 602 -> 590). `story-professor.png` is byte-identical; only its draw count moved. `check pixels` holds for all 51.
- **Scenes 2.1, 2.2 and 2.3 were rewritten (SV-Bowl prompt 03, 2026-12-19).** `playtest-first.md`, `playtest-random.md`, `save-first.json` and `save-random.json` were
  recorded again (`npm run lock -- record playtest`). The pixels were **not**: `check pixels` holds for 49 of the 51 captures and fails for two, both from this
  batch's visible copy: `story-2.1-helm` (the objective copy and the Treats on the plain; draws 396 -> 372) and `story-2.3-second-pickup` (GET THE SWORD, BELT AND
  SHIELD.; draws 559 -> 535). They are recorded again only on the owner's OK and apart from the game change (`npm run lock -- record pixels --only
  story-2.1-helm,story-2.3-second-pickup`). Why the playtests moved: 2.1 loses its cards (about 50 words of forced reading) and lays twenty Treats on the bends (the
  autopilot eats 23, was 13, and walks 19 s from 17); 2.2 loses about 190 words, its alms lie in pockets round the field and the Treats run outside the ring (80 s of
  walking from 77); 2.3 loses about 250 words and three Treats lead the first part of the bottom road (the walk is as before); every scene after draws from a shifted
  stream, so levels 3 to 8 move by -8 to +6 s, level 2's action time is 266 s against 256, the 2.3 spurs are not scented in the "first" run (kit 8/12 against 9/12) and
  game time is 36.2 min against 36.1, no page error, ending KNIGHT. The chapter fixtures it needed were written by `npm run record-chapters` (`--head` is new).
  DECISIONS.md, "The vow and the armour".
- **The two captures of prompt 03 recorded (SV-Bowl, 2026-12-20, the owner's OK, a commit of its own).** `npm run lock -- record pixels --only
  story-2.1-helm,story-2.3-second-pickup`, run on the commit that rewrote 2.1, 2.2 and 2.3 and on nothing else: the objective WALK TO THE GATE.
  KEEP YOUR HEAD UP. with the Treats on 2.1's plain (draws 396 -> 372), and GET THE SWORD, BELT AND SHIELD. (559 -> 535). `check pixels` holds for all 51.
- **Venice and the debt: 3.1 to 3.4 (SV-Bowl prompt 04, 2026-12-20; the owner's kit, not yet seen).** The two playtests and their saves recorded again (`npm run lock -- record playtest`),
  on the commit that rewrote 3.1, 3.2, 3.3 and 3.4 and on nothing else. The pixels were **not**: `check pixels` holds for 48 of the 51 captures and fails for three, all from the one
  scene's visible copy: `story-3.4`, `story-3.4-new` and `story-3.4-globe` (the first frame of the food walk: the objective BRING THE BOATS' FOOD TO THE TENTS. and Pierre's order as a
  notice; draws 252 -> 204). They are recorded again only on the owner's OK and apart from the game change (`npm run lock -- record pixels --only
  story-3.4,story-3.4-new,story-3.4-globe`). Why the playtests moved: 3.1 loses Pierre's speech and the book tutorial and lays eight Treats on the quay (the autopilot eats three; its walk
  is as before, 57 s); 3.2 loses about 190 words, the island dogs' card and Pierre's speeches and lays eighteen Treats on the roads round the pug's pitch (walk 119 s from 107: the lure
  of the Treats, not a longer layout; a layout of the fares by camps was shorter and is not kept); 3.3 loses a notice and about 40 words; 3.4 loses its opening recap and the landing card, one Treat arc
  on the south road shortens the autopilot's walk by 2 s, and two stealth walks clear their way of Treats; every scene after draws from a shifted stream, so levels 2 and 4 to 8 move by -2 to
  +5 s, level 3's action time is 252 s against 242, game time 36.3 min against 36.2, no page error, ending KNIGHT. The chapter fixtures it needed were written by `npm run record-chapters`
  (`--head`). DECISIONS.md, "Venice and the debt".
- **The three captures of prompt 04 recorded (SV-Bowl, 2026-12-20, the owner's OK, a commit of its own).** `npm run lock -- record pixels --only story-3.4,story-3.4-new,story-3.4-globe`, run on
  the commit that rewrote 3.1 to 3.4 and on nothing else: the food walk's first frame with the objective BRING THE BOATS' FOOD TO THE TENTS. and Pierre's notice (draws 252 -> 204).
  `check pixels` holds for all 51.
- **The sea: 4.1 to 4.3 (SV-Bowl prompt 05, 2026-12-20; the owner's kit, not yet seen).** The two playtests and their saves recorded again (`npm run lock -- record playtest`), on the commit
  that rewrote 4.1, 4.2 and 4.3 and on nothing else. The pixels were **not**: `check pixels` holds for 50 of the 51 captures and fails for one, from the one scene's visible copy:
  `story-4.1` (the first frame of the quays' walk: the objective BISCUIT, WATER AND ROPE TO THE GALLEYS.; draws 252 -> 204). It is recorded again only on the owner's OK and apart from the
  game change (`npm run lock -- record pixels --only story-4.1`). Why the playtests moved: 4.1 loses two cards, Watson's two long lines and the sail card, lays sixteen reserved Treats in two
  sweeps round Jack's plaza and its seven water skins in the south square (walk 136 s from 133; 29 Treats eaten from 50); 4.2 gains Watson aboard, the bucket's slide and the third horse's card
  (14 s from 12); 4.3 loses about 90 words and the squall's two speeches, its four men stand along the deck (walk 66 s from 65) and its planks hold Treats; every scene after draws from a shifted
  stream, so levels 5 to 8 move by -6 to +0 s (level 7 -4 s, level 8 -2 s), level 4's action time is 242 s against 237, game time 36.1 min against 36.3, no page error, ending KNIGHT. **The whole
  game is 0.2 min shorter by the autopilot's clock** (level 4 is 4 s longer; the rest is the shifted random stream, not a change of play): QA.md step 5 applies if a human run confirms it.
  The chapter fixtures it needed were written by `npm run record-chapters` (`--head`). DECISIONS.md, "The sea".
- **The capture of prompt 05 recorded (SV-Bowl, 2026-12-20, the owner's OK, a commit of its own).** `npm run lock -- record pixels --only story-4.1`, run on the commit that rewrote 4.1 to 4.3
  and on nothing else: the quays walk's first frame with the objective BISCUIT, WATER AND ROPE TO THE GALLEYS. (draws 252 -> 204). `check pixels` holds for all 51.
- **Zara: 5.1 to 5.5 (SV-Bowl prompt 06, 2026-12-20; the owner's kit, not yet seen).** The two playtests and their saves recorded again (`npm run lock -- record playtest`), on the commit that
  rewrote 5.1 to 5.5 and on nothing else. **The pixels hold: `check pixels` is identical for all 51 captures** (`story-5.4` shows the letter table, the envoy's line skipped: no capture moved). Why
  the playtests moved: 5.1 loses the narrator's two lines and sets the marshal walking across the quay, with seven reserved Treats along the camp's edge (walk 14 s from 11; 16 Treats eaten from
  11); 5.2 loses the pile's card, the field's two cards and three lines, lays its 24 needed bolts beyond the pug's range with two in his yard and four in each of the hounds' corners, and its roads
  with ten reserved Treats (walk 91 s from 81; 37 Treats eaten from 20); 5.3's three claims are walked to and heard whichever is last (the walk's last card is held one update), the dawn's six
  crosses lie along two avenues in the north-east, a line of Treats goes round the square (walk 130 s from 159, 46 Treats eaten from 63: **the one real loss, 29 s**; 142 s from 159 in the random policy); 5.4 loses its briefing line and
  gains the envoy's shorter reactions; 5.5 begins with the sail in his mouth and loses its winter-camp card. Level 5's action time is 273 s against 289 (whole level 292 s from 312); levels 6 to 8
  move on the shifted stream (first policy: level 6 +0 s, level 7 +2 s, level 8 +9 s; random policy: level 5 action 284 s from 288, level 6 +9 s, level 7 -29 s); game time 36.0 min against 36.1
  (first policy) and 35.7 against 36.2 (random policy); no page error, ending
  KNIGHT. **The whole game is 0.1 to 0.5 min shorter by the autopilot's clock, level 5's own walking 16 s shorter** (the dawn's errand: five layouts of the crosses were tried, none longer than the
  baseline's uniform scatter in the armed state a whole run has; QA.md step 5 applies if a human run confirms it). The chapter fixtures it needed were written by `npm run record-chapters` (`--head`).
  DECISIONS.md, "Zara".
- **The winter camp: 6.1 to 6.3 (SV-Bowl prompt 07, 2026-12-20; the owner's kit, not yet seen).** The two playtests and their saves recorded again (`npm run lock -- record playtest`), on the commit that
  rewrote 6.1 to 6.3 and on nothing else. **Two pixel captures differ by design and are not recorded** (a game change never goes with its pixels): `story-6.2` (the first walk's objective ends in a full stop, the first
  rumour is at the cook's feet beside the start instead of far in the west, Math.random draws 182 -> 170) and `story-6.3` (the walk's objective, DISSENTERS' CAMP.); the other 49 hold. Why the playtests moved: 6.1 loses the
  winter card and the narrator's three lines, opens on Pierre's order as a notice, lays two loaves in the pug's yard and the roads and a cluster by a hound with reserved Treats, carries the half loaf, walks round the tents
  (the last card is heard), settles before Aleaume's two shorter lines and the choice, and the dice send him off in a hold (first policy: walk 145 s from 149, 81 Treats eaten from 76; random policy: walk 143 s from 152,
  **the one real loss: 4 s and 9 s**); 6.2 starts at the cook's feet, loses his second telling, lays eight Treats round the tents and hears the council tent's card (walk 26 s from 25; 18 Treats eaten from 10); 6.3 loses its
  loading cards and lines, reads the shorter kneeling card and lays two arcs of Treats between the springs and the ovens (walk 83 s from 79 in the first policy, 85 s from 86 in the random one). Level 6's action time is 265 s
  against 263 (first policy; whole level 282 s from 283) and 266 s against 271 (random policy); levels 7 and 8 move on the shifted stream (first policy: level 7 +0 s, level 8 -10 s; random policy: level 7 +31 s, level 8
  +5 s, 7.9 on another random draw); game time 35.8 min against 36.0 (first policy) and 36.2 against 35.7 (random policy); no page error, ending KNIGHT. **The three scenes' reading fell by 3.9 s and 266 words**; the
  walking is 14.0 s longer on a fresh campaign and 6.0 s longer armed, but in the whole-run playtests 6.1's errand is shorter (QA.md step 5 applies if a human run confirms it). The chapter fixtures it needed were
  written by `npm run record-chapters` (`--head`). DECISIONS.md, "The winter camp".
- **Pierre and the city: 7.1 to 7.3 (SV-Bowl prompt 08, 2026-12-20; the owner's kit, not yet seen).** The two playtests and their saves recorded again (`npm run lock -- record playtest`), on the commit that
  rewrote 7.1 to 7.3 and on nothing else. **One pixel capture differs by design and is not recorded** (a game change never goes with its pixels): `story-7.1` (the walk's objective, LOOK AT WALLS, ROOFS AND DOMES., and the Treats lying
  elsewhere on the quay, Math.random draws 183 -> 171); the other 50 hold. Why the playtests moved: 7.1 opens on its walk, lays two arcs of Treats from the walls to the domes, hears the last marvel's card and loses the
  Niketas digressions and the two cards (walk 17 s from 19 in both policies); 7.2 loses the towers' caption and the Doge's long order, lays two ways back to the camp (walk 34 s from 33; one hit in the stand where
  the baseline had none); 7.3 loses the housings card and the shouting recap, the opposing line turns back during the halt and the scene waits a second before the card (walk 36 s, as before). Level 7's action time is
  410 s against 412 (first policy; whole level 461 s from 465) and 410 s against 411 (random policy; 462 s from 465); level 8 moves on the shifted stream (first policy +3 s, random -7 s); game time 35.8 min against
  35.8 (first policy) and 36.0 against 36.2 (random policy); no page error, ending KNIGHT. **The three scenes' reading fell by 3.4 s and 173 words; their walking is 3.8 s shorter on a fresh campaign and 1.3 s
  longer armed (7.1 is 1.3 s shorter in both)** (QA.md step 5 applies if a human run confirms it). The chapter fixtures it needed were written by `npm run record-chapters`. DECISIONS.md, "Pierre and the city".
- **`story-7.1` recorded (SV-Bowl prompt 08, 2026-12-20; the owner's OK).** `npm run lock -- record pixels --only story-7.1`, on the commit that rewrote 7.1 to 7.3 (`92dbe87`) and on nothing else: the capture shows the walk's new objective (LOOK AT WALLS, ROOFS AND DOMES.) and the Treats laid elsewhere on the quay (Math.random draws 183 -> 171). The other 50 captures were untouched. DECISIONS.md, "Pierre and the city".
- **The courtyard and the fire: 7.4 to 7.6 (SV-Bowl prompt 09, 2026-12-20; the owner's kit, not yet seen).** The two playtests and their saves recorded again (`npm run lock -- record playtest`), on the commit that rewrote 7.4 to 7.6 and on nothing
  else. **Two pixel captures differ by design and are not recorded** (a game change never goes with its pixels): `story-7.5` (the chests' objective, CARRY ALEXIOS IV'S FIRST PAYMENT OUT OF THE PALACE., and the Treats lying elsewhere, Math.random
  draws 183 -> 171) and `story-7.5-fog` (the escort's objective, LEAD HER BACK TO THE COURTYARD., shorter; draws 305 -> 296); the other 49 hold. Why the playtests moved: 7.4 lays 48 reserved Treat points as lines on the ways to the courtyard
  and the sights (the autopilot eats 83 for 56 and walks 57 s for 53) and its household and pilgrims are actors that each draw once, which shifts the global stream; 7.5's chests walk is 2 s shorter and its escort the same (walk 9 s from 11); 7.6
  lays no Treats and loses its briefing (walk 9 s from 10). Level 7's action time is 412 s against 410 in both policies (whole level 461 s, as before, 461 s from 462 random); level 8 moves on the shifted stream (+2 s first, +3 s random); game
  time 35.8 min as before (first policy) and 36.1 against 36.0 (random policy); no page error, ending KNIGHT. **The three scenes' reading fell by 2.2 s and 135 words; their walking is 73.3 s against 73.2 on a fresh campaign (the same armed)**
  (QA.md step 5 applies if a human run confirms it). The chapter fixtures it needed were written by `npm run record-chapters`. DECISIONS.md, "The courtyard and the fire".
- **`story-7.5` and `story-7.5-fog` recorded (SV-Bowl prompt 09, 2026-12-21; the owner's OK).** `npm run lock -- record pixels --only story-7.5,story-7.5-fog`, on the commit that rewrote 7.4 to 7.6 (`ab3aaa7`) and on nothing else: the captures show the chests' new objective (CARRY ALEXIOS IV'S FIRST PAYMENT OUT OF THE PALACE.) and the escort's shorter one (LEAD HER BACK TO THE COURTYARD.), and the Treats laid elsewhere (Math.random draws 183 -> 171 and 305 -> 296). The other 49 captures were untouched. DECISIONS.md, "The courtyard and the fire".
- **The breach and the oath: 7.7 and 7.8 (SV-Bowl prompt 10, 2026-12-21; the owner's kit, not yet seen).** The two playtests and their saves recorded again (`npm run lock -- record playtest`), on the commit that rewrote 7.7 and 7.8 and on
  nothing else. **No pixel capture differs: none of the 51 shows 7.7 or 7.8 and all 51 hold.** Why the playtests moved: 7.7 lays no Treat on its three walks (a quiet scene: the autopilot ate one), loses the SUNDAY card, the ship's card and the shorter
  cards' words (whole 37 s from 40, walk 3 from 4, games 26 from 27); 7.8 clears the look's Treats near the call at the page turn and keeps its look (36 eaten) and its 16 s clock (38 s from 37). Level 7's action time is 411 s against 412 in both
  policies (whole level 459 s from 461 first, 460 s from 461 random); level 8 moves on the shifted stream (first +0 s, random +8 s, 8.4 on another random draw); game time 35.8 min as before (first) and 36.2 against 36.1 (random); no page error,
  ending KNIGHT. **The two scenes' reading fell by 0.9 s and 198 words; their walking and games together are 0.5 s longer (7.7 walk 0.6 s shorter, games 1.1 s longer)** (QA.md step 5 applies if a human run confirms it). The chapter fixtures it
  needed were written by `npm run record-chapters`. DECISIONS.md, "The breach and the oath".
- **The lamp and the common pile: 7.9 (SV-Bowl prompt 11, 2026-12-21; the owner's kit, not yet seen).** The two playtests and their saves recorded again (`npm run lock -- record playtest`), on the commit that rewrote 7.9 and on nothing
  else. **No pixel capture differs: none of the 51 shows 7.9 and all 51 hold.** Why the playtests moved: 7.9 places the household's woman in the lamp's street (an actor: one draw of the global stream), holds the lamp's and the pedestal walk's
  last cards (they were cut off), lays 15 of the burned quarter's own Treats in lines on the ways out (the autopilot eats 73 for 79 there and walks 174 s for 175), says the crowned Bagnaskiz's taunt as a popup (his first toll waits 2.5 s after
  it; on the autopilot's route he is routed before any toll) and loses the burned quarter's card and Aleaume's four speeches. Level 7's action time is 411 s as before in both policies (whole level 456 s from 459 first, 457 s from 460 random);
  level 8 moves on the shifted stream (first −3 s, random −8 s); game time 35.7 min against 35.8 (first) and 36.0 against 36.2 (random); no page error, ending KNIGHT; the saves differ only in the belly's counts and the play time. **The scene's
  reading fell by 2.8 s and 216 words at Supervillained 90 (11.4 s, 417 words -> 8.6 s, 201); its walking is 164.7 s against 160.3 unarmed and 170.7 against 171.1 armed (the autopilot's split)** (QA.md step 5 applies if a human run confirms
  a shortfall). The chapter fixtures it needed were written by `npm run record-chapters`. DECISIONS.md, "The lamp and the common pile".
- **The homecoming: 8.1-8.4 (SV-Bowl prompt 12, 2026-12-21; the owner's kit, not yet seen).** The two playtests and their saves recorded again (`npm run lock -- record playtest`), on the commit that rewrote level 8 and on nothing
  else. Why they moved: 8.1's cut lines and cards; 8.3 staged as 1.3 left the lawn and played through (the approach ends when the pug has stepped aside; DRINK beside the bowl); 8.4's twelve treats on two forks (22 scattered by the seed)
  and the next dog's drink before CUT. Only level 8's rows differ (1.0-7.9 identical): its action time 222 s against 215 (first) and 226 s against 217 (random); game time 35.7 min (first) and 36.0 min (random) as before; draws
  576,923 -> 580,637 (first) and 582,570 -> 585,227 (random); no page error, ending KNIGHT; the saves differ only in the belly's counts and the play time. **One pixel capture differs on purpose, `story-8.1` (8.1's shorter
  objective, GET THE DREAM SCRAPS BEFORE THE STRAYS.; draws 232 -> 208): NOT recorded with the game change; it waits for the owner's OK (`npm run lock -- record pixels --only story-8.1`, a commit of its own).** The chapter
  fixtures it needed were written by `npm run record-chapters`. DECISIONS.md, "The homecoming".
- **`story-8.1` recorded (SV-Bowl prompt 12, 2026-12-21; the owner's OK).** `npm run lock -- record pixels --only story-8.1`, on the commit that rewrote 8.1 to 8.4 (`4ba0538`) and on nothing else: the capture shows 8.1's shorter
  objective (GET THE DREAM SCRAPS BEFORE THE STRAYS.; Math.random draws 232 -> 208). The other 50 captures were untouched. DECISIONS.md, "The homecoming".
- **SV-Bowl prompt 13 (the framing, `f00a04f`), 2026-12-21.** `npm run lock -- check`: both playtests and their saves identical (the autopilot never reads the story's cards; no rule moved); **one pixel capture differs on
  purpose, `story-professor`** (level 1's Professor aside, CLARI USUALLY HEARD ABOUT DECISIONS AFTERWARDS.; Math.random draws 590 as before): not recorded with the game change. **Recorded on the owner's OK**
  (`npm run lock -- record pixels --only story-professor`, on `f00a04f` and on nothing else); the other 50 captures were untouched. DECISIONS.md, "The framing".
- **The verification (SV-Bowl prompt 14, 2026-12-21; the owner's kit, not yet seen).** The two playtests and their saves recorded again (`npm run lock -- record playtest`), with the staging repairs of 1.3, 7.8, 8.3 and 8.4 and on
  nothing else. **No pixel capture differs: none of the 51 shows what moved and all 51 hold.** Only level 8's rows differ (1.0-7.9 identical, 7.8 included: the same people, walked and called in the same time): 8.3 holds the drink and the bowl
  back at the rim before the title (7 s from 5; its walk the same 4 s), and 8.1 and 8.4 are played on a shifted random stream (8.1 95 s from 93 first, 90 from 94 random; 8.4 141 s from 139 first). Level 8's action time is 227 s against 222 (first)
  and 223 against 226 (random); game time 35.8 min against 35.7 (first), 36.0 as before (random); draws 580,637 -> 581,377 (first) and 585,227 -> 583,751 (random); no page error, ending KNIGHT; the saves differ only in the belly's
  counts and the play time. The chapter fixtures it needed were written by `npm run record-chapters`. DECISIONS.md, "The verification".
- **The streets that burn: 7.5's way home (2026-12-22; the owner asked for it).** The two playtests and their saves recorded again (`npm run lock -- record playtest`), with the change to 7.5 and on nothing else. Why they moved: the fire closes both
  short streets, so the autopilot leads the woman the long way round: 7.5 25 s from 14 (first; walk 20 from 9) and 27 s from 14 (random; walk 22 from 9), 7 Treats eaten there for 5; everything after it is played on a shifted random stream (7.7-8.4
  within 5 s). Level 7's action time is 421 s against 411 (first) and 422 against 411 (random); level 8's 226 against 227 and 225 against 223; game time 36.0 min against 35.8 and 36.2 against 36.0; draws 581,377 -> 582,081 and 583,751 -> 584,813; no page
  error, ending KNIGHT, every meter as before; the saves differ only in the belly's counts and the play time. **One pixel capture of the 51 differs on purpose, `story-7.5-fog` (the smoke's clear circle shows, where the veil had covered him
  whole): NOT recorded with the game change; it waits for the owner's OK (`npm run lock -- record pixels --only story-7.5-fog`, a commit of its own).** The chapter fixtures it needed were written by `npm run record-chapters`. DECISIONS.md, "The streets that burn".
- **`story-7.5-fog` recorded (2026-12-23; the owner's OK).** `npm run lock -- record pixels --only story-7.5-fog`, on the commit that reworked 7.5 (`343693d5`) and on nothing else: the smoke's clear circle shows him and the woman, where the veil had covered them whole (Math.random draws 296 as before). The other 50 captures were untouched. DECISIONS.md, "The streets that burn".
- **The chests across the palace: 7.5's first walk (2026-12-23; the owner asked for it).** The two playtests and their saves are those of the `npm run lock -- check playtest save` run on this change and on nothing else (its four files, copied: a
  record run writes the same bytes). Why they moved: the three chests lie apart, so 7.5 takes the autopilot 44 s from 25 (first; walk 39 from 20) and 47 s from 27 (random; walk 42 from 22), with 37 Treats eaten there for 7 and one bully barked
  off them; what follows is played on a shifted random stream (7.7-8.4 within 5 s). Level 7's action time is 440 s from 421 (first) and 440 from 422 (random); game time 36.3 min from 36.0 and 36.5 from 36.2; draws 585,657 from 582,081 and 588,462
  from 584,813. No flag, no error, ending KNIGHT, every meter as before; the saves differ only in the belly's counts and the play time. **Two pixel captures of the 51 differ on purpose: `story-7.5` (the chests are no longer round him; the arrow
  to the first) and `story-7.5-fog` (a few pixels of the characters: one random draw fewer). NOT recorded with the game change; they wait for the owner's OK (`npm run lock -- record pixels --only story-7.5,story-7.5-fog`, a commit of its own).** DECISIONS.md, "The chests across the palace".
- **`story-7.5` and `story-7.5-fog` recorded (2026-12-23; the owner's OK).** `npm run lock -- record pixels --only story-7.5,story-7.5-fog`, on the commit that spread the chests (`ab063835`) and on nothing else: the chests no longer round him and the arrow to the nearest (Math.random draws 170 from 171), and a few pixels of the characters in the smoke (295 from 296). The other 49 captures were untouched. DECISIONS.md, "The chests across the palace".
- **The long way out: 7.6 (2026-12-23; the owner asked for it).** The two playtests and their saves are those of the `npm run lock -- check playtest save` run on this change and on nothing else (its four files, copied: a record run writes the same
  bytes). Why they moved: the way out of the throne room goes through the side rooms, past the axe-men, so 7.6 takes the autopilot 22 s from 12 (walk 19 from 9) in both runs, stopped by nobody; the eight men more shift the random stream, so what
  follows is played on other draws (8.1 -5 s and 8.4 -15 s in the first, 7.7 +1, 8.1 -3 and 8.4 -2 in the random one). Level 7's action time is 450 s from 440 (first) and 451 from 440 (random), level 8's 206 from 225 and 220 from 225; game time
  36.1 min from 36.3 and 36.6 from 36.5; draws 578,014 from 585,657 and 589,796 from 588,462. No flag, no error, ending KNIGHT, every meter as before; the saves differ only in the belly's counts and the play time. The 51 pixel captures hold: none
  shows 7.6. DECISIONS.md, "The long way out".
- **Under the banner: 7.2 (2026-12-23; the owner asked for it).** The two playtests and their saves are those of the `npm run lock -- check playtest save` run on this change and on nothing else (its four files, copied: a record run writes the same
  bytes). Why they moved: the Doge stands while the towers' bolts are in the air and the way back goes round by the tents, so 7.2 takes the autopilot 39 s from 37 (walk 36 from 34) in both runs; it stays under the banner and runs the way back, so it eats
  10 Treats there for 19 and no bolt hits it (caught 1, the stand's, as before). The volleys draw on the random stream, so what follows is played on other draws (8.4 +15 s in the first; 7.5 -5 in the random one; every other scene within 2 s). Level 7's
  action time is 449 s from 450 (first) and 451 as before (random), level 8's 220 from 206 and 222 from 220; game time 36.4 min from 36.1 and 36.7 from 36.6; draws 584,372 from 578,014 and 589,191 from 589,796. No flag, no error, ending KNIGHT, every
  meter as before; the saves differ only in the belly's counts and the play time. The 51 pixel captures hold: none shows 7.2. DECISIONS.md, "Under the banner".
- **The columns take a step: 2.1 (2026-12-23; the owner asked for it).** The two playtests and their saves are those of the `npm run lock -- check playtest save` run on this change and on nothing else (its four files, copied: a record run writes the same
  bytes). Why they moved: 2.1 has two ways to the gate. The first run keeps to the road (21 s from 22, the walk 19 as before, 24 Treats from 23: the scene's five more leave the stage's own elsewhere), the random one goes through the columns (16 s from 22, the walk 13 from
  19, 22 Treats). The stage's Treats are laid with other draws, so everything after it is played on others (first: 2.2 +7 s, 2.3 -7, 3.2 +4, 5.2 -3; random: 3.2 -5, 7.9 -10; every other scene within 2 s). Action time, first: level 2 265 s from 266, the others within
  4 s; random: level 2 262 from 268, level 7 439 from 451, the others within 6 s. Game time 36.4 min as before and 36.2 from 36.7; draws 584,413 from 584,372 and 586,115 from 589,191; the first finds the spurs too (9 pieces of 12). No flag, no error, ending KNIGHT,
  every meter as before; the saves differ only in the belly's counts, that piece and the play time. Of the 51 pixel captures 50 hold; `story-2.1-helm` differs in 18 columns at its right edge, where the gap's stones show; recorded afterwards, by itself, with the owner's word (`npm run lock -- record pixels --only story-2.1-helm`).
  DECISIONS.md, "The columns take a step".
- **Pierre's men: 6.3 (2026-12-23; the owner asked for it).** The two playtests and their saves are those of the `npm run lock -- check playtest save` run on this change and on nothing else (its four files, copied: a record run writes the same bytes). Why
  they moved: Pierre goes the long way and his six men are called and fetched, so 6.3 takes the autopilot 107 s from 90 (first; walks 99 from 83) and 107 from 91 (random; 99 from 84), every man brought to the camp, 45 Treats from 44. In the random run the autopilot also draws,
  on its own stream, whether it sees a man turn back, so its next answer at random is another one: Pierre is told to stay with the host (`corfu` "stay" from "syria": Standing +9 and Supervillained -3 from there on; the same rules, another answer). What follows is played on other
  draws (first: 7.9 -2 s, 8.1 +2, 8.4 +5; random: 7.9 +6, 8.4 +5; every other scene within 1 s). Action time, first: level 6 280 s from 264, level 7 445 from 449, level 8 227 from 220; random: level 6 280 from 265, level 7 445 from 439, level 8 223 from 218. Game time 36.7 min from
  36.4 (first) and 36.2 (random); draws 588,760 from 584,413 and 591,496 from 586,115. No flag, no error, ending KNIGHT; the first run's meters are as before, and its save differs only in the belly's counts and the play time. **One pixel capture of the 51 differs on purpose,
  `story-6.3` (the walk's first moment: Pierre sets out between the prince and the marquis, not toward the town; Math.random draws 225 from 219). NOT recorded with the game change; it waits for the owner's OK (`npm run lock -- record pixels --only story-6.3`, a commit of
  its own).** DECISIONS.md, "Pierre's men".
- **`story-6.3` recorded (2026-12-23; the owner's OK).** `npm run lock -- record pixels --only story-6.3`, on the commit that reworked 6.3 (`a3563877`) and on nothing else: Pierre sets out between the prince and the marquis, not toward the town (Math.random draws 225 from 219). All 51 captures were then checked: the other 50 are as they were. DECISIONS.md, "Pierre's men".
- **Three places for the vow: 2.2 (2026-12-23; the owner asked for it).** The two playtests and their saves are those of the `npm run lock -- check playtest save` run on this change and on nothing else (its four files, copied: a record run writes the same bytes). Why
  they moved: the vow is heard at three places of the fair in turn, so the autopilot walks farther while Fulk speaks: 2.2 takes it 94 s as before (first; the walk 87 from 86) and 93 from 89 (random; 86 from 82). What follows is played on other draws (first: 5.2 -2 s, 6.2 +2; random:
  3.2 +5, 7.9 +4, 8.4 -3; every other scene within 2 s). Action time, first: level 2 265 s, the others within 2 s; random: level 2 266 s from 262, level 3 253 from 247, level 7 450 from 445, the others within 3 s. Game time 36.7 min as before (first) and 36.8 from 36.7 (random);
  draws 587,986 from 588,760 and 594,874 from 591,496. No flag, no error, ending KNIGHT, every meter as before; the saves differ only in the belly's counts (random) and the play time. The 51 pixel captures hold: none shows 2.2. DECISIONS.md, "Three places for the vow".
- **The line bends round the water: 7.3 (2026-12-24; the owner asked for it).** The two playtests and their saves are those of the `npm run lock -- check playtest save` run on this change and on nothing else (its four files, copied: a record run writes the same bytes). Why
  they moved: Pierre's line swings round two waters and he calls a second walk, so 7.3 takes the autopilot 45 s from 41 (walk 40 from 36) in both runs, the line never broken. The steps more and the bends shift the random stream, so what follows is played on other draws (first: 8.1 -3 s; random: 8.1 +5;
  every other scene within 1 s). Action time, first: level 7 450 s from 445, level 8 225 from 228; random: 453 from 450 and 225 from 220. Game time 36.8 min from 36.7 (first) and 37.0 from 36.8 (random); draws 588,423 from 587,986 and 596,352 from 594,874. No flag, no error, ending KNIGHT, every
  meter as before; the saves differ only in the belly's counts and the play time. The 51 pixel captures hold: none shows 7.3. DECISIONS.md, "The line bends round the water".
- **The bread seller's street: 7.4 (2026-12-24; the owner asked for it).** The two playtests and their saves are those of the `npm run lock -- check playtest save` run on this change and on nothing else (its four files, copied: a record run writes the same bytes). Why
  they moved: the first run keeps to the four sights (7.4 60 s as before, the walk 56 from 55; 76 Treats from 83: seven of the stage's lie up her lane now), the random one goes up the lane, sits and eats (70 s from 60, the walk 65 from 56), with one more page in the Book (BREAD NOBODY PAID FOR) and +3 Sentiment, which it keeps to the end (62 from 59).
  What follows is played on other draws (first: 7.9 +3 s; random: 8.1 -2, 8.4 +2; every other scene within 1 s). Action time, first: level 7 452 s from 450, level 8 227 from 225; random: 463 from 453 and 226 from 225. Game time 36.8 min as before (first) and 37.2 from 37.0 (random); draws 587,281 from 588,423 and 596,210 from
  596,352. No flag, no error, ending KNIGHT; the first run's meters are as before, and its save differs only in the belly's counts and the play time. The 51 pixel captures hold: none shows 7.4. DECISIONS.md, "The bread seller's street".
- **Whole, and in the wrong place: 7.8 (2026-12-24; the owner asked for it).** The two playtests and their saves are those of the `npm run lock -- check` run on this change and on nothing else (its four files, copied: a record run writes the same bytes). Why
  they moved: the first run goes by what lies in the streets (7.8 36 s from 37, the walk 32 from 33; 36 Treats as before, laid again round the line up the Embolos), the random one stops at all four places (42 s from 37, the walk 38 from 34; 22 Treats from 36: on its way to them it does not go after Treats). No meter moves in 7.8. What follows is played on
  other draws (first: 8.1 +4 s; random: 8.1 +2, 7.9 -1). Action time, first: level 7 451 s from 452, level 8 230 from 227; random: 466 from 463 and 228 from 226. Game time 36.9 min from 36.8 (first) and 37.2 as before (random); draws 587,766 from 587,281 and 594,521 from 596,210. No flag, no error, ending KNIGHT, every meter as before; the
  saves differ only in the belly's counts (random) and the play time. The 51 pixel captures hold: none shows 7.8. DECISIONS.md, "Whole, and in the wrong place".
- **Both sights of 7.8 are told (2026-12-24; the owner's OK).** The two playtests and their saves are those of the `npm run lock -- check` run on this change and on nothing else (its four files, copied: a record run writes the same bytes). Why they moved: the walk waits for the card of the second sight, about half a second of the autopilot's
  time (it taps cards away; 7.8 37 s from 36 in the first run). What follows is played on other draws (first: 8.1 -8 s, 8.4 -2; random: 8.1 -3; every other scene within 1 s). Action time, first: level 7 451 s as before, level 8 219 from 230; random: 466 as before and 225 from 228. Game time 36.7 min from 36.9 (first) and 37.2 as before (random); draws
  585,498 from 587,766 and 595,477 from 594,521. No flag, no error, ending KNIGHT, every meter as before; the saves differ only in the belly's counts (first) and the play time. The 51 pixel captures hold. DECISIONS.md, "Both sights of 7.8 are told".
- **Two crowds that do not look at each other: 7.1 (2026-12-24; the owner asked for it).** The two playtests and their saves are those of the `npm run lock -- check` run on this change and on nothing else (its four files, copied: a record run writes the same bytes). Why they moved: he starts at the far west end of the quay and walks the whole of it (7.1 39 s from
  34 in both runs, the walk 23 from 17; the first run goes by the four men, the random one has them all look up on its way; 22 Treats from 20). The sights come in their order (the walls, the roofs, the domes) where the roofs used to come last: that is the order of the Wonders Book in both saves. No meter moves in 7.1. What follows is played on other draws (first:
  8.1 +7 s, 8.4 +2; random: 8.1 +5; every other scene within 1 s). Action time, first: level 7 456 s from 451, level 8 229 from 219; random: 470 from 466 and 230 from 225. Game time 36.9 min from 36.7 (first) and 37.4 from 37.2 (random); draws 589,061 from 585,498 and 596,317 from 595,477. No flag, no error, ending KNIGHT, every meter as before; the saves
  differ in the belly's counts, the order of the Book and the play time. **One pixel capture differs by design and is not recorded** (a game change never goes with its pixels): `story-7.1` (he starts elsewhere, beside the knight; Math.random draws 171 -> 175); the other 50 hold. DECISIONS.md, "Two crowds that do not look at each other".
- **`story-7.1` recorded (2026-12-24; the owner's OK).** `npm run lock -- record pixels --only story-7.1`, on the commit that reworked 7.1 (`6d4908a`) and on nothing else: he starts at the quay's west end beside the knight, who says I HAVE SEEN ARRAS. (Math.random draws 175 from 171). All 51 captures were then checked: the other 50 are as they were. DECISIONS.md, "Two crowds that do not look at each other".
- **The last card is heard in 2.3, 3.1 and 8.2 too (2026-12-28).** The two playtests and their saves are those of the `npm run lock -- check` run on this change (its four files, copied: a record run writes the same bytes); the same check without it, on the commit before (`d62110a`: the joystick, the double taps, the skipped 2.3...), was identical to the old ones. Why
  they moved: each of the three walks waits for the card of its last thing, about half a second of the autopilot's time (it taps cards away). What follows is played on other draws (first: 5.2 +2 s, 8.1 -5; random: 5.2 +1, 7.7 -1, 8.1 -4; every other scene within 1 s). Action time, first: level 5 270 s from 268, level 8 224 from 229; random: 285 from 284, level 7 469
  from 470, level 8 226 from 230. Game time 36.9 min as before (first) and 37.3 from 37.4 (random); draws 588,422 from 589,061 and 594,621 from 596,317. No flag, no error, ending KNIGHT. The first run's meters are as before; in the random one the ladders of 5.2 are won roughly on those draws, so Supervillained is 2 lower from there until 8.4 fills it. The saves differ only in
  the belly's counts and the play time. The 51 pixel captures hold. DECISIONS.md, "The last card is heard in 2.3, 3.1 and 8.2 too".
- **Nine captures that show an arrow (2026-12-28; the owner asked for the change).** `npm run lock -- record pixels --only story-3.4,story-4.1,story-7.5,story-8.1,story-3.4-new,story-7.1,story-7.5-fog,story-1.1`, on the commit that moved the walks' arrow (`78ce7ee`) and on nothing else: the arrow, and the name beside it, stand level with who they point at.
  Nothing else in them moves, and their draws are the same. The other 42 captures, the two playtests and their saves hold. DECISIONS.md, "The arrow stands where he would come in, and two smaller wrongs of it".
- **Campaign and walk revision (2026-12-29).** Recorded the two playtest reports and saves from
  gameplay commit `9ff041f`, based on `bowl-and-character` at `28a7b7d`. Windows x86-64, Godot
  4.8 stable, dummy audio, 60 fixed steps per second, skill 0.7, seed 1. Each run had a separate
  data directory. Both reports and both saves were byte-identical across two runs, including
  after the last changes to the placement of the pilgrims and the timing of their answer.
  See [the decision log](../../DECISIONS.md) for the changes to walk completion, input and objectives.
  The first route now takes 37.0 simulated minutes (previously 36.9), with 591,451 draws.
  Random choices take 37.3 minutes as before, with 594,304 draws. On the latter route the
  ladders now finish cleanly and the temporary two-point difference in Supervillained ends
  on the lawn. In both saves only play time and the belly counters differ from the previous
  baseline. The additional last-choice run using the Witness policy took 37.6 minutes and
  recorded Niketas's words. All three finished 36 scripted scenes without a skip, flag or error.
  The park has its own smoke tests. The Linux pixel baselines were left unchanged.
