# Baselines of the locks

What the game does and shows at a given commit, recorded by `npm run lock -- record` in the
deterministic harness (`scripts/harness.mjs`). The restructure of BLUEPRINT.md must keep every
one of them byte for byte: `npm run lock -- check` compares a fresh run with these files.

| File | Lock | What it is |
|---|---|---|
| `playtest-first.md`, `playtest-random.md` | playtest | `npm run playtest` with skill 0.7, ending knight, seed 1; choices "first" and "random" |
| `save-first.json`, `save-random.json` | save | the saved data (campaign, settings, records) at the end of those two runs |
| `captures.json` and `*.png` | pixels | one stepped capture per screen of the lock list ([scripts/lockCaptures.mjs](../../scripts/lockCaptures.mjs)), hashed (SHA-256 of the PNG) |

Recorded at the commit named in the last line of this file.

## Using them

```bash
npm run lock -- check                     # all three locks (about 15 min)
npm run lock -- check pixels              # the captures only (about 2 min)
npm run lock -- check pixels --only title,glossary
npm run lock -- check playtest save       # the two whole-campaign playtests
```

A failed check names each file that differs and the directory of the new run, so the PNGs can be
compared by eye. A difference is a change of behaviour: find it, or, if the change is wanted (it
is not, during the restructure), record the baselines again at the new commit.

`npm run lock -- prove` runs everything twice and compares the two runs with each other (not with
these files): it checks the harness itself. It must pass before any baseline means anything.

## Rules

- **Same machine.** The captures come from the browser's software WebGL. Another machine (or a
  new Chromium) can round a few pixels differently: there, run `prove`, then `record` at the same
  commit before any `check`. The playtest and save locks do not depend on the machine.
- **Run the locks alone.** Under a heavy load (a build, another playtest) the boot can pass the
  harness's 60 s wait (`openStepped`: `TimeoutError`); that is not a change of behaviour: run again.
- **Never edit `src/` while a lock runs** (the dev server reloads the page). Two runs side by side need
  different ports (`SV_LOCK_PORT`, 40 apart); avoid Chromium's unsafe ports (6000, 6566, 6665-6669, 6697).
- **A recipe is part of its baseline.** Changing a step count or an input in
  `scripts/lockCaptures.mjs` changes its shots: record them again at the same commit
  (`npm run lock -- record pixels --only <id>`), never together with a change in `src/`.
- **What the harness fixes:** Math.random seeded (mulberry32, seed 1), Date.now fixed (1 January
  2026, 12:00 UTC), requestAnimationFrame never calls back (time moves only by `__sv.step(n)`),
  loads finished between batches of steps, a 400 x 860 touch viewport at scale 1, input only
  through the game's Input object.

