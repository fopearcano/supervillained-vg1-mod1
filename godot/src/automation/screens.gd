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
## Phase 15: the upright mg-* boards and sprites-zampano / sprites-bagnaskiz are shots of the TS scenarios `minigames` and
## `sprites` (TS_SCENARIOS, screens_boards.gd), which write those files: the runner's own upright scenarios of those
## names (phases 03, 11, 12: recipe_mg, recipe_sprites, the twins of scripts/godot/ts_shots.mjs) left the list so no two
## recipes write one file. Their sideways twins (`mg-*-landscape`) and sprites-cast, sprites-doge stay.
##
## A `-landscape` scenario is its upright recipe in a window wider than tall: the window comes from the command line
## (shot.sh: `--resolution 860x400 -- --size=860x400 --landscape`), and the run fails if the view is not sideways.
##
## Phase 15: the pixel lock's captures (`--capture=<id> --out=<folder>`: the capture's recipe, every shot of it saved
## there; `--list-captures` prints the list, automation/captures.gd), and the scenarios of scripts/screenshot.mjs and of
## the environment and exit scripts (TS_SCENARIOS, by the TS names: `--scenario=m1 --out=docs/screens`, every
## shot of the TS scenario into the folder the TS script writes it to under docs/screens/, here under that root:
## landscape/, <W>x<H>/, art-new/, environments/<bank>/, exits/ or exits-new/; group_dir). Their recipes are in the
## helpers screens_<area>.gd (ScreensPage: the TS page's vocabulary), each loaded by its path only when one of its
## scenarios runs.
class_name ScreensRunner
extends Runner

## The scenarios: id -> the method that plays its recipe.
const SCENARIOS: Dictionary[String, String] = {
	"title": "recipe_title",
	"title-landscape": "recipe_title",
	"art-new-title": "recipe_art_new_title",
	"edition-title": "recipe_edition_title",
	"edition-title-landscape": "recipe_edition_title",
	"gz-card": "recipe_gz_flow",
	"gz-briefing": "recipe_gz_flow",
	"gz-pause": "recipe_gz_flow",
	"gz-snap": "recipe_gz_flow",
	"gz-supervillained": "recipe_gz_flow",
	"gz-level-end": "recipe_gz_flow",
	"gz-game-over": "recipe_gz_game_over",
	"gz-briefing-landscape": "recipe_gz_flow_walk",
	"gz-pause-landscape": "recipe_gz_flow_walk",
	"gz-level-end-landscape": "recipe_gz_flow_walk",
	"gz-game-over-landscape": "recipe_gz_game_over",
	"couch": "recipe_couch",
	"glossary-1": "recipe_glossary",
	"glossary-crusader": "recipe_glossary",
	"glossary-bullying": "recipe_glossary",
	"story-pause": "recipe_story_pause",
	"story-pause-resumed": "recipe_story_pause",
	"story-snap": "recipe_story_snap",
	"story-professor": "recipe_story_snap",
	"options": "recipe_options",
	"controls": "recipe_options",
	"options-landscape": "recipe_options",
	"controls-landscape": "recipe_options",
	"debug-menu": "recipe_debug_menu",
	"debug-menu-landscape": "recipe_debug_menu",
	"sprites-cast": "recipe_sprites",
	"sprites-doge": "recipe_sprites",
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
	"gz-walk-curved": "recipe_gz_world_curved",
	"gz-walk-art-new": "recipe_gz_art_new",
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
	"gz-walk-curved-landscape": "recipe_gz_world_curved",
	"gz-walk": "recipe_gz_walk",
	"gz-behind-tree": "recipe_gz_walk",
	"gz-hud": "recipe_gz_digestion",
	"gz-warning": "recipe_gz_digestion",
	"gz-poop": "recipe_gz_digestion",
	"gz-pee": "recipe_gz_digestion",
	"gz-attack-title": "recipe_gz_attack",
	"gz-attack": "recipe_gz_attack",
	"gz-bark": "recipe_gz_attack",
	"gz-cat-ball": "recipe_gz_attack",
	"gz-ambush-voices": "recipe_gz_ambush",
	"gz-ambush-waiting": "recipe_gz_ambush",
	"gz-ambush-now": "recipe_gz_ambush",
	"gz-ambush-rush": "recipe_gz_ambush",
	"gz-ambush-scare": "recipe_gz_ambush",
	"gz-ambush-after": "recipe_gz_ambush",
	"story-1.1-visor": "recipe_story_1_1",
	"story-1.1-walking": "recipe_story_1_1",
	"story-2.1-helm": "recipe_story_2_1",
	"story-2.3-second-pickup": "recipe_story_2_3",
	"story-3.4": "recipe_story_3_4",
	"story-3.4-new": "recipe_story_3_4_new",
	"story-3.4-globe": "recipe_story_3_4_globe",
	"story-4.1": "recipe_story_4_1",
	"story-5.4": "recipe_story_5_4",
	"story-6.2": "recipe_story_6_2",
	"story-6.3": "recipe_story_6_3",
	"story-5.4-landscape": "recipe_story_5_4",
	"story-6.2-landscape": "recipe_story_6_2",
	"story-7.1": "recipe_story_7_1",
	"story-7.5": "recipe_story_7_5",
	"story-7.5-fog": "recipe_story_7_5_fog",
	"story-7.1-landscape": "recipe_story_7_1",
	"story-7.5-landscape": "recipe_story_7_5",
	"story-8.1": "recipe_story_8_1",
	"story-8.1-landscape": "recipe_story_8_1",
	"ending-knight": "recipe_ending",
	"ending-witness": "recipe_ending",
	"ending-knight-landscape": "recipe_ending",
	"ending-witness-landscape": "recipe_ending",
	"story-entry": "recipe_story_entry",
	"story-entry-landscape": "recipe_story_entry",
	"mg-parade-landscape": "recipe_mg",
	"mg-rowing-landscape": "recipe_mg",
	"mg-parade-retry-landscape": "recipe_mg",
	"mg-boat-rough-landscape": "recipe_mg",
	"mg-boat-landscape": "recipe_mg",
	"mg-ladders-landscape": "recipe_mg",
	"mg-tug-row-landscape": "recipe_mg",
	"mg-tug-landscape": "recipe_mg",
	"mg-bridge-landscape": "recipe_mg",
	"mg-letter-landscape": "recipe_mg",
	"mg-letter-answer-landscape": "recipe_mg",
	"mg-rumour-landscape": "recipe_mg",
	"env-new-ch02-jerusalem": "recipe_env",
	"env-new-ch02-fair": "recipe_env",
	"env-new-ch02-road": "recipe_env",
	"env-new-ch03-venice": "recipe_env",
	"env-new-ch03-venice-landscape": "recipe_env",
	"env-new-ch03-lido": "recipe_env",
	"env-new-ch03-lido-landscape": "recipe_env",
	"env-new-ch03-stMarks": "recipe_env",
	"env-new-ch03-stMarks-landscape": "recipe_env",
	"env-new-ch03-venice-piazza": "recipe_env",
	"env-new-ch03-venice-molo": "recipe_env",
	"env-new-ch03-lido-sanNicolo": "recipe_env",
	"env-new-ch03-lido-camp": "recipe_env",
	"env-new-ch03-stMarks-apse": "recipe_env",
	"env-new-ch03-venice-arsenale": "recipe_env",
	"env-current-ch02-jerusalem": "recipe_env",
	"env-current-ch02-fair": "recipe_env",
	"env-current-ch02-road": "recipe_env",
	"env-current-ch03-venice": "recipe_env",
	"env-current-ch03-lido": "recipe_env",
	"env-current-ch03-stMarks": "recipe_env",
	"env-current-ch03-venice-piazza": "recipe_env",
	"env-current-ch03-venice-molo": "recipe_env",
	"env-current-ch03-lido-sanNicolo": "recipe_env",
	"env-current-ch03-lido-camp": "recipe_env",
	"env-current-ch03-stMarks-apse": "recipe_env",
	"env-current-ch03-venice-arsenale": "recipe_env",
	"env-new-ch07-city": "recipe_env",
	"env-new-ch07-city-landscape": "recipe_env",
	"env-new-ch07-field": "recipe_env",
	"env-new-ch07-palace": "recipe_env",
	"env-new-ch07-breach": "recipe_env",
	"env-current-ch07-city": "recipe_env",
	"env-current-ch07-field": "recipe_env",
	"env-current-ch07-palace": "recipe_env",
	"env-current-ch07-breach": "recipe_env",
	"env-new-ch08-shattered": "recipe_env",
	"env-new-ch08-study": "recipe_env",
	"env-new-ch08-study-landscape": "recipe_env",
	"env-new-ch08-neighborhood": "recipe_env",
	"env-current-ch08-shattered": "recipe_env",
	"env-current-ch08-study": "recipe_env",
	"env-current-ch08-neighborhood": "recipe_env",
	"story-ui-line": "recipe_story_ui",
	"story-ui-line-old-word": "recipe_story_ui",
	"story-ui-prof": "recipe_story_ui",
	"story-ui-choice": "recipe_story_ui",
	"story-ui-choice-picked": "recipe_story_ui",
	"story-ui-card": "recipe_story_ui",
	"story-ui-notice": "recipe_story_ui",
	"story-ui-showcase": "recipe_story_ui",
	"story-ui-visor": "recipe_story_ui",
	"story-ui-fog": "recipe_story_ui",
	"story-ui-line-landscape": "recipe_story_ui",
	"story-ui-line-old-word-landscape": "recipe_story_ui",
	"story-ui-prof-landscape": "recipe_story_ui",
	"story-ui-choice-landscape": "recipe_story_ui",
	"story-ui-choice-picked-landscape": "recipe_story_ui",
	"story-ui-card-landscape": "recipe_story_ui",
	"story-ui-notice-landscape": "recipe_story_ui",
	"story-ui-showcase-landscape": "recipe_story_ui",
	"story-ui-visor-landscape": "recipe_story_ui",
	"story-ui-fog-landscape": "recipe_story_ui",
}

## The helpers of TS_SCENARIOS (automation/screens_<area>.gd).
const WALK_HELPER: String = "res://src/automation/screens_walk.gd"
const STORY_HELPER: String = "res://src/automation/screens_story.gd"
const MENUS_HELPER: String = "res://src/automation/screens_menus.gd"
const FIGHTS_HELPER: String = "res://src/automation/screens_fights.gd"
const BOARDS_HELPER: String = "res://src/automation/screens_boards.gd"
## The windows a run is given when none is asked for (shot.sh): a size the TS scripts write into no folder of its own.
const DEFAULT_WINDOWS: Array[Vector2i] = [Vector2i(400, 860), Vector2i(860, 400)]
## The scenarios of scripts/screenshot.mjs (its SCENARIOS, in its order, by the TS names) and of
## scripts/capture_environment_screens.mjs (`environments`) and scripts/captureExitLandmarks.mjs (`exits`), phase 15:
## name -> [the helper that plays it (a ScreensPage subclass, loaded by its path only when it runs), its method].
## `--list` prints them as `group <name>`; npm run screens runs each once with `--out` the shots' root.
const TS_SCENARIOS: Dictionary[String, Array] = {
	"story7": [STORY_HELPER, "scenario_story7"],
	"sacks": [STORY_HELPER, "scenario_sacks"],
	"storymenu": [STORY_HELPER, "scenario_storymenu"],
	"progress": [MENUS_HELPER, "scenario_progress"],
	"band": [STORY_HELPER, "scenario_band"],
	"story1": [STORY_HELPER, "scenario_story1"],
	"bowl": [STORY_HELPER, "scenario_bowl"],
	"couch": [MENUS_HELPER, "scenario_couch"],
	"migration": [MENUS_HELPER, "scenario_migration"],
	"migration2": [MENUS_HELPER, "scenario_migration2"],
	"words": [STORY_HELPER, "scenario_words"],
	"fight": [FIGHTS_HELPER, "scenario_fight"],
	"cutoff": [FIGHTS_HELPER, "scenario_cutoff"],
	"trick": [FIGHTS_HELPER, "scenario_trick"],
	"toll": [FIGHTS_HELPER, "scenario_toll"],
	"cast": [FIGHTS_HELPER, "scenario_cast"],
	"chests": [FIGHTS_HELPER, "scenario_chests"],
	"axes": [FIGHTS_HELPER, "scenario_axes"],
	"bolts": [FIGHTS_HELPER, "scenario_bolts"],
	"columns": [STORY_HELPER, "scenario_columns"],
	"follow": [STORY_HELPER, "scenario_follow"],
	"stragglers": [STORY_HELPER, "scenario_stragglers"],
	"vow": [STORY_HELPER, "scenario_vow"],
	"ride": [STORY_HELPER, "scenario_ride"],
	"bread": [STORY_HELPER, "scenario_bread"],
	"streets": [STORY_HELPER, "scenario_streets"],
	"lookers": [STORY_HELPER, "scenario_lookers"],
	"fire": [FIGHTS_HELPER, "scenario_fire"],
	"controls": [MENUS_HELPER, "scenario_controls"],
	"glossary": [MENUS_HELPER, "scenario_glossary"],
	"levelend": [STORY_HELPER, "scenario_levelend"],
	"sprites": [BOARDS_HELPER, "scenario_sprites"],
	"world": [WALK_HELPER, "scenario_world"],
	"m1": [WALK_HELPER, "scenario_m1"],
	"m2": [WALK_HELPER, "scenario_m2"],
	"m3": [WALK_HELPER, "scenario_m3"],
	"m4": [WALK_HELPER, "scenario_m4"],
	"ambush": [WALK_HELPER, "scenario_ambush"],
	"m5": [WALK_HELPER, "scenario_m5"],
	"m6": [WALK_HELPER, "scenario_m6"],
	"joystick": [WALK_HELPER, "scenario_joystick"],
	"minigames": [BOARDS_HELPER, "scenario_minigames"],
	"environments": [BOARDS_HELPER, "scenario_environments"],
	"exits": [BOARDS_HELPER, "scenario_exits"],
}

