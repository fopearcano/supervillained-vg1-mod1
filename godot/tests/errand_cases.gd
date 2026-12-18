class_name ErrandCases
extends RefCounted
## New, no TS twin (phase 10): what test_errand.gd and test_forage.gd's errand cases share. The TS tests run
## `errandPickups` on a stand-in scene (`sceneOn`: the stage's map, where he stands, the markers); here
## `Errand.errand_pickups` takes a StoryScene, so the scenes are real: StoryScenes over a Game built headless outside the
## tree (Storage in a scratch folder, the active art bank), never pushed nor entered, laid out 216 x 400, each stage set
## as the scene's own setStage sets it (`{at: ...}`: 'S' or the place), as test_forage_walk.gd builds its scenes. A
## scene's chapter is the real one (every level since phase 14; before, a level not ported yet had a stand-in of its
## number holding the sub-level, which `chapter_of` still makes for an id of no level: the chapter's number only picks
## the stage's palette and costumes, the map is its rows).
##
## The fixture `errand/calls` (scripts/godot/dump/errand.vitest.dump.ts) writes each errand's def as JSON (`d:` bits
## decoded by Fixtures.load, a grid point `{x, y}`); `def_from` makes the Dictionary the port's defs are (a point a
## SvProjection.Vec2, a marker a String), and reads the notes the recording mode writes (S.encode: the same shapes).

const SCRATCH: String = "user://test-storage/errand/"
## The view the scenes are laid out for (test_forage_walk.gd's).
const W: float = 216
const H: float = 400

static var _bank_was: String = ""


## A Game to build scenes on (the textures built once, the art bank the active one).
static func begin() -> Game:
	if _bank_was == "":
		_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(_bank_was)
	return Game.new()


static func end(game: Game) -> void:
	game.free()
	SvRandom.seed(1)
	Game.window_override = Vector2i.ZERO
	_wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


## The chapter a scene of sub-level `id` runs in: the real one (every level since phase 14), else a stand-in of its
## level.
static func chapter_of(id: String) -> CampaignTypes.ChapterDef:
	var number: int = int(id.get_slice(".", 0))
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		if ch.number == number:
			return ch
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new(id, "Test scene", "A TEST.", "ADAPTATION",
		func() -> Array: return [])
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = number
	chapter.title = "Test level"
	chapter.intro = "A TEST."
	chapter.cast = "NOBODY"
	chapter.theme = "study"
	chapter.music = "medieval"
	chapter.sub_levels = [sub]
	chapter.professor = {"text": "A TEST."}
	return chapter


static func sub_of(chapter: CampaignTypes.ChapterDef, id: String) -> CampaignTypes.SubLevelDef:
	for sub: CampaignTypes.SubLevelDef in chapter.sub_levels:
		if sub.id == id:
			return sub
	return chapter.sub_levels[0]


## A scene of sub-level `id` on `game` (the scene `made` when given: a test's subclass), its stage `key` set with `at`
## ('S', a marker, or a SvProjection.Vec2: where he stands as the scene's setStage puts him).
static func scene_on(game: Game, id: String, key: String, at: Variant, made: StoryScene = null) -> StoryScene:
	var scene: StoryScene = made
	if scene == null:
		var chapter: CampaignTypes.ChapterDef = chapter_of(id)
		scene = StoryScene.new(game, CampaignRules.new_campaign(), chapter, sub_of(chapter, id), StoryHooks.new())
	scene.resize(W, H)
	scene.set_stage(key, {"at": at})
	return scene


## A queued node freed now (a freed one is skipped: hence a Variant).
static func _free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


## A scene left (exit) and everything it queued freed: its world, its nodes.
static func free_scene(scene: StoryScene) -> void:
	var w: World = scene.world
	scene.exit()
	if w != null and is_instance_valid(w.root):
		var parent: Node = w.root.get_parent()
		if parent != null:
			parent.remove_child(w.root)
		w.root.free()
	_free_queued(scene.world_fx)
	_free_queued(scene.particles)
	_free_queued(scene.popups)
	_free_queued(scene.root)
	if is_instance_valid(scene.root):
		scene.root.free()


## A def as the fixture or a recorded note writes it, as the port's defs are: every `{x, y}` a SvProjection.Vec2 (a
## grid point: a thing's `at`, a foe's `at`), a "d:" text (a note's double) a float; the rest as it is.
static func def_from(v: Variant) -> Variant:
	if v is Dictionary:
		var d: Dictionary = v
		if d.size() == 2 and d.has("x") and d.has("y"):
			return SvProjection.Vec2.new(num(d["x"]), num(d["y"]))
		var out: Dictionary = {}
		for k: Variant in d:
			out[k] = def_from(d[k])
		return out
	if v is Array:
		var list: Array = []
		for x: Variant in v:
			list.append(def_from(x))
		return list
	if v is String and (v as String).begins_with("d:"):
		return JsNumber.from_bits(v)
	return v


## A number as a fixture or a note holds it (a float, or its "d:" bits).
static func num(v: Variant) -> float:
	return JsNumber.from_bits(v) if v is String else float(v)


## A Pickup or a fixture's pickup as comparable text: its keys in order, every number by its bits, a point `{x, y}`.
static func pickup_text(p: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for k: Variant in p:
		parts.append("%s=%s" % [k, value_text(p[k])])
	return "{" + ", ".join(parts) + "}"


static func value_text(v: Variant) -> String:
	if v is SvProjection.Vec2:
		return "(%s, %s)" % [JsNumber.bits((v as SvProjection.Vec2).x), JsNumber.bits((v as SvProjection.Vec2).y)]
	if v is Dictionary:
		var d: Dictionary = v
		if d.size() == 2 and d.has("x") and d.has("y"):
			return "(%s, %s)" % [JsNumber.bits(num(d["x"])), JsNumber.bits(num(d["y"]))]
		return pickup_text(d)
	if v is float or v is int:
		return JsNumber.bits(float(v))
	if v is Array:
		var parts: PackedStringArray = PackedStringArray()
		for x: Variant in v:
			parts.append(value_text(x))
		return "[" + ", ".join(parts) + "]"
	return str(v)


## The errand defs the scripts of the chapters build, by scene (the TS forage test's errandsByScene): each
## sub-level's script built with S recording, its `errand` notes read back (`def_from`); a scene with none is absent.
static func errands_by_scene() -> Dictionary:
	var out: Dictionary = {}
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
			if sub.green_zone != 0:
				continue
			S.begin_recording()
			sub.script_fn.call()
			var recs: Array = S.end_recording()
			var defs: Array = []
			for r: Dictionary in recs:
				if r.get("h") == "errand":
					defs.append(def_from(r["a"][0]))
			if not defs.is_empty():
				out[sub.id] = defs
	return out


## Whether the level of sub-level `id` ("<level>.<n>") is in Chapters.CHAPTERS (every level since phase 14).
static func ported(id: String) -> bool:
	var number: int = int(id.get_slice(".", 0))
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		if ch.number == number:
			return true
	return false
