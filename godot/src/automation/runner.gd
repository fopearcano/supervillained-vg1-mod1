## New, no TS twin: the game-level runner (docs/godot-port/phases/02-runtime-core.md, step H), what the TS's Node
## scripts do around the page (scripts/harness.mjs, screenshot.mjs, story-smoke.mjs): `--runner=<name>` picks a runner
## from RUNNERS, the real-time loop is stopped so only the runner's steps move the game (the harness's
## `game.loop.stop()`, and its check that the boot ran no step), every error logged from the boot to the end is counted
## (an OS logger, as godot/tests/run_tests.gd: errors fail the run, warnings are printed; IGNORED lists the few engine
## messages that are the environment's, not the game's), the runner's `run()` is awaited, one result line is printed
## and the tree quits with 0 (all good), 1 (a check failed or an error was logged) or the runner's own refusal
## (`refused`: 3, a screenshot asked of a headless run).
##
## The entry (main.gd) calls `Runner.before_boot(args)` before it boots the game (the logger, a storage of the run's own,
## the window and touch screen the run stands for), then, once the boot scene is on, `Runner.attach_sv(game, args)`
## (always: the web page's automation reads it too) and `Runner.start(game, args)` when `args.runner` is set.
##
## The autoload Sv is reached by its node (`Runner.sv()`, `/root/Sv`), never by its global name: Godot's parse check
## (`--check-only -s`, which npm run godot:prepare runs on every script) does not know autoload names ("Identifier not
## found: Sv"), so no script may write `Sv.`. The runners reach the game as Sv does (`sv_step`, `top`).
##
## Runners extend this class: `run()` (a coroutine returning true when every check passed) and the helpers the TS's
## scripts share (`step`, `press`, `top_kind`, `top_action`, the menu rows by label, `check`, `fail`).
class_name Runner
extends RefCounted

## Counts what is logged while the run goes (Godot 4.5+'s OS.add_logger), as godot/tests/run_tests.gd does.
class ErrorCounter extends Logger:
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var ignored: int = 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		var text: String = "%s:%d %s() %s %s" % [file, line, function, rationale, code]
		for known: String in Runner.IGNORED:
			if text.contains(known):
				ignored += 1
				return
		if error_type == ERROR_TYPE_WARNING:
			warnings.append(text)
		else:
			errors.append(text)

	func _log_message(_message: String, _error: bool) -> void:
		pass

## The runners by `--runner` name (later phases add playtest, trace, captures).
const RUNNERS: Dictionary[String, String] = {
	"latency": "res://src/automation/latency.gd",
	"playtest": "res://src/automation/playtest.gd",
	"screens": "res://src/automation/screens.gd",
	"smoke": "res://src/automation/smoke.gd",
	"speed": "res://src/automation/speed.gd",
	"trace": "res://src/automation/trace.gd",
	"walk": "res://src/automation/walk.gd",
}

## Engine messages that are the environment's, not the game's: never counted.
const IGNORED: PackedStringArray = [
	# Xvfb's X server has no V-Sync control (docs/godot-port/SETUP.md, section 5): a warning at every start under it.
	"Could not set V-Sync mode",
]

## The harness's batch: `step(n)` runs `__sv.step(k)` for k of at most 60 steps.
const BATCH: int = 60

## The tree's time (seconds; with --fixed-fps 60 every frame counts 1/60 s however fast it runs) after which a run that
## gave no result ends with exit code 2.
const WATCHDOG_SECONDS: float = 600.0

## How many logged errors the result line shows in full.
const SHOWN_ERRORS: int = 20

## The harness's clock (scripts/harness.mjs FIXED_NOW, `Date.UTC(2026, 0, 1, 12, 0, 0)`, ms since 1970): every runner's
## `Date.now()` for what the game saves (the full game's entry sets the campaign's clock to it, CampaignSave.clock).
const FIXED_NOW: float = 1767268800000

static var _counter: ErrorCounter = null

var game: Game
var args: Args
## The exit code of a run the runner refused to start (3: a screenshot asked of a headless run); 0 when it ran.
var refused: int = 0
## The failed checks' messages (`check`, `fail`).
var failures: PackedStringArray = PackedStringArray()


func _init(p_game: Game, p_args: Args) -> void:
	game = p_game
	args = p_args


## The run: true when every check passed. Each runner writes its own.
func run() -> bool:
	return fail("%s has no run()" % (get_script() as Script).resource_path)