Recorded by `npm run lock -- prove` (run A of two byte-identical runs) after the owner's hunger of 20 + 20 s without the faint (commit `c40eac5`: only the Green Zone captures' hunger bar changed; the playtests and saves are as at `ca3ed2c`, the Green Zone tuning; first recorded at `abc7662`, held through the whole restructure, recorded again after gameplay pass 1, round 2, the owner's requests and the Green Zone tuning), on SwiftShader (ANGLE, Vulkan 1.3.0). OPTIONS > WORLD (commit `f5a9b70`): `options` recorded again for its new row, `gz-walk-curved` and `story-3.4-globe` added; every other capture, the playtests and the saves were checked identical with WORLD: FLAT. Level 1 rewritten by the owner (save version 3: 1.2 the knight's lessons, 1.4 Santina's ball with Gomona and Menomale, 1.5 his own bed, SENTIMENT / SUPERVILLAINED / the WONDERS BOOK, the dream's exit at 90; commit `7fb4268`, with the review fixes): every lock recorded again with `npm run lock -- record`, since the playtests, the saves and the captures that show the meters, the story or the HUD changed on purpose. The band's voices before the NOW! made silent (the owner): the nine Green Zone captures from `gz-warning` to `gz-ambush-after` recorded again (one random draw less per voice, the bark's pitch); the rest checked identical. The errands (every level from 2 to 8 holds the Green Zone walk's action time; commit `15a0aac`, with the review fixes): every lock recorded again with `npm run lock -- record`, since the playtests and saves changed on purpose and the captures of 3.4, 4.1 and 8.1 now show the errand each scene opens on (the 3.4 captures in all three looks); `gz-poop` and `gz-pee` were recorded again too: their old images came from a run with `--only`, and these two depend on the captures run before them (`docs/BACKLOG.md`, 1.2), so they are recorded and checked with the whole list. Reproduced: a `prove` run gave every file byte for byte (one of its four playtests timed out at the boot while an APK was building alongside, see Rules). The Professor, Alex Bearder, in his own animations, and the owner's purple dog bed (commits `7d2b176` and `831bd56`): the pixel captures recorded again with `npm run lock -- record pixels` (the whole list). On purpose: `story-pause` and `story-pause-resumed` (1.2: the Professor instead of the legs), `story-snap` (1.5's stage) and `story-professor` (his new face and name on the aside card). Also `gz-supervillained` and `story-1.1-visor`, one logical pixel each (a firefly's arm, a pixel of the bucket's star): the boot atlas lost the legs strip and the face and the bed grew, so the sprites packed after them moved and nearest sampling at a scale picks a neighbouring texel; nothing they show changed. The playtests and the saves were checked identical. OPTIONS > LANDSCAPE (sideways play, commits `0a7cb39` to `8ae47a7`): `options` recorded again for its new row (`npm run lock -- record pixels --only options`); every other capture, the playtests and the saves were checked identical (the harness's window is upright, and a sideways layout is only a branch for a view wider than tall). Jack cuts across in the six dream errands (commits `ed6e7ff` and `c057a71`, a story fight style; the Green Zone untouched): the playtests and the saves recorded again from a `npm run lock -- check` run, since the fights in the errands play differently on purpose (level 1 identical, the first difference at 2.3, then the seeded random stream shifted: a second here or there in later scenes; every meter, restart, hit count and ending as before; the saves differ only in `playTime`). All 51 captures were checked identical. The second review's fixes (commit `d9c2274`: the head-on charge, the lead from his motion, the shield tap that holds, the autopilot's dodge): the playtests and saves recorded again the same way, for the same reasons (meters, restarts, hits and endings as before, `playTime` only in the saves); all 51 captures checked identical. Its third pass (commit `98fc4b2`: the shield's real threats, the lead without knockback, the autopilot's dodge along clear ground) was checked identical to these baselines, every lock. OPTIONS > DIFFICULTY and the title's SUPERVOID.CODE (commits `68398b0` and `8f030c9`, with the review fixes): the playtests and the saves were checked identical (KNIGHT, the default, is every factor 1). Recorded again with `npm run lock -- record pixels --only title,options,couch,glossary,art-new`: `options` for its new row (KNIGHT (MEDIUM)), and `title`, `art-new-title`, `couch` and the three `glossary` captures for the title's footer (SUPERVOID.CODE), which shows under the couch and the glossary (only the bottom 44 px differ); their Math.random draws are unchanged. The `options` recipe now finds CONTROLS by its label (the new row moved it down one); `controls` was checked identical, extra steps included. Then every lock was checked identical. The semantic exit landmarks (the zip `Supervillained_Mod1_Semantic_Exit_Landmarks_Implementation`: goal thresholds drawn as two non-solid pieces, 1.1's ivy gate on them, the Green Zone's exit flag replaced by a park gate): the playtests and the saves were checked identical (the pieces never enter the map, the walks' goals and radii are as before). `gz-snap`, `gz-supervillained` and `gz-level-end` were recorded again, copied from that `npm run lock -- check` run (the whole list): they end at the exit, and only the 116 x 100 px around it differ, the park gate where the flag was. Every other capture was checked identical (the 1.1 captures never show the gap). Its review fixes (the gangplank's planks and the courtyard's fallen block moved to the back piece, 7.6's one door at 'S' placed with the stage) were checked identical, every lock. Watson's dirty trick in the 4.3 and 6.3 errands (commits `7afaf6b` and `5a364c3`, a second story fight style; the Green Zone untouched): the playtests and the saves recorded again from a `npm run lock -- check` run, since the two errands' fights play differently on purpose (level 1 to 4.2 identical; 4.3's own row and every meter, restart, hit count and ending as before; the autopilot's reactions to a trick draw from the seeded stream, so later scenes move by a second here or there; the saves differ only in `playTime`). All 51 captures were checked identical (none reaches those errands). The review fixes left both playtests and both saves byte for byte as before them.
