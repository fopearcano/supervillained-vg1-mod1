# Phase 06: Green Zone edition (the vertical slice)

**Goal.** The whole Green Zone test edition in Godot, as its own app and as a web build: the title over the frozen
park (portrait, disco lights, glitch), OPTIONS, QUIT, the briefing, the walk, pause, Level End, Game Over, the
"You've been supervillained" snap, the glitch transitions, Back everywhere, the pause in the background. The full game's
debug APK opens on the same title (the debug menu now behind a long press on the logo). The owner tests both on the
phone: the first time the Godot game looks like the game.

**Needs:** 05. **Size:** about 2,000 TS lines, plus the edition presets, the web smoke and the screens.

## Inputs

- TS files below and their tests; `src/main.ts`, `src/mainGreenZone.ts`, `src/greenZoneEdition.ts`, `vite.config.ts`
  (the edition's entry, title and files); `scripts/greenzone-smoke.mjs`; `DECISIONS.md` entries "A Green Zone test
  edition", "The title's publisher line reads SUPERVOID.CODE", "QUIT TO TITLE and RETRY ask first", "The app icon from
  the owner's purple logo"; `docs/SCRIPT-CONTRACT.md` sections 4 and 5 (the flow's members, the scene kinds);
  `docs/baselines/title.png`, `art-new-title.png`, `gz-briefing.png`, `gz-pause.png`, `gz-level-end.png`, `gz-snap.png`,
  `gz-supervillained.png`, `gz-attack-title.png`, `gz-card.png`; `docs/PHONE_TESTS.md` (the checks a phone needs).

## The TS files of this phase (17 files, 2,145 lines)

