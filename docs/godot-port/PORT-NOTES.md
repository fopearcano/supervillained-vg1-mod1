# The Godot port's working notes

This is `godot/CLAUDE.md` as it stood at the end of port phase 17 (2026-12-18), moved here word for word at the
switch-over (phase 18) and kept as the record of the port: the rules the port followed, what each phase learned about
Godot 4.8 and GDScript, and the habits of the test runner and the runners. Only its headings are one level lower. The
project instructions are now the root `CLAUDE.md`: it carries the lasting rules (its "The Godot rules" keep the numbers
of the "Porting rules" below; rule 15, "No forward references", ended with the port, and its number now holds the rule
on global class names), the tests' rules and a summary of the gotchas. The game's code and tests cite these notes
as "godot/CLAUDE.md" (a rule's number, a phase's section, "Tests", "Fixtures that bite"): they lead here.

Read them with the switch-over in mind. The TypeScript game in `src/` is no longer on the branch: it is kept under the
tag `web-ts-final` (commit `68282d6`), with the port's TS-side tools named below (the dumps, the bakes, `ts_trace.mjs`,
`ts_shots.mjs`, the TS twins of the debug scenes, `side_by_side.py`, `contact_sheet.py`, `env_sheets.py`,
`route_inputs.mjs`, `sync_art.py`). The commands `npm run godot:<name>` are now `npm run <name>` (`godot:test` is
`npm test`, `godot:web` and `godot:web:greenzone` are `npm run build` and `build:greenzone`, `godot:apk` and
`godot:release` are `npm run android:apk` and `android:release` (and their `:greenzone` twins), `godot:ios` is
`npm run ios`, `godot:pages` `npm run pages`); `godot:dump`, `godot:bake`, `godot:compare` and `godot:contact` are gone,
and `npm run trace` runs the Godot game alone (`--against=<an earlier trace>`). `docs/screens-godot/` and
`docs/baselines-godot/` are now `docs/screens/` and `docs/baselines/`; `docs/godot-port/AUTOMATION.md` is
`docs/AUTOMATION.md`; the art `sync_art.py` copied into `godot/art/` is committed there with its `.import` files (the
title's frames are made by `scripts/art/title_frames.py`); `godot/src/config/config.gd` is edited by hand and its lock's
golden written by `npm run record-config` (rule 11's generator is gone); the fixtures are frozen goldens (DECISIONS.md,
"Godot is the game").

---

## CLAUDE.md: the Godot project (`godot/`)

SUPERVILLAINED is being ported from TypeScript + PixiJS + Capacitor to **Godot 4.8 (standard build), typed
GDScript, Compatibility renderer**. The TypeScript game in `src/` is the reference and is not edited during the
port. The ledger (read it first): `docs/godot-port/STATUS.md`; the plan: `docs/godot-port/README.md`; every file's target:
`docs/godot-port/FILES.md`; the toolchain: `docs/godot-port/SETUP.md`. The game's rules (one story, `docs/STORY.md`
canonical; art from ChatGPT through the importer; saves versioned; sideways layouts; English uppercase pixel text;
non-lethal fights; ADAPTATION marks; the autopilot wins every sub-level; every level of 2 to 8 holds 150 s of action)
are in the root `CLAUDE.md` and hold here unchanged.

**Behaviour first.** Port what the TypeScript does, bugs included: same numbers, same order of updates, same
random draws, same text. Anything to improve goes into `docs/BACKLOG.md` ("After the Godot switch-over").

### Commands (from the repository root)

```bash
npm run godot:setup                 # toolchain (scripts/godot/setup.sh), idempotent
npm run godot:prepare               # copy the art into godot/art/, import, parse every .gd
npm run godot:test [-- <filter>]    # unit tests, headless (godot/tests/run_tests.gd)
npm run godot:dump [-- --only=<area,...>]   # fixtures and config.gd from the TS (the harness's Chromium); :check fails if stale
npm run godot:bake                  # font atlas and placeholder art baked from the TS (godot/art-baked/); :check
npm run godot:sounds                # the synthesized sounds baked to WAV (godot/art-baked/audio/); godot:sounds:check
npm run godot:tools-data            # the tables the tools read and the edition's cut manifests, written by the game; -- --check
node scripts/godot/ts_shots.mjs [<name>...]   # TS captures with no baseline (docs/screens-godot/ts/), for godot:compare
npm run godot:shot -- --scenario=<id>   # one screenshot under Xvfb; godot:screens for the set; godot:compare for TS vs Godot
npm run godot:smoke -- [ids|groups]     # sub-levels (by skips; --auto: the autopilot) and flow checks, headless
npm run godot:trace -- --story=3.2      # TS and Godot step by step; the first step that differs (07: both sides)
node scripts/godot/trace_diff.mjs a.jsonl b.jsonl   # two traces compared (d: fields within 1e-6, the rest exactly)
npm run godot:playtest -- [flags]       # the autopilot, headless; the report in the TS format
npm run godot:web | godot:web:greenzone | godot:websmoke [-- --full | --band | --parade]
npm run godot:apk | godot:apk:greenzone | godot:release | godot:release:greenzone
npm run godot:ios                   # the Xcode project into build/ios/ (built on GitHub's Mac: .github/workflows/ios.yml)
npm run godot:pages                 # the Web Green Zone export as GitHub Pages serves it (build/pages/)
npm run godot:licenses              # godot/LICENSES.txt (Godot's and the font's licences, packed in every export); -- --check
python3 -I scripts/godot/app_version.py [--set <code> <name>]   # every preset's version from scripts/godot/version.json; --check
node scripts/gen-android-assets.mjs # the icons and the boot splash into godot/branding/ (and the TS apps' own, unchanged)
npm run godot:verify                # the gate before every push
```

Godot itself, when needed: always under `timeout`; `--headless` for logic, `xvfb-run ... --rendering-driver opengl3`
for pixels; outputs as absolute paths. `docs/godot-port/SETUP.md`, sections 5 and 6, has the verified forms and the
gotchas (import first; a script error in `_init` hangs; `--headless` draws nothing).

### Layout

`godot/src/` mirrors `src/`: `src/a/bCd/eFg.ts` is `godot/src/a/b_cd/e_fg.gd` (every segment snake_case). Barrels
are dropped. Also: `src/port/` (JS semantics: `JsMath`, `JsNumber`, `SvRandom`, `StableSort`, `JsJson`), `src/automation/` (the
`Sv` autoload standing for `window.__sv`, the runners, the debug menu), `shaders/`, `data/` (JSON exported from the
TS, committed), `art/` (the shipped art copied from `public/` and `assets/`, not in git until the switch-over),
`art-baked/` (PNG/WAV baked once from the TS code, committed), `tests/`, `tools/`, `keystores/` (the port's one signing
key, committed: a debug key, not a secret). The `.gd.uid` file Godot writes next to every script is committed with it.
`scripts/godot/sync_art.py` fills `art/` (`--check`: exit 1 if it is stale); a file Godot cannot decode (the title's
animated WebP) is copied with an `.import` of Godot's "Skip" written beside it (`SKIP_IMPORT_GLOBS`), so the import
logs no error and the exports leave it out.

Layers as in the TS (an import points down): `main.gd` and `core/flow` -> `content` -> `story` -> `ui` -> `entities`
-> `core` services -> `systems` -> `core/math`, `core/util`, `port` -> `config`.

### Porting rules

1. **One TS file, one GDScript file, side by side.** Same classes, functions, members, statement order and comments
   (translated where they name TS things). The file starts with `## Port of src/<path>.ts`. `class_name` is the TS
   class the file exports, else the module name; it must be unique and must not be a Godot class (`Input`,
   `Projection`, `Curve`, `Color`, `Control`, `Environment`, `Engine`, `MenuButton`, `Time`...): `FILES.md`'s notes give
   the names settled (`SvInput`, `SvCurve`, `ColorUtil`, `CombatRules`, `ForageRules`, ...). Extra exported
   classes become inner classes. Members clashing with `Node2D`/`CanvasItem` members (`scale`, `position`,
   `visible`, `name`, `width`, `height`, `rotation`...) are renamed; write the rename in `FILES.md`. An inner class may
   not be named like a Godot class either (`Display.SvViewport`, not `Viewport`), nor a member like a signal or an
   `Object` method: the TS `draw(sel, blink)` of a button is `paint` (CanvasItem has a `draw` signal), the TS
   `storage.get`/`set` are `Storage.get_value`/`set_value`.
2. **Typed everything.** `var x: float`, `func f(a: int) -> void`, `Array[Step]`, typed dictionaries where the keys
   and values have one type. `:=` only where the type is obvious. Warnings `untyped_declaration`, `integer_division`
   and `shadowed_global_identifier` are errors. A `for` variable is typed too (`for x: float in a`): Godot 4.8 refuses
   an untyped one unless what it walks is typed (an `Array[T]`, a packed array), whose element type it infers.
