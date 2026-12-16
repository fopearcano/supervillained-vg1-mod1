## New, no TS twin (docs/godot-port/README.md, D13; phase 04, step E): Zampanò walked on any stage, with no rules and no
## foes: a development aid of the debug exports (DEBUG > STAGES, `--runner=walk --stage=<key>`, the smoke group
## `stages`, the screenshots `stage-*`), not game UI. The TS game has no such scene: its stages are walked inside the
## story (story/engine/stage.ts setStage, a StoryScene) or the Green Zone (core/flow/greenZone/greenZoneScene.ts); this
## one builds the World as they do and drives Zampanò as their walks do, nothing else. Its TS twin for the side-by-side
## screenshots is scripts/godot/stage_walk.ts (the same scene written with the TS game's modules).
##
## - A story stage (a key of StoryMaps.STORY_MAPS) is built as StoryStage.setStage builds it: its rows parsed with its
##   base and no exit required, Zampanò's skin made sure of (the plain "zampano": the dream's costumes come with the
##   story, phase 07), the palette of the stage's chapter (CHAPTERS: the first level whose script stages it) for its
##   theme, the floor design of that chapter and map, the forest, the curve of OPTIONS > WORLD (Game.world_curve, read
##   at every frame), the apron `apronFill(def.apron ?? APRON_BY_THEME[def.theme])` (`_apron_fill`, a private copy of
##   stage.ts's until phase 07 ports it), its buildings and the story's top reach (CAMERA.STORY_TOP_REACH, sideways
##   LANDSCAPE_STORY_TOP_REACH); the touch controls with the story's layout (TouchLayout.story_touch_layout) as a walk
##   sets them (StoryControls.setControls(true, 'BARK', true, {}): no PEE, BARK, RUN, the story's extras).
## - "greenzone" is built as GameScene builds it: LEVEL_1 loaded, the palette of its number for 'greenzone', only the
##   curve option; the touch controls with the Green Zone's layout (TouchLayout.green_zone_touch_layout) as the scene
##   leaves them (PEE shown, no charges: there are no rules).
## Zampanò stands at the map's start S facing N, the camera snapped on him (World does both, `enter` snaps). A step is
## the walks' order (greenZoneScene.ts update, rules.ts, walkStep.ts): World.begin_step, the intent from the input
## (`move`, `run_held`, `move_analog`), his movement on the map, World.end_step; a frame: World.render, then the
## controls (update, energy) as GameScene.render and StoryScene.render do. The stage's key is written at the top left.
## Escape (the action `back`) or Android Back closes it (`on_back`: back to the list it was opened from; by default the
## scene leaves the stack, and the DEBUG menu opens if nothing is left under it). The scene keeps how long its steps and
## frames took (`update_usec`, `render_usec`: the walk runner's numbers, automation/walk.gd).
class_name StageWalkScene
extends SvScene

## The Green Zone's key (the walk 1.0, LEVEL_1), beside the story's stages.
const GREEN_ZONE: String = "greenzone"

## The chapter of each story stage: the first level whose script stages it (its palette and floor design are that
## level's; scripts/godot/dump/stage.dump.ts CHAPTERS, the same table). No script stages lawn, darkwood, desert or
## interior (src/content/campaign/chapters): their level is the table's choice, by theme.
const CHAPTERS: Dictionary[String, int] = {
	"jerusalem": 2, "study": 1, "lawn": 1, "darkwood": 2, "fair": 2, "venice": 3, "stMarks": 3, "ship": 4, "interior": 7,
	"island": 6, "zara": 5, "winter": 6, "road": 2, "palace": 7, "desert": 2, "city": 7, "breach": 7, "shattered": 8,
	"neighborhood": 1, "field": 7, "plain": 7, "tourney": 2, "farms": 2, "lido": 3, "sailingQuays": 4, "deckToDeck": 4,
	"zarawalls": 5, "zarastreets": 5, "wintercamp": 6, "corfu": 6, "burnedQuarter": 7, "dreamScraps": 8, "longWayRound": 8,
}

## Where the stage's key is written (view px, its top-left).
const LABEL_X: float = 4
const LABEL_Y: float = 4

var game: Game
## The stage: "greenzone" or a key of StoryMaps.STORY_MAPS.
var key: String
var world: World
var controls: TouchControls
## The touch controls and the stage's key, over the world.
var ui_layer: Node2D = Node2D.new()
var label: PixelText
## What Escape and Android Back do (DEBUG > STAGES: back to the list); empty: the scene leaves the stack.
var on_back: Callable = Callable()
## The time (microseconds) the last step's walk and the last frame's drawing took (Time.get_ticks_usec around them).
var update_usec: int = 0
var render_usec: int = 0


## The walk of the stage `p_key`, which must be one (`has_stage`: DebugMenuScene.stage_walk checks it first).
func _init(p_game: Game, p_key: String) -> void:
	kind = "StageWalkScene"
	game = p_game
	key = p_key
	root = Node2D.new()
	world = StageWalkScene.build_world(p_game, p_key)
	root.add_child(world.root)
	root.add_child(ui_layer)
	controls = TouchControls.new(p_game.input)
	if not is_green_zone():
		# StoryScene's constructor, then a walk's StoryControls.setControls(true, 'BARK', true, {}): the action BARK,
		# its only mode (setEnabled comes with `enter`).
		controls.configure(false, "BARK")
		controls.configure(false, "BARK", true, true, false)
		controls.set_action_mode("bark", "BARK", 0.0, 1.0)
	label = PixelText.new("GREEN ZONE" if is_green_zone() else key.to_upper(),
		{"color": "#ffffff", "shadow": "#000000"}).set_origin(0, 0)
	label.position = Vector2(LABEL_X, LABEL_Y)
	ui_layer.add_child(controls.root)
	ui_layer.add_child(label)


