# Phase 02: Runtime core

**Goal.** The engine room of the port: the fixed-step loop, the logical viewport at an integer scale inside the safe
area, the `Game` services, the scene stack and the glitch transition, the shaders, the pixel font and `PixelText`,
the input layer (keys, touches, gestures, the action queue), settings and records saved under `user://`, the menu
widgets, and the first screens (OPTIONS, CONTROLS, the confirm and goodbye cards). The automation bridge `Sv` and the
screenshot runner start here. The owner gets an APK with working menus.

**Needs:** 01. **Size:** about 3,700 TS lines, 1,200 lines of tests, plus the shaders, the bake tool and the automation.
**Two sessions expected**: checkpoint after step E (commit, push, `STATUS.md` "in progress (step E done)").

## Inputs

- TS files below and their tests; `docs/SCRIPT-CONTRACT.md` sections 1 to 3 (what `window.__sv`, `game` and `input`
  offer the scripts); `DECISIONS.md` entries "Plan (before M1)", "Sideways play (OPTIONS > LANDSCAPE, the owner)",
  "OPTIONS > DIFFICULTY" and "QUIT TO TITLE and RETRY ask first"; `docs/baselines/options.png`, `controls.png`.
- `android/app/src/main/java/com/zampano/supervillained/{MainActivity,QuitPlugin}.java` and `src/core/app/native.ts`
  (what Back, quit, links and orientation do).

## The TS files of this phase (37 files, 3,665 lines)

