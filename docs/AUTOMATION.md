# The automation contract

This names every part of the game (`godot/`) that the automation reaches at run time, so that a change that renames,
moves or hides one of them knows what breaks. The automation is the code under `godot/src/automation/` (the autoload
`Sv`, `Args`, `Runner` and its runners: `screens.gd` with `captures.gd`, `screens_page.gd` and the `screens_<area>.gd`
helpers, `smoke.gd` with `smoke_band.gd`, `smoke_fights.gd` and `smoke_games.gd`, `playtest.gd`, `trace.gd`, `speed.gd`,
`walk.gd`, `latency.gd`; the debug screens and stand-ins `debug_menu.gd`, `debug_list_scene.gd`, `debug_games.gd`,
`debug_gate.gd`, `story_ui_scene.gd`, `stage_walk_scene.gd`) and the shell and Node tools that run it and read what it
prints or writes (`scripts/godot/shot.sh`, `screens.sh`, `smoke.sh`, `playtest.sh`, `trace.sh`, `lock.mjs`, and the
readers of their files: `trace_diff.mjs`, `compare_playtest.mjs`, `compare_save.mjs`). It was written in port phase 15
as the twin of the TypeScript game's list, `docs/SCRIPT-CONTRACT.md`; that list and the TypeScript game's scripts named
below (`main.ts`, `scripts/playtest.mjs`, `story-smoke.mjs`, `screenshot.mjs`, `lockCaptures.mjs`...) are kept under the
tag `web-ts-final`. Where a row compares a name with the TypeScript game's, that is history: it says where the name came
from.

**The rule.** A change that renames, moves or hides a name listed here updates every file listed with it in the same
commit (and this document). Typed GDScript catches most of these at parse time (`npm run prepare` parses every script),
but not the names reached by text: `Runner.sv().call("art")`, `top().get("lines")`, `has_method("debug_skip")`, a kind
compared as a string, a dictionary key, an option a script passes, a line a script parses. Those fail at run time, often
quietly (a `get` of a missing member gives null, and a check may then pass with nothing tested).
`godot/tests/unit/test_automation_contract.gd` (`npm test -- automation_contract`) reads this document and fails naming
every class, member, Sv member, Args field, option, runner, kind, Storage key, event and path of sections 1 to 5 that
the game does not have; it proves itself on a sample with made-up names.

**Generated** at HEAD `69494cc` with phase 15's working tree (the screens and smoke helpers as they stood when step E
was written, then read again by its review), by reading every automation file and following every variable bound to a
game object (section 6). Counts: 16 Sv members, 43 options and Args members, 7 runners, 36 kinds, 203 classes in 208
rows with 783 members, 5 Storage keys, 9 events, 6 paths, 48 private members. File names without a folder are under
`godot/src/automation/` (scripts under `scripts/godot/`); `main_game.gd` and `main_green_zone.gd` are under
`godot/src/`. Lines a helper marks `# PROBE` (a temporary print while a recipe is being written) are left out. Moved
here from `docs/godot-port/` at the switch-over (port phase 18), its prose brought up to date and its tables as they
were (the test passed on them).

**Not covered:** `godot/tools/*.gd` (the sound bake, the tools-data export, the config recorder, the licences and the
importer's check) and `godot/tests/` reach the game too, but each fails on its own when a name goes; `web_smoke.mjs`
plays the web export through keys alone (no hook in the page: the title's and the DEBUG menu's row orders and F2 are all
it relies on). The game's texts and data the checks expect (menu rows found by their labels, sub-level ids, markers, the
order of steps in a scene, the mini-games each scene runs) are the TypeScript game's, which the port kept as they were
(its list: `docs/SCRIPT-CONTRACT.md`, section 15, under the tag), so they are not repeated here.

## 1. The bridge `Sv` (automation/sv.gd)