## Whether the stage is the Green Zone (its layout and its controls).
func is_green_zone() -> bool:
	return key == GREEN_ZONE


## Whether `key` names a stage this scene can walk.
static func has_stage(p_key: String) -> bool:
	return p_key == GREEN_ZONE or StoryMaps.STORY_MAPS.has(p_key)


## Every stage, in the order DEBUG > STAGES lists them: the Green Zone, then StoryMaps.MAP_KEYS.
static func stage_keys() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray([GREEN_ZONE])
	out.append_array(StoryMaps.MAP_KEYS)
	return out


## The World of the stage `p_key` (see the header), Zampanò at its start facing N. An unknown key is an error and gives
## null (the TS's STORY_MAPS[key] is undefined there).
static func build_world(p_game: Game, p_key: String) -> World:
	var opts: World.WorldOptions = World.WorldOptions.new()
	opts.curve = p_game.world_curve
	if p_key == GREEN_ZONE:
		# greenZoneScene.ts's constructor.
		var def: Dictionary = Levels.LEVEL_1
		var gz_level: Level.LevelData = Level.load_level(def)
		var gz_palette: Dictionary = EnvironmentArt.palette_for_chapter(float(def["number"]), "greenzone", def["palette"])
		return World.new(gz_level, gz_palette, opts)
	if not StoryMaps.STORY_MAPS.has(p_key):
		push_error("[stages] no stage '%s'" % p_key)
		return null
	# story/engine/stage.ts setStage.
	var chapter: float = float(CHAPTERS[p_key])
	var sdef: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[p_key]
	var level: Level.LevelData = Level.parse_ascii_map(sdef.rows, sdef.base, false)
	var skin: String = "zampano"
	var skins: Array[String] = [skin]
	Build.ensure_characters(skins)
	var palette: Dictionary = EnvironmentArt.palette_for_chapter(chapter, sdef.theme, StoryMaps.THEMES[sdef.theme])
	opts.player_skin = skin
	opts.forest = true
	opts.floor_design = EnvironmentArt.floor_design_for_map(chapter, p_key, palette, level)
	opts.apron = StageWalkScene._apron_fill(sdef.apron if sdef.apron != "" else StoryMaps.APRON_BY_THEME[sdef.theme])
	opts.buildings = sdef.buildings
	# The camera goes past the stage's top by the HUD's band and a margin: what stands there shows below it.
	opts.top_reach = Camera.TopReach.new(Config.CAMERA.STORY_TOP_REACH, Config.CAMERA.LANDSCAPE_STORY_TOP_REACH)
	return World.new(level, palette, opts)


## story/engine/stage.ts apronFill (module-private there; a private copy until phase 07 ports stage.ts): the ground of
## an apron symbol, a solid ground of the legend ('#', '%', '~'), forest otherwise.
static func _apron_fill(symbol: String) -> int:
	var e: Tiles.LegendEntry = Tiles.LEGEND.get(symbol)
	if e == null or e.ground == Tiles.BASE:
		return Tiles.Ground.FOREST
	var g: int = e.ground
	return g if not Tiles.is_ground_walkable(g) and g != Tiles.Ground.VOID else Tiles.Ground.FOREST


func enter() -> void:
	world.snap_camera()
	controls.set_enabled(true)


func exit() -> void:
	# The controls' buttons belong to Input (shared): off, so the screen under this one gets every tap.
	controls.set_enabled(false)
	world.destroy()


func resize(w: float, h: float) -> void:
	world.camera.set_view(w, h)
	# Upright as always; sideways (OPTIONS > LANDSCAPE) in from the edges (ui/touch/touch_layout.gd).
	var touch: TouchLayout.Layout = TouchLayout.green_zone_touch_layout(w, h) if is_green_zone() \
		else TouchLayout.story_touch_layout(w, h)
	controls.set_layout(touch.buttons, touch.view)


## Escape and Android Back: `on_back`, or the scene leaves the stack (the DEBUG menu opens when nothing is left).
func back() -> void:
	if on_back.is_valid():
		on_back.call()
		return
	game.scenes.remove(self)
	if game.scenes.top == null:
		game.scenes.push(DebugMenuScene.new(game))


func update(dt: float) -> void:
	var input: SvInput = game.input
	if input.consume("back"):
		back()
		return
	var t0: int = Time.get_ticks_usec()
	world.begin_step()
	var player: Zampano = world.player
	player.set_intent(input.move.x, input.move.y, input.run_held, input.move_analog)
	player.update_movement(dt, world.map)
	world.end_step(dt)
	update_usec = Time.get_ticks_usec() - t0


func render(alpha: float, frame_dt: float) -> void:
	var t0: int = Time.get_ticks_usec()
	world.render(alpha, frame_dt)
	controls.update(frame_dt)
	controls.set_energy(world.player.energy.fraction, world.player.can_run)
	render_usec = Time.get_ticks_usec() - t0
