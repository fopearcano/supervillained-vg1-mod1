# SUPERVILLAINED on Godot: the port plan

> **Done (2026-12-18).** The port ended with phase 18, the switch-over: the Godot project in `godot/` is the game, the
> TypeScript game was removed from the branch and is kept in git under the tag `web-ts-final` (commit `68282d6`), the
> commands lost their `godot:` prefix (`npm test`, `npm run smoke`, `npm run playtest`, `npm run android:release`...),
> and the art lives in `godot/art/`. This folder is kept as the record of the port; the project instructions are the
> root `CLAUDE.md`, the ledger's last state is `STATUS.md`. Paths and commands below are as they were during the port.

Written on 2026-12-15 from the game at `claude/gifted-lovelace-ftvgq0` (commit `42b8657`), the four port maps of
the TypeScript code, the Godot research and a feasibility spike run in a cloud container like the ones the
port sessions use, then revised the same day after a review (number semantics, signing, forward references, fixtures,
branch merges, the tools) and once more to simplify the number rule (D8). Nothing has been ported yet. This folder holds:

| File | What it is |
|---|---|
| `README.md` | this plan: decisions, architecture, workflow, parity, data, phases, coverage, risks |
| `SETUP.md` | the toolchain in a cloud container (Godot, templates, Xvfb, JDK, Android SDK) and the verified commands |
| `setup.sh` | the toolchain script, verified by the spike and re-run after the review; phase 00 installs it as `scripts/godot/setup.sh`, and its text is the cloud environment's setup script |
| `STATUS.md` | the ledger every session reads first and updates last |
| `FILES.md` | every TS file, test and tool: its Godot target, approach, phase and state |
| `PROMPTS.md` | the paste-ready prompts, one per session, and how to use them |
| `phases/NN-<name>.md` | one spec per phase: inputs, outputs, method, fixtures, acceptance checks, what the owner gets |
| `godot-CLAUDE.md` | the draft project instructions for `godot/`; phase 00 installs it as `godot/CLAUDE.md` |
| `reference/` | the spike's working files: test runner (revised and re-run), mulberry32 port, web screenshot script, sample project files |

## 1. Goal

The same game, scene for scene and number for number, running on Godot 4 instead of TypeScript + PixiJS +
Capacitor: the browser build, the Android APKs (the game and the Green Zone test edition) and the iOS build
from GitHub's Macs. The port changes the engine, not the game: no gameplay, story, tuning or art is
redesigned on the way (section 12). When every level plays in Godot, the checks agree with the TypeScript
reference and the owner is happy with the APK, Godot becomes the game (phase 18) and the TypeScript game is
retired.

The port is done by Claude Code cloud sessions, one per phase, each started by the owner with a prompt from
`PROMPTS.md`. About 52,500 lines of TypeScript (43,000 to port by hand, the rest exported, generated or
baked), 26,000 lines of tests and 22,000 of tools are too much for one session: 19 phases, most of one session; six
(02, 03, 05, 07, 08, 11) are expected to take two, with the same prompt and a checkpoint half way.

## 2. Decisions

Each decision with the reason and the alternatives turned down. They are binding for the port sessions; a
session that has to depart from one writes why in `STATUS.md` ("Deviations") and in `DECISIONS.md`.

**D1. Godot 4.8-stable, the standard build, pinned.** Released 2026-12-10, the current stable. It brings what
the port uses: Android SDK/JDK auto-setup, `InputEventScreenTouch.long_press`, Web sample-audio fixes, Logger
classes (4.5+) for the test runner. Pinned in `scripts/godot/setup.sh` (`GODOT_VER=4.8`); a 4.8.x patch release
is adopted by one session that changes the pin and runs every check. *Turned down:* 4.9 (a preview), 4.7.2
(older, kept as the fallback if 4.8 shows a blocking bug: same URL pattern), the .NET build (below).

**D2. Typed GDScript.** Every variable, parameter and return typed (`untyped_declaration` is an error in
`project.godot`). *Turned down:* C# (Godot 4.8 cannot export C# to the web, a shipping target; C# on iOS needs
macOS to export); C++ GDExtension (a native library per platform, iOS built on a Mac the owner does not have;
reconsidered only after the switch-over for a measured hot path, with a `DECISIONS.md` note); a
double-precision engine build (custom export templates for every platform, iOS included).

**D3. The Compatibility renderer everywhere** (`gl_compatibility`: OpenGL ES 3 / WebGL 2). It is the only web
renderer, suits 2D and older phones, and the spike's screenshots under Xvfb are reproducible with it.
*Turned down:* Forward+ and Mobile (no web; Vulkan driver issues on older Android phones).

**D4. A `godot/` folder in this repository; the art copied in, not linked.** The Godot project lives in
`godot/` (its `project.godot` there). Until the switch-over the delivered art stays where the TypeScript game,
the art importer and ChatGPT's deliveries put it (`public/`, `assets/`), and `scripts/godot/sync_art.py` copies
the shipped files into `godot/art/`, which git ignores; the import settings come from `[importer_defaults]` in
`project.godot` (lossless, no mipmaps, nearest), so a fresh clone imports the same way. At the switch-over the
art moves into `godot/art/` for real (`git mv`) with its `.import` files. *Turned down:*
- the project at the repository root: Godot would scan `node_modules/`, `dist/`, `zips/` (801 MB) and the rest,
  and its Android Gradle template installs into `res://android/`, which is Capacitor's `android/` (spike);
- a symlink to `public/`: it works, but Godot writes its `.import` files into the link's target (the spike found
  132 of them in `public/sprites/`), and a Windows checkout (the owner's) turns symlinks into text files;
- a committed copy of the art: two copies drift at every delivery, and the repository grows twice as fast;
- a separate repository: the art pipeline, the story documents and the tools would be split, and a cloud
  session works on one repository.

**D5. The TypeScript game is the reference and is not edited during the port.** `src/` stays as it is at the
start (art deliveries through the importer go on as today); the port adds only tools under `scripts/godot/`,
`godot:*` commands in `package.json`, and one tooling line in `vite.config.ts` (the dev server's watcher ignores
`godot/` and `build/`), none of which changes the game. It stays playable (`npm run dev`, `npm test`, the locks) as the
yardstick every phase compares against. Phase 16 freezes its code and maps (the map tools then write Godot data;
new art still reaches `public/`, which both games read, until phase 18); phase 18 tags it (`web-ts-final`) and removes
it. *Turned down:* splitting `Math.random` into a gameplay stream and a
cosmetic stream in the TypeScript first (proposed by two of the maps). It would make the Godot comparison more
forgiving, but it changes the reference and its recorded baselines; a 1:1 port keeps every draw in the same
order anyway (D8), and where a cosmetic draw cannot be kept in order the comparison falls back to the
outcome level for that sub-level, recorded as a deviation. If phase 14 finds that this costs too much, it may
propose the split to the owner.

**D6. A 1:1 port by path.** Every TS file has one GDScript file at the same path in snake_case
(`src/core/flow/greenZone/greenZoneScene.ts` becomes `godot/src/core/flow/green_zone/green_zone_scene.gd`),
the same classes, functions, members and order of statements, so a reviewer can read the two side by side.
`FILES.md` lists every file's target. GDScript refuses a type it does not know, so a file never names a class a later
phase ports: the plan moves small dependencies to the phase that needs them, and where a whole subsystem comes later a
typed **stub** stands at its path until then (`FILES.md`, "Stubs": six of them). The TS architecture is kept, not
replaced by Godot's own systems:
- one fixed-step loop (`FixedStep`, 1/60 s, the 0.25 s clamp, 6 steps at most) driven from `Game`'s (a node `Boot` makes, not an autoload: phase 02)
  `_process`; no game logic in `_process`/`_physics_process` of other nodes; `step_now(n)` for automation;
- the game drawn in a `SubViewport` at the logical size that `computeViewport` (ported) picks, shown by a
  `TextureRect` at an integer scale inside the safe area (not the window's stretch modes, which cannot
  express its floors, caps and rounding);
- scenes as a stack of plain objects holding a `root` node (not `SceneTree.change_scene`);
- game objects (entities, effects, HUD pieces, widgets, views) extend `Node2D`, own their children and draw in
  `_draw()`; built in code like the TS (no `.tscn` for game objects; `main.tscn` only);
- the painter's sort of `core/math/depth.ts` (not Y-sort), the game's own map renderer (not `TileMapLayer`),
  camera (not `Camera2D`), collision (`GameMap`, not physics bodies), input layer (not `InputMap` or
  `VirtualJoystick`), path finding (not `AStar2D`), pixel text (not `Label`/`RichTextLabel`/themes), frame clock
  (not `AnimatedSprite2D` autoplay). Each of those Godot systems behaves differently in ways the game's feel,
  autopilot and layouts depend on.

**D7. Parity proven by fixtures, traces and reports; pixels by eye** (section 6). Every pure function is
checked against input/output pairs dumped from the TypeScript, with doubles compared exactly where JS fixes the
result and within a few ulps where they went through transcendental maths (D8); whole sub-levels are compared step
by step through traces (discrete fields exactly, positions and times within a tolerance); the whole campaign through
the playtest report; the screens side by side, by eye, then locked again in Godot.

**D8. JS semantics where they decide behaviour, exactly; the platform's maths for transcendental functions, compared
within a tolerance.** GDScript's `float` is the same IEEE double as a JS number, so `+`, `-`, `*` and `/` give the same
bits in both. What GDScript does differently is kept in `godot/src/port/`, in one place:
- **Exact, ported** (`js_math.gd`, all cheap): `JsMath.round` (JS rounds halves toward +infinity: -2.5 gives -2, where
  Godot's `round` goes away from zero), `trunc`, `sign`, `imul`, the 32-bit casts and shifts (`u32`, `i32`, `shl`,
  `ushr`), `rem` (JS's `%` on doubles: the sign of the dividend), `hypot` (V8's algorithm, a short port) and `to_fixed`
  (ECMAScript `toFixed`: on an exact tie it picks the larger n, where printf rounds ties to even; the tie is found
  without big integers: phase 01).
- **The platform's maths, wrapped**: `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `atan2`, `exp`, `log`, `pow`, `sqrt`
  (and any other `Math.*` function the grep of phase 01 finds, such as `tanh`) are `JsMath` functions that call Godot's
  built-ins, that is the platform's C library. Every call still goes through `JsMath` (the conventions lint: no bare
  libm call anywhere in `godot/src/` outside `port/`, logic and drawing alike, since no folder holds only one of them),
  so an exact implementation could slot in later if a real need appears. Results may differ from Chromium's by an ulp
  or two; that is accepted. Not done, on purpose: a port of a correctly rounded maths library, double-double
  arithmetic, a port of glibc's `pow`, emulated fused multiply-adds.
