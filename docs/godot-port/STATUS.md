# Godot port: status

The ledger of the port. **Every port session reads this file first and updates it last**, in the same commit as
its work. Plain words: the owner reads it too.

## Now

| | |
|---|---|
| Current phase | **11 Mini-games I, level 4: not started** (10 Fights, the band, levels 2 and 3 done on 2026-12-17) |
| Next prompt to run | Phase 11 (`docs/godot-port/PROMPTS.md`), in a session started in the cloud environment `supervillained-vg1-mod1` (below: phases 01 to 10 were all started in "Default", phase 10's again) |
| Integration branch | `godot-port`, created by phase 00 from `origin/claude/gifted-lovelace-ftvgq0` at `4caf442` |
| TS reference | `claude/gifted-lovelace-ftvgq0` at `4caf44299027962df7942fdcc708367497424c28` (2026-12-15, the commit that added this plan); its `src/` is identical to `42b8657`'s (checked: no difference) |
| TS fixtures | computed in the harness's Playwright Chromium by default (where the game boots; a pure dump may run in Node); no version pin: the comparisons allow an ulp or two of difference (README, D8) |
| TS baselines | **reproduced** on 2026-12-15 (phase 01) and again on 2026-12-17 (phase 09): `npm run lock -- check playtest save` exit 0, "the locks hold: identical to the baselines": both playtests ("first", "random": 579,561 and 582,175 Math.random draws, 36 sub-levels, ending KNIGHT) and both saves identical to `docs/baselines/`, in 9.7 and 10.1 min. Phase 14 checks again; if one ever fails, tier 3 compares with the live TS's reports (README, section 6) |
| Config literals | 3 of the config's 947 leaves are written as exact quotients in `config.gd` (`LOOP.STEP`, `PLAYER.FACING_HYSTERESIS.EXACT_CLEAR`, `ENERGY.IDLE_RECOVERY_RATIO`: Godot's parser reads their shortest text to other bits); every leaf proven bit for bit by `test_config_lock.gd` |
| Godot | 4.8-stable, standard build: `4.8.stable.official.6b1d9928d`, pinned in `scripts/godot/setup.sh` (`GODOT_VER=4.8`); export templates `4.8.stable` (web, Android, Linux); Android SDK platform 36, build-tools 36.1.0; JDK 17 |
| Port signing key | `godot/keystores/port-debug.keystore` (alias `androiddebugkey`, password `android`), made in phase 00: `CN=SUPERVILLAINED port debug, O=SUPERVILLAINED, C=IT`, SHA-256 `3809f9af991201dd87b4c3b525fe921ca17695efe542462ef82f80e87deaeea3`. Every APK must show this digest (`npm run godot:apk` prints it) |
| Cloud environment | `supervillained-vg1-mod1`, created on 2026-12-15 with the owner's approval: personal, for this repository, its setup script the text of `scripts/godot/setup.sh` as committed in phase 00, network limited to SETUP.md's hosts plus package registries and MCP servers. Not run by a session yet: the sessions of phases 01 to 09 were started in the "Default" environment (phase 07's again, on 2026-12-16), where `npm run godot:setup` installed the whole toolchain (apt packages, Godot, templates, SDK; about three minutes). Start phase 08 in `supervillained-vg1-mod1` (the owner picks the environment when starting a session); its first session confirms the toolchain was there (`npm run godot:setup` then says "present" for every step). Phase 03 added ffmpeg and Pillow to `scripts/godot/setup.sh`: the environment's stored copy (phase 00's text) lacks them, and `npm run godot:setup` adds them in any session; the stored script can be brought up to date by a session running in that environment (`update_environment`) or by the owner in its settings |
| Fixtures size | 68 MB (749 files; phase 10 added 4.9 MB in 5 areas: fight 3.5 MB (19 scripted fights, their continuous values binary), band 1.0 MB, levels_2_3 0.2 MB, errand and venice_plan 0.1 MB each; phase 09 added 4.6 MB, phase 08 6.1 MB, phase 07 11.4 MB, phase 06 1.4 MB, phase 05 13.5 MB, phase 04's 2 MB and phase 03's 6 MB before them). **Over the plan's "about 30 MB"** (Open issues): the biggest are behaviour traces and layout grids as JSON; a later phase can make them binary or hashed. In git they compress to a fraction (JSON of digits) |
| Last green `npm run godot:verify` | 2026-12-17, phase 10, on the tree of `7720239`: typecheck of the tools; prepare: no parse error; 1830 tests, 0 failures; dump:check (695 fixture files, the data files and config.gd up to date); bake:check; sounds; the edition filter; smoke: every group of the full game (the new trick, toll, band and kit with them), then the edition's; 16 min. `npm test` (1801) and `npm run build` pass |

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
| 07 | Story engine | done | 1 | `ecc271a` | sent: the debug APK (`SUPERVILLAINED-godot-debug.apk`, version 70 `port-07`, 107 MB, opens on the title; DEBUG > STORY UI, behind the title (a finger held 2 s on the lettering), plays the story's dialogue, choices, cards, notices, showcase, visor and fog), the STORY UI sheets upright and sideways next to the TS's (2026-12-16); asked: whether the lines, the choices (by tap) and the cards read and answer as in the current game, upright and sideways |
| 08 | Walks and level 1 | done | 1 (a container restart half way: two workflows resumed by new ones) | `87b7813` | sent: the debug APK (`SUPERVILLAINED-godot-debug.apk`, version 80 `port-08`, 107 MB, opens on the title; DEBUG > PLAY SCENE plays 1.0 to 1.5), the story-1.1 sheets next to the baselines (2026-12-17); asked: whether level 1 reads, walks and answers as in the current game (the bucket, the lessons, the bowl, the ball, the bed) |
| 09 | Story flow and screens | done | 1 | `c73e6ad` | sent: the debug APK (`SUPERVILLAINED-godot-debug.apk`, version 90 `port-09`, opens on the title: NEW GAME plays the Green Zone walk (or SKIP SCENE) and 1.1 to 1.5 in a row, CONTINUE, COUCH, GLOSSARY, OPTIONS > LEVELS and WONDERS BOOK), the phase's sheets next to the baselines (couch, glossary x3, story-pause, story-pause-resumed, story-snap, story-professor, gz-card) (2026-12-17); asked: whether NEW GAME to the end of level 1, the pause's rows, CONTINUE after quitting half way, COUCH and GLOSSARY read and answer as in the current game |
| 10 | Fights, the band, levels 2 and 3 | done | 1 | `7720239` | sent: the debug APK (`SUPERVILLAINED-godot-debug.apk`, version 100 `port-10`, opens on the title: NEW GAME plays levels 1 to 3, DEBUG > PLAY SCENE 1.0 to 3.4, DEBUG > BAND the whole band's page), the Venice sheets next to the TS (both banks and sideways), the level 2-3 lock shots next to the baselines (2026-12-17); asked: whether levels 2 and 3 play as in the current game (the fights, the errands, Venice) and whether the funk loop sounds in time (DEBUG > BAND, PLAY) |
| 11 | Mini-games I, level 4 | not started | | | |
| 12 | Word games, the bridge, levels 5 and 6 | not started | | | |
| 13 | Level 7 | not started | | | |
| 14 | Level 8, the whole campaign | not started | | | |
| 15 | Locks and screens | not started | | | |
| 16 | Tools on Godot data | not started | | | |
| 17 | Platforms and release | not started | | | |
| 18 | Switch-over | not started | | | |

Files ported: 268 of 305 (`FILES.md`: the 13 config files, generated into `config.gd`, the 8 of `core/math` and
`core/util`, phase 02's 37, phase 03's 39, phase 04's 32, phase 05's 32, phase 06's 18, phase 07's 46, phase 08's 19,
phase 09's 13, and phase 10's 11: combat (replacing the stub) and combatMarkers, errand and raiders, ch2 and ch3,
funkLoop, and the band's page: bandPad, bandPage (replacing the stub), focus, loopPlayer).
Tests ported: 85 of 111 done (phase 02's 12, phase 03's 14, phase 04's 9, phase 05's 13, phase 06's 6, phase 07's 13,
phase 08's 9, phase 09's 6, and phase 10's 3: funkLoop, venicePlan, and forage whole now), 6 in progress (campaign:
rules, migrations and saves in 07, level 1's part of the chapter it()s in 08, the story card's it() in 09 over the eight
levels, levels 2 and 3's in 10, the other levels' in 11 to 14; clearNear: three 7.5 cases in 13; errand: levels 2 and 3
in 10 (and all 13 errand calls placed from the fixture), levels 5 to 7's cases in 12 and 13; exitLandmarkContent: each
level's walks with its phase (levels 1 to 3 now); storyHudSideways: the flying bridge's notices in 12;
minigamesSideways: the word games and the banner in 11); 61 Godot-only test files (phase 10's 3 new: test_fight,
test_band_page, test_ch2_ch3_hooks); 1830 tests in all. Stubs standing: none (phase 10 replaced `Combat` and
`BandPage` with their ports). The phase 07 stand-in `automation/story_play.gd` (StoryPlay) is gone: StoryFlow replaces
it.

## Where the last session stopped

None (phase 10 ended complete in one session, its work done by three workflows of agents (two waves) while the session integrated, traced and shot the levels). A session that stops part way writes here: the
phase, the last step of its phase file that passed, what is half done (files, failing checks), and the exact next
action.

## Parity

| Check | State |
|---|---|
| Fixtures (tier 1) | 113 fixture files, about 167,000 cases (phase 02). Phase 01: Every exact rule bit for bit (round, the 32-bit operators, %, hypot, toFixed, the typed arrays' stores, the random streams, the sort, projection, depth, curve, keptPlace, color, resample, emitter). The wrapped maths, 33,016 samples within `check_near`: 32,967 bit-exact, the other 49 within 1 ulp (sin, cos, tan, asin, acos, atan, exp, log; atan2, tanh, pow all bit-exact). Listed boundary cases: 4 directions of `dirFromGridVector` on an exact sector edge, where Godot's atan2 is 1 ulp from Chromium's (`test_projection.gd`). `JsNumber.to_str` against node on 1,000,000 random doubles: all 572,463 that JS writes in at most 15 digits exactly as JS, every integer exactly as JS; `to_fixed` and `parse_decimal` on 200,000 each: none wrong. Speed, headless: `JsMath.round` 0.094 us a call; `StableSort` 10,000 numbers 28 ms, 10,000 records with ties 70 to 84 ms; `SvRandom.random()` 1.4 us a draw. Phase 02: computeViewport over 4,000+ windows, every field bit for bit; the saved-settings corpus (428 texts: Godot loads each to the TS's settings, and writes JSON that parses to the TS's; 424 texts byte-identical, the other 4 within an ulp of JS's reading); records and coins; URLSearchParams, the JSON texts (integer-only values written exactly as JS; 3 of 651 other texts spelt otherwise, reading back to the same doubles), formatSavedAt and the other formats; the joystick, swipe, double tap and keyboard vectors; layoutLines over 1,922 strings of src/ (15,586 layouts) and 72 PixelText renders pixel for pixel (Canvas2D reproduces Chromium's canvas compositing: every pixel equal, 4,808 partly transparent glow pixels included) and the logo; the menus' and screens' layouts over 13 views and the paint of the buttons, exact. Phase 03: the registry of every TS build rebuilt in Godot and equal name by name, file, region, anchor and trim (the boot in both banks, the edition's boot, the 53 characters, the 30 level builds, the 4 building builds); every map (34) parsed to the same ground, props, markers, start, exit, playable count and BFS; the labelled block pixel for pixel for all 165 kinds; every synth render (patches, beat sounds, the medieval loop, the band) bit for bit; bus gains, note frequencies and trims exact; the animation frames of 26 clips over 1,441 clock times; the title's frame counts, durations and sizes exact, its pixels within bounds (frame 0 at 124 px: 0 of 20,708 pixels across the alpha cut; at 92 px: 0.7 %, the outline); the sprite viewer's layout, frames, anchors and texts bit for bit over 11 views x 6 characters. Phase 04: collision (10,000 calls of each function on LEVEL_1, the city and Venice), BFS, dirt, the apron, the terrain frame of every tile of every map in both banks, the touch layouts and controls (with PIXI's Graphics instructions) exact; every map's renderer in both banks (draw order, chunks, bounds, apron covers, culling) and the pollution tints and overlays exact (the fresh overlay's alpha through pow within `check_near`); the World of the Green Zone, Venice and the city (entities, bounds, `hidesSpot` at 150 spots, standing things, a camera target, teleport, the backdrop, `replaceBuilding`) Phase 05: the Green Zone's pure rules over their tables (the 16 flee angles and 9,220 flee choices on LEVEL_1 and two small maps, every choice and draw count equal; the bark cone over 13 facings and 4 cones; the attack and pollution directors stepped; every treat group's shape, turns and the LEVEL_1 park against the TS golden `greenZoneTreats.json`; hide spots; the ambush's sequence for many seeds and its exact boundaries; off-screen entries), the actor's 19 behaviour traces (idle, patrol, chase, flee, follow with and without a trail, wander, flail, goto, fly, mounted, knockback, emotes; discrete fields and draws exact, the largest difference 2.8e-17), the critters' and items' traces (cats, balls, Bagnaskiz, treats' bob, poop piles spreading their dirt: exact), the effects' and the HUD's drawing as PIXI's Graphics instructions and their layouts upright and sideways, exact. Scripted replays, bit-identical to the TS: the 120-second run of the real Rules, Threats and Ambush on LEVEL_1 (7,200 steps: positions, health, stats, the dirt checksums, the draws and every event), a 4,200-step run to the game over, barkBack's own walks, and the walk scene's first 600 steps and its attack (green_zone_scene). Phase 07 (11.4 MB of fixtures in 10 areas): the campaign (campaign_rules, 0.33 MB: a new campaign, effect sequences and their change labels, the meters' rules over a grid, cleanBand, cleanKit and cleanBelly on damaged inputs, migrateV1 and migrateV2 on the TS tests' old saves and damaged ones, loadCampaign on `docs/baselines/save-first.json` and `save-random.json`, the saved text and key order exactly); the layouts over view grids upright 192..270 x 310..600 and sideways 320..642 x 198..270, negative views among them so a wrong rounding shows (story_layout, 3.7 MB: storyLayout, storyHudLayout, sideways, the visor slit over about 60,000 cases, the worn pose); card timing, period words, names and speakers over every text the scripts hold (story_text, 0.24 MB: 4,477 typewriter cuts); the HUD, the notices, the visor and the fog as PIXI's Graphics instructions, and the fog's hole against PIXI's real earcut geometry (story_hud, 1.5 MB); the dialogue's wrapped lines of every say line, prompt and option at 192, 216 and 270 px, the choice rects per view, the cards and the close-up (story_ui, 1.0 MB); the autopilot's random streams for 17 seeds, its gauss, pick and findPath on all 33 maps with and without a danger grid (407 samples each; autopilot, 0.63 MB); option views over options and Sentiment (story_steps): all exact, gauss within `check_near`. And the chapters' skeleton, text and literals of all 36 scripted sub-levels (campaign, 0.32 MB, 81 files), which each chapter phase compares from 08 on Phase 08 (6.1 MB in 11 areas): the fight rules (combat: stepFoe traces, arcs, damage and stagger sequences, heartsFor, lanes and rushes on test maps and real stages; trick_toll: trick spots and toll targets with ties, the trick's and the toll's traces with every event, piles, spare stores), follow (3.4's plan on the lido with its guard and fits, the helpers over sampled inputs and ties), goal_pointer (placements over view grids upright and sideways, negative views, slits, the HUD line), forage_rules (forageSeed over every id and stage and odd strings, treatCount's rounding edges, reachableTiles, kitHideout and raiderTarget on every walk's stage), walk_markers (the cones, rings, flames and arrow as PIXI's instructions, the arrow's outer stroke against PIXI's line geometry), walk_sight (lineOfSight and canSee on the lido and two bush stages, the cone's edge), forage_walk (the treats laid for every scripted sub-level's stages, 2,350 treats bit for bit; a digestion, a raid and a kit run), band_thing (BandThing's frames, shakes and note over scripted times), level_1 (level 1's hooks): all exact, the transcendental ones within `check_near`; and the scripted walk runs below Phase 09 (4.6 MB in 6 areas): the story's cards (story_cards: the CardLines of every card of the TS's campaign, 126, the blocks measured and the plans over upright and sideways view grids with negative and odd views, paginate, leftWishOf, pageAfterReplan, the card scene's runs with page turns), the story menu, a level's list and the pause (story_menus: every text, row and fill over 27 views and scripted runs), the Book and PaperButton (book), COUCH over seven saves and its closing rules (couch), GLOSSARY's entries, wraps, rings, layouts, fits and the scene (glossary; the ring points within `check_near`), all against the TS's eight levels (`godot/tests/story_chapters.gd`): all exact Phase 10 (4.9 MB in 5 areas): the fights (fight, 3.5 MB: 19 scripted fights in the booted TS game on real stages, a bark-only fight in chapter 2, the squires' parry, Jack's cut-off, Watson's dirty trick, Bagnaskiz's toll, keepRouted, SQUIRE's forgiven knockdown, swordCost, two autopilot fights, the edges, a cutter with a trickster and with a toll-taker, the leash and the radius; every foe, the player, the hearts, the piles, the draws, every say, notice and sound, each foe's facing, and the markers' Graphics every 30 steps, plus a row after the walk's stop), the band's page (band, 1.0 MB: FunkLoop.due over four bars with toggles, the focus over the page's real rects upright and sideways, the page and its pads drawn over the views and odd ones, scripted runs by taps and keys with the audio clock and without), the errands (errand: all 13 errand calls of the TS placed exactly, under Vitest), level 2 and 3's hooks (levels_2_3), the Venice plan's rules (venice_plan: places, labels, hidesSpot and its exact boundary, the tableau rule, the lines said): all exact, the transcendental ones within `check_near` |
| Traces at parity (tier 2), by sub-level; those held to tier 3 by float noise at a boundary or a TS load at a batch's end, with the step | **The Green Zone walk (1.0) at parity** (phase 05, `npm run godot:trace -- --greenzone --inputs=<file>`): `greenzone-walk.json`, 7,200 steps, and `greenzone-ambush.json` (made by `scripts/godot/route_inputs.mjs`: treats, a drink, a poop, pees, the band's ambush with two bark-backs, Bagnaskiz's attack routed with three hits, a cat, a ball, the exit), 2,882 steps: no difference at all (the largest continuous difference: none), draws equal at every step (17,378 and 15,909). No story sub-level yet (the Godot side of story traces comes in 07); the TS side of 1.1 was traced in phase 04. Phase 06: `--skip=game` plays the walk through the flow (WalkFlow.play, as main.ts): both traces again with no difference at all (7,200 and 2,882 steps). Phase 07: no story sub-level traced yet (no chapter is ported until 08; `trace.gd --story=UI`, DEBUG > STORY UI's sub-level, runs on the Godot side only). Scripted replays of the engine at parity with the TS (discrete fields and draws exact, continuous ones within 1e-6): the story scene's replays (story_engine: 600 steps on a level-1 stage, 600 on Venice, 300 sideways: actors and behaviours, timers, say and say_over, notices, effects, an interrupt, the controls, the music's duck), the queue (start, stop and resume order of a scripted interrupt sequence, insert, settle, MENU and Back, the hooks, a restarted scene), the steps' traces (story_steps: 8 runs of 260 to 1,100 steps: say, ask, an unmoved ask, cards, the stage steps, move's 8 s limit, the autopilot first and random), the autopilot's navigate (1,081 and 1,050 steps) and DEBUG > STORY UI's timeline against its TS twin (story_ui_scene: 1,167 steps upright and sideways, the draws, every row and each moment's check word for word) **Phase 08: level 1 at parity.** `npm run godot:trace -- --story=1.1 --steps=6000`: no difference at all for steps 1 to 4,667 (1.1 to 1.5 whole under the autopilot: every discrete field exact, the largest continuous difference none, the draws equal at every step); `--story=1.2` (3,944 steps), `1.3` (2,208), `1.4` (1,078) and `1.5` (382) the same to the end of level 1. The first difference of each is the first step of 2.1, where the TS plays on and the port (no level 2) goes back to the DEBUG menu (expected until phase 10). None held to tier 3. Scripted walk runs bit for bit against the TS (walk_step, 14 runs: the bucket walk with the forage and the digestion, every kind of pickup with a counter and a text card, pace and the line broken, a guard's cone and a hostile's touch caught twice, thirst and the mirage, scramble, fire, the autopilot through two of them, and five edge runs at exact boundaries) **Phase 09: level 1 through the story flow.** `npm run godot:trace -- --story=1.1 --steps=6000` with StoryFlow (not the stand-in): no difference for steps 1 to 4,667 (1.1 to 1.5 whole), the first difference at step 4,668, where the TS plays 2.1 and the port opens the story's menu (expected until phase 10) **Phase 10: levels 2 and 3 at parity** (on the agents' drafts and again on the final code). `npm run godot:trace -- --story=X.Y --steps=N --skip-ts` (the TS side recorded once by ts_trace.mjs with the same N): 2.1 (36,000 steps), 2.2 (34,000), 2.3 (28,000), 3.1 (17,000), 3.2 (13,000), 3.3 (6,500) and 3.4 (5,500) each have no difference at all, discrete fields exact and the largest continuous difference none, from their first step to the last step of 3.4 (from 2.1: 33,615 steps, the fights, the errands with Jack's cut-off and Bagnaskiz's toll, the band's pulley, the follow past the guard); the first difference of each is 4.1's first step, where the TS plays on and the port opens the story's menu (expected until phase 11). None held to tier 3 |
| Playtest report vs `docs/baselines/playtest-*.md` (tier 3) | **Phase 09: level 1 equals both baselines.** `npm run godot:playtest -- --to=1.5 --out=build/PLAYTEST-1.md` (12 s) and `npm run godot:compare-playtest -- build/PLAYTEST-1.md docs/baselines/playtest-first.md --only=1.1-1.5`: no difference (1.1 9 s, 1.2 29, 1.3 22, 1.4 11, 1.5 6; meters 20/10/70/50 to 25/24/70/50; forage 5/0/0 in 1.2; level 1: 5 scenes, 77 s, walk 36 s), 10,459 draws; the same with `--choice=random` against `playtest-random.md`: no difference, 9,977 draws. No sub-level held to tier 3 (`--noise` empty). The TS reproduced both baselines again first (`npm run lock -- check playtest save`, 10.1 min) **Phase 10: levels 1 to 3 equal both baselines.** `npm run godot:playtest -- --to=3.4` and `--choice=random`, compared with `--only=1.1-3.4`: no difference (12 sub-levels; level 2: 3 scenes, 282 s, action 257 s; level 3: 4 scenes, 259 s, action 239 s; both over 150 s), 172,910 and 173,317 draws; no sub-level held to tier 3 |
| Screens side by side (tier 4) | Phase 02 (`docs/screens-godot/compare/`): CONTROLS upright and sideways identical to the TS's (100.00 %); OPTIONS upright: every text pixel identical, 929 frame pixels one level apart (the TS's frames are drawn at alpha 0.9 over the title's park, the port's over the debug menu's black), the backdrop otherwise (the park); OPTIONS sideways the same, and its ART row differs because the TS capture `docs/screens/landscape/p-options.png` is stale (ART: CURRENT where the fresh default and the baseline say NEW (TEST)). The filter cards (glitch, text glitch, title glitch, blur) look alike; the noise picks other rows and columns (SwiftShader and llvmpipe evaluate sin of large arguments differently), the blur within 2/255. Phase 03: the sprite viewer next to the TS's (`docs/screens-godot/compare/sprites-*.png`; TS references without a baseline captured by `scripts/godot/ts_shots.mjs` into `docs/screens-godot/ts/`): Zampanò 91.2 %, a 120 px man (the bishop) 99.4 %, the Doge 95.9 %, Bagnaskiz 89.9 % identical; background, title, headings and labels identical; every cell the same frame, direction, anchor and scale; the differences are the tiny scaled figures (scale 0.375) rounding exact half pixels and texel ties otherwise (Deviations). Phase 04: the stage walks against their TS twin (`scripts/godot/stage_walk.ts`; `docs/screens-godot/compare/stage-*.png`, `gz-walk-curved*.png`), pixels identical within 8 per channel: 99.98 to 99.99 % on every stage sheet, upright and sideways, both banks (stage-greenzone, -venice, -city, -stmarks, -lido; exactly identical 96.1 to 99.1 %): the same tiles, floor designs, buildings and labels, apron, camera and Zampanò; the rest is blending (terrain-detail edges, the translucent joystick and button fills, 8-bit against float) and 7 to 11 pixels of the BARK and PEE rings. `gz-walk-curved` against its twin 99.92 % within 8 (65 single pixels where the curve shader's texel ties fall otherwise), sideways 99.94 %; against the lock baseline 85.76 %, which has the Green Zone's HUD, treats and radar the stage walk lacks until 05. The phase file's `docs/screens/environments/` are full story scenes (costumes, HUD, cast): not like for like, so the twin is the reference Phase 05: the gz-* lock shots (`docs/screens-godot/compare/gz-*.png`, against `docs/baselines/`), each the same moment of the walk (Zampano, the HUD's numbers, the treats, the band, the banner): within 8 per channel 99.98 % (gz-walk, gz-behind-tree, gz-warning, gz-poop, gz-attack-title, gz-cat-ball, gz-ambush-voices, -waiting, -now, -rush, -scare, -after), 99.94 % gz-bark, 99.89 % gz-pee, 99.51 % gz-hud (a bone popping at a fractional scale and particles 1 px apart: PIXI rounds each vertex, Godot snaps the origin), 86.78 % gz-attack (the attack glitch's slices and noise on other rows: phase 02's known GPU difference); gz-walk-curved against its lock 99.93 %, sideways against the TS's real walk (ts_shots.mjs now shoots it) 99.94 %. Phase 06 (`docs/screens-godot/compare/`): the title, the edition's title (TEST: THE GREEN ZONE) and their sideways twins: the lettering, CRUSADER, the tag, the portrait, the rows, INSERT BRAIN's counter, the beam and SUPERVOID.CODE in the same places and colours; 70 to 74 % within 8 (the rest the backdrop's film grain and dust, the title glitch's noise on other pixels: phase 02's known GPU difference; the blur and the park under it match); OPTIONS 99.97 %, CONTROLS 100 % (and sideways 99.27 %, 100 %); the walk's screens against their TS twins made by the same calls (ts_shots.mjs: the briefing as the story's 1.0 opens it; the baselines came through the story's card, with SKIP SCENE and CONTINUE): gz-briefing 99.99 %, gz-pause 99.99 %, gz-game-over 99.99 %, gz-level-end 99.03 % (its stars a pixel apart: the half-pixel rounding of scaled sprites, phase 03), gz-snap 99.40 % and gz-supervillained 97.04 % (the halo's blur edges and the scaled logo's texels), sideways 99.03 to 99.99 %; gz-briefing against its lock 99.18 % (the park under it); gz-card is the story's card (09). Phase 07 (`docs/screens-godot/compare/story-ui-*-own.png`: DEBUG > STORY UI against its TS twin, `scripts/godot/story_ui.ts` shot by ts_shots.mjs at the same steps), identical / within 8 per channel, upright and sideways: line 88.73 / 100 % and 86.30 / 100 %, line-old-word 87.82 / 100 and 86.96 / 100, prof 87.29 / 100 and 85.26 / 100, choice 84.74 / 100 and 80.85 / 100, choice-picked 88.23 / 100 and 85.92 / 100, card 90.85 / 100 and 84.88 / 100, notice 99.35 / 100 and 97.06 / 100, showcase 96.31 / 100 and 88.36 / 100, visor 99.59 / 100 and 99.01 / 100; fog 38.59 / 100 (the uniform veil, as the TS draws it: PIXI's earcut drops the hole), fog-landscape 77.31 / 99.77 % (196 pixels: about 175 in rows 198-199 under the circle, which earcut's triangles of a hole crossing the bottom edge veil and the port's clean cut leaves clear; about 20 hairline seams between the TS's triangles). What differs within 8 is the alpha-blend rounding of translucent fills (the box, the choices, the card's dim, the plates, the close-up's frame, the veil) and single pixels on tile edges. By eye against `docs/baselines/story-professor.png`, `story-1.1-visor.png`, `story-pause.png`: the same bands, colours, portrait and box style; both TS bugs the sheets show are kept (the fog's uniform veil upright, the card's `above` line overflowing a 200-px view) Phase 08 (`docs/screens-godot/compare/story-1.1-*.png`, against `docs/baselines/`, the same moment of the lock capture): story-1.1-visor 98.26 % identical, 99.99 % within 8 per channel (7 pixels more); story-1.1-walking 97.64 %, 99.99 % within 8 (7 pixels more): the same treats, bucket, visor bands, pointer and name, HUD and controls; what differs is the alpha blending of the translucent fills and tile edges Phase 09 (`docs/screens-godot/compare/`, against `docs/baselines/`, identical / within 8 per channel): gz-card 100 / 100 % and story-professor 100 / 100 %; story-pause 44.16 / 100 % (every differing pixel one level off: the translucent dim); story-pause-resumed 97.99 / 99.99 %; story-snap 18.92 / 97.14 % (the snap's halo and the scaled logo's texels: phase 06's gz-supervillained 97.04 %); couch 73.49 / 98.93 % (the card identical but SCENES 0 / 6 and one level cell where the TS shows 0 / 37 and eight: the ported levels only; the rest the title's grain and glitch noise); glossary-1, -crusader, -bullying 80.8 / 99.8 to 99.9 % (the card, the text and the red ring identical; the card's shadow row and the title's grain). gz-flow now goes through the story as the lock does (NEW GAME, the card, the briefing): gz-briefing 99.99 %, gz-pause 99.99 % (with SKIP SCENE), gz-snap 99.40 %, gz-supervillained 97.04 %, gz-level-end 99.03 % (CONTINUE and COINS 10 (10) as the baseline). Every one of the 37 upright lock shots the port takes draws exactly the lock's count of random numbers (`docs/baselines/captures.json`; `shot()` now fails a different count); two runs byte-identical. The paper cards (COUCH, GLOSSARY) show no edge moved by `snap_2d_vertices_to_pixel` Phase 10 (against `docs/baselines/`, identical / within 8 per channel): story-2.1-helm 96.09 / 99.99 %, story-2.3-second-pickup 96.71 / 99.98 %, story-3.4 and story-3.4-new 97.78 / 99.99 %, story-3.4-globe 97.48 / 99.84 % (the curve's texel ties, phase 04); each draws the lock's count of random numbers. The stages of levels 2 and 3 (`env-<bank>-<label>`, the environment screenshots stepped; their TS twins by ts_shots.mjs): all 27 shots (Jerusalem, the fair, the road; Venice, the Piazza, the Molo, the Arsenale, St Mark's and its apse, the Lido, its camp and San Nicolo; both banks; the three level 3 stages sideways) draw the TS's random numbers and are 100.00 % within 8 per channel (95.5 to 99.4 % identical: the half-faded buildings' blending); `docs/screens-godot/compare/venice-sheet-{new,current,landscape}.png` |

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

- `godot/tests/fixtures/` is 68 MB, over the plan's "about 30 MB" (phase 05 added 13.5 MB of behaviour traces and
  records as JSON, phase 07 11.4 MB of layout grids and runs, phase 08 6.1 MB, phase 10 4.9 MB: fight 3.5 MB): make the
  biggest binary (`binary()` of `_lib.ts`) or hashed when a phase touches them; phases 11 to 14 add traces again.
  Since 05; a later session.
