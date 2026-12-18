extends TestCase
## Godot-only (the TS tests the story walk's forage only through its pure rules, tests/forage.test.ts, and the
## playtest): Forage (godot/src/story/walk/forage.gd) on real StoryScenes over a Game built headless outside the tree
## (Storage in a scratch folder, the dump's art bank), never pushed nor entered, laid out 216 x 400, each stage set with
## no options (the player at its S marker), against the TS's (scripts/godot/dump/forage_walk.dump.ts: the real Forage on
## StoryScenes made over the booted game; every run's draws counted from its seed, as SvRandom counts them here):
## - `forage_walk/laid`: the treats each walking sub-level lays on each stage its scripts set (35 sub-levels of the 8
##   levels, 48 stages: the scene's chapter is a stand-in of the level's number holding the sub-level's id, the real
##   one for a level ported: 1 to 3 since phase 10, 4 since 11, 5 and 6 since 12), the first walk's `begin` from S with no goal and no things: where he starts, treatCount of the
##   ground he can reach, every treat's place and bob phase, bit for bit;
## - `forage_walk/run_digest`, `run_raid`, `run_kit`: the dump's scripted runs replayed (the same actions written over
##   the run's own state: the nearest treat, the bully's place, the kit piece's), each step as the dump steps it (the
##   world's begin_step, the action, `update` with squat, the player's movement, every actor's step, the world's
##   end_step), compared as traces (README, section 6): the counts, the meter and warning as debug_state rounds them,
##   his state, the draws, the bully's barks, target and line, the kit piece's reveal, scent and follow roll, the
##   hiding place and the autopilot's bark exactly; places, seconds and the bully's `best` within 1e-6. The events
##   (notices with colour and delay, says over a head, sounds, the showcase) exactly, in order and by step; the marks
##   (what lies on a stage when it is set, left and set again, clearAround's work, the debug state, the belly, the kit
##   found, a replay hiding nothing) exactly;
## - then what the runs do not reach or reach only one way: of / peek and a stage changed, laying on the first walk only
##   (`lay` false), a stage left unlaid laid later, what a stage left holds the scene's own (another scene lays it
##   afresh), clearAround at its exact radii,
##   eating at PICKUP_RADIUS and not while busy (mounted, a mouthful), the warning held while he cannot move, the hide
##   tip once a scene and none without a hiding place, barks at BARK_RADIUS and a fled bully deaf, the raid's MIN_TREATS
##   and AGAIN, a bully going when too few treats are left, aim and its skips, the spawn's near bound (a corridor stage of
##   the test's own), the kit's reveal / scent / radius edges and the whole kit's notice, a piece hidden once and clear of
##   the treats within a tile, end(), debug_state's rounding and shape, pilot_advice's priorities and bounds. The runs
##   come out bit for bit (measured with EPS 0: every continuous field too).

const SCRATCH: String = "user://test-storage/forage-walk/"
## The trace's tolerance for continuous fields (README, section 6).
const EPS: float = 1e-6
const DT: float = 1.0 / 60.0
## The view the dump lays its scenes out for.
const W: float = 216
const H: float = 400
## A run's rows: every EVERY-th step (the dump's).
const EVERY: int = 6
## The digest run: a treat every EAT_EVERY steps while he is free.
const EAT_EVERY: int = 24
## The digest run: treats eaten on the neighborhood before he leaves it.
const EAT_LIMIT: float = 8
## The kit run: tiles walked toward the piece each step.
const STRIDE: float = 0.05
const CAST: Array[String] = ["zampano", "zampanoKnight", "jack", "jackKnight", "watson", "watsonKnight"]
## A row's continuous fields (the rest exactly): his place; the bully's place, fled, held, best and jeer; the kit
## piece's place and chase; the advice's target.
const ROW_CONT: Array[int] = [5, 6]
const RAIDER_CONT: Array[int] = [0, 1, 2, 4, 5, 7]
const KIT_CONT: Array[int] = [0, 1, 5]
const ADVICE_CONT: Array[int] = [0, 1]

var _bank_was: String = ""


## What a run writes (the dump's Log): the step now (`k`), the rows, the events, the marks.
class Log extends RefCounted:
	var k: int = 0
	var rows: Array = []
	var events: Array = []
	var marks: Array = []


## The AudioEngine with its `play` calls written into the log (the dump wraps `game.audio.play` the same way).
class SoundLog extends AudioEngine:
	var log_to: Log

	func _init(s: Settings, p_log: Log) -> void:
		super(s)
		log_to = p_log

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		log_to.events.append([float(log_to.k), "sound", sound_name])
		return super.play(sound_name, opts)


## The showcase with its `show_sprite` calls written into the log (the dump wraps `scene.showcase.show`).
class LogShowcase extends Showcase:
	var log_to: Log

	func _init(view: Showcase.ShowcaseView, p_log: Log) -> void:
		super(view)
		log_to = p_log

	func show_sprite(key: String, caption: String, opts: Dictionary = {}) -> void:
		log_to.events.append([float(log_to.k), "showcase", key, caption])
		super.show_sprite(key, caption, opts)


## A scene whose notices and says over a head are written into the log (the dump's `logged`), its showcase a
## LogShowcase in the place of the scene's.
class LogScene extends StoryScene:
	var log_to: Log

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_log: Log) -> void:
		super(p_game, p_state, p_chapter, p_sub, StoryHooks.new())
		log_to = p_log
		var old: Showcase = showcase
		var at: int = old.get_index()
		showcase = LogShowcase.new(old._view, p_log)
		ui_layer.add_child(showcase)
		ui_layer.move_child(showcase, at)
		ui_layer.remove_child(old)
		old.free()

	func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
		log_to.events.append([float(log_to.k), "notice", text, color, delay])
		super.notice(text, color, delay)

	func say_over(a: Actor, text: String, color: String = Config.C.white) -> void:
		log_to.events.append([float(log_to.k), "say", text, color])
		super.say_over(a, text, color)


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin(bank: String = "") -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(bank if bank != "" else _bank_was)
	Build.ensure_characters(CAST)
	return Game.new()


func _end(game: Game) -> void:
	game.input.override = null
	game.free()
	SvRandom.seed(1)
	Game.window_override = Vector2i.ZERO
	EnvironmentArt.preload_environment_art(_bank_was)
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


## The chapter the dump's scene of sub-level `id` runs in: the real one for a level ported (1 to 6), else a stand-in of
## level `number` holding a sub-level `id` (its script empty) and the level's bullies (`raiders`: RaiderDefs or null).
## The Forage reads the sub-level's id (its seed), the level's number (the stage's dress) and its bullies.
static func _chapter_of(number: int, id: String, raiders: Variant = null) -> CampaignTypes.ChapterDef:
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
	chapter.raiders = raiders
	return chapter


static func _sub_of(chapter: CampaignTypes.ChapterDef, id: String) -> CampaignTypes.SubLevelDef:
	for sub: CampaignTypes.SubLevelDef in chapter.sub_levels:
		if sub.id == id:
			return sub
	return null


## The dump's sceneOf: a scene of sub-level `id` (level `number`) over `game`, laid out W x H; logged into `log_to`
## when given (the dump's `logged`).
static func _scene_of(game: Game, number: int, id: String, state: Dictionary, log_to: Log = null,
		raiders: Variant = null) -> StoryScene:
	var chapter: CampaignTypes.ChapterDef = _chapter_of(number, id, raiders)
	var sub: CampaignTypes.SubLevelDef = _sub_of(chapter, id)
	var scene: StoryScene
	if log_to != null:
		scene = LogScene.new(game, state, chapter, sub, log_to)
	else:
		scene = StoryScene.new(game, state, chapter, sub, StoryHooks.new())
	scene.resize(W, H)
	return scene


## The dump's walkOf: { lay: true, goal: null, things: [], raiders: false, ...o }.
static func _walk_of(goal: SvProjection.Vec2 = null, things: Array[SvProjection.Vec2] = [], kit: String = "",
		raiders: bool = false, lay: bool = true) -> Forage.ForageWalk:
	return Forage.ForageWalk.new(lay, goal, things, kit, raiders)


static func _policy() -> Autopilot.PilotPolicy:
	return Autopilot.PilotPolicy.new("first", 0.7, "knight", 1.0)


## A queued node freed now (a freed one is skipped: hence a Variant).
static func _free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