Each row of `FILES.md` with phase 06: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/core/flow/confirmOver.ts` | 30 | `godot/src/core/flow/confirm_over.gd` | PORT | in 06: the walk flow asks through it |
| `src/core/flow/greenZoneFlow.ts` | 19 | `godot/src/core/flow/green_zone_flow.gd` | PORT |  |
| `src/core/flow/walkFlow.ts` | 419 | `godot/src/core/flow/walk_flow.gd` | PORT |  |
| `src/greenZoneEdition.ts` | 97 | `godot/src/green_zone_edition.gd` | DATA+PORT | edition lists exported; checked against the export presets |
| `src/mainGreenZone.ts` | 39 | `godot/src/main.gd` | PORT | the same entry, OS.has_feature("greenzone") |
| `src/ui/effects/discoLights.ts` | 176 | `godot/src/ui/effects/disco_lights.gd` | PORT |  |
| `src/ui/screens/briefingScene.ts` | 117 | `godot/src/ui/screens/briefing_scene.gd` | PORT |  |
| `src/ui/screens/gameOverScene.ts` | 62 | `godot/src/ui/screens/game_over_scene.gd` | PORT |  |
| `src/ui/screens/levelEndLayout.ts` | 77 | `godot/src/ui/screens/level_end_layout.gd` | PORT |  |
| `src/ui/screens/levelEndScene.ts` | 214 | `godot/src/ui/screens/level_end_scene.gd` | PORT |  |
| `src/ui/screens/pauseScene.ts` | 80 | `godot/src/ui/screens/pause_scene.gd` | PORT |  |
| `src/ui/screens/supervillainedScene.ts` | 184 | `godot/src/ui/screens/supervillained_scene.gd` | PORT |  |
| `src/ui/screens/title/livesCounter.ts` | 55 | `godot/src/ui/screens/title/lives_counter.gd` | PORT |  |
| `src/ui/screens/title/menuShine.ts` | 57 | `godot/src/ui/screens/title/menu_shine.gd` | PORT |  |
| `src/ui/screens/title/titleLogo.ts` | 94 | `godot/src/ui/screens/title/title_logo.gd` | PORT |  |
| `src/ui/screens/title/titlePortrait.ts` | 70 | `godot/src/ui/screens/title/title_portrait.gd` | PORT |  |
| `src/ui/screens/title/titleScene.ts` | 355 | `godot/src/ui/screens/title/title_scene.gd` | PORT |  |

## Outputs (new, no TS twin)

| Path | What |
|---|---|
| `godot/export_presets.cfg` | "Web Green Zone" and "Android Green Zone": custom feature `greenzone`, package `com.zampano.supervillained.godot.greenzone`, name "SV GZ GODOT", the story-only files excluded by a filter that `scripts/godot/edition_filter.py` writes into these two presets from `godot/data/green_zone_edition.json` (story music, story sounds, the cast atlases the walk does not use, the zones it does not use); the edition's cut bank manifests (`editionBank`) exported by the dump into `godot/data/edition/` and read when the feature is on |
| `godot/tests/unit/test_green_zone_edition.gd` | the presets' filters against the edition data; the edition's entry reaches no story file (a scan of what `main.gd` loads with the feature on) |
| `scripts/godot/web_smoke.mjs` + `package.json` `godot:websmoke` | exports "Web Green Zone", serves it with a server that answers 404 for a missing file (Python's `http.server` does; Vite's would not), loads it in Playwright Chromium (SwiftShader), plays the title, OPTIONS and the start of the walk through keys, screenshots, fails on a console error, a failed request or a 404 |
| `scripts/godot/edition_filter.py` | writes the `include_filter` and `exclude_filter` lines of "Web Green Zone" and "Android Green Zone" from `godot/data/green_zone_edition.json` (the preset file is text: nothing else keeps it in step); `--check` exits 1 when they differ, and `verify.sh` runs it |
| `scripts/godot/export.sh` | targets `web-greenzone` (preset "Web Green Zone"), `apk-greenzone` ("Android Green Zone", debug: `build/apk/SUPERVILLAINED-godot-greenzone-debug.apk`), signed with the same port key |
| `godot/src/automation/screens.gd` | the title and overlay recipes: `title`, `art-new-title`, `options`, `controls`, `gz-briefing`, `gz-pause`, `gz-level-end`, `gz-snap`, `gz-supervillained`, `gz-attack-title`, `gz-card`, and the sideways ones `scripts/screenshot.mjs` takes |
| `godot/src/automation/smoke.gd` | the runners take `--edition=greenzone` to play the edition (`Edition.is_greenzone()`, phase 02: a preset's feature is not active on the command line); group `menus-walk` (title rows, OPTIONS, CONTROLS, briefing, pause and its rows, QUIT asking first, Back on each screen, level end, game over, retry) as `scripts/story-smoke.mjs`'s menus and controls checks for the walk |

## Steps

**A. The flow.** `confirmOver.ts` (the walk flow asks through it), `walkFlow.ts` (title over the frozen, blurred park; the briefing; walk and pause; Level End; Game Over;
glitch transitions; Back; the background pause; releasing the walk's scene when it ends, as the TS fixed), and
`greenZoneFlow.ts`. `main.gd`: the full game boots `Flow` (only the walk half until phase 09: the story rows show and do
nothing yet, or lead to the debug menu in debug exports; say which in `STATUS.md`), the edition boots `GreenZoneFlow`.

**B. The screens.** Title (`titleScene`, `titleLogo` with the text glitch shader, `titlePortrait` over the frames of
phase 03, `menuShine` clipped, `livesCounter`), `discoLights` (additive blend; the beat from the music's position),
briefing, pause, Level End (+ its sideways layout), Game Over, the snap (`supervillainedScene`, the halo blurred).
Every cosmetic `Math.random` through `SvRandom`, in place.

**C. The edition.** Presets, `edition_filter.py`, the cut manifests, `test_green_zone_edition.gd`, the debug menu behind a two-second press on
the title's logo (and F2) in debug exports only (D13); release exports have none.

**D. Checks on the platform.** On the debug APK, in the container: `aapt2 dump badging` for both apps (ids, names,
icons); the APK sizes in `STATUS.md`. Write the phone checklist of this phase into `docs/PHONE_TESTS.md` under a new
section "Godot builds" (Back on every screen, QUIT, the SUPERVOID.CODE link, LANDSCAPE with the rotation lock on and
off, the notch, keep-screen-on, immersive after a swipe, sound after the app was in the background).

**E. Screens and smoke.** The recipes above, upright and sideways, next to the TS baselines, for the full game and with
`--edition=greenzone` for the edition; smoke `menus-walk`, `walk` (both editions); `npm run godot:websmoke`.

**F. Exports and end.** `npm run godot:apk` (version code 60, `port-06`), `npm run godot:apk:greenzone`,
`npm run godot:web:greenzone`; `COMMON.md`, "End".

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/discoLights.test.ts` | 103 | `godot/tests/unit/test_disco_lights.gd` |  |
| `tests/greenZoneEdition.test.ts` | 158 | `godot/tests/unit/test_green_zone_edition.gd` | becomes a check of the export presets against the edition data |
| `tests/landscapeWalkHud.test.ts` | 516 | `godot/tests/unit/test_landscape_walk_hud.gd` | Green Zone HUD in 05-06; the cases that need ui/minigames/sideways in 07 |
| `tests/levelEndSideways.test.ts` | 54 | `godot/tests/unit/test_level_end_sideways.gd` |  |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:test` | all pass, `test_green_zone_edition` included |
| `--runner=smoke --group=menus-walk` and `--group=walk`, each also with `--edition=greenzone` | exit 0 |
| `python3 -I scripts/godot/edition_filter.py --check` | exit 0 |
| `npm run godot:websmoke` | exit 0: no console error, no failed request, no 404; the screenshot shows the title |
| `npm run godot:screens -- title art-new-title options controls gz-briefing gz-pause gz-level-end gz-snap gz-supervillained gz-attack-title gz-card` (+ sideways) and `godot:compare` | sheets looked at, differences listed in the report |
| `npm run godot:apk`, `godot:apk:greenzone`, `aapt2 dump badging` | both verify; ids `com.zampano.supervillained.godot` and `...godot.greenzone`; names "SV GODOT" and "SV GZ GODOT" |

## Send the owner

- `build/apk/SUPERVILLAINED-godot-greenzone-debug.apk` and `SUPERVILLAINED-godot-debug.apk` (attach), the title and
  screen sheets (render), the web edition's screenshot (render).
- What to try (the new section of `docs/PHONE_TESTS.md`, in short): the Green Zone app from its own icon: title, music and
  disco lights, OPTIONS, PLAY, the briefing, the walk to the end, Level End, Game Over and RETRY, QUIT (asks first),
  SUPERVOID.CODE opens the browser, Back on every screen, the app in the background and back, LANDSCAPE with the phone's
  rotation lock on and off. In the full game's app, hold a finger on the logo for two seconds: the DEBUG menu.
- Ask: does it look and feel like the current test edition? Anything different goes into the next session's work.
- The next prompt: phase 07.
