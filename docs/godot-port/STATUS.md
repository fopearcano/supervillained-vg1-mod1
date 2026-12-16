# Godot port: status

The ledger of the port. **Every port session reads this file first and updates it last**, in the same commit as
its work. Plain words: the owner reads it too.

## Now

| | |
|---|---|
| Current phase | **07 Story engine: in progress (step C done: steps A to E ported; F's and G's TS sides done)** (06 Green Zone edition done on 2026-12-16) |
| Next prompt to run | Phase 07 (`docs/godot-port/PROMPTS.md`), in a session started in the cloud environment `supervillained-vg1-mod1` (below: phases 01 to 06 were all started in "Default") |
| Integration branch | `godot-port`, created by phase 00 from `origin/claude/gifted-lovelace-ftvgq0` at `4caf442` |
| TS reference | `claude/gifted-lovelace-ftvgq0` at `4caf44299027962df7942fdcc708367497424c28` (2026-12-15, the commit that added this plan); its `src/` is identical to `42b8657`'s (checked: no difference) |
| TS fixtures | computed in the harness's Playwright Chromium by default (where the game boots; a pure dump may run in Node); no version pin: the comparisons allow an ulp or two of difference (README, D8) |
| TS baselines | **reproduced** on 2026-12-15 (phase 01): `npm run lock -- check playtest save` exit 0, "the locks hold: identical to the baselines": both playtests ("first", "random": 579,561 and 582,175 Math.random draws, 36 sub-levels, ending KNIGHT) and both saves identical to `docs/baselines/`, in 9.7 min. Phases 09 and 14 check again; if one ever fails, tier 3 compares with the live TS's reports (README, section 6) |
| Config literals | 3 of the config's 947 leaves are written as exact quotients in `config.gd` (`LOOP.STEP`, `PLAYER.FACING_HYSTERESIS.EXACT_CLEAR`, `ENERGY.IDLE_RECOVERY_RATIO`: Godot's parser reads their shortest text to other bits); every leaf proven bit for bit by `test_config_lock.gd` |
| Godot | 4.8-stable, standard build: `4.8.stable.official.6b1d9928d`, pinned in `scripts/godot/setup.sh` (`GODOT_VER=4.8`); export templates `4.8.stable` (web, Android, Linux); Android SDK platform 36, build-tools 36.1.0; JDK 17 |
| Port signing key | `godot/keystores/port-debug.keystore` (alias `androiddebugkey`, password `android`), made in phase 00: `CN=SUPERVILLAINED port debug, O=SUPERVILLAINED, C=IT`, SHA-256 `3809f9af991201dd87b4c3b525fe921ca17695efe542462ef82f80e87deaeea3`. Every APK must show this digest (`npm run godot:apk` prints it) |
| Cloud environment | `supervillained-vg1-mod1`, created on 2026-12-15 with the owner's approval: personal, for this repository, its setup script the text of `scripts/godot/setup.sh` as committed in phase 00, network limited to SETUP.md's hosts plus package registries and MCP servers. Not run by a session yet: the sessions of phases 01 to 06 were started in the "Default" environment, where `npm run godot:setup` installed the whole toolchain (apt packages, Godot, templates, SDK; about three minutes). Start phase 07 in `supervillained-vg1-mod1` (the owner picks the environment when starting a session); its first session confirms the toolchain was there (`npm run godot:setup` then says "present" for every step). Phase 03 added ffmpeg and Pillow to `scripts/godot/setup.sh`: the environment's stored copy (phase 00's text) lacks them, and `npm run godot:setup` adds them in any session; the stored script can be brought up to date by a session running in that environment (`update_environment`) or by the owner in its settings |
| Fixtures size | 42.2 MB (368 files: 349 fixtures, 19 of them with a `.bin`; phase 06 added 1.4 MB: the disco lights, the title scene and the walk's overlays; phase 05 added 13.5 MB: the threats, placement, hide spots, ambush, actor, critters, effects, HUD, green_zone and green_zone_scene areas; phase 04's 2 MB and phase 03's 6 MB before them). **Over the plan's "about 30 MB"** (Open issues): the biggest are behaviour traces as JSON (actor traces 1.7 MB binary + 0.7 MB, the forage, director, pug, banner and HUD records 0.5 to 0.7 MB each); a later phase can make them binary or hashed. In git they compress to a fraction (JSON of digits) |
| Last green `npm run godot:verify` | 2026-12-16, phase 06, on the tree of its last commit before the ledger (typecheck of the tools; prepare: 282 scripts parsed; 975 tests, 0 failures; dump:check: 348 fixtures, 43 data files and config.gd up to date; bake:check: 12 files; sounds: 28; the edition filter up to date (209 paths); smoke: menus-basic, debug-menu, textures, sprites, sounds, stages, walk, menus-walk, then the edition's menus-walk and walk ok; about 15 min) |

## Phases

State: `not started`, `in progress (step X of the phase file)`, `done`, `done with open items`. "Owner test": what the
owner was sent and what he answered. Phases 02, 03, 05, 07, 08 and 11 are expected to take two sessions (a checkpoint
half way, named in each phase file).

| # | Phase | State | Sessions | Last commit | Owner test |
|---|---|---|---|---|---|
| 00 | Bootstrap | done | 1 | `5666b9b` | sent: the hello APK (`SUPERVILLAINED-godot-debug.apk`, "SV GODOT", 103 MB) and `phase00-hello.png` (2026-12-15); asked: the phone's model and Android version |
| 01 | Foundations | done | 1 | `9d17430` | sent: a report (no APK in this phase) |
| 02 | Runtime core | done | 1 | `e327c4a` | sent: the debug APK (`SUPERVILLAINED-godot-debug.apk`, version 20 `port-02`, opens on the DEBUG menu), the side-by-side sheets of OPTIONS and CONTROLS upright and sideways, the debug menu (2026-12-16) |
| 03 | Assets and audio | done | 1 | `4dbd4cc` | sent: the debug APK (`SUPERVILLAINED-godot-debug.apk`, version 30 `port-03`, 107 MB, opens on the DEBUG menu: SPRITES, SOUNDS, ART), the sprite viewer next to the TS's (Zampanò, a 120 px man, the blind Doge, Bagnaskiz), the contact sheets of the baked placeholders (2026-12-16) |
| 04 | World | done | 1 | `b8f4ee0` | sent: the debug APK (`SUPERVILLAINED-godot-debug.apk`, version 40 `port-04`, 107 MB, opens on the DEBUG menu: STAGES walks Zampanò on every stage), the stage sheets next to the TS's (2026-12-16); asked: how the walk feels and whether a stage stutters (the city) |
| 05 | Green Zone play | done | 1 | `db7a521` | sent: the debug APK (`SUPERVILLAINED-godot-debug.apk`, version 50 `port-05`, 107 MB, opens on the DEBUG menu: GREEN ZONE plays the walk), the gz-* sheets next to the TS's (2026-12-16); asked: what feels different in the walk (speed, timing, sounds), and the phone's model |
| 06 | Green Zone edition | done | 1 | 10c07c3 | sent: both debug APKs, the Green Zone test edition as its own app (`SUPERVILLAINED-godot-greenzone-debug.apk`, "SV GZ GODOT", 37 MB) and the full game (`SUPERVILLAINED-godot-debug.apk`, "SV GODOT", 107 MB), version 60 `port-06`, both opening on their title; the title and screen sheets next to the TS's; the web edition's screenshot (2026-12-16); asked: does it look and feel like the current test edition |
| 07 | Story engine | in progress (steps A to E done) | 1 | `256027f` | |
| 08 | Walks and level 1 | not started | | | |
| 09 | Story flow and screens | not started | | | |
| 10 | Fights, the band, levels 2 and 3 | not started | | | |
| 11 | Mini-games I, level 4 | not started | | | |
| 12 | Word games, the bridge, levels 5 and 6 | not started | | | |
| 13 | Level 7 | not started | | | |
| 14 | Level 8, the whole campaign | not started | | | |
| 15 | Locks and screens | not started | | | |
| 16 | Tools on Godot data | not started | | | |
| 17 | Platforms and release | not started | | | |
| 18 | Switch-over | not started | | | |

Files ported: 179 of 305 (`FILES.md`: the 13 config files, generated into `config.gd`, the 8 of `core/math` and
`core/util`, phase 02's 37, phase 03's 39, phase 04's 32, phase 05's 32, and phase 06's 18: the walk flow (walkFlow,
confirmOver, greenZoneFlow), the edition's data and entry (greenZoneEdition, mainGreenZone), the title package
(titleScene, titleLogo, titlePortrait, menuShine, livesCounter) and the disco lights, the briefing, pause, Level End (and
its sideways layout), Game Over and the snap, and storyOptions (ported early for the full game's OPTIONS); in progress:
`src/main.ts` (now main_game.gd) and `src/core/flow/flow.ts` (the walk half; the story in 09)).
Tests ported: 54 of 111 done (phase 02's 12, phase 03's 14, phase 04's 9, phase 05's 13, and phase 06's 6: discoLights,
greenZoneEdition, levelEndSideways, storyOptions, and sceneFilters and touchControls whole now), 5 in progress
(landscapeWalkHud: the walks' and notices' sideways cases in 07; briefStrips: the band's cases in 08; pixelCast: 07;
pauseMenus: the story pause in 09; walkFlowLifecycle: the story's part in 09); 41 Godot-only test files (phase 06's 3:
title_scene, walk_overlays, filter_stack); 975 tests in all. Stubs standing: `CombatRules`
(`godot/src/systems/combat/combat_rules.gd`, the `Foe` an Actor holds; written in 05, replaced in 08).

## Where the last session stopped

Phase 07, checkpoint (the session goes on): steps A to E are committed (`256027f`): the campaign, the engine, the steps
(`class_name S`), the story UI and the autopilot, each ported 1:1 and reviewed side by side, 1231 Godot tests with 0
failures, dump:check fresh. Also done: step F's TS side (the skeleton, text and literals fixtures of all 36 scripted
sub-levels: `scripts/godot/dump/campaign.vitest.dump.ts`, `scripts/godot/chapter_strings.mjs`,
`docs/godot-port/reference/skeleton-format.md`) and step G's TS twin of DEBUG > STORY UI (`scripts/godot/story_ui.ts`, its
shots in `docs/screens-godot/ts/story-ui-*.png`). Next: step F's GDScript side (S's recording mode,
`test_chapter_scripts.gd`), step G (Sv's story members, `--story`, PLAY SCENE, STORY UI and its screens, the story smoke
and trace), the APK (version 70), then the ledger (FILES.md rows, Deviations, DECISIONS, BACKLOG, godot/CLAUDE.md). If a
new session takes over: the same prompt; it starts at step F's GDScript side.