## A world's root destroyed (queued): freed here, with what was taken off it and queued (eaten treats, the piece).
static func _free_world(w: World) -> void:
	if w != null and is_instance_valid(w.root):
		var parent: Node = w.root.get_parent()
		if parent != null:
			parent.remove_child(w.root)
		w.root.free()


## A scene left (exit) and everything it queued freed: its worlds, the forage layers' fx, its nodes.
static func _free_scene(scene: StoryScene, worlds: Array[World], forages: Array[Forage]) -> void:
	scene.exit()
	for f: Forage in forages:
		_free_queued(f._fx)
	for w: World in worlds:
		_free_world(w)
	_free_queued(scene.world_fx)
	_free_queued(scene.particles)
	_free_queued(scene.popups)
	_free_queued(scene.root)
	if is_instance_valid(scene.root):
		scene.root.free()


## The entities a test removed from a world (queued, never flushed by the runner): freed now.
static func _free_removed(nodes: Array) -> void:
	for n: Variant in nodes:
		_free_queued(n)


## `got` against `want` (a decoded fixture value): numbers within `eps` (exactly when 0), the rest equal, arrays and
## dictionaries walked (keys in the same order). The first difference (empty: none).
static func _diff(got: Variant, want: Variant, at: String, eps: float = 0.0) -> String:
	if want is float or want is int:
		if not (got is float or got is int):
			return "%s: expected the number %s, got %s" % [at, str(want), str(got)]
		var a: float = float(got)
		var b: float = float(want)
		var same: bool = (is_nan(a) and is_nan(b)) or (JsNumber.raw(a) == JsNumber.raw(b) if eps == 0.0 else absf(a - b) <= eps or a == b)
		return "" if same else "%s: expected %s (%s), got %s (%s)" % [at, String.num(b, 17), JsNumber.bits(b), String.num(a, 17),
			JsNumber.bits(a)]
	if want is Array:
		if not (got is Array) or (got as Array).size() != (want as Array).size():
			return "%s: expected %s, got %s" % [at, str(want), str(got)]
		for k: int in (want as Array).size():
			var d: String = _diff(got[k], want[k], "%s[%d]" % [at, k], eps)
			if d != "":
				return d
		return ""
	if want is Dictionary:
		if not (got is Dictionary) or (got as Dictionary).keys() != (want as Dictionary).keys():
			return "%s: expected the keys %s, got %s" % [at, str((want as Dictionary).keys()),
				str((got as Dictionary).keys()) if got is Dictionary else str(got)]
		for key: Variant in want:
			var d: String = _diff(got[key], want[key], "%s.%s" % [at, key], eps)
			if d != "":
				return d
		return ""
	if typeof(got) != typeof(want) or got != want:
		return "%s: expected %s, got %s" % [at, str(want), str(got)]
	return ""


## An array compared field by field, the fields in `cont` within EPS, the rest exactly (null on both sides: equal).
static func _diff_fields(got: Variant, want: Variant, cont: Array[int], at: String) -> String:
	if want == null or got == null:
		return "" if want == null and got == null else "%s: expected %s, got %s" % [at, str(want), str(got)]
	if not (got is Array) or (got as Array).size() != (want as Array).size():
		return "%s: expected %s, got %s" % [at, str(want), str(got)]
	for k: int in (want as Array).size():
		var d: String = _diff(got[k], want[k], "%s[%d]" % [at, k], EPS if cont.has(k) else 0.0)
		if d != "":
			return d
	return ""


## A row (the dump's `row`) compared as a trace line: its continuous fields within EPS, the rest exactly.
static func _diff_row(got: Array, want: Array, at: String) -> String:
	if got.size() != want.size():
		return "%s: %d fields, the TS %d" % [at, got.size(), want.size()]
	for k: int in want.size():
		var d: String
		match k:
			9:
				d = _diff_fields(got[k], want[k], RAIDER_CONT, "%s.raider" % at)
			10:
				d = _diff_fields(got[k], want[k], KIT_CONT, "%s.kit" % at)
			12:
				d = _diff_fields(got[k], want[k], ADVICE_CONT, "%s.advice" % at)
			_:
				d = _diff(got[k], want[k], "%s[%d]" % [at, k], EPS if ROW_CONT.has(k) else 0.0)
		if d != "":
			return d
	return ""


## The dump's `row`: [k, treats, piles, digestion, warning, gx, gy, state, draws, raider, kit, hiding place, advice].
static func _row(k: int, scene: StoryScene, f: Forage, pl: Autopilot) -> Array:
	var p: Zampano = scene.player
	var r: Forage.Raider = f._raider
	var kit: Forage.KitHold = f._kit
	var dbg: Dictionary = f.debug_state()
	var advice: Forage.Advice = f.pilot_advice(scene, pl)
	var draws: float = float(SvRandom.draws)
	var raider: Variant = null
	if r != null:
		raider = [r.actor.gx, r.actor.gy, r.fled, r.barks, r.held, r.best,
			float(f._treats.find(r.target)) if r.target != null else -1.0, r.jeer, float(r.line)]
	# Read after pilot_advice, as the TS's array literal reads it (the advice decides `follow`).
	var held: Variant = [kit.item.gx, kit.item.gy, kit.item.reveal, kit.scented, kit.follow, kit.chase] if kit != null else null
	var hide: Variant = [f._hide_spot.x, f._hide_spot.y] if f._hide_spot != null else null
	return [float(k), float(f._treats.size()), float(f._piles.size()), dbg["digestion"], dbg["warning"], p.gx, p.gy,
		p.state, draws, raider, held, hide,
		[advice.target.x if advice.target != null else null, advice.target.y if advice.target != null else null,
			advice.bark]]


## The dump's `lying`: the treats ([x, y, phase]) and piles ([x, y, age, surface]) on the stage.
static func _lying(f: Forage) -> Dictionary:
	var treats: Array = []
	for t: Items.Treat in f._treats:
		treats.append([t.gx, t.gy, t.phase])
	var piles: Array = []
	for q: Items.PoopPile in f._piles:
		piles.append([q.gx, q.gy, q.age, q.surface])
	return {"treats": treats, "piles": piles}


## One step as StoryScene.update steps the world, with the run's action before the forage's update (the dump's `step`).
static func _step(scene: StoryScene, f: Forage, act: Callable) -> void:
	var world: World = scene.world
	world.begin_step()
	act.call()
	f.update(DT, scene, true)
	world.player.update_movement(DT, world.map)
	for a: Actor in scene.actors.values():
		a.step(DT, world.map, world.player)
	world.end_step(DT)


## The treat nearest the player (squared distance; the first of equals), or null.
static func _nearest_treat(scene: StoryScene, f: Forage) -> Items.Treat:
	var p: Zampano = scene.player
	var best: Items.Treat = null
	var bd: float = INF
	for t: Items.Treat in f._treats:
		var q: float = (t.gx - p.gx) * (t.gx - p.gx) + (t.gy - p.gy) * (t.gy - p.gy)
		if q < bd:
			bd = q
			best = t
	return best


## The digest run's action (the dump's `eat`): every EAT_EVERY steps, while he is free and has eaten fewer than
## `limit` treats, he is put on the nearest treat.
static func _eater(log_to: Log, scene: StoryScene, f: Forage, limit: float) -> Callable:
	return func() -> void:
		if log_to.k % EAT_EVERY != 0 or scene.player.state != "free" or float(scene.state["belly"]["treats"]) >= limit:
			return
		var t: Items.Treat = _nearest_treat(scene, f)
		if t != null:
			scene.world.teleport(t.gx, t.gy)


## `steps` steps of a run (the dump's `run`): a row every EVERY-th step, and one after the loop.
static func _run(log_to: Log, scene: StoryScene, f: Forage, pl: Autopilot, steps: int, act: Callable) -> void:
	for n: int in steps:
		_step(scene, f, act)
		if log_to.k % EVERY == 0:
			log_to.rows.append(_row(log_to.k, scene, f, pl))
		log_to.k += 1
	log_to.rows.append(_row(log_to.k, scene, f, pl))