- The story stops after the ported levels until phase 14: where the TS goes on into level 4 (since phase 10), StoryFlow
  shows NOT PORTED YET (debug builds) and the story's menu; COUCH counts the ported levels, the story menu lists levels 1
  to 3, and after level 3 the title's CONTINUE reads THE STORY IS FINISHED: REPLAY ANY LEVEL (`Chapters.all_ported()`).
  Since 09; each chapter phase adds its level, phase 14 removes the card.
- The smoke's story groups stand ported scenes in for the TS's checks on later levels, and leave out the ones they
  cannot reach, each named in smoke.gd, smoke_fights.gd and smoke_band.gd: since phase 10 `progress` plays 2.1 for 6.1
  (the fade back) and `controls` 2.3 itself; `trick` plays a development errand copying 4.3's onto 2.2's field (4.3 in
  11, 6.3 in 12), `toll` stands 3.2 in for 6.1's cases (7.9 in 13, 5.2 in 12), `band` stands 3.1's pulley in for the
  instruments of 4.1, 5.5, 7.3 and 7.7 (11 to 13) and plays the finale's page on a saved whole band (8.2's radiator and
  save: 14); the version-2 save going on to 4.2: phase 11; the checks that open another page on the same storage
  (`?art=`, `?difficulty=`, `?world=`): phase 15. Each phase that ports the level puts the TS's own check back. Since 09.