## Parity

| Check | State |
|---|---|
| Fixtures (tier 1) | 113 fixture files, about 167,000 cases (phase 02). Phase 01: Every exact rule bit for bit (round, the 32-bit operators, %, hypot, toFixed, the typed arrays' stores, the random streams, the sort, projection, depth, curve, keptPlace, color, resample, emitter). The wrapped maths, 33,016 samples within `check_near`: 32,967 bit-exact, the other 49 within 1 ulp (sin, cos, tan, asin, acos, atan, exp, log; atan2, tanh, pow all bit-exact). Listed boundary cases: 4 directions of `dirFromGridVector` on an exact sector edge, where Godot's atan2 is 1 ulp from Chromium's (`test_projection.gd`). `JsNumber.to_str` against node on 1,000,000 random doubles: all 572,463 that JS writes in at most 15 digits exactly as JS, every integer exactly as JS; `to_fixed` and `parse_decimal` on 200,000 each: none wrong. Speed, headless: `JsMath.round` 0.094 us a call; `StableSort` 10,000 numbers 28 ms, 10,000 records with ties 70 to 84 ms; `SvRandom.random()` 1.4 us a draw. Phase 02: computeViewport over 4,000+ windows, every field bit for bit; the saved-settings corpus (428 texts: Godot loads each to the TS's settings, and writes JSON that parses to the TS's; 424 texts byte-identical, the other 4 within an ulp of JS's reading); records and coins; URLSearchParams, the JSON texts (integer-only values written exactly as JS; 3 of 651 other texts spelt otherwise, reading back to the same doubles), formatSavedAt and the other formats; the joystick, swipe, double tap and keyboard vectors; layoutLines over 1,922 strings of src/ (15,586 layouts) and 72 PixelText renders pixel for pixel (Canvas2D reproduces Chromium's canvas compositing: every pixel equal, 4,808 partly transparent glow pixels included) and the logo; the menus' and screens' layouts over 13 views and the paint of the buttons, exact. Phase 03: the registry of every TS build rebuilt in Godot and equal name by name, file, region, anchor and trim (the boot in both banks, the edition's boot, the 53 characters, the 30 level builds, the 4 building builds); every map (34) parsed to the same ground, props, markers, start, exit, playable count and BFS; the labelled block pixel for pixel for all 165 kinds; every synth render (patches, beat sounds, the medieval loop, the band) bit for bit; bus gains, note frequencies and trims exact; the animation frames of 26 clips over 1,441 clock times; the title's frame counts, durations and sizes exact, its pixels within bounds (frame 0 at 124 px: 0 of 20,708 pixels across the alpha cut; at 92 px: 0.7 %, the outline); the sprite viewer's layout, frames, anchors and texts bit for bit over 11 views x 6 characters. Phase 04: collision (10,000 calls of each function on LEVEL_1, the city and Venice), BFS, dirt, the apron, the terrain frame of every tile of every map in both banks, the touch layouts and controls (with PIXI's Graphics instructions) exact; every map's renderer in both banks (draw order, chunks, bounds, apron covers, culling) and the pollution tints and overlays exact (the fresh overlay's alpha through pow within `check_near`); the World of the Green Zone, Venice and the city (entities, bounds, `hidesSpot` at 150 spots, standing things, a camera target, teleport, the backdrop, `replaceBuilding`) Phase 05: the Green Zone's pure rules over their tables (the 16 flee angles and 9,220 flee choices on LEVEL_1 and two small maps, every choice and draw count equal; the bark cone over 13 facings and 4 cones; the attack and pollution directors stepped; every treat group's shape, turns and the LEVEL_1 park against the TS golden `greenZoneTreats.json`; hide spots; the ambush's sequence for many seeds and its exact boundaries; off-screen entries), the actor's 19 behaviour traces (idle, patrol, chase, flee, follow with and without a trail, wander, flail, goto, fly, mounted, knockback, emotes; discrete fields and draws exact, the largest difference 2.8e-17), the critters' and items' traces (cats, balls, Bagnaskiz, treats' bob, poop piles spreading their dirt: exact), the effects' and the HUD's drawing as PIXI's Graphics instructions and their layouts upright and sideways, exact. Scripted replays, bit-identical to the TS: the 120-second run of the real Rules, Threats and Ambush on LEVEL_1 (7,200 steps: positions, health, stats, the dirt checksums, the draws and every event), a 4,200-step run to the game over, barkBack's own walks, and the walk scene's first 600 steps and its attack (green_zone_scene) |
| Traces at parity (tier 2), by sub-level; those held to tier 3 by float noise at a boundary or a TS load at a batch's end, with the step | **The Green Zone walk (1.0) at parity** (phase 05, `npm run godot:trace -- --greenzone --inputs=<file>`): `greenzone-walk.json`, 7,200 steps, and `greenzone-ambush.json` (made by `scripts/godot/route_inputs.mjs`: treats, a drink, a poop, pees, the band's ambush with two bark-backs, Bagnaskiz's attack routed with three hits, a cat, a ball, the exit), 2,882 steps: no difference at all (the largest continuous difference: none), draws equal at every step (17,378 and 15,909). No story sub-level yet (the Godot side of story traces comes in 07); the TS side of 1.1 was traced in phase 04. Phase 06: `--skip=game` plays the walk through the flow (WalkFlow.play, as main.ts): both traces again with no difference at all (7,200 and 2,882 steps) |
| Playtest report vs `docs/baselines/playtest-*.md` (tier 3) | not run (the Godot playtest comes in 09); the TS reproduces the baselines (phase 01) |
| Screens side by side (tier 4) | Phase 02 (`docs/screens-godot/compare/`): CONTROLS upright and sideways identical to the TS's (100.00 %); OPTIONS upright: every text pixel identical, 929 frame pixels one level apart (the TS's frames are drawn at alpha 0.9 over the title's park, the port's over the debug menu's black), the backdrop otherwise (the park); OPTIONS sideways the same, and its ART row differs because the TS capture `docs/screens/landscape/p-options.png` is stale (ART: CURRENT where the fresh default and the baseline say NEW (TEST)). The filter cards (glitch, text glitch, title glitch, blur) look alike; the noise picks other rows and columns (SwiftShader and llvmpipe evaluate sin of large arguments differently), the blur within 2/255. Phase 03: the sprite viewer next to the TS's (`docs/screens-godot/compare/sprites-*.png`; TS references without a baseline captured by `scripts/godot/ts_shots.mjs` into `docs/screens-godot/ts/`): Zampanò 91.2 %, a 120 px man (the bishop) 99.4 %, the Doge 95.9 %, Bagnaskiz 89.9 % identical; background, title, headings and labels identical; every cell the same frame, direction, anchor and scale; the differences are the tiny scaled figures (scale 0.375) rounding exact half pixels and texel ties otherwise (Deviations). Phase 04: the stage walks against their TS twin (`scripts/godot/stage_walk.ts`; `docs/screens-godot/compare/stage-*.png`, `gz-walk-curved*.png`), pixels identical within 8 per channel: 99.98 to 99.99 % on every stage sheet, upright and sideways, both banks (stage-greenzone, -venice, -city, -stmarks, -lido; exactly identical 96.1 to 99.1 %): the same tiles, floor designs, buildings and labels, apron, camera and Zampanò; the rest is blending (terrain-detail edges, the translucent joystick and button fills, 8-bit against float) and 7 to 11 pixels of the BARK and PEE rings. `gz-walk-curved` against its twin 99.92 % within 8 (65 single pixels where the curve shader's texel ties fall otherwise), sideways 99.94 %; against the lock baseline 85.76 %, which has the Green Zone's HUD, treats and radar the stage walk lacks until 05. The phase file's `docs/screens/environments/` are full story scenes (costumes, HUD, cast): not like for like, so the twin is the reference Phase 05: the gz-* lock shots (`docs/screens-godot/compare/gz-*.png`, against `docs/baselines/`), each the same moment of the walk (Zampano, the HUD's numbers, the treats, the band, the banner): within 8 per channel 99.98 % (gz-walk, gz-behind-tree, gz-warning, gz-poop, gz-attack-title, gz-cat-ball, gz-ambush-voices, -waiting, -now, -rush, -scare, -after), 99.94 % gz-bark, 99.89 % gz-pee, 99.51 % gz-hud (a bone popping at a fractional scale and particles 1 px apart: PIXI rounds each vertex, Godot snaps the origin), 86.78 % gz-attack (the attack glitch's slices and noise on other rows: phase 02's known GPU difference); gz-walk-curved against its lock 99.93 %, sideways against the TS's real walk (ts_shots.mjs now shoots it) 99.94 %. Phase 06 (`docs/screens-godot/compare/`): the title, the edition's title (TEST: THE GREEN ZONE) and their sideways twins: the lettering, CRUSADER, the tag, the portrait, the rows, INSERT BRAIN's counter, the beam and SUPERVOID.CODE in the same places and colours; 70 to 74 % within 8 (the rest the backdrop's film grain and dust, the title glitch's noise on other pixels: phase 02's known GPU difference; the blur and the park under it match); OPTIONS 99.97 %, CONTROLS 100 % (and sideways 99.27 %, 100 %); the walk's screens against their TS twins made by the same calls (ts_shots.mjs: the briefing as the story's 1.0 opens it; the baselines came through the story's card, with SKIP SCENE and CONTINUE): gz-briefing 99.99 %, gz-pause 99.99 %, gz-game-over 99.99 %, gz-level-end 99.03 % (its stars a pixel apart: the half-pixel rounding of scaled sprites, phase 03), gz-snap 99.40 % and gz-supervillained 97.04 % (the halo's blur edges and the scaled logo's texels), sideways 99.03 to 99.99 %; gz-briefing against its lock 99.18 % (the park under it); gz-card is the story's card (09) |