## A run's log against the fixture's: the rows as a trace (the first difference), the events and the marks exactly.
func _check_log(log_to: Log, fx: Dictionary, what: String) -> void:
	var rows: Array = fx["rows"]
	check_eq(log_to.rows.size(), rows.size(), "%s: rows" % what)
	var bad: int = 0
	for k: int in mini(log_to.rows.size(), rows.size()):
		var d: String = _diff_row(log_to.rows[k], rows[k], "%s row %d (step %d)" % [what, k, int(rows[k][0])])
		if d != "":
			bad += 1
			if bad <= 3:
				check(false, d)
	check_eq(bad, 0, "%s: rows that differ" % what)
	var d_events: String = _diff(log_to.events, fx["events"], "%s events" % what)
	check(d_events == "", d_events)
	var d_marks: String = _diff(log_to.marks, fx["marks"], "%s marks" % what)
	check(d_marks == "", d_marks)


# ------------------------------------------------------------------ the fixtures

func test_the_treats_laid_on_every_walking_stage_match_the_ts() -> void:
	var cases: Array = Fixtures.load("forage_walk/laid")
	var game: Game = _begin()
	SvRandom.seed(1)
	var n_stages: int = 0
	var n_treats: int = 0
	for c: Dictionary in cases:
		var id: String = c["sub"]
		var scene: StoryScene = _scene_of(game, int(c["level"]), id, CampaignRules.new_campaign())
		var worlds: Array[World] = []
		var forages: Array[Forage] = []
		for st: Dictionary in c["stages"]:
			var key: String = st["key"]
			var at: String = "%s on %s" % [id, key]
			scene.set_stage(key, {})
			worlds.append(scene.world)
			var p: Zampano = scene.player
			var count: float = ForageRules.treat_count(ForageRules.reachable_tiles(scene.world.map, floori(p.gx),
				floori(p.gy)))
			var f: Forage = Forage.of(scene)
			forages.append(f)
			f.begin(scene, _walk_of())
			var treats: Array = []
			for t: Items.Treat in f._treats:
				treats.append([t.gx, t.gy, t.phase])
			f.end(scene)
			var d: String = _diff([[p.gx, p.gy], count, treats], [st["start"], st["count"], st["treats"]], at)
			check(d == "", d)
			n_stages += 1
			n_treats += treats.size()
		_free_scene(scene, worlds, forages)
	check_eq(cases.size(), 35, "the walking sub-levels")
	check_eq(n_stages, 48, "their stages")
	check(n_treats > 2000, "%d treats" % n_treats)
	_end(game)


func test_the_digestion_run_matches_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("forage_walk/run_digest")
	var game: Game = _begin(fx["bank"])
	var log_to: Log = Log.new()
	var audio_was: AudioEngine = game.audio
	game.audio = SoundLog.new(game.settings, log_to)
	SvRandom.seed(fx["seed"])
	var pl: Autopilot = Autopilot.new(_policy())
	var state: Dictionary = CampaignRules.new_campaign()
	state["belly"]["digestion"] = Config.DIGESTION.MAX - Config.TREAT.DIGESTION * 1.5
	var scene: StoryScene = _scene_of(game, 1, "1.2", state, log_to)
	var worlds: Array[World] = []
	var forages: Array[Forage] = []
	# The neighborhood: laid, eaten, the warnings and the piles.
	scene.set_stage("neighborhood", {})
	worlds.append(scene.world)
	var f: Forage = Forage.of(scene)
	forages.append(f)
	f.begin(scene, _walk_of())
	log_to.marks.append([float(log_to.k), "neighborhood", _lying(f)])
	_run(log_to, scene, f, pl, 1500, _eater(log_to, scene, f, EAT_LIMIT))
	f.end(scene)
	log_to.marks.append([float(log_to.k), "left", _lying(f)])
	# A warning carried over to the study.
	state["belly"]["digestion"] = Config.DIGESTION.MAX + 5
	scene.set_stage("study", {})
	worlds.append(scene.world)
	f = Forage.of(scene)
	forages.append(f)
	f.begin(scene, _walk_of())
	log_to.marks.append([float(log_to.k), "study", _lying(f)])
	_run(log_to, scene, f, pl, 400, _eater(log_to, scene, f, INF))
	f.end(scene)
	# The neighborhood again, as he left it (a warning carried over again: no tip again); a goal and a thing on its
	# treats.
	state["belly"]["digestion"] = Config.DIGESTION.MAX + 5
	scene.set_stage("neighborhood", {})
	worlds.append(scene.world)
	f = Forage.of(scene)
	forages.append(f)
	log_to.marks.append([float(log_to.k), "again", _lying(f)])
	var t0: Items.Treat = f._treats[0] if f._treats.size() > 0 else null
	var t1: Items.Treat = f._treats[1] if f._treats.size() > 1 else null
	var goal: SvProjection.Vec2 = SvProjection.Vec2.new(t0.gx + 0.3, t0.gy) if t0 != null else null
	var things: Array[SvProjection.Vec2] = []
	if t1 != null:
		things.append(SvProjection.Vec2.new(t1.gx, t1.gy + 0.5))
	var things_out: Array = []
	for q: SvProjection.Vec2 in things:
		things_out.append([q.x, q.y])
	log_to.marks.append([float(log_to.k), "walk", {"goal": [goal.x, goal.y] if goal != null else null, "things": things_out}])
	f.begin(scene, _walk_of(goal, things))
	log_to.marks.append([float(log_to.k), "cleared", _lying(f)])
	_run(log_to, scene, f, pl, 300, _eater(log_to, scene, f, INF))
	f.end(scene)
	log_to.marks.append([float(log_to.k), "debug", f.debug_state()])
	log_to.marks.append([float(log_to.k), "belly", (scene.state["belly"] as Dictionary).duplicate()])
	_check_log(log_to, fx, "digest")
	var sounds: AudioEngine = game.audio
	game.audio = audio_was
	sounds.free()
	_free_scene(scene, worlds, forages)
	_end(game)


func test_the_raid_run_matches_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("forage_walk/run_raid")
	var game: Game = _begin(fx["bank"])
	var raiders: Array = []
	for r: Dictionary in fx["raiders"]:
		var lines: Array[String] = []
		lines.assign(r["lines"])
		raiders.append(CampaignTypes.RaiderDef.new(r["who"], r["speaker"], lines))
	var log_to: Log = Log.new()
	var audio_was: AudioEngine = game.audio
	game.audio = SoundLog.new(game.settings, log_to)
	SvRandom.seed(fx["seed"])
	var pl: Autopilot = Autopilot.new(_policy())
	var state: Dictionary = CampaignRules.new_campaign()
	var scene: StoryScene = _scene_of(game, 2, "2.2", state, log_to, raiders)
	scene.set_stage("fair", {})
	var worlds: Array[World] = [scene.world]
	var f: Forage = Forage.of(scene)
	var forages: Array[Forage] = [f]
	f.begin(scene, _walk_of(null, [], "", true))
	log_to.marks.append([float(log_to.k), "fair", _lying(f)])
	var sc: Dictionary = {"raids": 0, "since": -1, "was": false}
	var act: Callable = func() -> void:
		var r: Forage.Raider = f._raider
		if r != null and not sc["was"]:
			sc["raids"] += 1
			sc["since"] = 0
		sc["was"] = r != null
		if r == null:
			return
		sc["since"] += 1
		if sc["raids"] != 1 or r.fled != null:
			return
		if sc["since"] == 120:
			f.barked(scene)
		if sc["since"] == 240:
			scene.world.teleport(r.actor.gx + 0.5, r.actor.gy)
			f.barked(scene)
		if sc["since"] == 270:
			f.barked(scene)
	_run(log_to, scene, f, pl, 3000, act)
	f.end(scene)
	log_to.marks.append([float(log_to.k), "end", {"actors": scene.actors.keys(), "debug": f.debug_state()}])
	log_to.marks.append([float(log_to.k), "belly", (scene.state["belly"] as Dictionary).duplicate()])
	_check_log(log_to, fx, "raid")
	check_eq(int(sc["raids"]), 2, "two raids")
	var sounds: AudioEngine = game.audio
	game.audio = audio_was
	sounds.free()
	_free_scene(scene, worlds, forages)
	_end(game)