- **No pinned reference.** The TS game runs in the Playwright Chromium of `scripts/harness.mjs` (it recorded
  `docs/baselines/` and produces every TS trace), so the dumps that need the booted game run there, through
  `scripts/godot/dump/run.mjs`; a pure dump runs there too by default, or in Node (section 6). No Chromium, glibc or
  CPU version is pinned or checked: Node and Chromium may differ in `Math.*` by an ulp, and the comparisons allow it.
  Since the reference is not pinned, phase 01 checks once that the TS still reproduces `docs/baselines/`, and phases 09
  and 14 again (section 6, tier 3).
- **Comparisons** (section 6). Fixtures hold doubles as their bits, `"d:<16 hex digits>"` (cheap to read, and it avoids
  Godot's decimal parser). A double that went through transcendental maths is compared with `check_near` (within 4 ulps,
  or `|a - b| <= 1e-12 * max(1, |a|)`); what must be exact (integers, random draws, results of `+ - * /`) with
  `check_bits`; for both, any NaN equals any NaN and an infinity only the same one. Traces, and scripted replays of
  many steps, compare discrete fields exactly and continuous ones within 1e-6.
- **Number text.** `godot/src/port/js_number.gd` is small: `to_str(x)` for the few places the TS shows a non-integer as
  text (Godot's `String.num(x, p)` tried from p = 1 decimal upward, the first text that reads back to x's own bits;
  the read-back is `JsNumber`'s few-line parser, exact for texts of up to 15 significant digits, never Godot's; past 15
  digits the 17-digit text; integers, -0, NaN and the infinities as JS writes them; phase 01) and the `d:` helpers.
  Sessions port number formatting call by call (`toFixed`, `padStart`, `String(x)`) and check the text against
  fixtures. `config.gd` holds plain literals, and an exact quotient only where Godot reads a literal back to other bits
  (phase 01). Saves keep the TS JSON's shape and keys, written with Godot's `JSON` (17 significant digits, which read
  back within an ulp) and compared parsed, key order free (section 6, tier 3).
- **Random.** `godot/src/port/sv_random.gd` is the one stream standing for `Math.random` (the harness's mulberry32, in
  which a seed of 0 stays 0, with a draw counter), drawn by every ported `Math.random` site in the same order; seeded
  `Rng` instances are ported bit-exact (the spike proved 4 seeds x 100,000 draws). Both are integer arithmetic: exact.
- **Order.** `godot/src/port/stable_sort.gd` stands for every TS `.sort`: a stable merge sort (binary insertion for runs
  under 32, then merges; about 60 lines), since JS sorts are stable and `sort_custom` is not. For a consistent
  comparator it gives the same order as V8. The painter's sort compares with a 1e-6 tolerance, which is not a strict
  order: its near ties may draw in another order in rare cases. That is visual only, and accepted (section 10).
- Logic keeps positions in `float` pairs, never `Vector2` (32-bit floats in official builds).

*Turned down:* bit-exact transcendental functions (LLVM libc's correctly rounded algorithms ported in double-double
arithmetic, glibc's `pow` with its fused multiply-adds emulated, the Chromium, glibc and CPU pinned and checked by
`godot:verify`): thousands of lines, slower on phones, and a reference that moves with every browser update, for
differences of an ulp. Also V8's TimSort with its comparator call sequences, and an exact big-integer number printer and
parser.

**D9. Our own test runner, no addons.** The 74-line runner (`reference/run_tests.gd`, revised after the review and run
on Godot 4.8) finds `res://tests/unit/**/test_*.gd`, runs every `test_*` method, fails a test on any error logged while
it runs (`OS.add_logger`: GDScript has no exceptions, so without it a crashed test reads as passed) but only prints
warnings, lets a test expect errors (`expect_errors(n, fn)`, the port of a TS `toThrow`) and exits 0 or 1. *Turned down:* GUT 9.7.1 (exits
0 with an error before the import; not tested on 4.8), gdUnit4 6.2.3 (refuses headless without
`--ignoreHeadlessMode`; supports 4.5 to 4.7.1). GUT stays the fallback if a test ever needs doubles.