## The stage walks' scenarios (phase 04, step G; automation/stage_walk_scene.gd): the shot's name (the scenario without
## `-landscape`) -> [stage, art bank, WORLD look]. The TS's references are its twin's (scripts/godot/stage_walk.ts,
## scripts/godot/ts_shots.mjs) at `?art=<bank>&world=<look>`. (gz-walk-curved was the Green Zone's stage walk curved
## until phase 05; it is the real walk now: recipe_gz_world_curved.)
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
}

## The stages of levels 2 and 3 (phase 10), of level 7 (phase 13: the city, the field, the palace, the breach) and of
## level 8 (phase 14: the shattered Green Zone, the study, the neighbourhood; scripts/godot/ts_shots.mjs ENV_SHOTS, the
## same list; the shots of scripts/capture_environment_screens.mjs, stepped):
## label -> [sub-level, the stage it shows, where Zampano stands (an Array [gx, gy]) or null]. Scenario
## `env-<bank>-<label>[-landscape]` (recipe_env).
const ENV_SHOTS: Dictionary[String, Array] = {
	"ch02-jerusalem": ["2.1", "jerusalem", null],
	"ch02-fair": ["2.2", "fair", null],
	"ch02-road": ["2.3", "road", null],
	"ch03-venice": ["3.1", "venice", null],
	"ch03-lido": ["3.2", "lido", null],
	"ch03-stMarks": ["3.3", "stMarks", null],
	"ch03-venice-piazza": ["3.1", "venice", [11.5, 55.5]],
	"ch03-venice-molo": ["3.1", "venice", [20.5, 50.5]],
	"ch03-lido-sanNicolo": ["3.2", "lido", [18.5, 26.5]],
	"ch03-lido-camp": ["3.2", "lido", [46.5, 27.5]],
	"ch03-stMarks-apse": ["3.3", "stMarks", [13.5, 4.5]],
	"ch03-venice-arsenale": ["3.1", "venice", [6.5, 9.5]],
	"ch07-city": ["7.1", "city", null],
	"ch07-field": ["7.2", "field", null],
	"ch07-palace": ["7.6", "palace", null],
	"ch07-breach": ["7.7", "breach", null],
	"ch08-shattered": ["8.1", "shattered", null],
	"ch08-study": ["8.2", "study", null],
	"ch08-neighborhood": ["8.3", "neighborhood", null],
}
## Steps after the stage is set and Zampano placed (the environment script waits 350 ms).
const ENV_AFTER: int = 21

## The ending cards (phase 14; scripts/godot/ts_shots.mjs ENDING_SHOTS, the same list): shot -> what the campaign that
## ends holds over a new one (CampaignRules.new_campaign()): its flags (the oath of 7.8 decides the ending: "enforced"
## THE KNIGHT, anything else THE WITNESS), its meters (Grace and Standing pick the endings' two notes: the knight's high
## Grace and low Standing, the witness's low Grace and fond Standing, the longest notes), the book's values and marvels
## (their counts on the card; the knight's are the "first" playtest's at its end, docs/baselines/save-first.json) and the
## ending the card must name (CampaignRules.ending).
const ENDING_SHOTS: Dictionary[String, Dictionary] = {
	"ending-knight": {
		"flags": {"oath": "enforced", "lamp": "declared"},
		"meters": {"sentiment": 44.0, "supervillained": 100.0, "grace": 99.0, "standing": 31.0},
		"values": ["Comradeship", "Physical courage", "Kept oaths", "An honest share", "Resistance"],
		"marvels": ["THE HORSE TRANSPORTS", "THE GALLEYS", "THE GREAT SHIPS", "THE FLEET LEAVING VENICE", "THE GREAT WALLS",
			"THE GOLDEN DOMES", "THE CITY OF ROOFS", "THE CARVED COLUMN", "A LAMP IN A COURTYARD", "THE BRONZE HERCULES",
			"THE PALACE OF THE LION'S MOUTH", "THE HIPPODROME", "THE GREAT CHURCH", "AN EMPTY PEDESTAL"],
		"ending": "knight",
	},
	"ending-witness": {
		"flags": {"oath": "silent"},
		"meters": {"sentiment": 59.0, "supervillained": 93.0, "grace": 34.0, "standing": 64.0},
		"values": ["Comradeship", "Physical courage", "Resistance"],
		"marvels": ["THE HORSE TRANSPORTS", "THE GALLEYS", "THE GREAT SHIPS", "THE FLEET LEAVING VENICE", "THE GREAT WALLS",
			"THE GOLDEN DOMES", "THE CITY OF ROOFS", "THE CARVED COLUMN", "A LAMP IN A COURTYARD"],
		"ending": "alpha",
	},
}
## Steps of the ending card before its shot: one second (StoryCardScene's TAP TO CONTINUE blinks on from 0.8 s, on while
## floor(time * 2.5) is even: 1.0 s is the middle of its first lit stretch, 0.8 to 1.2, far from float noise).
const ENDING_AFTER: int = 60

## The mini-games' boards (phase 11; scripts/screenshot.mjs's `minigames` scenario, stepped: recipe_mg; their TS twins
## scripts/godot/ts_shots.mjs's MG_SHOTS, the same list): shot -> [how its page opens ("story": the page at
## `?story=<id>`, open_story_page; "games": DEBUG > GAMES's game mounted alone, DebugGames.mount_debug_game, on a stream
## seeded again: the TS twin mounts scripts/godot/debug_games.ts's in the harness's page), the sub-level or the game's
## key, which mini-game of the scene (the TS skips 7.7's flying bridge to reach its tug: the game alone has the tug
## first; phase 12: DEBUG > GAMES's BRIDGE (7.7), the flying bridge alone; the letter of 5.4 and the rumour of 6.2
## through their sub-levels)]. Each also sideways (`-landscape`).
const MG_SHOTS: Dictionary[String, Array] = {
	"mg-parade": ["story", "4.1", 1],
	"mg-rowing": ["story", "4.3", 1],
	"mg-parade-retry": ["story", "4.1", 1],
	"mg-boat-rough": ["story", "4.2", 1],
	"mg-boat": ["story", "4.2", 1],
	"mg-ladders": ["games", "ladders", 1],
	"mg-tug-row": ["games", "tug-row", 1],
	"mg-tug": ["games", "tug", 1],
	"mg-bridge": ["games", "bridge", 1],
	"mg-letter": ["story", "5.4", 1],
	"mg-letter-answer": ["story", "5.4", 1],
	"mg-rumour": ["story", "6.2", 1],
}
## The beat games' tempo as the scenario writes it (STORY.PARADE.BPM 72, STORY.ROWING.BPM 64).
const MG_BPM: Dictionary[String, float] = {"mg-parade": 72.0, "mg-rowing": 64.0}
## The KeyboardEvent.codes the boards' recipes press, as Godot's keys (KeyboardDevice.code_of gives them back).
const MG_KEYS: Dictionary[String, Key] = {
	"Space": KEY_SPACE, "ArrowDown": KEY_DOWN, "ArrowUp": KEY_UP, "ArrowLeft": KEY_LEFT, "ArrowRight": KEY_RIGHT,
}
## mg-bridge (phase 12): the shot comes when the second man over is this share of his way (the crossing, crossT /
## CROSS_EACH), the first over; held, a rope is hauled (a key) whenever the needle leans more than MG_BRIDGE_LEAN; the
## recipe gives up after MG_BRIDGE_MAX steps.
const MG_BRIDGE_CROSSING: float = 0.45
const MG_BRIDGE_LEAN: float = 0.12
const MG_BRIDGE_MAX: int = 1800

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
## A capture's or a TS scenario's run (phase 15): the folder every shot goes into, as `<shot>.png` ("" otherwise).
var _group_dir: String = ""
## The shots saved so far, by name.
var _saved_names: Array[String] = []


func run() -> bool:
	if args.list:
		for id: String in SCENARIOS:
			print("scenario " + id)
		for g: String in TS_SCENARIOS:
			print("group " + g)
		return true
	if args.list_captures:
		for c: Dictionary in LockCaptures.CAPTURES:
			print("capture %s %s" % [c["id"], " ".join(c["shots"])])
		return true
	if DisplayServer.get_name() == "headless":
		# The dummy renderer never draws: frame_post_draw would never come.
		printerr("screens: no screenshot headless (run under xvfb-run with --rendering-driver opengl3: npm run shot)")
		refused = 3
		return false
	if args.capture != "":
		return await _run_capture()
	# A name both tables hold (couch, controls: a lock shot and a TS scenario): the group with a folder `--out`, the
	# scenario's one shot with a .png path.
	if TS_SCENARIOS.has(args.scenario) and not (SCENARIOS.has(args.scenario) and args.out.ends_with(".png")):
		return await _run_group()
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


## The pixel lock's capture `--capture` (automation/captures.gd): its recipe, every shot of it saved into the folder
## `--out` names as `<shot>.png`. Fails when the capture is not in the list, `--out` is a .png path, or a shot of the
## capture was not saved.
func _run_capture() -> bool:
	var c: Dictionary = LockCaptures.capture(args.capture)
	if c.is_empty():
		var ids: Array[String] = []
		for k: Dictionary in LockCaptures.CAPTURES:
			ids.append(k["id"])
		return fail("screens: no capture \"%s\" (%s)" % [args.capture, ", ".join(ids)])
	if args.out == "" or args.out.ends_with(".png"):
		return fail("screens: --capture needs --out=<a folder>")
	_group_dir = args.out
	var ok: bool = await Callable(self, c["recipe"]).call()
	for s: String in c["shots"]:
		if ok and not _saved_names.has(s):
			ok = fail("screens: the capture %s took no shot \"%s\"" % [args.capture, s])
	return ok


## A scenario of scripts/screenshot.mjs or of the environment and exit scripts (TS_SCENARIOS): its helper loaded by its
## path and made (a ScreensPage), its method played, every shot saved under group_dir. Fails when `--out` is a .png path
## or no shot was saved.
func _run_group() -> bool:
	if args.out == "" or args.out.ends_with(".png"):
		return fail("screens: the TS scenario %s needs --out=<the shots' root folder> (docs/screens)" % args.scenario)
	var spec: Array = TS_SCENARIOS[args.scenario]
	var script: GDScript = load(spec[0]) as GDScript
	if script == null or not script.can_instantiate():
		return fail("screens: the helper %s does not load" % spec[0])
	var helper: Object = script.new(self)
	if not helper.has_method(spec[1]):
		return fail("screens: %s has no %s" % [spec[0], spec[1]])
	_group_dir = group_dir(args.scenario)
	var ok: bool = await Callable(helper, spec[1]).call()
	if ok and _saved == 0:
		return fail("screens: %s took no shot" % args.scenario)
	return ok