The autoload `Sv` (`project.godot`, `[autoload]`: `Sv="*res://src/automation/sv.gd"`) stands for the TypeScript game's
`window.__sv`. It has no `class_name` (it would clash with the autoload's name), and no script writes `Sv.`: Godot's
parse check (`--check-only -s`) knows no autoload names. Scripts reach the node with `Runner.sv()` (`/root/Sv`, typed
`Node`) and call its methods by name (`Runner.sv().call("art")`, `.get("story")`): every row here is reached by text.
The entries hand it the game with `Runner.attach_sv(game, args, flow, story)` once the first scene is on (main_game.gd;
main_green_zone.gd without a story), as the TypeScript game's main.ts assigned `window.__sv` after the boot. `Sv.story`
is untyped (`RefCounted`) because the Green Zone edition loads sv.gd and must name no story class: sv.gd calls
`StoryFlow`'s `story_ids` and `debug_play` by name (section 4, `StoryFlow`).

| Member | The TypeScript game's `window.__sv` | What it is | Read by |
|---|---|---|---|
| `args` | none (the page's own URL) | the run's options (`Args`), handed over by `attach`; null before | smoke.gd |
| `flow` | `__sv.flow` | the flow (`WalkFlow`: the full game's `Flow`, the edition's `GreenZoneFlow`); null until `attach` gives one | runner.gd |
| `story` | `__sv.flow.story` | the full game's `StoryFlow`, untyped (`RefCounted`: the edition, which has none, loads sv.gd too); its members are reached by name or after a cast to `StoryFlow` | playtest.gd, screens.gd, smoke.gd, trace.gd |
| `_game` | `__sv.game` (behind `game()`) | the Game, private: read through `game()`, `top()`, `step()` | none outside sv.gd |
| `attach()` | the assignment `window.__sv = {...}` at the end of main.ts's boot | hands over the game, the options, the flow and the story (`Runner.attach_sv`) | main_game.gd and main_green_zone.gd (through `Runner.attach_sv`), runner.gd, smoke.gd (`Runner.attach_sv` for its second pages) |
| `attached()` | the boot signal `window.__sv && window.__sv.top()` | whether `attach` ran | runner.gd |
| `game()` | `__sv.game` | the Game | smoke.gd |
| `scene()` | `__sv.scene()` | `game.scenes.top` when the run was opened at `--story=` (not under the trace and playtest runners), otherwise `current() ?? game.scenes.top` | screens.gd, screens_boards.gd, smoke.gd |
| `current()` | `__sv.flow.current` | the walk's `GameScene` (the flow's `current`; with no flow, the topmost `GameScene` on the stack), or null | none outside sv.gd |
| `face_toward()` | `__sv.faceToward(x, y)` | turns `current()`'s Zampano toward a grid point | screens.gd, screens_walk.gd, smoke.gd |
| `story_ids()` | `__sv.storyIds()` | the scripted sub-levels in story order (calls `StoryFlow.story_ids` by name); none in the edition | smoke.gd |
| `play_story()` | `__sv.flow.story.debugPlay(id)` (what `?story=` does) | the sub-level on a fresh attempt; the `StoryScene` on top, or null (calls `StoryFlow.debug_play` by name) | screens.gd, screens_page.gd |
| `top()` | `__sv.top()` | the scene on top of the stack (`SvScene`), or null | playtest.gd, speed.gd, trace.gd |
| `step()` | `__sv.step(n)` | `game.loop.step_now(n)`: n logic steps, then one render; `step(0)` only renders | playtest.gd, trace.gd |
| `art()` | `__sv.art()` | `{ bank, loadedZones, warnings }` (`EnvironmentArt.environment_diagnostics`) | screens_boards.gd, smoke.gd |
| `world()` | `__sv.world()` | `{ look, curved }`: the WORLD look of the visit and whether the topmost scene with a `world` was drawn curved | screens_walk.gd, smoke.gd |

## 2. Options, runners and the lines the scripts read

### 2.1 Options (`Args`, automation/args.gd)

The options of a run come from one query (`Args.parse()`: `JsLocation.search()`): on the web the page's own
(`?story=7.3`), elsewhere the user arguments after `--` written as one (`--story=7.3` is `story=7.3`; a bare `--auto`
is `auto=1`), read with URLSearchParams' rules (`JsUrl.search_param`). Every field is a String, "" when absent, except
the flags (`landscape`, `list`, `list_captures`, `greenzone`: set unless "0" or "false") and `size` (a `Vector2i`,
(0, 0) when absent). Renamed from the option: `--as` is `play_as` (`as` is a keyword), `--char` is `char_key` and
`--seed` is `seed_value` (Godot's global functions). The options with no field (the "(none)" rows) are read with
`args.param(name)` / `args.flag(name)` (or, for the playtest's, its `_flag(name, fallback)`). "Read by" lists the
game and automation files that read the field (`args.<field>`, or the option by its name: the screens recipes open a
page's address, a query as the TypeScript game's pages took it (`?story=7.3`), as a query of their own,
`ScreensPage._param(q, name)` (`JsUrl.search_param`), "a page's query" below); "Passed by" the scripts that write the
option on Godot's command line. Besides these, the scripts give Godot its own options: `--headless` (logic: smoke,
playtest, trace, `--list`, `--list-captures`) or `xvfb-run -a -s "-screen 0 1280x1024x24"` with `--rendering-driver opengl3`
(pixels: shot.sh, lock.mjs), and always `--path godot`, `--audio-driver Dummy`, `--fixed-fps 60`, with
`--resolution WxH` and `--log-file <file>` for the shots; the tests run `-s res://tests/run_tests.gd`.

| Field | Option | Read by | Passed by |
|---|---|---|---|
| `runner` | `--runner=<name>` | main_game.gd, main_green_zone.gd, runner.gd, sv.gd | shot.sh, screens.sh (`--list`), smoke.sh, playtest.sh, trace.sh, lock.mjs (`--list-captures`, `--capture`) |
| `scenario` | `--scenario=<id>` | runner.gd, screens.gd | shot.sh (screens.sh through it) |
| `out` | `--out=<path>` | playtest.gd, screens.gd, trace.gd | shot.sh, playtest.sh, trace.sh, lock.mjs |
| `seed_value` | `--seed=N` or `--seed=off` | playtest.gd, runner.gd, screens.gd, smoke.gd; SvRandom (`seed_from_args`, from `Runner.before_boot` and the runners' reseeds) | playtest.sh, smoke.sh, trace.sh; lock.mjs (`--seed=1`, through playtest.sh) |
| `story` | `--story=X.Y` (`UI`: DEBUG > STORY UI) | main_game.gd, runner.gd, smoke.gd, speed.gd, sv.gd, trace.gd; screens_page.gd (a page's query) | smoke.sh, trace.sh |
| `skip` | `--skip=game` | main_game.gd; screens_page.gd (a page's query) | trace.sh (`--greenzone` runs) |
| `auto` | `--auto` or `--auto=1` | main_game.gd, screens_story.gd (`Args.from_search` of a page's query), smoke.gd | smoke.sh, trace.sh |
| `skill` | `--skill=0.7` | main_game.gd (`args.param("skill")`) | playtest.sh, smoke.sh, trace.sh; lock.mjs (through playtest.sh) |
| `ending` | `--ending=knight\|alpha` | main_game.gd, playtest.gd | playtest.sh, smoke.sh, trace.sh; lock.mjs (through playtest.sh) |
| `choice` | `--choice=first\|last\|random` | main_game.gd, playtest.gd | playtest.sh, smoke.sh, trace.sh; lock.mjs (through playtest.sh) |
| `play_as` | `--as=sbrimbrulon\|bagnaskiz` | main_game.gd, screens.gd; screens_page.gd (a page's query) | none (by hand) |
| `art` | `--art=new\|current` | screens.gd, screens_boards.gd, screens_page.gd; EnvironmentArt (`chosen_art_bank`: the query itself, at boot) | shot.sh, screens.sh |
| `world` | `--world=flat\|curved\|globe` | screens.gd, screens_page.gd; Settings (`world_look_for`: the query itself) | none (by hand: the walk runner's `--world=curved`) |
| `difficulty` | `--difficulty=squire\|knight\|crusader` | playtest.gd, screens.gd, screens_page.gd; Settings (`difficulty_for`: the query itself) | playtest.sh, trace.sh |
| `debug` | `--debug=sprites` | main_game.gd; screens_page.gd (a page's query) | none (by hand) |
| `char_key` | `--char=<key>` | main_game.gd (`args.param("char")`); screens_page.gd (a page's query) | none (by hand) |
| `level` | `--level=N` | screens.gd; main_game.gd (`args.param("level")`); screens_page.gd (a page's query) | none (by hand) |
| `edition` | `--edition=greenzone` | Edition (`is_greenzone`: the command line itself) | shot.sh, screens.sh (the `edition-` scenarios), smoke.sh |
| `group` | `--group=<g>[,<g>...]` | runner.gd, smoke.gd | smoke.sh |
| `stage` | `--stage=<key>` | walk.gd | none (by hand: the walk runner) |
| `steps` | `--steps=N` | speed.gd, trace.gd, walk.gd | trace.sh (the walk and speed runners by hand) |
| `inputs` | `--inputs=<json>` | trace.gd | trace.sh |
| `greenzone` | `--greenzone` | trace.gd | trace.sh |
| `landscape` | `--landscape` | screens.gd, screens_walk.gd | shot.sh, screens.sh |
| `list` | `--list` | screens.gd | screens.sh |
| `capture` | `--capture=<id>` | runner.gd, screens.gd | lock.mjs |
| `list_captures` | `--list-captures` | screens.gd | lock.mjs |
| `size` | `--size=WxH` | runner.gd, screens.gd; Game (`window_override`, through `Runner.before_boot`) | shot.sh (always: 400x860, 860x400 sideways), screens.sh, lock.mjs (400x860) |
| `search` | the whole query | none | none |
| `errors` | what could not be read (`--size=big`): the run fails on it | runner.gd | none |
| `parse()` | the run's options from `JsLocation.search()` | main.gd | none |
| `from_search()` | the options a query holds | screens_story.gd, smoke.gd; godot/tests | none |
| `param()` | URLSearchParams.get: the options with no field | main_game.gd, playtest.gd, smoke.gd, speed.gd, trace.gd | none |
| `text()` | an option's text, "" when absent | args.gd | none |
| `flag()` | a flag (set unless "0" or "false") | smoke.gd; args.gd | none |
| `parse_size()` | "WxH" as a size | args.gd | none |
| (none) | `--sub-levels` | smoke.gd (`args.flag`) | smoke.sh (the name `all` and the default run) |
| (none) | `--max=420` | playtest.gd (`_flag`), smoke.gd, speed.gd, trace.gd (`args.param`) | playtest.sh, smoke.sh, trace.sh |
| (none) | `--from=1.1` | playtest.gd (`_flag`) | playtest.sh |
| (none) | `--to=X.Y` | playtest.gd (`_flag`) | playtest.sh |
| (none) | `--save=<file.json>` | playtest.gd (`_flag`) | playtest.sh; lock.mjs (through playtest.sh) |
| (none) | `--action-min=150` | playtest.gd (`_flag`) | playtest.sh |
| (none) | `--presses=N` | latency.gd (`JsUrl.search_param` on the query) | none (by hand) |

### 2.2 Runners (`Runner.RUNNERS`, automation/runner.gd)

`--runner=<name>` picks a runner (a `Runner` subclass loaded by its path from `Runner.RUNNERS`). Before the boot
(`Runner.before_boot`, from main.gd) every runner gets its own storage, emptied (`user://automation/<runner>/storage/`),
the seeded random stream (`--seed`, 1 by default), the window `--size` stands for, a touch screen and a locked audio
engine; after the boot (`Runner.start`) the game's real-time loop is stopped (only the runner's steps move the game;
the run fails if the boot ran a step), every error logged from the boot on is counted, the runner's `run()` is awaited,
the result line is printed (`runner <what>: ok|FAILED ...`, section 2.3) and the tree quits with the exit code.

| Runner | File, class | Options | Output | Exit codes | Started by |
|---|---|---|---|---|---|
| `latency` | latency.gd, `LatencyRunner` | `--presses=N` | the press-to-sound measures, `latency: ...` lines | 0; 1 | by hand |
| `playtest` | playtest.gd, `PlaytestRunner` | `--skill`, `--ending`, `--choice`, `--difficulty`, `--seed`, `--from`, `--to`, `--max`, `--action-min`, `--out`, `--save` | progress lines `<n> done · <sub> <time>s <step>`; the report (stdout, and `--out`) in the TypeScript game's playtest format (scripts/playtest.mjs's); `--save`: the saved data as JSON | 0; 1 (a sub-level not finished, a page error, no ending without `--to`, any error logged) | playtest.sh; lock.mjs (through playtest.sh) |
| `screens` | screens.gd, `ScreensRunner` (+ captures.gd, screens_page.gd, screens_<area>.gd) | `--scenario`, `--out`, `--capture`, `--list`, `--list-captures`, `--size`, `--landscape`, `--art`, `--edition`, `--seed` | PNGs (`--out`: a .png or a folder); `shot ...` lines; with `--list`: `scenario <id>` and `group <name>` lines; with `--list-captures`: `capture <id> <shot>...` lines | 0; 1; 3 (no renderer: headless) | shot.sh, screens.sh (`--list`), lock.mjs |
| `smoke` | smoke.gd, `Smoke` (+ smoke_band.gd, smoke_fights.gd, smoke_games.gd) | `--group`, `--story`, `--sub-levels`, `--auto`, `--skill`, `--ending`, `--choice`, `--seed`, `--max`, `--edition` | `smoke <group>` / `smoke <group>: ok\|FAILED`, `smoke <id>`, `smoke sub-levels: ...`, the checks' `  ok` / `  FAIL` lines | 0; 1 | smoke.sh |
| `speed` | speed.gd, `SpeedRunner` (extends `TraceRunner`) | `--story`, `--auto`, `--skill`, `--ending`, `--choice`, `--difficulty`, `--seed`, `--max`, `--steps` | `speed ...` lines: logic, frame and whole-frame times | 0; 1 | by hand |
| `trace` | trace.gd, `TraceRunner` | `--greenzone` with `--skip=game`, or `--story` with `--auto=1` (and `--skill`, `--ending`, `--choice`, `--difficulty`, `--seed`, `--max`); `--inputs`, `--steps`, `--out` | the JSONL trace (`--out`: one line per step, the fields trace_diff.mjs compares); `trace: <run>, N steps -> <out> (N draws)` | 0; 1 | trace.sh |
| `walk` | walk.gd, `WalkRunner` | `--stage`, `--steps`, `--art`, `--world`, `--size` | `walk <stage>: ...` and its measures | 0; 1 | by hand |

### 2.3 The lines and files the scripts read

| Line or file | Printed or written by | Read by |
|---|---|---|
| `scenario <id>` | `ScreensRunner.run` (`--list`), one per `SCENARIOS` key | screens.sh (`sed -n 's/^scenario //p'`) |
| `group <name>` | `ScreensRunner.run` (`--list`), one per `TS_SCENARIOS` key | screens.sh (`sed -n 's/^group //p'`) |
| `capture <id> <shot> <shot>...` | `ScreensRunner.run` (`--list-captures`), one per `LockCaptures.CAPTURES` entry | lock.mjs (`/^capture (\S+)((?: \S+)+)$/`) |
| `shot <name> <W>x<H> -> <path>[ (error N)] (draws N[; the lock's N[: DIFFERENT]])` | `ScreensRunner.shot` | lock.mjs (`/^shot (\S+) \d+x\d+ -> .*\(draws (\d+)/`: the shot's draws); shot.sh (prints it) |
| `runner <what>: ok\|FAILED (exit N; E errors, W warnings logged, I environment messages ignored)` | `Runner.start` (`<what>`: the runner, then the scenario, `capture <id>`, the group, the story) | trace.sh (`grep -E "^runner "`, its last); shot.sh and lock.mjs (on a failure) |
| `FAIL <message>` | `Runner._run`, once per failed check after the run | lock.mjs (a failed capture's tail: `/^(FAIL \|error logged: \|screens: \|runner )/`) |
| `  ok   <check>`, `  FAIL <check>` | `Runner.check`, `Runner.fail` | shot.sh (prints them) |
| `error logged: <text>`, `... and N more errors` | `Runner.start` (the errors counted from the boot) | shot.sh, lock.mjs |
| `screens: <message>` | `ScreensRunner`'s failures and notes | shot.sh, lock.mjs |
| `OpenGL API <version> ... Using Device: <name>` | Godot itself, at the start of a run with a renderer | lock.mjs (renderer.txt: a check on another renderer says so) |
| `ERROR`, `SCRIPT ERROR`, `USER ERROR`, `USER SCRIPT ERROR` (and 3 lines after) | Godot's log (`--log-file`) | shot.sh (on a failure); trace.sh (`grep -E "error\|ERROR\|runner"`) |
| the playtest report: `Page errors`, `not finished`, `Ending reached`, its tables | `PlaytestRunner` (`build_report`: the TypeScript game's scripts/playtest.mjs format, number for number) | lock.mjs (prints the lines matching `/Page errors\|not finished\|Ending reached\|Error\|error logged/`, compares the file byte for byte with docs/baselines/playtest-<id>.md); compare_playtest.mjs (the same format) |
| the saved data (`--save`): every storage item under the TypeScript game's localStorage key `supervillained:<name>`, `JSON.stringify(data, null, 2)` and a line break | `PlaytestRunner.saved_data`, `pretty` | lock.mjs (byte for byte with docs/baselines/save-<id>.json); compare_save.mjs |
| the trace (`--out`, JSONL): `step`, `scene`, `draws`, `kind`, `gx`, `gy`, `time`, then the walk's or the story's fields (`facing`, `playerState`, ..., `sub`, `meters`, `flags`, `metrics`, `minis`, `finished`, `walk`) | `TraceRunner.line` | trace_diff.mjs (against an earlier trace, `npm run trace -- ... --against=<jsonl>`: `d:` fields within 1e-6, the rest exactly) |
| the trace's input file (`--inputs`): `[{step, override: null or {x, y, run, guard}, trigger, pushTap}]` | scripts/godot/inputs/*.json, or a file written by hand | `TraceRunner._apply` |
| the PNGs: `<out>/<shot>.png` (a capture's), `docs/screens/<id>.png`, `docs/screens/[landscape/][WxH/][art-new/]<shot>.png`, `environments/<bank>/<label>.png`, `exits/`, `exits-new/` | `ScreensRunner.shot` (`out_path`, `group_dir`) | lock.mjs (hashes); the owner's eye |
| exit codes: 0 every check passed; 1 a check failed or an error was logged; 2 no result (the runner's watchdog, `WATCHDOG_SECONDS`); 3 refused (a screenshot headless); 124 the shell's `timeout` | `Runner.start`, the scripts' `timeout` | every script (shot.sh, screens.sh, smoke.sh, playtest.sh, trace.sh, lock.mjs) |

## 3. Kinds

Every scene, step and mini-game has `kind: String`, the class name (the TypeScript game's for the ported ones, where its
scripts read `constructor.name`; `CLAUDE.md`, "The Godot rules", rule 13). The automation compares them as strings
(`top_kind() == "TitleScene"`, `until_kind(...)`, `skip_to("WalkStep")`, `sc.current.kind == "ResumeStep"`, lists of
kinds), so a kind that changes (a class renamed, a subclass that forgets to set it) fails only at run time. "Set in" is
where the game (or the automation, for its own scenes and steps) sets the kind (`kind = "X"` in `_init`, or the
`var kind` default: `"Object"` for the steps the TypeScript game made as object literals, `"MiniGame"` for the base);
"Compared in" the automation files that write it. The trace writes the running step's kind (`"Object"`, `"ResumeStep"`,
null) as the TypeScript game's trace did.

### 3.1 Scenes (`SvScene.kind`, `Runner.top_kind()`)

| Kind | Set in (godot/src/) | Compared in |
|---|---|---|
| `BookScene` | ui/screens/story/book_scene.gd | smoke_band.gd |
| `BriefingScene` | ui/screens/briefing_scene.gd | screens.gd, smoke.gd |
| `ConfirmScene` | ui/screens/confirm_scene.gd | smoke.gd |
| `ControlsScene` | ui/screens/controls_scene.gd | screens.gd, smoke.gd |
| `CouchScene` | ui/screens/couch_scene.gd | screens.gd, smoke.gd |
| `DebugListScene` | automation/debug_list_scene.gd | smoke_games.gd |
| `DebugMenuScene` | automation/debug_menu.gd | screens.gd, smoke.gd |
| `GameOverScene` | ui/screens/game_over_scene.gd | screens.gd, smoke.gd |
| `GameScene` | core/flow/green_zone/green_zone_scene.gd | screens.gd, smoke.gd, trace.gd |
| `GlossaryScene` | ui/screens/glossary_scene.gd | screens.gd, smoke.gd |
| `GoodbyeScene` | ui/screens/goodbye_scene.gd | smoke.gd |
| `LevelEndScene` | ui/screens/level_end_scene.gd | screens.gd, screens_walk.gd, smoke.gd |
| `OptionsScene` | ui/screens/options_scene.gd | screens.gd, smoke.gd |
| `PauseScene` | ui/screens/pause_scene.gd | screens.gd, smoke.gd |
| `SpriteViewerScene` | ui/screens/sprite_viewer_scene.gd | screens.gd |
| `StageWalkScene` | automation/stage_walk_scene.gd | screens.gd |
| `StoryCardScene` | ui/screens/story/story_card_scene.gd | screens.gd, screens_story.gd, smoke.gd |
| `StoryChapterScene` | ui/screens/story/story_chapter_scene.gd | smoke.gd, smoke_band.gd |
| `StoryMenuScene` | ui/screens/story/story_menu_scene.gd | smoke.gd |
| `StoryPauseScene` | ui/screens/story/story_pause_scene.gd | smoke.gd, smoke_band.gd |
| `StoryScene` | story/engine/story_scene.gd | screens.gd, smoke.gd, sv.gd |
| `SupervillainedScene` | ui/screens/supervillained_scene.gd | screens.gd, screens_story.gd, screens_walk.gd, smoke.gd |
| `TitleScene` | ui/screens/title/title_scene.gd | screens.gd, screens_page.gd, screens_walk.gd, smoke.gd |

### 3.2 Steps (`Step.kind`: the running step, `StoryScene.current`)

| Kind | Set in (godot/src/) | Compared in |
|---|---|---|
| `AskStep` | story/steps/dialogue.gd | screens.gd, screens_menus.gd, screens_story.gd, smoke.gd |
| `CardStep` | story/steps/card.gd | screens.gd, screens_story.gd, smoke.gd |
| `MiniGameStep` | story/minigames/mini_game.gd | screens.gd, screens_boards.gd, smoke.gd |
| `ResumeStep` | story/engine/step.gd | playtest.gd, screens.gd, screens_fights.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, trace.gd |
| `SayStep` | story/steps/dialogue.gd | screens.gd, screens_fights.gd, screens_story.gd |
| `WalkStep` | story/walk/walk_step.gd | playtest.gd, screens.gd, screens_fights.gd, screens_story.gd, screens_walk.gd, smoke.gd, smoke_band.gd, trace.gd |

### 3.3 Mini-games (`MiniGame.kind`: `MiniGame.MiniGameStep.game`)

| Kind | Set in (godot/src/) | Compared in |
|---|---|---|
| `BoatGame` | story/minigames/action.gd | smoke_games.gd |
| `BridgeGame` | story/minigames/bridge.gd | screens_boards.gd, smoke.gd, smoke_games.gd |
| `LaddersGame` | story/minigames/action.gd | smoke_games.gd |
| `LetterGame` | story/minigames/words.gd | smoke.gd |
| `RhythmGame` | story/minigames/rhythm.gd | smoke.gd, smoke_games.gd |
| `RumourGame` | story/minigames/words.gd | smoke.gd |
| `TugGame` | story/minigames/action.gd | smoke_games.gd |

## 4. Members read or written, class by class

Every member of a game class (outside `godot/src/automation/`) that an automation file reads, writes, calls or
connects to, found by following every variable bound to a game object through its declared type: a variable,
parameter, `for` variable or member typed `X`, a cast `as X`, a method's return type, `X.new()`, a static `X.m`.
A member reached through a variable typed as another class is listed under that class (`var s: StoryScene` and
`s.kind`: `StoryScene`, `kind`, though `SvScene` declares it); a member an automation class uses from its game base
(`DebugMenuScene` reading `game` and `root`, which `Overlay` declares) is listed under that base. The members reached by text (`get("x")`, `set`,
`call("x")`, `has_method("x")`, `"x" in`, `Callable(obj, "x")`) are placed by hand under the classes the automation
means there (`top().get("lines")` on Level End and the story's cards: `LevelEndScene.lines`, `StoryCardScene.lines`).
Members a game class inherits from Godot (`visible`, `position`, `modulate`, `queue_free()`, `get_children()`...)
are not listed: no game change renames them. `new()` marks a class the automation makes. Private members (a leading
underscore) are listed here and again in section 5 with the reason. "Files" are the automation files that use one of
the row's members or name its class (a type, a cast, an `is`: a renamed class breaks them at parse time).

### 4.1 The app, input, scenes and the stage (main_game.gd, core/app, core/input, core/scene, core/stage, core/math, core/render, core/util)

| Class | Members | Files |
|---|---|---|
| `Camera` | `set_view()`, `view_rect()` | smoke_fights.gd, stage_walk_scene.gd |
| `Camera.TopReach` | `new()` | stage_walk_scene.gd |
| `Depth.Rect` | `h`, `w`, `x`, `y` | screens.gd, smoke.gd, smoke_fights.gd |
| `Display` | `touch_override` | runner.gd |
| `Display.SvViewport` | `css_height`, `css_left`, `css_top`, `css_width`, `height`, `scale`, `width` | screens_boards.gd, screens_page.gd, screens_walk.gd, smoke.gd |
| `Edition` | `is_greenzone()` | screens.gd, screens_boards.gd, smoke.gd |
| `Emitter` | `on()` | smoke.gd |
| `Game` | `audio`, `back_requested`, `difficulty`, `_frame()`, `height`, `input`, `landscape`, `logical_view`, `loop`, `resize()`, `scenes`, `set_difficulty()`, `set_world_look()`, `settings`, `_step()`, `time`, `to_logical()`, `transition`, `update_settings()`, `view`, `width`, `window_blur`, `window_override`, `window_size()`, `world_curve()`, `world_look` | debug_games.gd, debug_gate.gd, debug_list_scene.gd, debug_menu.gd, latency.gd, runner.gd, screens.gd, screens_boards.gd, screens_fights.gd, screens_menus.gd, screens_page.gd, screens_walk.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, smoke_games.gd, speed.gd, stage_walk_scene.gd, story_ui_scene.gd, sv.gd, trace.gd, walk.gd |
| `InputTypes.GestureEvent` | `kind`, `seq`, `x`, `y` | screens_fights.gd |
| `InputTypes.JoystickState` | `active`, `base_x`, `base_y`, `knob_x`, `knob_y` | smoke.gd, walk.gd |
| `InputTypes.Tap` | (by name only: a type, a cast, an is-check) | latency.gd |
| `InputTypes.VirtualButton` | `enabled`, `r`, `x`, `y` | screens_fights.gd, smoke.gd |
| `InputTypes.Zone` | `h`, `new()`, `w`, `x`, `y` | screens_fights.gd, smoke.gd |
| `KeyboardDevice` | `code_of()`, `_CODES`, `keys`, `new()`, `on_key()`, `vector()` | screens_page.gd, smoke.gd |
| `Loop.FixedStep` | `step` | smoke_fights.gd |
| `Loop.GameLoop` | `_fixed`, `_render`, `start()`, `step_now()`, `stop()`, `_update` | latency.gd, runner.gd, smoke.gd, smoke_fights.gd, sv.gd |
| `MainGame` | `autopilot_policy()`, `boot()` | screens_page.gd, screens_story.gd, smoke.gd |
| `MainGreenZone` | `boot()` | smoke.gd |
| `Native` | `quit_app()` | debug_menu.gd |
| `PixelText` | `content`, `new()`, `set_origin()`, `text_width` | debug_list_scene.gd, debug_menu.gd, runner.gd, screens.gd, smoke.gd, smoke_games.gd, stage_walk_scene.gd |
| `PointerDevice` | `on_pointer_down()`, `on_pointer_move()`, `on_pointer_up()` | smoke.gd |
| `ScreenTransition` | `busy`, `play()` | debug_menu.gd, screens_walk.gd, smoke.gd, smoke_games.gd |
| `SvInput` | `buttons`, `consume()`, `consume_presses()`, `gesture_zone`, `handle_event()`, `joystick`, `joystick_enabled`, `joystick_zone`, `last_gesture`, `left_handed`, `move`, `move_analog`, `override`, `_pointer`, `push_tap()`, `run_held`, `trigger()`, `using_touch`, `release_all()`, `clear_pending()` | debug_list_scene.gd, debug_menu.gd, latency.gd, runner.gd, screens.gd, screens_fights.gd, screens_page.gd, screens_walk.gd, smoke.gd, smoke_fights.gd, stage_walk_scene.gd, trace.gd, walk.gd |
| `SvInput.Override` | `guard`, `new()`, `run`, `x`, `y` | screens.gd, screens_walk.gd, smoke.gd, trace.gd |
| `SvProjection` | `dir_from_grid_vector()`, `DIRS8`, `grid_to_screen()` | smoke.gd, smoke_band.gd, sv.gd |
| `SvProjection.Vec2` | `new()`, `x`, `y` | debug_games.gd, debug_gate.gd, screens.gd, screens_boards.gd, screens_fights.gd, screens_page.gd, screens_story.gd, screens_walk.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, stage_walk_scene.gd, story_ui_scene.gd, walk.gd |
| `SvScene` | `kind`, `root` | debug_gate.gd, debug_menu.gd, latency.gd, playtest.gd, runner.gd, screens.gd, screens_boards.gd, screens_fights.gd, screens_page.gd, screens_story.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, smoke_games.gd, speed.gd, stage_walk_scene.gd, sv.gd, trace.gd |
| `SvScene.SceneManager` | `all`, `pop()`, `push()`, `remove()`, `replace_all()`, `top` | debug_games.gd, debug_gate.gd, debug_list_scene.gd, debug_menu.gd, latency.gd, runner.gd, screens.gd, screens_page.gd, smoke.gd, smoke_games.gd, stage_walk_scene.gd, story_ui_scene.gd, sv.gd, walk.gd |
| `World` | `begin_step()`, `camera`, `curve`, `destroy()`, `end_step()`, `entities`, `level`, `map`, `new()`, `player`, `render()`, `root`, `snap_camera()`, `teleport()` | screens.gd, screens_boards.gd, screens_fights.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, stage_walk_scene.gd, sv.gd, trace.gd, walk.gd |
| `World.WorldOptions` | `apron`, `buildings`, `curve`, `floor_design`, `forest`, `new()`, `player_skin`, `top_reach` | stage_walk_scene.gd |
| `WorldCurve` | `on` | smoke.gd, sv.gd, walk.gd |

### 4.2 The flows and the Green Zone walk's scene (core/flow)

| Class | Members | Files |
|---|---|---|
| `Flow` | `current`, `open_debug()`, `play()`, `play_green_zone()`, `skip_scene()`, `story`, `to_title()` | debug_gate.gd, debug_menu.gd, screens.gd, screens_menus.gd, smoke.gd, smoke_band.gd, smoke_fights.gd |
| `GameFx` | `voices` | screens.gd |
| `GameScene` | `active`, `ambush`, `controls`, `debug_state()`, `events`, `fx`, `hud`, `level_def`, `map`, `player`, `rules`, `shout`, `teleport()`, `threats`, `world` | runner.gd, screens.gd, screens_boards.gd, screens_walk.gd, smoke.gd, sv.gd, trace.gd |
| `StoryCards` | `ending_card()`, `professor_card()` | smoke.gd |
| `StoryFlow` | `autopilot`, `continue_game()`, `debug_play()`, `debug_reset()`, `debug_skip_current()`, `new_game()`, `_open_book()`, `open_menu()`, `play_as`, `play_log`, `_replaying`, `_show_ending()`, `start_sub()`, `state`, `story_ids()`, `STORY_UI_ID` | debug_menu.gd, playtest.gd, screens.gd, screens_menus.gd, screens_page.gd, screens_story.gd, screens_walk.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, sv.gd, trace.gd |
| `WalkFlow` | `back()`, `close_over_title()`, `current`, `glitch()`, `play()`, `play_with_briefing()`, `quit_to_title()`, `restart()`, `to_title()` | debug_menu.gd, runner.gd, screens.gd, screens_boards.gd, screens_page.gd, screens_story.gd, screens_walk.gd, smoke.gd, sv.gd |

### 4.3 Art, audio, settings and saves (core/assets, core/audio, core/state)

| Class | Members | Files |
|---|---|---|
| `AnimationTiming` | `animation_duration()` | smoke.gd |
| `AudioEngine` | `add_music()`, `add_sounds()`, `bus_values()`, `current_track()`, `is_ready()`, `locked`, `loop()`, `music_position()`, `new()`, `play()`, `play_track()`, `_process()`, `set_track()`, `sound_names()`, `start_music()`, `stop_all_loops()`, `stop_loop()`, `stop_music()`, `track_names()`, `wants_music()` | debug_menu.gd, latency.gd, runner.gd, screens_menus.gd, screens_walk.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, smoke_games.gd |
| `AudioEngine.BusGains` | `master`, `music`, `sfx` | smoke.gd |
| `AudioEngine.MusicPosition` | `seconds`, `track` | smoke.gd |
| `AudioEngine.Voice` | `player`, `started` | smoke.gd |
| `BandSounds` | `BAND_SOUNDS` | debug_menu.gd, smoke_band.gd |
| `BeatSounds` | `BEAT_SOUNDS` | debug_menu.gd, smoke_band.gd |
| `Build` | `BOOT_CHARACTERS`, `build_building_textures()`, `build_global_textures()`, `build_level_textures()`, `built_buildings`, `built_characters`, `built_palette`, `ensure_characters()`, `_gen_keys()`, `palette_key()`, `STORY_PROPS`, `STORY_TILES` | debug_menu.gd, smoke.gd, stage_walk_scene.gd |
| `Build.BootArt` | `characters`, `from_data()`, `new()`, `story_strips` | smoke.gd |
| `CampaignSave` | `date_now()`, `KEY`, `load_campaign()`, `V1_BACKUP_KEY` | screens_menus.gd, screens_page.gd, screens_story.gd, screens_walk.gd, smoke.gd, smoke_band.gd, smoke_games.gd |
| `EnvironmentArt` | `chosen_art_bank()`, `environment_art_bank()`, `environment_diagnostics()`, `environment_terrain()`, `floor_design_for_map()`, `palette_for_chapter()`, `preload_environment_art()`, `wanted_art_bank()` | debug_menu.gd, screens.gd, screens_boards.gd, screens_page.gd, smoke.gd, speed.gd, stage_walk_scene.gd, sv.gd, walk.gd |
| `Manifest` | `BAND_STRIP_KEYS`, `CHARACTERS`, `PLAY_AS`, `RUN_ICON`, `sprite_name()`, `SPRITES`, `texture_name()`, `TILE_VARIANTS` | debug_menu.gd, screens_page.gd, smoke.gd |
| `Manifest.AnimDef` | `frames` | smoke.gd |
| `Manifest.CharacterDef` | `anims` | smoke.gd |
| `Manifest.SpriteDef` | `file`, `variants` | smoke.gd |
| `NativeCast` | `HUMAN_CAST_KEYS` | screens.gd |
| `Settings` | `controls`, `difficulty`, `landscape`, `load_settings()`, `music`, `muted`, `new_art`, `next_difficulty()`, `next_level()`, `next_text_speed()`, `next_world_look()`, `sounds`, `text_speed`, `world` | debug_menu.gd, latency.gd, screens_boards.gd, screens_fights.gd, screens_page.gd, smoke.gd, smoke_band.gd, smoke_fights.gd |
| `Settings.ControlSettings` | `hand`, `run` | screens_fights.gd, smoke.gd |
| `Storage` | `dir`, `get_value()`, `path_of()`, `remove()`, `set_value()` | playtest.gd, runner.gd, screens_boards.gd, screens_fights.gd, screens_menus.gd, screens_page.gd, screens_story.gd, screens_walk.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, smoke_games.gd, trace.gd |
| `StoryMusic` | `STORY_MUSIC_FILES` | debug_menu.gd, smoke_band.gd |
| `TerrainArt` | `TERRAIN_ARTWORK_FRAMES` | smoke.gd |
| `Textures` | `textures` | playtest.gd, smoke.gd, speed.gd, walk.gd |
| `Textures.Tex` | (by name only: a type, a cast, an is-check) | smoke.gd |
| `Textures.TextureRegistry` | `get_tex()`, `has()`, `map`, `missing()` | playtest.gd, smoke.gd, speed.gd, walk.gd |

### 4.4 Mini-games (story/minigames, ui/minigames, systems/story)

| Class | Members | Files |
|---|---|---|
| `ActionGames.BoatGame` | `new()` | debug_games.gd |
| `ActionGames.LaddersGame` | `new()` | debug_games.gd |
| `ActionGames.TugGame` | `new()` | debug_games.gd |
| `BridgeGame` | `cfg`, `new()`, `s` | debug_games.gd, screens.gd, screens_boards.gd, smoke.gd |
| `ButtonList.ListButton` | `h`, `id`, `w`, `x`, `y` | screens.gd, screens_boards.gd, smoke.gd |
| `ButtonPicker` | `cursor` | smoke.gd, smoke_games.gd |
| `ButtonPicker.KeyCursor` | `current()` | smoke.gd, smoke_games.gd |
| `FlyingBridge` | `nearest_opening()`, `tip_at()` | screens.gd |
| `FlyingBridge.BridgeState` | `axe`, `axe_t`, `cross_t`, `crossed`, `lock`, `misses`, `needle`, `phase`, `t`, `tears` | screens.gd, screens_boards.gd, smoke.gd |
| `FlyingBridge.Tip` | `lift`, `x` | screens.gd |
| `MiniGame` | `hides_stage`, `kind`, `root`, `time` | debug_games.gd, screens.gd, screens_boards.gd, smoke.gd, smoke_games.gd |
| `MiniGame.MiniGameStep` | `banner`, `choice`, `game` | screens.gd, screens_boards.gd, smoke.gd, smoke_games.gd |
| `ResultBanner` | `line`, `rect`, `sub_text`, `tone` | smoke.gd, smoke_games.gd |
| `RetryChoice` | `buttons`, `live`, `picker` | screens.gd, screens_boards.gd, smoke.gd, smoke_games.gd |
| `RhythmGame` | `parade()`, `PARADE_RHYTHM`, `rowing()` | debug_games.gd, smoke_games.gd |
| `WordGames.LetterGame` | `picks` | smoke.gd |
| `WordGames.RumourGame` | `placed` | screens_boards.gd, smoke.gd |
| `WordGames.WordGame` | `buttons`, `guard_t`, `picker` | screens.gd, screens_boards.gd, smoke.gd |

### 4.5 The story engine, steps, walks and the band (story)

| Class | Members | Files |
|---|---|---|
| `Autopilot` | `DEFAULT_POLICY` | playtest.gd |
| `Autopilot.PilotPolicy` | `new()`, `seed_value`, `skill` | playtest.gd, smoke.gd |
| `BandThing` | `cue`, `gx`, `gy`, `kind`, `lowered`, `_struck` | smoke_band.gd |
| `Combat` | `_def`, `foes`, `health`, `on_knocked_down`, `pickup_spots`, `pile_spots`, `routed`, `_snapshots`, `toll_stores`, `tolls_taken` | screens_fights.gd, smoke_fights.gd |
| `Combat.Snapshot` | `actor`, `at` | smoke_fights.gd |
| `Combat.TollStores` | `spare` | smoke_fights.gd |
| `DialogueSteps.AskStep` | `_speaker`, `_t`, `_views` | screens.gd, smoke.gd |
| `DialogueSteps.SayStep` | `_speaker`, `_text` | screens.gd |
| `HeadGearSteps` | `put_on_head_gear()`, `take_off_head_gear()` | story_ui_scene.gd |
| `S` | `ask()`, `call_fn()`, `card()`, `carry()`, `drop_carried()`, `fx()`, `mini()`, `objective()`, `prof()`, `say()`, `stage()`, `wait()` | debug_games.gd, story_ui_scene.gd |
| `Step` | `kind` | debug_games.gd, playtest.gd, screens.gd, screens_boards.gd, screens_fights.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, smoke_games.gd, story_ui_scene.gd, trace.gd |
| `Step.ResumeStep` | `inner` | playtest.gd, screens.gd, screens_fights.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, trace.gd |
| `StoryHooks` | `new()` | debug_games.gd, story_ui_scene.gd |
| `StoryScene` | `action_mode`, `actor()`, `actors`, `add_actor()`, `apply()`, `bleach`, `cards`, `chapter`, `controls`, `controls_wanted`, `current`, `debug_skip()`, `debug_state()`, `dialogue`, `fog`, `game_layer`, `hud`, `kind`, `knighted`, `map_key`, `marker()`, `metrics`, `new()`, `_notices`, `player`, `popups`, `set_stage()`, `showcase`, `stage_layer`, `state`, `sub`, `time`, `visor`, `visor_style`, `world` | debug_games.gd, debug_menu.gd, playtest.gd, screens.gd, screens_boards.gd, screens_fights.gd, screens_page.gd, screens_story.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, smoke_games.gd, speed.gd, story_ui_scene.gd, sv.gd, trace.gd |
| `StoryStage` | `apron_fill()` | stage_walk_scene.gd |
| `WalkStep` | `_combat`, `_def`, `_goal`, `_need`, `_pickups`, `w` | screens_fights.gd, smoke_band.gd, smoke_fights.gd, trace.gd |
| `WalkStep.WalkState` | `collected`, `nerve`, `thirst`, `time` | smoke_fights.gd, trace.gd |

### 4.6 Rules and entities: the Green Zone, fights, the world, the campaign (systems, entities)

| Class | Members | Files |
|---|---|---|
| `Actor` | `animator`, `arrived`, `behavior`, `foe`, `gx`, `gy`, `label`, `set_grid_position()` | screens_fights.gd, smoke.gd, smoke_band.gd, smoke_fights.gd |
| `Ambush` | `band`, `director`, `holds_attack`, `skip()` | screens.gd, screens_walk.gd, smoke.gd, trace.gd |
| `Ambush.Member` | `actor`, `entry` | smoke.gd |
| `AmbushDirector` | `cut_by`, `phase` | screens_walk.gd, smoke.gd, trace.gd |
| `AmbushEntry.Entry` | `offscreen` | smoke.gd |
| `Buildings` | `building_texture()`, `BUILDINGS` | smoke.gd |
| `CampaignBand` | `BAND_IDS` | debug_menu.gd |
| `CampaignRules` | `ending()`, `is_complete()`, `mark_complete()`, `new_campaign()` | debug_games.gd, debug_menu.gd, screens.gd, smoke.gd, smoke_band.gd, story_ui_scene.gd |
| `CarriedLabel` | (by name only: a type, a cast, an is-check) | screens.gd |
| `CombatRules.Foe` | `cooldown`, `hp`, `routed`, `rush`, `stun`, `toll`, `trick`, `windup` | screens_fights.gd, smoke_fights.gd |
| `Critters.Bagnaskiz` | `active`, `gx`, `gy`, `hits`, `state` | screens.gd, screens_walk.gd, smoke.gd, trace.gd |
| `Critters.Ball` | `gx`, `gy` | screens_walk.gd |
| `CutOff.Lane` | `from`, `to` | screens_fights.gd |
| `CutOff.Rush` | `lane`, `phase`, `t` | screens_fights.gd, smoke_fights.gd |
| `DirtyTrick.Trick` | `left`, `phase`, `spot`, `t`, `target` | screens_fights.gd, smoke_fights.gd |
| `Entity` | `gx`, `gy` | screens.gd, screens_boards.gd, smoke_band.gd, smoke_fights.gd |
| `Entity.CharacterAnimator` | `anim`, `key`, `speed` | screens_fights.gd, smoke_fights.gd |
| `GameMap` | `circle_blocked()`, `clean()`, `dirt`, `exit`, `exit_distance`, `ground_at()`, `health()`, `height`, `index()`, `is_walkable()`, `progress_at()`, `props`, `stamp_dirt()`, `start_tile`, `width` | screens.gd, screens_boards.gd, screens_fights.gd, screens_walk.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, trace.gd |
| `GameMap.MapProp` | `kind`, `x`, `y` | screens.gd, screens_walk.gd |
| `HeadGear` | `kind`, `worn` | screens.gd |
| `Items.PoopPile` | `gx`, `gy` | smoke.gd |
| `Items.Treat` | `gx`, `gy` | screens.gd, screens_walk.gd |
| `Level` | `load_level()`, `parse_ascii_map()` | stage_walk_scene.gd |
| `Level.LevelData` | `markers` | screens_boards.gd, stage_walk_scene.gd |
| `Level.TilePoint` | `i`, `j` | screens.gd, screens_walk.gd |
| `Needs.Bladder` | `charges` | trace.gd |
| `Needs.Digestion` | `warning` | screens.gd, screens_walk.gd |
| `Needs.Energy` | `exhausted`, `fraction`, `refill()`, `value` | smoke.gd, stage_walk_scene.gd |
| `Needs.Hunger` | `value` | screens.gd, screens_walk.gd, smoke.gd, trace.gd |
| `Popups` | `_live`, `root` | screens.gd, smoke_band.gd, smoke_fights.gd |
| `Popups.PopupEntry` | `key`, `text`, `x` | smoke_band.gd, smoke_fights.gd |
| `PropEntity` | `kind` | screens_boards.gd, smoke_fights.gd |
| `Rules` | `bladder`, `digestion`, `hunger`, `lose_life()`, `poops`, `stars`, `state`, `stats`, `treats` | screens.gd, screens_walk.gd, smoke.gd, trace.gd |
| `Scoring.LevelStats` | `coins`, `entries()`, `poops`, `time` | screens.gd, screens_walk.gd, smoke.gd, trace.gd |
| `ThreatLogic.AttackDirector` | `state` | smoke.gd, trace.gd |
| `Threats` | `_ball_timer`, `balls`, `_cat_timer`, `cats`, `director`, `pug` | screens.gd, screens_walk.gd, smoke.gd, trace.gd |
| `Toll.TollState` | `phase`, `stand`, `t`, `target` | screens_fights.gd, smoke_fights.gd |
| `Zampano` | `animator`, `can_run`, `controllable`, `energy`, `face()`, `facing`, `gx`, `gy`, `invulnerable`, `moving`, `running`, `set_grid_position()`, `set_intent()`, `speed_mul`, `start_action()`, `state`, `update_movement()` | screens.gd, screens_boards.gd, screens_fights.gd, screens_story.gd, screens_walk.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, stage_walk_scene.gd, sv.gd, trace.gd, walk.gd |

### 4.7 Screens, menus, the HUD, the touch controls and the story's UI (ui)

| Class | Members | Files |
|---|---|---|
| `BandPad` | `_anim`, `h`, `pos_x`, `pos_y`, `w` | smoke_band.gd |
| `BandPage` | `_drummer`, `_pads`, `_play`, `_player`, `_press()`, `prev_button` | screens_story.gd, smoke_band.gd |
| `BandPage.PaperButton` | `h`, `pos_x`, `pos_y`, `w` | smoke_band.gd |
| `BookScene` | `band`, `band_tab`, `new()`, `on_band`, `spreads`, `_turn()` | debug_menu.gd, screens_story.gd, smoke_band.gd |
| `BriefingScene` | `hint`, `prompt` | smoke.gd |
| `CardLayer` | `_shown`, `tap` | screens.gd |
| `ConfirmScene` | `menu`, `new()`, `text` | debug_menu.gd, runner.gd, smoke.gd |
| `ControlsScene` | `help`, `menu`, `new()` | debug_menu.gd, runner.gd, smoke.gd |
| `DialogueBox` | `_choice_list`, `_full`, `typing` | screens.gd, screens_story.gd |
| `DialogueBox.ChoiceButton` | `locked` | screens.gd |
| `Format` | `level_label()` | smoke.gd |
| `GameOverScene` | `menu` | runner.gd |
| `GlossaryScene` | `page_index` | smoke.gd |
| `GoodbyeScene` | `new()` | debug_menu.gd |
| `Hud` | `_radar`, `root` | smoke.gd |
| `LevelEndScene` | `lines`, `menu` | runner.gd, smoke.gd |
| `LoopPlayer` | `current`, `is_on()`, `playing` | smoke_band.gd |
| `Menu` | `COLUMN_GAP`, `height_within()`, `item()`, `layout()`, `MIN_GAP`, `new()`, `refresh_labels()`, `root`, `row_rect()`, `rows`, `selected`, `update()`, `width_within()` | debug_list_scene.gd, debug_menu.gd, runner.gd, screens.gd, screens_menus.gd, smoke.gd |
| `Menu.MenuItem` | `action`, `label` | debug_list_scene.gd, debug_menu.gd, screens_menus.gd, smoke.gd |
| `NoticeStack` | `items` | screens.gd, smoke_fights.gd |
| `NoticeStack.Notice` | `_text`, `words` | screens.gd, smoke_fights.gd |
| `OptionsLayout` | `options_place()` | debug_menu.gd |
| `OptionsLayout.OptionsPlace` | `heading_y`, `room`, `top` | debug_menu.gd |
| `OptionsScene` | `menu`, `new()`, `world_label()` | debug_menu.gd, runner.gd, smoke.gd |
| `Overlay` | `big()`, `game`, `h`, `kind`, `root`, `time`, `update()`, `w` | debug_list_scene.gd, debug_menu.gd, smoke_games.gd |
| `PauseScene` | `menu` | runner.gd |
| `PickList` | `buttons` | screens.gd |
| `Radar` | `_center` | smoke.gd |
| `Retro` | `C` | debug_list_scene.gd, debug_menu.gd, story_ui_scene.gd |
| `Shout` | `active`, `word_scale` | smoke.gd |
| `Showcase` | `alpha`, `show_sprite()` | screens.gd, story_ui_scene.gd |
| `SpriteViewerScene` | `key`, `new()`, `on_back` | debug_menu.gd, screens.gd, screens_page.gd, smoke.gd |
| `StoryCardScene` | `bg_color`, `lines` | smoke.gd |
| `StoryHud` | `_objective_shown` | screens.gd |
| `StoryPauseScene` | `menu` | runner.gd |
| `SvMenuButton` | `item`, `text` | runner.gd, screens_menus.gd, smoke.gd |
| `TitleLogo` | `title` | debug_gate.gd |
| `TitleScene` | `actions`, `_footer_x`, `_footer_y`, `lives_counter`, `logo`, `menu`, `tag`, `w` | debug_gate.gd, runner.gd, screens.gd, screens_menus.gd, smoke.gd |
| `TouchControls` | `configure()`, `new()`, `root`, `_run_btn`, `set_action_mode()`, `set_enabled()`, `set_energy()`, `set_layout()`, `update()` | smoke.gd, stage_walk_scene.gd |
| `TouchLayout` | `ghost_joystick_at()`, `green_zone_touch_layout()`, `story_touch_layout()` | stage_walk_scene.gd, walk.gd |
| `TouchLayout.Layout` | `buttons`, `view` | stage_walk_scene.gd |

### 4.8 Content: chapters, maps, levels (content)

| Class | Members | Files |
|---|---|---|
| `CampaignTypes.ChapterDef` | `cast`, `intro`, `music`, `new()`, `number`, `professor`, `sub_levels`, `theme`, `title` | debug_games.gd, debug_menu.gd, smoke_games.gd, story_ui_scene.gd |
| `CampaignTypes.SubLevelDef` | `id`, `new()`, `title` | debug_games.gd, debug_menu.gd, smoke.gd, smoke_games.gd, story_ui_scene.gd, trace.gd |
| `Chapters` | `CHAPTERS`, `find_sub_level()` | debug_menu.gd |
| `Levels` | `LEVEL_1` | debug_menu.gd, stage_walk_scene.gd |
| `StoryMaps` | `APRON_BY_THEME`, `CITY_PLAN`, `MAP_KEYS`, `STORY_MAPS`, `THEMES` | debug_games.gd, smoke.gd, stage_walk_scene.gd, walk.gd |
| `StoryMaps.StoryMap` | `apron`, `base`, `buildings`, `rows`, `theme` | stage_walk_scene.gd |
| `Titles` | `CHAPTER_TITLES` | debug_games.gd |

### 4.9 JS semantics and the config (port, config)

| Class | Members | Files |
|---|---|---|
| `Config.AUDIO` | `LEVEL_CLICK_DELAY` | debug_menu.gd |
| `Config.C` | `cyan`, `green`, `orange`, `pink`, `white`, `yellow` | debug_list_scene.gd, debug_menu.gd, smoke_band.gd, story_ui_scene.gd |
| `Config.CAMERA` | `LANDSCAPE_STORY_TOP_REACH`, `STORY_TOP_REACH` | stage_walk_scene.gd |
| `Config.INPUT` | `JOYSTICK_RADIUS`, `STICK_RUN_AT` | smoke.gd, walk.gd |
| `Config.LOOP` | `MAX_STEPS`, `STEP` | screens_boards.gd, speed.gd |
| `Config.STORY` | `CHOICE_GUARD`, `SMOKE` | screens.gd, story_ui_scene.gd |
| `Config.STORY.BAND` | `KNOCK_GAPS`, `KNOCK_RATES` | smoke_band.gd |
| `Config.STORY.COST` | `SPEAK_UP` | story_ui_scene.gd |
| `Config.STORY.HEAD_GEAR.LIFT` | `TIME` | story_ui_scene.gd |
| `Config.STORY.SHOWCASE` | `SECONDS` | story_ui_scene.gd |
| `Config.STORY.VISOR` | `DOWN_RATE`, `MAX`, `UP_RATE` | story_ui_scene.gd |
| `Config.TITLE` | `PUBLISHER_URL` | screens_menus.gd |
| `JsData` | `load()` | smoke.gd |
| `JsJson` | `failed()`, `number_text()`, `parse()`, `string_to_number()`, `stringify()` | playtest.gd, screens.gd, screens_boards.gd, screens_fights.gd, screens_menus.gd, screens_story.gd, screens_walk.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, smoke_games.gd, speed.gd, trace.gd |
| `JsLocation` | `override`, `search()` | args.gd, latency.gd, smoke.gd |
| `JsMath` | `cos()`, `hypot()`, `max()`, `min()`, `round()`, `sin()`, `SQRT2`, `to_fixed()`, `u32()` | debug_list_scene.gd, debug_menu.gd, playtest.gd, screens.gd, screens_boards.gd, screens_fights.gd, screens_page.gd, screens_walk.gd, smoke.gd, smoke_band.gd, smoke_fights.gd, story_ui_scene.gd, walk.gd |
| `JsNumber` | `bits()`, `parse_decimal()`, `to_str()` | runner.gd, screens.gd, screens_boards.gd, screens_fights.gd, smoke.gd, smoke_fights.gd, smoke_games.gd, speed.gd, trace.gd, walk.gd |
| `JsUrl` | `search_param()` | args.gd, latency.gd, screens_page.gd |
| `StableSort` | `sort()` | playtest.gd, screens.gd, screens_boards.gd, screens_walk.gd, smoke.gd, smoke_fights.gd, walk.gd |
| `SvGraphics` | `instructions` | smoke_games.gd |
| `SvRandom` | `_a`, `draws`, `seed_from_args()`, `_seeded` | playtest.gd, runner.gd, screens.gd, smoke.gd, speed.gd, trace.gd |

### 4.10 Game base classes the automation extends (the members its classes override)

The automation's own scenes, steps, hooks and audio stand-ins extend game classes and override these methods: the game calls them (the scene stack calls `update()`, the story calls `on_finished()`), so renaming one leaves the automation's override uncalled, with no error. The members those classes use from their game base (`game`, `root`, `kind`...) are in the tables above, under the base.

| Class | Members | Files |
|---|---|---|
| `AudioEngine` | `play()` | smoke.gd, smoke_band.gd, smoke_fights.gd |
| `Overlay` | `back()`, `layout()`, `update()` | debug_list_scene.gd, debug_menu.gd |
| `Step` | `start()`, `update()` | story_ui_scene.gd |
| `StoryHooks` | `on_finished()`, `on_menu()` | debug_games.gd, story_ui_scene.gd |
| `SvScene` | `back()`, `enter()`, `exit()`, `render()`, `resize()`, `update()` | latency.gd, stage_walk_scene.gd |

### 4.11 Keys read from the dictionaries the game returns (documentation only: not checked by the test)

A member typed `Dictionary` or `Variant` (or `Array[Dictionary]`) whose keys the automation reads by name (`d["sub"]`, `d.get("phase")`): the keys are the TypeScript game's field names (camelCase where it wrote them so), and a renamed key reads as null with no error. `X.f()` is a method's result, `X.v` a member's value, `.k` a key's value read further, `[]` an array's entries. The analysis follows a dictionary through variables typed `Dictionary` or `Variant`, and by hand through the automation's helpers that hand it on (`Smoke._saved()`, `PlaytestRunner.build_report`'s log, `SmokeBand._band_now()`); the dictionaries the automation builds itself (a check's state, `SmokeFights`' fight states) are not listed.

- `Actor.behavior`: `kind` (smoke.gd)
- `BridgeGame.cfg`: `BITE_X`, `CREST`, `CROSS_EACH`, `OPENINGS`, `SWELL_RATE`, `SWING`, `SWING_RATE` (screens_boards.gd, smoke.gd)
- `CampaignRules.new_campaign()`: `band`, `book`, `flags`, `meters` (debug_menu.gd, screens.gd)
- `CampaignRules.new_campaign().book`: `marvels`, `values` (screens.gd)
- `CardLayer._shown`: `big` (screens.gd)
- `Chapters.find_sub_level()`: `chapter`, `index` (debug_menu.gd)
- `Combat._def`: `leash` (smoke_fights.gd)
- `DialogueSteps.AskStep._views[]`: `label`, `locked` (screens.gd)
- `GameScene.debug_state()`: `ambush`, `attack`, `balls`, `bandPoops`, `cats`, `ownPoops`, `player`, `pug`, `stats` (screens.gd, screens_walk.gd, smoke.gd)
- `GameScene.debug_state().player`: `state` (screens_walk.gd)
- `GameScene.debug_state().stats`: `marks`, `score`, `time` (screens_walk.gd)
- `GameScene.level_def`: `number` (screens_boards.gd)
- `JsData.load("res://data/green_zone_edition.json")`: `EDITION_BOOT` (smoke.gd)
- `JsData.load("res://data/levels/level1.json")`: `LEVEL_1` (smoke.gd)
- `JsData.load("res://data/levels/level1.json").LEVEL_1`: `palette` (smoke.gd)
- `JsData.load("res://data/themes.json")`: `THEMES` (smoke.gd)
- `JsData.load()`: `buildings`, `key` (smoke.gd)
- `KeyboardDevice.keys`: `KeyK`, `ShiftLeft`, `ShiftRight` (smoke.gd)
- `Levels.LEVEL_1`: `number`, `palette` (debug_menu.gd, stage_walk_scene.gd)
- `RhythmGame.PARADE_RHYTHM`: `lost` (smoke_games.gd)
- `Storage.get_value("settings")`: `difficulty`, `landscape`, `music`, `muted`, `newArt`, `sounds`, `textSpeed`, `volume`, `world` (smoke.gd)
- `Storage.get_value(CampaignSave.KEY)`: `abilities`, `band`, `book`, `completed`, `flags`, `meters`, `playTime`, `version` (screens_menus.gd, smoke.gd, smoke_band.gd)
- `Storage.get_value(CampaignSave.KEY).band`: `found`, `radiator` (smoke_band.gd)
- `Storage.get_value(CampaignSave.KEY).book`: `items` (screens_menus.gd)
- `Storage.get_value(CampaignSave.V1_BACKUP_KEY)`: `version` (screens_menus.gd)
- `StoryFlow.play_log[]`: `ending`, `forage`, `greenZone`, `id`, `meters`, `metrics`, `skipped`, `time` (playtest.gd, smoke.gd)
- `StoryFlow.play_log[].forage`: `kit`, `poops`, `shooed`, `treats` (playtest.gd)
- `StoryFlow.play_log[].meters`: `grace`, `sentiment`, `standing`, `supervillained` (playtest.gd)
- `StoryFlow.play_log[].metrics`: `caught`, `miniTime`, `minis`, `nerveBroken`, `ran`, `restarts`, `walkTime` (playtest.gd: the report's columns)
- `StoryFlow.state`: `band`, `completed`, `flags`, `meters` (smoke.gd, smoke_band.gd)
- `StoryFlow.state.meters`: `sentiment` (smoke.gd)
- `StoryMaps.CITY_PLAN`: `CITY_SPOTS` (debug_games.gd)
- `StoryScene.debug_state()`: `band`, `finished`, `forage`, `kit`, `metrics`, `player`, `step`, `sub`, `time` (playtest.gd, screens.gd, screens_boards.gd, screens_page.gd, screens_story.gd, smoke.gd, smoke_band.gd, speed.gd, trace.gd)
- `StoryScene.debug_state().band`: `found`, `radiator` (smoke_band.gd)
- `StoryScene.debug_state().forage`: `kit` (smoke_band.gd)
- `StoryScene.debug_state().metrics`: `choices`, `minis` (screens_boards.gd, smoke.gd)
- `StoryScene.debug_state().player`: `gx`, `gy` (screens_page.gd)
- `StoryScene.metrics`: `caught`, `minis`, `miniTime`, `nerveBroken`, `ran`, `restarts`, `walkTime` (screens.gd, smoke_games.gd, trace.gd)
- `StoryScene.state`: `abilities`, `book`, `coins`, `completed`, `flags`, `meters` (screens.gd, smoke.gd, smoke_fights.gd, smoke_games.gd, trace.gd)
- `StoryScene.state.meters`: `sentiment` (screens.gd, smoke_games.gd)
- `Sv.art()`: `bank`, `loadedZones`, `warnings` (screens_boards.gd, smoke.gd)
- `Sv.world()`: `curved`, `look` (screens_walk.gd, smoke.gd)
- `SvInput.buttons`: `bark`, `menu`, `run`, `switch` (screens_fights.gd, smoke.gd)
- `TitleScene.actions`: `couch`, `glossary`, `new_game`, `options`, `publisher` (screens.gd, screens_menus.gd, smoke.gd)
- `WalkStep._def`: `objective` (smoke_band.gd)

### 4.12 Storage keys (reached by text)

The saves are one JSON file per key under `Storage.dir` (the TypeScript game's localStorage items `supervillained:<key>`). The
automation writes and reads these keys by their text (or through the game's constant): a renamed key reads as null,
with no error. Besides them, `PlaytestRunner.saved_data` (`--save`) writes every file under `Storage.dir` as
`supervillained:<name>`, and `Smoke` copies the folder for its second pages (`_files_of`, `_put_files`). The test checks
that some file under `godot/src/` outside `automation/` still holds each key's text on a line with `Storage.` or a
`KEY` constant.

| Key | Written and read in the game (godot/src/) | Files |
|---|---|---|
| `coins` | core/state/records.gd (`Records`: the coins) | screens_walk.gd |
| `records` | core/state/records.gd (`Records`: the Green Zone bests, `{ level1: { score, stars, time } }`) | screens_menus.gd, screens_walk.gd, smoke.gd |
| `settings` | core/state/settings.gd (`Settings.load_settings`, `save_settings`; its keys in 4.11) | smoke.gd |
| `story` | core/state/campaign_save.gd (`CampaignSave.KEY`; its keys in 4.11) | screens_menus.gd, screens_story.gd, screens_walk.gd, smoke.gd, smoke_band.gd, smoke_games.gd |
| `story-v1-backup` | core/state/campaign_save.gd (`CampaignSave.V1_BACKUP_KEY`, the version-1 save kept aside) | screens_menus.gd |

### 4.13 Events the automation listens to (reached by text)

The Green Zone walk's events go through the scene's `Emitter` (`GameScene.events`, `Emitter.on(name, handler)`) by
name, with Dictionary payloads holding the TypeScript game's keys (systems/green_zone/events.gd documents them): a renamed event
is never heard, with no error, and the check counting it fails or passes on nothing. The test checks that some file
under `godot/src/` outside `automation/` still emits each (`emit("<name>"`).

| Event | Emitted in (godot/src/), payload keys read | Files |
|---|---|---|
| `ambushBark` | systems/green_zone/ambush.gd | smoke.gd |
| `ambushLeave` | systems/green_zone/ambush.gd | smoke.gd |
| `ambushNow` | systems/green_zone/ambush.gd; `text` | smoke.gd |
| `ambushScare` | systems/green_zone/ambush.gd | smoke.gd |
| `ambushVoice` | systems/green_zone/ambush.gd; `text` | smoke.gd |
| `bandFlinch` | systems/green_zone/ambush.gd | smoke.gd |
| `bark` | systems/green_zone/threats.gd | smoke.gd |
| `barkHit` | systems/green_zone/threats.gd | smoke.gd |
| `bump` | systems/green_zone/threats.gd | smoke.gd |

### 4.14 Files the automation loads by path (reached by text)

A path is checked only when it is loaded (a moved file fails at run time, or a folder read empty passes on nothing).
The runners' own scripts (`Runner.RUNNERS`, `ScreensRunner`'s helpers) are the automation's. The test checks that each
path exists (a file, or a folder for a path ending in `/`).

| Path | What it is | Files |
|---|---|---|
| `res://data/green_zone_edition.json` | the edition's data (`EDITION_BOOT`), dumped during the port from the TypeScript game's src/greenZoneEdition.ts | smoke.gd |
| `res://data/levels/level1.json` | the Green Zone level (`LEVEL_1`: its `palette`) | smoke.gd |
| `res://data/maps/` | every story map's JSON (`key`, `buildings`), read in file order for the `textures` group | smoke.gd |
| `res://data/themes.json` | the stages' palettes (`THEMES`) | smoke.gd |
| `res://src/main_game.gd` | the full game's entry, loaded by path and booted by name (`MainGame.boot`), as main.gd does | smoke.gd |
| `res://src/main_green_zone.gd` | the edition's entry (`MainGreenZone.boot`), the same way | smoke.gd |

## 5. Private members the automation reaches

Each of these is a member the class keeps to itself (a leading underscore: the TypeScript game's `private` or
`protected`, or a Godot-only helper), reached by the automation because the TypeScript game's script reached its twin
there (its list, `docs/SCRIPT-CONTRACT.md`, section 17, is under the tag `web-ts-final`), or because no public member
says what a check needs. The scripts the "Why" column names (story-smoke.mjs, screenshot.mjs, lockCaptures.mjs) are the
TypeScript game's. A refactor that renames or folds one breaks the file listed without any public API changing.

| Class | Member | Files | Why |
|---|---|---|---|
| `AudioEngine` | `_process()` | smoke.gd | the buses' gains move in the engine's `_process` on real time, which the runner's steps do not run: the `menus` check gives it the 700 ms it waited |
| `BandPad` | `_anim` | smoke_band.gd | whether a pad still plays its strike (the band page's pads, `window.__bandPage` in story-smoke.mjs) |
| `BandPage` | `_drummer` | smoke_band.gd | whether the drummer still plays (as `_anim`) |
| `BandPage` | `_pads` | smoke_band.gd | the pads, tapped at their rectangles as the TypeScript game's story-smoke.mjs tapped its page's |
| `BandPage` | `_play` | screens_story.gd, smoke_band.gd | PLAY, tapped at its rectangle or pressed as the TypeScript game's scripts pressed it |
| `BandPage` | `_player` | smoke_band.gd | the loop player, read past its page (`window.__bandPage`'s player in story-smoke.mjs) |
| `BandPage` | `_press()` | screens_story.gd | presses PLAY as screenshot.mjs's `band` scenario pressed it |
| `BandThing` | `_struck` | smoke_band.gd | the radiator's shake after a strike (`struck` in screenshot.mjs) |
| `BookScene` | `_turn()` | debug_menu.gd, screens_story.gd | DEBUG > BAND and the `band` scenario open the Book on its band spread: no public way to turn to a spread |
| `Build` | `_gen_keys()` | smoke.gd | the `textures` group lists every texture the boot builds, the generated keys as the build iterates them |
| `CardLayer` | `_shown` | screens.gd | the card shown and whether it is big (`cards.shown?.big`): the STORY UI moments' check (its twin on the TypeScript game, during the port, read the private twin) |
| `Combat` | `_def` | smoke_fights.gd | the fight's leash (`def.leash`): story-smoke.mjs read the private twin |
| `Combat` | `_snapshots` | smoke_fights.gd | where the foe stood as the fight started (`cb.snapshots`): story-smoke.mjs read the private twin |
| `DialogueBox` | `_choice_list` | screens.gd | the choice wheel's buttons (`d.choiceList.buttons`): the STORY UI moments' check (its twin on the TypeScript game, during the port, read the private twin) |
| `DialogueBox` | `_full` | screens.gd, screens_story.gd | the whole line being typed (`d.full`): the STORY UI moments' check (its twin on the TypeScript game, during the port, read the private twin) |
| `DialogueSteps.AskStep` | `_speaker` | screens.gd | the running step's speaker (`cur?.speaker`): the STORY UI moments' check (its twin on the TypeScript game, during the port, read the private twin) |
| `DialogueSteps.AskStep` | `_t` | smoke.gd | the question's own clock (`__sv.top().current?.t`): story-smoke.mjs read the private twin |
| `DialogueSteps.AskStep` | `_views` | screens.gd | the choices offered (`cur.views`): the STORY UI moments' check (its twin on the TypeScript game, during the port, read the private twin) |
| `DialogueSteps.SayStep` | `_speaker` | screens.gd | the line's speaker (`cur.speaker`): the STORY UI moments' check (its twin on the TypeScript game, during the port, read the private twin) |
| `DialogueSteps.SayStep` | `_text` | screens.gd | the line's own text (`cur.text`): the STORY UI moments' check (its twin on the TypeScript game, during the port, read the private twin) |
| `Game` | `_frame()` | speed.gd | the speed runner times one frame as the loop calls it |
| `Game` | `_step()` | speed.gd | the speed runner times one logic step as the loop calls it |
| `Hud` | `_radar` | smoke.gd | the radar, for its centre (`hud.radar.center`): story-smoke.mjs read the private twin |
| `KeyboardDevice` | `_CODES` | screens_page.gd | the page's keys: a KeyboardEvent code back to Godot's key, so a recipe presses keys as the TypeScript game's page did |
| `Loop.GameLoop` | `_fixed` | smoke_fights.gd | the toll checks step the game through the loop's own callbacks, polling after each logic step (`__sv.step(n)` with a check between steps) |
| `Loop.GameLoop` | `_render` | smoke_fights.gd | as `_fixed`: the one render after the steps |
| `Loop.GameLoop` | `_update` | smoke_fights.gd | as `_fixed`: one logic step |
| `NoticeStack.Notice` | `_text` | screens.gd | whether a notice shows in full (its text and alpha): the STORY UI moments' check (its twin on the TypeScript game, during the port, read the private twin) |
| `Popups` | `_live` | smoke_band.gd, smoke_fights.gd | the words on screen (the popups still alive), which no public member lists |
| `Radar` | `_center` | smoke.gd | where the radar is (`hud.radar.center`): story-smoke.mjs read the private twin |
| `StoryFlow` | `_open_book()` | screens_story.gd | the TypeScript game's scripts called the private `openBook()` (`window.__sv.flow.story.openBook()` in screenshot.mjs) |
| `StoryFlow` | `_replaying` | smoke_band.gd | the band's replay of a finished 8.2: the check sets the flag StoryFlow keeps for a replayed sub-level before `debug_play` |
| `StoryFlow` | `_show_ending()` | screens.gd, screens_menus.gd | the TypeScript game's scripts called the private `showEnding()` |
| `StoryHud` | `_objective_shown` | screens.gd | whether the objective notice shows (`objectiveShown`): the STORY UI moments' check (its twin on the TypeScript game, during the port, read the private twin) |
| `StoryScene` | `_notices` | screens.gd, smoke_fights.gd | the scene's notice stack (`notices`): story-smoke.mjs read the private twin, and so did the STORY UI moments' twin on the TypeScript game, during the port |
| `SvInput` | `_pointer` | smoke.gd | touches handed straight to the game's pointer handlers, as the canvas hands them |
| `SvRandom` | `_a` | smoke.gd | a second page of the same run saves and puts back the random stream's state |
| `SvRandom` | `_seeded` | smoke.gd | as `_a` |
| `Threats` | `_ball_timer` | screens.gd, screens_walk.gd | the recipe sets it to 0 as the TypeScript game's scripts wrote `threats.ballTimer = 0` (screenshot.mjs, lockCaptures.mjs) |
| `Threats` | `_cat_timer` | screens.gd, screens_walk.gd | the recipe sets it to 0 as the TypeScript game's scripts wrote `threats.catTimer = 0` (screenshot.mjs, lockCaptures.mjs) |
| `TitleScene` | `_footer_x` | screens_menus.gd | the footer's place, tapped (`__sv.top().footer.x` in screenshot.mjs) |
| `TitleScene` | `_footer_y` | screens_menus.gd | as `_footer_x` |
| `TouchControls` | `_run_btn` | smoke.gd | whether the RUN button shows (`controls.runBtn`): story-smoke.mjs read the private twin |
| `WalkStep` | `_combat` | screens_fights.gd, smoke_fights.gd | the walk's fight (`combat`; WalkStep was module-private in the TypeScript game): story-smoke.mjs read the private twin |
| `WalkStep` | `_def` | smoke_band.gd | the walk's objective (`c.def.objective`): story-smoke.mjs read the private twin |
| `WalkStep` | `_goal` | smoke_band.gd | the walk's goal (`c.goal`): story-smoke.mjs read the private twin |
| `WalkStep` | `_need` | smoke_fights.gd | the walk's need (`c.need`): story-smoke.mjs read the private twin |
| `WalkStep` | `_pickups` | smoke_fights.gd | the pickups left (`c.pickups`): story-smoke.mjs read the private twin |

## 6. How to regenerate

Regenerate this list before a change that renames or moves names the automation reaches, and after a phase adds
automation. The steps, from the repository root:

1. **Sv (section 1).** Its members: `grep -nE '^(static )?(var|func) ' godot/src/automation/sv.gd`. Its readers:
   `grep -rnE 'Runner\.sv\(\)|bridge\.(call|get)\(|sv\(\)\.(call|get)\(' godot/src/automation godot/src/main*.gd`.
2. **Options and runners (section 2).** The fields: `grep -nE '^var ' godot/src/automation/args.gd`; who reads them:
   `grep -rnoE '\b(p_)?args\.[a-z_]+' godot/src`; the options with no field:
   `grep -rnE '(param|text|flag|_flag|search_param)\(.*"[a-z-]+"' godot/src`; who passes them:
   `grep -rnoE -- '--[a-z-]+(=|\b)' scripts/godot/*.sh scripts/godot/lock.mjs`. The runners:
   `grep -n -A12 'const RUNNERS' godot/src/automation/runner.gd`. The lines the scripts parse:
   `grep -nE 'grep|sed -n|exec\(|matchAll|/\^' scripts/godot/*.sh scripts/godot/lock.mjs`, and the prints they match:
   `grep -rnE 'print(err)?\("(shot|scenario|group|capture|runner|FAIL|error logged|screens:|trace:)' godot/src/automation`.
3. **Kinds (section 3).** Set: `grep -rnE '^\s*(var |self\.)?kind( *: *String)? *= *"' godot/src`; compared: every
   string literal of `godot/src/automation/*.gd` (comments aside) that is one of those kinds:
   `grep -rnoE '"[A-Z][A-Za-z]+(Scene|Step|Game)"|"Object"|"ResumeStep"|"LatencyProbe"' godot/src/automation`.
4. **Members (section 4).** For each automation file: every binding to a game object
   (`grep -nE '(var|for) [a-z_]+: [A-Z]|-> [A-Z][A-Za-z.]*:|as [A-Z]' godot/src/automation/<file>`, the parameters
   of `func` lines, and the members of the automation classes and their game bases), then every `.member` chain from
   it, each step's type read from the declaring class (`var x: T`, `func f() -> T`) until a native or untyped value.
   The reaches by text: `grep -rnE '\.(get|set|call|callv|has_method)\("|"[a-z_]+" in |Callable\([^,]+, *"' godot/src/automation`,
   each placed by reading what the receiver is there. The overrides: every `func` of an automation class that a game
   base declares (`grep -nE '^(class|extends|func) ' godot/src/automation/*.gd`). The dictionary keys: every
   `["key"]` and `.get("key")` on a value that came from a member typed `Dictionary` or `Variant`. The classes named
   (the Files column): every game class name in an automation file outside comments and strings, as a type, a cast or
   an `is` (`Outer` alone when only `Outer.Inner` is written counts for `Outer.Inner`). The Storage keys (4.12):
   `grep -rnE 'Storage\.(get_value|set_value|remove|path_of)\(|_item\("' godot/src/automation`; the events (4.13):
   `grep -rnE '\.on\("' godot/src/automation` and where the game emits them, `grep -rnE 'emit\("<name>"' godot/src`;
   the paths (4.14): `grep -rnoE '"res://[^"]*"' godot/src/automation` (the runners' own scripts aside). A sanity
   check of the members: every name after a dot in an automation file that this document does not hold should be
   Godot's (`append`, `process_frame`...), an inner class written as `Outer.Inner`, or the automation's own.
5. **Private members (section 5).** `grep -rnoE '\._[a-z][a-z_]*' godot/src/automation` and the private names among
   the reaches by text; each with the line's reason (for the port's recipes, the TypeScript game's own private reach,
   named in a comment; for a new one, why no public member serves).
6. Run `npm test -- automation_contract`: it fails naming whatever the document lists that the game does not have (a
   stale row, or a name the change took away).

This document was generated by a throwaway analyzer doing steps 1 to 5 mechanically (a typed-chain follower over the
automation's GDScript, with the reaches by text placed by hand), then checked against a second analyzer written apart
(the same pairs found, the reaches by text and the classes named read again); neither is kept in the repository: the
greps above are the procedure, and the test is the check.
