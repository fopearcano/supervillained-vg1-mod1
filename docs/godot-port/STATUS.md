# Godot port: status

The ledger of the port. **Every port session reads this file first and updates it last**, in the same commit as
its work. Plain words: the owner reads it too.

## Now

| | |
|---|---|
| Current phase | **03 Assets and audio: in progress (step C done: checkpoint `a4d11c3`)** (02 Runtime core done on 2026-12-16) |
| Next prompt to run | Phase 03 (`docs/godot-port/PROMPTS.md`), in a session started in the cloud environment `supervillained-vg1-mod1` (below: phases 01 and 02 were both started in "Default") |
| Integration branch | `godot-port`, created by phase 00 from `origin/claude/gifted-lovelace-ftvgq0` at `4caf442` |
| TS reference | `claude/gifted-lovelace-ftvgq0` at `4caf44299027962df7942fdcc708367497424c28` (2026-12-15, the commit that added this plan); its `src/` is identical to `42b8657`'s (checked: no difference) |
| TS fixtures | computed in the harness's Playwright Chromium by default (where the game boots; a pure dump may run in Node); no version pin: the comparisons allow an ulp or two of difference (README, D8) |
| TS baselines | **reproduced** on 2026-12-15 (phase 01): `npm run lock -- check playtest save` exit 0, "the locks hold: identical to the baselines": both playtests ("first", "random": 579,561 and 582,175 Math.random draws, 36 sub-levels, ending KNIGHT) and both saves identical to `docs/baselines/`, in 9.7 min. Phases 09 and 14 check again; if one ever fails, tier 3 compares with the live TS's reports (README, section 6) |
| Config literals | 3 of the config's 947 leaves are written as exact quotients in `config.gd` (`LOOP.STEP`, `PLAYER.FACING_HYSTERESIS.EXACT_CLEAR`, `ENERGY.IDLE_RECOVERY_RATIO`: Godot's parser reads their shortest text to other bits); every leaf proven bit for bit by `test_config_lock.gd` |
| Godot | 4.8-stable, standard build: `4.8.stable.official.6b1d9928d`, pinned in `scripts/godot/setup.sh` (`GODOT_VER=4.8`); export templates `4.8.stable` (web, Android, Linux); Android SDK platform 36, build-tools 36.1.0; JDK 17 |
| Port signing key | `godot/keystores/port-debug.keystore` (alias `androiddebugkey`, password `android`), made in phase 00: `CN=SUPERVILLAINED port debug, O=SUPERVILLAINED, C=IT`, SHA-256 `3809f9af991201dd87b4c3b525fe921ca17695efe542462ef82f80e87deaeea3`. Every APK must show this digest (`npm run godot:apk` prints it) |
| Cloud environment | `supervillained-vg1-mod1`, created on 2026-12-15 with the owner's approval: personal, for this repository, its setup script the text of `scripts/godot/setup.sh` as committed in phase 00, network limited to SETUP.md's hosts plus package registries and MCP servers. Not run by a session yet: the sessions of phases 01 and 02 were started in the "Default" environment, where `npm run godot:setup` installed the whole toolchain (apt packages, Godot, templates, SDK; about three minutes). Start phase 03 in `supervillained-vg1-mod1` (the owner picks the environment when starting a session); its first session confirms the toolchain was there (`npm run godot:setup` then says "present" for every step) |
| Fixtures size | 19 MB (113 files, about 167,000 cases; phase 02). Keep `godot/tests/fixtures/` under about 30 MB |
| Last green `npm run godot:verify` | 2026-12-16, phase 02, at `e327c4a` and again before the ledger commit (typecheck of the tools; prepare: 108 scripts parsed; 360 tests, 0 failures; dump:check: 113 fixtures and config.gd up to date; bake:check: 2 files up to date; smoke: menus-basic and debug-menu ok) |

## Phases

State: `not started`, `in progress (step X of the phase file)`, `done`, `done with open items`. "Owner test": what the
owner was sent and what he answered. Phases 02, 03, 05, 07, 08 and 11 are expected to take two sessions (a checkpoint
half way, named in each phase file).

