## New, no TS twin: the screenshot runner (`--runner=screens --scenario=<id> --out=<path>`; scripts/godot/shot.sh runs
## it under Xvfb), the Godot side of scripts/screenshot.mjs and of scripts/lockCaptures.mjs's captures: a scenario
## steps the game by its recipe (the TS's step counts, presses through Input.trigger) and takes its shots. A shot
## renders without stepping (`sv_step(0)`, `__sv.step(0)`, as the harness's `capture`: no clock moves, so a shot changes nothing the next
## ones see), waits until that frame is drawn and saves the logical view (the game's SubViewport, at the logical size:
## 200 x 430 upright for a 400 x 860 window, 430 x 200 sideways) as a PNG.
##
## `--out` is a .png path (the scenario's own shot is saved there: `options` saves the shot "options",
## `controls-landscape` the shot "controls") or a folder (every shot of the recipe is saved there as `<shot>.png`, with
## `-landscape` for a sideways scenario). `--list` prints the scenarios (headless too). A run without a renderer
## (`--headless`, which never draws a frame) is refused with exit code 3.
##
## A `-landscape` scenario is its upright recipe in a window wider than tall: the window comes from the command line
## (shot.sh: `--resolution 860x400 -- --size=860x400 --landscape`), and the run fails if the view is not sideways.
class_name ScreensRunner
extends Runner

## The scenarios: id -> the method that plays its recipe.
const SCENARIOS: Dictionary[String, String] = {
	"options": "recipe_options",
	"controls": "recipe_options",
	"options-landscape": "recipe_options",
	"controls-landscape": "recipe_options",
	"debug-menu": "recipe_debug_menu",
	"debug-menu-landscape": "recipe_debug_menu",
	"sprites-zampano": "recipe_sprites",
	"sprites-cast": "recipe_sprites",
	"sprites-doge": "recipe_sprites",
	"sprites-bagnaskiz": "recipe_sprites",
	"stage-greenzone": "recipe_stage",
	"stage-venice": "recipe_stage",
	"stage-city": "recipe_stage",
	"stage-stmarks": "recipe_stage",
	"stage-lido": "recipe_stage",
	"stage-greenzone-current": "recipe_stage",
	"stage-venice-current": "recipe_stage",
	"stage-city-current": "recipe_stage",
	"stage-stmarks-current": "recipe_stage",
	"stage-lido-current": "recipe_stage",
	"gz-walk-curved": "recipe_stage",
	"stage-greenzone-landscape": "recipe_stage",
	"stage-venice-landscape": "recipe_stage",
	"stage-city-landscape": "recipe_stage",
	"stage-stmarks-landscape": "recipe_stage",
	"stage-lido-landscape": "recipe_stage",
	"stage-greenzone-current-landscape": "recipe_stage",
	"stage-venice-current-landscape": "recipe_stage",
	"stage-city-current-landscape": "recipe_stage",
	"stage-stmarks-current-landscape": "recipe_stage",
	"stage-lido-current-landscape": "recipe_stage",
	"gz-walk-curved-landscape": "recipe_stage",
}

## The stage walks' scenarios (phase 04, step G; automation/stage_walk_scene.gd): the shot's name (the scenario without
## `-landscape`) -> [stage, art bank, WORLD look]. The TS's references are its twin's (scripts/godot/stage_walk.ts,
## scripts/godot/ts_shots.mjs) at `?art=<bank>&world=<look>`; gz-walk-curved also has the lock's baseline (the Green
## Zone walk with its HUD and rules, docs/baselines/gz-walk-curved.png).
const STAGE_SHOTS: Dictionary[String, Array] = {
	"stage-greenzone": ["greenzone", "new", "flat"],
	"stage-venice": ["venice", "new", "flat"],
	"stage-city": ["city", "new", "flat"],
	"stage-stmarks": ["stMarks", "new", "flat"],
	"stage-lido": ["lido", "new", "flat"],
	"stage-greenzone-current": ["greenzone", "current", "flat"],
	"stage-venice-current": ["venice", "current", "flat"],
	"stage-city-current": ["city", "current", "flat"],
	"stage-stmarks-current": ["stMarks", "current", "flat"],
	"stage-lido-current": ["lido", "current", "flat"],
	"gz-walk-curved": ["greenzone", "new", "curved"],
}