func test_the_kit_run_matches_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("forage_walk/run_kit")
	var game: Game = _begin(fx["bank"])
	var log_to: Log = Log.new()
	var audio_was: AudioEngine = game.audio
	game.audio = SoundLog.new(game.settings, log_to)
	SvRandom.seed(fx["seed"])
	var pl: Autopilot = Autopilot.new(_policy())
	var state: Dictionary = CampaignRules.new_campaign()
	var scene: StoryScene = _scene_of(game, 2, "2.2", state, log_to)
	scene.set_stage("tourney", {})
	var worlds: Array[World] = [scene.world]
	var f: Forage = Forage.of(scene)
	var forages: Array[Forage] = [f]
	f.begin(scene, _walk_of(null, [], "pennon"))
	log_to.marks.append([float(log_to.k), "tourney", _lying(f)])
	log_to.marks.append([float(log_to.k), "kit", f.debug_state()])
	var sc: Dictionary = {"after": 0}
	var act: Callable = func() -> void:
		var kit: Forage.KitHold = f._kit
		if kit == null:
			sc["after"] += 1
			return
		var p: Zampano = scene.player
		var dx: float = kit.item.gx - p.gx
		var dy: float = kit.item.gy - p.gy
		var length: float = JsMath.hypot(dx, dy)
		if length > STRIDE:
			scene.world.teleport(p.gx + (dx / length) * STRIDE, p.gy + (dy / length) * STRIDE)
	var n: int = 0
	while n < 2000 and int(sc["after"]) < 60:
		_step(scene, f, act)
		if log_to.k % EVERY == 0:
			log_to.rows.append(_row(log_to.k, scene, f, pl))
		n += 1
		log_to.k += 1
	log_to.rows.append(_row(log_to.k, scene, f, pl))
	f.end(scene)
	log_to.marks.append([float(log_to.k), "found", (state["kit"]["found"] as Array).duplicate()])
	log_to.marks.append([float(log_to.k), "belly", (scene.state["belly"] as Dictionary).duplicate()])
	# A replay: the piece is his already.
	var again: Dictionary = CampaignRules.new_campaign()
	again["kit"]["found"] = ["pennon"]
	var replay: StoryScene = _scene_of(game, 2, "2.2", again)
	replay.set_stage("tourney", {})
	var g: Forage = Forage.of(replay)
	g.begin(replay, _walk_of(null, [], "pennon"))
	log_to.marks.append([float(log_to.k), "replay", g.debug_state()])
	_check_log(log_to, fx, "kit")
	var sounds: AudioEngine = game.audio
	game.audio = audio_was
	sounds.free()
	_free_scene(replay, [replay.world] as Array[World], [g] as Array[Forage])
	_free_scene(scene, worlds, forages)
	_end(game)


# ------------------------------------------------------------------ the cases the runs miss

## A game, a logged scene and its stages (the cases below).
class Rig extends RefCounted:
	var game: Game
	var log_to: Log = Log.new()
	var audio_was: AudioEngine
	var scene: StoryScene
	var worlds: Array[World] = []
	var forages: Array[Forage] = []


## A rig: a fresh game whose sounds and the scene's notices and says are logged, a scene of sub-level `id` (level
## `number`, its bullies `raiders`) on stage `key`, its forage layer made (not begun: `_layer`).
func _rig(key: String, number: int = 1, id: String = "1.2", state: Dictionary = {}, raiders: Variant = null) -> Rig:
	var rig: Rig = Rig.new()
	rig.game = _begin()
	rig.audio_was = rig.game.audio
	rig.game.audio = SoundLog.new(rig.game.settings, rig.log_to)
	SvRandom.seed(1)
	rig.scene = _scene_of(rig.game, number, id, state if not state.is_empty() else CampaignRules.new_campaign(),
		rig.log_to, raiders)
	_set_stage(rig, key)
	return rig


## The rig's scene set on stage `key`, its forage layer made.
static func _set_stage(rig: Rig, key: String) -> Forage:
	rig.scene.set_stage(key, {})
	rig.worlds.append(rig.scene.world)
	var f: Forage = Forage.of(rig.scene)
	rig.forages.append(f)
	return f


static func _layer(rig: Rig) -> Forage:
	return rig.forages.back()


func _close(rig: Rig) -> void:
	var sounds: AudioEngine = rig.game.audio
	rig.game.audio = rig.audio_was
	sounds.free()
	_free_scene(rig.scene, rig.worlds, rig.forages)
	_end(rig.game)


## The rig's events of `kind` (notice, say, sound, showcase), without the step.
static func _events(rig: Rig, kind: String) -> Array:
	var out: Array = []
	for e: Array in rig.log_to.events:
		if e[1] == kind:
			out.append(e.slice(2))
	return out


## Level 2's bully at the treats: the real level's since phase 10 (`_chapter_of` gives the ported chapter, whose
## raiders are [Raiders.JACK_AT_THE_TREATS]; until then a stand-in chapter named a two-line Jack of the test's own).
static func _jack() -> Array:
	return [Raiders.JACK_AT_THE_TREATS]


## A bully put at (x, y) by hand as `_raid` puts him (the actor added on walkable ground at `home`, then moved), not
## aimed yet.
static func _raider_at(rig: Rig, home: SvProjection.Vec2, x: float, y: float) -> Forage.Raider:
	var f: Forage = _layer(rig)
	var defs: Array = rig.scene.chapter.raiders
	var actor: Actor = rig.scene.add_actor(Forage.RAIDER_NAME, (defs[0] as CampaignTypes.RaiderDef).who, home)
	actor.set_grid_position(x, y)
	var r: Forage.Raider = Forage.Raider.new(defs[0], actor, home, null, INF, 0.0, {}, 0.0, 0.0, 0, null)
	f._raider = r
	return r


static func _v(x: float, y: float) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(x, y)


func test_of_makes_one_layer_a_stage_and_peek_finds_it_only_on_its_stage() -> void:
	var game: Game = _begin()
	var scene: StoryScene = _scene_of(game, 1, "1.2", CampaignRules.new_campaign())
	check(Forage.of(scene) == null and Forage.peek(scene) == null, "no stage: no layer")
	scene.set_stage("neighborhood", {})
	var w1: World = scene.world
	check(Forage.peek(scene) == null and scene.debug_state()["forage"] == null, "no walk yet: none to peek at")
	var f: Forage = Forage.of(scene)
	check(f != null and Forage.of(scene) == f and Forage.peek(scene) == f, "one layer for the stage")
	check(f._fx.get_parent() == scene.world_fx and f._fx.get_index() == 2 and not f._fx.visible,
		"its fx after the particles and popups, hidden until a walk")
	check(f._fx.get_children() == [f._hide_marker, f._bubble], "the rings under the bubble")
	check(scene.debug_state()["forage"] is Dictionary, "the scene's debug state shows it")
	scene.set_stage("study", {})
	var w2: World = scene.world
	check(Forage.peek(scene) == null, "the stage changed: not the old stage's layer")
	var g: Forage = Forage.of(scene)
	check(g != f and Forage.peek(scene) == g and g._map_key == "study", "a new layer for the new stage")
	check(f._fx.is_queued_for_deletion() and f._fx.get_parent() == null, "the old layer's fx gone")
	var left: Dictionary = scene.get_meta(Forage.LEFT)
	check(left.keys() == ["neighborhood"], "the stage left kept by its key")
	_free_scene(scene, [w1, w2] as Array[World], [f, g] as Array[Forage])
	_end(game)


func test_the_first_walk_that_lays_lays_once_a_stage_and_a_stage_left_unlaid_is_laid_later() -> void:
	var rig: Rig = _rig("neighborhood")
	var f: Forage = _layer(rig)
	f.begin(rig.scene, _walk_of(null, [], "", false, false))
	check(f._treats.is_empty() and not f._laid, "a walk that does not lay lays nothing")
	check(f._fx.visible, "the rings and bubble shown in a walk")
	f.end(rig.scene)
	check(not f._fx.visible and f._walk == null, "and hidden after it")
	# Left before anything was laid: laid on the visit again.
	var s: Forage = _set_stage(rig, "study")
	s.begin(rig.scene, _walk_of())
	var in_study: int = s._treats.size()
	check(in_study > 0 and s._laid, "the study laid")
	s.end(rig.scene)
	var g: Forage = _set_stage(rig, "neighborhood")
	check(not g._laid and g._treats.is_empty(), "the neighborhood as left: nothing laid yet")
	g.begin(rig.scene, _walk_of())
	var n: int = g._treats.size()
	check(n > 0 and g._laid, "the first walk that lays lays")
	g.end(rig.scene)
	g._remove_treat(g._treats[0])
	g.begin(rig.scene, _walk_of())
	check_eq(g._treats.size(), n - 1, "a later walk lays nothing again")
	g.end(rig.scene)
	# The study visited again: as left (laid), its treats in their places.
	var s2: Forage = _set_stage(rig, "study")
	check(s2._laid and s2._treats.size() == in_study, "the study again: laid, every treat")
	s2.begin(rig.scene, _walk_of())
	check_eq(s2._treats.size(), in_study, "nothing laid again")
	# What a stage holds when left is the scene's own: another scene on the neighborhood lays it afresh.
	var other: StoryScene = _scene_of(rig.game, 1, "1.2", CampaignRules.new_campaign())
	other.set_stage("neighborhood", {})
	var h: Forage = Forage.of(other)
	check(not h._laid and h._treats.is_empty(), "another scene: nothing left there")
	h.begin(other, _walk_of())
	check_eq(h._treats.size(), n, "laid whole")
	_free_scene(other, [other.world] as Array[World], [h] as Array[Forage])
	_close(rig)