**D10. Platforms through Godot's export presets.** The Capacitor shells are replaced: Back is
`NOTIFICATION_WM_GO_BACK_REQUEST` (with `quit_on_go_back` off), immersive mode an export option, keep-screen-on
a project setting, QUIT `get_tree().quit()` on Android, links `OS.shell_open`, OPTIONS > LANDSCAPE
`DisplayServer.screen_set_orientation` (sensor, respecting the phone's rotation lock), the safe area
`DisplayServer.get_display_safe_area()`. The presets, named once here and used everywhere: **"Web"**, **"Web Green
Zone"**, **"Android"** and **"Android Green Zone"** (debug exports, arm64), **"Android Release"** and **"Android Green
Zone Release"** (release exports, both ABIs, phase 17), **"iOS"** (phase 17). The Green Zone edition's presets carry the
custom feature `greenzone`, their own package id and an export filter written from the edition data
(`scripts/godot/edition_filter.py`); the runners play the edition with `--edition=greenzone`, since a preset's feature is
not active on the command line. During the port the APKs use their own ids, `com.zampano.supervillained.godot` ("SV
GODOT") and `com.zampano.supervillained.godot.greenzone` ("SV GZ GODOT"), so they install next to the Capacitor apps and
the owner can compare on one phone; the switch-over gives them the real ids. Every APK is signed with one key committed
in the repository, `godot/keystores/port-debug.keystore` (alias `androiddebugkey`, password `android`), made once by
phase 00: a debug key is not a secret (the repository is public, and the password is the Android convention), and it is
the only way every container signs alike, so a new APK installs over the last. `scripts/godot/export.sh` passes it to
Godot through the `GODOT_ANDROID_KEYSTORE_DEBUG_*` and `_RELEASE_*` variables (the plan checked the debug ones: the APK's
signer is the key given); no path or password goes in `export_presets.cfg`. A cloud container has no Android key of its
own: the one the plan's sessions used was made by an earlier session and is not in the image. iOS: the export and
`xcodebuild` run on GitHub's macOS runner, started by hand as today. The web build is the non-threaded one (no COOP/COEP
headers needed, GitHub Pages works).

**D11. Saves: the same JSON, a fresh start on phones.** The campaign, settings, records and coins are saved as
the same JSON as today (`CampaignState` version 3, the same shape and keys, one file per localStorage key under
`user://`, written through `JsJson` with Godot's `JSON`: keys in insertion order, numbers with 17 significant digits,
which read back within an ulp; D8), so the migrations
(`migrateV1`, `migrateV2`) and the tests carry over. A save is compared with the TS's parsed, key order free
(section 6, tier 3). A Godot app cannot read the
Capacitor WebView's localStorage, and the debug-signed test builds are a different app: **testers on Android
and iOS start a new game in the Godot builds** (their old app keeps its saves until they uninstall it). On the
web, where the Godot build is served from the same address as today's, phase 17 adds a one-time import of the
old `supervillained:*` keys from `localStorage` into `user://`. *Turned down:* an export/import save code added
to a last Capacitor build (new UI in both games for a handful of debug-build testers).

**D12. The order: a vertical slice first.** The owner sees Godot on the phone at phase 00 (a hello APK), then
menus (02), the art (03), a walk on any stage (04), the Green Zone walk (05), and the whole Green Zone test
edition at phase 06. Then the story engine, the levels in order with level 3 (Venice, which has the delivered
art) in phase 10, the mini-games as their levels need them, the flows, the automation, the tools, the
platforms and the switch-over.

**D13. A debug menu in debug exports.** The TS game's debug URLs (`?story=7.3`, `?debug=sprites`) cannot be
typed on a phone. Debug exports (the test APKs) get a DEBUG menu (SPRITES, STAGES, PLAY SCENE: any ported
sub-level) opened by holding a finger on the title's logo for two seconds, or F2; before the title exists
(phases 02 to 05) the debug APK opens on it. Release exports do not have it. Like `DEV.SKIP_SCENE`, it is a
development aid, not game UI. Automation reaches the same things through command-line arguments.

**D14. Data where tools write it, code where people write it** (section 7): maps, plans, the sprite manifest,
the Green Zone level's rows, the brief's strips and the edition lists become JSON exported from the TS; config
becomes generated GDScript; logic and the chapter scripts (with their text inline) are ported by hand;
code-drawn placeholder art is baked to PNG once (except the labelled building block, which is the live
placeholder for any building not delivered yet, and is ported).

## 3. Architecture mapping

| TS (src/) | Lines | Godot | Kind | Phase |
|---|---|---|---|---|
| `main.ts`, `mainGreenZone.ts` | 117 | `godot/main.tscn` + `godot/src/main.gd` (the scene's script, shared: loads the build's entry by its path, `Edition.is_greenzone()`, so the edition never loads the full game's classes) + `main_game.gd` (main.ts; debug args from `OS.get_cmdline_user_args()`) + `main_green_zone.gd` (mainGreenZone.ts) | scene + script | 00, 02, 06, 09 |
| `greenZoneEdition.ts` | 97 | `godot/data/green_zone_edition.json` + `godot/src/green_zone_edition.gd`; the presets' filters | data + static | 06 |
| `config/` | 1,862 | `godot/src/config/config.gd` (`class_name Config`, inner classes `Config.STORY.MINI.OUTRO`), generated by `scripts/godot/gen_config.ts` | generated consts | 01 |
| `core/math/`, `core/util/` | 653 | static classes (`SvProjection`, `Depth`, `SvCurve`, `KeptPlace`, `Rng`, `ColorUtil`, `Resample`, `Emitter`) + `godot/src/port/` (`JsMath`, `JsNumber`, `SvRandom`, `StableSort`) | static / RefCounted | 01 |
| `core/app/` | 467 | `Game` (`game.gd`, a `Node` made by `Boot.boot_game`, not an autoload: autoloads start under the test runner too; services, step order, settings listeners, the logical `SubViewport` and its `TextureRect`), `Loop` (`FixedStep`, `GameLoop`), `Display` (computeViewport, safe area), `Native` (quit, links, orientation), `Boot` | Node + RefCounted | 02 |
| `core/scene/` | 170 | `SvScene` base (RefCounted with a `root` node), `SceneManager`, `ScreenTransition` (glitch shader on the presenting rect) | RefCounted | 02 |
| `core/render/filters/` | 568 | `godot/shaders/*.gdshader` (glitch, title glitch, text glitch, curve, blur, colour matrix) + small drivers | shaders | 02, 04 |
| `core/render/text/` | 444 | `PixelFont` (glyph atlas baked from the browser) + `PixelText extends Node2D` (CPU bake into an `ImageTexture`) | Node2D | 02 |
| `core/input/` | 688 | `SvInput` (RefCounted, fed by `Game._input`: keys by physical code, touches by index, mouse), gestures, pointer, keyboard | RefCounted | 02 |
| `core/state/` | 517 | `user://` JSON files (`Storage` through `JsJson`), `Settings`, `Records`, `CampaignSave` | static | 02, 07 |
| `core/assets/` | 2,976 | `Textures` registry (name to `AtlasTexture` + anchor), manifest functions over `godot/data/manifest.json`, `build.gd`, `environment.gd` (`EnvironmentArt`, both banks), terrain, landmarks, `TitlePlayer` | static | 03 |
| `core/assets/placeholders/` | 2,968 | baked PNGs in `godot/art-baked/`; `building_art.gd` + `pixel_buffer.gd` ported | bake + port | 03 |
| `core/audio/` | 955 | `AudioEngine` (buses Master/Music/SFX, players, duck, the automation "locked" mode), synth ported and baked to WAV by `godot/tools/bake_sounds.gd` | RefCounted + tool | 03 |
| `core/stage/` | 1,050 | `World extends Node2D` (layers, painter's sort applied in draw order), `MapRenderer` (chunk nodes drawing in `_draw`), `Camera` (plain class), `WorldCurve` (ground `SubViewport` + curve shader) | Node2D | 04 |
| `core/flow/` | 1,075 | `WalkFlow`, `GreenZoneFlow`, `ConfirmOver` (06), `Flow`, `StoryFlow`, `StoryCards` (09) | RefCounted | 06, 09 |
| `core/flow/greenZone/` | 769 | `GameScene` (kind "GameScene"), `GameFx`, `GreenZoneAudio` | SvScene | 05 |
| `systems/` (world, player, greenZone, combat, story, campaign) | 6,952 | static functions and RefCounted states, 1:1; `Rules`, `Threats`, `Ambush` build entities through the world; the fight rules (`CombatRules`, cut-off, trick, toll) in 08 with the walk that uses them | RefCounted / static | 03-13 |
| `entities/` (+ `effects/`, `markers/`) | 2,826 | `Entity extends Node2D` (grid position, `step`, `sync(alpha)`), `Sprite2D` children, `_draw()` for rings and cones | Node2D | 04, 05, 07, 08, 10 |
| `ui/widgets/`, `ui/text/` | 650 | `Retro` painters, `Menu`, `SvMenuButton`, `PickList`, `Overlay`, `PaperCard`, `Logo`, `Format` | Node2D / static | 02 |
| `ui/hud/`, `ui/touch/`, `ui/effects/` | 2,331 | Node2D pieces over pure layout functions (the story's `NoticeStack` in 07, the walk's `OffscreenArrow` in 08) | Node2D | 04-08 |
| `ui/screens/` (+ `title/`, `story/`) | 4,451 | one `SvScene` per screen (kind = the TS class name) | SvScene | 02, 03, 06, 09 |
| `ui/story/` (+ `band/`) | 2,345 | dialogue box, cards, HUD, showcase, the band page; band drawings baked | Node2D | 07, 08, 10 |
| `ui/minigames/` | 2,699 | boards drawn from game state in `_draw()`, pure layouts | Node2D / static | 07, 11, 12 |
| `story/engine/`, `story/steps/`, `story/names.ts` | 1,735 | `Step` (RefCounted, `kind` = TS class name), `StoryRunner`, `StoryScene` (the `ctx` facade), step factories on a static `S` | RefCounted / SvScene | 07 |
| `story/walk/` | 2,860 | `WalkStep`, `Combat`, `Forage`, `SackRace` | RefCounted | 08, 10, 13 |
| `story/minigames/` | 1,786 | `MiniGame` subclasses (kind = TS class name), `MiniGameStep`, `ButtonPicker`, `RetryChoice` | RefCounted | 11, 12 |
| `story/pilot/` | 276 | `Autopilot` (own xorshift, Dijkstra, acts only through `SvInput`) | RefCounted | 07 |
| `story/band.ts`, `bandThing.ts` | 301 | band steps and the `BandThing` entity | RefCounted / Node2D | 08 |
| `content/campaign/` (+ `chapters/`) | 4,604 | one `.gd` per level (`ch1.gd`..`ch8.gd`: metadata + `static func script_N_M() -> Array[Step]`), `helpers.gd`, `errand.gd`, the registry `chapters.gd` | static | 07-14 |
| `content/maps/` (+ `errands/`) | 3,035 | `godot/data/maps/<key>.json`, `godot/data/themes.json`, `godot/data/plans/{city,venice}.json`; loader `story_maps.gd` | data | 03 (export), 04 |
| `content/levels/` | 257 | `godot/data/levels/level1.json` + `levels.gd` | data | 04 |

New, with no TS twin: `godot/src/port/` (JsMath, JsNumber, SvRandom, StableSort, JsJson), `godot/src/core/app/edition.gd`
(`Edition.is_greenzone()`), `godot/src/automation/` (the `Sv` autoload standing for `window.__sv`, the runners),
`godot/tools/` (headless tools), `godot/tests/`, `godot/keystores/` (the port's signing key), the stubs of `FILES.md`.

### Folder layout

```
godot/
  project.godot  export_presets.cfg  main.tscn  default_bus_layout.tres  LICENSES.txt  CLAUDE.md
  branding/     the icons and the boot splash (phase 17, scripts/gen-android-assets.mjs)
  src/          mirrors src/: one .gd per .ts, every path segment in snake_case
    port/       js_math.gd, js_number.gd, sv_random.gd, stable_sort.gd, js_json.gd
    automation/ sv.gd (autoload Sv), runner.gd, screens.gd, smoke.gd, playtest.gd, trace.gd, captures.gd, debug_menu.gd
  shaders/      one .gdshader per TS filter, plus blur and colour matrix
  data/         JSON exported from the TS (committed; checked fresh by npm run godot:dump:check); tools.json (16)
  art/          the shipped art copied from public/ and assets/ (gitignored until the switch-over)
  art-baked/    PNG and WAV baked once from the TS code (committed): font, placeholders, band, steed, landmarks, synth
  tests/        run_tests.gd, test_case.gd, fixtures.gd, unit/test_*.gd, fixtures/<area>/*.json|.bin (computed from the TS)
  tools/        headless tools (config_readback.gd; bake_sounds.gd; check_import.gd, export_tools_data.gd in phase 16)
  keystores/    port-debug.keystore (committed: the one key every APK is signed with)
scripts/godot/  setup.sh, prepare.sh, test.sh, export.sh, verify.sh, shot.sh, sync_art.py, gen_config.ts,
                config_quotients.json, dump/ (run.mjs),
                bake_art.mjs, ts_trace.mjs, trace_diff.mjs, chapter_strings.mjs, compare_playtest.mjs, side_by_side.py,
                web_smoke.mjs, edition_filter.py, pages.sh, lock.mjs, app_version.py + version.json
scripts/shared/ the pure TS the tools keep once src/ is gone (phase 16)
build/          exports and scratch (gitignored): apk/, web/, web-greenzone/, traces/, shots/
docs/screens-godot/   Godot screenshots and side-by-side sheets;  docs/baselines-godot/  the Godot locks (phase 15)
```

### Naming

- File: the TS path with every segment in snake_case. Barrels (`index.ts` re-exports) are dropped; registries
  keep a name (`chapters/index.ts` becomes `chapters/chapters.gd`, `core/assets/index.ts` becomes `textures.gd`).
- `class_name`: the TS class the file exports, else the module name in PascalCase. It must be unique and must not be a
  Godot class (`ClassDB.class_exists`; `test_conventions.gd` checks both). The clashes known now, settled in `FILES.md`'s
  notes: `SvInput`, `SvProjection`, `SvCurve`, `ColorUtil`, `SvMenuButton`, `EnvironmentArt`, `AudioEngine`
  (`Engine`, `Environment`, `Control`, `Curve`, `Color`, `MenuButton`, `Input`, `Projection` are Godot's), `ControlSteps`,
  and between two TS files of the same name: `CombatRules`/`Combat`, `CampaignBand`/`BandSteps`,
  `StoryEffects`/`EffectSteps`, `HeadGear`/`HeadGearSteps`, `RhythmRules`/`RhythmGame`, `CampaignRules`/`Rules`,
  `SackRaceRules`/`SackRace`, `StoryStage`/`StageSteps`, `CampaignTypes`/`InputTypes`, `ForageRules`/`Forage`. A file
  exporting several classes keeps them as inner classes.
- Members keep the TS names in snake_case; a member that clashes with a `Node2D`/`CanvasItem` member (`scale`,
  `position`, `visible`, `name`, `width`...) is renamed and written in `FILES.md`'s note.
- Scenes, steps and mini-games carry `kind: String` equal to the TS class name (`"StoryScene"`, `"WalkStep"`,
  `"RhythmGame"`): the TS scripts read `constructor.name`, the playtest report prints it.

## 4. Repository and branch workflow

- **This plan first.** The folder `docs/godot-port/` is committed and pushed on `claude/gifted-lovelace-ftvgq0` before the
  owner pastes the first prompt; phase 00 checks it is there and records that commit as the TS reference (`src/` as at
  `42b8657`).
- **Integration branch `godot-port`**, created by phase 00 from `origin/claude/gifted-lovelace-ftvgq0` (the latest
  game; the default branch `claude/relaxed-wright-e0mdk7` is behind it, by 127 commits when the plan was written, and a new
  session loads that branch's root `CLAUDE.md`: every prompt has it read the `godot-port` one). Every later session starts
  from `origin/godot-port`. Each prompt grants the session explicit permission to push to `godot-port` as well as to the
  working branch it was given; it pushes the same commits to both, `godot-port` first, never pushes a red check.
- **Merge, never rebase or force.** If `godot-port` refuses a push (an art import got there first), the session merges
  `origin/godot-port` into its branch, runs the checks and pushes both again. TS changes from another branch come in by
  `git merge --no-ff`, with the conflict rules of `phases/COMMON.md` ("Start", step 6), and every ported file whose TS
  twin changed is brought in line in the same session.
- **One session at a time on `godot-port`**: two port sessions, or a port session and an art import, would race.
- **Commits**: `Godot port NN: <what>`, one or more per phase; a phase that stops part way commits what passes and
  writes in `STATUS.md` where it stopped. The session's harness adds its own trailer.
- **Art deliveries during the port** go to `godot-port` too: phase 00 sets the kit's `BRANCH` to `godot-port`
  (`scripts/art/chatgpt_kit.py`), so ChatGPT's zips are uploaded there and imported there (the "Art delivery" prompt),
  between port sessions; the import session then runs `npm run godot:dump`, `godot:bake` and `godot:prepare` so Godot
  sees the new art. A zip uploaded to another branch (the owner put `zips/Venice_Art_Complete.zip` on the default branch
  on 2026-12-15; the same file was already imported on `claude/gifted-lovelace-ftvgq0`) is found with
  `git log --all --oneline -- zips/<name>` and brought over by merging or cherry-picking that commit.
- **Optional, once, for the owner**: make `godot-port` the default branch on GitHub (Settings > General > Default
  branch). New sessions then clone it directly, and Pages may deploy from it. Not needed for the port: every prompt
  fetches `godot-port` itself, and the iOS workflow runs from any branch by hand. The Pages workflow keeps publishing
  the TS edition from `claude/relaxed-wright-e0mdk7` until phase 18 switches it (section 11, question 4).
- **The cloud environment** (once, in phase 00): the session runs `scripts/godot/setup.sh`, then proposes a personal
  environment named after the repository whose setup script is that script's own text (`SETUP.md`, section 3); the
  owner approves the card or declines it. When the script changes (phase 17 adds the iOS template), the session that
  changes it proposes the new text with `update_environment`. Either way every prompt starts with
  `npm run godot:setup`, which skips what is installed.

## 5. Commands (created in phase 00 and 01, extended by later phases)

All wrap Godot in `timeout`. Run from the repository root.

| Command | What it does | From |
|---|---|---|
| `npm run godot:setup` | the toolchain (`bash scripts/godot/setup.sh`; idempotent; 2 to 3 min on a fresh container) | 00 |
| `npm run godot:prepare` | copy the art (`sync_art.py`), `godot --headless --path godot --import`, parse every `.gd` (`--check-only`) | 00 |
| `npm run godot:test [-- <filter>]` | the unit tests, headless; exit 0 or 1 | 00 |
| `npm run godot:dump` / `godot:dump:check` | fixtures and data computed from the TS (in the harness's Chromium by default, a pure dump in Node) into `godot/tests/fixtures/` and `godot/data/`, and `config.gd` / fail if they are stale; from phase 16 the fixtures and `config.gd` only (`godot/data/` is the source: the data area retired) | 01, 16 |
| `npm run godot:bake` / `godot:bake:check` | bakes from the TS in a browser into `godot/art-baked/` (the font; from 03 the placeholders' pages and `index.json`) / fail if stale | 02, 03 |
| `npm run godot:sounds` / `godot:sounds:check` | the synthesized sounds rendered by the ported synth into `godot/art-baked/audio/*.wav` (`godot/tools/bake_sounds.gd`) / fail if stale | 03 |
| `npm run godot:shot -- --scenario=<id> [--size=400x860] [--landscape]` | one screenshot under Xvfb (OpenGL 3) into `build/shots/` | 02 |
| `npm run godot:screens -- [<scenario>...] [--landscape] [--art=new] [--size=WxH] [--jobs=N]` | the screenshot scenarios into `docs/screens-godot/`; 15: the scenarios of scripts/screenshot.mjs and the environment and exit scripts by their TS names (`m1`, `progress`, `environments`, `exits`), every shot in the TS's own folders (landscape/, <W>x<H>/, art-new/, environments/<bank>/, exits(-new)/), several runs at once | 02+, 15 |
| `npm run godot:compare -- [--own] <name>` / `-- --all [--missing]` | TS and Godot screenshots side by side (`docs/screens-godot/compare/`); `--own`: against the port's own TS capture (`docs/screens-godot/ts/`) even where `docs/baselines/` has one (`<name>-own.png`); 15: names with a folder (`landscape/m1-walk`) against `docs/screens/`, `--all` every capture and the index `compare/INDEX.md` | 02+, 04, 15 |
| `npm run godot:contact` | the side-by-side sheets laid out for the owner, a page per dozen (`build/contact/`, not in git) | 15 |
| `godot --headless --path godot --fixed-fps 60 --audio-driver Dummy -- --runner=walk --stage=<key> [--steps=N] [--world=curved]` | a stage of DEBUG > STAGES walked on a scripted joystick and timed (build, first frame, ms per step and per frame, frames over 8 ms); under Xvfb as `godot:shot` runs (`godot/src/automation/walk.gd`) | 04 |
| `godot --headless --path godot -- --runner=latency [--presses=N]` | the beat games' press-to-sound measure on the game's own real-time loop (`godot/src/automation/latency.gd`; `--audio-driver PulseAudio` with a PulseAudio server for a real driver) | 11 |
| `godot --headless --path godot --fixed-fps 60 --audio-driver Dummy -- --runner=speed --story=X.Y --auto=1 [--steps=N]` | a story run timed as the trace plays it (the autopilot, the same draws): each step's logic and frame, per sub-level and in all, the steps past 8 ms with their step kind; under Xvfb as `godot:shot` runs (`godot/src/automation/speed.gd`) | 13 |
| `npm run godot:smoke -- [<sub-level or group>...] [--auto]` | plays sub-levels (by skips as `scripts/story-smoke.mjs` plays them; with `--auto [--skill= --ending= --choice= --seed= --max=]` by the autopilot to their end; `UI`: DEBUG > STORY UI's sub-level) / flow checks headless; fails on script errors and missing textures; 15: without names every sub-level in one game, then every group, then the edition (as `npm run smoke`); `all` the sub-levels alone | 02+, 07 (sub-levels), 15 |
| `npm run godot:trace -- --story=3.2 [--skill= --ending= --choice= --difficulty= --seed= --max=]` / `--greenzone [--inputs=<json>] [--steps=N] [--skip-ts]` | the same run in both engines, step by step (discrete fields exact, continuous ones within 1e-6); names the first step that differs (`scripts/godot/trace.sh`; with `--inputs` and no `--steps`, to the file's last event plus 50; `scripts/godot/route_inputs.mjs` writes an input file from a pilot played in the TS) | 01 (TS side), 05 (the Green Zone), 07 (the story) |
| `npm run godot:playtest -- [the playtest flags]` | the autopilot through the campaign, headless; the report in the TS format | 09+ |
| `npm run godot:compare-playtest -- <report> <baseline> [--only=<ids>] [--noise=<ids>]` | outcome-level comparison with `docs/baselines/playtest-*.md` (section 6, tier 3) | 09+ |
| `npm run godot:compare-save -- <save> <baseline save>` | two saved-data files (the playtest's `--save`) compared parsed, key order free, integers and strings exactly, other numbers within `check_near`'s tolerance (section 6, tier 3; `scripts/godot/compare_save.mjs`) | 14 |
| `npm run godot:web` / `godot:web:greenzone` | presets "Web" / "Web Green Zone" into `build/web/`, `build/web-greenzone/`; 17: both PWAs (`index.manifest.json`, the service worker, the offline page) | 00, 06, 17 |
| `npm run godot:websmoke [-- --full \| --band \| --parade]` | serves a web export with real 404s, loads it in Playwright Chromium, screenshot, fails on errors; `--band` (10): the full game's debug web build (`scripts/godot/export.sh web-debug`) played through DEBUG > BAND (the band's page, PLAY, a part out, STOP); `--parade` (11): the same build through DEBUG > GAMES, the parade by keys (lost, TRY AGAIN, lost, GO ON); 17: the edition's run and `--full` (the full game's release web build) also check the PWA (registered, then started offline) and the one-time import of TS-format saves from `localStorage` (settings, records, coins; the campaign in `--full`), read back from Godot's IndexedDB | 06, 10, 11, 17 |
| `npm run godot:apk` / `godot:apk:greenzone` / `godot:release` / `godot:release:greenzone` | presets "Android" / "Android Green Zone" (debug, arm64) / "Android Release" / "Android Green Zone Release" (release, arm64 and armeabi-v7a) into `build/apk/`, all signed with the port key | 00, 06, 17 |
| `npm run godot:ios` | preset "iOS": the Xcode project into `build/ios/` (Godot exports it on Linux; `.github/workflows/ios.yml` does the same on GitHub's Mac and builds the unsigned .ipa and the simulator app) | 17 |
| `npm run godot:pages` | the Web Green Zone export as GitHub Pages serves it, into `build/pages/` (`scripts/godot/pages.sh`; phase 18 makes `pages-greenzone.yml` run it) | 17 |
| `npm run godot:licenses [-- --check]` | `godot/LICENSES.txt` (Godot's licence, its third-party notices, the font's OFL; packed in every export) written by `godot/tools/write_licenses.gd` / fail if stale | 17 |
| `python3 -I scripts/godot/app_version.py [--set <code> <name>] [--check]` | every preset's version from `scripts/godot/version.json` (Android code and name, iOS's two) / fail if a preset differs | 17 |
| `node scripts/gen-android-assets.mjs` | the icons and the boot splash: also `godot/branding/` (the Godot presets' and project's) | 17 |
| `npm run godot:tools-data` | the tables the tools read (`godot/data/tools.json`) and the Green Zone edition's cut bank manifests (`godot/data/edition/<bank>.json`, which follow the banks an art delivery changes), written by the Godot game (`godot/tools/export_tools_data.gd`); `-- --check` | 16 |
| `npm run godot:lock -- prove\|record\|check [playtest\|save\|pixels] [--only <ids>]` | the Godot locks against `docs/baselines-godot/` (scripts/godot/lock.mjs: the two playtests and saves, and the lock list's captures under Xvfb, `automation/captures.gd`; its README has the rules) | 15 |
| `npm run godot:verify` | prepare (with the parse of every `.gd`, tracked or not), tests, dump and bake checks, the edition filter check (06), the tools data check (16), the version and licences checks (17), and the smoke that exists: the gate before every push | 00+ |

After the switch-over (phase 18) the commands drop the `godot:` prefix (`npm run test`, `smoke`, `playtest`, `screens`,
`lock`, `android:apk`, ...), `dev` becomes `play`, `preview` becomes `web:serve`, and `android:open`, `ios:sync`,
`ios:open` go (FILES.md, "Everything else").

## 6. Parity and testing

Four tiers, from the exact to the visual.

**Tier 1, fixtures (exact, or within a few ulps).** `scripts/godot/dump/run.mjs` opens the TS game in the harness's
Chromium and runs each `scripts/godot/dump/<area>.dump.ts` inside the page, which writes `godot/tests/fixtures/<area>/<name>`:
config values, mulberry32 and `hash2` streams, `JsMath` and `JsNumber` tables, projection, depth, curve, every pure
rule's input/output pairs, the parsed maps and markers, the level data, the manifest, layouts over viewport grids,
scripted traces of movement, actors, fights and mini-games built in the booted game (real textures, no mocks; `Math.random`
replaced by the harness's seeded stream). Chromium is the default because the booted game is there; a pure dump may
run in Node instead (named `<area>.node.dump.ts`; `run.mjs` imports it with Vite's `ssrLoadModule`, so the imports
resolve as in the page and nothing new is installed; D8). The chapters' skeleton and text dump needs `vi.mock` and
runs under Vitest (named `<area>.vitest.dump.ts`, run with `scripts/godot/vitest.dump.config.ts`; phase 07): it records
literals and strings (`reference/skeleton-format.md`); a Node module run with its area (`SCRIPT_DUMPS` of `run.mjs`) adds
the chapters' string literals (`scripts/godot/chapter_strings.mjs`). Format:
- integers as JSON numbers, except -0; every other double, -0, NaN and the infinities as the string
  `"d:<16 hex digits>"` (its IEEE-754 bits; `JSON.stringify` would write -0 as `0`): reading bits is cheap and avoids
  Godot's decimal parser (`JSON` and `to_float` are not correctly rounded: the spike measured 1-ulp errors, the review
  18 ulps on one literal);
- each file: `{ "source": "src/...ts", "cases": [...] }`, nothing that changes with the commit, so `godot:dump:check`
  stays green after unrelated commits and in a shallow clone; `godot/tests/fixtures/INDEX.json` notes the commit each
  fixture was dumped at, and the check ignores it;
- a fixture over 1 MB is binary (`.bin`, little-endian float64) or regenerated from a seed on both sides with only the
  outputs or their hashes stored. The whole of `godot/tests/fixtures/` stays under about 30 MB.
`godot/tests/fixtures.gd` reads them. Tests compare with `check_bits` what must be exact (integers, random draws,
results of `+ - * /`, which IEEE makes identical anyway) and with `check_near` the doubles that went through
transcendental maths (equal within 4 ulps, or `|a - b| <= 1e-12 * max(1, |a|)`); both print the ulp distance and the
first case that differs, and for both any NaN equals any NaN (V8 and the platform may give NaNs other bits) and an
infinity equals only the same infinity. A discrete result (a tile, an index, a direction) that differs only because its
input sat on a boundary within that tolerance is listed in the test with the reason; any other difference is a port
bug. `check_near` is for values computed once. A **scripted replay** of many steps (Zampanò's walk, an actor's
behaviour, the camera, a fight, a mini-game's run) adds rounding up step after step, so it compares as a trace does
(tier 2): discrete fields (facing, animation, states, counts, events) exactly, continuous ones (positions, speeds,
energy, health, timers) within 1e-6 absolute; a discrete flip right after continuous values within that tolerance (a
facing on the joystick's hysteresis edge) is listed in the test with its step and reason; anything else is a port bug.
A Godot test covers every `it()` of its TS twin (`FILES.md`, tests table) and the fixtures.

**Tier 2, traces (discrete fields exact, continuous ones within 1e-6).** `scripts/godot/ts_trace.mjs` runs a sub-level
(`?story=X.Y&auto=1`, seed 1) or the Green Zone walk in the existing harness (`scripts/harness.mjs`: seeded
`Math.random`, fixed `Date.now`, stepped time, no `src/` change), booting and stepping exactly as
`scripts/playtest.mjs` does (saves cleared, the loop stopped, `debugReset`, `debugPlay`, batches of 600 steps with the
time cap and `settle` at each batch's end, where the TS's asynchronous loads land), and writing one JSON line per step:
- every trace: `step`, `scene` (the scene's kind), `kind` (the running step's kind: the TS constructor's name exactly,
  `"Object"` for a step built as an object literal, `"ResumeStep"` for one resumed after a cut-in, null when none runs),
  `draws` (`Math.random` draws so far), the player's `gx` and `gy`, `time` (the scene's time);
- a story scene adds `sub` (the sub-level's id: a trace runs on into the next sub-level, as the playtest does),
  `meters` (the campaign's four: whole numbers), `flags` (the campaign's flags as they stand), `metrics` (`restarts`,
  `caught`, `nerveBroken`, `ran`, `walkTime`, `miniTime`), and the outcomes so far: `minis` (the mini-game results, as
  the report writes them: `Boat:won`) and `finished`; while a walk (or its ResumeStep) is the current step, `walk`
  (`collected`, and its `time`, `nerve`, `thirst`);
- the Green Zone adds the fields of its `debugState()`, read unrounded: states, phases and counts (`facing` and
  `playerState` at the top level), and `hunger`, `health`, `progress` and the stats' `time` (its `time`).
The continuous fields (`gx`, `gy`, every time, `walkTime`, `miniTime`, `nerve`, `thirst`, `hunger`, `health`,
`progress`) are always written as `d:` bits, even when whole; every other field as plain JSON. The Godot runner writes
the same lines (`--runner=trace`). `scripts/godot/trace_diff.mjs` tells the two kinds apart by that alone: a `d:` value
is compared within 1e-6 absolute, anything else exactly (step number, kinds, draws, meters, counts, flags, outcomes).
It names the first step and field beyond that, with the largest continuous difference seen before it. A sub-level is at
parity when the discrete fields match to its end and the continuous ones stay within tolerance. When the first
discrete difference comes right after continuous fields that were within tolerance (float noise flipping a decision at
a boundary), the session records it in `STATUS.md` with the step and holds that sub-level to tier 3; the same for a
decision the TS took while one of its asynchronous loads was landing (Godot loads at once: phase 05). A difference
beyond tolerance with no such boundary is a port bug to fix. Render-time code runs headless too (only GPU drawing is
skipped), at the same cadence as the TS run, because some cosmetic draws happen there. Every chapter phase traces its
sub-levels and fixes every port bug they show before it is done; `STATUS.md`'s parity table lists each sub-level as at
parity or held to tier 3 (with the step and the cause). A port bug still open when a session runs out of room is
"where it stopped", never a pass.

**Tier 3, the playtest report (outcomes).** `npm run godot:playtest` writes the report in the TS format.
`scripts/godot/compare_playtest.mjs` compares it with `docs/baselines/playtest-first.md` and `-random.md`:
equal per sub-level for finished, restarts, caught, nerve, mini-game results, meters, forage, notes and ending;
seconds within 1 s; and the rules hold (every level's action time at least 150 s, every sub-level won, no flags,
no page errors). The report prints each meter as a number: it is compared as a number, a whole one exactly (the
campaign's meters are whole) and any other within 1e-6, the traces' tolerance. With traces at parity the reports are
equal. If float noise has shifted the random stream in a sub-level (tier 2 recorded it), its counts of restarts,
caught and forage may differ: the comparison (`--noise=<ids>`) then requires the same finished, outcomes (mini-game
results and ending) and meters and the rules, and lists the other differences for the owner rather than failing. One
stream runs through a whole playtest, so the sub-levels after it in that run are compared the same way. Saves are
compared parsed with `docs/baselines/save-*.json`: key order free, integers and strings exactly, other numbers within
`check_near`'s tolerance.

The baselines were recorded by the TS in the harness's Chromium, which is not pinned (D8). Phase 01 checks that today's
still reproduces them (`npm run lock -- check playtest save`: two whole playtests) and writes the result in
`STATUS.md`; phases 09 and 14 check again before comparing. If the TS no longer reproduces a baseline (a browser update
moved a `Math.*` result across a boundary), `docs/baselines/` stays as it is (the TS locks are not re-recorded during
the port): the session writes the live TS's reports and saves, with the lock's flags (`node scripts/playtest.mjs
--skill 0.7 --ending knight --choice first --seed 1 --out <report> --save <save>`, and `--choice random`), into
`godot/tests/fixtures/playtest/`, tier 3 compares with those instead (as tier 2 compares with the live TS), and
`STATUS.md` lists how they differ from the baselines, for the owner.

**Tier 4, pixels (by eye, then locked).** Godot draws through another rasteriser, so the TS pixel locks cannot
carry over byte for byte. `npm run godot:screens` captures the same scenarios under Xvfb with OpenGL 3 (the spike
showed byte-identical repeats) at the logical size of a 400 x 860 window (200 x 430, the TS locks' size halved);
`side_by_side.py` puts each next to its TS capture (`docs/baselines/*.png`, `docs/screens/`), with the share of
identical pixels; the session looks at every sheet and sends them to the owner; differences are fixed or
listed. Phase 15 records the Godot locks (`docs/baselines-godot/`, `npm run godot:lock`) once the owner agrees.

**Unit and integration tests in Godot.** `godot/tests/unit/test_<name>.gd` for each TS test
(`npm run godot:test`); tests that need the scene tree run as a game-level runner (`--runner=...`, through
`main.gd`), headless, with `--fixed-fps 60`. `godot/tests/unit/test_conventions.gd` lints the port rules (no
bare `round(` or libm call anywhere in `godot/src/` outside `port/`, no `Vector2` in logic folders, no `sort_custom` outside
`StableSort`, no `JSON.parse_string`/`JSON.stringify` outside `port/`, typed declarations, unique `class_name`s that are
not Godot classes, no `.tscn` references to art).

**The TS checks stay green.** Phases that add TS-side tools run `npm test` and `npm run build`; the TS locks are not
re-recorded during the port (the reference does not change).

## 7. Data strategy

| What | Becomes | Written by (during the port) | Written by (after phase 16) |
|---|---|---|---|
| config (`src/config/`) | `godot/src/config/config.gd` (generated) | `scripts/godot/gen_config.ts` | edited by hand (the generator retires in 18) |
| story and errand maps (`content/maps/`, final rows after `structureStoryRows`), themes, aprons, buildings | `godot/data/maps/<key>.json`, `godot/data/themes.json` | the dump, from the TS | `scripts/city/write.py`, `scripts/venice/write.py`, `scripts/tiled/`, `scripts/floors/` |
| city and Venice plans (places, spots, lines, says) | `godot/data/plans/city.json`, `venice.json` | the dump | the plan writers |
| floor designs, zone atlases, bank manifests | stay in the banks (`public/environment-ink*/manifest.json`, copied to `godot/art/`) | the art importer, floors, tiled import | the same tools (paths move in 18) |
| the Green Zone level (`buildGreenZoneRows()` + `LEVEL_1`) | `godot/data/levels/level1.json` | the dump (the generator stays a TS check) | `scripts/tiled/` (its rows), edited as data |
| sprite manifest (`manifest.ts`, cast, timings) | `godot/data/manifest.json` | the dump | edited as data; `briefArt` part by the importer |
| the brief's strips (`briefArt.ts`) | `godot/data/brief_art.json` | the importer writes the TS, the dump exports it | `scripts/art/import_brief.py` directly |
| edition lists (`greenZoneEdition.ts`) | `godot/data/green_zone_edition.json` | the dump | edited as data |
| the edition's cut bank manifests (`editionBank`) | `godot/data/edition/<bank>.json` | the dump | `godot/tools/export_tools_data.gd` (`npm run godot:tools-data`), from the banks' manifests |
| the building catalogue (`buildings.ts`'s `CITY_KINDS`, `VENICE_KINDS`) | `godot/data/buildings.json` (phase 16; before, in `buildings.gd`) | ported by hand | edited as data; read by the game, `scripts/city/plan.py`, `scripts/venice/catalogue.py`, `scripts/shared/` |
| the tables the tools read (tile legend, prop tables, tile variants, strip keys, landmark and terrain frames) | `godot/data/tools.json` | — (the tools read the TS) | `godot/tools/export_tools_data.gd`, from the Godot game (phase 16) |
| chapter scripts, their text, small tables (speakers, names, titles, home, endings, band, kit) | GDScript, ported by hand | sessions | sessions (story edits as today, `docs/STORY.md` first) |
| code-drawn placeholders (tiles, props, items, critters, cast fallbacks, head gear, steed, story art, landmarks, band drawings), the logo lettering's caches, the pixel font's glyph atlas | PNG pages in `godot/art-baked/placeholders/` + `index.json` (each drawing once; by name, per palette), the font in `godot/art-baked/font/` (phase 03: only the drawings the TS's builds make; the registry fixtures record every build) | `scripts/godot/bake_art.mjs` (the TS code run in a browser) | never again: replaced by deliveries (DECISIONS: "Art from ChatGPT, maps by Claude") |
| the labelled building block | ported (`building_art.gd`) | — | — |
| synthesized sounds (patches, beat sounds, medieval loop, band) | WAV in `godot/art-baked/audio/` | `godot/tools/bake_sounds.gd` (the ported synth) | the same tool |
| the title's animated WebP | frames + delays in `godot/art/title/` | `sync_art.py` (Pillow) | the same |

The Python pipelines (city, Venice, the art importer, the kit, the overviews) and the Node map tools (Tiled,
floors) keep working on the TS until phase 16, which points them at the Godot data and cuts every tool's import of
`src/` (they read `godot/data/` through `scripts/shared/`); from then on the TS game receives no map or code change. It
still shows new art: the importer writes the art into `public/`, which both games read, until the art moves into
`godot/art/` in phase 18. The ChatGPT art workflow does not change for the owner at any point.

## 8. Phases

| # | Phase | Scope | Needs | The owner can test | Size |
|---|---|---|---|---|---|
| 00 | Bootstrap | `godot-port`; toolchain (Godot pinned); `godot/` skeleton, presets, the port's signing key, runner, commands, art sync; environment; kit branch; hello screen | — | a hello APK: full screen, dog animating, Back closes it, screen stays on | tooling |
| 01 | Foundations | dumps (in the harness's Chromium by default), config generator, `JsMath` (JS's exact rules + the platform's maths wrapped), a small `JsNumber`, `SvRandom`, `StableSort`, `core/math`, `core/util`, TS trace tools | 00 | a test report | 0.65k ported + 1.5k new |
| 02 | Runtime core | loop, display, Game, native, scenes, transition, shaders, pixel font + text, input, `JsJson`, settings, records, widgets, OPTIONS/CONTROLS/confirm/goodbye, `Sv`, `Edition`, screenshots | 01 | APK: OPTIONS and CONTROLS, taps and keys, sideways, Back | 3.7k; 2 sessions |
| 03 | Assets and audio | data export, art sync, bakes, texture registry, manifest, build, banks, terrain, landmarks, building catalogue and block, audio engine and synth, tiles/level/map, sprite viewer, debug menu | 02 | APK: the sprite viewer, both art banks, music and sounds | 4.7k; 2 sessions |
| 04 | World | map tests, apron, camera, map renderer, curved world, World, entities base, Zampanò, needs, stride, level 1 data, map loaders, touch controls | 03 | APK: walk any of the 33 stages, joystick, RUN, curved world | 3.1k |
| 05 | Green Zone play | Green Zone rules, actors, critters, items, effects, the walk's scene, HUD; walk smoke; Green Zone trace | 04 | APK: the Green Zone walk | 5.0k; 2 sessions |
| 06 | Green Zone edition | walk flow and its confirmations, title, briefing, pause, level end, game over, snap, disco lights, edition presets and filter, web smoke, screens side by side | 05 | **the Green Zone test edition APK** (+ web screenshots) | 2.0k |
| 07 | Story engine | campaign model, rules, save; engine, steps, names; autopilot; story UI, notices and overlays; head gear; sideways layouts; skeleton, text and literal checks; story smoke and trace; PLAY SCENE | 06 | APK: dialogue and cards of the story's scenes | 5.5k; 2 sessions |
| 08 | Walks and level 1 | the fight rules, the walk step, forage, follow, goal pointer, markers, the band's things in the scenes, helpers, `ch1` | 07 | APK: 1.1 to 1.5 | 4.2k; 2 sessions |
| 09 | Story flow and screens | Flow, StoryFlow, cards, story screens, COUCH, GLOSSARY, playtest runner and report | 08 | APK: NEW GAME, 1.0 to 1.5, CONTINUE, COUCH, GLOSSARY | 3.1k |
| 10 | Fights, the band, levels 2 and 3 | fights in walks, errands, raiders, the band's page and funk loop (checked on the web too), `ch2`, `ch3` (Venice) | 09 | APK: levels 1 to 3, Venice with its drawings | 2.9k |
| 11 | Mini-games I, level 4 | the mini-game frame, retry, beat games, ladders, tug, boat, their views, `ch4` | 10 | APK: levels 1 to 4 | 3.3k + 3.6k tests; 2 sessions |
| 12 | Word games, the bridge, levels 5 and 6 | letter, rumour, flying bridge, views, `ch5`, `ch6` | 11 | APK: levels 1 to 6 | 2.6k |
| 13 | Level 7 | `ch7`, the sack race, the charge, the big city's speed | 12 | APK: levels 1 to 7 | 1.8k + speed |
| 14 | Level 8, the whole campaign | `ch8`, endings; whole-campaign playtests, saves and traces against the baselines | 13 | APK: the whole game, both endings | 0.4k + parity |
| 15 | Locks and screens | every screen scenario and lock capture, environments, exits, side by side, Godot locks, the full smoke, the automation contract | 14 | sheets to approve | tooling |
| 16 | Tools on Godot data | city/Venice writers, Tiled, floors, the art importer, `check_import`, the kit's shots, no tool importing `src/`; TS frozen (art still shared) | 15 | an art import dry run | tooling |
| 17 | Platforms and release | icons, splash, release presets and APKs, iOS template and workflow, web PWA and the Pages build, web save import, device checklist, speed on the phone | 16 | release APKs, iOS artifact | platform |
| 18 | Switch-over | art moved, real app ids, CLAUDE.md and docs, TS tagged and removed, commands renamed, workflows | 17 and the owner's go | the final APK | cleanup |

Sizes are the TS lines hand-ported (`FILES.md`, summary). "2 sessions": expected to take two, with a checkpoint named in
the phase file; any phase that does not fit one session goes on in the next one with the same prompt.

## 9. Coverage

Every source file, test and tool is in `FILES.md` with its phase; this table is the summary.

| Area | Phases |
|---|---|
| `src/config` | 01 |
| `src/core/math`, `core/util` | 01 |
| `src/core/app`, `core/scene`, `core/render`, `core/input`, `core/state` (not the campaign save) | 02 (curve filter 04) |
| `src/core/assets` (+ placeholders, fonts), `core/audio` | 02 (font), 03 |
| `src/core/stage` | 04 |
| `src/core/flow/greenZone` / `walkFlow`, `greenZoneFlow`, `confirmOver` / `flow`, `storyFlow`, `storyCards` | 05 / 06 / 09 |
| `src/core/state/campaignSave.ts` | 07 |
| `src/systems/world` | 03 (tiles, level, buildings, map), 04 |
| `src/systems/player` | 04 |
| `src/systems/greenZone` | 02 (lives), 05 |
| `src/systems/campaign` | 07 |
| `src/systems/combat` | 08 (a stub of `Foe` from 05) |
| `src/systems/story` | 07, 08, 10, 11, 12, 13 |
| `src/entities` (+ effects, markers) | 04, 05, 07, 08, 10 |
| `src/ui/widgets`, `ui/text` | 02 |
| `src/ui/screens` (+ title, story) | 02, 03, 06, 09 |
| `src/ui/touch` / `ui/hud` / `ui/effects` | 04 / 05 (`noticeStack` 07, `offscreenArrow` 08) / 05, 06, 07 |
| `src/ui/story` (+ band) | 07, 08, 10 |
| `src/ui/minigames` | 07 (sideways), 11, 12 |
| `src/story` (engine, steps, names, pilot / walk / band / minigames) | 07 / 08 (`Combat` stub until 10), 10, 13 / 08 / 11, 12 |
| `src/content/campaign` (chapters 1-8, helpers, errand, raiders, registry, types) | 07, 08, 10, 11, 12, 13, 14 |
| `src/content/maps`, `content/levels` | 03 (export), 04 |
| `src/main.ts`, `mainGreenZone.ts`, `greenZoneEdition.ts` | 00, 02, 06, 09 |
| tests G1 core (configLock, core, curve, depth, projection, resample, settings, transition) | 01, 02 |
| tests G2 world and maps (apron, blockGap, buildings, cityPlan, clearNear, exitLandmarkContent, ivyGate, level, map, terrainArt, tileArt, topology, venicePlan) | 03, 04 (terrainArt), 08, 10, 13 |
| tests G3 Green Zone (ambush, balance, barkBack, hideSpot, lives, stride, systems, threats, tipQueue) | 02, 04, 05 |
| tests G4 foes and actions (charge, combat, cutOff, dirtyTrick, flyingBridge, follow, followTrail, professorActor, sackRace, sbrimbrulonActor, toll, wanderActor) | 05, 08 (the fight rules), 12, 13 |
| tests G5 campaign and story (band, beatScore, campaign, cards, dialogueGestures, dreamCostume, errand, forage, funkLoop, goalPointer, headGear, resumeStep, rhythm, storyControls, summary, visorSlit, wordRules) | 07-14 |
| tests G6 mini-games (actionGames, actionGamesInput, bridgeGame, bridgeScreen, minigameFrame, minigamesSideways, wordGames) | 11, 12 |
| tests G7 UI and input (choiceTaps, discoLights, gestures, glossary, input, keptPlace, keptPopups, landscapeWalkHud, levelEndSideways, menuColumns, pickList, showcase, sidewaysText, spriteViewerLayout, storyCardLayout, storyHudSideways, storyLandscape, storyOptions, touchControls) | 01-09 |
| tests G8 flow (greenZoneEdition, pauseMenus, sceneFilters, titleAnim, walkFlowLifecycle) | 02, 03, 06, 09 |
| tests G9 assets and audio (artBrief, audio, bagnaskizAnimations, briefStrips, castAnimations, eightDirections, environment, environmentAssets, exitLandmarkArt, landmarkArt, pixelCast, sbrimbrulon, sprites, synth, worldPropArt) | 03 (artBrief: 16) |
| tests G10 tools (floorCarry, ownerRules, tiledImport, tiledPng, tiledRead, tiledZip) | stay TS, retargeted in 16 off `src/` (ownerRules replaced by `test_conventions.gd` in 01) |
| a test whose TS imports later phases (18 of them, e.g. `core`, `keptPlace`, `briefStrips`) | the Godot file holds the cases whose code exists; the later cases come with their phase (`FILES.md` notes) |
| forward references between source files | moved to the phase that needs them, or stubbed (`FILES.md`, "Stubs") |
| `scripts/harness.mjs`, `playtest.mjs`, `story-smoke.mjs`, `screenshot.mjs`, `lock.mjs`, `lockCaptures.mjs`, capture scripts, `greenzone-smoke.mjs` | 01 (trace), 02-15 (Godot runners, group by group), 06 (web smoke), 09 (playtest), 15 (locks) |
| `scripts/tiled`, `floors`, `city`, `venice`, `art` | 16 (`chatgpt_kit.py` BRANCH in 00; `scripts/shared/` replaces their `src/` imports) |
| `package.json` scripts | 00 (`godot:*`), 18 (renamed; `dev`, `dev:greenzone`, `preview`, `android:install` mapped; `android:open`, `ios:sync`, `ios:open` dropped) |
| `vite.config.ts` | 00 (the watcher ignores `godot/`, `build/`), 18 (removed; vite stays for the tools) |
| the fixtures after the switch-over | 18 (frozen goldens; Godot-side recorders such as `record_config.gd`) |
| `scripts/gen-android-assets.mjs` | 17 |
| `scripts/pack_cast_atlas.py`, `recolor_environment_atlases.py` | kept; paths in 18 |
| legacy code-art generators (`paint_*.py`, `draw_world_art.py`, `export_gate_art.py`, `renderGateArt.mjs`) | frozen; removed or archived in 18 |
| Back button, immersive, keep screen on, QUIT, links, orientation / LANDSCAPE, safe area | 00 (presets), 02 (code), 06 (checked on the phone), 17 |
| app icons, splash, licences (Godot's, the font's OFL) | 00 (icon), 17 (adaptive, iOS, web, `LICENSES.txt`) |
| the Green Zone edition as its own app | 06 |
| iOS | 17 |
| web export, PWA, Pages, web save import | 00, 06, 17, 18 |
| saves (format, migrations) | 02 (settings, records), 07 (campaign) |
| the debug URLs and `window.__sv` | 02 (`Sv`, args), 03 (debug menu), 07 (PLAY SCENE), 09, 15 |

## 10. Risks

| Risk | Mitigation |
|---|---|
| Numbers drift: `Math.round` vs `round` (599 calls), int/int division, JS's `%`, 32-bit casts, `hypot`, `toFixed`, `Vector2` float32, `a \|\| 1`, number text (Godot's parser is not correctly rounded) | `JsMath` with JS's exact rules ported (D8); fixtures as `d:` bits, never parsed from decimal; number text ported call by call and checked against fixtures; `integer_division` warning as an error; the conventions lint; no `Vector2` in logic |
| Float noise: the platform's `sin`, `exp`, `pow` and the like differ from Chromium's by an ulp at times (and Node's from Chromium's); a value on a decision's boundary can flip the decision and shift the random stream after it | accepted (D8): fixtures compared within 4 ulps, traces within 1e-6 for continuous fields; `trace_diff` names the first discrete difference with the continuous difference before it; such a sub-level is recorded in `STATUS.md` and held to the playtest report's outcomes (tier 3), where its counts may differ and are listed for the owner; a difference beyond tolerance is a port bug |
| The TS reference drifts: the harness's Chromium is not pinned, and a browser update can move a `Math.*` result across a decision's boundary | phase 01 checks that the TS still reproduces `docs/baselines/` (`npm run lock -- check playtest save`), phases 09 and 14 again; if it does not, tier 3 compares with the live TS's reports, and `STATUS.md` lists the drift for the owner (section 6) |
| Sort order: JS sorts are stable, `sort_custom` is not; the painter's sort compares with a 1e-6 tolerance, not a strict order | `StableSort` (a stable merge sort) for every TS `.sort`: V8's order for a consistent comparator; near ties of the painter's sort may draw in another order in rare cases: visual only, accepted (D8) |
| A class used before its phase: GDScript will not parse it, the gate goes red | dependencies moved to the phase that needs them; six typed stubs (`FILES.md`, "Stubs"); step A of every phase checks |
| Fixtures go stale for no reason (a commit id inside, a shallow clone) or bloat git | no commit inside a compared fixture (`INDEX.json` only); binary or seeded fixtures over 1 MB |
| Two branches diverge: TS changes, art imports, a refused push | merge, never rebase or force; conflict rules; re-port of every changed TS file; one session at a time on `godot-port` |
| The tools still import the TS game when it is removed | phase 16 cuts every tool's `src/` import (`scripts/shared/`, `godot/data/tools.json`), checked by `grep`; vite stays for the tools |
| One `Math.random` stream: a missed or reordered draw shifts everything after it (579,561 draws in a playtest) | `SvRandom` with a draw counter in every trace line; every `Math.random` site ported in place (`grep` count checked per file); render code run headless at the TS cadence; traces name the first step that differs |
| Lambdas capture locals by value: 48 shared `let`s in the chapters stop updating silently | shared script state in a Dictionary or a RefCounted scope; stateful factories as Step classes; the skeleton and text dumps; a lint for assignments to captured locals |
| Text and layout drift on a bitmap font | the glyph atlas baked from the browser; `PixelText` ported; layout fixtures over viewport grids; no `Label` or themes |
| GDScript speed: the 96 x 72 city, BFS, wanderers, the autopilot, phones | profile in phases 04, 05 and 13; output-neutral speed-ups (packed arrays, caching); the transcendental functions run at native speed (Godot's built-ins, D8), which matters on phones; the owner's phone in every APK phase; a GDExtension only with a `DECISIONS.md` note |
| Visual differences (shaders, rasterised rings, blur) | side-by-side sheets, the owner's eye, fixes; Godot locks recorded after |
| Audio timing (the band's look-ahead loop, beat games, latency) | measure `AudioServer.get_output_latency()` on the phone; `AudioStreamPolyphonic` at mix boundaries; judging stays on game time; the owner's ear in phases 10-11 |
| Two sources of truth while the TS is the reference | the exported data and fixtures checked fresh in every phase (`godot:dump:check`); TS frozen in 16 |
| Toolchain downloads (1.8 GB per fresh container; GitHub API blocked; addon zips 403) | `setup.sh` verified by the spike (release downloads and `git clone` work); no addons; the environment setup script |
| A phase too big for a session | phases cut at 2-5k ported lines; six phases labelled "2 sessions" with a checkpoint; steps with commits; `STATUS.md` "where it stopped"; the same prompt again |
| Android installs: a different signing key makes Android refuse an update | one committed port key for every APK from every container (D10; no container has a key of its own); own app ids during the port; the final apps cannot replace the Capacitor apps in place (another key): uninstall those first (their saves are lost anyway, D11) |
| Web audio in Sample mode (no effects, no procedural audio) | the synth baked to WAV; the band page and beat games checked in the web export (phases 10, 11); plain players or Stream mode for the web if needed |
| Godot 4.8 is new (5 days) | pinned; 4.7.2 as the fallback; patch releases adopted by one session with all checks |
| iOS without a Mac | the export and the build on GitHub's macOS runner (phase 17), started by hand from `godot-port`; the container's iOS export tried and its result recorded |
| `.import` files written beside linked sources; Gradle daemons left running | art copied, never linked; the prebuilt Android template (no Gradle) unless a custom build is needed, then `gradlew --stop` |
| Headless pitfalls: a script error in `_init` hangs; import missing gives false passes; `--headless` draws nothing | every command in `timeout`; `quit(2)` first; `--import` before tests; screenshots under Xvfb only (`SETUP.md`, section 5) |
| The owner cannot read code | every APK phase sends an APK and what to try; screenshots side by side; `STATUS.md` in plain words |

## 11. Open questions for the owner (each has a default the sessions follow)

1. **Side-by-side apps during the port**: the Godot APKs install as "SV GODOT" and "SV GZ GODOT" next to the
   current apps. Default: yes; the switch-over gives them the real ids (the old app must then be uninstalled: it was
   signed with another key).
2. **Saves on the phone**: the Godot builds start a new game; the current apps keep their saves until removed.
   Default: accepted. (A save-code export/import would be new UI in both games; not planned.)
3. **Signing**: one debug keystore committed in the repository (`godot/keystores/port-debug.keystore`, password
   `android`, made by phase 00) signs every Godot APK, so each installs over the last. It is not a secret, but anyone with
   the repository could sign an app with it; for a store release a private key, kept out of the repository, takes its
   place. Default: the committed port key. (The Capacitor APKs you have were signed with a key that exists only in the
   container that built them, so the final Godot apps cannot update them in place either way.)
4. **The public Green Zone web test** (GitHub Pages): it stays the TypeScript one until the switch-over. Default:
   phase 17 prepares the Godot build (`scripts/godot/pages.sh`); phase 18 makes `pages-greenzone.yml` run it. Pages
   deploys only from the branches its `github-pages` environment allows: allow `godot-port` (Settings > Environments >
   github-pages > Deployment branches) or make it the default branch (question 7); phase 17 asks.
5. **The TypeScript game after the switch-over**: tagged `web-ts-final` (the code stays in git history) and
   removed from the branch. Default: yes.
6. **Debug APKs for arm64 phones only** (half the size). If an APK does not install on your phone, tell the session:
   it adds the 32-bit library. Default: arm64 only for debug, both for release.
7. **The default branch**: make `godot-port` the default on GitHub (optional, section 4).
8. **Godot's licence notice** (MIT): shipped as a file in the game; a visible credits line would be new UI. Default:
   the file only, unless you want a line in the GLOSSARY or OPTIONS (phase 17 asks).

## 12. What is not ported, and what does not change

Not ported (replaced, baked or dropped): the Capacitor shells (`android/`, `ios/`, plugins), Vite and
`index.html`, `window.__sv` (the `Sv` autoload and command-line arguments stand for it), PIXI-specific code (filter
destruction, `blur.ts`), the code-drawn placeholders (baked once; only the labelled building block is ported), the
legacy code-art generators (frozen), the `ownerRules` test (PIXI rules; replaced by the GDScript conventions test),
BLUEPRINT.md's rules 1 and 3 (PIXI; replaced by `godot/CLAUDE.md`; rule 2, "do not change behaviour", governs the
port), the reference art (`assets/main-characters-id-images`, the music `originals/`).

Not changed during the port: the story (`docs/STORY.md` stays canonical, text comes over verbatim), the sources
and ADAPTATION marks (`docs/STORY-SOURCES.md`), `SPEC.md`, every tuning number, every map, the art and its
pipeline for the owner, the save format and its version, the difficulty levels, the fights (non-lethal), the
autopilot's ability to win every sub-level, every level's action time of at least 150 s, sideways layouts,
English uppercase pixel text, offline play (no CDN), the rule that a new runtime dependency needs a
`DECISIONS.md` note. Known bugs in `docs/BACKLOG.md` are ported as they are (fixing them would break parity) and
fixed after the switch-over; anything a session would like to improve goes into `docs/BACKLOG.md`, section
"After the Godot switch-over", not into the port.