3. **Numbers behave like JavaScript.**
   - Game numbers are `float`. `int` only for indices, counts and bit operations; cast at the use (`int(Config.X)`).
   - `Math.round(x)` is `JsMath.round(x)` (halves go up: -2.5 gives -2), never `round()`.
   - `Math.floor` for an index is `floori`; `%` on floats is `JsMath.rem` (the sign of the dividend; `posmod` differs);
     `a / b` with two ints never.
   - `Math.hypot` is `JsMath.hypot` (V8's algorithm, exact; `hypot3`, `hypot_n` for more arguments). `sin`, `cos`,
     `tan`, `asin`, `acos`, `atan`, `atan2`, `exp`, `log`, `pow`, `**`, `sqrt` (and `tanh`) are `JsMath.*` too, anywhere
     in `godot/src/` outside `port/`, logic and drawing alike (the lint cannot tell them apart inside a file, and a
     wrapper costs nothing): thin wrappers of Godot's built-ins, the platform's maths, which may differ from Chromium's by
     an ulp or two (accepted: README, D8; measured in phase 01: within 1 ulp, most samples bit-exact). They stay in one
     place so an exact version could slot in later; never port a maths library. The wrappers keep JS's domain rules where
     Godot's differ: Godot's `asin`/`acos` clamp their argument to [-1, 1], JS gives NaN outside; `JsMath.pow` gives NaN
     for a NaN exponent and for 1 or -1 to an infinite power (C gives 1), and V8's exact cases (`x ** 2` is `x * x`,
     write it so; `** 1`, `** -1`, `** 0.5`).
   - GDScript resolves a bare call of a global function (`sin`, `round`, `max`, `seed`, `range`, `str`...) to Godot's,
     even inside a class that defines a static function of that name (inside `JsMath`, `sin(x)` is Godot's; inside
     `Rng`, `range(...)` is Godot's: call `self.range(...)`): always qualify. A variable or parameter named like one
     (`sign`, `seed`, `max`, `min`, `range`, `len`, `int`) is a parse error (`shadowed_global_identifier`): rename it
     (`min_value`, `length`, `int_in`), and a constructor parameter named like the member it sets is `p_x`.
   - **No literal `-0.0`.** GDScript keeps one constant for the literals `0.0` and `-0.0` of a function (a named `const`
     too; whichever comes first wins: measured in 4.8, phase 02), so the sign is lost or given to the other. Write -0
     as `JsNumber.from_bits("d:8000000000000000")` at run time (the lint refuses a literal `-0.0` in `godot/src/`; tests
     beware too).
   - `Math.floor`, `ceil`, `abs` are `floorf`, `ceilf`, `absf` (the same IEEE results). `Math.max`/`min` are `maxf`/`minf`
     only where no NaN and no signed zero can reach them (`maxf(0.0, -0.0)` is -0, JS's `Math.max(0, -0)` is 0;
     `maxf(NAN, 1.0)` is 1, JS gives NaN); otherwise `JsMath.max`/`min`. `Math.sign` is `JsMath.sign` (`signf(-0.0)` is
     +0). `Math.PI` is `PI`, `Math.SQRT2` is `JsMath.SQRT2`.
   - `Math.imul`, `>>> 0`, `| 0`, `<<`, `>>`, `>>>` are `JsMath.imul/u32/i32/shl/shr/ushr` (ints in, ints out; JS's
     ToInt32 of any double). A store into a `Uint8ClampedArray` is `JsMath.u8_clamp(x)` into a `PackedByteArray` (ties
     to even); a `Float32Array` is a `PackedFloat32Array` (its stores round like JS's; `Math.fround` is `JsMath.fround`).
   - **Float literals Godot reads exactly.** Godot's float parser is not correctly rounded (`0.016666666666666666`,
     `9007199254740991.0`, `1.0e-300`, `1.0e24` come out an ulp or more off). Measured in phase 01 on 18,179 literals: it
     reads the written digits (every zero counts, `_` apart) as an integer M times 10^X, the fraction digits moved into
     X, and is exact only when M has at most 18 digits, M <= 2^53 and -22 <= X <= 22. Keep a literal within that (short
     decimals like `0.62` or `2.2` are), else write what the TS computes (`1.0 / 60.0`), an integer constant
     (`const TWO53: float = 9007199254740992`), or an exact quotient as `config.gd` does (`<odd integer> / <power of two
     up to 2^30>.0 / ...`; a whole number `float(<integer>) * 2^k.0`). The lint applies that rule outside `config/`,
     which `npm run godot:dump` proves leaf by leaf.
   - `a || b` on numbers is `a if a != 0.0 else b` (and NaN counts as false); `x ?? y` is an explicit null check.
   - `toFixed(n)` is `JsMath.to_fixed(x, n)` for n = 0..100 (an exact tie goes to the larger magnitude, as JS does;
     Godot's `String.num(x, n)` is printf's `%.nf`, ties to even, trailing zeros dropped to one, and it writes at most 32
     decimals, so `to_fixed` builds longer ones from the bits; an n outside 0..100 logs an error, JS's RangeError); `+x.toFixed(n)` (a debug state's number) is
     `JsNumber.parse_decimal(JsMath.to_fixed(x, n))`, never `snappedf` or a rounding; a non-integer the TS shows
     as text goes through `JsNumber.to_str(x)` (no `3.0`). Port each formatting call as it is (`toFixed`, `padStart`,
     `String(x)`) and check its text against a fixture. Settings, records and saves are JSON through `JsJson` (Godot's
     `JSON` with keys in insertion order and 17 significant digits).
   - **No `Vector2` in logic** (`systems/`, entity `step`/`update`, story rules, the autopilot): positions are two
     `float`s. `Vector2` only where a node is placed or drawn. The TS's `{x, y}` and rectangle objects are the inner
     classes settled in phase 01: `SvProjection.Vec2` (x, y), `Depth.Rect` (x, y, w, h), `Depth.Sortable` (gx, gy,
     depth_bias, id: `Depth.compare_depth` reads those members from any object), `SvCurve.Bend` (the TS `Curve`: Godot
     owns that name); never `Rect2` (float32 too).
4. **Random draws in the TS order.** Every `Math.random()` is `SvRandom.random()`, at the same place, in the same
   order, cosmetic ones included (a particle's draw moves the next cat's). Every `new Rng(seed)` is `Rng.new(seed)`
   (mulberry32, bit-exact). Never Godot's `randf()`, `randi()` or `RandomNumberGenerator` in game code.
5. **Order.** Every TS `.sort` is `StableSort.sort(array, compare)` with the same comparator (a stable merge sort: JS
   sorts are stable, `sort_custom` is not; for a consistent comparator the order is V8's, and the painter's sort's near
   ties may come out in another order, which only changes drawing: README, D8).
   `Map`/`Set` are Dictionaries (insertion order, as in JS); deleting while iterating goes over `keys()` copied first. Iteration order of entities, foes, timers and actors is the TS insertion order.
6. **No exceptions.** A TS `throw` becomes `push_error(...)` plus an explicit failure return; the callers that relied
   on the throw check it. The test runner and the game-level runners fail on any logged error (warnings are printed,
   not counted); a test of a TS `toThrow` wraps the call in `expect_errors(1, func() -> void: ...)`.
7. **Lambdas capture by value.** A TS closure that reassigns an outer `let` becomes state in a Dictionary or a small
   `RefCounted` shared by reference (`var sc := {"pulley": null}`). Stateful step factories (`move`, `wait`,
   `followLeader`, `lullWalk`, `bandSpot`, `bandWalk`) are Step classes.
8. **One loop.** Logic runs only from the fixed step of `Game` (`update(dt)` / `step(dt)` with dt = 1/60), never in
   `_process` or `_physics_process` of a game object; visuals in `render(alpha)` / `sync(alpha)`; render clocks fed by
   `frame_dt` only. Render code runs headless too (only GPU drawing is skipped), so a random draw the TS makes while
   rendering stays in `render`/`sync`, at the TS cadence; `_draw()` only paints from state and never draws a random
   number or changes state (Godot calls it when it likes, and never headless).
9. **Nodes.** Game objects extend `Node2D` and own their children (the TS "extends Container"); a `Graphics` is a
   `Node2D` drawing in `_draw()` with `queue_redraw()` on change, antialiasing off (`SvGraphics`, `port/sv_graphics.gd`,
   records the PIXI calls: `clear()`, `rect(...)`, `fill(color, alpha)`; it cuts a fill's alpha to a byte as PIXI does:
   0.9 blends at 229/255); a canvas the TS paints with the 2D context (`fillRect`, `drawImage`, `globalAlpha`) is a
   `Canvas2D` (`port/canvas2d.gd`: Chromium's compositing, rounding included, then `to_image()`); a sprite is a `Sprite2D` with
   `centered = false` and `offset = -anchor`; PIXI `tint` is `self_modulate`, `alpha` is `modulate.a`. A PIXI
   `destroy()` is `remove_child` now plus `queue_free()`, and the TS `alive` flags stay. No `.tscn` for game objects;
   no Godot physics, `TileMapLayer`, Y-sort, `Camera2D`, `Control` themes, `Label`, `RichTextLabel`, `InputMap` for game
   input, `VirtualJoystick`, `AStar2D`, `AnimatedSprite2D` autoplay: the game's own versions are ported (README, D6).
10. **Art by path.** Textures come from the `Textures` registry by name, loaded by `res://` path at run time; never
    `preload` art in a script, never a `uid://` reference to art (the `.import` files under `godot/art/` are made on
    each clone until the switch-over). No art is generated by code (DECISIONS.md, "Art from ChatGPT, maps by Claude"):
    the placeholders are the baked PNGs of `art-baked/` and the labelled building block (`building_art.gd`).
11. **Numbers live in `config/`.** `godot/src/config/config.gd` is generated from the TS config
    (`npm run godot:dump`); never edit it by hand before the switch-over. `Config.STORY.MINI.OUTRO`, `Config.C.<name>`.
12. **Text.** Every game text is a `PixelText` (the baked Press Start 2P atlas), uppercase as in the TS.
13. **Kinds.** Scenes, steps and mini-games have `kind: String` equal to the TS class name; automation and reports read
    it (the TS read `constructor.name`).
14. **Sideways.** Every screen and HUD keeps its sideways branch (`Display.is_landscape(w, h)`); the upright layout is
    the one the TS locks show.
15. **No forward references.** GDScript refuses a type it does not know: a file never names a class of a later phase.
    Where the TS does, use the stub `FILES.md` lists ("Stubs": the later file's path and `class_name`, only the members
    used, the TS behaviour for the cases reached so far, `## STUB until phase NN` on top); the later phase replaces it.
16. **One edition switch.** The Green Zone edition is `Edition.is_greenzone()` (the export feature `greenzone`, or
    `--edition=greenzone` on the command line, where a preset's feature is not active); never `OS.has_feature` directly.

### The runtime (phase 02)

- `Game` (`core/app/game.gd`) is a `Node` made by `Boot.boot_game(parent)`, not an autoload (autoloads are also made
  under the test runner's `-s`). The logical view is `game.logical_view`, a `SubViewport` whose first child paints the TS
  app's background (`Game.BACKGROUND`), then `scene_layer`, `overlay_layer`; `game.present`, a `TextureRect`, shows it at
  its integer scale inside the safe area (the transition's material goes on it). `Game._process` drives the loop,
  `_input` feeds `SvInput.handle_event` (pointers off the canvas start nothing), Back is the signal `back_requested`.
  Headless Godot reports a 64 x 64 window: automation sets `Game.window_override` (`--size=WxH`); headless with none,
  the project's 400 x 860.
- Scenes are `SvScene`s (`core/scene/scene.gd`, `kind` = the TS class name) on `game.scenes` (`SvScene.SceneManager`);
  menu-like screens extend `Overlay`. The TS's `location.search` is `JsLocation.search()` (the web page's query, or the
  user arguments as one), read with `JsUrl.search_param`.
- Saves: `Storage.get_value(key, fallback)` / `set_value` / `remove`, one JSON file per key under `Storage.dir`
  (`user://storage/`), through `JsJson` (`JsJson.failed(v)` tells a parse failure). A test points `Storage.dir` at a
  scratch folder under `user://test-storage/` and removes it; a runner gets `user://automation/<runner>/storage/`, emptied
  first (the harness clears localStorage).
- Automation: `godot/src/automation/` (`Args`, `Runner`, `ScreensRunner`, `Smoke`, `DebugMenuScene`); the autoload `Sv`
  stands for `window.__sv`, but `--check-only` knows no autoload names: never write `Sv.` in a script, use
  `Runner.sv()` (the `/root/Sv` node). Every runner counts as a touch screen (`Display.touch_override`), as the harness's
  pages do, and seeds `SvRandom` (seed 1, `--seed=N`). A new screenshot scenario is a row of `ScreensRunner`'s table, a
  new smoke check a group of `Smoke`'s.
- Until the title existed (phase 06) every build opened on the DEBUG menu (`DebugMenuScene`); since phase 06 both
  editions open on their title.

### Assets and audio (phase 03)

- Textures: `Textures.textures` (`set_tex`, `has`, `get_tex`: a missing name warns once and gives `Textures.white()`;
  `missing()` for the smoke). A texture is a `Textures.Tex`: `texture` (an `AtlasTexture` of the loaded PNG, sized as its
  cell, a trimmed piece placed by its margin), `anchor_x`/`anchor_y` in pixels; a sprite shows it with `centered = false`,
  `offset = -anchor`. PIXI keeps the anchor as a fraction across texture changes: a sprite that changes texture keeps the
  first one's fraction (`sprite_viewer_scene.gd`, `Cell`). An atlas entry's image is a `Textures.Region` of a loaded image.
- Placeholders are never drawn: `Build.baked(name, pal)` gives the TS's drawing from `godot/art-baked/placeholders/`
  (`npm run godot:bake`; `index.json`: `common` and, per palette, its canonical JSON keyed by FNV-1a). Only the labelled
  building block is drawn at run time (`BuildingArt`, `PixelBuffer`). A drawing the TS starts to make needs a re-bake;
  `test_registry.gd` rebuilds every TS build's registry (`godot/tests/fixtures/assets/`) and compares name by name.
- Data: `JsData.load("res://data/<path>.json")` (the `data` dump area until phase 16, the source since; doubles as "d:" bits; shared and cached:
  `duplicate(true)` before changing). Palette, Swatch and LevelDef are Dictionaries with the TS's camelCase keys.
- Banks: `EnvironmentArt` loads a bank synchronously (`preload_environment_art`); `BANK_DIRS` is a static var tests point at
  `user://` (save the real value once per suite). Images under `user://` are not imported: `Image.load_png_from_buffer`
  plus `ImageTexture`; check the PNG signature first where a failure is expected (Godot's decoder logs an engine error).
- Audio: `game.audio` (`AudioEngine`, a `Node` under `Game`, stepped by `Game._step` on the logic clock). Runners and the
  test runner set `AudioEngine.locked = true` before the boot (nothing plays, as under the TS harness); a smoke group that
  needs live sound swaps in an engine of its own and puts the locked one back. The synth's sounds are baked
  (`npm run godot:sounds`, `godot:sounds:check` in the gate); an `AudioStreamPlayer` plays only inside the tree (start a
  source made earlier in `_ready`), `play()` resets `stream_paused`, volumes go through `volume_linear` and
  `AudioServer.set_bus_volume_linear`; a WAV's committed `.import` keeps `compress/mode=0`. Remove a node from every typed
  Array that lists it before `free()`.
- The title's frames are made by `scripts/godot/sync_art.py` (Pillow) into `godot/art/title/frames/`; Pillow and ffmpeg
  are part of the toolchain (`scripts/godot/setup.sh`).

### The world (phase 04)

- Entities: `Entity extends Node2D` keeps the TS's position as doubles, `pos_x`/`pos_y` (set by `sync`; the curved drop
  adds to `pos_y`): never read the node's float32 `position` back. Node2D's members clash with the TS's names
  (`setPosition` is `set_grid_position`); `destroy()` removes the node from its parent now and `queue_free()`s it (the
  test runner never flushes the queue: a test frees what it queued, `test_world._free_world`). A sprite that changes
  texture keeps its first texture's anchor fraction (`Entity.CharacterAnimator`, `MapRenderer.TileSprite`).
- `World` and `MapRenderer` are `RefCounted`s holding a `root` (`Node2D`), as the TS classes hold a container; a scene puts
  `world.root` in its own root. Entities go into `object_layer` only through `add_entity`: `World.render` applies the
  painter's sort (`StableSort.sort(visible, Depth.compare_depth)`) as that layer's child order with `move_child`, never
  `z_index`. Its cull loop has `Entity.screen_rect` written out: an entity class that overrides `screen_rect` must
  change `world.gd` too.
- The curved world: `CurveFilter` moves the ground layer into a `SubViewport` (the filter area) shown through
  `shaders/curve.gdshader` on a `Sprite2D` at the layer's index, only while curved. Its canvas transform and texture
  exist only inside the scene tree: headless tests check the structure (parent, index, size, uniforms); the pixels are
  checked by screenshots under Xvfb (`gz-walk-curved`). A curve source is a `Callable` (`World.WorldOptions.curve`,
  empty for flat); a closure capturing the scene that owns the World is a cycle never freed: pass a bound method of a
  `Node` (`game.world_curve`) or a `weakref`.
- `SvGraphics` (`port/sv_graphics.gd`) is PIXI 8's Graphics as a recording node: `clear`, `rect`, `circle`, `poly`,
  `arc`, `move_to`, `line_to`, `fill`, `stroke`, with PIXI's path rules (a stroke after a fill shares its path; the pen
  goes on into an arc unless moved). A container's alpha is `modulate.a`, a tint `self_modulate`.
- Names met in this phase: `hash` is `hash_fn` (a global function), `clamp(x, y)` is `clamp_point`, a filter's
  `set(...)` is `set_dome`, `Bladder.max` is `max_charges`; `input` members are `_sv_input` (Node has `_input`).
- DEBUG > STAGES (`automation/stage_walk_scene.gd`) builds a stage as `StoryStage.setStage` and the Green Zone as
  `GameScene` build them (the apron through `StoryStage.apron_fill` since phase 07). Time a stage with `--runner=walk
  --stage=<key> [--steps=N] [--world=curved]` (`automation/walk.gd`, headless or under Xvfb); `npm run godot:smoke -- stages` walks every stage in both banks, flat, curved and globe (about 85 s).
  The stage walk's TS twin is `scripts/godot/stage_walk.ts` (fixtures `walk/`, the TS side of the stage screenshots).
- Time (phase 04): the unit suite took about 2.3 min and `godot:verify` about 5 min 15 s (phase 05: below); a phase that
  adds long replays watches both.

### The Green Zone walk (phase 05)

- A TS module exporting several classes and no main one is a `class_name` of the module with inner classes:
  `Items.Treat`, `Items.PoopPile`, `Critters.Cat`, `Critters.Bagnaskiz`, `ThreatLogic.AttackDirector`. A TS type Godot
  owns is renamed (`Popups.PopupEntry` for the TS `Popup`); `signal` is a keyword (a local `attack_signal`).
- Events go through the scene's `Emitter` with Dictionary payloads holding the TS's keys (camelCase: `{"x": .., "y":
  .., "score": ..}`); an optional String the TS leaves undefined (score's `label`) is "". `events.gd` documents them.
- The walk's controllers (`Rules`, `Threats`, `Ambush`) take a WorldAccess (`map`, `player`, `events`, `add_entity`,
  `remove_entity`): the scene hands them `GameScene.Access`, never itself (a cycle Godot never frees), and its closures
  read locals, not the scene. A test's fake world must not free an entity in `remove_entity` (Rules reads a treat
  after removing it; the real World only queues the free); a fake rules object extends `Rules` (Ambush types it).
- `GameScene.play_alone(game, level_def)` stands for `WalkFlow.play` and `startPlaying` until phase 06 (DEBUG > GREEN
  ZONE, `--skip=game`, the runners); the walk's end, MENU and Back go back to the DEBUG menu (`back_to_debug_menu`).
  The attack glitch is `GameScene.WorldGlitch` (the world in a SubViewport shown through the glitch shader, as
  `CurveFilter` does for the curve); phase 06 must give the world root one holder for every filter (the title's blur
  and glitch too).
- PIXI's `ObservablePoint` keeps +0 when -0 is set over 0; a Godot node keeps -0 (same pixels): fixtures compare node
  positions by value. `SvGraphics` has no `ellipse`: `RingLayer.EllipseGraphics` adds PIXI's (used by the rings, the
  hide marker and the magnet rings).
- Tests that build the global textures (`Build.build_global_textures("current")`) leave the bank `current` active and
  the registry filled; a later test whose `_begin` calls `EnvironmentArt.reset_for_tests()` must load the bank again
  before building a stage (`test_debug_menu.gd`'s stages test), or its palette has no baked drawings.
- Traces: `npm run godot:trace -- --greenzone --inputs=<json> [--steps=N] [--skip-ts]` (`scripts/godot/trace.sh`: the
  TS side, the Godot side `--runner=trace --greenzone --skip=game` (`automation/trace.gd`), `trace_diff.mjs`; with
  `--inputs` and no `--steps`, to the file's last event plus 50). `scripts/godot/route_inputs.mjs` writes an input file
  from a pilot played in the TS (`inputs/greenzone-ambush.json`); a file must end before the TS flow's level end (1.1 s
  after the exit), which the port has no screen for until phase 06.
- Time: the unit suite takes about 4 min 45 s (`test.sh`'s timeout is 900 s since this phase).

### The flow and the Green Zone edition (phase 06)

- Entries: `godot/src/main.gd` (the main scene's script, both editions) reads the options, sets the runners up, then
  `load()`s the build's entry by its literal path: `main_green_zone.gd` (`MainGreenZone.boot`, mainGreenZone.ts) when
  `Edition.is_greenzone()`, else `main_game.gd` (`MainGame.boot`, main.ts). A script loads (and static-initializes) every
  class it names, so main.gd names neither entry's classes and the edition's entry reaches no story file
  (`test_green_zone_edition.gd` scans class names and literal loads). The flow lives as long as main.gd's `flow` and Sv's.
- The flows: `WalkFlow` (walkFlow.ts), `GreenZoneFlow`, `Flow` (the walk half until phase 09: the story's rows open the
  DEBUG menu in a debug build; `open_debug`). Hooks and actions that only call the flow are its bound methods: a
  bound-method Callable holds no reference to its object, a lambda that uses `self` holds one, so a lambda stored in an
  object the flow holds (the walk scene's hooks) would be a cycle never freed. A lambda that needs the scene it is given
  to (a question's NO, the snap's done) holds it through a `weakref`.
- A container's PIXI filter list (`container.filters = [a, b]`) is a `FilterStack` (core/render/filters/filter_stack.gd:
  the frame the view grown by the summed paddings, pooled sizes a power of two or the screen's, a SubViewport per pass);
  the walk's world root has one (`GameScene.world_filters`: the title's `[blur, glitch]`, the attack's `[glitch]`, `[]`).
  A SubViewport's canvas (its `canvas_transform`) and texture exist only inside the tree: set them on `tree_entered` of
  the innermost viewport (a node's `tree_entered` comes before its children enter: hooked on an outer node, the inner
  viewports are not in yet and their textures come out null; the title's park, built off the tree, drew nothing).
  A single filtered sprite or text uses `BlurFilter.Chain` (the title's footer glow, the snap's halo) or a SubViewport of
  its own (TitleLogo's text glitch, `set_view` gives it the screen to clip its frame to).
- A scene made and never pushed frees its root with it (SvScene's `NOTIFICATION_PREDELETE`); one taken off the stack is
  freed by the manager (queued).
- The DEBUG menu (README D13) opens over the full game's title in a debug build: `Flow.open_debug()`, by the debug gate
  (automation/debug_gate.gd: a finger held 2 s on the lettering, or F2) and the story's rows; it holds the flow, its Back
  and Escape close it. Smoke groups and screens recipes that need it open it from the title (`Smoke.open_debug_menu`).
- The edition: the presets "Web Green Zone" and "Android Green Zone" (feature `greenzone`, their own ids and names)
  export every resource minus the `exclude_filter` `scripts/godot/edition_filter.py` writes from the edition data
  (verify runs `--check`: run it after a delivery changes public/); EnvironmentArt reads the banks' cut manifests from
  `godot/data/edition/<bank, _ for ->.json` in the edition. Runners play it with `--edition=greenzone`:
  `npm run godot:smoke -- --edition=greenzone [groups]` (Smoke.EDITION_GROUPS: menus-walk, walk), screens named
  `edition-*`, `npm run godot:websmoke` (the web export in Chromium by keys).
- Recipes that stand for a page opened at `?skip=game` start the walk on a fresh stream (`Runner.play_fresh_walk`: the
  run's seed again, then `flow.play(1)`): the boot's title draws numbers the TS's page never drew.
- GDScript: a `for` loop's variable keeps its last value (and the array it walked) until the function returns: free or
  drop things in a helper function of their own when a test checks they are gone (`test_walk_flow_lifecycle.gd`,
  `_free_dropped`). A lambda whose body goes on to the next line inside call arguments does not parse: make it a local
  first (`var playing: Callable = func() -> bool: ...`).

### The story engine (phase 07)

- The campaign (`systems/campaign/`, `core/state/campaign_save.gd`): `CampaignState`, `Effects`, `Change`, a band, a kit,
  a belly are Dictionaries with the TS's camelCase keys, a state's in `newCampaign`'s order; every number is a float
  (write an Effects' numbers and numeric flag values as `5.0`: a loaded state reads floats and `[1] == [1.0]` is false);
  the lists are untyped Arrays (built by loops: `filter` of a typed Array stays typed). `beginAttempt` is
  `duplicate(true)`. Key order reaches the save: `Dictionary.merge(o, true)` keeps a key's place as `Object.assign`,
  `a.merged(b, true)` is `{...a, ...b}`; tests compare with `CampaignCases.diff(got, want, path, true)` or the stored
  text. `CampaignSave.clock` is the save's clock (main_game.gd sets `Runner.FIXED_NOW` under every runner;
  `CampaignCases.FIXED_NOW` in tests). Text of a computed number (`${x}`) is `JsJson.number_text` (with NaN and the
  infinities by name: `CampaignRules._number_string`); `JsNumber.to_str` is exact only to 15 digits and has no exponent
  form. Read a loaded value as a Variant and test JS truthiness yourself (`var s: String = d.get(k, "")` fails on a key
  holding null, the port's undefined).
- Chapters: `CampaignTypes.SubLevelDef.new(id, title, happens, source, script_fn, green_zone)` (`script` is Object's:
  `script_fn`; `green_zone` 0 when absent; `menu_title`, `raiders` null when absent), the level appended to
  `Chapters.CHAPTERS` (all eight since phase 14). A static var can hold objects made with `new` (a const cannot);
  static vars initialize in declaration order.
- Steps: `Step` (`story/engine/step.gd`) with no-op optional methods; `kind` is the TS class name, "Object" for a step the
  TS builds as an object literal; `play` is set in the constructor. A step class is an inner class of the module that
  makes it, its closure state in the instance (rule 7); `Step.ResumeStep` wraps a resumed step. `interrupt` and `insert`
  take `Array[Step]` (`[...] as Array[Step]`).
- Scripts go through `S` (`story/steps/s.gd`): `S.say`, `S.ask`, `S.card`, `S.call_fn` (Object owns `call`), `S.stage`...;
  run-time helpers called inside a `call_fn` stay on their modules (`HeadGearSteps.put_on_head_gear`,
  `CarrySteps.set_carried`). Its recording mode is the skeleton check's (`test_chapter_scripts.gd`; the format:
  `docs/godot-port/reference/skeleton-format.md`): a new factory starts with `if _recorder != null: return
  record("<TS name>", [every parameter, defaults filled])`; a helper's port (followLeader, lullWalk, errand...) starts with
  `if S.is_recording(): S.note("<TS name>", [...])`, and one ported as a Step class returns, while recording, the token
  of the `walk` call the TS returns; random draws made while a script is built are the TS's (2.2, 3.3, 7.8 draw once).
  Write a chapter's text inline and verbatim, its dictionaries in the TS literal's key order: the literals check reads
  chN.gd's string literals in order. Before a short `class_name`, grep the tree: a global name shadowing a local is a
  parse error that breaks every script depending on that file.
- `StoryScene` (kind "StoryScene") owns `StoryRunner`, `StoryStage`, `StoryControls`, `StoryEffects`; each holds it through
  a `WeakRef`, and so must anything the scene holds (a lambda reading the scene holds a weakref; hand bound methods:
  `portrait_of`, `game.world_curve`). The flow, the runners and tests subclass `StoryHooks` (`on_finished`, `on_menu`).
  `StageOptions` is a Dictionary {skin, skinKey, at (a marker or a Vec2), face}; `metrics` a Dictionary with the TS keys
  (`ctx.metrics["choices"].append(...)`). A missing marker logs and gives (0, 0): a caller that relied on the throw checks
  it. A TS WeakMap keyed by the scene is the scene's metadata (`has_meta` first: `get_meta(k, null)` logs an error).
- The story UI: `DialogueBox.show_line`/`hide_line` (`update_choices` returns PickList's float index; `set_choices` takes
  {label, locked?}; `open_top` a float or null), `CardLayer.show_card(big, small, color, dim, above)` (above "" when
  absent)/`hide_card`, `Showcase.show_sprite`/`show_texture`/`hide_showcase` (`Showcase.ShowcaseView.new(...)`, five
  Callables). PIXI drawings SvGraphics lacks are subclasses: `ScreenOverlay.CutGraphics` (`cut()`, with earcut's rule
  that drops a hole it cannot bridge), `Showcase.FrameGraphics` (a stroke inside the shape). The bleach is
  `StoryEffects.BleachLayer` (a transparent SubViewport through `color_matrix.gdshader`; a CanvasGroup in the opaque
  view keeps 2-bit alpha). A node the TS keeps off the display list (a PixelText that measures) is freed by its owner
  in `NOTIFICATION_PREDELETE`. `CanvasItem.get_global_transform()` is stale off the tree: multiply the Node2D
  transforms up the parents (`ScreenOverlay._global_of`).
- Running the story: `npm run godot:smoke -- 1.1` (by skips, as story-smoke.mjs), `-- 1.1 --auto [--skill= --ending=
  --choice= --seed= --max=]` (the autopilot), `UI` for DEBUG > STORY UI's sub-level (never in `story_ids()`);
  `npm run godot:trace -- --story=1.1` (both sides; `UI` runs on the Godot side only: `--runner=trace --story=UI
  --auto=1`). `StoryPlay` (automation/story_play.gd) stands for StoryFlow's automation part until 09. `Sv` and runner.gd
  load in the edition: they name no story class (`Sv.story` is untyped, called by name); story-only setup goes in
  main_game.gd. The test runner runs before the autoloads enter: a test that needs `Sv` makes its own.
- DEBUG > STORY UI is `automation/story_ui_scene.gd`, ported from its TS twin `scripts/godot/story_ui.ts`: a new moment
  goes into both, `ts_shots.mjs` and `story_ui_scene.dump.ts`. A dump that needs `vi.mock` is `<area>.vitest.dump.ts`
  (run.mjs runs it with `scripts/godot/vitest.dump.config.ts`); an area's extra Node producer joins `SCRIPT_DUMPS`;
  fixture names may hold folders (`campaign/skeleton/1.1`).

### Walks and level 1 (phase 08)

- The shared representations of the walk and the chapters (`docs/godot-port/reference/phase08-design-note.md`): a
  WalkDef, a Pickup, a goal, PaceDef, PilotHint, FightDef, FollowOptions, LullOptions and BandSpotDef are Dictionaries
  with the TS's camelCase keys in the TS literal's order; a hook is a Callable taking exactly the parameters the walk
  passes (`onAction` (ctx, w), `onUpdate` (ctx, w, dt), `pilot` (ctx, w, p), `onReset` and `caughtBack` (ctx, w),
  `onPerform` (ctx, w, mode), a branch's condition the state), even where the TS's arrow takes fewer; an absent key,
  null or an empty Callable is the TS's undefined, read with JS truthiness (`WalkStep._truthy`). `WalkState` is a
  RefCounted (`w.data` a Dictionary). The fight rules' TS interfaces are inner classes (`CombatRules.Foe`,
  `CutOff.Rush`, `DirtyTrick.Trick`, `Toll.TollState`); string unions are Strings with the TS text.
- A TS closure that reads the scene and is stored on something the step holds (`w.spawn`, the toll's stores,
  `onKnockedDown`) is a bound method of the step reading the scene through a WeakRef (`_ctx_ref`), and the World it
  captured through another (`_world_ref`); a helper's closure state (followLeader's waypoints, blockGap's last bump,
  lullWalk's phases, a band spot's plays) is a small RefCounted scope its lambdas capture.
- A step that builds nodes when it is made (the walk: its deco, cones, rings, flames and pointer) frees the ones no
  parent holds when it is freed (`NOTIFICATION_PREDELETE`): scripts are built whole, and a walk built and never started
  would leak them (JS's collector took them).
- Chapters (`chN.gd`): each sub-level's SubLevelDef is made by `_sub_N_M()` just before `script_N_M()`, so the text
  stays in the TS's order for the literals check; the closures are written inline as the TS writes them: Godot 4.8
  parses a multi-line lambda as a dictionary value, and as a call's last argument when its last statement closes the
  call on its own line (`...emote("bark")),`), never with the `)` on a line of its own. A walk built inside a running
  closure (`ctx.insert([S.walk(...)])`) goes through `S` too.
- `npm run godot:trace -- --story=1.1 --steps=6000` runs level 1 whole (1.1 to 1.5, steps 1 to 4,667); from the
  first step of 2.1 the TS plays on and the port (no level 2) goes back to the DEBUG menu: a difference there is
  expected until the next level is ported. `npm run godot:screens -- story-1.1-visor story-1.1-walking` are the lock
  captures' twins (`recipe_story_1_1`: `Sv.play_story` stands for the page at `?story=`).
- Interrupted agents: a container restart stops a workflow's agents mid-task; one cut off during a mutation check may
  leave the mutant in place. Before resuming, run every test of the touched files and look for the active mutation in
  the agent's scratch script (its (file, old, new) list: the `new` present, the `old` absent).

### The story's flow and screens (phase 09)

- The full game's story is `flow.story`, a `StoryFlow` (core/flow/story_flow.gd, storyFlow.ts): main_game.gd hands it to
  Sv (`Sv.story`, `__sv.flow.story`); the phase 07 stand-in StoryPlay is gone, its names kept (`play_log` for the TS's
  `log`, `play_as`, `debug_play`, `debug_reset`, `debug_skip_current`, `start_sub`, the static `story_ids()`, `"UI"` for
  DEBUG > STORY UI's development sub-level). Its scene hooks are `StoryFlow.Hooks`; the pause's actions hold the pause
  through a weakref; Flow hands it bound methods (`_glitch_to_title`, `play_green_zone`): no reference cycle.
- Until phase 14 `Chapters.CHAPTERS` listed the ported levels and `Chapters.all_ported()` was false, so where the TS
  would show the ending (or go on into a level not ported) StoryFlow showed the development card NOT PORTED YET in a
  debug build and opened the story's menu; the playtest stopped there. Each chapter phase added its level; phase 14
  listed all eight and removed `all_ported()` and the card (StoryFlow's `_show_ending` is the TS's).
- Screens that read CHAPTERS (COUCH, the story menu, a level's list, the cards) are compared with the TS's eight levels:
  `godot/tests/story_chapters.gd` (`StoryChaptersFixture.chapters()`, `swap(list)`, `restore(old)`) builds them, with no
  scripts, from the fixture `story_chapters/chapters` (scripts/godot/dump/story_chapters.dump.ts).
- The story's screens are SvScenes (the TS classes implement Scene; not Overlay); their actions are Dictionaries of
  Callables with snake_case keys (`text_speed_label`); a card is `StoryCardScene.new(game, bg_color: int, lines,
  on_done)`, its lines `StoryCards`' CardLine Dictionaries (`text` a String or spans, `color`, `scale`, `gap`, `align`,
  `portrait`, absent keys the TS's undefined). The shared shapes: `docs/godot-port/reference/phase09-design-note.md`.
- `BandPage` (ui/story/band/band_page.gd) is a stub until phase 10: the heading, < BACK and CLOSE (PaperButton ported
  whole, `paint` for its `draw`; PAPER, bandPad.ts's, moves to band_pad.gd in 10).
- A PIXI mask over text (GLOSSARY's text area) is `clip_children` on the mask node, its children the masked ones.
- COUCH's date: `Format.format_saved_at(saved_at, CampaignSave.date_now())` (the campaign's clock: the harness's under
  the runners), in Format's time zone.
- The playtest: `npm run godot:playtest -- --to=1.5 --out=build/PLAYTEST-1.md` (playtest.sh; the TS's flags, written
  `--flag=value` or `--flag value`; `--out`/`--save` relative to the root), about 12 s for level 1; compare with
  `npm run godot:compare-playtest -- <report> docs/baselines/playtest-first.md --only=1.1-1.5 [--noise=<ids>]`.
  `npm run lock -- check playtest save` (10 min) says whether the TS still reproduces the baselines.
- The smoke's story groups: `progress`, `menus`, `controls` (story-smoke.mjs's, with level-1 stand-ins where the TS
  uses a later level: each says which check it stands for, the left-out ones name their phase), `story-ui` (DEBUG > STORY
  UI's sub-level ends as a level ends: the snap, the Professor, the ending's card (it is in no chapter: no sub-level
  after it), the menu; NOT PORTED YET until phase 14). `--group=a,b` plays several
  groups in one game.
- Screens: `recipe_couch`, `recipe_glossary`, `recipe_story_pause`, `recipe_story_snap` and the gz-flow recipe through
  the story (gz-card) are the lock captures' twins; a page opened at `?story=` is `open_story_page(id)` (the stream
  reseeded, then `Sv.play_story`); `shot()` checks the draws against the lock's (`docs/baselines/captures.json`: an
  upright lock shot with another count fails). shot.sh deletes its output PNG first: a failing run leaves none.
- Gotchas met: a local named `S` shadows the global class `S` (the story's steps): a parse error; calling a menu row's
  Callable inline in a test keeps its captures alive until the function returns (press through a helper when a weakref
  check follows); a global class is not a constant expression (no `const E = GlossaryEntries`).

### Fights, the band, levels 2 and 3 (phase 10)

- The shared names and shapes: `docs/godot-port/reference/phase10-design-note.md`. `Combat` (story/walk/combat.gd) keeps
  the phase 08 stub's public names (walk_step.gd and its autopilot call them); FightDef, TrickLines, TollLines, ErrandDef,
  ErrandThing, ErrandFoe and a Rect are Dictionaries with the TS's keys in the TS literal's order. The knockdown's
  `call(() => this.onKnockedDown?.())` is a ControlSteps step holding a bound method of Combat (no lambda over self).
  `CombatMarkers` (a RefCounted holding two Node2Ds) frees its nodes when nothing parented or queued them.
- A helper whose TS throws stop it half way (`errandPickups`' "no free tile") logs the TS message and sets a flag its
  caller checks (`Errand._no_free_tile`), then returns: the caller inserts nothing, as the TS's throw left it.
- Godot gives each script that names another script's `const` Array or Dictionary its own copy: identity (`is_same`)
  holds inside the declaring script only; a test of the TS's `toBe(CONST)` compares by value and key order there.
- A JS template of a number (`${w}x${h}`) writes NaN and the infinities as `NaN`, `Infinity`, `-Infinity`;
  `JsJson.number_text` writes them as JSON's `null`: a text that keys a redraw goes through `JsNumber.to_str` for those
  (`BandPad._template`, as `CampaignRules._number_string`).
- The band's loop schedules on the engine's logic clock (phase 03: a delayed voice starts at the first step at or after
  its time, so a note is 0 to 1/60 s late). `AudioEngine.hidden_changed(hidden)` (Godot-only) is the page's
  `visibilitychange`; a test or smoke group sends `NOTIFICATION_APPLICATION_PAUSED` with `propagate_notification` down
  the Game node.
- Godot cannot wrap a method as a TS smoke or dump does (`cb.yuck = ...`, `audio.play = ...`): count through what the
  method does instead, in a subclass the test swaps in (`SmokeBand.BandLog extends AudioEngine` records every play;
  `SmokeFights`' YuckLog counts the one 'splash' a yuck plays).
- The smoke's fight and band groups live in `automation/smoke_fights.gd` (trick, toll) and `smoke_band.gd` (band, kit),
  called by Smoke's group methods. Where the TS plays a level not ported yet, a group stands a ported scene in (3.2's
  toll for 6.1's, 3.1's pulley for the instruments of levels 5 and 7); each names the TS check it stands for and the
  phase that brings the real one back (phase 11 brought back 4.3's trick, 4.1's trumpeter and the save going on to 4.2;
  phase 12 6.1's toll and 5.5's chalk; phase 13 7.9's toll, 7.3's pot and 7.7's mail rings by both routes; phase 14
  8.2's radiator, finale and save: no stand-in is left; phase 10's development errand `DEV.43` is gone).
- Traces of long runs: record the TS side once (`node scripts/godot/ts_trace.mjs --story=X.Y --steps=N --out=
  build/traces/ts-story-X.Y.jsonl`), then `npm run godot:trace -- --story=X.Y --steps=N --skip-ts` (the same N). Since
  phase 10 each of 2.1 to 3.4 runs to 4.1's first step with no difference (4.1: NOT PORTED YET until phase 11).
- Screens: the lock captures' twins `story-2.1-helm`, `story-2.3-second-pickup`, `story-3.4`, `story-3.4-new`,
  `story-3.4-globe`; the stages of levels 2 and 3 as `env-<bank>-<label>[-landscape]` (ScreensRunner.ENV_SHOTS, the
  environment screenshots of scripts/capture_environment_screens.mjs stepped and seeded; their TS twins by
  `node scripts/godot/ts_shots.mjs env-...`, which prints each shot's draws). `python3 -I scripts/godot/env_sheets.py`
  puts the Venice ones side by side (docs/screens-godot/compare/venice-sheet-*.png).
- DEBUG > BAND (README D13) opens the Wonders Book on the band's page with the whole band (PLAY, the funk loop), never
  saved. `bash scripts/godot/export.sh web-debug` exports the full game's web build as a debug build (build/web-debug/),
  and `npm run godot:websmoke -- --band` plays its band by keys (F2, BAND, a pad, PLAY, a part out, STOP).

### Mini-games and level 4 (phase 11)

- The shared names and shapes: `docs/godot-port/reference/phase11-design-note.md`. `MiniGame` (story/minigames/
  mini_game.gd) is a RefCounted holding `root`; each game sets `kind` to its TS class name in `_init` (the report's
  `RhythmGame:won` reads it); `rng()` is a method (the TS's `rng` field: a rule taking `rnd` gets the bound method `rng`),
  SvRandom until `seed`; `on_layout()` is the TS's protected onLayout; `pilot` and `end` are no-op defaults (the TS's
  optional members). `MiniGame.MiniGameStep` keeps `game`, `banner`, `choice` public (the scripts read them); a chapter
  writes `S.mini(func() -> MiniGame: return RhythmGame.parade(), {...})` (never a static method as a value).
- A config block passed as a value (`STORY.BOAT`, `STORY.LADDERS`, `STORY.TUG`, `STORY.RHYTHM`) is a Dictionary of its
  constants: each rules module's Godot-only `tuned()` gives `(Config.STORY.X as GDScript).get_script_constant_map()`
  (fresh); `{...base, KEY: v}` is `base.merged({"KEY": v}, true)`. The rules' states are inner classes (snake_case).
- Views: the TS's `draw(...)` of a board is `paint(...)`, `show(...)` of the banner `show_result(...)` (CanvasItem owns
  both); the frames a game hands its view are inner classes (`RhythmView.RhythmFrame`, `BoatView.BoatFrame`,
  `LaddersView.LaddersFrame`); the TS's `Button` is `ButtonList.ListButton` (with `box_x`... for `PickList.tap_hit`); a
  PIXI TilingSprite is `LaddersView.Masonry`; a PIXI mask on one child is the mask node's `clip_children` holding it
  (TugView's seat). A view's `tryLoadTexture(...).then(...)` bodies run at once in `_load_art()` at the constructor's end
  (loads are synchronous: the TS's code fallbacks show only when the art is missing; tests reach them by holding the load
  back in a subclass).
- Tests that run a mini-game through its step use a real StoryScene subclass recording what the TS's fake scene records
  (test_minigame_frame.gd's FrameScene: `apply`, `hush_music`, `set_controls`, the HUD objective through a StoryHud
  subclass); a TS `vi.spyOn(Math.random)` is SvRandom's draw count and a seeded stream.
- DEBUG > GAMES (automation/debug_games.gd, README D13): each mini-game of the phase alone on its scene's stage with the
  TS chapter's options (the ladders of 5.2 and the tugs of 7.1 and 7.7 before their levels), never saved; its TS twin
  `scripts/godot/debug_games.ts` gives the boards' TS screenshots (`node scripts/godot/ts_shots.mjs mg-<name>`). The
  boards' screens: `mg-parade`, `mg-rowing`, `mg-parade-retry`, `mg-boat`, `mg-boat-rough` (the real 4.x), `mg-ladders`,
  `mg-tug-row`, `mg-tug` (DEBUG > GAMES until 12 and 13), each `-landscape` too, and `story-4.1` (the lock's twin).
- `npm run godot:websmoke -- --parade`: the debug web build's parade by keys (F2, GAMES, PARADE, lost, TRY AGAIN, lost,
  GO ON). The beat games' timing: `godot --headless --path godot -- --runner=latency [--presses=N]` (add `--audio-driver
  PulseAudio` with a PulseAudio server running for a real driver): the press to the logic step and to `play()`, the next
  mix, the driver's output latency.
- `npm run godot:trace -- --story=4.1 --steps=17500 --skip-ts` runs level 4 whole (since phase 12 on into levels 5 and
  6); the smoke's `keys` group plays the parade's TRY AGAIN / GO ON, and since phase 12 the letter, the rumour and the
  bridge.

### Word games, the bridge, levels 5 and 6 (phase 12)

- The shared names and shapes: `docs/godot-port/reference/phase12-design-note.md`. The rules are `Letter`, `Rumour`,
  `FlyingBridge` (BridgeConfig a Dictionary from `FlyingBridge.tuned()`); the boards `WordsLayout`, `WordsView` (inner
  `WordView`, the base both views extend so `WordGame` can type its view, `LetterView`, `RumourView`) and `BridgeView`;
  the games `WordGames.LetterGame`, `WordGames.RumourGame` (inner classes extending `WordGames.WordGame`) and
  `BridgeGame`. What the scripts read is public (SCRIPT-CONTRACT section 7): `picker`, `guard_t`, `buttons`, `picks`,
  `placed`, BridgeGame's `s` and `cfg`. A chapter writes `S.mini(func() -> MiniGame: return
  WordGames.LetterGame.new({...}), {...})`, `BridgeGame.new()`.
- JS's reads past an array's end are undefined, and the TS rules lean on it (an `owns` that never holds a missing word,
  an opening past the list): the rules read through small helpers that give the TS's answer (`_at` NaN, "undefined" in
  a text, SameValueZero for `includes`, JS's `slice` end); `[1].has(1.0)` is false in Godot, so an `includes` over
  numbers compares as floats (tests feed ints too).
- A stroke of PIXI on whole-pixel coordinates straddles two rows; which one each pixel lands on is float round-off in
  PIXI and always the lower/right one in Godot (the bridge's openings' outlines, the plank's edge): the known noise of
  the side-by-side sheets, never a port defect.
- DEBUG > GAMES has BRIDGE (7.7) (both twins, `debug_games.gd` and `scripts/godot/debug_games.ts`): the flying bridge
  before its level (phase 13); the smoke's `keys` played it from the keyboard through that row until phase 13, which
  brought back the TS's real 7.7 (`_keys_to_mini(s, "7.7")`); the row stays as a development aid. The boards' screens: `mg-letter`, `mg-letter-answer`, `mg-rumour` (through the story's 5.4 and
  6.2), `mg-bridge` (DEBUG > GAMES), each `-landscape` too, and the lock captures' twins `story-5.4`, `story-6.2`,
  `story-6.3` (`_story_stage(id, 54, name)`, lockCaptures' `stage(id)`), `story-5.4-landscape`, `story-6.2-landscape`
  (TS twins: `node scripts/godot/ts_shots.mjs <name>`).
- Traces of levels 5 and 6: `npm run godot:trace -- --story=5.1 --steps=40000 --skip-ts` (5.2 39000, 5.3 32000, 5.4
  21000, 5.5 20500, 6.1 19500, 6.2 9500, 6.3 7000) run to 7.1's first step, where the port opens the story's menu until
  phase 13.
- A check of yours running while agents mutation-check in the same tree can copy a mutant: copy a tree for traces or a
  playtest only when no agent runs, or compare it with the committed files first (`diff -rq`).

### Level 7 and the city's speed (phase 13)

- The shared names and shapes: `docs/godot-port/reference/phase13-design-note.md`. The rules are `Charge` (charge.gd:
  `LineCheck`, ChargeCall a String) and `SackRaceRules` (systems/story/sack_race.gd: `tuned()` is STORY.SACKS as a
  Dictionary; `Sack`, `SackRaceState`, `SackAim` inner classes; a SackEvent a Dictionary in the TS literal's key order);
  the glue is `SackRace` (story/walk/sack_race.gd; its inner runner is `SackRunner`: `Runner` is the automation's global
  class); the chapter `Ch7` (ch7.gd: `CITY_SPOTS` read from `godot/data/plans/city.json` by path, 7.3's lets keys of one
  scope Dictionary `sc`, `race` made when 7.9's script is built and held by the closure that clears it).
- A `call(() => f(ctx))` inside a closure uses the scene the call step runs with (the same scene), never the outer
  `ctx`: a StoryScene is RefCounted, and a lambda capturing it, stored on a step the scene holds, is a cycle.
- Speed (step D), output-neutral, each proved against the old code frame by frame or by the fixtures: `World` keeps the
  building columns (they never move) out of `begin_step`/`end_step` (`_others`) and finds them for the cull through a
  grid of screen cells (`_cull_cells`, rebuilt when a column is added or removed), puts the visible back in `entities`'
  order (`Entity.world_serial`) and sorts them with `_sort_by_depth` (StableSort's own algorithm, the comparator typed
  in), testing an occluder's rectangle before its depth (`_cull_one`); `Placement._edge_distance` walks its square ring
  by ring and stops when no farther ring can be nearer; `lay_groups` updates only the candidates near a new treat
  (`cand`, within the largest distance left); `GameMap.bfs` reads walkability once (`open`) and allocates nothing per
  tile; `circle_blocked` writes `is_blocked_tile` out. An entity class that moves a building column, or overrides
  `screen_rect`, must change world.gd.
- `--runner=speed --story=X.Y --auto=1 [--steps=N]` (automation/speed.gd): the story played as the trace plays it, each
  step's logic and frame timed, per sub-level and in all, the steps past 8 ms listed with their step kind; under Xvfb as
  the walk runner (its header). The numbers before and after: STATUS.md, "Speed".
- Traces of level 7: `node scripts/godot/ts_trace.mjs --story=7.X --steps=N --out=build/traces/ts-story-7.X.jsonl` once,
  then `npm run godot:trace -- --story=7.X --steps=N --skip-ts` (7.1 36000, 7.2 33000, 7.3 30000, 7.4 27000, 7.5 23000,
  7.6 22000, 7.7 21000, 7.8 18000, 7.9 15500): each runs to 8.1's first step (where the port opened the story's menu
  until phase 14; level 8 is traced on into the ending since).
- A profiling copy of the project (`godot/` without `tests/fixtures`, linked back) under the scratchpad, imported once
  (`godot --headless --path <copy> --import`), lets timing prints and per-frame checks run beside the agents without
  touching the tree; tests that read files outside `godot/` (the TS sources, `public/`, FILES.md) fail there.

### Level 8 and the whole campaign (phase 14)

- The shared names and shapes: `docs/godot-port/reference/phase14-design-note.md`. `Ch8` (ch8.gd: `RADIATOR_AT` and
  `STUDY_SPOTS` static vars, `SHIP_MARVELS` and `CITY_MARVELS` consts, `_scrap_of` for the TS's `scrapOf`, each script's
  `let`s one scope Dictionary). `Chapters.CHAPTERS` lists all eight levels; the Godot-only `all_ported()`,
  `LEVELS_IN_GAME`, StoryFlow's `NOT_PORTED_CARD` and `_not_ported_yet` are gone: after the last sub-level of whatever
  chapters there are, StoryFlow shows the ending (`_show_ending`, the TS's), so DEBUG > STORY UI's sub-level (in no
  chapter) ends on the ending's card too, and the playtest runs to the ending.
- Traces of level 8: `node scripts/godot/ts_trace.mjs --story=8.X --steps=N --out=build/traces/ts-story-8.X.jsonl` once,
  then `npm run godot:trace -- --story=8.X --steps=N --skip-ts` (8.1 16500, 8.2 10500, 8.3 9500, 8.4 9000: each runs
  onto the ending's card, 8.1 from step 14,707). The whole campaign in one trace: `--story=1.1 --steps=136000` (both
  sides; about 65 MB a side).
- The whole-campaign playtests compare with `npm run godot:compare-playtest -- <report> docs/baselines/playtest-*.md`
  and their saves with `npm run godot:compare-save -- <save> docs/baselines/save-*.json` (parsed, key order free).
  Two Godot playtests at once must not share `user://` (each runner's storage is `user://automation/<runner>/storage/`,
  emptied at its start, and `--save` reads it at the end): give each its own `XDG_DATA_HOME`. A run of the TS's
  playtest beside another needs its own `SV_PORT`; `ts_trace.mjs` reads `SV_PORT` too.
- Screens: `story-8.1` (the lock capture's twin, 232 draws) and `story-8.1-landscape`; the level 8 stages
  `env-<bank>-ch08-{shattered,study,neighborhood}` and `env-new-ch08-study-landscape`; the ending's cards `ending-knight`
  and `ending-witness` (and `-landscape`) through `recipe_ending` and `ENDING_SHOTS` (a campaign made by
  `ending_state(spec)`, then `StoryFlow._show_ending()`, 60 steps); their TS twins by `ts_shots.mjs` (`endingShot`, the
  same specs), whose sideways stage shots snap the camera again after the turn (a camera clamped upright glides to its
  sideways place otherwise; Godot builds a sideways scene from the start).
- Long runs beside agents that mutation-check the tree: a snapshot worktree of the committed tree (`git worktree add
  --detach <dir> HEAD`, then `godot/art` and `godot/.godot` copied in, `node_modules` linked), where `npm run
  godot:playtest` and `godot:trace` run untouched by the agents' mutants (scripts/godot/*.sh work from their own root).

### Locks and screens (phase 15)

- The Godot locks: `npm run godot:lock -- prove|record|check [playtest|save|pixels] [--only <shots or capture ids>]`
  (scripts/godot/lock.mjs) against `docs/baselines-godot/` (its README has the rules): the two playtests (side by side,
  each with its own `XDG_DATA_HOME`), their saves, and every capture of the lock list (`automation/captures.gd`,
  `LockCaptures.CAPTURES`: scripts/lockCaptures.mjs's ids, shots and recipes, the recipes ScreensRunner's
  `recipe_*`) taken under Xvfb by `--runner=screens --capture=<id> --out=<folder>`, hashed with their draws. A change
  that must not change behaviour is checked with `npm run godot:lock -- check` (about 15 min; `check pixels` about 3).
  A recipe is part of its baseline: change one and record its captures again (`record pixels --only <id>`), never with
  a game change. A capture runs on the TS lock's page, where every shot's draws must equal docs/baselines/captures.json's.
- The scenarios of scripts/screenshot.mjs and the environment and exit scripts are TS_SCENARIOS of ScreensRunner
  (`group <name>` in `--list`), by the TS names: `npm run godot:screens -- m1 [--landscape] [--art=new] [--size=WxH]`
  writes every shot of the TS scenario where the TS script writes it under docs/screens/, here under docs/screens-godot/
  (group_dir: landscape/, <W>x<H>/, art-new/, environments/<bank>/, exits/ or exits-new/). Their recipes are in the
  helpers `automation/screens_<walk|story|menus|fights|boards>.gd`, which extend `ScreensPage` (screens_page.gd: the
  TS page's vocabulary: `open_game(query)` a fresh page, `wait(ms)` steps with a render after each as a page draws every
  frame, `until`, `tap`, `key_press`, `mouse_*`, `skip_to`, `joystick_walk`, `set_viewport_size`, `shot`) and have no
  class_name: ScreensRunner loads a helper by its path only when one of its scenarios runs, so a broken helper breaks
  only its own scenarios. A real-time TS wait is the same wait in steps; where the TS's real-time shot lands at another
  moment the reviewers moved a wait to the TS's image and said why in the recipe; the boards' helper takes its shots
  SHOT_LAG_STEPS (4) after the call, as Playwright's screenshot lands on the running page (measured there only).
- A fresh page in a screens helper is the run's own game reset (storage emptied, fresh settings, the query's bank,
  WORLD look, difficulty, a new campaign not saved, the query's autopilot and dog, no input carried over, the stream
  seeded again): fast, and close to a new page. The smoke's page checks (`?art=`, `?difficulty=`, `?world=`, the saved
  ART at the next start, the edition's ignored queries) run the game's real start instead (smoke.gd's PageContext:
  main.gd's entry booted beside the run's Game on the same storage with the page's query, closed after), since what
  they check is the start itself.
- `npm run godot:screens` runs several Godot runs at once (`--jobs=N`, default 3), each with its own XDG_DATA_HOME (a
  runner empties `user://automation/<runner>/storage/` at its start: two runs on one user dir would clobber each other):
  run every Godot command beside others that way. Two TS scenarios writing one file run in the TS's order
  (screens.sh's LAST: `controls` after `progress`, both shoot p-options).
- `npm run godot:compare -- --all [--missing]` compares every Godot capture with its TS one (the lock baselines, then
  docs/screens/, then the port's own twins in docs/screens-godot/ts/; `--own` prefers the twin) and writes
  `docs/screens-godot/compare/INDEX.md`; `npm run godot:contact` lays the sheets out for the owner
  (`build/contact/<group>-NN.png`, not in git: made again from the sheets). docs/screens/ was taken in real time, unseeded, and much of its sideways set is
  older than the art (2026-12-04): its sheets are read by eye for the moment, not for the share.
- The smoke's default run (`npm run godot:smoke`, no names): every sub-level in one game (`--sub-levels`; the name
  `all` alone), then every group, then the edition; about 4.5 min.
- The automation contract: `docs/godot-port/AUTOMATION.md` names what the runners and tools reach (Sv, the options, the
  runners and the lines the scripts parse, the kinds, the members class by class, the private ones);
  `test_automation_contract.gd` checks every name it lists exists. A change that renames or hides one updates the
  contract and the automation in the same commit; a new reach is added to the contract (its section 6 says how to find
  them).

### Tools on Godot data (phase 16)

- The shared decisions: `docs/godot-port/reference/phase16-design-note.md`. `godot/data/` is the source of the maps, the
  plans, the building catalogue (`buildings.json`, which `Buildings` loads), the brief's strips (`brief_art.json`, which
  `Manifest.apply_brief` applies to SPRITES at load) and the rest; the dump's data area is retired (`godot:dump` writes
  the fixtures and config.gd only), and the TS game gets no map or code change. A data file keeps the export's format
  and its `source` line; write one with `scripts/shared/godotData.ts` or `godot_data.py`, never by hand-formatting.
- `godot/tools/export_tools_data.gd` (`npm run godot:tools-data`, `-- --check` in verify) writes `godot/data/tools.json`
  (the tables the tools read: the legend, the props, the walkable grounds, tile variants, strip keys, the thresholds'
  and terrain atlas's frames) from the Godot game's own tables, and the edition's cut bank manifests
  (`godot/data/edition/<bank>.json`) from the repository's `public/<bank>/manifest.json`: run it after an art delivery
  (then `python3 -I scripts/godot/edition_filter.py` and `npm run godot:prepare`). A table the tools read that changes in
  the game (a new prop, a new ground) changes tools.json at the next run: commit both.
- The tools read the game through `scripts/shared/` (`tables.ts`; the copies `rng.ts`, `buildings.ts`, `level.ts`,
  checked by `tests/sharedTables.test.ts` against the fixtures) and never import `src/`; `scripts/godot/` (the dumps,
  bakes, traces) still reads the TS on purpose until phase 18.
- A map changed in `godot/data/maps/` after phase 16 (a plan, a Tiled edit) leaves the fixtures the TS recorded from its
  maps behind (`world/parsed_maps`, `map/bfs`, `buildings/problems_*`, the stage and errand fixtures, the traces): the
  tests that compare a map with them fail. Such a change records them again with a Godot-side recorder (as phase 18's
  frozen goldens), named in the commit and DECISIONS.md.
- `godot/tools/check_import.gd` is the art importer's self-test on the Godot loader (`python3 -I
  scripts/art/import_brief.py --self-test` runs it on a copy): `godot --headless --path godot -s res://tools/check_import.gd
  -- <root> [--keys k1,k2]`.

### Platforms and release (phase 17)

- The presets (README, D10): "Web", "Web Green Zone" (both PWAs: `index.manifest.json`, `index.service.worker.js`,
  `index.offline.html`), "Android" and "Android Green Zone" (debug, arm64), "Android Release" and "Android Green Zone
  Release" (release, arm64 and armeabi-v7a, the same ids as the debug apps), "iOS" (`export_project_only`, bundle id
  `com.zampano.supervillained.godot`, iOS 15, a placeholder team id: the workflow builds unsigned). Every preset packs
  `*.json, LICENSES.txt` and leaves out `tests/*, tools/*, branding/*` (the exporters read the icons from the project;
  Godot packs the project icon and the boot splash raw on its own); the Green Zone presets' filters are written by
  `edition_filter.py` (three presets now). `test_export_presets.gd` checks them all.
- One version for every app: `scripts/godot/version.json` (`{"code", "name"}`), written into the presets by
  `python3 -I scripts/godot/app_version.py` (Android `version/code` and `version/name`; iOS `application/version` the
  code, `application/short_version` "0.NN" for "port-NN"); `--check` runs in verify and before every export. A phase's
  end sets it with `--set <code> <name>`, never by editing the presets.
- Icons and the boot splash are generated, never drawn by hand: `node scripts/gen-android-assets.mjs` writes
  `godot/branding/` (the 192 px icon, Android's adaptive layers at 432 with a monochrome one, the iOS sizes without
  alpha, the PWA's 144, 180, 512, `splash.png`: the logo on white) from `branding/app-icon-source.png` and
  `branding/logo.png`, and leaves the TS apps' files byte for byte as they were. `godot/LICENSES.txt` is written by
  `godot/tools/write_licenses.gd` (`npm run godot:licenses`; `-- --check` in verify): a new Godot version changes it.
- iOS: Godot 4.8 exports the Xcode project on Linux too (`npm run godot:ios`: build/ios/SUPERVILLAINED.xcodeproj, the
  scheme SUPERVILLAINED, the pck beside it; it only warns that the .ipa needs macOS); `.github/workflows/ios.yml` does
  the same export on macos-15 and builds the unsigned .ipa and the simulator app. The session cannot read Actions
  results: the owner runs it (Actions > iOS build > Run workflow > Use workflow from: godot-port) and reports.
- The web save import (README, D11): `Storage.import_legacy_once()` brings the TS game's `supervillained:<key>`
  localStorage items in once, before the first Storage use of a run, on the web only (`JsLocalStorage.items`,
  `port/js_local_storage.gd`, through JavaScriptBridge): each item whose file is missing is written with the TS's text,
  then the mark `web-import.mark` in the storage folder stops it for good. Off the web it reads and writes nothing
  (`Storage.legacy_items`, a tests' stand-in, empty). A mark or a file never starts with a dot: `DirAccess.get_files_at`
  leaves hidden files out, so a folder emptied file by file (the tests' wipes) keeps them. Godot's web build keeps
  user:// in IndexedDB (`/userfs`, store FILE_DATA, `godot/app_userdata/SUPERVILLAINED/...`): the web smoke reads it.
- The PWA's service worker (Godot's own) caches the files by name and serves the page offline only at `index.html` (the
  manifest's start_url); the folder's address offline is a network error, and the shell's splash `index.png` is not in
  its cache (docs/BACKLOG.md).

### Tests

- `godot/tests/unit/test_<ts test name in snake_case>.gd`, one per TS test file (`FILES.md`, tests table), each test a
  `test_*` method using `check`, `check_eq`, `check_near`, `check_bits`, `check_abs` of `test_case.gd`.
- Doubles: `check_near` for a value that went through transcendental maths (within 4 ulps, or
  `abs(a - b) <= 1e-12 * max(1, abs(a))`), `check_bits` for what must be exact (integers, random draws, results of
  `+ - * /`); in both any NaN equals any NaN and an infinity only the same one. A discrete result that flips only because
  its input sat on a boundary within that tolerance is listed in the test with the reason (README, section 6).
- A scripted replay of many steps (a walk, an actor, the camera, a fight, a mini-game run) compares as a trace: discrete
  fields exactly, continuous ones within 1e-6 absolute; `check_near` is for values computed once.
- Fixtures: `godot/tests/fixtures/<area>/<name>.json` (or `.bin` when large), written by `scripts/godot/dump/<area>.dump.ts`
  through `npm run godot:dump` (in the harness's Chromium by default; a pure dump may run in Node); doubles as
  `"d:<16 hex digits>"`; no commit id inside; read with `Fixtures.load("<area>/<name>")`. Never edit a fixture by hand; a
  fixture that disagrees with Godot beyond the tolerance means the port is wrong (or, rarely, the dump: fix the dump).
- A Godot test holds only the cases whose code exists; the cases that need a later phase come with it (`FILES.md`
  notes).
- `test_conventions.gd` lints rules 1 (unique `class_name`s, none a Godot class or built-in type; the `## Port of`
  header naming the file's own `FILES.md` target), 2 (untyped `var`, `for`, parameters, missing return types; a
  `@warning_ignore` of the three warnings that are errors, outside `port/`), 3 (bare maths, `sinh` and the other
  hyperbolics, Godot helpers with no TS twin such as `snappedf`, `ease`, `lerp_angle`; `**`; `JSON`; float literals
  Godot misreads, integer literals past int64; `Vector2`, `Rect2`, `Transform2D`, `PackedVector2Array` in `systems/`),
  4 (Godot's random numbers, `shuffle`, `pick_random`), 5 and 10 (art preloads in either quote, relative ones, `uid://`;
  `.tscn` and `.tres` referring to art) over `godot/src/`, with calls split over lines, and proves itself on bad
  samples. A line that must break a rule ends in `# lint-ok: <reason>`. `@warning_ignore("integer_division")` covers
  only the statement it precedes (Godot 4.8), and only `port/` may use it (big-integer limbs). It cannot see what needs
  types: Godot's maths through methods (`Vector2.length()`, `angle()`, `rotated()`, `from_angle()`) and `str()` of a
  float; the side-by-side review checks those by eye.
- A fixture over 1 MB is binary: `binary(area, name, source, layout, values)` in `scripts/godot/dump/_lib.ts` writes
  `<name>.bin` (little-endian float64, NaN canonical) and a small `<name>.json` with the layout; read it with
  `Fixtures.doubles("<area>/<name>.bin")`. Every NaN a dump writes is the canonical one (V8 does not keep a NaN's bits
  from run to run).
- `Fixtures.load` decodes every string starting with `d:`: a fixture whose data is such text stores it without the
  prefix. Godot's `JSON` reads every number as a float (integers exactly up to 2^53). `get_script_constant_map()`'s
  keys are StringNames, which sort by identity: convert them to String before sorting.
- An `Emitter` (or any RefCounted) whose handlers capture it, its owner or an unsubscribe Callable makes a reference
  cycle Godot's reference counting never frees (JS's collector does): an owner `clear()`s its Emitter when it is done
  (a test that leaves one logs "ObjectDB instances leaked at exit"). A handler takes 0 or 1 parameter (JS ignores extra
  arguments, GDScript refuses them).
- The traces (`scripts/godot/ts_trace.mjs`): `kind` is the running step's TS constructor name exactly: `"Object"` for a
  step the TS builds as an object literal (call, fx, wait, branch, stage...), `"ResumeStep"` for a step resumed after a
  cut-in, null when none runs; its Godot twin writes the same. A story line names its sub-level (`sub`: a trace runs on
  into the next one, as the playtest does); `minis` are written as the report writes them (`Boat:won`); `walk` is there
  only while the walk (or its ResumeStep) is the current step. Green Zone lines carry `facing` and `playerState` at the
  top level.
- Gotchas met in phase 03: `pass` and `preload` are keywords (no member may be named so); a static helper named `_get` or
  `_set` clashes with Object's virtuals; Object's `get`/`set` make the TS's become `get_px`/`set_px`, `get_tex`/`set_tex`.
  Packed arrays are copy-on-write values: never keep a map's `dirt` or `ground` across a change. A Callable refuses extra
  arguments: declare every parameter a TS callback ignores (`_d`, `_i`). A JS object lists integer-like keys first, in
  ascending order (`JsJson.parse` does; a Dictionary built by hand from such keys must be rebuilt so). An empty JS array
  is truthy: a table whose values may be `[]` is tested with `has()`. A JS `^...$` regex is `^...\z` in Godot (PCRE's `$`
  also matches before a final newline). `int()` of a float past int64 wraps to -2^63: hold checked JSON numbers at 2^53
  (`int(minf(float(v), TWO53))`). A Dictionary indexed with a missing key is an error where JS gives undefined: `.get()`.
  `[1] == [1.0]` is false. A static initializer that reads another class's static var depends on load order: keep data
  modules' initializers independent. Typed dictionaries are invariant. A lambda whose body continues on the next line
  inside call arguments does not parse: use a loop. A static method passed as a value is unreliable: wrap it in a
  lambda. A Callable stored in a RefCounted that captures it is a cycle never freed: hold it with `weakref()`.
- Node values are float32 (position, scale, offset): never read one back for arithmetic, keep the double you set (the TS
  reads its own doubles back, `sprite.width`), and give layout fixtures views where the two round differently.
- Pixels: a Uint32Array is a `PackedInt32Array` of the same bits (`resize` zero-fills); a canvas after `putImageData`
  with alpha 0 holds (0, 0, 0, 0), so a port working on premultiplied pixels zeroes the colour of the pixels it drops;
  Chromium's high-quality resize is bilinear on premultiplied pixels (`premultiply_alpha()`, `Image.resize(...,
  INTERPOLATE_BILINEAR)`, divide back). Tests read delivered pixels from the file bytes (`godot/tests/png_pixels.gd`), not
  from an imported texture. A TS DOM call that throws is ported with Chromium's exact message.
- The test runner takes one filter (`npm run godot:test -- <stem>`); its logger keeps `push_error`'s text, so a test can
  compare the TS's message exactly. In comparison scripts, JS `Math.round` is `floor(x + 0.5)` (Python's `round` is
  half-even).
- Two agents or tools working in one tree at once run every Godot or dump command under one lock
  (`flock build/godot.lock <command>`): two imports or two dumps at once race on `godot/.godot/` and `INDEX.json`.
- Gotchas met in phase 07: `Object` owns `script` and `call`, `CanvasItem` `show` and `hide`, and `log` is a global
  function (no member or variable so named). A typed Array's `has()` with a value of another type, or null, logs an
  engine error: guard (`x is String and LIST.has(x)`); a freed object put in a typed for-loop variable or parameter logs
  one too (cleanup helpers take a Variant and check `is_instance_valid`). `_notification` runs at every level of the
  inheritance chain; a member var cannot be redeclared in a subclass (a TS getter over a field becomes a property whose
  getter calls an overridable method); an inner class may extend its outer class or a sibling, and its constants may use
  theirs. `PackedFloat32Array(PackedFloat64Array)` is no constructor (go through `Array(m)`). JS `trim()` is a set of
  blanks of its own (not `strip_edges()`); a JS regex in PCRE: `\d` is `[0-9]`, `$` is `\z`, `.` is
  `[^\n\r\x{2028}\x{2029}]`, and `split(/(re)/)` is `search_all` plus the text between the matches, empty pieces kept.
  JS `Number(text)` is `JsJson.string_to_number` (`is_valid_float` refuses "1E-1" and takes "1e"). A `${x}` of a number
  is `JsJson.number_text`. An empty `Callable()` is "no function" (the TS's undefined). An interface met by unrelated
  classes (a Node and a test's object) is typed `Object` or `Variant` and read with `get("prop")` (it runs getters);
  `Object.get("<member>")` stands for a TS `cur?.member` across classes (null when absent). Godot 4.8's string literals:
  a raw line break inside a one-line string is accepted, a raw string keeps a backslash before a quote or a backslash,
  `is_valid_hex_number` accepts a sign, an unpaired lead surrogate is a parse error (and a `\uXXXX` written through a
  heredoc may reach the file decoded: build the backslash). A script with no class_name is reached with
  `load(path).call("name")` (test-only samples).
- Fixtures that bite: a layout fixture catches Godot's `round()` for `JsMath.round` only where a value is a negative half
  (give layout dumps negative views and arguments); fixtures miss a value exactly at a threshold, a .5 handed to a
  rounding, an odd size halved, a call while idle, a branch after another branch, and any field the trace does not
  record, so mutation-check them: one plausible mutation applied, the test run and the file restored inside one hold of
  `build/godot.lock` (or a sabotaged copy `test_zz_*.gd` deleted with its `.uid` in that hold). A check that returns null
  in every fixture leaves its messages untested: record it at every step. A dump that keeps an array it still mutates
  records the later state; a page dump of a long scene stays small writing rows only when they change. Where a dump
  hands a stand-in and Godot's parameter is typed, the test builds the real object (a StoryScene) and feeds the
  recorded inputs; Godot cannot patch a method as a dump wraps one (swap in a subclass: `SoundLog extends AudioEngine`).
  `expect_errors` only counts: compare the TS message in `logged_errors` with `contains` (`_check_errors`). Taps through
  real widgets are slow (about 56 us a painted button): sweep where the answer can change. The scratchpad is shared by
  parallel agents (use a folder of your own). Scenes keep updating during a transition: a stand-in that leaves a scene
  under a glitch pushes a `pauses_below` scene first; `flow.to_title()` starts a glitch, and actions guarded by
  `game.transition.busy` wait about 60 frames.
- A sub-level is at parity when `npm run godot:trace -- --story=X.Y` reports no difference to its end (discrete fields
  exact, continuous ones within 1e-6). A first discrete difference right after continuous fields within tolerance (float
  noise at a boundary), or a TS load landing at a batch's end, is recorded in `STATUS.md` with its step, and the
  sub-level is held to the playtest report (README, section 6); any other difference is a port bug to fix.

### Where things go

- A ported file: its path by rule 1; its row in `docs/godot-port/FILES.md` set to `done (<commit>)`.
- A Godot-only helper: `src/port/` (JS semantics) or `src/automation/` (tools for checks).
- A deviation from the TS (anything that behaves or looks different on purpose or by necessity): `STATUS.md`
  "Deviations" and a `DECISIONS.md` entry; the owner's OK when it is visible.
- A new runtime dependency (an addon, a GDExtension): a `DECISIONS.md` note first; none are planned.