func test_a_later_walk_clears_the_treats_strictly_within_its_goal_s_and_its_things_radii() -> void:
	var rig: Rig = _rig("study")
	var f: Forage = _layer(rig)
	f.begin(rig.scene, _walk_of(null, [], "", false, false))
	f.end(rig.scene)
	var gap: float = Config.TREAT.ROUTE_END_GAP
	var clear: float = Config.STORY.FORAGE.PICKUP_CLEAR
	# The goal at (0, 8.5), a thing at (0, 3.5): the distances below are exact.
	f._add_treat(gap, 8.5, 0.0)
	f._add_treat(2.0, 8.5, 1.0)
	f._add_treat(clear, 3.5, 2.0)
	f._add_treat(1.0, 3.5, 3.0)
	f._add_treat(2.0, 3.5, 4.0)
	f.begin(rig.scene, _walk_of(_v(0.0, 8.5), [_v(0.0, 3.5)] as Array[SvProjection.Vec2], "", false, false))
	var left: Array = []
	for t: Items.Treat in f._treats:
		left.append(t.phase)
	check_eq(left, [0.0, 2.0, 4.0], "kept: the one ROUTE_END_GAP from the goal, the one PICKUP_CLEAR from the thing, the "
		+ "one between the two radii from the thing")
	check_eq(f._treat_marks.size(), 3, "the marks follow")
	f.end(rig.scene)
	# No goal: the things alone.
	f._add_treat(0.5, 8.5, 5.0)
	f.begin(rig.scene, _walk_of(null, [_v(0.0, 3.5)] as Array[SvProjection.Vec2], "", false, false))
	check_eq(f._treats.size(), 4, "no goal: the one by the old goal stays")
	_close(rig)


func test_he_eats_a_treat_at_pickup_radius_but_not_on_horseback_nor_with_a_mouthful() -> void:
	var rig: Rig = _rig("study")
	var scene: StoryScene = rig.scene
	var f: Forage = _layer(rig)
	f.begin(scene, _walk_of(null, [], "", false, false))
	var r: float = Config.TREAT.PICKUP_RADIUS
	# He at (2R, 3.5): one treat exactly R away, one just beyond.
	scene.world.teleport(r * 2, 3.5)
	f._add_treat(r, 3.5, 0.0)
	f._add_treat(r * 2, 3.5 + r + 1e-6, 1.0)
	f.update(DT, scene, true)
	check_eq(f._treats.size(), 1, "the one at PICKUP_RADIUS eaten")
	check_eq(f._treats[0].phase, 1.0, "the one beyond it lying")
	check_eq(_events(rig, "sound"), [["treat"]], "its sound")
	check_eq(scene.player.state, "eat", "the eat clip")
	check_bits(float(scene.state["belly"]["treats"]), 1.0)
	check_bits(float(scene.state["belly"]["digestion"]), Config.TREAT.DIGESTION)
	check_bits(f._digestion.meter, Config.TREAT.DIGESTION)
	# Eating while already eating: counted, no clip again (he is not free).
	f._add_treat(r * 2, 3.5, 2.0)
	scene.player.state_time = 0.1
	f.update(DT, scene, true)
	check(scene.player.state == "eat" and scene.player.state_time == 0.1, "no new clip while not free")
	check_bits(float(scene.state["belly"]["treats"]), 2.0)
	# On horseback: none eaten.
	scene.player.state = "free"
	f._add_treat(r * 2, 3.5, 3.0)
	scene.player.mount("zampano")
	f.update(DT, scene, true)
	check_eq(f._treats.size(), 2, "mounted: not eaten")
	scene.player.dismount()
	# A mouthful (7.9's sack): none eaten either.
	CarrySteps.set_carried(scene, "SACK", true)
	check(CarrySteps.mouth_full(scene), "a mouthful")
	f.update(DT, scene, true)
	check_eq(f._treats.size(), 2, "a mouthful: not eaten")
	CarrySteps.set_carried(scene, null)
	f.update(DT, scene, true)
	check_eq(f._treats.size(), 1, "free again: eaten")
	_close(rig)


func test_a_warning_waits_while_he_cannot_move_or_squat_and_the_poop_until_he_is_free() -> void:
	var state: Dictionary = CampaignRules.new_campaign()
	state["belly"]["digestion"] = Config.DIGESTION.MAX + 5
	var rig: Rig = _rig("neighborhood", 1, "1.2", state)
	var scene: StoryScene = rig.scene
	var p: Zampano = scene.player
	var f: Forage = _layer(rig)
	check_bits(f._digestion.meter, Config.DIGESTION.MAX + 5)
	f.begin(scene, _walk_of(null, [], "", false, false))
	# He cannot move (a squat, a fright...): the carried-over meter waits.
	p.start_action("hurt", 1.0)
	f.update(DT, scene, true)
	check(not f._digestion.warning and f.warning == -1.0, "no warning while he cannot move")
	check_eq(_events(rig, "sound"), [], "no sound")
	# A pace walk holds his nerve (squat false): it waits too.
	p.state = "free"
	f.update(DT, scene, false)
	check(not f._digestion.warning, "no warning in a pace walk")
	# Free and able to squat: it starts, and runs.
	f.update(DT, scene, true)
	check(f._digestion.warning, "the warning starts")
	check_bits(f.warning, Config.DIGESTION.WARNING_TIME - DT)
	check_eq(_events(rig, "sound"), [["warning"]], "its sound")
	var spot: SvProjection.Vec2 = HideSpot.nearest_hide_spot(scene.world.map, p.gx, p.gy, Config.DIGESTION.HIDE_SEARCH)
	check(spot != null and f._hide_spot != null and f._hide_spot.x == spot.x and f._hide_spot.y == spot.y,
		"the nearest hiding place")
	check_eq(f._hide_marker._pulses.size(), 1, "a ring on it at once")
	# Held while he cannot move, or in a pace walk.
	p.start_action("hurt", 1.0)
	f.update(DT, scene, true)
	check_bits(f.warning, Config.DIGESTION.WARNING_TIME - DT)
	p.state = "free"
	f.update(DT, scene, false)
	check_bits(f.warning, Config.DIGESTION.WARNING_TIME - DT)
	# Due while he eats (he can move, but is not free): no poop yet, and no ring while due.
	f._digestion.warning_left = DT
	p.state = "eat"
	f._hide_marker._pulses.clear()
	for k: int in 40:
		f.update(DT, scene, true)
	check(f._digestion.due and f.warning == 0.0, "due")
	check(f._piles.is_empty() and p.state == "eat", "no poop while not free")
	check(f._hide_marker._pulses.is_empty(), "no ring while due")
	# A pace walk: no poop either.
	p.state = "free"
	f.update(DT, scene, false)
	check(f._piles.is_empty(), "no poop in a pace walk")
	# Free: the poop, just behind him.
	var behind: SvProjection.Vec2 = Needs.poop_offset(p.vx, p.vy)
	var x: float = p.gx + behind.x
	var y: float = p.gy + behind.y
	f.update(DT, scene, true)
	check_eq(f._piles.size(), 1, "the pile")
	check(f._piles[0].gx == x and f._piles[0].gy == y, "just behind him")
	check(f._pile_marks == [{"x": x, "y": y, "age": f._piles[0].age}], "its mark")
	check_eq(p.state, "poop", "the squat")
	check(f._hide_spot == null and not f._digestion.due and not f._digestion.warning, "done")
	check_bits(f._digestion.meter, 5.0)
	check_bits(float(scene.state["belly"]["digestion"]), 5.0)
	check_bits(float(scene.state["belly"]["poops"]), 1.0)
	check_eq(_events(rig, "sound").back(), ["poop"], "its sound")
	_close(rig)