## What a run of the project needs before the game boots, when `args.runner` names a runner: the logger (errors of the
## boot count too); a storage of its own, emptied (the harness opens a fresh page: no saved settings, records or story
## from an earlier run); the window `--size` stands for (Game.window_override: headless Godot has none); and a touch
## screen for every runner, as every page of the TS's scripts emulates one (`hasTouch: true` in scripts/harness.mjs,
## screenshot.mjs and story-smoke.mjs): OPTIONS > LANDSCAPE applies only on a touch screen (Display.touch_screen), so a
## window wider than tall (`--size=860x400`, `--landscape`) is laid out sideways as the TS's pages are.
static func before_boot(p_args: Args) -> void:
	if p_args.runner == "":
		return
	_install_logger()
	if RUNNERS.has(p_args.runner):
		Storage.dir = "user://automation/%s/storage/" % p_args.runner
		_clear_dir(Storage.dir)
	# The harness's seeded Math.random (scripts/harness.mjs, `openStepped`: seed 1 unless the script gives another):
	# `--seed=N`, or `--seed=off` for the clock (SvRandom.seed_from_args, as scripts/playtest.mjs reads it).
	var seed_args: PackedStringArray = PackedStringArray()
	if p_args.seed_value != "":
		seed_args.append("--seed=" + p_args.seed_value)
	SvRandom.seed_from_args(seed_args)
	if p_args.size != Vector2i.ZERO:
		Game.window_override = p_args.size
	Display.touch_override = 1
	# No sound and no audio clock, as under the harness (it reports autoplay as disallowed): AudioEngine stays locked.
	AudioEngine.locked = true


## Runs the runner `args.runner` names on the booted game and quits the tree with its exit code (0, 1 or `refused`).
## The entry calls it without waiting: it returns at the runner's first frame wait.
static func start(p_game: Game, p_args: Args) -> void:
	_install_logger()
	var bridge: Node = sv()
	if bridge != null and not bridge.call("attached"):
		bridge.call("attach", p_game, p_args)
	var tree: SceneTree = tree_of()
	# The safety net: a script error inside a runner's coroutine ends it without a result, and the run would idle until
	# the shell's timeout; after WATCHDOG_SECONDS of the tree's time the run ends with exit code 2.
	tree.create_timer(WATCHDOG_SECONDS, true, false, true).timeout.connect(func() -> void:
		printerr("runner %s: no result after %d s (a script error in the runner? the log has it)" % [p_args.runner, int(WATCHDOG_SECONDS)])
		tree.quit(2))
	var code: int = await _run(p_game, p_args)
	var what: String = p_args.runner
	if p_args.scenario != "":
		what += " " + p_args.scenario
	if p_args.capture != "":
		what += " capture " + p_args.capture
	if p_args.group != "":
		what += " " + p_args.group
	if p_args.story != "":
		what += " " + p_args.story
	for w: String in _counter.warnings:
		print("warning: " + w)
	for e: String in _counter.errors.slice(0, SHOWN_ERRORS):
		printerr("error logged: " + e)
	if _counter.errors.size() > SHOWN_ERRORS:
		printerr("... and %d more errors" % (_counter.errors.size() - SHOWN_ERRORS))
	print("runner %s: %s (exit %d; %d errors, %d warnings logged, %d environment messages ignored)" % [what,
		"ok" if code == 0 else "FAILED", code, _counter.errors.size(), _counter.warnings.size(), _counter.ignored])
	OS.remove_logger(_counter)
	tree.quit(code)


static func _run(p_game: Game, p_args: Args) -> int:
	# Only the runner's steps move the game from here (the harness stops the loop, whose requestAnimationFrame never
	# calls back there).
	p_game.loop.stop()
	if p_game.time != 0.0:
		printerr("runner: the game ran %s s before the runner stopped it" % JsNumber.to_str(p_game.time))
		return 1
	for e: String in p_args.errors:
		printerr("runner: " + e)
	if not p_args.errors.is_empty():
		return 1
	if not RUNNERS.has(p_args.runner):
		printerr("runner: no runner \"%s\" (%s)" % [p_args.runner, ", ".join(RUNNERS.keys())])
		return 1
	var script: GDScript = load(RUNNERS[p_args.runner]) as GDScript
	if script == null or not script.can_instantiate():
		printerr("runner: %s does not load" % RUNNERS[p_args.runner])
		return 1
	var r: Runner = script.new(p_game, p_args)
	var ok: bool = await r.run()
	if r.refused != 0:
		return r.refused
	for f: String in r.failures:
		printerr("FAIL " + f)
	if not _counter.errors.is_empty():
		ok = false
	return 0 if ok and r.failures.is_empty() else 1


## The running SceneTree (the main loop: the game's node may not be inside it yet when a script boots it).
static func tree_of() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## The autoload Sv (automation/sv.gd), or null when the tree has none (see the note on top: never `Sv.` in a script).
static func sv() -> Node:
	var tree: SceneTree = tree_of()
	return tree.root.get_node_or_null("Sv") if tree != null and tree.root != null else null


## Hands the booted game and the run's options to the autoload Sv (the TS's `window.__sv = {...}` at the end of main.ts's
## boot), with the flow and, in the full game, the story (`__sv.flow.story`: the flow's StoryFlow since phase 09;
## untyped, as Sv holds it: this file is the edition's too, which names no story class). The entry calls it once its first
## scene is on.
static func attach_sv(p_game: Game, p_args: Args, p_flow: WalkFlow = null, p_story: RefCounted = null) -> void:
	var bridge: Node = sv()
	if bridge != null:
		bridge.call("attach", p_game, p_args, p_flow, p_story)
	else:
		push_error("Runner.attach_sv: no autoload Sv (project.godot, [autoload])")


