# Phase 05: Green Zone play

**Goal.** The 1.0 walk (`SPEC.md`) playable in Godot exactly as in the TS: treats, hunger, digestion and poops, pees
that clean, pollution and zone health, cats and coins, magnet balls, the pug's attack, BARK and the bark-back, the
band's ambush, lives and score, the HUD with its radar and notices, the effects. The first Godot trace at parity with
the TS. The owner plays the walk on the phone.

**Needs:** 04. **Size:** about 5,000 TS lines and 2,300 lines of tests, plus the first trace at parity. **Two sessions
expected**: checkpoint after step C (commit, push, `STATUS.md` "in progress (step C done)").

## Inputs

- TS files below and their tests; `SPEC.md`; `DECISIONS.md` entries from "Gameplay pass 1" to "Owner's Green Zone
  tuning", "No BEGIN row, and a silent band before the NOW!", "Bullied, Zampanò barks back"; `docs/SCRIPT-CONTRACT.md`
  section 8 (`GameScene`: `debugState()`, `teleport()`, `player`, `rules`, `threats`, `ambush`); `scripts/story-smoke.mjs`
  (its walk checks); `scripts/lockCaptures.mjs` (the `gz-*` recipes); `tests/fixtures/greenZoneTreats.json`;
  `docs/baselines/gz-*.png`.

## The TS files of this phase (32 files, 4,997 lines)

