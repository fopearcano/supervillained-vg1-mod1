# Phase 10: Fights, the band, levels 2 and 3 (Venice)

**Goal.** The non-lethal fights (sword and shield in the knight's costume, bark, the three fight styles: Jack's
cut-off, Watson's dirty trick, Bagnaskiz's toll), the errands that give every level its action time, the bullies at the
treats, the One-Dog Band's page in the Wonders Book with its funk loop, and levels 2 and 3. Level 3 is the pilot of the
delivered art: Venice, St Mark's and the Lido with their drawings.

**Needs:** 09. **Size:** about 2,900 TS lines and 1,000 lines of tests (the fight rules came in phase 08).

## Inputs

- TS files below and their tests; `ch2.ts` and `ch3.ts` side by side with `docs/STORY.md` (levels 2 and 3);
  `DECISIONS.md` entries "Every level holds the Green Zone walk's action time: errands", "Jack cuts across", "Watson's dirty
  trick", "Bagnaskiz's toll", "Zampanò's One-Dog Band", "Level 3 on the real Venice", "3.4's follow softened";
  `docs/VENICE.md`; `docs/SCRIPT-CONTRACT.md` section 7 (`WalkStep.combat` members); `scripts/story-smoke.mjs` groups
  `trick`, `toll`, `band`, `kit`, `walk` (fight parts); `tests/venicePlan.test.ts`; `docs/baselines/story-2.1-helm.png`,
  `story-2.3-second-pickup.png`, `story-3.4.png`, `story-3.4-new.png`, `story-3.4-globe.png`; the playtest baselines' rows
  for levels 2 and 3.

## The TS files of this phase (11 files, 2,947 lines)