static func _install_logger() -> void:
	if _counter != null:
		return
	_counter = ErrorCounter.new()
	OS.add_logger(_counter)


## Removes everything inside `path` (the run's own storage), keeping the folder.
static func _clear_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d: String in DirAccess.get_directories_at(path):
		_clear_dir(path.path_join(d))
		DirAccess.remove_absolute(path.path_join(d))
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))


## `__sv.step(n)` (Sv.step): `game.loop.stepNow(n)`, n logic steps then one render; `sv_step(0)` only renders.
func sv_step(n: int) -> void:
	game.loop.step_now(n)


## Advances the game `n` steps in batches of at most BATCH, one render after each (scripts/harness.mjs's `step`: the
## render clocks move by one frame per batch, so a recipe's renders are the TS's). `step(0)` does nothing: a shot
## renders with `sv_step(0)` itself.
func step(n: int) -> void:
	var done: int = 0
	while done < n:
		var k: int = mini(BATCH, n - done)
		sv_step(k)
		done += k


## `__sv.flow` (Sv.flow, phase 06): the full game's Flow or the edition's GreenZoneFlow, or null.
func flow() -> WalkFlow:
	var bridge: Node = Runner.sv()
	return bridge.get("flow") as WalkFlow if bridge != null else null


## The walk opened as a fresh page at `?skip=game` opens it (main.ts's `flow.play(level.number)` at boot): unless it is
## on top already (`--skip=game`), the run's random stream seeded again (the harness's new page; the boot's title drew
## numbers and built a park the TS's `?skip=game` page never had), then `flow.play(1)`. False when there is no flow.
func play_fresh_walk() -> bool:
	var top_scene: SvScene = top()
	if top_scene is GameScene and (top_scene as GameScene).active and flow() != null and flow().current == top_scene:
		return true
	if flow() == null:
		return false
	var seed_args: PackedStringArray = PackedStringArray()
	if args.seed_value != "":
		seed_args.append("--seed=" + args.seed_value)
	SvRandom.seed_from_args(seed_args)
	flow().play(1)
	return true


## `__sv.top()` (Sv.top): the scene on top of the stack, or null.
func top() -> SvScene:
	return game.scenes.top


## Presses an action once (Input.trigger) and runs `after` steps (scripts/lockCaptures.mjs's `press`).
func press(action: String, after: int = 12) -> void:
	game.input.trigger(action)
	step(after)


## The top scene's kind (the TS's `__sv.top().constructor.name`), "" when the stack is empty.
func top_kind() -> String:
	var t: SvScene = top()
	return t.kind if t != null else ""


## The top scene's action `action_name` (`__sv.top().actions.<name>`: the debug menu's and, from phase 06, the
## title's `actions`), or an empty Callable when it has none.
func top_action(action_name: String) -> Callable:
	var t: SvScene = top()
	var actions: Variant = t.get("actions") if t != null else null
	if actions is Dictionary and (actions as Dictionary).get(action_name) is Callable:
		return (actions as Dictionary)[action_name]
	return Callable()


## The top scene's menu (`__sv.top().menu`, a Menu), or null.
func top_menu() -> Object:
	var t: SvScene = top()
	var menu: Variant = t.get("menu") if t != null else null
	return menu if menu is Object else null


## A menu's row labels as shown: each row's text spans joined (`r.text.content.map((t) => t.text).join('')`).
static func row_labels(menu: Object) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if menu == null:
		return out
	var rows: Variant = menu.get("rows")
	if not rows is Array:
		return out
	for row: Variant in rows:
		var label: String = ""
		var t: Variant = (row as Object).get("text") if row is Object else null
		var content: Variant = (t as Object).get("content") if t is Object else null
		if content is Array:
			for span: Variant in content:
				if span is Dictionary:
					label += str((span as Dictionary).get("text", ""))
		out.append(label)
	return out


## The index of the first row whose label is `label` (or starts with it when `prefix`), -1 when none.
static func row_index(menu: Object, label: String, prefix: bool = false) -> int:
	var labels: PackedStringArray = row_labels(menu)
	for k: int in labels.size():
		if labels[k] == label or (prefix and labels[k].begins_with(label)):
			return k
	return -1


## A check: printed, and counted when it fails (the TS smoke's `check(cond, what)`).
func check(cond: bool, what: String) -> bool:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		failures.append(what)
	return cond


## A failure that stops the run (the TS scripts' `throw new Error(...)`): counted; returns false for `return fail(...)`.
func fail(what: String) -> bool:
	print("  FAIL " + what)
	failures.append(what)
	return false
