## Port of src/main.ts
## The full game's entry: main.gd (the main scene's script) loads it by its path and calls `boot` unless the run is the
## Green Zone test edition (main_green_zone.gd).
## The boot (core/app/boot.gd: the pixel font, the art builds, the Game), the options of the run (Args: the page's query
## on the web, as the TS's `new URLSearchParams(location.search)`; the user arguments after "--" elsewhere), the flow
## (core/flow/flow.gd, with its story, `flow.story`: StoryFlow), the Android Back button (Game's `back_requested`, the
## TS's `svback` window event, handed to the flow's `back`), and the first scene by the debug URLs:
## - `?debug=sprites&char=<key>` (`--debug=sprites --char=<key>`) opens the sprite viewer for that character (Zampano
##   when `char` is absent) instead (DebugMenuScene.sprite_viewer: its art made sure of, then the viewer; a key the
##   manifest lacks is an error and the title opens: the TS's boot fails on it);
## - `?auto=1` (`--auto=1`, with `skill`, `ending`, `choice`) has the autopilot play the story (`flow.story.autopilot`:
##   DEFAULT_POLICY with those three, `autopilot_policy`), `?as=sbrimbrulon|bagnaskiz` (`--as=`) plays the story's scenes
##   as that dog (`flow.story.playAs`);
## - `?skip=game` (`--skip=game`, with `?level=N`: the level of that number, LEVEL_1 when there is none) plays the Green
##   Zone walk alone (`flow.play(level.number)`); else `?story=X.Y` (`--story=X.Y`) plays that sub-level
##   (`flow.story.debugPlay(sub)`); else the title.
## Then the automation hook (the autoload Sv standing for `window.__sv`, handed the game, the flow and its story once the
## first scene is on: `__sv.storyIds()` is Sv's `story_ids()`) and the game-level runners (`--runner=...`:
## automation/runner.gd, set up before the boot by main.gd as the TS harness prepares its page).
## Godot-only: under a runner the campaign's clock is the harness's (CampaignSave.clock: Runner.FIXED_NOW, as every page
## of the TS's scripts has Date.now() fixed); the trace and playtest runners' `--story` / `--from` are their scripts' own
## options (scripts/godot/ts_trace.mjs and scripts/playtest.mjs open their page at `?auto=1...` without `story=`: the
## title at boot, the sub-level played by the runner: automation/trace.gd, playtest.gd), so they are not played at boot.
## In a debug build (the test APKs, runs from the editor) the DEBUG menu opens over the title by a finger held on the
## logo for two seconds, or F2 (automation/debug_gate.gd, README D13).
##
## (`class_name MainGame`: the TS module's `boot` is the static `boot(parent, args)`, returning the flow main.gd keeps.)
class_name MainGame
extends RefCounted


static func boot(parent: Node, args: Args) -> WalkFlow:
	# The app, the font, the textures and the environment art bank, the title's art (core/app/boot.gd, shared with
	# the Green Zone test edition's entry, main_green_zone.gd).
	var game: Game = Boot.boot_game(parent)
	# Godot-only: the harness's clock under every runner (see the header).
	if args.runner != "":
		CampaignSave.clock = func() -> float: return Runner.FIXED_NOW
	var level: Dictionary = _level_of(args)
	var flow: Flow = Flow.new(game)
	var story: StoryFlow = flow.story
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
		# The trace runner's `--story` is not the page's (see the header).
		var sub: String = args.story if args.runner != "trace" and args.runner != "playtest" and args.debug != "sprites" else ""
		# ?auto=1 plays the story by itself (optional &skill=0.7&ending=knight|alpha&choice=first|last|random).
		if args.auto != "":
			story.autopilot = MainGame.autopilot_policy(args)
		# ?as=sbrimbrulon|bagnaskiz: the story's scenes played as another dog (his own costumes).
		if Manifest.PLAY_AS.has(args.play_as):
			story.play_as = args.play_as
		if args.debug != "sprites" and args.skip == "game":
			flow.play(float(level["number"]))
		elif sub != "":
			story.debug_play(sub)
		else:
			flow.to_title()
	# The DEBUG menu (README D13): debug builds only.
	if OS.is_debug_build():
		parent.add_child(DebugGate.new(game, flow))
	# Debug/automation hook (the TS's `window.__sv`, used by the Playwright scripts): the autoload Sv.
	Runner.attach_sv(game, args, flow, story)
	if args.runner != "":
		# Not awaited: the runner stops the loop, plays its recipe and quits the tree with its exit code.
		Runner.start(game, args)
	return flow


## The Green Zone level `?skip=game` plays (main.ts): `levelByNumber(Number(params.get('level') ?? 1)) ??
## levelByNumber(1)`, `Number(text)` being JsJson.string_to_number (JS's StringToNumber: blanks around it dropped, ""
## is 0, a decimal, Infinity, 0x / 0o / 0b and their digits, anything else NaN).
static func _level_of(args: Args) -> Dictionary:
	var asked: Variant = args.param("level")
	var n: float = 1.0
	if asked != null:
		n = JsJson.string_to_number(asked as String)
	var level: Variant = Levels.level_by_number(n)
	if level == null:
		level = Levels.level_by_number(1)
	return level


## The autopilot `?auto=1` sets (main.ts): DEFAULT_POLICY with `skill` (`Number(params.get('skill') ??
## DEFAULT_POLICY.skill)`, Number being JsJson.string_to_number, kept within 0..1, DEFAULT_POLICY's when it is not a
## finite number), `ending` ('alpha' when the query says so, else 'knight') and `choice` (first, last or random, else
## 'first'); DEFAULT_POLICY's seed (none).
static func autopilot_policy(args: Args) -> Autopilot.PilotPolicy:
	var d: Autopilot.PilotPolicy = Autopilot.DEFAULT_POLICY
	var asked: Variant = args.param("skill")
	var k: float = JsJson.string_to_number(asked as String) if asked != null else d.skill
	var skill: float = JsMath.max(0, JsMath.min(1, k)) if is_finite(k) else d.skill
	var ending: String = "alpha" if args.ending == "alpha" else "knight"
	var choice: String = "first"
	for c: String in ["first", "last", "random"]:
		if c == args.choice:
			choice = c
			break
	return Autopilot.PilotPolicy.new(choice, skill, ending, d.seed_value)