Each row of `FILES.md` with phase 10: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/content/campaign/chapters/ch2.ts` | 339 | `godot/src/content/campaign/chapters/ch2.gd` | PORT |  |
| `src/content/campaign/chapters/ch3.ts` | 397 | `godot/src/content/campaign/chapters/ch3.gd` | PORT |  |
| `src/content/campaign/chapters/errand.ts` | 230 | `godot/src/content/campaign/chapters/errand.gd` | PORT |  |
| `src/content/campaign/chapters/raiders.ts` | 27 | `godot/src/content/campaign/chapters/raiders.gd` | PORT |  |
| `src/entities/markers/combatMarkers.ts` | 207 | `godot/src/entities/markers/combat_markers.gd` | PORT |  |
| `src/story/walk/combat.ts` | 987 | `godot/src/story/walk/combat.gd` | PORT | class_name Combat |
| `src/systems/story/funkLoop.ts` | 122 | `godot/src/systems/story/funk_loop.gd` | PORT |  |
| `src/ui/story/band/bandPad.ts` | 208 | `godot/src/ui/story/band/band_pad.gd` | PORT |  |
| `src/ui/story/band/bandPage.ts` | 289 | `godot/src/ui/story/band/band_page.gd` | PORT |  |
| `src/ui/story/band/focus.ts` | 40 | `godot/src/ui/story/band/focus.gd` | PORT |  |
| `src/ui/story/band/loopPlayer.ts` | 101 | `godot/src/ui/story/band/loop_player.gd` | PORT |  |

## Steps

**A. The fight rules are in** (`systems/combat`, phase 08). Read `STATUS.md` for anything phase 08 left open about them.

**B. Fights in walks.** `story/walk/combat.ts`, replacing the phase 08 stub (hearts, foes, the sword arc and the shield, parry, knockdown and reset, the
rout lines with their one draw, the three styles; timing read from the manifest's animation durations),
`entities/markers/combatMarkers.ts`, the fight part of the walk's autopilot. A scripted fight trace per style.

**C. Errands and raiders.** `chapters/errand.ts` (`errandPickups` from the seeded `Rng`, the map scanned rows then
columns), `raiders.ts`. Fixtures: `errandPickups` for all 13 errand calls (exact tiles); the forage test's errand
cases.

**D. The band's page.** `systems/story/funkLoop.ts`, `ui/story/band/{bandPad,bandPage,focus,loopPlayer}.ts`, the Book's
band page (replacing the phase 09 stub). The loop schedules notes ahead: use an `AudioStreamPolyphonic` started at mix
boundaries (`AudioServer.get_time_to_next_mix()`), stop on `NOTIFICATION_APPLICATION_PAUSED` and focus loss; measure the
output latency and the timing error on the container, write them in `STATUS.md`, and ask the owner to listen. The web is a
shipping target and plays in **Sample** mode (`SETUP.md`, section 4), where Godot documents limits (no audio effects, no
procedural audio): check the band page and a beat game's notes in the web export too (`npm run godot:websmoke` with a
case that opens the page and toggles a part; the owner's ear on the web build). If the polyphonic stream or the
mix-boundary scheduling fails there, use plain players per voice or Stream playback for the web, and write a
`DECISIONS.md` entry. Fixtures: `FunkLoop.due` over four bars with toggles; focus moves.

**E. Levels 2 and 3.** `ch2.gd`, `ch3.gd` (the PULLEY-style shared `let`s as scope fields), the registry. Skeleton and text
tests equal. `tests/venicePlan.test.ts` ported over the Godot data and `World.hides_spot` (the tableau rule, each spot's
room, the straight lines walked).

**F. Prove.** `npm run godot:smoke -- 2.1 2.2 2.3 3.1 3.2 3.3 3.4 trick toll band kit`; traces for each sub-level; then
`npm run godot:playtest -- --to=3.4` compared with both baselines for levels 1 to 3, the action time of levels 2 and 3 at
least 150 s.

**G. Screens and end.** The baselines' level 2 and 3 shots, Venice, St Mark's and the Lido in both banks (with the
delivered drawings), sideways; APK (version code 100, `port-10`); `COMMON.md`, "End".

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/errand.test.ts` | 341 | `godot/tests/unit/test_errand.gd` | levels 2-3 in 10; the cases of levels 5-7 as they are ported (12, 13) |
| `tests/funkLoop.test.ts` | 143 | `godot/tests/unit/test_funk_loop.gd` |  |
| `tests/venicePlan.test.ts` | 483 | `godot/tests/unit/test_venice_plan.gd` | data part in 04 (rows, buildings); hidesSpot and tableau rules in 10 |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:test` | all pass, skeleton, text and literals of levels 2 and 3 equal |
| `npm run godot:smoke -- 2.1 2.2 2.3 3.1 3.2 3.3 3.4 trick toll band kit` | exit 0 |
| `npm run godot:trace -- --story=<id>` for each of 2.1 to 3.4 | to the end: no difference, or only a difference that README section 6, tier 2 accepts (float noise flipping a decision at a boundary, or a TS load landing at a batch's end), recorded in `STATUS.md` with its step (any other difference is a port bug, fixed in this phase) |
| `npm run godot:playtest -- --to=3.4` + `godot:compare-playtest` (both baselines, `--only=1.1-3.4`, with `--noise=` naming the sub-levels `STATUS.md` holds to tier 3, if any) | equal or explained; levels 2 and 3 at 150 s of action or more |
| `npm run godot:screens -- story-2.1-helm story-2.3-second-pickup story-3.4 story-3.4-new story-3.4-globe` + `godot:compare` | looked at |
| `npm run godot:apk` | exit 0, verifies |

## Send the owner

- The APK (attach), the Venice sheets (render).
- What to try: CONTINUE into level 2 (the tourney and farms errands, the fights: sword with the action button, shield,
  bark), then level 3: Venice, St Mark's, the Lido, following the seller past the guard in 3.4; open the Wonders Book and
  play the band's page (listen: is the loop in time?).
- The next prompt: phase 11.