Each row of `FILES.md` with phase 02: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/core/app/boot.ts` | 48 | `godot/src/core/app/boot.gd` | PORT | PIXI init becomes project settings + Game._ready order; build, environment and title art are stubs until 03 (title player 06) |
| `src/core/app/display.ts` | 120 | `godot/src/core/app/display.gd` | PORT |  |
| `src/core/app/game.ts` | 175 | `godot/src/core/app/game.gd` | PORT | the AudioEngine is a stub with the TS interface until 03 |
| `src/core/app/loop.ts` | 77 | `godot/src/core/app/loop.gd` | PORT |  |
| `src/core/app/native.ts` | 47 | `godot/src/core/app/native.gd` | PORT |  |
| `src/core/input/gestures.ts` | 40 | `godot/src/core/input/gestures.gd` | PORT |  |
| `src/core/input/index.ts` | 11 | `-` | DROP | barrel |
| `src/core/input/input.ts` | 273 | `godot/src/core/input/input.gd` | PORT | class_name SvInput (Input is a Godot singleton) |
| `src/core/input/keyboard.ts` | 77 | `godot/src/core/input/keyboard.gd` | PORT |  |
| `src/core/input/pointer.ts` | 217 | `godot/src/core/input/pointer.gd` | PORT |  |
| `src/core/input/types.ts` | 70 | `godot/src/core/input/types.gd` | PORT | class_name InputTypes |
| `src/core/render/filters/blur.ts` | 11 | `godot/shaders/blur.gdshader` | SHADER | two-pass blur shader replaces PIXI BlurFilter |
| `src/core/render/filters/glitchFilter.ts` | 144 | `godot/src/core/render/filters/glitch_filter.gd` | SHADER | godot/shaders/<name>.gdshader + a small .gd driving its uniforms |
| `src/core/render/filters/textGlitchFilter.ts` | 116 | `godot/src/core/render/filters/text_glitch_filter.gd` | SHADER | godot/shaders/<name>.gdshader + a small .gd driving its uniforms |
| `src/core/render/filters/titleGlitchFilter.ts` | 194 | `godot/src/core/render/filters/title_glitch_filter.gd` | SHADER | godot/shaders/<name>.gdshader + a small .gd driving its uniforms |
| `src/core/render/text/pixelFont.ts` | 169 | `godot/src/core/render/text/pixel_font.gd` | PORT+BAKE | glyph atlas baked from the browser (godot/art-baked/font/) |
| `src/core/render/text/pixelText.ts` | 275 | `godot/src/core/render/text/pixel_text.gd` | PORT | CPU bake into ImageTexture |
| `src/core/scene/scene.ts` | 96 | `godot/src/core/scene/scene.gd` | PORT |  |
| `src/core/scene/transition.ts` | 74 | `godot/src/core/scene/transition.gd` | PORT |  |
| `src/core/state/records.ts` | 46 | `godot/src/core/state/records.gd` | PORT |  |
| `src/core/state/settings.ts` | 213 | `godot/src/core/state/settings.gd` | PORT |  |
| `src/core/state/storage.ts` | 33 | `godot/src/core/state/storage.gd` | REPLACE | FileAccess JSON under user:// |
| `src/systems/greenZone/lives.ts` | 17 | `godot/src/systems/green_zone/lives.gd` | PORT | settings clamp the lives |
| `src/ui/screens/confirmScene.ts` | 67 | `godot/src/ui/screens/confirm_scene.gd` | PORT |  |
| `src/ui/screens/controlsScene.ts` | 187 | `godot/src/ui/screens/controls_scene.gd` | PORT |  |
| `src/ui/screens/goodbyeScene.ts` | 35 | `godot/src/ui/screens/goodbye_scene.gd` | PORT |  |
| `src/ui/screens/optionsLayout.ts` | 27 | `godot/src/ui/screens/options_layout.gd` | PORT |  |
| `src/ui/screens/optionsScene.ts` | 125 | `godot/src/ui/screens/options_scene.gd` | PORT |  |
| `src/ui/screens/soundItems.ts` | 31 | `godot/src/ui/screens/sound_items.gd` | PORT |  |
| `src/ui/text/format.ts` | 63 | `godot/src/ui/text/format.gd` | PORT |  |
| `src/ui/widgets/logo.ts` | 80 | `godot/src/ui/widgets/logo.gd` | PORT |  |
| `src/ui/widgets/menu.ts` | 169 | `godot/src/ui/widgets/menu.gd` | PORT |  |
| `src/ui/widgets/menuButton.ts` | 50 | `godot/src/ui/widgets/menu_button.gd` | PORT | class_name SvMenuButton |
| `src/ui/widgets/overlay.ts` | 38 | `godot/src/ui/widgets/overlay.gd` | PORT |  |
| `src/ui/widgets/paperCard.ts` | 78 | `godot/src/ui/widgets/paper_card.gd` | PORT |  |
| `src/ui/widgets/pickList.ts` | 96 | `godot/src/ui/widgets/pick_list.gd` | PORT |  |
| `src/ui/widgets/retro.ts` | 76 | `godot/src/ui/widgets/retro.gd` | PORT |  |

## Outputs (new, no TS twin)

| Path | What |
|---|---|
| `godot/project.godot` | autoloads `Game` (`res://src/core/app/game.gd`) and `Sv` (`res://src/automation/sv.gd`); `default_bus_layout.tres` (Master, Music, SFX) |
| `godot/shaders/glitch.gdshader`, `title_glitch.gdshader`, `text_glitch.gdshader`, `blur.gdshader` | the PIXI filters' GLSL as `canvas_item` shaders, same uniforms, same `fract(sin(dot(...)))` noise; `blur` two-pass, matching `BlurFilter`'s strength and quality as used |
| `godot/src/automation/sv.gd` | `class_name`-less autoload `Sv`: `game()`, `scene()`, `top()`, `step(n)` (n fixed steps then one render; `step(0)` renders without moving a clock), `art()` and `world()` (stubs until 03/04), `args` |
| `godot/src/automation/args.gd` | parses `OS.get_cmdline_user_args()` (`--runner`, `--scenario`, `--out`, `--seed`, `--story`, `--skip`, `--auto`, `--skill`, `--ending`, `--choice`, `--as`, `--art`, `--world`, `--difficulty`, `--debug`, `--char`, `--landscape`, `--size`, `--edition`); on the web, `JavaScriptBridge.eval("location.search")` with the TS names |
| `godot/src/core/app/edition.gd` | `Edition.is_greenzone()`: `OS.has_feature("greenzone")` (the export preset's custom feature) or `--edition=greenzone` (a preset's custom features are not active when the project runs from the command line, so the runners need the argument); every edition branch reads this one helper |
| `godot/src/port/js_json.gd` | `JsJson.stringify(v)` and `JsJson.parse(s)`: Godot's `JSON` with the flags the files need, in one place (keys in insertion order, `sort_keys` off; full precision, 17 significant digits, which read back within an ulp: README, D8), keeping the TS files' shape and keys (a whole number written `3`, not `3.0`, if Godot's output differs there); numbers come back as floats, as the TS reads them. It needs no exact number text. Settings and records are saved with it from this phase, the campaign in 07 |
| `godot/src/automation/runner.gd` | the game-level runner: picks a runner by `--runner`, stops the real-time loop, counts logged errors (`OS.add_logger`, as `tests/run_tests.gd`: errors fail, warnings are printed; a short list of known engine messages that are not the game's, such as Xvfb's "Could not set V-Sync mode", is ignored and written in the runner) and quits with 0 or 1 |
| `godot/src/automation/screens.gd` | screenshot scenarios: `--scenario=<id>` steps the game by the recipe (as `scripts/screenshot.mjs`), waits for `frame_post_draw`, saves the `SubViewport` image (logical size) to `--out` |
| `godot/src/automation/smoke.gd` | the smoke runner: `--group=<name>` runs a named check (this phase: `menus-basic`), later phases add groups and sub-levels; fails on logged errors and on missing textures |
| `godot/src/automation/debug_menu.gd` | debug exports only (D13): a menu built with the ported `Menu`: OPTIONS, CONTROLS, CONFIRM (a test question), QUIT; later phases add rows; the debug APK opens on it until the title exists (phase 06) |
| `scripts/godot/bake_art.mjs` | opens the TS game in the harness (Vite dev server + Playwright), imports TS modules in the page (`await import('/src/...')`: no change to `src/`) and writes bakes; this phase: the pixel font's glyph atlas (`pixelFont().atlas` as PNG), its metrics (advance, cell height, every glyph's position, the `ə`, `ˈ`, `ː` glyphs) into `godot/art-baked/font/`, and reference renders of `PixelText` style combinations (colour, scale, outline, glow, shadow, align, wrap, spans) into `godot/tests/fixtures/text/` |
| `scripts/godot/shot.sh`, `scripts/godot/side_by_side.py` | one Xvfb screenshot; a TS and a Godot capture next to each other with the share of identical pixels (TS halved to the logical size) |
| `package.json` | `godot:bake`, `godot:bake:check`, `godot:shot`, `godot:screens`, `godot:compare`, `godot:smoke` |