## Speed

Phase 04, step F: the stage walk (`--runner=walk --stage=<key>`: 600 steps on a scripted joystick, walking and running,
view 200 x 430) in this container (4 cores), ms mean / 95th percentile, the first frame apart. "Logic" is one step of the
walk (World.begin_step, the intent, the movement, World.end_step); "render" the game's drawing per frame (World.render,
the controls); "whole" the frame of the tree (headless: no drawing; under Xvfb: Godot drawing with llvmpipe, a software GL
on the CPU, the window 400 x 860 at 2x).

| Stage (entities) | Headless logic | Headless render | Headless whole | Xvfb render | Xvfb whole | Build |
|---|---|---|---|---|---|---|
| Green Zone (821) | 0.37 / 0.43 | 1.35 / 1.64 (curved 1.47) | 2.0 / 2.4 | 1.5 / 2.5 | 9.8 to 10.5 / 12.8 to 13.8 | 0.45 s |
| venice (775) | 0.38 / 0.55 | 1.61 / 2.05 (curved 1.99) | 2.2 / 2.8 | 1.8 to 2.5 / 3.4 | 9.3 to 12.6 / 12.4 to 15.8 | 0.23 s |
| city, 96 x 72, 660 buildings (2,565) | 1.3 to 1.7 / 1.7 to 1.8 | 3.6 to 4.2 / 4.2 to 4.6 (curved 4.0 to 4.9 / 4.7 to 6.6; globe 3.7 to 4.3) | 5.2 to 6.2 / 6.4 to 6.9 | 3.5 to 4.2 / 4.9 to 5.8 | 12.6 to 15.2 / 16.0 to 19.9 | 0.9 to 1.0 s |

