## Port of src/main.ts
## In progress (docs/godot-port/FILES.md: complete in phase 09). The full game's entry: main.gd (the main scene's script)
## loads it by its path and calls `boot` unless the run is the Green Zone test edition (main_green_zone.gd).
## Ported in phase 02: the boot (core/app/boot.gd: the pixel font, the art builds, the Game), the options of the run
## (Args: the page's query on the web, as the TS's `new URLSearchParams(location.search)`; the user arguments after "--"
## elsewhere), the Android Back button (Game's `back_requested`, the TS's `svback` window event, handed to the flow's
## `back`), the automation hook (the autoload Sv standing for `window.__sv`, handed the game and the flow once the first
## scene is on) and the game-level runners (`--runner=...`: automation/runner.gd, set up before the boot by main.gd as
## the TS harness prepares its page).
##
## Phase 06: the flow (core/flow/flow.gd, the walk half until phase 09) and the title as the first scene; `?skip=game`
## (`--skip=game`, with `?level=N`: the level of that number, LEVEL_1 when there is none) plays the Green Zone walk alone
## (`flow.play(level.number)`); `?debug=sprites&char=<key>` (`--debug=sprites --char=<key>`) opens the sprite viewer for
## that character (Zampano when `char` is absent) instead (DebugMenuScene.sprite_viewer: its art made sure of, then the
## viewer; a key the manifest lacks is an error and the title opens: the TS's boot fails on it). The debug URLs that need
## the story (`?story=`, `?auto=` with `skill`, `ending`, `choice`, `?as=`) come in phase 09.
## Godot-only: in a debug build (the test APKs, runs from the editor) the DEBUG menu opens over the title by a finger
## held on the logo for two seconds, or F2 (automation/debug_gate.gd, README D13).
##
## (`class_name MainGame`: the TS module's `boot` is the static `boot(parent, args)`, returning the flow main.gd keeps.)
class_name MainGame
extends RefCounted


static func boot(parent: Node, args: Args) -> WalkFlow:
	# The app, the font, the textures and the environment art bank, the title's art (core/app/boot.gd, shared with
	# the Green Zone test edition's entry, main_green_zone.gd).
	var game: Game = Boot.boot_game(parent)
	var level: Dictionary = _level_of(args)
	var flow: Flow = Flow.new(game)
	# Android hardware back button (Game's back_requested: MainActivity's `svback` in the TS).
	game.back_requested.connect(flow.back)
	var viewer: SvScene = null
	if args.debug == "sprites":
		var asked: Variant = args.param("char")
		viewer = DebugMenuScene.sprite_viewer(game, asked if asked is String else "zampano")
	if viewer != null:
		game.start(viewer)
	else:
		game.loop.start()
		if args.debug != "sprites" and args.skip == "game":
			flow.play(float(level["number"]))
		else:
			flow.to_title()
	# The DEBUG menu (README D13): debug builds only.
	if OS.is_debug_build():
		parent.add_child(DebugGate.new(game, flow))
	# Debug/automation hook (the TS's `window.__sv`, used by the Playwright scripts): the autoload Sv.
	Runner.attach_sv(game, args, flow)
	if args.runner != "":
		# Not awaited: the runner stops the loop, plays its recipe and quits the tree with its exit code.
		Runner.start(game, args)
	return flow


## The Green Zone level `?skip=game` plays (main.ts): `levelByNumber(Number(params.get('level') ?? 1)) ??
## levelByNumber(1)`. Number(text) as JS reads a plain decimal (blanks around it dropped, "" is 0, anything else NaN,
## which no level has): a level's number is a whole number, so a text Godot's float reader takes differently from JS's
## (hex, exponents) names no level in either.
static func _level_of(args: Args) -> Dictionary:
	var asked: Variant = args.param("level")
	var n: float = 1.0
	if asked != null:
		var text: String = (asked as String).strip_edges()
		n = 0.0 if text == "" else (text.to_float() if text.is_valid_float() else NAN)
	var level: Variant = Levels.level_by_number(n)
	if level == null:
		level = Levels.level_by_number(1)
	return level
