## Port of src/story/engine/stage.ts
## The scene's isometric stage: the World built from a story map, its markers, and the script's
## characters on it (StoryScene delegates to it).
##
## (The scene is held through a WeakRef (docs/godot-port design note of phase 07, section 4). A MapKey, a Who, a
## CharacterKey, a PlayAs and a Dir8 are Strings; a Point is a SvProjection.Vec2, a TS `string | Point` a Variant
## holding a String or a Vec2; a Behavior a Dictionary (as entities/actor.gd has it); StageOptions the Dictionary of
## story/engine/context.gd; the TS's exit-landmark `def` a Dictionary {"style": String, "orientation": String (absent:
## 'NE')}. The TS Maps and Set are Dictionaries (insertion order): `actors` (name -> Actor), `_exit_landmarks` (key ->
## [back, front]), `_bad_spots` (key -> true). The TS getters `player` and `knighted` are read-only properties. A TS
## `throw` (a marker missing, an actor unknown, a landmark or an actor without a stage) is push_error with the TS's
## message and a harmless result (godot/CLAUDE.md, rule 6): a missing marker gives (0, 0) (set_stage, which the throw
## stopped, goes no further than the world it built; add_actor places no one and gives null), `actor` null. The
## module's `ensureCharactersNow` and `apronFill` are the statics `_ensure_characters_now` and `apron_fill` (public:
## the DEBUG menu's stage walk builds its stages with it). A number written into a key or a message is JS's
## Number::toString (`_num`).)
class_name StoryStage
extends RefCounted

const SPECIALS: Dictionary[String, bool] = {"fortune": true, "falcon": true, "stag": true}

var world: World = null
## A MapKey, or "" (the TS null) before the first stage.
var map_key: String = ""
## name -> Actor. (readonly)
var actors: Dictionary[String, Actor] = {}
## Scene-specific walk-through thresholds, retained until the stage changes (key -> [back, front] PropEntities).
var _exit_landmarks: Dictionary[String, Array] = {}
## Spots already reported on this stage by `check_spot` (one line each).
var _bad_spots: Dictionary[String, bool] = {}
## Who the player controls (`?as=`): Zampanò by default.
var play_as: String = "zampano"
## Godot-only: the last `marker` call found no such marker (the TS's throw, which add_actor relied on).
var _marker_missing: bool = false
var _scene_ref: WeakRef


func _init(p_scene: StoryScene) -> void:
	_scene_ref = weakref(p_scene)


var _scene: StoryScene:
	get:
		return _scene_ref.get_ref() as StoryScene


## Builds the isometric stage from a story map. Zampanò wears his dream costume by default.
func set_stage(key: String, opts: Dictionary) -> World:
	var scene: StoryScene = _scene
	# The FX layers belong to the scene: take them out before the old world is destroyed.
	var fx_parent: Node = scene.world_fx.get_parent()
	if fx_parent != null:
		fx_parent.remove_child(scene.world_fx)
	scene.bleach = 0
	scene.visor = 0
	scene.visor_style = "helmet"
	scene.fog = 0
	if world != null:
		world.destroy()
	actors.clear()
	_exit_landmarks.clear()
	_bad_spots.clear()
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
	var level: Level.LevelData = Level.parse_ascii_map(StoryStage.rows_with(def.rows, opts.get("tiles", [])), def.base, false)
	var skin_key: Variant = opts.get("skinKey")
	var skin: String = costume(skin_key if skin_key != null else ("zampano" if opts.get("skin") == "plain" else Costumes.dream_skin()))
	StoryStage._ensure_characters_now([skin])
	var chapter: float = float(scene.chapter.number)
	var palette: Dictionary = EnvironmentArt.palette_for_chapter(chapter, def.theme, StoryMaps.THEMES[def.theme])
	var wo: World.WorldOptions = World.WorldOptions.new()
	wo.player_skin = skin
	wo.forest = true
	wo.floor_design = EnvironmentArt.floor_design_for_map(chapter, key, palette, level)
	if opts.has("tiles"):
		wo.floor_design = StoryStage.design_without(wo.floor_design, Level.parse_ascii_map(def.rows, def.base, false), level)
	# The curve as the TS's `() => this.scene.game.worldCurve()`: the Game's bound method (a lambda holding the scene
	# would be a cycle never freed: docs/godot-port design note of phase 07, section 4).
	wo.curve = scene.game.world_curve
	wo.apron = StoryStage.apron_fill(def.apron if def.apron != "" else StoryMaps.APRON_BY_THEME[def.theme])
	wo.buildings = def.buildings
	# The camera goes past the stage's top by the HUD's band and a margin: what stands there shows below it.
	wo.top_reach = Camera.TopReach.new(Config.CAMERA.STORY_TOP_REACH, Config.CAMERA.LANDSCAPE_STORY_TOP_REACH)
	var w: World = World.new(level, palette, wo)
	world = w
	map_key = key
	w.fx_layer.add_child(scene.world_fx)
	for c: Node in scene.world_fx.get_children():
		scene.world_fx.remove_child(c)
	scene.world_fx.add_child(scene.particles.root)
	scene.world_fx.add_child(scene.popups.root)
	# Sparks and speech go where the curved world shows their point (no change while flat).
	scene.particles.ground = w.curve
	scene.popups.ground = w.curve
	for c: Node in scene.stage_layer.get_children():
		scene.stage_layer.remove_child(c)
	scene.stage_layer.add_child(w.root)
	w.camera.set_view(scene.w, scene.h)
	var at: Variant = opts.get("at")
	if StoryStage._truthy(at):
		_marker_missing = false
		var p: SvProjection.Vec2 = marker(at)
		# The TS's marker throws there: the rest of setStage is not done (the world stays, as built).
		if _marker_missing:
			return w
		check_spot(p, "the stage start", Config.STORY.SPOT_ROOM)
		w.player.set_grid_position(p.x, p.y)
	var face: Variant = opts.get("face")
	if StoryStage._truthy(face):
		w.player.face(face)
	w.snap_camera()
	return w