- GLOSSARY held sideways measures every page at each resize (about 110 ms of GDScript on the desktop): the owner's phone
  says whether turning it sideways on GLOSSARY hitches (BACKLOG has the output-neutral cure). Since 09; the owner.
- The lock capture `gz-walk-art-new` (lockCaptures' `gz-art-new`, `?skip=game&art=new`) has no Godot recipe yet: the one
  non-story upright lock shot the port does not take. Since 09 (found by the screens review); phase 15.
- `docs/screens-godot/compare/gz-{briefing,pause,snap,supervillained,level-end}-own.png` and the upright
  `docs/screens-godot/ts/gz-*.png` of phase 06's walk-alone path are no longer the reference for the upright shots (the
  gz-flow recipe goes through the story since 09 and is compared with the baselines); the sideways ones still are.
  Since 09; phase 15 tidies them.
- A container restart can stop a session's workflows of agents half way (it happened in phase 08): resume with new
  workflows after running every test of the touched files (an agent cut off in a mutation check may leave the mutant:
  `godot/CLAUDE.md`, "Walks and level 1"). Since 08; every session.
- The walk's start lays the park in about 240 ms on the desktop (`Placement.place_treats` in GDScript) and NOW! looks for
  three entries off-screen (up to 30 ms each): the owner's phone says whether the walk's start or NOW! hitches. Since 05;
  the owner.