func test_the_hide_tip_comes_once_a_scene_and_not_without_a_hiding_place() -> void:
	var state: Dictionary = CampaignRules.new_campaign()
	state["belly"]["digestion"] = Config.DIGESTION.MAX + 5
	var rig: Rig = _rig("study", 1, "1.2", state)
	var scene: StoryScene = rig.scene
	var f: Forage = _layer(rig)
	f.begin(scene, _walk_of(null, [], "", false, false))
	f.update(DT, scene, true)
	check(f._digestion.warning and f._hide_spot == null, "a warning in the study: no bush")
	check(_events(rig, "notice").is_empty() and not scene.has_meta(Forage.HIDE_TIPPED), "no tip")
	f.end(scene)
	state["belly"]["digestion"] = Config.DIGESTION.MAX + 5
	var g: Forage = _set_stage(rig, "neighborhood")
	g.begin(scene, _walk_of(null, [], "", false, false))
	g.update(DT, scene, true)
	check(g._hide_spot != null, "a bush on the neighborhood")
	check_eq(_events(rig, "notice"), [["POOP IN A BUSH!", Config.C.hotPink, 0.0]], "the tip")
	g._warned(scene)
	check_eq(_events(rig, "notice").size(), 1, "once a scene")
	check_eq(_events(rig, "sound"), [["warning"], ["warning"], ["warning"]], "a warning's sound each time")
	# Another scene: the tip again.
	var other: StoryScene = _scene_of(rig.game, 1, "1.3", CampaignRules.new_campaign(), rig.log_to)
	other.set_stage("neighborhood", {})
	var h: Forage = Forage.of(other)
	h._warned(other)
	check_eq(_events(rig, "notice").size(), 2, "a new scene: the tip again")
	_free_scene(other, [other.world] as Array[World], [h] as Array[Forage])
	_close(rig)


func test_a_bark_counts_within_bark_radius_and_barks_send_him_off_once() -> void:
	var rig: Rig = _rig("fair", 2, "2.2", {}, _jack())
	var scene: StoryScene = rig.scene
	var f: Forage = _layer(rig)
	f.begin(scene, _walk_of(null, [], "", true))
	f.barked(scene)
	check_eq(rig.log_to.events, [], "no bully: nothing")
	var home: SvProjection.Vec2 = _v(10.5, 20.5)
	var r: Forage.Raider = _raider_at(rig, home, 10.5, 20.5)
	var radius: float = Config.STORY.RAIDER.BARK_RADIUS
	scene.world.teleport(10.5 + radius + 1e-6, 20.5)
	f.barked(scene)
	check_bits(r.barks, 0.0)
	scene.world.teleport(10.5 + radius, 20.5)
	f.barked(scene)
	check_bits(r.barks, 1.0)
	check(r.fled == null and r.actor._emote_anim == "hurt" and r.actor._emote_left == 0.4, "one bark: hurt, not off")
	check_eq(rig.log_to.events, [], "nothing said yet")
	r.target = f._treats[0]
	f.barked(scene)
	check_bits(r.barks, Config.STORY.RAIDER.BARKS)
	check(r.fled is float and float(r.fled) == 0.0 and r.target == null, "off he runs, the treats his no more")
	check(r.actor.behavior == {"kind": "goto", "to": home, "speed": Config.STORY.RAIDER.FLEE_SPEED, "run": true},
		"home, running: %s" % str(r.actor.behavior))
	var jack: Dictionary = Speakers.speaker_of("jack")
	check_eq(rig.log_to.events, [[0.0, "say", "YELP!", jack["color"]], [0.0, "sound", "flee"],
		[0.0, "notice", "%s RUNS OFF!" % jack["name"], Config.C.green, 0.0]], "YELP, the sound, the notice")
	check_bits(float(scene.state["belly"]["shooed"]), 1.0)
	f.barked(scene)
	check_bits(r.barks, Config.STORY.RAIDER.BARKS)
	check_eq(rig.log_to.events.size(), 3, "a bully running off hears no more")
	_close(rig)


func test_a_bully_comes_after_AFTER_while_MIN_TREATS_lie_and_again_after_AGAIN() -> void:
	var R: Dictionary = {"AFTER": Config.STORY.RAIDER.AFTER, "AGAIN": Config.STORY.RAIDER.AGAIN,
		"MIN": Config.STORY.RAIDER.MIN_TREATS}
	var rig: Rig = _rig("fair", 2, "2.2", {}, _jack())
	var scene: StoryScene = rig.scene
	var f: Forage = _layer(rig)
	f.begin(scene, _walk_of(null, [], "", false))
	check_bits(f._raid_in, INF)
	f.end(scene)
	f.begin(scene, _walk_of(null, [], "", true))
	check_bits(f._raid_in, R["AFTER"])
	# Keep the MIN_TREATS nearest him.
	var p: Zampano = scene.player
	while f._treats.size() > int(R["MIN"]):
		var far: Items.Treat = f._treats[0]
		for t: Items.Treat in f._treats:
			if JsMath.hypot(t.gx - p.gx, t.gy - p.gy) > JsMath.hypot(far.gx - p.gx, far.gy - p.gy):
				far = t
		f._remove_treat(far)
	f.update(DT, scene, true)
	check_bits(f._raid_in, R["AFTER"] - DT)
	check(f._raider == null, "not before AFTER")
	f._raid_in = DT
	f.update(DT, scene, true)
	check(f._raider != null and scene.actors.has(Forage.RAIDER_NAME), "a bully comes, MIN_TREATS lying")
	check_bits(f._raid_in, R["AGAIN"])
	check_eq(f._raids, 1, "one raid")
	check(f._raider.target != null and f._treats.has(f._raider.target), "he goes for one")
	check_eq(f._raider.actor.animator.key, "jackKnight", "in his armour")
	check_eq(_events(rig, "notice"), [["JACK IS AT YOUR TREATS: BARK!", Config.C.orange, 0.0]], "the notice")
	# One Jack at a time: none while he is on the stage (by figure, whoever the actor is).
	check(f._raider_defs(scene).size() == 1, "the raider himself does not count")
	scene.add_actor("someone", "jack", _v(20.5, 20.5))
	check(f._raider_defs(scene).is_empty(), "another Jack on the stage: none")
	f.end(scene)
	check(f._raider == null and not scene.actors.has(Forage.RAIDER_NAME) and f._raid_in == INF, "end: he goes")
	f.begin(scene, _walk_of(null, [], "", true))
	check_bits(f._raid_in, INF)
	scene.remove_actor("someone")
	f.end(scene)
	# Fewer than MIN_TREATS: none comes, and the clock starts again.
	f.begin(scene, _walk_of(null, [], "", true))
	f._remove_treat(f._treats[0])
	f._raid_in = DT
	f.update(DT, scene, true)
	check(f._raider == null, "too few treats: none")
	check_bits(f._raid_in, R["AGAIN"])
	_close(rig)


func test_a_bully_leaves_when_too_few_treats_lie_fades_out_and_is_dismissed() -> void:
	var rig: Rig = _rig("fair", 2, "2.2", {}, _jack())
	var scene: StoryScene = rig.scene
	var f: Forage = _layer(rig)
	f.begin(scene, _walk_of(null, [], "", true))
	var home: SvProjection.Vec2 = _v(10.5, 20.5)
	var r: Forage.Raider = _raider_at(rig, home, 10.5, 20.5)
	while f._treats.size() >= int(Config.STORY.RAIDER.MIN_TREATS):
		f._remove_treat(f._treats.back())
	f.update(DT, scene, true)
	check(r.fled is float and float(r.fled) == 0.0, "too few treats: he goes")
	check(r.actor.behavior == {"kind": "goto", "to": home, "speed": Config.STORY.RAIDER.SPEED}, "walking home: %s"
		% str(r.actor.behavior))
	var R_FLEE: float = Config.STORY.RAIDER.FLEE_TIME
	var R_FADE: float = Config.STORY.RAIDER.FADE
	r.fled = 1.0
	f.update(DT, scene, true)
	check_bits(r.actor.fade, 1.0)
	r.fled = R_FLEE - R_FADE / 2
	f.update(DT, scene, true)
	check_bits(r.actor.fade, (R_FLEE - (R_FLEE - R_FADE / 2 + DT)) / R_FADE)
	r.fled = R_FLEE - 2 * DT
	f.update(DT, scene, true)
	check(f._raider == r, "not yet")
	f.update(DT, scene, true)
	check(f._raider == null and not scene.actors.has(Forage.RAIDER_NAME), "dismissed at FLEE_TIME")
	check_bits(f._raid_in, Config.STORY.RAIDER.AGAIN)
	_close(rig)