## Godot-only (StageOptions' `tiles`): the stage's rows with a scene's own tiles over them, [i, j, symbol] each.
static func rows_with(rows: PackedStringArray, tiles: Array) -> PackedStringArray:
	var out: PackedStringArray = rows.duplicate()
	for t: Array in tiles:
		var row: String = out[t[1]]
		row[int(t[0])] = str(t[2])
		out[t[1]] = row
	return out


## Godot-only (StageOptions' `tiles`): the floor design without the tiles whose ground is no longer the one it was drawn for (they show their
## zone's own material); null for none.
static func design_without(design: EnvironmentArt.FloorDesign, was: Level.LevelData, now: Level.LevelData) -> EnvironmentArt.FloorDesign:
	if design == null:
		return null
	var tiles: Dictionary[String, String] = design.tiles.duplicate()
	for k: int in now.ground.size():
		if now.ground[k] != was.ground[k]:
			tiles.erase(JsNumber.to_str(k))
	return EnvironmentArt.FloorDesign.new(design.environment, design.width, design.height, tiles)


## Grid center of a marker digit, 'S', 'E', or an explicit [x, y].
func marker(m: Variant) -> SvProjection.Vec2:
	if not (m is String):
		return m
	var lvl: Level.LevelData = world.level if world != null else null
	if lvl == null:
		return SvProjection.Vec2.new(0, 0)
	if m == "S":
		return SvProjection.Vec2.new(lvl.start.i + 0.5, lvl.start.j + 0.5)
	if m == "E":
		return SvProjection.Vec2.new(lvl.exit.i + 0.5, lvl.exit.j + 0.5)
	var p: Level.TilePoint = lvl.markers.get(m)
	if p == null:
		push_error("marker %s missing on map %s" % [m, map_key if map_key != "" else "null"])
		_marker_missing = true
		return SvProjection.Vec2.new(0, 0)
	return SvProjection.Vec2.new(p.i + 0.5, p.j + 0.5)


## Ensures one non-solid, two-piece visual threshold at an existing story goal. It never enters
## GameMap props, so collision, reach distance and autopilot navigation stay exactly as scripted.
func ensure_exit_landmark(def: Dictionary, at: SvProjection.Vec2) -> float:
	var w: World = world
	if w == null:
		push_error("exit landmark without a stage")
		return float(EnvironmentLandmarks.EXIT_LANDMARK_TOP)
	var given: Variant = def.get("orientation")
	var orientation: String = given if given != null else "NE"
	var style: String = def["style"]
	var key: String = "%s|%s|%s,%s" % [style, orientation, JsMath.to_fixed(at.x, 3), JsMath.to_fixed(at.y, 3)]
	if _exit_landmarks.has(key):
		return float(EnvironmentLandmarks.EXIT_LANDMARK_TOP)

	var back: PropEntity = PropEntity.new(
		"exitLandmark",
		EnvironmentLandmarks.exit_landmark_variant(style, orientation, "back"),
		at.x,
		at.y,
		null,
		false,
	)
	var front: PropEntity = PropEntity.new(
		"exitLandmark",
		EnvironmentLandmarks.exit_landmark_variant(style, orientation, "front"),
		at.x,
		at.y,
		null,
		true,
	)
	back.depth_bias = -EnvironmentLandmarks.EXIT_LANDMARK_DEPTH_BIAS
	front.depth_bias = EnvironmentLandmarks.EXIT_LANDMARK_DEPTH_BIAS
	w.add_entity(back)
	w.add_entity(front)
	_exit_landmarks[key] = [back, front]
	return float(EnvironmentLandmarks.EXIT_LANDMARK_TOP)