- `floori(NaN)` is CPU-dependent (INT64_MIN on x86-64, 0 on ARM64, inside the map): no NaN reaches an index today;
  JS's `Math.floor(NaN)` fails every bounds check. Since 05 (found by a review); after the switch-over (BACKLOG).
- The TS smoke's walk checks run on the real-time page loop with wall-clock waits, so a few of their figures vary from
  run to run (piles, the band's distances); the Godot group steps them (60 steps a second). Both pass. Since 05.
- The test runner's total ("N failures") counts failing check messages, not failing tests. Since 01 (found in 05).

- The TS capture `docs/screens/landscape/p-options.png` is stale (it shows ART: CURRENT; the baseline and a fresh game
  show NEW (TEST)): the sideways OPTIONS sheet differs on that row whatever Godot draws. TS screenshots are not
  re-recorded during the port; noted for the owner. Since 02.
- The owner's phone (model, Android version) is not known yet: asked in phase 00's report. Since 00; the owner.
- The cloud environment `supervillained-vg1-mod1` has not been used yet: the sessions of phases 01 to 09 were started in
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
- The web export's audio (sample playback mode: paused streams, playback position, pitch) is checked only for errors:
  the web smoke plays the edition's walk (06) and, since phase 10, the full game's band page (`npm run godot:websmoke --
  --band`: a pad, PLAY, a part out, STOP) with no console error, but headless Chromium hears nothing; the disco lights
  follow the title music's position, unchecked on the web; whether Godot's web build sends the app's pause when a tab is
  hidden (the band's loop stops on it, as the TS's on `visibilitychange`) is not checked. Since 03; phase 11 (the beat
  games), the owner on a phone's browser, phase 17.
- The band's funk loop on the logic clock: each note starts 2.5 to 15 ms after its time (9.6 ms on average, measured in
  phase 10), then at Godot's next mix (DECISIONS, phase 10). The owner's ear on the phone (DEBUG > BAND, PLAY) decides
  whether it needs the finer scheduler of docs/BACKLOG.md. Since 10; the owner.