## Steps

**A. Loop, display, Game.** `FixedStep` and `GameLoop` (driven from `Game._process`, not `_physics_process`),
`computeViewport` and the presentation: the game's root is a `SubViewport` of the logical size (nearest filter, 2D
snap, black clear) shown by a `TextureRect` at `scale x` size and at the safe area's offset (stretch mode stays
`disabled`: the plan's check under Xvfb gave a 200 x 430 capture from a 400 x 860 window this way, and 430 x 200 with
`--resolution 860x400`); recomputed on `get_tree().root.size_changed`; `DisplayServer.get_display_safe_area()` is in screen
coordinates (under Xvfb it is the whole 1280 x 1024 screen): intersect it with the window's rectangle; `touchScreen()` from
`DisplayServer.is_touchscreen_available()`. `Game` keeps the TS step order exactly (time, input update, pending
input cleared while a transition swaps, scenes update, transition update) and the frame order (scenes render, then
draw). `Native`: quit on Android only, `OS.shell_open` for http/https, `set_auto_rotate` through
`DisplayServer.screen_set_orientation` (sensor when LANDSCAPE is on, portrait when off). Back:
`NOTIFICATION_WM_GO_BACK_REQUEST` calls the top scene's `back()`. Pause on `NOTIFICATION_APPLICATION_PAUSED` and focus
loss as the TS does on `visibilitychange`/`blur`. The `AudioEngine` (a no-op with the TS interface) and the art builds
`boot` calls are stubs until phase 03 (`FILES.md`, "Stubs").

**B. Scenes and transition.** `SvScene`, `SceneManager` (update top-down to the first `pauses_below`, render all;
dispose = `remove_child` now and `queue_free`), `ScreenTransition` with the glitch shader on the presenting
`TextureRect` (logical rows stay logical).

**C. Shaders.** The four `.gdshader` files; a test that each compiles (`Shader.code` loaded, no errors logged) and that
its uniforms are the TS ones; screenshots of a test card at fixed uniforms next to the TS filter's output (the
bake tool can render the TS filters on the same card) for the report.

**D. Pixel font and text.** `bake_art.mjs` (font and text references), `PixelFont` over the baked atlas (`glyph_x`,
`inked`), `PixelText extends Node2D` baking into an `ImageTexture` (`Image.blend_rect` of tinted glyphs), the anchor
and pivot API of the TS, redrawn only on change; members clashing with `Node2D` renamed. Tests: `layoutLines` over a
corpus (every string in `src/` is uppercase ASCII), measured sizes, and the reference renders compared pixel for pixel.