func test_a_bully_eats_within_reach_gives_up_after_stuck_and_jeers_in_turn() -> void:
	var rig: Rig = _rig("fair", 2, "2.2", {}, _jack())
	var scene: StoryScene = rig.scene
	var f: Forage = _layer(rig)
	f.begin(scene, _walk_of(null, [], "", true, false))
	var reach: float = Config.STORY.RAIDER.REACH
	# His target REACH from him (an exact difference), seven more along the open row (the stalls of row 21 stand
	# between it and row 22).
	f._add_treat(reach, 20.5, 0.0)
	for k: int in 7:
		f._add_treat(14.5 + k, 20.5, float(k + 1))
	var r: Forage.Raider = _raider_at(rig, _v(10.5, 20.5), 10.5, 20.5)
	var t: Items.Treat = f._treats[0]
	r.target = t
	r.actor.set_grid_position(reach * 2, 20.5)
	f.update(DT, scene, true)
	check(not f._treats.has(t) and r.target == null, "eaten at REACH")
	check(r.actor._emote_anim == "eat" and r.actor._emote_left == Config.STORY.RAIDER.EAT_TIME
		and r.actor._action_locks_movement, "his eat clip")
	var lines: Array[String] = Raiders.JACK_AT_THE_TREATS.lines
	var color: String = Speakers.speaker_of("jack")["color"]
	check_eq(_events(rig, "say"), [[lines[0], color]], "a jeer at once")
	check_bits(r.jeer, Config.STORY.RAIDER.JEER_EVERY)
	# Not nearer for STUCK seconds: he gives that one up.
	var u: Items.Treat = f._treats[0]
	r.actor.set_grid_position(10.5, 20.5)
	r.target = u
	r.best = JsMath.hypot(u.gx - 10.5, u.gy - 20.5)
	r.held = Config.STORY.RAIDER.STUCK - DT
	f.update(DT, scene, true)
	check_bits(r.held, Config.STORY.RAIDER.STUCK)
	check(r.target == u, "STUCK itself is not past it")
	f.update(DT, scene, true)
	check(r.target == null and r.skip.has(u), "past STUCK: given up")
	f.update(DT, scene, true)
	check(r.target != null and r.target != u and f._treats.has(r.target), "another one")
	check(r.best == JsMath.hypot(r.target.gx - 10.5, r.target.gy - 20.5) and r.held == 0.0, "aimed afresh")
	check(r.actor.behavior["kind"] == "goto" and (r.actor.behavior["to"] as SvProjection.Vec2).x == r.target.gx,
		"going for it")
	# Jeers in turn, every JEER_EVERY (level 2's Jack has three lines: a fourth jeer is his first line again).
	r.jeer = 0.0
	f.update(DT, scene, true)
	r.jeer = 0.0
	f.update(DT, scene, true)
	r.jeer = 0.0
	f.update(DT, scene, true)
	check_eq(_events(rig, "say"), [[lines[0], color], [lines[1], color], [lines[2], color], [lines[0], color]],
		"his lines in turn")
	_close(rig)


func test_the_kit_piece_shows_scents_and_is_found_at_its_radii() -> void:
	var state: Dictionary = CampaignRules.new_campaign()
	for id: String in Kit.KIT_IDS:
		if id != "pennon":
			Kit.find_piece(state, id)
	var rig: Rig = _rig("tourney", 2, "2.2", state)
	var scene: StoryScene = rig.scene
	var p: Zampano = scene.player
	var f: Forage = _layer(rig)
	f.begin(scene, _walk_of(null, [], "", false, false))
	var item: Items.HiddenItem = Items.HiddenItem.new(Kit.kit_piece("pennon").sprite, 14.0, 5.5)
	scene.world.add_entity(item)
	f._kit = Forage.KitHold.new("pennon", item, false, null, 0.0)
	var K_SCENT: float = Config.STORY.KIT.SCENT
	scene.world.teleport(14.0 - K_SCENT - 1e-6, 5.5)
	f.update(DT, scene, true)
	check(not f._kit.scented and not item.reveal, "beyond SCENT: nothing")
	var draws: int = SvRandom.draws
	scene.world.teleport(14.0 - K_SCENT, 5.5)
	p.state = "eat"
	f.update(DT, scene, true)
	check(f._kit.scented and not item.reveal, "at SCENT: scented, not shown")
	check_eq(p.state, "eat", "no sniff while not free")
	check_eq(_events(rig, "notice"), [["A SCENT... SOMETHING OF A KNIGHT", Config.C.yellow, 0.0]], "the notice")
	check(SvRandom.draws > draws, "a wisp")
	check_bits(f._wisp_t, Config.STORY.KIT.WISP_EVERY)
	f._kit.follow = true
	f.update(DT, scene, true)
	check_bits(f._kit.chase, DT)
	check_eq(_events(rig, "notice").size(), 1, "the notice once")
	# SHOW: 2.6 from (5.2, 5.5); RADIUS: 0.7 from (1.4, 5.5) (exact differences).
	var show: float = Config.STORY.KIT.SHOW
	var radius: float = Config.STORY.KIT.RADIUS
	item.set_grid_position(show * 2, 5.5)
	scene.world.teleport(show - 1e-6, 5.5)
	f.update(DT, scene, true)
	check(not item.reveal, "beyond SHOW: hidden")
	scene.world.teleport(show, 5.5)
	f.update(DT, scene, true)
	check(item.reveal, "at SHOW: shown")
	item.set_grid_position(radius * 2, 5.5)
	scene.world.teleport(radius - 1e-6, 5.5)
	f.update(DT, scene, true)
	check(f._kit != null, "beyond RADIUS: not his")
	scene.world.teleport(radius, 5.5)
	f.update(DT, scene, true)
	check(f._kit == null and not scene.world.entities.has(item), "at RADIUS: his")
	check(Kit.kit_complete(state["kit"]), "the twelfth piece")
	check_eq(_events(rig, "sound"), [["star"]], "the star")
	check_eq(_events(rig, "showcase"), [["kitPennon", "THE KNIGHT'S KIT: A PENNON (12/12)"]], "the close-up")
	check_eq(_events(rig, "notice").back(), ["THE KNIGHT'S KIT IS WHOLE", Config.C.green, Config.STORY.SHOWCASE.SECONDS],
		"whole: said as the close-up ends")
	# A piece he has already: taken off the stage, nothing said.
	var again: Items.HiddenItem = Items.HiddenItem.new(Kit.kit_piece("pennon").sprite, radius * 2, 5.5)
	scene.world.add_entity(again)
	f._kit = Forage.KitHold.new("pennon", again, false, null, 0.0)
	f.update(DT, scene, true)
	check(f._kit == null and not scene.world.entities.has(again), "taken")
	check_eq(_events(rig, "sound"), [["star"]], "no star again")
	_free_removed([item, again])
	_close(rig)


func test_a_kit_piece_is_hidden_once_clear_of_the_treats_within_a_tile() -> void:
	var rig: Rig = _rig("tourney", 2, "2.2")
	var scene: StoryScene = rig.scene
	var f: Forage = _layer(rig)
	var p: Zampano = scene.player
	var map: GameMap = scene.world.map
	var at: SvProjection.Vec2 = ForageRules.kit_hideout(map, Level.TilePoint.new(floori(p.gx), floori(p.gy)),
		[_v(p.gx, p.gy)] as Array[SvProjection.Vec2], float(JsMath.i32(f._seed) ^ (Kit.KIT_IDS.find("pennon") + 1)))
	check(at != null, "a hideout")
	f._add_treat(at.x + 1, at.y, 0.0)
	f._add_treat(at.x, at.y + 0.5, 1.0)
	f._add_treat(at.x - 0.5, at.y - 0.5, 2.0)
	f.begin(scene, _walk_of(null, [], "pennon", false, false))
	check(f._kit != null and f._kit.item.gx == at.x and f._kit.item.gy == at.y, "hidden at the hideout")
	check_eq(f._treats.size(), 1, "the treats within a tile of it gone")
	check_eq(f._treats[0].phase, 0.0, "the one a tile away kept")
	var item: Items.HiddenItem = f._kit.item
	f.end(scene)
	f.begin(scene, _walk_of(null, [], "pennon", false, false))
	check(f._kit.item == item, "hidden once")
	var hidden: int = 0
	for e: Entity in scene.world.entities:
		if e is Items.HiddenItem:
			hidden += 1
	check_eq(hidden, 1, "one piece on the stage")
	_close(rig)