(Ranges: several runs on 2026-12-16, by the workflow's agent and again by the session on the committed tree; the
container is shared and noisy.) **A frame of the city is under 8 ms in the container** (the game's own work: logic plus
render, mean 5 to 6 ms, 95th percentile 6.4 to 9.7 ms curved), **except** these, with the reason:
- the first frame (45 to 90 ms) and the step where the view first passes the map's bottom edge (step 291 of the walk:
  19 to 32 ms): the apron's lazy cover (25 ms for 896 tiles on the first frame, about 35 us a tile: the terrain edges and
  decor of ground outside the map). The TS does the same lazy work on the same frames; memoizing out-of-map ground is in
  `docs/BACKLOG.md` (output-neutral; spreading it over frames would change what a frame draws, after the switch-over);
- the first deep-water tick (step 42, 8.4 to 11.6 ms): the water's frames named and looked up for the first time;
- now and then one more frame at 8 to 10 ms in a noisy run (different steps from run to run: the container's noise).
Done in step F, output-neutral: World.render's cull loop written out without allocation (the city's render from 7.3 to 8.0
ms down to 3.6 ms headless) and the animated tiles' frames looked up once per tick (`MapRenderer._animate`: the city's
deep-water tick from about 5 ms of work to under 3 ms; 11 to 13 frames of 8.0 to 10.7 ms per walk before, one after). Under Xvfb most of the whole frame is llvmpipe rasterising
on the CPU (the Green Zone: about 2 ms of game, 8 ms of drawing); the phone's GPU is what counts: the owner's report on
DEBUG > STAGES, city, decides whether the drawing needs work (Entity.sync setting only what changed, in the backlog).

Phase 05 (no step of its own measures the walk; noted for the phone): the Green Zone walk headless, 7,200 steps of
`greenzone-walk.json` through the trace runner (each a logic step of the whole walk: Rules, Threats, the Ambush, the
effects, and a render of the World, the HUD and the controls, plus a JSON line): 26.4 s with the boot, about 3 ms a step.
The walk's start lays the park's 160 treats (`Placement.place_treats`): about 240 ms on the desktop in GDScript (the TS
does it in a few ms), and `AmbushEntry.offscreen_entry` takes 1 to 3 ms (20 to 30 ms when it finds no spot outside the
view) three times at the band's NOW!: watch both on the phone (Open issues).

## Open issues

One line each: what, where, since which phase, who must act (a session or the owner).

- `godot/tests/fixtures/` is 40.8 MB, over the plan's "about 30 MB" (phase 05 added 13.5 MB of behaviour traces and
  records as JSON): make the biggest binary (`binary()` of `_lib.ts`) or hashed when a phase touches them. Since 05; a
  later session.
- The walk's start lays the park in about 240 ms on the desktop (`Placement.place_treats` in GDScript) and NOW! looks for
  three entries off-screen (up to 30 ms each): the owner's phone says whether the walk's start or NOW! hitches. Since 05;
  the owner.