**E. Input.** `types`, `gestures`, `keyboard` (from `InputEventKey.physical_keycode` to the TS code strings:
`Space`, `Enter`, `NumpadEnter`, `KeyJ`, `ShiftLeft`...; `echo` as repeat), `pointer` (touches by `index`, the mouse as
one pointer, positions mapped through the presentation rect; buttons hit in `buttons` insertion order), `SvInput`
(`move`, run modes, `consume`, `consumeAny`, `consume_continue`, presses and taps, `override`, `trigger`, `push_tap`,
the action TTL on the logic clock). `Game._input` feeds it. Port `tests/input.test.ts` and `gestures.test.ts` with the
same event sequences.

**F. State.** `JsJson`, `Storage` (one JSON file per key under `user://`, the TS key names, read and written with
`JsJson`), `Settings` (every field validated as the TS), `Records`, `Lives`, `Edition`. A corpus of saved settings (valid,
legacy `volume`, RUN HOLD, garbage, numbers with long fractions) dumped from the TS with what `loadSettings` makes of each
and the JSON `saveSettings` writes: Godot reads each one to the same settings, and writes JSON with the same keys that
parses back to the same values (compared parsed, key order free, as every save: integers and strings exactly, other
numbers with `check_near`; `JsJson` happens to keep the TS's key order, but no check relies on it).

**G. Widgets and screens.** `retro`, `menuButton`, `menu`, `overlay`, `paperCard`, `pickList`, `logo` (the lettering on
an `Image`), `format` (clock injected), then `ConfirmScene`, `GoodbyeScene`, `OptionsScene` (+ `optionsLayout`,
`soundItems`), `ControlsScene`. Rows that act on later systems (ART, WORLD) change the setting only. Layout fixtures
over the viewport grids (`rowsPerColumn`, `menuStep`, `tapHit`, `columnStep`, `optionsPlace`).

**H. Automation and the debug menu.** `Sv`, `args`, `runner`, `screens` (scenarios `options`, `controls`,
`options-landscape`, `controls-landscape` following `scripts/screenshot.mjs` and `scripts/lockCaptures.mjs`), the debug
menu as the boot scene. Side-by-side sheets with `docs/baselines/options.png` and `controls.png`; look at every one.

**I. Exports and end.** `npm run godot:apk` (version code 20, name `port-02`), `npm run godot:web`; `COMMON.md`, "End".

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/gestures.test.ts` | 34 | `godot/tests/unit/test_gestures.gd` |  |
| `tests/input.test.ts` | 454 | `godot/tests/unit/test_input.gd` |  |
| `tests/lives.test.ts` | 26 | `godot/tests/unit/test_lives.gd` |  |
| `tests/menuColumns.test.ts` | 64 | `godot/tests/unit/test_menu_columns.gd` |  |
| `tests/pickList.test.ts` | 179 | `godot/tests/unit/test_pick_list.gd` |  |
| `tests/sceneFilters.test.ts` | 70 | `godot/tests/unit/test_scene_filters.gd` | rewritten: materials freed with their owner; title and snap cases in 06 |
| `tests/settings.test.ts` | 311 | `godot/tests/unit/test_settings.gd` |  |
| `tests/transition.test.ts` | 74 | `godot/tests/unit/test_transition.gd` |  |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:test` | all pass (the tests below plus every earlier one) |
| `npm run godot:bake` then `npm run godot:bake:check` | the second exits 0 |
| `npm run godot:dump:check` | exits 0 |
| `npm run godot:screens -- options controls options-landscape controls-landscape` | four PNGs in `docs/screens-godot/` |
| `npm run godot:compare -- options controls` | sheets in `docs/screens-godot/compare/`; text and rows in the same places as the TS (say how many pixels differ and why) |
| a headless run: `--runner=smoke --group=menus-basic` (opens OPTIONS from the debug menu, changes TEXT SPEED and SOUND with `trigger`, leaves with `back`, reads `user://` settings) | exit 0, the settings file holds the new values |
| `npm run godot:apk`, `apksigner verify`, `npm run godot:web` + web shot | exit 0; the web page shows the debug menu, no console errors |
| `npm test`, `npm run build` | pass |

## Send the owner

- The APK (attach) and the side-by-side sheets of OPTIONS and CONTROLS, upright and sideways (render).
- What to try: the app opens on a DEBUG menu (a development screen only test builds have). Open OPTIONS: tap each row,
  move with the keys if a keyboard is attached; turn LANDSCAPE on and turn the phone: the menu lays out sideways; turn it
  off: it stays upright; TEXT SPEED, LIVES and the controls rows change; leave and come back: the choices are kept; Back
  closes a screen; the notch and rounded corners do not cut anything. Sound comes in the next phase.
- The next prompt: phase 03.