- What the conventions lint cannot see (it reads text, not types): Godot's maths through methods in drawing code
  (`Vector2.length()`, `angle()`, `rotated()`, `from_angle()` use Godot's sqrt, atan2, sin, cos) and `str()` of a float;
  each session's side-by-side review checks them by eye. Since 01; every session.
- The owner's phone has not run a stage walk yet: the speed numbers above are the container's (headless and llvmpipe).
  DEBUG > STAGES on the phone (the city, curved) says whether the drawing needs work. Since 04; the owner.
- The curve's SubViewport and shader are checked by fixtures for every drop and reach, but their pixels only by the
  screenshots under Xvfb (the canvas transform exists only in the scene tree): watch the curved look on the phone. Since 04.
- The fog's hole where the circle crosses the view's edge (7.4 and 7.5 sideways): PIXI's earcut triangulates a
  self-crossing ring there and veils slivers the port's cut (the view minus the circle) leaves clear
  (story-ui-fog-landscape: 196 pixels, about 175 in the bottom two rows). Accepted as a deviation; porting earcut 3.2.4's
  triangulation (about 900 lines) would reproduce it, and the fixture story_hud/fog holds PIXI's sampled coverage per row
  for that comparison. Since 07; phase 13 (7.5's screens) or the owner.
- `ScreenOverlay._player_on_screen` walks the Node2D parents; while a bleach is set (`StoryEffects.BleachLayer` moves the
  object layer into a SubViewport) that chain is cut, so a visor or a fog shown during a bleach would be placed at his
  world point. No scene has both (bleach 7.1, fog 7.5, visor 1.1 and 2.1; a stage resets the bleach): if one ever does,
  hand the overlay his screen point (or read `get_global_transform_with_canvas` inside the tree). The bleach's pixels
  were checked by scratch shots under Xvfb (flat and curved), not by a committed screenshot: 7.1's screens. Since 07;
  phase 13.
- `docs/godot-port/reference/skeleton-format.md` lacks two facts the step F review found: an empty Callable records as
  null (the TS's undefined), and Godot 4.8 accepts a line break inside a one-line string (the tokenizer keeps it); the
  phase 07 file still names the dump `campaign.dump.ts` (it is `campaign.vitest.dump.ts`). Since 07; any session.
- Time: `godot:verify` took 16 min in phase 10 (1830 tests; the smoke's new groups trick, toll, band and kit about 3 min), the unit suite about 4 min 45 s in phase 05 (2.3 min in 04) and `godot:verify` about 12 min then (the stages smoke
  85 s, the walk group 11 s); `test.sh`'s timeout went from 300 to 900 s in 05. Phase 07 added 285 tests (test_autopilot
  about 13 s, test_story_ui 11 s, test_choice_taps 6 s, the story-ui smoke group 6 s). Since 04; the phases that add long
  replays (08) watch it.
- The debug APK is 103 MB (arm64 only): it packs all the shipped art `sync_art.py` copies (98 MB, 40 MB of it music)
  although the hello screen shows one sheet. Expected (every later phase uses the art); phase 17 looks at the release
  builds' size. Since 00; phase 17.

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
- The full game's title before the story (until phase 09, which ported the story's rows): its story rows opened the
  DEBUG menu in a debug build; LEVELS (REPLAY) and the WONDERS BOOK did nothing; Level End counted a new campaign's coins.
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

Phase 07's, each written in `DECISIONS.md` ("Phase 07 (story engine)"); none changes a rule of the game, and the owner
sees the last four, in the DEBUG menu:
- The campaign is a Dictionary with the TS's keys in its order (every number a float, the lists untyped Arrays), saved
  as the TS's JSON text under the item "story"; the save's clock is injectable (`CampaignSave.clock`: the runners use the
  harness's 1 January 2026 12:00 UTC).
- Damaged saves where V8 throws (a version-1 save whose flags are no object or whose lecture scraps are no array; for
  COUCH's summary, a completed entry that is no string or a null book list): the port logs V8's exact message and goes
  on (it migrates and saves; the entry counts as no dream scene), where the TS stops; a version-3 book list that is no
  array fails with Godot's own error where the TS tests a substring or throws. No save the game wrote reaches either.
- Change labels go through JS's full Number::toString (`JsJson.number_text`), not `JsNumber.to_str` (the same text for
  every number the game makes; float noise and exponent forms as JS writes them).
- Names Godot owns: a sub-level's `script` is `script_fn`, the factory `call` is `S.call_fn`, the story UI's show/hide
  are `show_line`/`hide_line`, `show_card`/`hide_card`, `show_sprite`/`hide_showcase`; the step factories are
  `class_name S` (four locals named `S` became `SPR`, `SLIT`, `SHOW`); every step's `kind` is its TS class name
  ("Object" for the TS's object literals).
- The story's helpers (runner, stage, controls, effects, the head gear, the carried label, the close-up's view) hold the
  scene through WeakRefs; `exit` also drops the `later` timers (memory only); a carried label and the head gear are kept
  in the scene's metadata where the TS keys a WeakMap by the scene.
- A throw in the engine is the logged message and a harmless result: a missing marker gives (0, 0) (set_stage stops at
  the world it built; add_actor places no one), an unknown actor's steps do nothing (`move` waits out its 8 s).
- The bleach (7.1) through SubViewports: each bleached layer is drawn into a transparent SubViewport shown through
  PIXI's colour matrix (`godot/shaders/color_matrix.gdshader`), following the viewport it is drawn in (flat, the screen;
  curved, the curve's area); switching OPTIONS > WORLD while bleached does not keep the TS's stale clip until the bleach
  is set again (6.4 and 7.1 only).
- Automation: StoryPlay stands for StoryFlow's automation part until 09 (where StoryFlow shows a screen of phase 09 it
  goes back to the title, so MENU in a scene is QUIT TO TITLE; no replays; an id no ported chapter has logs an error
  where the TS opens the story's menu); `--story` does not play at boot under the trace runner (as ts_trace.mjs's page);
  the story smoke is stricter than story-smoke.mjs (it fails when its 400 skips run out or a script leaves before its
  end); the chapters' skeleton and text dump runs under Vitest, a third kind of dump.
- DEBUG > PLAY SCENE (the ported chapters' sub-levels, none until 08) and DEBUG > STORY UI: a development scene of the
  port (its TS twin `scripts/godot/story_ui.ts`), the story's UI over a level-1 stage with lines taken from the
  chapters' texts (no new text); its end, MENU and Back go back to the DEBUG menu.
- The fog's hole is cut only where PIXI's earcut cuts it (the uniform veil otherwise: the TS's bug, kept); where the
  circle crosses the view's edge (7.4 and 7.5 sideways) the port cuts the view minus the circle and the TS veils a few
  slivers (story-ui-fog-landscape: 196 pixels, most in its bottom two rows).
- The close-up's gilt frame is stroked inside its box by `Showcase.FrameGraphics` (PIXI's stroke alignment, which
  SvGraphics lacks): the same pixels on the sheets.
- A speaker's portrait shows at once (`Build.ensure_characters` is synchronous) where the TS shows an empty face for a
  frame or so while his sprites are made.

Phase 08's, each written in `DECISIONS.md` ("Phase 08 (walks and level 1)"); none changes a rule of the game, and the
owner sees only the last one, in the DEBUG menu:
- The walk's options, the helpers' and the band spot's are Dictionaries with the TS's keys in the TS literal's order;
  a hook is a Callable taking exactly the parameters the walk passes; `WalkState` and the fight rules' interfaces are
  classes (`CombatRules.Foe`, `CutOff.Rush`, `DirtyTrick.Trick`, `Toll.TollState`).
- No reference cycles where JS had closures: the walk's stored closures are bound methods reading the scene and its
  World through WeakRefs; the helpers' closure state is a small scope object; the forage's WeakMaps are the scene's
  metadata.
- Nodes freed by hand: a walk built and never started frees its drawings when it is freed; a stage visited again is
  rebuilt from the doubles the forage kept beside its treats and piles.
- The `Combat` stub until phase 10 (no fight in level 1): a walk given a fight logs an error; the sword's arc and the
  raised shield are not drawn.
- The goal pointer's outline (PIXI's outer stroke) is built by `OffscreenArrow.OuterStrokeGraphics` from PIXI 8's line
  geometry.
- Chapters keep the TS's text order (each SubLevelDef made just before its script, the closures inline).
- DEBUG > PLAY SCENE lists 1.0 to 1.5 (1.0: the Green Zone's briefing over the waiting walk, as StoryFlow's startSub);
  the screens story-1.1-visor and story-1.1-walking are the lock captures' twins.

Phase 09's, each written in `DECISIONS.md` ("Phase 09 (story flow and screens)"); none changes a rule of the game, and the
owner sees the first three:
- The story stops after the ported levels (until phase 14): NOT PORTED YET in a debug build, then the story's menu; the
  autopilot and a release build open the menu at once (no ending logged); the playtest stops at that menu.
- COUCH, the story menu and the cards count the ported levels (COUCH: 0 / 6 and one level cell where the TS shows 0 / 37
  and eight).
- The Wonders Book's band page is a stub until phase 10 (its heading, < BACK and CLOSE).
- Shapes: the story's screens are SvScenes with actions Dictionaries (snake_case keys); a card's lines are Dictionaries;
  the card layout's interfaces inner classes with Callables; GLOSSARY's text mask is `clip_children`; StoryFlow keeps the
  stand-in's names, its hooks `StoryFlow.Hooks`, its pause held weakly by its actions.
- COUCH's date goes through the campaign's clock and Format's time zone.
- Automation: `godot:playtest` and `godot:compare-playtest`; the smoke's progress, menus and controls with level-1
  stand-ins; the lock captures' twins of COUCH, GLOSSARY, the story pause, the snap, the Professor and the Green Zone's
  card, each shot's draw count checked against the lock's.

Phase 10's, each written in `DECISIONS.md` ("Phase 10 (fights, the band, levels 2 and 3)"); none changes a rule of the
game; the owner sees the first two and hears the third:
- The story stops after level 3 (until phase 14): NOT PORTED YET at 4.1 in a debug build, then the story's menu.
- DEBUG > BAND (debug builds): the Wonders Book on the band's page with the whole band, never saved; `export.sh
  web-debug` exports the full game's web build as a debug build for the web smoke's band case.
- The band's funk loop plays on the engine's logic clock (phase 03): a note starts 2.5 to 15 ms after its time (9.6 ms
  on average, measured), then at Godot's next mix; no AudioStreamPolyphonic at mix boundaries.
- The page's `visibilitychange` is the engine's Godot-only signal `hidden_changed` (the app's pause).
- Throws: errandPickups' "no free tile" logs and sets a flag its caller checks (nothing inserted); Combat's throws in
  `start` log and leave the foes taken so far unarmed; an errand thing at a missing marker is placed at (0, 0) after the
  error. No scene reaches them.
- Names: `BandFocus` (focus.ts), `paint` for the TS's `draw`, `place` keeping `pos_x`/`pos_y`, `_draw_marks`,
  `_say_line`, `_say_toll_line`, `_foe_states`, `BandPad.PAPER`; a const of another script compared by value (Godot gives
  each script its own copy).
- Automation: the smoke's trick group on a development errand copying 4.3's (2.2's field, `DEV.43`), toll with 3.2
  standing for 6.1, band with 3.1's pulley standing for the instruments and the finale's page on a saved whole band,
  progress on 2.1, controls on 2.3; yucks and the band's sounds counted through engine subclasses (Godot wraps no
  method); the errands' dump under Vitest.

## TS changes since the port began

None yet (phases 01 to 10 checked: `origin/claude/gifted-lovelace-ftvgq0` has no commit `godot-port` lacks, checked again at phase 07's, 09's and 10's starts; the working branch's `zips/Venice_Art_Complete.zip` upload of 2026-12-15 is byte-identical to the one already on `godot-port`). Each: a commit that changed the TS game or its art on `godot-port` (an art delivery, a merge from another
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
| 2026-12-16 | 07 | done in one session (in the "Default" environment again: `godot:setup` installed the whole toolchain, apt, Godot 4.8, the templates and the Android SDK, in a few minutes; `origin/claude/gifted-lovelace-ftvgq0` had no commit to merge; verify green before new work, 975 tests). A design note fixed the shared representations first (the campaign as a Dictionary of floats, Step and its kinds, the scene's helpers holding it through WeakRefs, one lock for every Godot or dump command), then three workflows of parallel agents, each package ported 1:1 by one agent and reviewed side by side with its TS by another: A1 the campaign and its save, A2 the small systems and layouts (visorSlit, dialogueGestures, headGearPose, cardTiming, names, speakers, storyLayout, storyHudLayout, sideways), D1 the HUD, notices and overlays, D2 the dialogue box, cards and close-up; B the engine, the head gear, the carried label and the autopilot, C the steps, E the autopilot's checks; F2 the skeleton checks' GDScript side (S's recording mode, test_chapter_scripts.gd), G2 DEBUG > STORY UI and its screens, G1 the story automation (StoryPlay, Sv's story members, `--story`, PLAY SCENE, the story smoke and trace); two TS-side agents wrote step F's dumps (the skeleton, text and literals of all 36 scripted sub-levels, a third dump kind under Vitest) and step G's TS twin. The session's own: `class_name S` (four locals renamed), the checkpoint verified in a worktree of its own while workflow 3 worked in the main tree and pushed (`256027f`, `80e9158`). Found and fixed by the reviews: the fog's hole always cut where PIXI's earcut drops it (its bridge rule ported: the TS's uniform veil kept), set_stage going on past a missing start marker, progression's messages and casts on damaged saves, Effects keys left null, PCRE's `.` matching \r and U+2028, StoryPlay's MENU not freezing the scene (its end could commit an attempt meant to be dropped), two StoryFlow music statements missing, JS's Number() of the arguments, Sv.scene() under the trace runner, the smoke's texture count, the literal tokenizer's line breaks and escapes, story_ui_problem's number text; and many test gaps found by mutation (72 mutants on D1, 47 on C, 23 on D2, 23 on F2, 7 on G1...), closed with cases at the exact boundaries. STORY UI's sheets side by side with the TS twin's (Parity). APK version 70 (`port-07`, 107 MB, arm64, the port key; both Android presets at 70); `npm test` (1801) and `npm run build` pass; `src/` unchanged | `256027f`, `80e9158`, `ecc271a`, and this ledger |
| 2026-12-16/17 | 08 | done in one session (in the "Default" environment again: `godot:setup` installed the toolchain; `origin/claude/gifted-lovelace-ftvgq0` had no commit to merge; verify green before new work, 1262 tests). A design note fixed the shared representations (`reference/phase08-design-note.md`); workflows of agents ported step A package by package (the fight rules with Jack's cut-off, Watson's trick and Bagnaskiz's toll, follow, the goal pointer, the forage rules, the walk's markers and pointer), each reviewed side by side by another agent with mutation checks; the session ported the walk (WalkStep, S.walk), the Combat stub, BandSteps, BandThing, the band art's choice, Helpers and Ch1 itself, an agent the story forage. Level 1's skeleton, text, metadata and literals equalled the TS at the first run, and once the forage was in, its trace had no difference at all for 1.1 to 1.5. A container restart stopped two workflows half way; one interrupted reviewer had left a mutation in `dirty_trick.gd` (found from its script, undone, the tests green again); the checkpoint was verified, committed and pushed (`3ab670b`), and new workflows finished the reviews (trick/toll, markers/arrow, the band, the helpers, level 1, the walk, the forage), the tests and the scripted walk traces (14 runs bit for bit). Found and fixed: 1.4's ball removal lacking the TS's optional chaining, DEBUG > PLAY SCENE leaving out 1.0, three phase 07 tests that assumed no chapter, a walk's drawings leaking when it never starts; many test gaps closed by mutation (several hundred mutations over the phase's files). The story-1.1 screens next to the baselines (99.99 % within 8). APK version 80 (`port-08`, 107 MB, arm64, the port key); `npm test` (1801) and `npm run build` pass; `src/` unchanged | `3ab670b`, `5e0e832`, `d012633`, `87b7813`, and this ledger |
| 2026-12-17 | 09 | done in one session (in the "Default" environment again: `godot:setup` installed the toolchain; `origin/claude/gifted-lovelace-ftvgq0` had no commit to merge; verify green before new work, 1573 tests; the TS reproduced both playtest and save baselines again, 10.1 min). A design note fixed the shared names and shapes (`reference/phase09-design-note.md`) and a fixture of the TS's eight levels (`godot/tests/story_chapters.gd`), then two workflows of agents ran side by side: one ported the screens package by package, each reviewed side by side by another agent with mutation checks (the cards: storyCards, storyCardLayout, storyCardScene; the story menu, a level's list, the pause; the Wonders Book with the band page's stub; COUCH; GLOSSARY), the other, once the session had integrated the flows, wrote and reviewed the flow's tests, the smoke's progress, menus and controls (level-1 stand-ins where the TS uses later levels) and the phase's screenshot recipes. The session's own: StoryFlow (replacing the phase 07 stand-in, its names kept), Flow's story half, main_game.gd, Sv, the trace runner and DEBUG > PLAY SCENE through it, `Chapters.all_ported()` with the NOT PORTED YET card, the playtest runner, playtest.sh, compare_playtest.mjs. Level 1's playtest equals both baselines (no difference, first and random) and its trace through the real flow has no difference to the end of 1.5. Found and fixed by the reviews: the story menu's sideways meters at a NaN width (one port defect), the smoke's glitch counter (it counted scenes, not glitch sounds), a `keys.sort()` and a `JSON.parse_string` the lint caught, the book dump's types; many test gaps closed by mutation (about 150 mutations). The sheets next to the baselines (gz-card and story-professor identical; every upright lock shot's draw count equal). APK version 90 (`port-09`, 108 MB, arm64, the port key); `npm test` (1801) and `npm run build` pass; `src/` unchanged | `c73e6ad`, and this ledger |
| 2026-12-17 | 10 | done in one session (in the "Default" environment again: `godot:setup` installed the toolchain; `origin/claude/gifted-lovelace-ftvgq0` had no commit to merge; verify green before new work, 1705 tests). A design note fixed the shared names and shapes (`reference/phase10-design-note.md`), then three workflows of agents, each package ported 1:1 by one agent and reviewed side by side with its TS by another with mutation checks: the fights (Combat replacing the stub, CombatMarkers, 19 scripted fights against the TS), the band's page (FunkLoop, BandFocus, LoopPlayer, BandPad, BandPage replacing the stub), the errands, raiders, levels 2 and 3 with the registry (all 13 errand calls placed exactly; level 2 and 3's hooks), the Venice plan test (hidesSpot's exact boundary covered at last); then the smoke groups trick, toll, band and kit (stand-ins named), with progress on 2.1 and controls on 2.3 as the TS. The session's own: the TS traces of 2.1 to 3.4 recorded once and the Godot sides run on the drafts and on the final code, the playtests, the lock captures' twins of levels 2 and 3, the 27 stage shots of levels 2 and 3 in both banks and their TS twins (`env-*`, ts_shots.mjs) with the Venice sheets (`env_sheets.py`), DEBUG > BAND, the debug web export and the web smoke's band case, the band's timing measured. Levels 2 and 3 at parity on the first trace (no difference for 33,615 steps from 2.1) and on the final code; both playtests to 3.4 equal the baselines. The reviews found no defect in the ported game code but one (the band pad's redraw key for NaN and the infinities, unreachable in play) and closed many test gaps (the fight tests 19 to 37, about 300 mutations over the phase); two smoke checks that could pass where the TS's would fail were tightened; two type errors in the dumps were fixed. APK version 100 (`port-10`, arm64, the port key); `npm test` (1801) and `npm run build` pass; `src/` unchanged | `7720239`, and this ledger |