- `floori(NaN)` is CPU-dependent (INT64_MIN on x86-64, 0 on ARM64, inside the map): no NaN reaches an index today;
  JS's `Math.floor(NaN)` fails every bounds check. Since 05 (found by a review); after the switch-over (BACKLOG).
- landscapeWalkHud's 26 remaining it()s (the walks' and the story notices' sideways layouts) need `noticeStack` and
  `ui/minigames/sideways`: phase 07. The Godot side of story traces (`trace.gd` with `--story=X.Y`): phase 07.
- The TS smoke's walk checks run on the real-time page loop with wall-clock waits, so a few of their figures vary from
  run to run (piles, the band's distances); the Godot group steps them (60 steps a second). Both pass. Since 05.
- The test runner's total ("N failures") counts failing check messages, not failing tests. Since 01 (found in 05).

- `snap_2d_vertices_to_pixel` (project.godot and the SubViewport) moves the edges of a rectangle drawn at a half
  pixel one pixel right of where PIXI draws it. Phase 02's and 06's screens round every rectangle (the title's, the
  pause's, Level End's boxes compare identical); the paper cards of COUCH and GLOSSARY (09) must be compared side by side
  for it. Since 02; phase 09.
- The runners do not fix the date and the time zone as the TS harness does (`FIXED_NOW`, 1 January 2026 UTC): the
  captures that show a saved date (COUCH, 09) need it (no phase 06 screen shows one). A bare `--seed` gives seed 1
  (scripts/playtest.mjs reads it as NaN, 0). Since 02; phase 09.
- The TS capture `docs/screens/landscape/p-options.png` is stale (it shows ART: CURRENT; the baseline and a fresh game
  show NEW (TEST)): the sideways OPTIONS sheet differs on that row whatever Godot draws. TS screenshots are not
  re-recorded during the port; noted for the owner. Since 02.
- The owner's phone (model, Android version) is not known yet: asked in phase 00's report. Since 00; the owner.
- The cloud environment `supervillained-vg1-mod1` has not been used yet: the sessions of phases 01 to 06 were started in
  "Default" (which has no setup script, so `npm run godot:setup` installed the toolchain, about three minutes). Start the
  next session in `supervillained-vg1-mod1`; its stored setup script lacks phase 03's ffmpeg and Pillow (`godot:setup`
  adds them; a session running there can update the stored text). Since 01; the owner.
- Pillow is not pinned: the title frames' key in `frames.json` holds Pillow's version, so another Pillow makes the frames
  again (`test_title_anim.gd` checks them against the TS within bounds). Since 03; phase 17 pins it if it ever drifts.
- The title's frames are made synchronously at boot: about 0.2 s upright and 0.7 to 1 s at a sideways width on a desktop
  (more on a phone; the TS decodes them while the title already shows). The title exists since phase 06: the owner's
  phone says whether the boot or turning the phone sideways on the title hitches. Since 03; the owner.
- Scaled sprites on exact half pixels round otherwise than PIXI's (Deviations): seen in DEBUG > SPRITES only so far; compare
  wherever later phases draw a sprite scaled. Since 03; phases 04 and later.
- The web export's audio (sample playback mode: paused streams, playback position, pitch) is not checked yet: the web
  smoke (06) plays the edition's web build with no console error, but headless Chromium hears nothing; the disco lights
  follow the title music's position (AudioEngine.music_position), unchecked on the web. Since 03; phases 10 and 11 (the
  band, the beat games), or the owner on a phone's browser. The audio clock counts 1/60 s steps: listen to the band's funk
  loop when it comes (phase 10).