## A stage walk's recipe, scripts/lockCaptures.mjs's capture `gz-world-curved` step for step: STAGE_SETTLE steps, the
## stick held at STAGE_HOLD for STAGE_HOLD_STEPS steps (Input.override, the lock's `hold`), STAGE_AFTER steps, the shot.
const STAGE_SETTLE: int = 18
const STAGE_HOLD: Array[float] = [0.0, -0.7]
const STAGE_HOLD_STEPS: int = 90
const STAGE_AFTER: int = 24

## The sprite viewer's scenarios: the character each shows (`sprites-cast`: a 120 px man, the first of the human cast,
## NativeCast.HUMAN_CAST_KEYS, as sprite_key gives it).
const SPRITE_KEYS: Dictionary[String, String] = {
	"sprites-zampano": "zampano",
	"sprites-cast": "",
	"sprites-doge": "doge",
	"sprites-bagnaskiz": "bagnaskiz",
}

## The steps a sprite viewer scenario runs before its shot (half a second: every action shows the frame it has then).
const SPRITES_STEPS: int = 30

## A scenario played sideways ends with it.
const LANDSCAPE_SUFFIX: String = "-landscape"

## The shot the scenario saves when `--out` is a .png path: its id without the sideways suffix.
var _wanted: String = ""
var _saved: int = 0


func run() -> bool:
	if args.list:
		for id: String in SCENARIOS:
			print("scenario " + id)
		return true
	if DisplayServer.get_name() == "headless":
		# The dummy renderer never draws: frame_post_draw would never come.
		printerr("screens: no screenshot headless (run under xvfb-run with --rendering-driver opengl3: npm run godot:shot)")
		refused = 3
		return false
	if not SCENARIOS.has(args.scenario):
		return fail("screens: no scenario \"%s\" (%s)" % [args.scenario, ", ".join(SCENARIOS.keys())])
	if args.out == "":
		return fail("screens: --out=<a .png path or a folder> is missing")
	if args.scenario.ends_with(LANDSCAPE_SUFFIX) and not game.landscape:
		return fail("screens: %s needs a view held sideways (a window wider than tall and --landscape; the view is %sx%s)"
			% [args.scenario, JsNumber.to_str(game.width), JsNumber.to_str(game.height)])
	_wanted = args.scenario.trim_suffix(LANDSCAPE_SUFFIX)
	var ok: bool = await Callable(self, SCENARIOS[args.scenario]).call()
	if ok and _saved == 0:
		return fail("screens: %s took no shot \"%s\"" % [args.scenario, _wanted])
	return ok


## Where the shot `shot_name` goes: `--out` itself when it is a .png path (only the scenario's own shot), otherwise
## `<out>/<shot>[-landscape].png`; "" when this shot is not saved.
func out_path(shot_name: String) -> String:
	if args.out.ends_with(".png"):
		return args.out if shot_name == _wanted else ""
	var suffix: String = LANDSCAPE_SUFFIX if args.scenario.ends_with(LANDSCAPE_SUFFIX) else ""
	return args.out.path_join(shot_name + suffix + ".png")


## Renders without stepping, waits until the frame is drawn and saves the logical view (h.shot of the TS's recipes).
## False when the file could not be written.
func shot(shot_name: String) -> bool:
	sv_step(0)
	await Runner.tree_of().process_frame
	await RenderingServer.frame_post_draw
	var path: String = out_path(shot_name)
	if path == "":
		return true
	var image: Image = game.logical_view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var dir: String = path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var err: Error = image.save_png(path)
	print("shot %s %dx%d -> %s%s" % [shot_name, image.get_width(), image.get_height(), path,
		"" if err == OK else " (error %d)" % err])
	if err != OK:
		return fail("screens: %s could not be written (error %d)" % [path, err])
	_saved += 1
	return true