## Places a character. In the dream the cast wear their armour (`dress`), whatever the script
## names: `addActor('jack', 'jack', ...)` in 2.3 is Jack in arms.
func add_actor(actor_name: String, who: String, at: Variant, behavior: Variant = null, face: String = "") -> Actor:
	if world == null:
		push_error("addActor without a stage")
		return null
	var key: String = dress(who)
	if not SPECIALS.has(key):
		StoryStage._ensure_characters_now([key])
	_marker_missing = false
	var p: SvProjection.Vec2 = marker(at)
	# The TS's marker throws there: no actor is placed.
	if _marker_missing:
		return null
	check_spot(p, "%s's place" % actor_name, Config.STORY.SPOT_ROOM)
	remove_actor(actor_name)
	var a: Actor = Actor.new(actor_name, key, p.x, p.y)
	if behavior != null:
		a.set_behavior(behavior)
	if face != "":
		a.face(face)
	actors[actor_name] = a
	world.add_entity(a)
	return a


## Reports a spot a script places a character on or sends one to when it lies inside a wall or
## a solid prop, with less than `room` of free ground around it: the character stands in the
## thing, or never arrives and the step waits out its time limit (6.1's table, 2026-12). Only a
## console error, so the smoke and the playtest fail on it while a player's game goes on. The
## room is the player's measure (his radius less a move's arrival distance), not a wider body's:
## the 120 px men (0.45) slide off solid props, and no scripted spot comes nearer a wall square
## than their radius.
func check_spot(p: SvProjection.Vec2, what: String, room: float) -> void:
	var map: GameMap = world.map if world != null else null
	if map == null or not map.circle_blocked(p.x, p.y, room):
		return
	var key: String = "%s|%s,%s" % [what, StoryStage._num(p.x), StoryStage._num(p.y)]
	if _bad_spots.has(key):
		return
	_bad_spots[key] = true
	push_error("[story] %s: %s (%s, %s) is inside a wall or a solid prop on map %s" % [_scene.sub.id, what,
		StoryStage._num(p.x), StoryStage._num(p.y), map_key if map_key != "" else "null"])


func actor(actor_name: String) -> Actor:
	var a: Actor = actors.get(actor_name)
	if a == null:
		push_error("no actor %s" % actor_name)
	return a


func remove_actor(actor_name: String) -> void:
	var a: Actor = actors.get(actor_name)
	if a == null:
		return
	actors.erase(actor_name)
	if world != null:
		world.remove_entity(a)


var player: Zampano:
	get:
		return world.player


## He wears armour (Zampanò's, or the armour of the dog played instead) and has been armed
## (the `knight` ability, 2.3): the SWORD and the SHIELD are his.
var knighted: bool:
	get:
		var key: String = world.player.animator.key if world != null else ""
		return key != "" and Manifest.ARMOURED_SKINS.has(key) and (_scene.state["abilities"] as Array).has("knight")


## The skin for one of Zampanò's costumes, for whoever is played.
func costume(key: String) -> String:
	return Manifest.costume_for(play_as, key)


## What a script's character wears in this scene: the cast's armour in the dream (levels 2-7).
func dress(who: String) -> String:
	return Costumes.dream_costume(who, float(_scene.chapter.number), play_as)


## The sprite a speaker's portrait shows: in the dream, Zampanò's is the skin he wears on the stage
## and the cast's is their armour, as their figures are; elsewhere the plain one (Zampanò's own is
## the skin he wears even there, when a stage dresses him in the dream's armour). Unlike `dress`,
## the played dog is not left out: Pierre is the armoured Sbrimbrulòn even when Sbrimbrulòn is
## played (his scripts place `sbrimbrulonKnight`).
func portrait_of(key: String) -> String:
	var chapter: float = float(_scene.chapter.number)
	if not CampaignRules.is_dream_chapter(chapter):
		# Out of the dream he is plain, unless a stage still dresses him in its armour (8.1, the dream's last scraps).
		var worn: String = world.player.animator.key if key == "zampano" and world != null else ""
		return worn if worn != "" and worn != costume("zampano") else key
	if key == "zampano":
		return world.player.animator.key if world != null else costume(Costumes.dream_skin())
	return Costumes.dream_costume(key, chapter)


## The scene is torn down: the world goes (the scene's FX layers were taken out first).
func destroy() -> void:
	if world != null:
		world.destroy()
	world = null
	_exit_landmarks.clear()


## Generates placeholder sprites for characters right away (sheets load asynchronously).
static func _ensure_characters_now(keys: Array[String]) -> void:
	Build.ensure_characters(keys)


## The ground of an apron symbol: a solid ground of the legend ('#', '%', '~'), forest otherwise.
static func apron_fill(symbol: String) -> int:
	var e: Tiles.LegendEntry = Tiles.LEGEND.get(symbol)
	if e == null or e.ground == Tiles.BASE:
		return Tiles.Ground.FOREST
	var g: int = e.ground
	return g if not Tiles.is_ground_walkable(g) and g != Tiles.Ground.VOID else Tiles.Ground.FOREST


## JS's truthiness of an option (`if (opts.at)`, `if (opts.face)`): absent, null and "" are false.
static func _truthy(v: Variant) -> bool:
	if v == null:
		return false
	if v is String:
		return v != ""
	return true


## String(x) of a number (a template literal's): JS's Number::toString (JsJson.number_text; NaN and the infinities by
## name).
static func _num(x: float) -> String:
	if is_nan(x) or is_inf(x):
		return JsNumber.to_str(x)
	return JsJson.number_text(x)