Each row of `FILES.md` with phase 05: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/core/flow/greenZone/greenZoneAudio.ts` | 72 | `godot/src/core/flow/green_zone/green_zone_audio.gd` | PORT |  |
| `src/core/flow/greenZone/greenZoneFx.ts` | 298 | `godot/src/core/flow/green_zone/green_zone_fx.gd` | PORT |  |
| `src/core/flow/greenZone/greenZoneScene.ts` | 399 | `godot/src/core/flow/green_zone/green_zone_scene.gd` | PORT |  |
| `src/entities/actor.ts` | 529 | `godot/src/entities/actor.gd` | PORT | actor.foe is a CombatRules.Foe: the 05 stub until 08 |
| `src/entities/critters.ts` | 214 | `godot/src/entities/critters.gd` | PORT |  |
| `src/entities/effects/barkWaves.ts` | 59 | `godot/src/entities/effects/bark_waves.gd` | PORT |  |
| `src/entities/effects/digestionBubble.ts` | 37 | `godot/src/entities/effects/digestion_bubble.gd` | PORT |  |
| `src/entities/effects/exitMarker.ts` | 92 | `godot/src/entities/effects/exit_marker.gd` | PORT |  |
| `src/entities/effects/forageFx.ts` | 54 | `godot/src/entities/effects/forage_fx.gd` | PORT |  |
| `src/entities/effects/hideMarker.ts` | 65 | `godot/src/entities/effects/hide_marker.gd` | PORT |  |
| `src/entities/effects/magnetRings.ts` | 38 | `godot/src/entities/effects/magnet_rings.gd` | PORT |  |
| `src/entities/effects/particles.ts` | 111 | `godot/src/entities/effects/particles.gd` | PORT |  |
| `src/entities/effects/popups.ts` | 188 | `godot/src/entities/effects/popups.gd` | PORT |  |
| `src/entities/effects/ringLayer.ts` | 49 | `godot/src/entities/effects/ring_layer.gd` | PORT |  |
| `src/entities/items.ts` | 138 | `godot/src/entities/items.gd` | PORT |  |
| `src/systems/greenZone/ambush.ts` | 296 | `godot/src/systems/green_zone/ambush.gd` | PORT |  |
| `src/systems/greenZone/ambushEntry.ts` | 76 | `godot/src/systems/green_zone/ambush_entry.gd` | PORT |  |
| `src/systems/greenZone/ambushLogic.ts` | 170 | `godot/src/systems/green_zone/ambush_logic.gd` | PORT |  |
| `src/systems/greenZone/events.ts` | 49 | `godot/src/systems/green_zone/events.gd` | PORT |  |
| `src/systems/greenZone/hideSpot.ts` | 29 | `godot/src/systems/green_zone/hide_spot.gd` | PORT |  |
| `src/systems/greenZone/placement.ts` | 404 | `godot/src/systems/green_zone/placement.gd` | PORT |  |
| `src/systems/greenZone/rules.ts` | 261 | `godot/src/systems/green_zone/rules.gd` | PORT | class_name Rules |
| `src/systems/greenZone/scoring.ts` | 51 | `godot/src/systems/green_zone/scoring.gd` | PORT |  |
| `src/systems/greenZone/threatLogic.ts` | 209 | `godot/src/systems/green_zone/threat_logic.gd` | PORT |  |
| `src/systems/greenZone/threats.ts` | 315 | `godot/src/systems/green_zone/threats.gd` | PORT |  |
| `src/systems/greenZone/tipQueue.ts` | 57 | `godot/src/systems/green_zone/tip_queue.gd` | PORT |  |
| `src/ui/effects/shout.ts` | 102 | `godot/src/ui/effects/shout.gd` | PORT |  |
| `src/ui/hud/attackBanner.ts` | 108 | `godot/src/ui/hud/attack_banner.gd` | PORT |  |
| `src/ui/hud/greenZoneHud.ts` | 250 | `godot/src/ui/hud/green_zone_hud.gd` | PORT |  |
| `src/ui/hud/greenZoneHudLayout.ts` | 162 | `godot/src/ui/hud/green_zone_hud_layout.gd` | PORT |  |
| `src/ui/hud/hungerBar.ts` | 48 | `godot/src/ui/hud/hunger_bar.gd` | PORT |  |
| `src/ui/hud/radar.ts` | 67 | `godot/src/ui/hud/radar.gd` | PORT |  |

## Outputs (new, no TS twin)

| Path | What |
|---|---|
| `godot/src/automation/trace.gd` | the Godot side of the traces: `--runner=trace --greenzone [--inputs=<json>]` or `--story=X.Y`, one JSON line per step in the format of `scripts/godot/ts_trace.mjs`, rendering after each step as the TS trace does |
| `scripts/godot/trace.sh` + `package.json` `godot:trace` | runs both sides and `trace_diff.mjs` |
| `godot/src/automation/smoke.gd` | group `walk`: the checks `scripts/story-smoke.mjs` makes on the walk (start, eat, pee, poop, bark, cats, the pug's attack, the ambush, level end reached), on `SvInput` and `teleport` as the TS |
| `godot/src/automation/screens.gd` | the `gz-*` recipes of `scripts/lockCaptures.mjs` that need no title or overlay (`gz-walk`, `gz-hud`, `gz-cat-ball`, `gz-bark`, `gz-pee`, `gz-poop`, `gz-behind-tree`, `gz-warning`, `gz-attack`, `gz-ambush-*`), same step counts and inputs |
| `godot/src/automation/debug_menu.gd` | adds GREEN ZONE (the walk alone, as `?skip=game`) |

## Steps

**A. The pure rules.** `events`, `scoring`, `tipQueue`, `hideSpot`, `threatLogic` (the 16 flee angles through `JsMath`,
`float(k) / 16`), `ambushLogic`, `ambushEntry`, `placement` (the heaviest trigonometry; stable sorts). Fixtures: the
existing `tests/fixtures/greenZoneTreats.json` and `placeTreats(LEVEL_1)` dumped again with `d:` doubles (positions with
`check_near`: placement is trigonometry), every group shape and size, cone and
flee tables with a fixed `random`, director traces, the ambush sequence for seeds, hide spots over LEVEL_1.

**B. Actors, critters, items.** `actor.ts` (every behaviour, its six `Math.random` sites through `SvRandom` in place,
straight-line `moveCircle`, sight, knockback, emotes, the rider mask as a region; `foe` typed `CombatRules.Foe` from the
stub of `FILES.md`, "Stubs": no foe exists before phase 08), `critters.ts`, `items.ts` (the treat's
bob phase draw). Fixtures: behaviour traces per kind (idle, patrol, chase, flee, follow with trail, wander, flail, goto,
fly) with the global stream seeded, from `tests/wanderActor.test.ts`'s and `tests/followTrail.test.ts`'s setups.

**C. The walk's controllers.** `rules.ts`, `threats.ts`, `ambush.ts` building their entities through the world, as the
TS. The scripted 120-second run of `tests/barkBack.test.ts` dumped per step (player, health, stats, dirt checksum, the
event log) and replayed in Godot as a scripted replay (README, section 6: the stats, the dirt checksum and the event
log exactly, positions and health within 1e-6; a discrete flip right after values within tolerance listed in the test
with its step).

**D. Effects, HUD, the scene.** `entities/effects/*` (particles' five draws through `SvRandom`), `ui/hud/*` (not
`noticeStack`, phase 07, nor `offscreenArrow`, phase 08: the walk does not use them),
`ui/effects/shout.ts`, then `greenZoneScene.ts` (kind `GameScene`; the update order of BLUEPRINT rule 2 lock 3:
beginStep, menu, Rules, Threats, Ambush while playing, endStep, voices, fx, attack fx, banner, shout; the attack glitch as
the glitch shader on a full-screen rect over the world; `debugState()`, `teleport()`), `greenZoneFx.ts`,
`greenZoneAudio.ts` (its pitch jitter draws through `SvRandom` even when audio is locked). When the walk ends it returns
to the debug menu until phase 06 brings the flow.

**E. Trace parity.** `trace.gd`, booting and stepping exactly as `ts_trace.mjs` does (phase 01: the same boot, 600-step
batches, the time cap at each batch's end; Godot loads synchronously, so its `settle` does nothing: a TS texture or sound
that arrives at a batch boundary and changes a decision is a difference to record); then `npm run godot:trace -- --greenzone --inputs=scripts/godot/inputs/greenzone-walk.json
--steps=7200` must report no difference (discrete fields exact, continuous ones within 1e-6: README, section 6, tier 2).
Then a longer input file reaching the pug's attack and the ambush (`greenzone-ambush.json`). Each difference: find the
first step and field, fix the port (draw order, rounding, sort, update order), never the TS. A first discrete difference
right after continuous fields within tolerance (float noise flipping a decision at a boundary), or the TS load above, is
not a port bug: record it in `STATUS.md` with its step (README, section 6, tier 2). Any other difference is a port bug: the phase is not done
until it is fixed; if the session runs out of room first, write its first step in `STATUS.md`, "Where the last session
stopped".

**F. Smoke, screens, APK.** Smoke group `walk`; the `gz-*` screens next to `docs/baselines/gz-*.png`; APK (version code
50, `port-05`); `COMMON.md`, "End".

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/ambush.test.ts` | 240 | `godot/tests/unit/test_ambush.gd` |  |
| `tests/balance.test.ts` | 180 | `godot/tests/unit/test_balance.gd` |  |
| `tests/barkBack.test.ts` | 334 | `godot/tests/unit/test_bark_back.gd` |  |
| `tests/followTrail.test.ts` | 132 | `godot/tests/unit/test_follow_trail.gd` |  |
| `tests/hideSpot.test.ts` | 52 | `godot/tests/unit/test_hide_spot.gd` |  |
| `tests/keptPopups.test.ts` | 97 | `godot/tests/unit/test_kept_popups.gd` |  |
| `tests/professorActor.test.ts` | 66 | `godot/tests/unit/test_professor_actor.gd` |  |
| `tests/sbrimbrulonActor.test.ts` | 139 | `godot/tests/unit/test_sbrimbrulon_actor.gd` |  |
| `tests/systems.test.ts` | 630 | `godot/tests/unit/test_systems.gd` | needs/scoring in 04-05; placement golden greenZoneTreats.json in 05 |
| `tests/threats.test.ts` | 222 | `godot/tests/unit/test_threats.gd` |  |
| `tests/tipQueue.test.ts` | 111 | `godot/tests/unit/test_tip_queue.gd` |  |
| `tests/wanderActor.test.ts` | 134 | `godot/tests/unit/test_wander_actor.gd` |  |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:test` | all pass, the 120 s barkBack run equal step by step as a scripted replay (discrete fields exact, positions within 1e-6) |
| `npm run godot:trace -- --greenzone --inputs=scripts/godot/inputs/greenzone-walk.json --steps=7200` | no difference, or only a difference that README section 6, tier 2 accepts (float noise flipping a decision at a boundary, or a TS load landing at a batch's end), recorded in `STATUS.md` with its step |
| `npm run godot:trace -- --greenzone --inputs=scripts/godot/inputs/greenzone-ambush.json` | to the end of the file: no difference, or only a difference that README section 6, tier 2 accepts (float noise flipping a decision at a boundary, or a TS load landing at a batch's end), recorded in `STATUS.md` with its step |
| `--runner=smoke --group=walk` | exit 0 |
| `npm run godot:screens -- gz-walk gz-hud gz-cat-ball gz-bark gz-attack gz-ambush-now` and `godot:compare` | sheets looked at |
| `npm run godot:apk` | exit 0, verifies |

## Send the owner

- The APK (attach) and the `gz-*` sheets (render).
- What to try: DEBUG > GREEN ZONE: play the walk to the exit; eat, pee on marks, poop and hide it, bark at the cats and
  at the pug when he attacks, wait for the band's ambush and bark back; lose a life on purpose; look at the HUD and the
  radar; play it sideways. Say what feels different from the current game, even a little (speed, timing, sounds).
- The next prompt: phase 06.