## Where a TS scenario's shots go, as the TS script computes its OUT under docs/screens/, here under `--out`:
## - scripts/screenshot.mjs: [landscape/ when held sideways (--landscape, or a --size wider than tall)][<W>x<H>/ for a
##   --size other than the default windows][art-new/ with --art=new];
## - `environments` (scripts/capture_environment_screens.mjs): environments/ (its shots are named <bank>/<label>;
##   landscape/environments/ held sideways, which the TS's script never is);
## - `exits` (scripts/captureExitLandmarks.mjs): [landscape/]exits/, or exits-new/ with --art=new.
func group_dir(group: String) -> String:
	var sideways: bool = args.landscape or (args.size != Vector2i.ZERO and args.size.x > args.size.y)
	var parts: Array[String] = [args.out]
	if group == "environments":
		# The TS's script has no sideways run (its viewport is fixed upright): a sideways run here goes apart.
		if sideways:
			parts.append("landscape")
		parts.append("environments")
	elif group == "exits":
		if sideways:
			parts.append("landscape")
		parts.append("exits-new" if args.art == "new" else "exits")
	else:
		if sideways:
			parts.append("landscape")
		if args.size != Vector2i.ZERO and not DEFAULT_WINDOWS.has(args.size):
			parts.append("%dx%d" % [args.size.x, args.size.y])
		if args.art == "new":
			parts.append("art-new")
	var out: String = parts[0]
	for k: int in range(1, parts.size()):
		out = out.path_join(parts[k])
	return out


## The run's stream seeded again (`--seed`, else 1): a fresh page's, as the harness seeds every page it opens.
func reseed() -> void:
	var seed_args: PackedStringArray = PackedStringArray()
	if args.seed_value != "":
		seed_args.append("--seed=" + args.seed_value)
	SvRandom.seed_from_args(seed_args)


## `__sv.flow.story`: the full game's StoryFlow (Sv's, untyped: the edition has none), or null.
func game_story() -> Variant:
	var bridge: Node = Runner.sv()
	return bridge.get("story") if bridge != null else null


## Where the shot `shot_name` goes: `--out` itself when it is a .png path (only the scenario's own shot), otherwise
## `<out>/<shot>[-landscape].png` (a capture's or a TS scenario's: `<group_dir>/<shot>.png`); "" when this shot is not
## saved.
func out_path(shot_name: String) -> String:
	if _group_dir != "":
		return _group_dir.path_join(shot_name + ".png")
	if args.out.ends_with(".png"):
		return args.out if shot_name == _wanted else ""
	var suffix: String = LANDSCAPE_SUFFIX if args.scenario.ends_with(LANDSCAPE_SUFFIX) else ""
	return args.out.path_join(shot_name + suffix + ".png")


## Renders without stepping, waits until the frame is drawn and saves the logical view (h.shot of the TS's recipes).
## False when the file could not be written. The line it prints ends with the random draws so far (SvRandom.draws
## after the render: the harness's `capture` returns `window.__harness.draws` there) and, for a shot the pixel lock
## takes, the lock's own count (`lock_draws`, on the lock's page: `_lock_page`), with DIFFERENT when the two differ.
## During the port a different count failed the shot (the recipe was not at the TS's moment on the TS's stream: the
## lock's counts were the TS's). Since the switch-over docs/baselines/captures.json is the Godot lock's own record, so
## a different count is only noted here: `npm run lock -- check` fails it, and `npm run lock -- record` writes the new
## one after a deliberate change.
func shot(shot_name: String) -> bool:
	sv_step(0)
	var draws: int = SvRandom.draws
	await Runner.tree_of().process_frame
	await RenderingServer.frame_post_draw
	var lock: int = ScreensRunner.lock_draws(shot_name) if _lock_page() else -1
	var path: String = out_path(shot_name)
	if path == "":
		return true
	var image: Image = game.logical_view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var dir: String = path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var err: Error = image.save_png(path)
	var lock_note: String = ""
	if lock >= 0:
		lock_note = "; the lock's %d%s" % [lock, "" if lock == draws else ": DIFFERENT"]
	print("shot %s %dx%d -> %s%s (draws %d%s)" % [shot_name, image.get_width(), image.get_height(), path,
		"" if err == OK else " (error %d)" % err, draws, lock_note])
	if err != OK:
		return fail("screens: %s could not be written (error %d)" % [path, err])
	_saved += 1
	_saved_names.append(shot_name)
	return true


## Whether this run is the pixel lock's page, where its draw counts hold (the TS harness's openStepped was: the phone
## upright at 400 x 860, Math.random seeded with 1, the full game, no URL option but those a recipe sets itself).
func _lock_page() -> bool:
	return (not args.scenario.ends_with(LANDSCAPE_SUFFIX) and not Edition.is_greenzone()
		and (args.seed_value == "" or args.seed_value == "1")
		and (args.size == Vector2i.ZERO or args.size == Vector2i(400, 860))
		and args.art == "" and args.world == "" and args.difficulty == "" and args.play_as == ""
		and args.level == "")


## The random draws the pixel lock counted at its shot `shot_name` (docs/baselines/captures.json, scripts/godot/lock.mjs:
## the shot's "<sha256> draws N"), or -1 when the lock takes no such shot or the file is not there (a run outside a
## checkout).
static func lock_draws(shot_name: String) -> int:
	var root: String = ProjectSettings.globalize_path("res://")
	var path: String = root.path_join("../docs/baselines/captures.json").simplify_path()
	if not FileAccess.file_exists(path):
		return -1
	var parsed: Variant = JsJson.parse(FileAccess.get_file_as_string(path))
	if JsJson.failed(parsed) or not parsed is Dictionary or not (parsed as Dictionary).get(shot_name) is String:
		return -1
	var words: PackedStringArray = ((parsed as Dictionary)[shot_name] as String).split(" ")
	if words.size() != 3 or words[1] != "draws" or not words[2].is_valid_int():
		return -1
	return words[2].to_int()