| # | Phase | State | Sessions | Last commit | Owner test |
|---|---|---|---|---|---|
| 00 | Bootstrap | done | 1 | `5666b9b` | sent: the hello APK (`SUPERVILLAINED-godot-debug.apk`, "SV GODOT", 103 MB) and `phase00-hello.png` (2026-12-15); asked: the phone's model and Android version |
| 01 | Foundations | done | 1 | `9d17430` | sent: a report (no APK in this phase) |
| 02 | Runtime core | done | 1 | `e327c4a` | sent: the debug APK (`SUPERVILLAINED-godot-debug.apk`, version 20 `port-02`, opens on the DEBUG menu), the side-by-side sheets of OPTIONS and CONTROLS upright and sideways, the debug menu (2026-12-16) |
| 03 | Assets and audio | in progress (step C done) | 1 | `a4d11c3` | |
| 04 | World | not started | | | |
| 05 | Green Zone play | not started | | | |
| 06 | Green Zone edition | not started | | | |
| 07 | Story engine | not started | | | |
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

Files ported: 58 of 305 (`FILES.md`: the 13 config files, generated into `config.gd`, the 8 of `core/math` and
`core/util`, and phase 02's 37: `core/app`, `core/scene`, `core/render` (but the curve filter, 04), `core/input`, `core/state`
(but the campaign save, 07), `systems/greenZone/lives`, `ui/widgets`, `ui/text`, OPTIONS, CONTROLS and the confirm and
goodbye cards; `src/main.ts` in progress: the boot, the arguments, Back, the DEBUG menu, the runners). Tests ported: 12 of
111 done (curve, depth, projection, resample, configLock, gestures, input, lives, menuColumns, pickList, settings,
transition), 3 in progress (core: camera in 04; keptPlace: the layout cases in 04 and 05; sceneFilters: the title's and
the snap's cases in 06); 20 Godot-only test files (js_math, js_number, sv_random, stable_sort, color, emitter,
conventions, project_settings; game, scene, shaders, storage, js_json, js_url, format, pixel_text, logo, args, screens,
screens_layout); 360 tests in all. Stubs standing: 2 of 6 written (the AudioEngine, and Build, EnvironmentArt, TitleArt,
TitleAnim; phase 03 replaces them; `FILES.md`, "Stubs").

## Where the last session stopped

Phase 03, checkpoint after step C (`a4d11c3`, pushed): steps A (data export into `godot/data/`), B (`tiles`, `level`,
`map` with the every-map parse fixture) and C (the placeholder bake into `godot/art-baked/placeholders/` with the registry
fixtures; the manifest side; the building catalogue, PixelBuffer and the labelled block) are done and reviewed. The same
session goes on with D (the loaders: `build`, `environment`, terrain, landmarks, downscale; the title frames), E (audio)
and F/G; if it ends before the phase is done, the next session resumes at step D with the same prompt: check which of
those files exist and pass (`npm run godot:verify`), and finish the rest.

## Parity