- What the conventions lint cannot see (it reads text, not types): Godot's maths through methods in drawing code
  (`Vector2.length()`, `angle()`, `rotated()`, `from_angle()` use Godot's sqrt, atan2, sin, cos) and `str()` of a float;
  each session's side-by-side review checks them by eye. Since 01; every session.
- The owner's phone has not run a stage walk yet: the speed numbers above are the container's (headless and llvmpipe).
  DEBUG > STAGES on the phone (the city, curved) says whether the drawing needs work. Since 04; the owner.
- The curve's SubViewport and shader are checked by fixtures for every drop and reach, but their pixels only by the
  screenshots under Xvfb (the canvas transform exists only in the scene tree): watch the curved look on the phone. Since 04.
- The stage walk's apron fill (`StageWalkScene._apron_fill`) is a private copy of `story/engine/stage.ts`'s `apronFill`
  until phase 07 ports `stage.gd`: then use that and drop the copy. Since 04; phase 07.
- Phase 07: the story stage's `curve: () => this.scene.game.worldCurve()` closure captures the scene, a reference cycle in
  Godot (scene -> World -> WorldCurve -> lambda -> scene): pass `game.world_curve` (a Node's bound method) or a weakref.
  Since 04; phase 07.
- `hidesSpot`'s exact-equality boundary (`>=` against `>`) is not covered by a fixture (a mutation survives): the TS rule
  tests come with `venicePlan.test.ts` in phase 10. Since 04; phase 10.
- Time: the unit suite takes about 4 min 45 s (phase 05; 2.3 min in 04) and `godot:verify` about 12 min (the stages smoke
  85 s, the walk group 11 s); `test.sh`'s timeout went from 300 to 900 s in 05. Since 04; the phases that add long
  replays (08) watch it.
- The debug APK is 103 MB (arm64 only): it packs all the shipped art `sync_art.py` copies (98 MB, 40 MB of it music)
  although the hello screen shows one sheet. Expected (every later phase uses the art); phase 17 looks at the release
  builds' size. Since 00; phase 17.

- The full game's title before the story: NEW GAME, CONTINUE, COUCH and GLOSSARY open the DEBUG menu in a debug build
  (only click in a release build), OPTIONS' LEVELS (REPLAY) and WONDERS BOOK do nothing, Level End counts a new
  campaign's coins (0) beside the run's; the story's half of Flow (StoryFlow, SKIP SCENE, CONTINUE into 1.1, the story's
  autoPause) and `gz-card` (the story's card, a lock capture) come in phase 09. Since 06; phase 09.
- The title's lettering and footer glow keep rendering their SubViewports while the title is hidden under a menu (PIXI
  draws nothing then): time only; the owner's phone says whether OPTIONS over the title is slower. Since 06; the owner.
- The edition's app uses the full game's icon (as the TS's edition: its Gradle flag changes the id, the name and the APK
  file only). Since 06; the owner, if he wants another.
- `scripts/godot/edition_filter.py --check` (in verify) fails after an art delivery adds or removes a file of public/
  until the script is run again (the filter lists files): the art delivery prompt's `godot:prepare` and verify say so.
  Since 06; every art import.

## Deviations from the TypeScript game

None in the game's rules. Phase 02's, each written in `DECISIONS.md` ("Phase 02 (runtime core) on the way"); none needs
the owner's OK unless he says so:
- `Game` is a node made by `Boot`, not an autoload (the plan said autoload; autoloads also start under the test runner).
- The view's background is the TS app's dark green (`#0c3a10`), not black; the window around it is black.
- Headless runs use a 400 x 860 window (or `--size`); every runner counts as a touch screen and seeds the random stream.
- The pixel font is the atlas the browser drew (no monospace fallback); a glow pixel may blend under one level apart on
  screen (unpremultiplied texture).
- Saves are JSON files under `user://storage/`; three in 651 number texts are spelt otherwise than JS spells them (same
  numbers); a saved date across a summer-time change reads one hour off.
- Phones: LANDSCAPE turns the app with the sensor while keeping the rotation lock (the Capacitor app used USER); links
  open for http and https only; a desktop with a touch screen counts as one; the mouse's back and forward buttons do
  nothing.
- Every build opened on the DEBUG menu until the title existed (phase 06); since phase 06 both editions open on their
  title, and the DEBUG menu is a debug build's, behind the title (below).

Phase 03's, each written in `DECISIONS.md` ("Phase 03 (assets and audio)"); none changes a rule of the game, and the owner sees
only the last one, in the DEBUG menu:
- The placeholders are baked into pages (`godot/art-baked/placeholders/page_NN.png` + `index.json`, each drawing once), not
  one PNG per drawing under `<bank>/<palette>/`; the registry fixtures are `registry_<bank>_<palette key>` (FNV-1a of the
  palette's canonical JSON) plus the boot, cast and building builds, a dump area (`assets`) so `godot:dump:check` polices them.
- No fallback figure for a delivered character (none is drawn by the TS: every sheet loads), and no drawing for a palette
  no bank gives: either shows the registry's white texture and warning where the TS would draw.
- Textures are regions of the loaded PNGs (no copy, no atlas pages); straight RGBA where the TS reads through a
  premultiplied canvas (a translucent pixel may differ by one step).
- Loading is synchronous (a bank, the sheets, the title's frames, the recordings): no "old bank until the new one is
  decoded" state; failed loads' texts are the TS's or Chromium's.
- The title's frames are made offline by Pillow at twice the largest upright width; wider titles (sideways) are resized up
  from them, a little softer than the TS's.
- Sounds are baked to WAV (22,050 Hz; the bucket at 48 kHz from ffmpeg's decode); leading-silence trims from a measured table;
  the audio clock is the logic clock (a delayed sound starts up to 1/60 s late); a voice stopped before it starts never
  plays.
- Scaled sprites on exact half pixels (DEBUG > SPRITES, scale 0.375) may sit 1 px apart or pick a neighbouring texel:
  Godot rounds deterministically, PIXI on SwiftShader irregularly.

Phase 04's, each written in `DECISIONS.md` ("Phase 04 (world)"); none changes a rule of the game, and the owner sees them
only in DEBUG > STAGES:
- The curved world draws the ground layer into a SubViewport shown through the curve shader (PIXI filters the layer); a
  few single pixels fall otherwise where the GPUs break texel ties.
- The painter's sort is applied as the object layer's child order (`move_child`), not `zIndex`; the cull loop is written
  out without allocation (exact while no entity overrides `screenRect`).
- Entities keep the TS's doubles (`pos_x`, `pos_y`); `destroy()` frees with `queue_free()`; `World`'s throws are
  `push_error` with the TS's message and a return; a building whose drawing is narrower than its footprint logs one error and
  stops at the first column, as the TS's throw.
- The map renderer's chunks draw records in `_draw()`; an animated tick's textures are looked up once (same textures and
  order); the backdrop is a grid of region draws.
- `SvGraphics` strokes with Godot's polylines (corner pixels may differ from PIXI's mitres); a container's alpha applies
  after the fill's byte cut (one level apart at most): the touch controls' pixels are tier 4.
- DEBUG > STAGES is a development aid (README D13): Zampanò in his plain skin, the touch controls, no HUD, rules or foes;
  its Back closes to the list (to a new DEBUG menu when opened alone); `Sv.world()` now reads the topmost scene holding a
  World, as the TS's `__sv.world()`.

Phase 05's, each written in `DECISIONS.md` ("Phase 05 (Green Zone play)"); none changes a rule of the game, and the
owner sees only the first two, in the DEBUG menu:
- The walk stands alone until phase 06: DEBUG > GREEN ZONE (and `--skip=game`) plays it as `WalkFlow.play` would; its
  end, its game over, MENU and Back go back to the DEBUG menu (no Level End, Game Over or pause screens yet).
- The attack glitch goes through a SubViewport shown with the glitch shader (PIXI filters the world's root); its noise
  falls on other rows than the TS's (phase 02's known GPU difference).
- The walk's controllers get `GameScene.Access` (the scene's map, player, events, add and remove), not the scene: no
  reference cycle; the tests' fakes extend the real classes.
- Names Godot owns: the TS's `Popup` record is `Popups.PopupEntry`; `SvGraphics` has no ellipse, so
  `RingLayer.EllipseGraphics` adds PIXI's (the rings, the hide marker, the magnet rings).
- Event payloads are Dictionaries with the TS's keys ("" for an undefined label); a node keeps -0 where PIXI keeps +0
  (same pixels); a sprite at a fractional scale is placed and sampled a pixel apart (the popping bone of gz-hud).
- The replays' dirt checksum hashes the tiles changed in each step (the whole field every 600 steps); the unit suite's
  timeout is 900 s (it takes about 4 min 45 s).

Phase 06's, each written in `DECISIONS.md` ("Phase 06 (Green Zone edition)"); none changes a rule of the game, and the
owner sees the first two:
- The full game's title before the story (phase 09): its story rows open the DEBUG menu in a debug build; LEVELS
  (REPLAY) and the WONDERS BOOK do nothing; Level End counts a new campaign's coins (0) beside the run's.
- The DEBUG menu behind the full game's title in a debug build: a finger held two seconds on the SUPERVILLAINED
  lettering, or F2 (automation/debug_gate.gd); Back and Escape close it; none in the edition.
- One main scene, two entries: main.gd loads `main_green_zone.gd` or `main_game.gd` by its path.
- The edition's files: every resource minus an exclude list written from the edition data (`edition_filter.py`); every
  script shipped (unreached ones never loaded); the banks' cut manifests from the data dump (`godot/data/edition/`).
- Container filters through SubViewports (`FilterStack` on the walk's world root; the title's lettering, footer glow and
  the snap's halo), frames recomputed at layout rather than at every render.
- Loads at once: the title's portrait frames and the snap's picture (the TS's snap waits for a promise that lands after
  the frame's or the batch's steps).
- PIXI's 'add' blend is BLEND_MODE_ADD, the shine's stencil mask `clip_children` (the same pixels on the opaque view).
- A scene made and never pushed frees its root with it (SvScene's NOTIFICATION_PREDELETE).
- Automation: groups and recipes start from the title; recipes for a page at `?skip=game` reseed the stream; the gz-*
  screens are compared with TS twins made by the same calls; the web smoke plays by keys with wall-clock waits.

## TS changes since the port began

None yet (phases 01 to 06 checked: `origin/claude/gifted-lovelace-ftvgq0` has no commit `godot-port` lacks; the working branch's `zips/Venice_Art_Complete.zip` upload of 2026-12-15 is byte-identical to the one already on `godot-port`). Each: a commit that changed the TS game or its art on `godot-port` (an art delivery, a merge from another
branch), the TS files it changed whose ports were brought in line (`phases/COMMON.md`, "Start", step 6), and whether
`npm run godot:dump`, `godot:bake` and `godot:prepare` were run after it.

## The owner's answers

The open questions of `README.md`, section 11, and anything a session asked: the question, the answer, the date.
Until answered, the defaults of section 11 hold.

- The cloud environment `supervillained-vg1-mod1` (SETUP.md, section 3): approved on 2026-12-15 (phase 00).
- Section 11, questions 1 to 8: not answered yet; the defaults hold.

## Session log

| Date | Phase | Result | Commits |
|---|---|---|---|
| 2026-12-15 | 00 | done in one session: `godot-port` created from `4caf442`; Godot 4.8 toolchain (`scripts/godot/setup.sh`, 1 min 42 s on a fresh container); `godot/` project, runner and settings test (9 tests); art sync (236 files, 98 MB, the animated WebP marked Skip); the port key; presets "Web" and "Android"; `godot:setup/prepare/test/web/apk/release/verify`; the hello screen (upright and sideways shots, byte-identical on repeat); web export loaded in Chromium with no errors; debug APK signed by the port key; the kit's `BRANCH` = `godot-port`; the environment `supervillained-vg1-mod1` approved. An independent review (three reviewers, three verifiers) found 8 points: the gate's names for the edition and tools-data checks, the parse list (deleted and accented files, an empty list), the sync's order (a file turned folder) and its Skip rule's anchoring, an APK signed by another key passing, the hello clock, the adaptive icon; all fixed. `npm test` (1801) and `npm run build` pass; `src/` unchanged | `8679d58`, `4300328`, `5666b9b`, and this ledger |
| 2026-12-15 | 01 | done in one session (in the "Default" environment: `godot:setup` installed the toolchain). Step A: the dump framework (`scripts/godot/dump/run.mjs`, `_lib.ts`, the page or Node), `gen_config.ts` writing `config.gd` (3 of 947 leaves as quotients, found by `config_readback.gd`), `test_config_lock.gd`; `check_bits`, `check_near`, `check_abs`. B: `JsMath`, `JsNumber`. C and D, by six parallel agents each followed by a side-by-side reviewer: `Rng`, `SvRandom`, `StableSort`, `Emitter`, projection, depth, curve, keptPlace, color, resample, with their dumps and tests. E: the conventions lint. F: `ts_trace.mjs`, `trace_diff.mjs`, the TS baselines reproduced. Then an independent review of the foundations (four lanes) found and fixed: `to_fixed` past 31 decimals, `to_str` of some integers above 2^53, two parse edge cases, stale-area checks of the dump, binary fixtures, the measured float-literal rule (Godot is not exact even for some short literals: `1.0e-300`), calls split over lines in the lint, the trace's `sub` field. `npm test` (1801) and `npm run build` pass; `src/` unchanged | `000b046`, `888db28`, `99753a3`, `0df9834`, `9d17430`, and this ledger |
| 2026-12-16 | 02 | done in one session (in the "Default" environment: `godot:setup` installed the toolchain). The work in two workflows of parallel agents, each package ported 1:1 and then reviewed side by side with its TS by another agent: core app and state; the pixel font, text and logo (Canvas2D reproduces Chromium's canvas compositing exactly; `godot:bake`); the scene stack, the transition and the four shaders (filter cards against the TS); the input; `Game`, `Boot` and the phase 03 stubs (the session's own); the widgets and the first screens; the automation (Args, Sv, Runner, ScreensRunner, Smoke, the DEBUG menu, `main.gd`, `godot:shot`, `godot:screens`, `godot:compare`, `godot:smoke`). Fixes from the reviews: quadratic string building in the UTF-8 reader and the JSON writer, Storage's `undefined`, tighter settings comparisons, PIXI's addChild and destroy semantics in the scene stack, NaN truthiness in the blur, pointers off the canvas, a fill's alpha cut to a byte as PIXI does, every runner a touch screen. Found: GDScript merges a function's `0.0` and `-0.0` literals (two phase 01 tests fixed, the lint refuses `-0.0`); the parse check knows no autoload names. Checkpoint pushed after step F (`fe70bfd`). APK (version 20, port-02, the port key) and web export (the DEBUG menu in Chromium, no console error) built; `npm test` (1801) and `npm run build` pass; `src/` unchanged | `2c45838`, `fe70bfd`, `e327c4a`, and this ledger |
| 2026-12-16 | 03 | done in one session (in the "Default" environment). The work in three workflows of parallel agents, each package ported 1:1 and then reviewed side by side with its TS by another agent, with a design note for the formats they share; then a read-only completeness check. A: the data export (`godot/data/`, 41 files: the 33 stages and the Green Zone map, themes, plans, level 1, the manifest, the brief's strips, the edition lists). B: `tiles`, `level`, `map` with every map's parse fixture. C: the placeholder bake through the real TS builds (drawings told from delivered art by identity, deduplicated into pages) with the registry fixtures of every build; the manifest side; the building catalogue, PixelBuffer and the labelled block (pixel for pixel). Checkpoint pushed (`a4d11c3`, verified in a clean worktree). D: the Textures registry, build, both banks, terrain, landmarks, downscale, the title's frames (Pillow); every TS build's registry rebuilt equal. E: the synth (bit-exact), the sounds baked (`godot:sounds`), the AudioEngine. F/G: the sprite viewer, DEBUG > SPRITES, SOUNDS, ART, smoke groups textures/sprites/sounds, the viewer next to the TS's. Fixes from the reviews: a 0-size PixelBuffer's error, three engine bugs (an early medieval track never started, a freed player kept for resume, a second suspend losing the first), a frame number past int64 slipping through the bounds check, the viewer's headings read back as float32, the sounds smoke leaving the engine unlocked, title frames' transparent pixels keeping a colour, tests that compared too loosely. ffmpeg and Pillow joined `setup.sh`. APK version 30 (`port-03`, 107 MB, the port key); `npm test` (1801) and `npm run build` pass; `src/` unchanged | `a4d11c3`, `1477830`, `4dbd4cc`, and this ledger |
| 2026-12-16 | 04 | done in one session (in the "Default" environment: `godot:setup` installed the toolchain). First the data loaders (`levels.gd`, `story_maps.gd`; the data dump gained the story maps' order). Then two workflows of parallel agents, each package ported 1:1 and reviewed side by side with its TS by another agent: A, the map's tests, the apron, topology, terrain frames for every tile, level and the exit landmarks; B, the entities, Zampanò (his 30-second walk, rest and ride replayed bit-exact), needs and stride; D, the touch controls and `SvGraphics`' paths; C, the camera (traces bit-exact), the map renderer, the curved world (a SubViewport through the shader) and the World; E, DEBUG > STAGES, the walk runner, the smoke group `stages` (204 walks: both banks, flat, curved, globe), the stage screenshots and their TS twin. Fixes from the reviews: building columns kept looping after a failed one (errors and orphan nodes); test gaps closed (rest replay, the needs' it()s, chevrons, standing things, a camera target, teleport, the backdrop, `replaceBuilding`, the walk's touch controls and `begin_step`), each shown by a mutation the old tests let through. Step F: the city's render from 7.3 to 8.0 ms to 3.6 ms headless (the cull loop without allocation, the animated tiles looked up once); the remaining slow frames are the apron's lazy cover (Speed). APK version 40 (`port-04`, 107 MB, the port key); `npm test` (1801) and `npm run build` pass; `src/` unchanged | `6740431`, `285c14c`, `622105b`, `b8f4ee0`, and this ledger |
| 2026-12-16 | 05 | done in one session (in the "Default" environment: `godot:setup` installed the toolchain). The work in seven workflows of parallel agents, each package ported 1:1 and then reviewed side by side with its TS by another agent: A, the pure rules (threatLogic, placement and scoring, events, tipQueue, hideSpot, ambushLogic and ambushEntry); B, the actor (the CombatRules stub) and the critters and items, with behaviour traces; D, the effects and the HUD; C, Rules, Threats and the Ambush, barkBack and the scripted replays (bit-identical: the 120-second run, a run to the game over); D, the walk's scene, its effects hub and audio, DEBUG > GREEN ZONE, `--skip=game`; F, the smoke group walk and the gz-* screenshots; then the documents. The session's own: the route generator and the ambush walk's inputs, the trace runner and `trace.sh` (both Green Zone traces with no difference at all: 7,200 and 2,882 steps), the checkpoint verified in a clean worktree and pushed (`2adaf6f`), a test order-dependence fixed (the DEBUG menu's stages test built on an unloaded bank once the new suites built the textures first: 864 warnings), the unit suite's timeout 300 -> 900 s, the TS twin of gz-walk-curved made the real walk. Fixes and test gaps from the reviews: a stable-sort requirement untested, six ambush boundaries no fixture landed on, Bagnaskiz's idle clip, the attack effects' update order, a typing of Threats' rules and band. APK version 50 (`port-05`, 107 MB, the port key); `npm test` (1801) and `npm run build` pass; `src/` unchanged | `0c66bc4`, `2adaf6f`, `2d9b09c`, `db7a521`, and this ledger |
| 2026-12-16 | 06 | done in one session (in the "Default" environment: `godot:setup` installed the toolchain, the templates' download retried once after a connection reset). The session's own: the walk flow (walkFlow, confirmOver, greenZoneFlow, Flow's walk half), main.gd split into a dispatcher and the two entries (main_game.gd, main_green_zone.gd) so the edition never loads a full-game class, `FilterStack` for the world root's filters (it replaces WorldGlitch), the edition's data module, the cut bank manifests from the dump, the presets "Web Green Zone" and "Android Green Zone" with `edition_filter.py`, the DEBUG menu over the title (debug gate: a long press on the lettering, or F2), storyOptions ported early, the smoke group menus-walk (the TS edition smoke's play-through, both editions), the screens recipes and their TS twins, the web smoke, the tests of the edition, the flow and FilterStack. A workflow of parallel agents ported the title package with the disco lights and the walk's overlays, each reviewed side by side with its TS by another agent: no defect in the twelve source files; the reviews added the filter frames against PIXI's own FilterSystem and the overlays' input replays. Found and fixed: a FilterStack chain built off the tree drew nothing (a node's `tree_entered` comes before its children enter: the title's backdrop was missing; hooked on the innermost viewport, and the title sheet now shows the blurred park), canvas offsets set off the tree, a multi-line lambda in call arguments, a test's loop variable keeping scenes alive, the smoke's groups leaving settings to the next, a never-pushed scene's root (now freed with the scene). Both Green Zone traces again with no difference (7,200 and 2,882 steps). APKs version 60 (`port-06`): the full game 107 MB, the edition 37 MB, both signed with the port key; the web edition smoke-tested in Chromium; `npm test` (1801) and `npm run build` pass; `src/` unchanged | `d79b8eb`, 10c07c3, and this ledger |