## scripts/lockCaptures.mjs, capture `options` (shots "options" and "controls"), step for step: OPTIONS opened by the
## boot scene's `actions.options()`, then CONTROLS by its row. The TS opens OPTIONS from the title; until the title
## exists (phase 06) the boot scene is the debug menu (automation/debug_menu.gd, kind "DebugMenuScene"), whose
## `actions["options"]` opens the same OptionsScene.
func recipe_options() -> bool:
	step(30)
	var open_options: Callable = top_action("options")
	if not open_options.is_valid():
		return fail("the boot scene (%s) has no actions[\"options\"]: the screens start from the debug menu (DebugMenuScene)"
			% (top_kind() if top_kind() != "" else "none"))
	open_options.call()
	step(60)
	if top_kind() != "OptionsScene":
		return fail("OPTIONS did not open (%s)" % top_kind())
	if not await shot("options"):
		return false
	# Down to CONTROLS, found by its label (SOUND, MUSIC, SOUNDS, the story's DIFFICULTY and TEXT, CONTROLS).
	var to_controls: int = row_index(top_menu(), "CONTROLS")
	if to_controls < 0:
		return fail("OPTIONS has no CONTROLS row (%s)" % ", ".join(row_labels(top_menu())))
	for k: int in to_controls:
		press("down", 6)
	press("confirm", 60)
	if top_kind() != "ControlsScene":
		return fail("CONTROLS did not open (%s)" % top_kind())
	return await shot("controls")


## The boot scene itself (no TS twin: the debug menu stands for the title until phase 06): the DEBUG menu after 30
## steps, as the recipes above find it before they open OPTIONS.
func recipe_debug_menu() -> bool:
	step(30)
	if top_kind() != "DebugMenuScene":
		return fail("the game did not boot on the debug menu (%s)" % top_kind())
	return await shot("debug-menu")


## The character of a sprite viewer scenario (`sprites-cast`: the first of the human cast, else the knight).
static func sprite_key(scenario: String) -> String:
	var key: String = SPRITE_KEYS.get(scenario, "")
	if key != "":
		return key
	return NativeCast.HUMAN_CAST_KEYS[0] if NativeCast.HUMAN_CAST_KEYS.size() > 0 else "knight"


## The sprite viewer (no TS twin among the lock captures: scripts/screenshot.mjs's `sprites` and `cast` open
## `?debug=sprites&char=<key>` and shoot it): opened as main.gd opens it for `--debug=sprites --char=<key>`
## (DebugMenuScene.sprite_viewer, then the stack replaced by it: Game.start without the loop, which the runner holds),
## then SPRITES_STEPS steps and the shot, named after the scenario.
func recipe_sprites() -> bool:
	var key: String = ScreensRunner.sprite_key(_wanted)
	var viewer: SpriteViewerScene = DebugMenuScene.sprite_viewer(game, key)
	if viewer == null:
		return fail("screens: no sprite viewer for \"%s\"" % key)
	game.scenes.replace_all(viewer)
	step(SPRITES_STEPS)
	if top_kind() != "SpriteViewerScene":
		return fail("the sprite viewer did not open (%s)" % top_kind())
	return await shot(_wanted)


## A stage walk (no TS twin in the game: automation/stage_walk_scene.gd; its twin for the TS's reference is
## scripts/godot/stage_walk.ts): the shot's bank loaded (as ART loads it: EnvironmentArt.preload_environment_art; the
## TS's `?art=`) and its WORLD look set for the run (the TS's `?world=`), the walk opened as `--runner=walk` opens it
## (DebugMenuScene.stage_walk, the stack replaced), then the lock's `gz-world-curved` recipe (STAGE_SETTLE steps, the
## stick held up STAGE_HOLD_STEPS steps, STAGE_AFTER steps) and the shot. gz-walk-curved is the Green Zone curved: the
## stage walk until phase 05 ports the Green Zone's scene (no HUD, no rules, no treats or cats).
func recipe_stage() -> bool:
	var spec: Array = STAGE_SHOTS.get(_wanted, [])
	if spec.is_empty():
		return fail("screens: no stage for \"%s\"" % _wanted)
	var bank: String = spec[1]
	if EnvironmentArt.environment_art_bank() != bank:
		EnvironmentArt.preload_environment_art(bank)
	game.world_look = spec[2]
	var walk: StageWalkScene = DebugMenuScene.stage_walk(game, spec[0])
	if walk == null:
		return fail("screens: no stage walk for \"%s\"" % spec[0])
	game.scenes.replace_all(walk)
	step(STAGE_SETTLE)
	game.input.override = SvInput.Override.new(STAGE_HOLD[0], STAGE_HOLD[1])
	step(STAGE_HOLD_STEPS)
	game.input.override = null
	step(STAGE_AFTER)
	if top_kind() != "StageWalkScene":
		return fail("the stage walk did not open (%s)" % top_kind())
	return await shot(_wanted)