## scripts/lockCaptures.mjs, capture `options` (shots "options" and "controls"), step for step: OPTIONS opened by the
## title's `actions.options()`, then CONTROLS by its row.
func recipe_options() -> bool:
	step(30)
	var open_options: Callable = top_action("options")
	if not open_options.is_valid():
		return fail("the boot scene (%s) has no actions[\"options\"]: the screens start from the title (TitleScene)"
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


## The DEBUG menu (no TS twin, README D13): 30 steps of the title, then the menu opened over it (Flow.open_debug, as a
## finger held on the logo or F2 opens it) and 30 steps more.
func recipe_debug_menu() -> bool:
	step(30)
	var f: Flow = flow() as Flow
	if f == null or top_kind() != "TitleScene":
		return fail("the game did not boot on the full game's title (%s)" % top_kind())
	f.open_debug()
	step(30)
	if top_kind() != "DebugMenuScene":
		return fail("the DEBUG menu did not open (%s)" % top_kind())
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
## stick held up STAGE_HOLD_STEPS steps, STAGE_AFTER steps) and the shot.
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


# --- phase 05: the Green Zone walk (scripts/lockCaptures.mjs's gz-* recipes that need no title or overlay) ----------

## The walk as `?skip=game` opens it at boot (main.ts's `flow.play(level.number)`, LEVEL_1; main.gd's `--skip=game`):
## Runner.play_fresh_walk (the run's stream seeded again: the boot's title drew numbers the TS's `?skip=game` page never
## drew), so the walk starts on the TS's stream. False (and a failure) when it is not on top.
func start_walk() -> bool:
	if not play_fresh_walk():
		return fail("no flow to play the walk (%s)" % top_kind())
	if top_kind() != "GameScene":
		return fail("the walk did not open (%s)" % top_kind())
	return true


## The walk's scene (`__sv.scene()`: Sv.scene, the flow's current).
func walk_scene() -> GameScene:
	var bridge: Node = Runner.sv()
	var s: Variant = bridge.call("scene") if bridge != null else game.scenes.top
	return s as GameScene if s is GameScene else null


## The lock's `hold(h, x, y, n)`: a movement vector held (Input.override, no RUN) for `n` steps, then let go.
func hold(x: float, y: float, n: int) -> void:
	game.input.override = SvInput.Override.new(x, y)
	step(n)
	game.input.override = null


## The harness's `stepUntil(page, pred, { max, batch, what })` (scripts/harness.mjs): `pred` asked before each batch of
## `batch` steps (one `__sv.step(batch)`, one render); true once it holds, false (and a failure: the TS throws "<what>:
## not reached in <max> steps") once `max` steps went by without it.
func until(pred: Callable, what: String, max_steps: int = 3600, batch: int = 10) -> bool:
	var done: int = 0
	while true:
		if pred.call():
			return true
		if done >= max_steps:
			return fail("%s: not reached in %d steps" % [what, max_steps])
		sv_step(batch)
		done += batch
	return false


## scripts/lockCaptures.mjs, capture `gz-walk` (M1: walking up the path, then behind a tree, the occlusion fade), shots
## gz-walk and gz-behind-tree, step for step.
func recipe_gz_walk() -> bool:
	if not start_walk():
		return false
	step(18)
	hold(0, -0.7, 90)
	hold(0.7, 0, 24)
	step(24)
	if not await shot("gz-walk"):
		return false
	var s: GameScene = walk_scene()
	var p: Zampano = s.player
	var trees: Array = []
	for t: GameMap.MapProp in s.map.props:
		if t.kind == "tree":
			trees.append(t)
	StableSort.sort(trees, func(a: GameMap.MapProp, b: GameMap.MapProp) -> float:
		return JsMath.hypot(a.x - p.gx, a.y - p.gy) - JsMath.hypot(b.x - p.gx, b.y - p.gy))
	if trees.is_empty():
		return fail("the park has no tree")
	var tree: GameMap.MapProp = trees[0]
	s.teleport(tree.x - 0.62, tree.y - 0.62)
	s.player.face("NW")
	step(42)
	return await shot("gz-behind-tree")


## scripts/lockCaptures.mjs, capture `gz-digestion` (M2: the HUD, treats eaten until the digestion warning, a poop on
## the path, pee cleaning), shots gz-hud, gz-warning, gz-poop and gz-pee, step for step.
func recipe_gz_digestion() -> bool:
	if not start_walk():
		return false
	step(18)
	hold(0, -0.7, 54)
	step(18)
	if not await shot("gz-hud"):
		return false
	for k: int in 60:
		var s: GameScene = walk_scene()
		var warned: bool = false
		if s.rules.digestion.warning:
			warned = true
		else:
			var p: Zampano = s.player
			var near: Array = s.rules.treats.duplicate()
			StableSort.sort(near, func(a: Items.Treat, b: Items.Treat) -> float:
				return JsMath.hypot(a.gx - p.gx, a.gy - p.gy) - JsMath.hypot(b.gx - p.gx, b.gy - p.gy))
			if near.is_empty():
				return fail("no treat left to eat before the digestion warning")
			var t: Items.Treat = near[0]
			s.teleport(t.gx + 0.05, t.gy + 0.05)
		if warned:
			break
		step(27 if k < 4 else 9)
	step(18)
	var scene: GameScene = walk_scene()
	var m: GameMap = scene.map
	var pl: Zampano = scene.player
	var best_i: int = -1
	var best_j: int = -1
	var best_d: float = 0.0
	for j: int in m.height:
		for i: int in m.width:
			if m.ground_at(i, j) == 2:  # 2: Ground.PATH, as the recipe writes it
				var d: float = JsMath.hypot(i + 0.5 - pl.gx, j + 0.5 - pl.gy)
				if best_i < 0 or d < best_d:
					best_i = i
					best_j = j
					best_d = d
	scene.teleport(best_i + 0.5, best_j + 0.5)
	step(72)
	if not await shot("gz-warning"):
		return false
	step(138)
	if not await shot("gz-poop"):
		return false
	step(72)
	press("pee", 27)
	return await shot("gz-pee")


## scripts/lockCaptures.mjs, capture `gz-attack` (M4: the scripted attack with Bagnaskiz, barking him away, a cat and a
## magnet ball), shots gz-attack-title, gz-attack, gz-bark and gz-cat-ball, step for step. The TS's
## `s.threats.catTimer = 0` and `ballTimer` are Threats' `_cat_timer` and `_ball_timer`.
func recipe_gz_attack() -> bool:
	if not start_walk():
		return false
	step(18)
	var s: GameScene = walk_scene()
	if s.ambush != null:
		s.ambush.skip()
	var m: GameMap = s.map
	var d0: float = m.exit_distance[m.index(m.start_tile.i, m.start_tile.j)]
	var best_i: int = -1
	var best_j: int = -1
	var best_err: float = 0.0
	for j: int in m.height:
		for i: int in m.width:
			if m.ground_at(i, j) != 2:
				continue
			var d: float = m.exit_distance[m.index(i, j)]
			var err: float = absf(d - d0 * 0.28)
			if best_i < 0 or err < best_err:
				best_i = i
				best_j = j
				best_err = err
	s.teleport(best_i + 0.5, best_j + 0.5)
	step(54)
	if not await shot("gz-attack-title"):
		return false
	step(210)
	if not await shot("gz-attack"):
		return false
	for k: int in 3:
		s = walk_scene()
		var pug: Critters.Bagnaskiz = s.threats.pug
		if pug != null:
			m = s.map
			for o: Array in BARK_OFFSETS:
				var dx: float = o[0]
				var dy: float = o[1]
				if m.is_walkable(floori(pug.gx + dx), floori(pug.gy + dy)):
					s.teleport(pug.gx + dx, pug.gy + dy)
					break
			Runner.sv().call("face_toward", pug.gx, pug.gy)
		press("bark", 7 if k == 2 else 42)
		if k == 2 and not await shot("gz-bark"):
			return false
	step(48)
	s = walk_scene()
	m = s.map
	# The map's dirt is read afresh at each tile (a packed array is a value: clean() changes the map's own).
	for k: int in m.dirt.size():
		if m.dirt[k] > 0:
			m.clean((k % m.width) + 0.5, floori(float(k) / float(m.width)) + 0.5, 0.1)
	step(150)
	s = walk_scene()
	s.threats._cat_timer = 0
	s.threats._ball_timer = 0
	step(72)
	return await shot("gz-cat-ball")


## Where gz-attack puts Zampano beside Bagnaskiz to bark (grid offsets from the pug), in the recipe's order.
const BARK_OFFSETS: Array[Array] = [[1.4, 0.0], [-1.4, 0.0], [0.0, 1.4], [0.0, -1.4], [1.0, 1.0], [-1.0, -1.0]]


## Whether the walk's voices show a line with COMING or READY (the gz-ambush recipe's first `until`): a text of
## `fx.voices.root`'s children shown, one of its spans matching /COMING|READY/.
func voices_heard() -> bool:
	var s: GameScene = walk_scene()
	for c: Node in s.fx.voices.root.get_children():
		var text: PixelText = c as PixelText
		if text == null or not text.visible:
			continue
		for span: Variant in text.content:
			var words: String = str((span as Dictionary).get("text", "")) if span is Dictionary else ""
			if words.contains("COMING") or words.contains("READY"):
				return true
	return false


## The walk's `debugState().ambush` (null when the walk has no ambush: "null" here).
func ambush_phase() -> String:
	var phase: Variant = walk_scene().debug_state()["ambush"]
	return phase if phase is String else "null"


## scripts/lockCaptures.mjs, capture `gz-ambush` (the band's ambush half way: voices, waiting, NOW!, the rush, the
## fright, after), its six shots, step for step (its `until`s with their max and batch).
func recipe_gz_ambush() -> bool:
	if not start_walk():
		return false
	step(72)
	walk_scene().teleport(58.9, 57.5)
	if not until(voices_heard, "their voices", 240):
		return false
	if not await shot("gz-ambush-voices"):
		return false
	walk_scene().teleport(51.1, 48.6)
	step(144)
	if not await shot("gz-ambush-waiting"):
		return false
	game.input.override = SvInput.Override.new(0, -0.7)
	if not until(func() -> bool: return ambush_phase() != "voices", "NOW!", 240, 3):
		return false
	game.input.override = null
	step(12)
	if not await shot("gz-ambush-now"):
		return false
	step(15)
	if not await shot("gz-ambush-rush"):
		return false
	if not until(func() -> bool: return ambush_phase() == "scare", "the fright", 240, 3):
		return false
	step(78)
	if not await shot("gz-ambush-scare"):
		return false
	if not until(func() -> bool: return ambush_phase() == "done", "the band gone", 600, 3):
		return false
	step(24)
	return await shot("gz-ambush-after")


## scripts/lockCaptures.mjs, capture `gz-art-new` (the other art bank: the Green Zone walk in ART: NEW), shot
## gz-walk-art-new, step for step (phase 15): the TS's `?skip=game&art=new` is the bank "new" loaded for the run (the
## bank fresh settings start with: nothing to load then), then the walk; 18 steps, the stick held at (0, -0.7) for 90,
## 24 steps, the shot.
func recipe_gz_art_new() -> bool:
	if EnvironmentArt.environment_art_bank() != "new":
		EnvironmentArt.preload_environment_art("new")
	if not start_walk():
		return false
	step(18)
	hold(0, -0.7, 90)
	step(24)
	return await shot("gz-walk-art-new")


## scripts/lockCaptures.mjs, capture `gz-world-curved` (OPTIONS > WORLD, a trial: the Green Zone walk curved), shot
## gz-walk-curved, step for step: the TS's `?skip=game&world=curved` is the WORLD look of the run set to curved (as
## `--world=curved` sets Game.world_look), then the walk; 18 steps, the stick held at (0, -0.7) for 90, 24 steps, the
## shot. Sideways (`gz-walk-curved-landscape`) the same recipe in a window held sideways.
func recipe_gz_world_curved() -> bool:
	game.world_look = "curved"
	if not start_walk():
		return false
	step(18)
	hold(0, -0.7, 90)
	step(24)
	return await shot("gz-walk-curved")


# --- phase 06: the title and the walk's screens ------------------------------------------------------------------------

## scripts/lockCaptures.mjs, capture `title` (shot "title"): the boot's title, 120 steps, the shot. In the full game.
func recipe_title() -> bool:
	if Edition.is_greenzone():
		return fail("screens: %s is the full game's title (the edition's is edition-title)" % args.scenario)
	step(120)
	if top_kind() != "TitleScene":
		return fail("the game did not boot on the title (%s)" % top_kind())
	return await shot("title")


## scripts/lockCaptures.mjs, capture `art-new` (shot "art-new-title", the TS at `?art=new`): the title drawn in the
## vibrant bank. The runner's boot drew its title in the bank the run chose; unless that is "new", the bank is loaded and
## the title built again (WalkFlow.toTitle) on a fresh stream (Runner.play_fresh_walk's reseed: the TS's page boots at
## `?art=new`), then 120 steps and the shot.
func recipe_art_new_title() -> bool:
	if EnvironmentArt.environment_art_bank() != "new":
		EnvironmentArt.preload_environment_art("new")
		var seed_args: PackedStringArray = PackedStringArray()
		if args.seed_value != "":
			seed_args.append("--seed=" + args.seed_value)
		SvRandom.seed_from_args(seed_args)
		flow().to_title()
	step(120)
	if top_kind() != "TitleScene":
		return fail("the title did not open (%s)" % top_kind())
	return await shot("art-new-title")


## The Green Zone test edition's title (no lock capture: its TS twin is scripts/godot/ts_shots.mjs's edition-title, a
## GreenZoneFlow's title in the TS page): run with --edition=greenzone (screens.sh does for the edition- names), 120
## steps, the shot.
func recipe_edition_title() -> bool:
	if not Edition.is_greenzone():
		return fail("screens: %s needs --edition=greenzone" % args.scenario)
	step(120)
	if top_kind() != "TitleScene":
		return fail("the edition did not boot on its title (%s)" % top_kind())
	return await shot("edition-title")


## scripts/lockCaptures.mjs, capture `gz-flow` (M3: title, NEW GAME, the Green Zone card, the briefing, the walk, the
## pause, the snap, the level end), shots gz-card, gz-briefing, gz-pause, gz-snap, gz-supervillained, gz-level-end, step
## for step (phase 09: the story's 1.0 as the TS reaches it): 90 steps of the boot's title; NEW GAME by a continue press
## (the title's first row; Flow's newGame with no saved story: the story's 1.0 card at a glitch's midpoint) and 108
## steps, the card; a tap on it (the walk's briefing at a glitch's midpoint: Flow.playGreenZone) and 84 steps, the
## briefing; then the walk (`_gz_flow_walk`), played as the story's 1.0: its pause has SKIP SCENE and its Level End
## CONTINUE, as the baselines show. The full game only (the edition has no story).
func recipe_gz_flow() -> bool:
	if Edition.is_greenzone():
		return fail("screens: %s is the full game's (the story's 1.0)" % args.scenario)
	step(90)
	if top_kind() != "TitleScene":
		return fail("the game did not boot on the title (%s)" % top_kind())
	press("confirm", 108)
	if top_kind() != "StoryCardScene":
		return fail("NEW GAME did not show the story's card (%s)" % top_kind())
	if not await shot("gz-card"):
		return false
	game.input.push_tap(108, 250)
	step(84)
	if top_kind() != "BriefingScene":
		return fail("the card did not open the briefing (%s)" % top_kind())
	if not await shot("gz-briefing"):
		return false
	return await _gz_flow_walk()


## The walk's screens sideways (gz-briefing-landscape, gz-pause-landscape, gz-level-end-landscape): phase 06's recipe,
## whose TS twin is scripts/godot/ts_shots.mjs's `flow` (no lock capture is sideways; the same calls in the TS page):
## the full game's flow opens the briefing as the story's 1.0 does (WalkFlow.playWithBriefing under a glitch), with a
## tap first so the hint is the touch one as there, then the lock's `gz-flow` steps from the briefing on (the walk
## outside the story: no SKIP SCENE, no CONTINUE, as the twin).
func recipe_gz_flow_walk() -> bool:
	step(90)
	if not _open_briefing():
		return false
	step(84)
	if not await shot("gz-briefing"):
		return false
	return await _gz_flow_walk()


## The lock's `gz-flow` from the briefing on: a tap on it and 30 steps (the walk), the stick held up 30 steps, MENU and
## 24 steps, the pause; Back and 18 steps; 10 coins and Zampano put by the exit, the stick held up until the snap
## (batches of 2), let go, 4 steps, the snap; 42 steps, the logo; until Level End, 252 steps, Level End.
func _gz_flow_walk() -> bool:
	game.input.push_tap(108, 250)
	step(30)
	hold(0, -0.7, 30)
	press("menu", 24)
	if top_kind() != "PauseScene":
		return fail("the pause menu did not open (%s)" % top_kind())
	if not await shot("gz-pause"):
		return false
	press("back", 18)
	var s: GameScene = walk_scene()
	s.rules.stats.coins = 10
	s.teleport(s.map.exit.x + 1.2, s.map.exit.y + 1.2)
	game.input.override = SvInput.Override.new(0, -0.7)
	if not until(func() -> bool: return top_kind() == "SupervillainedScene", "the snap", 900, 2):
		return false
	game.input.override = null
	step(4)
	if not await shot("gz-snap"):
		return false
	step(42)
	if not await shot("gz-supervillained"):
		return false
	if not until(func() -> bool: return top_kind() == "LevelEndScene", "the level end", 900):
		return false
	step(252)
	return await shot("gz-level-end")


## The walk's Game Over (no lock capture; scripts/screenshot.mjs's `m4` and the TS twin of ts_shots.mjs): the briefing
## as recipe_gz_flow_walk opens it, the walk started, then starving twice (hunger 0.01, Zampano not invulnerable), Game
## Over and 90 steps.
func recipe_gz_game_over() -> bool:
	step(90)
	if not _open_briefing():
		return false
	step(84)
	game.input.push_tap(108, 250)
	step(30)
	for k: int in 2:
		var s: GameScene = walk_scene()
		s.player.invulnerable = 0
		s.rules.hunger.value = 0.01
		step(54)
	if not until(func() -> bool: return top_kind() == "GameOverScene", "the game over", 900):
		return false
	step(90)
	return await shot("gz-game-over")


## The briefing over the frozen park: the full game's flow opens it as the story's 1.0 does (playWithBriefing at a
## glitch's midpoint) after a tap on the title's empty top corner (the TS's page had tapped its card: the touch hint);
## the edition's PLAY by a tap on its row. False (and a failure) when it did not open.
func _open_briefing() -> bool:
	var f: WalkFlow = flow()
	if f == null or top_kind() != "TitleScene":
		return fail("the game is not on its title (%s)" % top_kind())
	var title: TitleScene = top() as TitleScene
	if Edition.is_greenzone():
		var r: Depth.Rect = title.menu.row_rect(row_index(title.menu, "PLAY"))
		game.input.push_tap(r.x + r.w / 2, r.y + r.h / 2)
	else:
		game.input.push_tap(4, 4)
		step(1)
		f.glitch(func() -> void: f.play_with_briefing(1))
	step(24)
	if top_kind() != "BriefingScene":
		step(30)
	if top_kind() != "BriefingScene":
		return fail("the briefing did not open (%s)" % top_kind())
	return true


# --- phase 07: DEBUG > STORY UI (automation/story_ui_scene.gd) -----------------------------------------------------------

## The KeyboardEvent.codes StoryUiScene.INPUTS presses, as Godot's keys (KeyboardDevice.code_of gives them back).
const STORY_UI_KEYS: Dictionary[String, Key] = {"Enter": KEY_ENTER}


## scripts/lockCaptures.mjs, capture `story-1.1` (1.1: the sand bucket on his head; standing still, the visor slides
## down; walking pushes it up), shots story-1.1-visor and story-1.1-walking, step for step: the page at `?story=1.1`
## (open_story_page: since phase 09 on the page's stream, the title's draws gone, as the baselines' draw counts show);
## `skipTo(h, ['WalkStep'])` skips the steps (skip_to: debug_skip, 6 steps apart) until the running one is the walk.
func recipe_story_1_1() -> bool:
	if not open_story_page("1.1"):
		return false
	step(30)
	if not skip_to(["WalkStep"] as Array[String]):
		return false
	step(150)
	var visor: float = (game.scenes.top as StoryScene).visor
	if not (visor > 0.5):
		return fail("the visor is not down (%s)" % JsNumber.to_str(visor))
	if not await shot("story-1.1-visor"):
		return false
	hold(0.5, -0.5, 90)
	return await shot("story-1.1-walking")


# --- phase 10: levels 2 and 3 (scripts/lockCaptures.mjs's story-2.1, story-2.3, stage('3.4'), story-3.4-globe) -------

## scripts/lockCaptures.mjs, capture `story-2.1` (2.1: the great helm; standing still, the visor slides down), shot
## story-2.1-helm, step for step: the page at `?story=2.1` (open_story_page), 30 steps, skipped on to the walk
## (skip_to), 150 steps, the visor down, the shot.
func recipe_story_2_1() -> bool:
	if not open_story_page("2.1"):
		return false
	step(30)
	if not skip_to(["WalkStep"] as Array[String]):
		return false
	step(150)
	var visor: float = (game.scenes.top as StoryScene).visor
	if not (visor > 0.5):
		return fail("the visor is not down (%s)" % JsNumber.to_str(visor))
	return await shot("story-2.1-helm")


## scripts/lockCaptures.mjs, capture `story-2.3` (2.3: after the second pickup, the cut-in that once left the walk
## without its controls), shot story-2.3-second-pickup, step for step: the page at `?story=2.3`, 30 steps, skipped on to
## the second walk, 30 steps; for the markers '2' and '3': Zampano put on it (toMarker), 30 steps, continue pressed
## until the walk is the current step again (backToWalk); 30 steps, the walk wanting its controls, the shot.
func recipe_story_2_3() -> bool:
	if not open_story_page("2.3"):
		return false
	step(30)
	if not skip_to(["WalkStep"] as Array[String], 2):
		return false
	step(30)
	for m: String in ["2", "3"]:
		if not to_marker(m):
			return false
		step(30)
		if not back_to_walk():
			return false
	step(30)
	if not (game.scenes.top as StoryScene).controls_wanted:
		return fail("the walk has no controls after the second pickup")
	return await shot("story-2.3-second-pickup")


## scripts/lockCaptures.mjs's `stage('3.4')` (a story stage: its first walk, mini-game or choice, 54 steps in), shot
## story-3.4: the page at `?story=3.4`, 30 steps, skipped on to a WalkStep, MiniGameStep or AskStep, 54 steps, the shot.
func recipe_story_3_4() -> bool:
	return await _story_stage("3.4", 54, "story-3.4")


## `stage('3.4', 54, 'new')`: the same at `?story=3.4&art=new` (the vibrant bank loaded first, when the run's is not).
func recipe_story_3_4_new() -> bool:
	if EnvironmentArt.environment_art_bank() != "new":
		EnvironmentArt.preload_environment_art("new")
	return await _story_stage("3.4", 54, "story-3.4-new")


## scripts/lockCaptures.mjs, capture `story-3.4-globe` (OPTIONS > WORLD, a trial: a story stage on the globe), the page
## at `?story=3.4&world=globe` (the run's WORLD look set to globe first, as `--world=globe`), then as stage('3.4').
func recipe_story_3_4_globe() -> bool:
	game.world_look = "globe"
	return await _story_stage("3.4", 54, "story-3.4-globe")


## A stage of levels 2 and 3 (phase 10; ENV_SHOTS; its TS twin ts_shots.mjs's envShot, step for step): the art bank
## of the name loaded when the run's is another, the page at `?story=<id>&art=<bank>` (open_story_page), 30 steps, then
## the scene skipped on (debug_skip, 6 steps) until its stage is the one named (at most 100 times), the dialogue box and
## the cards hidden, Zampano put at the place given (the camera snapped on him), ENV_AFTER steps, the shot (named as the
## scenario without its sideways suffix).
func recipe_env() -> bool:
	var rest: String = _wanted.trim_prefix("env-")
	var bank: String = rest.get_slice("-", 0)
	var label: String = rest.substr(bank.length() + 1)
	if not ENV_SHOTS.has(label) or (bank != "new" and bank != "current"):
		return fail("screens: no stage shot %s" % _wanted)
	var spec: Array = ENV_SHOTS[label]
	if EnvironmentArt.environment_art_bank() != bank:
		EnvironmentArt.preload_environment_art(bank)
	if not open_story_page(spec[0]):
		return false
	step(30)
	var actual: String = ""
	for k: int in 100:
		var t: SvScene = top()
		actual = (t as StoryScene).map_key if t is StoryScene else ""
		if actual == spec[1]:
			break
		if t == null or not t.has_method("debug_skip"):
			break
		t.call("debug_skip")
		step(6)
	if actual != spec[1]:
		return fail("expected the stage %s, got %s" % [spec[1], actual])
	var s: StoryScene = top() as StoryScene
	s.dialogue.visible = false
	s.cards.visible = false
	var at: Variant = spec[2]
	if at != null:
		var gx: float = float(at[0])
		var gy: float = float(at[1])
		if not s.world.map.is_walkable(floori(gx), floori(gy)):
			return fail("(%s, %s) is not walkable on %s" % [JsNumber.to_str(gx), JsNumber.to_str(gy), spec[1]])
		s.player.set_grid_position(gx, gy)
		s.world.snap_camera()
	if EnvironmentArt.environment_art_bank() != bank:
		return fail("the art bank is %s, not %s" % [EnvironmentArt.environment_art_bank(), bank])
	step(ENV_AFTER)
	return await shot(_wanted)


# --- phase 11: level 4's stage and the mini-games' boards ---------------------------------------------------------------

## scripts/lockCaptures.mjs's `stage('4.1')`, shot story-4.1: the page at `?story=4.1`, 30 steps, skipped on to a
## WalkStep, MiniGameStep or AskStep (4.1's first is the errand's walk on the quays), 54 steps, the shot.
func recipe_story_4_1() -> bool:
	return await _story_stage("4.1", 54, "story-4.1")


# --- phase 12: levels 5 and 6's stages, the word boards and the flying bridge -------------------------------------------

## scripts/lockCaptures.mjs's `stage('5.4')`, shot story-5.4: the page at `?story=5.4`, 30 steps, skipped on to a
## WalkStep, MiniGameStep or AskStep (5.4's first is the letter: the envoy's line before it skipped), 54 steps, the shot.
## story-5.4-landscape: the same held sideways (no lock shot: its TS twin is ts_shots.mjs's, the page turned first).
func recipe_story_5_4() -> bool:
	return await _story_stage("5.4", 54, "story-5.4")


## `stage('6.2')`, shot story-6.2: the same at `?story=6.2` (its first is the walk that follows the talk from the cook,
## the rumour after it); story-6.2-landscape held sideways (ts_shots.mjs's twin).
func recipe_story_6_2() -> bool:
	return await _story_stage("6.2", 54, "story-6.2")


## `stage('6.3')`, shot story-6.3: the same at `?story=6.3` (its first is the walk behind Pierre to the other camp).
func recipe_story_6_3() -> bool:
	return await _story_stage("6.3", 54, "story-6.3")


# --- phase 13: level 7's stages (the city) -------------------------------------------------------------------------------

## scripts/lockCaptures.mjs's `stage('7.1')`, shot story-7.1: the page at `?story=7.1`, 30 steps, skipped on to a
## WalkStep, MiniGameStep or AskStep (7.1's first is the look from the quay's west end, the city in saturated
## colour: the bleach, negative), 54 steps, the shot. story-7.1-landscape: the same held sideways (no lock shot: its TS
## twin is ts_shots.mjs's, the page turned first).
func recipe_story_7_1() -> bool:
	return await _story_stage("7.1", 54, "story-7.1")


## `stage('7.5')`, shot story-7.5: the same at `?story=7.5` (its first is the walk that carries the chests out of the
## palace); story-7.5-landscape held sideways (ts_shots.mjs's twin).
func recipe_story_7_5() -> bool:
	return await _story_stage("7.5", 54, "story-7.5")


## scripts/lockCaptures.mjs, capture `story-7.5-fog` (the smoke and the fire, leading the woman home), step for step: the
## page at `?story=7.5`, 30 steps, then at most 80 times: when the story scene's fog is over 0 and its running step (its
## debug_state's `step`) is a WalkStep, on; else skipped on (debug_skip, 6 steps); then 90 steps, the fog checked (over
## 0, else a failure: the TS throws), the shot.
func recipe_story_7_5_fog() -> bool:
	if not open_story_page("7.5"):
		return false
	step(30)
	for k: int in 80:
		var t: SvScene = top()
		if not t is StoryScene:
			return fail("no story scene (%s)" % top_kind())
		var s: StoryScene = t as StoryScene
		if s.fog > 0.0 and s.debug_state().get("step") == "WalkStep":
			break
		s.debug_skip()
		step(6)
	step(90)
	var last: SvScene = top()
	var fog: float = (last as StoryScene).fog if last is StoryScene else 0.0
	if not fog > 0.0:
		return fail("no fog (%s)" % JsNumber.to_str(fog))
	return await shot("story-7.5-fog")


# --- phase 14: level 8's stage and the ending cards ---------------------------------------------------------------------

## scripts/lockCaptures.mjs's `stage('8.1')`, shot story-8.1: the page at `?story=8.1`, 30 steps, skipped on to a
## WalkStep, MiniGameStep or AskStep (8.1's first is the errand's walk: the scraps of the dream's places floating in the
## dark, the strays), 54 steps, the shot. story-8.1-landscape: the same held sideways (no lock shot: its TS twin is
## ts_shots.mjs's, the page turned first).
func recipe_story_8_1() -> bool:
	return await _story_stage("8.1", 54, "story-8.1")


## The ending's card (ENDING_SHOTS; its TS twin ts_shots.mjs's endingShot, step for step), shots ending-knight and
## ending-witness (and -landscape, in a window held sideways): the game booted on its title, the story's campaign
## replaced by one that ends as the shot says (`ending_state`; the TS page sets `__sv.flow.story.state`), then what
## StoryFlow does after the last scene, `_show_ending` (the TS's `showEnding`: the ending's card, StoryCards.ending_card
## of that campaign, over black, replacing the stack), ENDING_AFTER steps, the shot. The full game only.
func recipe_ending() -> bool:
	if Edition.is_greenzone():
		return fail("screens: %s is the full game's (the edition has no story)" % args.scenario)
	if not ENDING_SHOTS.has(_wanted):
		return fail("screens: no ending shot %s" % _wanted)
	var spec: Dictionary = ENDING_SHOTS[_wanted]
	var bridge: Node = Runner.sv()
	var story: Variant = bridge.get("story") if bridge != null else null
	if not story is StoryFlow:
		return fail("no story flow (Sv.story)")
	var flow_story: StoryFlow = story as StoryFlow
	var st: Dictionary = ScreensRunner.ending_state(spec)
	if CampaignRules.ending(st) != spec["ending"]:
		return fail("the campaign ends %s, not %s" % [CampaignRules.ending(st), spec["ending"]])
	flow_story.state = st
	flow_story._show_ending()
	if top_kind() != "StoryCardScene":
		return fail("the ending's card did not open (%s)" % top_kind())
	var sideways: bool = args.scenario.ends_with(LANDSCAPE_SUFFIX)
	check(sideways == (game.width > game.height), "the view is %sx%s" % [JsNumber.to_str(game.width),
		JsNumber.to_str(game.height)])
	step(ENDING_AFTER)
	if top_kind() != "StoryCardScene":
		return fail("the ending's card closed (%s)" % top_kind())
	return await shot(_wanted)


## A level entered fresh (SV-Bowl prompt 13, no TS twin: the TS showed the level's card and the scene's one after the
## other), shots story-entry and story-entry-landscape: the game booted on its title, the story's campaign replaced by one
## with level 1 finished, then what CONTINUE does (`_continue_story`): one card, LEVEL 2, its title and opening over 2.1's
## id, title and cue, on the level card's ground; ENDING_AFTER steps, the shot. The full game only.
func recipe_story_entry() -> bool:
	if Edition.is_greenzone():
		return fail("screens: %s is the full game's (the edition has no story)" % args.scenario)
	var bridge: Node = Runner.sv()
	var story: Variant = bridge.get("story") if bridge != null else null
	if not story is StoryFlow:
		return fail("no story flow (Sv.story)")
	var flow_story: StoryFlow = story as StoryFlow
	var st: Dictionary = CampaignRules.new_campaign()
	for sub: CampaignTypes.SubLevelDef in Chapters.CHAPTERS[0].sub_levels:
		CampaignRules.mark_complete(st, sub.id)
	flow_story.state = st
	flow_story._continue_story()
	if top_kind() != "StoryCardScene":
		return fail("the level's card did not open (%s)" % top_kind())
	var sideways: bool = args.scenario.ends_with(LANDSCAPE_SUFFIX)
	check(sideways == (game.width > game.height), "the view is %sx%s" % [JsNumber.to_str(game.width),
		JsNumber.to_str(game.height)])
	step(ENDING_AFTER)
	if top_kind() != "StoryCardScene":
		return fail("the level's card closed (%s)" % top_kind())
	return await shot(_wanted)


## The campaign an ending shot ends (ENDING_SHOTS' `spec`): a new one (CampaignRules.new_campaign()) with the spec's
## flags and meters set over its own and the book's values and marvels added, as ts_shots.mjs's endingShot builds it in
## the page (`Object.assign` on the flags and meters, `push` on the two lists).
static func ending_state(spec: Dictionary) -> Dictionary:
	var st: Dictionary = CampaignRules.new_campaign()
	var flags: Dictionary = st["flags"]
	var meters: Dictionary = st["meters"]
	var book: Dictionary = st["book"]
	for k: String in spec["flags"]:
		flags[k] = spec["flags"][k]
	for k: String in spec["meters"]:
		meters[k] = float(spec["meters"][k])
	(book["values"] as Array).append_array(spec["values"] as Array)
	(book["marvels"] as Array).append_array(spec["marvels"] as Array)
	return st


## The flying bridge's state as mg-bridge reads it before each step (its TS twin, ts_shots.mjs's `look`, reads the same in
## the page): the phase, the sea's clock, the wait, the needle, the men over, the next one's share of his way (crossT /
## CROSS_EACH), the mistakes, and `good`: a drop now (the key lands at the next step) bites with room to spare: the
## wait run out, the guard past (STORY.CHOICE_GUARD), the axe-man not about to move (axeT over 0.05 s), the end at least
## 0.02 above the crest, against an opening he does not hold, within half of BITE_X of its middle. {} when no
## BridgeGame runs.
func bridge_look() -> Dictionary:
	var st: MiniGame.MiniGameStep = mini_step()
	if st == null or not st.game is BridgeGame:
		return {}
	var g: BridgeGame = st.game as BridgeGame
	return ScreensRunner.bridge_state(g.s, g.cfg)


## bridge_look's reading of the bridge's state `s` under its rules `cfg` (the game's `s` and `cfg`), the twin of
## ts_shots.mjs's `look` (static: test_screens_recipes.gd checks the rule at each of its bounds).
static func bridge_state(s: FlyingBridge.BridgeState, cfg: Dictionary) -> Dictionary:
	var tip: FlyingBridge.Tip = FlyingBridge.tip_at(s.t, cfg)
	var openings: Array = cfg["OPENINGS"]
	var k: int = int(FlyingBridge.nearest_opening(tip.x, openings))
	var good: bool = (s.lock <= 0.0 and s.t >= Config.STORY.CHOICE_GUARD and s.axe_t > 0.05
		and tip.lift >= float(cfg["CREST"]) + 0.02 and float(k) != s.axe
		and absf(tip.x - float(openings[k])) < float(cfg["BITE_X"]) * 0.5)
	return {
		"phase": s.phase, "t": s.t, "lock": s.lock, "needle": s.needle, "crossed": s.crossed,
		"crossing": s.cross_t / float(cfg["CROSS_EACH"]), "misses": s.misses, "tears": s.tears, "good": good,
	}


## A bridge_look as the recipes print it (the TS twin prints the same text): the numbers to 6 decimals (toFixed);
## "no bridge" for {}.
static func bridge_line(b: Dictionary) -> String:
	if b.is_empty():
		return "no bridge"
	var parts: PackedStringArray = PackedStringArray()
	for key: String in ["t", "lock", "needle", "crossed", "crossing", "misses", "tears"]:
		parts.append("%s %s" % [key, JsMath.to_fixed(float(b[key]), 6)])
	return "%s, %s" % [b["phase"], ", ".join(parts)]


## mg-bridge's presses (its TS twin ts_shots.mjs's, step for step), decided before each step from bridge_look: on the
## drop, Space when a drop now bites with room to spare (`good`); held, the rope against the needle (ArrowLeft when it
## leans past MG_BRIDGE_LEAN to the right, ArrowRight past it to the left); until a man is over and the next is
## MG_BRIDGE_CROSSING of his way across (the shot: the bridge held with a man going over, the first's notice up). False
## (and a failure) when no bridge runs or that is not reached in MG_BRIDGE_MAX steps.
func bridge_held() -> bool:
	for k: int in MG_BRIDGE_MAX + 1:
		var b: Dictionary = bridge_look()
		if b.is_empty():
			return fail("no flying bridge running (%s)" % current_step())
		if b["phase"] == "hold" and float(b["crossed"]) >= 1.0 and float(b["crossing"]) >= MG_BRIDGE_CROSSING:
			print("screens: mg-bridge at step %d: %s" % [k, ScreensRunner.bridge_line(b)])
			return true
		if k == MG_BRIDGE_MAX:
			break
		if b["phase"] == "drop":
			if b["good"]:
				key_press("Space")
		elif absf(float(b["needle"])) > MG_BRIDGE_LEAN:
			key_press("ArrowLeft" if float(b["needle"]) > 0.0 else "ArrowRight")
		step(1)
	return fail("the flying bridge: no man halfway over in %d steps (%s)" % [MG_BRIDGE_MAX,
		ScreensRunner.bridge_line(bridge_look())])


## The `wait(ms)`s of a recipe in steps at 60 a second (the scenario's wall-clock waits, stepped): the fraction of a step
## left over carried to the next wait (in ms x 60, exact), as the smoke's wait_ms.
var _wait_units: int = 0


func wait_ms(ms: int) -> void:
	_wait_units += ms * 60
	var n: int = floori(_wait_units / 1000.0)
	_wait_units -= n * 1000
	step(n)


## A key pressed and let go (`page.keyboard.press(code)`: a key down and a key up of its KeyboardEvent.code through
## SvInput.handle_event, as Game feeds a real key), between two steps.
func key_press(code: String) -> void:
	for down: bool in [true, false]:
		var ev: InputEventKey = InputEventKey.new()
		ev.keycode = MG_KEYS[code]
		ev.physical_keycode = MG_KEYS[code]
		ev.pressed = down
		game.input.handle_event(ev, game.time)


## The mini-game step running in the story scene on top (`__sv.top().current`, when it is one), or null.
func mini_step() -> MiniGame.MiniGameStep:
	var t: SvScene = top()
	if not t is StoryScene:
		return null
	var c: Variant = (t as StoryScene).current
	return c as MiniGame.MiniGameStep if c is MiniGame.MiniGameStep else null


## scripts/screenshot.mjs's `tapGame` on the running word game's button `id` (its `buttons`, logical rects): a finger
## down and up at its middle (Input.push_tap, the harness's `pushTap`), between two steps. False (and a failure) when the
## game has no such button.
func tap_button(id: String) -> bool:
	var s: MiniGame.MiniGameStep = mini_step()
	if s == null or not s.game is WordGames.WordGame:
		return fail("no word game running (%s)" % current_step())
	for b: ButtonList.ListButton in (s.game as WordGames.WordGame).buttons:
		if b.id == id:
			var at: PackedFloat64Array = ScreensRunner.button_middle(b)
			game.input.push_tap(at[0], at[1])
			return true
	return fail("the word game has no button %s" % id)


## Where tap_button's finger goes on the button `b`: its middle, (x + w / 2, y + h / 2) in logical px, as ts_shots.mjs's
## tapButton and screenshot.mjs's tapGame aim (static: test_screens_recipes.gd checks it).
static func button_middle(b: ButtonList.ListButton) -> PackedFloat64Array:
	return PackedFloat64Array([b.x + b.w / 2.0, b.y + b.h / 2.0])


## The running game's clock (`__sv.top().current?.game?.time ?? -99`).
func mini_time() -> float:
	var s: MiniGame.MiniGameStep = mini_step()
	return s.game.time if s != null and s.game != null else -99.0


## scripts/screenshot.mjs's `waitForFunction(pred, { timeout })`, stepped: `pred` asked before each step, at most
## `max_steps` steps; false (and a failure; the scenario logs it and shoots anyway, the recipe stops) when it never
## held.
func until_step(pred: Callable, what: String, max_steps: int) -> bool:
	for k: int in max_steps + 1:
		if pred.call():
			return true
		if k < max_steps:
			step(1)
	return fail("%s: not reached in %d steps" % [what, max_steps])


## scripts/screenshot.mjs's `skipTo(page, kind, nth)`: until the running step of the story scene on top (its
## debug_state's `step`) is `kind` for the `nth` time, the scene skips on (debug_skip) and 140 ms go by, at most 60
## times. False (and a failure; the scenario logs "no mini-game reached" and goes on) when it was not reached.
func mg_skip_to(kind: String, nth: int) -> bool:
	var seen: int = 0
	for k: int in 60:
		var t: SvScene = top()
		if not t is StoryScene:
			return fail("no story scene (%s)" % top_kind())
		if (t as StoryScene).debug_state().get("step") == kind:
			seen += 1
			if seen >= nth:
				return true
		(t as StoryScene).debug_skip()
		wait_ms(140)
	return fail("no %s reached" % kind)


## DEBUG > GAMES's game `key` as the game's only scene (DebugGames.mount_debug_game), on the run's stream seeded again
## (the TS twin's page is seeded at its start and draws nothing before the mount; the runner's boot drew its title).
func open_debug_game(key: String) -> bool:
	var seed_args: PackedStringArray = PackedStringArray()
	if args.seed_value != "":
		seed_args.append("--seed=" + args.seed_value)
	SvRandom.seed_from_args(seed_args)
	DebugGames.mount_debug_game(game, key)
	return top_kind() == "StoryScene" or fail("DEBUG > GAMES's %s did not open (%s)" % [key, top_kind()])


## The mini-games' boards (MG_SHOTS), scripts/screenshot.mjs's `minigames` scenario step for step, its wall-clock waits
## in steps (wait_ms) and its waitForFunctions asked before each step (until_step): the page opened (the story's at
## `?story=<id>`, or DEBUG > GAMES's game mounted alone) and 300 ms (openGame's wait), skipped on to the mini-game
## (mg_skip_to: 140 ms between skips), then the shot's presses (Space, the arrows: key_press) at the scenario's game
## times or waits:
## - mg-parade, mg-rowing: beats 0 to 2 struck with Space a hair before each beat (the game's clock at k x 60 / BPM -
##   0.02 s, at most 15 s each), 150 ms, the shot as the fourth comes down;
## - mg-parade-retry: nothing pressed until TRY AGAIN / GO ON take a pick (at most 25 s), ArrowDown (the highlight
##   shown), 150 ms;
## - mg-boat-rough: Space 12 times 100 ms apart, 1300 ms, then Space every 520 ms (at most 25 times) until the report
##   has `BoatGame:won(rough)`, 300 ms;
## - mg-boat: Space 5 times 520 ms apart, Space, 60 ms, Space, 200 ms;
## - mg-ladders: ArrowUp 9 times 160 ms apart, 900 ms;
## - mg-tug-row, mg-tug: Space 8 times 140 ms apart;
## - mg-bridge (phase 12; no such shot in the scenario, whose `bridge-hold` it is stepped): bridge_held, the bridge
##   dropped on the tower and held until a man is over and the next on his way;
## - mg-letter: 500 ms, a tap on the second word (tap_button "slot1"), 200 ms, ArrowDown (the highlight shown), 300 ms;
##   mg-letter-answer: then a tap on READ IT ALOUD AND SEND IT ("send"), 600 ms;
## - mg-rumour: 7800 ms (the pieces come in), taps on the pieces "0", "1", then "3" (out of turn: it blinks red), 250 ms
##   after each, ArrowDown, 300 ms.
## Sideways (`-landscape`) the same recipe in a window held sideways. The shot is named as the scenario without its
## sideways suffix.
func recipe_mg() -> bool:
	var spec: Array = MG_SHOTS.get(_wanted, [])
	if spec.is_empty():
		return fail("screens: no board %s" % _wanted)
	var opened: bool = open_debug_game(spec[1]) if spec[0] == "games" else open_story_page(spec[1])
	if not opened:
		return false
	wait_ms(300)
	if not mg_skip_to("MiniGameStep", int(spec[2])):
		return false
	match _wanted:
		"mg-parade", "mg-rowing":
			var bpm: float = MG_BPM[_wanted]
			for k: int in 3:
				var at: float = (k * 60) / bpm - 0.02
				if not until_step(func() -> bool: return mini_time() >= at, "the beat game's clock at %s" % JsNumber.to_str(at), 900):
					return false
				key_press("Space")
			wait_ms(150)
		"mg-parade-retry":
			var live: Callable = func() -> bool:
				var s: MiniGame.MiniGameStep = mini_step()
				return s != null and s.choice != null and s.choice.live
			if not until_step(live, "the parade's TRY AGAIN", 1500):
				return false
			key_press("ArrowDown")
			wait_ms(150)
		"mg-boat-rough":
			for k: int in 12:
				key_press("Space")
				wait_ms(100)
			wait_ms(1300)
			var rough: Callable = func() -> bool:
				var t: SvScene = top()
				return t is StoryScene and ((t as StoryScene).metrics["minis"] as Array).has("BoatGame:won(rough)")
			var k2: int = 0
			while k2 < 25 and not rough.call():
				key_press("Space")
				wait_ms(520)
				k2 += 1
			if not rough.call():
				return fail("4.2: no rough crossing")
			wait_ms(300)
		"mg-boat":
			for k: int in 5:
				key_press("Space")
				wait_ms(520)
			key_press("Space")
			wait_ms(60)
			key_press("Space")
			wait_ms(200)
		"mg-ladders":
			for k: int in 9:
				key_press("ArrowUp")
				wait_ms(160)
			wait_ms(900)
		"mg-tug-row", "mg-tug":
			for k: int in 8:
				key_press("Space")
				wait_ms(140)
		"mg-bridge":
			if not bridge_held():
				return false
		"mg-letter", "mg-letter-answer":
			wait_ms(500)
			# A word changed with a tap, then the highlight shown with the keys.
			if not tap_button("slot1"):
				return false
			wait_ms(200)
			key_press("ArrowDown")
			wait_ms(300)
			if _wanted == "mg-letter-answer":
				if not tap_button("send"):
					return false
				wait_ms(600)
		"mg-rumour":
			wait_ms(7800)
			# The first two pieces placed with taps, then a wrong one (it blinks red, a red line in the heading's place).
			for id: String in ["0", "1", "3"]:
				if not tap_button(id):
					return false
				wait_ms(250)
			key_press("ArrowDown")
			wait_ms(300)
	return await shot(_wanted)


func _story_stage(id: String, after: int, shot_name: String) -> bool:
	if not open_story_page(id):
		return false
	step(30)
	if not skip_to(["WalkStep", "MiniGameStep", "AskStep"] as Array[String]):
		return false
	step(after)
	return await shot(shot_name)


## scripts/lockCaptures.mjs's `currentStep`: the story scene's current step's kind without its ResumeStep wrapper ("" when
## none or no story scene).
func current_step() -> String:
	var t: SvScene = top()
	if not t is StoryScene:
		return ""
	var c: Variant = (t as StoryScene).current
	while c != null and (c as Step).kind == "ResumeStep":
		c = (c as Object).get("inner")
	return (c as Step).kind if c != null else ""


## scripts/lockCaptures.mjs's `toMarker`: the player moved onto marker `m` (dx, dy off it).
func to_marker(m: String, dx: float = 0.0, dy: float = 0.0) -> bool:
	var t: SvScene = top()
	if not t is StoryScene:
		return fail("no story scene (%s)" % top_kind())
	var s: StoryScene = t as StoryScene
	var p: SvProjection.Vec2 = s.marker(m)
	s.player.set_grid_position(p.x + dx, p.y + dy)
	return true


## scripts/lockCaptures.mjs's `backToWalk`: continue pressed (20 steps after each) until the walk is the current step
## again (a card or a line cut in), at most `max_tries` times.
func back_to_walk(max_tries: int = 30) -> bool:
	for k: int in max_tries:
		if current_step() == "WalkStep":
			return true
		press("confirm", 20)
	return fail("the walk did not come back (%s)" % current_step())


# --- phase 09: the story's screens (scripts/lockCaptures.mjs's couch, glossary, story-pause, story-snap) ---------------

## The page at `?story=<id>` (main.ts: `flow.story.debugPlay(id)` at boot, where no title is built): the run's stream
## seeded again (the runner's boot drew its title, which the TS's page never drew: Runner.play_fresh_walk's reseed), then
## `Sv.play_story(id)` (the sub-level on a fresh attempt of the story's campaign, replacing the stack). False (and a
## failure) when no story scene is on top.
func open_story_page(id: String) -> bool:
	var bridge: Node = Runner.sv()
	if bridge == null:
		return fail("no automation bridge (Sv)")
	var seed_args: PackedStringArray = PackedStringArray()
	if args.seed_value != "":
		seed_args.append("--seed=" + args.seed_value)
	SvRandom.seed_from_args(seed_args)
	if bridge.call("play_story", id) == null:
		return fail("no story scene for %s (%s)" % [id, top_kind()])
	return true


## scripts/lockCaptures.mjs's `skipTo(h, kinds, nth, max)`: until the running step of the story scene on top (its
## debug_state's `step`) is one of `kinds` for the `nth` time, the scene skips on (StoryScene.debug_skip) and 6 steps
## run, at most `max_tries` times. False (and a failure: the TS throws) when the top is no story scene, or when it was
## not reached.
func skip_to(kinds: Array[String], nth: int = 1, max_tries: int = 80) -> bool:
	var seen: int = 0
	for k: int in max_tries:
		var t: SvScene = top()
		if not t is StoryScene:
			return fail("no story scene (%s)" % top_kind())
		var st: Dictionary = (t as StoryScene).debug_state()
		var cur: Variant = st.get("step")
		if cur is String and kinds.has(cur):
			seen += 1
			if seen >= nth:
				return true
		(t as StoryScene).debug_skip()
		step(6)
	return fail("no %s reached" % "/".join(kinds))


## scripts/lockCaptures.mjs, capture `couch` (shot "couch"), step for step: 30 steps of the boot's title, COUCH opened
## by the title's `actions.couch()` (Flow's: a click, CouchScene pushed over the title), 60 steps, the shot. The full
## game only. (COUCH lists the chapters: all eight since phase 14, as the TS's baseline; fewer in phases 09 to 13.)
func recipe_couch() -> bool:
	if Edition.is_greenzone():
		return fail("screens: %s is the full game's (the edition's title has no COUCH)" % args.scenario)
	step(30)
	var open_couch: Callable = top_action("couch")
	if not open_couch.is_valid():
		return fail("the boot scene (%s) has no actions[\"couch\"]: the screens start from the full game's title"
			% (top_kind() if top_kind() != "" else "none"))
	open_couch.call()
	step(60)
	if top_kind() != "CouchScene":
		return fail("COUCH did not open (%s)" % top_kind())
	return await shot("couch")


## scripts/lockCaptures.mjs, capture `glossary` (shots glossary-1, glossary-crusader, glossary-bullying), step for step:
## 30 steps of the boot's title, GLOSSARY opened by the title's `actions.glossary()`, 120 steps (the ring draws itself
## after the page opens), the first page; RIGHT and 120 steps, the next page (crusader); DOWN and 120 steps, the next
## section's first page (bullying). The full game only.
func recipe_glossary() -> bool:
	if Edition.is_greenzone():
		return fail("screens: %s is the full game's (the edition's title has no GLOSSARY)" % args.scenario)
	step(30)
	var open_glossary: Callable = top_action("glossary")
	if not open_glossary.is_valid():
		return fail("the boot scene (%s) has no actions[\"glossary\"]: the screens start from the full game's title"
			% (top_kind() if top_kind() != "" else "none"))
	open_glossary.call()
	# The ring draws itself after the page opens.
	step(120)
	if top_kind() != "GlossaryScene":
		return fail("GLOSSARY did not open (%s)" % top_kind())
	if not await shot("glossary-1"):
		return false
	press("right", 120)
	if not await shot("glossary-crusader"):
		return false
	press("down", 120)
	return await shot("glossary-bullying")


## scripts/lockCaptures.mjs, capture `story-pause` (the story's pause menu over a walk, and the walk resumed), shots
## story-pause and story-pause-resumed, step for step: the page at `?story=1.2` (open_story_page), 30 steps, skipped on
## to the walk (skip_to), 30 steps, MENU and 24 steps (the StoryPauseScene over the scene: StoryFlow's pause), the shot;
## Back and 30 steps (the pause's Back is RESUME), the scene on top again, the shot.
func recipe_story_pause() -> bool:
	if not open_story_page("1.2"):
		return false
	step(30)
	if not skip_to(["WalkStep"] as Array[String]):
		return false
	step(30)
	press("menu", 24)
	if top_kind() == "StoryScene":
		return fail("the pause menu did not open")
	if not await shot("story-pause"):
		return false
	press("back", 30)
	if top_kind() != "StoryScene":
		return fail("the pause menu did not close (%s)" % top_kind())
	return await shot("story-pause-resumed")


## scripts/lockCaptures.mjs, capture `story-snap` (the end of a story level: the logo snaps in, then the Professor),
## shots story-snap and story-professor, step for step: the page at `?story=1.5` (open_story_page), 30 steps, then the
## scene on top skipped on (`debugSkip?.()`: a top with no debug_skip is left alone) and 6 steps, at most 200 times,
## until "You've been supervillained" is on top (StoryFlow's finishSub at the level's end: SupervillainedScene over the
## frozen scene); 42 steps, the snap; until the Professor's card (StoryCardScene, batches of 10, at most 900 steps), 72
## steps, the card.
func recipe_story_snap() -> bool:
	if not open_story_page("1.5"):
		return false
	step(30)
	var k: int = 0
	while k < 200 and top_kind() != "SupervillainedScene":
		var t: SvScene = top()
		if t != null and t.has_method("debug_skip"):
			t.call("debug_skip")
		step(6)
		k += 1
	if top_kind() != "SupervillainedScene":
		return fail("no snap (%s)" % top_kind())
	step(42)
	if not await shot("story-snap"):
		return false
	if not until(func() -> bool: return top_kind() == "StoryCardScene", "the Professor", 900):
		return false
	step(72)
	return await shot("story-professor")


## DEBUG > STORY UI, the story's UI in turn (no TS twin in the game: automation/story_ui_scene.gd; its TS twin
## scripts/godot/story_ui.ts, whose shots scripts/godot/ts_shots.mjs takes: storyUiShots), shots story-ui-<moment>
## (and -landscape, the same recipe in a window held sideways): the run's stream seeded again (the TS page is seeded at
## its start and draws nothing before the mount; the runner's boot drew its title), the scene mounted as the game's
## only scene (StoryUiScene.mount_story_ui, the TS's mountStoryUi), then the whole schedule as storyUiShots plays it:
## from event to event (StoryUiScene.INPUTS and MOMENTS, in step order) with `step` (batches of at most 60 steps, one
## render each), each moment's state checked (`story_ui_problem`) and its shot taken when it is saved (the scenario's
## own with a .png `--out`, every moment's with a folder), then the end checked: the script over at
## StoryUiScene.FINISHED, not a step before.
func recipe_story_ui() -> bool:
	var seed_args: PackedStringArray = PackedStringArray()
	if args.seed_value != "":
		seed_args.append("--seed=" + args.seed_value)
	SvRandom.seed_from_args(seed_args)
	var scene: StoryScene = StoryUiScene.mount_story_ui(game)
	if top_kind() != "StoryScene":
		return fail("the top scene is %s, not the story scene" % top_kind())
	# (Godot-only: the stream where the TS page's is, measured there: no draw before the mount, one at it.)
	check(SvRandom.draws == 1, "one draw at the mount, as in the TS page (%d)" % SvRandom.draws)
	# The scenario's orientation (ts_shots.mjs's `landscape`: where the taps land), and the view held that way.
	var sideways: bool = args.scenario.ends_with(LANDSCAPE_SUFFIX)
	check(sideways == (game.width > game.height), "the view is %sx%s" % [JsNumber.to_str(game.width),
		JsNumber.to_str(game.height)])
	var events: Array = []
	for input: Dictionary in StoryUiScene.INPUTS:
		events.append({"step": input["step"], "input": input})
	for moment: String in StoryUiScene.MOMENTS:
		events.append({"step": StoryUiScene.MOMENTS[moment], "moment": moment})
	StableSort.sort(events, func(a: Dictionary, b: Dictionary) -> float: return float(a["step"]) - float(b["step"]))
	for k: int in range(1, events.size()):
		check(int(events[k]["step"]) != int(events[k - 1]["step"]), "no two events at step %d" % int(events[k]["step"]))
	check(int(events[events.size() - 1]["step"]) < StoryUiScene.FINISHED,
		"no event at or after the end (%d)" % StoryUiScene.FINISHED)
	var at: int = 0
	for e: Dictionary in events:
		step(int(e["step"]) - at)
		at = int(e["step"])
		if e.has("moment"):
			var m: String = e["moment"]
			var problem: Variant = ScreensRunner.story_ui_problem(scene, m)
			check(problem == null, "%s (step %d): %s" % [m, at, "as it should be" if problem == null else problem])
			var shot_name: String = "story-ui-" + m
			if out_path(shot_name) != "" and not await shot(shot_name):
				return false
		else:
			ScreensRunner.story_ui_input(game, e["input"], sideways)
	# The end: the script is over at FINISHED, not a step before.
	step(StoryUiScene.FINISHED - 1 - at)
	check(not bool(scene.debug_state()["finished"]), "the script has not ended before step %d" % StoryUiScene.FINISHED)
	step(1)
	check(bool(scene.debug_state()["finished"]), "the script has ended at step %d" % StoryUiScene.FINISHED)
	return failures.is_empty()


## One of StoryUiScene.INPUTS given as ts_shots.mjs gives it: a tap `push_tap(x, y)` (its `sideways` spot when the view
## is sideways); a key a key down and a key up of its KeyboardEvent.code (the TS's KeyboardEvents dispatched on the
## window) through SvInput.handle_event, as Game feeds a real key.
static func story_ui_input(p_game: Game, input: Dictionary, sideways: bool) -> void:
	if input.has("key"):
		var key: Key = STORY_UI_KEYS[input["key"]]
		for down: bool in [true, false]:
			var ev: InputEventKey = InputEventKey.new()
			ev.keycode = key
			ev.physical_keycode = key
			ev.pressed = down
			p_game.input.handle_event(ev, p_game.time)
		return
	var spot: Array = input["sideways"] if sideways else input["tap"]
	p_game.input.push_tap(float(spot[0]), float(spot[1]))


## scripts/godot/ts_shots.mjs's storyUiMomentProblem: what is wrong with the state the moment `m` of DEBUG > STORY UI
## must show, or null. (It reads the scene's private members as the TS reads them: the dialogue's `full` is `_full`,
## its choice list `_choice_list`, a step's `speaker` `_speaker` (a SayStep's, an AskStep's), a SayStep's `text`
## `_text`, an AskStep's `views` `_views`, the card layer's `shown` `_shown`, a notice's text `_text` (its alpha the
## node's), the HUD's `objectiveShown` `_objective_shown`; a number in a message is JS's String(x), `_js_string`.)
static func story_ui_problem(s: StoryScene, m: String) -> Variant:
	var d: DialogueBox = s.dialogue
	var cur: Step = s.current
	while cur != null and cur is Step.ResumeStep:
		cur = (cur as Step.ResumeStep).inner
	var kind: Variant = cur.kind if cur != null else null
	# The TS's `${kind}` of null.
	var kind_text: String = str(kind) if kind != null else "null"
	# The TS's `cur?.speaker ?? '-'`: any step's speaker (a SayStep's, an AskStep's), else "-".
	var cur_speaker: Variant = cur.get("_speaker") if cur != null else null
	var speaker_text: String = str(cur_speaker) if cur_speaker != null else "-"
	var shown: Callable = func() -> String:
		return ("%s%s" % ["typing " if d.typing else "", JsJson.stringify(d._full)]) if d.visible else "nothing"
	# A line said by `speaker`, fully typed (the step's own text).
	var line: Callable = func(speaker: String) -> Variant:
		var say: DialogueSteps.SayStep = cur as DialogueSteps.SayStep if cur is DialogueSteps.SayStep else null
		if kind != "SayStep" or say._speaker != speaker:
			return "the step is %s (%s), not %s's line" % [kind_text, speaker_text, speaker]
		if not d.visible or d.typing or d._full != say._text:
			return "the dialogue shows %s, not the whole line" % shown.call()
		return null
	const SENTIMENT_LEFT: float = 10
	match m:
		"line":
			return line.call("watson")
		"line-old-word":
			return line.call("confusione")
		"prof":
			return line.call("professor")
		"choice":
			if kind != "AskStep":
				return "the step is %s, not the choice" % kind_text
			var v: Array = (cur as DialogueSteps.AskStep)._views
			var buttons: Array = d._choice_list.buttons
			if buttons.size() != 3 or v.size() != 3:
				return "%d options shown" % buttons.size()
			var v0: Dictionary = v[0]
			if not str(v0["label"]).ends_with("(-10 SENTIMENT)") or ScreensRunner._truthy(v0.get("locked")):
				return "the first option is %s" % JsJson.stringify(v0)
			var v1: Dictionary = v[1]
			if ScreensRunner._truthy(v1.get("locked")):
				return "the second option is locked (%s)" % v1["locked"]
			var v2: Dictionary = v[2]
			if v2.get("locked") != "HE NEVER LOOKED AT THE SHIPS" or not (buttons[2] as DialogueBox.ChoiceButton).locked:
				return "the third option is %s" % JsJson.stringify(v2)
			return null
		"choice-picked":
			var p: Variant = line.call("zampano")
			if p != null:
				return p
			if d._full != "WE TOOK THE CROSS TO GO TO JERUSALEM.":
				return "Zampano says %s" % JsJson.stringify(d._full)
			var sentiment: float = (s.state["meters"] as Dictionary)["sentiment"]
			if sentiment != SENTIMENT_LEFT:
				return "Sentiment is %s, not %s" % [ScreensRunner._js_string(sentiment), ScreensRunner._js_string(SENTIMENT_LEFT)]
			return null
		"card":
			var cards: CardLayer = s.cards
			var big: Variant = (cards._shown as Dictionary).get("big") if cards._shown != null else null
			if kind != "CardStep" or not cards.visible or big != "JERUSALEM":
				return "the step is %s, the card %s" % [kind_text, JsJson.stringify(cards._shown)]
			return null if cards.tap.visible else "the card shows no TAP"
		"notice":
			var ns: Array[NoticeStack.Notice] = s._notices.items
			var words: Array = []
			for n: NoticeStack.Notice in ns:
				words.append(n.words)
			if JsJson.stringify(words) != JsJson.stringify(["+3 SUPERVILLAINED", "-2 STANDING"]):
				return "the notices are %s" % JsJson.stringify(words)
			for n: NoticeStack.Notice in ns:
				if not (n._text.visible and n._text.modulate.a == 1.0):
					return "a notice is not showing in full"
			if not s.hud._objective_shown:
				return "no objective in the HUD"
			for e: Entity in s.world.entities:
				if e is CarriedLabel:
					return null
			return "no carried label"
		"showcase":
			if s.showcase.visible and s.showcase.alpha == 1.0:
				return null
			return "the showcase is %s" % ("at alpha %s" % ScreensRunner._js_string(s.showcase.alpha) if s.showcase.visible
				else "hidden")
		"visor":
			var gear: HeadGear = null
			for e: Entity in s.world.entities:
				if e is HeadGear:
					gear = e
					break
			if gear == null or not gear.worn or gear.kind != "bucket":
				return "no bucket on his head"
			if s.visor == 0.86 and s.visor_style == "bucket":
				return null
			return "the visor is at %s (%s)" % [ScreensRunner._js_string(s.visor), s.visor_style]
		"fog":
			return null if s.fog == 0.82 else "the fog is at %s" % ScreensRunner._js_string(s.fog)
	return "no moment %s" % m


## A number in a template literal (`${x}`: JS's String(x) in full, the shortest round-trip digits; JsNumber.to_str
## writes at most 15 significant digits and refuses the exponent form): JsJson.number_text, but NaN and the infinities
## as String(x) writes them (CampaignRules' `_number_string`).
static func _js_string(x: float) -> String:
	if is_nan(x) or is_inf(x):
		return JsNumber.to_str(x)
	return JsJson.number_text(x)


## JS truthiness of an option's `locked` (absent, "" and null are false).
static func _truthy(v: Variant) -> bool:
	return v != null and not (v is String and (v as String) == "")