| Check | State |
|---|---|
| Fixtures (tier 1) | 113 fixture files, about 167,000 cases (phase 02). Phase 01: Every exact rule bit for bit (round, the 32-bit operators, %, hypot, toFixed, the typed arrays' stores, the random streams, the sort, projection, depth, curve, keptPlace, color, resample, emitter). The wrapped maths, 33,016 samples within `check_near`: 32,967 bit-exact, the other 49 within 1 ulp (sin, cos, tan, asin, acos, atan, exp, log; atan2, tanh, pow all bit-exact). Listed boundary cases: 4 directions of `dirFromGridVector` on an exact sector edge, where Godot's atan2 is 1 ulp from Chromium's (`test_projection.gd`). `JsNumber.to_str` against node on 1,000,000 random doubles: all 572,463 that JS writes in at most 15 digits exactly as JS, every integer exactly as JS; `to_fixed` and `parse_decimal` on 200,000 each: none wrong. Speed, headless: `JsMath.round` 0.094 us a call; `StableSort` 10,000 numbers 28 ms, 10,000 records with ties 70 to 84 ms; `SvRandom.random()` 1.4 us a draw. Phase 02: computeViewport over 4,000+ windows, every field bit for bit; the saved-settings corpus (428 texts: Godot loads each to the TS's settings, and writes JSON that parses to the TS's; 424 texts byte-identical, the other 4 within an ulp of JS's reading); records and coins; URLSearchParams, the JSON texts (integer-only values written exactly as JS; 3 of 651 other texts spelt otherwise, reading back to the same doubles), formatSavedAt and the other formats; the joystick, swipe, double tap and keyboard vectors; layoutLines over 1,922 strings of src/ (15,586 layouts) and 72 PixelText renders pixel for pixel (Canvas2D reproduces Chromium's canvas compositing: every pixel equal, 4,808 partly transparent glow pixels included) and the logo; the menus' and screens' layouts over 13 views and the paint of the buttons, exact |
| Traces at parity (tier 2), by sub-level; those held to tier 3 by float noise at a boundary or a TS load at a batch's end, with the step | none yet (the Godot side comes in 05). The TS side is ready and reproducible: 1.1 traced for 3,600 steps twice and the Green Zone walk for 1,200 steps with `scripts/godot/inputs/greenzone-walk.json` twice, byte-identical, `trace_diff`: no difference |
| Playtest report vs `docs/baselines/playtest-*.md` (tier 3) | not run (the Godot playtest comes in 09); the TS reproduces the baselines (phase 01) |
| Screens side by side (tier 4) | Phase 02 (`docs/screens-godot/compare/`): CONTROLS upright and sideways identical to the TS's (100.00 %); OPTIONS upright: every text pixel identical, 929 frame pixels one level apart (the TS's frames are drawn at alpha 0.9 over the title's park, the port's over the debug menu's black), the backdrop otherwise (the park); OPTIONS sideways the same, and its ART row differs because the TS capture `docs/screens/landscape/p-options.png` is stale (ART: CURRENT where the fresh default and the baseline say NEW (TEST)). The filter cards (glitch, text glitch, title glitch, blur) look alike; the noise picks other rows and columns (SwiftShader and llvmpipe evaluate sin of large arguments differently), the blur within 2/255 |

## Open issues

One line each: what, where, since which phase, who must act (a session or the owner).

- `snap_2d_vertices_to_pixel` (project.godot and the SubViewport) moves the edges of a rectangle drawn at a half
  pixel one pixel right of where PIXI draws it. Phase 02's screens round every rectangle; a later screen with fractional
  rectangles (the paper cards of COUCH and GLOSSARY, 09) must be compared side by side for it. Since 02; phases 06 and 09.
- The runners do not fix the date and the time zone as the TS harness does (`FIXED_NOW`, 1 January 2026 UTC): the
  captures that show a saved date (COUCH, 09) need it. A bare `--seed` gives seed 1 (scripts/playtest.mjs reads it as
  NaN, 0). Since 02; phases 06 and 09.
- The TS capture `docs/screens/landscape/p-options.png` is stale (it shows ART: CURRENT; the baseline and a fresh game
  show NEW (TEST)): the sideways OPTIONS sheet differs on that row whatever Godot draws. TS screenshots are not
  re-recorded during the port; noted for the owner. Since 02.
- The OPTIONS of the DEBUG menu switches ART's setting only and never rebuilds a backdrop (there is none before the
  title): phase 03 makes the row switch the art bank in use, phase 06 rebuilds the title as WalkFlow does. Since 02;
  phases 03 and 06.
- The title's animated WebP (`assets/starting-page-images/app/Zampano-Samemala-4.webp`) cannot be decoded by Godot 4.8
  ("Failed decoding WebP image"): `scripts/godot/sync_art.py` copies it with Godot's "Skip" import beside it (neither
  imported nor exported), so the import is clean. Phase 03 adds its frames, decoded with Pillow, as planned. Since 00;
  phase 03.
- The owner's phone (model, Android version) is not known yet: asked in phase 00's report. Since 00; the owner.
- The cloud environment `supervillained-vg1-mod1` has not been used yet: the sessions of phases 01 and 02 were started in
  "Default" (which has no setup script, so `npm run godot:setup` installed the toolchain, about three minutes). Start the
  next session in `supervillained-vg1-mod1`. Since 01; the owner.
- What the conventions lint cannot see (it reads text, not types): Godot's maths through methods in drawing code
  (`Vector2.length()`, `angle()`, `rotated()`, `from_angle()` use Godot's sqrt, atan2, sin, cos) and `str()` of a float;
  each session's side-by-side review checks them by eye. Since 01; every session.
- The debug APK is 103 MB (arm64 only): it packs all the shipped art `sync_art.py` copies (98 MB, 40 MB of it music)
  although the hello screen shows one sheet. Expected (every later phase uses the art); phase 17 looks at the release
  builds' size. Since 00; phase 17.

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
- Every build opens on the DEBUG menu until the title exists (phase 06), the web export included.

## TS changes since the port began

None yet (phases 01 and 02 checked: `origin/claude/gifted-lovelace-ftvgq0` has no commit `godot-port` lacks). Each: a commit that changed the TS game or its art on `godot-port` (an art delivery, a merge from another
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