func test_debug_state_rounds_as_the_ts_and_names_the_bully_and_the_piece() -> void:
	var rig: Rig = _rig("fair", 2, "2.2", {}, _jack())
	var scene: StoryScene = rig.scene
	var f: Forage = _layer(rig)
	f.begin(scene, _walk_of(null, [], "", true))
	f._digestion.meter = 42.25
	f._digestion.warning = true
	f._digestion.warning_left = 1.005
	var r: Forage.Raider = _raider_at(rig, _v(10.5, 20.5), 10.5, 20.5)
	var item: Items.HiddenItem = Items.HiddenItem.new(Kit.kit_piece("spurs").sprite, 3.5, 4.5)
	scene.world.add_entity(item)
	f._kit = Forage.KitHold.new("spurs", item, false, null, 0.0)
	var d: String = _diff(f.debug_state(), {"treats": float(f._treats.size()), "piles": 0.0, "digestion": 42.3,
		"warning": 1.0, "raider": {"who": "jack", "fled": false}, "kit": {"id": "spurs", "at": {"x": 3.5, "y": 4.5}}},
		"debug_state")
	check(d == "", d)
	r.fled = 0.5
	f._digestion.warning = false
	f._digestion.due = true
	f._digestion.meter = 0.05
	d = _diff(f.debug_state()["raider"], {"who": "jack", "fled": true}, "fled")
	check(d == "", d)
	check_bits(f.debug_state()["warning"], 0.0)
	check_bits(f.debug_state()["digestion"], 0.1)
	f._digestion.due = false
	check_bits(f.debug_state()["warning"], -1.0)
	_close(rig)


func test_pilot_advice_barks_at_a_bully_then_hides_then_follows_a_scent_then_eats() -> void:
	var rig: Rig = _rig("fair", 2, "2.2", {}, _jack())
	var scene: StoryScene = rig.scene
	var f: Forage = _layer(rig)
	var pl: Autopilot = Autopilot.new(_policy())
	f.begin(scene, _walk_of(null, [], "", true, false))
	var F_REACH: float = Config.STORY.PILOT.FORAGE.BARK_REACH
	# A bully BARK_REACH away: bark.
	var r: Forage.Raider = _raider_at(rig, _v(10.5, 20.5), F_REACH * 2, 20.5)
	scene.world.teleport(F_REACH, 20.5)
	var a: Forage.Advice = f.pilot_advice(scene, pl)
	check(a.bark and a.target == null, "at BARK_REACH: bark")
	# Within three times that, in a straight line: go to him.
	r.actor.set_grid_position(F_REACH + 7.0, 20.5)
	a = f.pilot_advice(scene, pl)
	check(not a.bark and a.target != null and a.target.x == F_REACH + 7.0 and a.target.y == 20.5, "go to him")
	r.actor.set_grid_position(F_REACH * 4 + 0.5, 20.5)
	a = f.pilot_advice(scene, pl)
	check(not a.bark and a.target == null, "farther: not him")
	# Running off: not him either.
	r.actor.set_grid_position(F_REACH * 2, 20.5)
	r.fled = 0.0
	a = f.pilot_advice(scene, pl)
	check(not a.bark and a.target == null, "fleeing: let him go")
	# A warning with a hiding place in a straight line: there (the same point).
	f._digestion.warning = true
	f._digestion.warning_left = 1.0
	f._hide_spot = _v(8.5, 20.5)
	a = f.pilot_advice(scene, pl)
	check(a.target == f._hide_spot and not a.bark, "the hiding place")
	CarrySteps.set_carried(scene, "SACK", true)
	a = f.pilot_advice(scene, pl)
	check(a.target == null and not a.bark, "a mouthful: not the hiding place, no treat")
	CarrySteps.set_carried(scene, null)
	f._hide_spot = null
	# A knight's scent: the roll decided once (by the hash), then followed until GIVE_UP.
	var item: Items.HiddenItem = Items.HiddenItem.new(Kit.kit_piece("pennon").sprite, 14.5, 20.5)
	scene.world.add_entity(item)
	f._kit = Forage.KitHold.new("pennon", item, false, null, 0.0)
	a = f.pilot_advice(scene, pl)
	check(f._kit.follow == null and a.target == null, "not scented: nothing decided")
	f._kit.scented = true
	a = f.pilot_advice(scene, pl)
	var roll: float = Rng.hash2(0.0, 70.0, 1.0)
	check_eq(f._kit.follow, roll < Config.STORY.PILOT.FORAGE.KIT_FOLLOW * (0.5 + 0.5 * 0.7), "the roll")
	f._kit.follow = true
	f._kit.chase = Config.STORY.PILOT.FORAGE.GIVE_UP - DT
	a = f.pilot_advice(scene, pl)
	check(a.target != null and a.target.x == 14.5 and a.target.y == 20.5, "following the scent")
	f._kit.chase = Config.STORY.PILOT.FORAGE.GIVE_UP
	a = f.pilot_advice(scene, pl)
	check(a.target == null, "given up at GIVE_UP")
	f._kit.follow = false
	f._kit.chase = 0.0
	a = f.pilot_advice(scene, pl)
	check(a.target == null, "not following")
	# The treats: the nearest within TREAT_REACH in a straight line, the first of equals.
	scene.world.teleport(10.5, 20.5)
	f._add_treat(11.5, 20.5, 0.0)
	f._add_treat(9.5, 20.5, 1.0)
	a = f.pilot_advice(scene, pl)
	check(a.target != null and a.target.x == 11.5 and not a.bark, "the first of two equals")
	f._remove_treat(f._treats[0])
	f._remove_treat(f._treats[0])
	var reach: float = Config.STORY.PILOT.FORAGE.TREAT_REACH
	scene.world.teleport(reach, 20.5)
	f._add_treat(reach * 2, 20.5, 2.0)
	a = f.pilot_advice(scene, pl)
	check(a.target == null, "at TREAT_REACH: too far")
	_free_removed([item])
	_close(rig)


## A test stage of its own: a corridor one tile wide, he at its west end (S), `length` tiles of ground east of him.
static func _corridor(key: String, length: int) -> void:
	var row: String = "#S" + ".".repeat(length) + "#"
	var def: StoryMaps.StoryMap = StoryMaps.StoryMap.new()
	def.theme = "greenzone"
	def.base = "."
	def.rows = PackedStringArray(["#".repeat(row.length()), row, "#".repeat(row.length())])
	StoryMaps.STORY_MAPS[key] = def


func test_a_bully_comes_in_as_near_as_the_first_bound_of_spawn_and_no_nearer() -> void:
	var near: float = Config.STORY.RAIDER.SPAWN[0]
	# Ground exactly SPAWN[0] east of him (a tile centre at that distance), then one tile short of it.
	_corridor("zzForageCorridor", int(near))
	_corridor("zzForageShort", int(near) - 1)
	var rig: Rig = _rig("zzForageCorridor", 2, "2.2", {}, _jack())
	var scene: StoryScene = rig.scene
	var f: Forage = _layer(rig)
	f.begin(scene, _walk_of(null, [], "", true, false))
	f._add_treat(5.5, 1.5, 0.0)
	f._raid(scene)
	check(f._raider != null and f._raider.home.x == 1.5 + near and f._raider.home.y == 1.5,
		"in at SPAWN[0] tiles: %s" % (str([f._raider.home.x, f._raider.home.y]) if f._raider != null else "none"))
	check_eq(f._raids, 1, "one raid")
	f.end(scene)
	var g: Forage = _set_stage(rig, "zzForageShort")
	g.begin(scene, _walk_of(null, [], "", true, false))
	g._add_treat(5.5, 1.5, 0.0)
	g._raid(scene)
	check(g._raider == null and g._raids == 0, "no ground as far: none comes")
	StoryMaps.STORY_MAPS.erase("zzForageCorridor")
	StoryMaps.STORY_MAPS.erase("zzForageShort")
	_close(rig)
