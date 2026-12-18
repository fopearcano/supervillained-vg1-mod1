extends TestCase
## Godot-only (phase 13: src/story/walk/sackRace.ts has no TS test of its own; its rules are test_sack_race.gd's, the
## real 7.9 errand under the autopilot is the trace's, `npm run godot:trace -- --story=7.9`): the glue of 7.9's sacks in
## a walk (godot/src/story/walk/sack_race.gd, class SackRace) replayed as the TS dump plays src/story/walk/sackRace.ts
## (the fixtures `sack_race_walk/direct`, `clear` and `race`, scripts/godot/dump/sack_race_walk.dump.ts): a StoryScene
## over a Game built headless (the dump's view, art bank and seed; a test chapter of level 7; a fresh campaign with the
## `knight` ability; entered by hand) whose script is the burned quarter's stage, the lamp carried and a plain walk with
## the race's hooks merged in (`restartHere`, as the errand's), over the TS's ASHES_SACKS (read from the fixture).
## Each row compares the discrete record exactly (the running step; the race's counts, its heaps, what it has told, the
## lamp kept aside and his pace saved, the getters `declared` and `lost`; the posts and doors; each sack's run, path,
## where and sprint; the runners (name, path, leg, sack, on the stage, behaviour, goal, speed, run, the behaviour's keys
## in order); each sack's prop (its sack, HeadSack or PropEntity, z, depthBias, in the world, its sprite key, no map
## prop, not fadeable, the sack's variant-0 texture); the sack props in the world (one left behind shows); the label
## over him and his mouth; his speed factor and noRun; the actors (name, behaviour's kind and face); the restarts; the
## says and notices with their colours (a notice's delay too), the sounds with their options; the pointer's label and
## ring; the pilot hints' act and run for skill 0.7 and 0; onPerform's answer) and the continuous values within 1e-6
## (the draws, his place, the race's clock, next and lock, each sack's place and sprint, each runner's place, each
## prop's place, fade and previous place (where it was made, until the next step), each say's place, the pointer's
## place, the hints' targets).
## `direct`: every event of the glue on its own (the walk placed; two runs started, their head sacks (a 120 px man's z),
## followed, one's fade taken; the pilot's ahead with d = 0; a sprint; a swing out of reach, a bark and a swing in reach
## with the runners' lines; the nearer of two sacks picked up; the pointer and the hints between two posts exactly as
## far (the first of them); onPerform for every mode (MMPH and its notice once); `restore` by hand; knocked down (THE
## SACK FALLS) and not picked up again before REPICK; declared at each post; Watson's run (a dog: z 24; OOPS, MAN.); a
## runner led to the quay leg by leg (A SACK GOT AWAY); the pile's heap round to its first place; kept from the fifth;
## doneWhen at the last). `clear`: clear() with a sack running, two lying, one carried and runners who dropped theirs,
## then the race going on; on the way his pace set as a walk's `speed` and `noRun` would before a pick-up (what it saves
## and `restore` gives back), a runner's actor removed behind the race's back (the runner dropped, his head sack left
## where he was) and that sack barked at with no runner to say a line. `race`: the race played whole by the dump's
## recorded stick and presses (touched, barked at, cut with the sword, carried with a full mouth, knocked down by the
## walk's own knockdown, let go to the quay, every run over, cleared): the rows the dump wrote (every change, every 30
## steps).
## And Godot-only: HeadSack on a man and on a dog (its z, made 0.02 tiles past him (its previous place too, until a
## step), its sprite, no map prop, not fadeable, following him, his fade, a freed runner), the hooks' Callables.

const SCRATCH: String = "user://test-storage/sack-race-walk/"
const DT: float = 1.0 / 60.0
## What a row's discrete record holds where it is the same as the previous row's (the dump's).
const SAME: String = "="
## The continuous values' tolerance (godot/CLAUDE.md, "Tests": a replay compares as a trace).
const TOL: float = 1e-6

var _bank_was: String = ""


## The TS dump's hooks (`{ onFinished: () => {}, onMenu: () => {} }`).
class Hooks extends StoryHooks:
	pass


## The AudioEngine with its `play` calls written down with their options (the dump wraps `game.audio.play`).
class SoundLog extends AudioEngine:
	var played: Array = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append([sound_name, opts.duplicate()])
		return super.play(sound_name, opts)


## A scene whose says and notices are written down (the dump wraps `scene.say` and `scene.notice`).
class LogScene extends StoryScene:
	var calls: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func say(text: String, at: SvProjection.Vec2, color: String = Config.C.white) -> void:
		calls.append(["say", text, color, at.x, at.y])
		super.say(text, at, color)

	func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
		calls.append(["notice", text, color, delay])
		super.notice(text, color, delay)


## One play: the scene, its race and walk, the pilots the hints are asked of.
class Play extends RefCounted:
	var game: Game
	var scene: LogScene
	var race: SackRace
	var walks: Array[Step] = []
	var sounds: SoundLog
	var audio_was: AudioEngine
	var pilots: Array[Autopilot] = []


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


## The nodes a scene's exit queues (the test runner never flushes the queue): freed here, its world's root too.
static func _free_scene(scene: StoryScene) -> void:
	_free_queued(scene.world_fx)
	_free_queued(scene.particles)
	_free_queued(scene.popups)
	_free_queued(scene.root)
	if is_instance_valid(scene.root):
		scene.root.free()


static func _free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


## The fixture's SackRaceDef (the TS's ASHES_SACKS) as the Godot glue takes it: points as Vec2s, the keys in order.
static func _def_of(src: Dictionary) -> Dictionary:
	var paths: Array = []
	for p: Array in src["paths"]:
		var path: Array = []
		for q: Dictionary in p:
			path.append(SvProjection.Vec2.new(float(q["x"]), float(q["y"])))
		paths.append(path)
	var posts: Array = []
	for p: Dictionary in src["posts"]:
		var post: Dictionary = {}
		for k: Variant in p:
			var v: Variant = p[k]
			post[k] = SvProjection.Vec2.new(float(v["x"]), float(v["y"])) if v is Dictionary else v
		posts.append(post)
	var out: Dictionary = {}
	for k: Variant in src:
		if k == "paths":
			out[k] = paths
		elif k == "posts":
			out[k] = posts
		elif k == "special":
			var sp: Dictionary = src[k]
			out[k] = {"run": float(sp["run"]), "who": sp["who"], "line": sp["line"]}
		else:
			out[k] = (src[k] as Array).duplicate()
	return out


## The dump's scene (its makePlay): the burned quarter, the lamp, the walk with the race's hooks.
func _play(fx: Dictionary) -> Play:
	var pl: Play = Play.new()
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(str(fx["bank"]))
	pl.game = Game.new()
	pl.audio_was = pl.game.audio
	pl.sounds = SoundLog.new(pl.game.settings)
	pl.game.audio = pl.sounds
	SvRandom.seed(float(fx["seed"]))
	pl.race = SackRace.new(_def_of(fx["sacks"]))
	var race: SackRace = pl.race
	var walks: Array[Step] = pl.walks
	var objective: String = fx["objective"]
	var script: Callable = func() -> Array[Step]:
		var def: Dictionary = {"objective": objective, "restartHere": true}
		def.merge(race.walk(), true)
		var wk: Step = S.walk(def)
		walks.append(wk)
		var set_stage: Callable = func(ctx: StoryScene) -> void: ctx.set_stage("burnedQuarter", {"at": "S", "face": "N"})
		return [S.call_fn(set_stage), S.carry("A LAMP"), wk] as Array[Step]
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("T.1", "Test scene", "A TEST.", "ADAPTATION",
		script)
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = 7
	chapter.title = "Test level"
	chapter.intro = "A TEST."
	chapter.cast = "NOBODY"
	chapter.theme = "constantinople"
	chapter.music = "level7"
	chapter.sub_levels = [sub] as Array[CampaignTypes.SubLevelDef]
	chapter.professor = {"text": "A TEST."}
	var state: Dictionary = CampaignRules.new_campaign()
	(state["abilities"] as Array).append("knight")
	pl.scene = LogScene.new(pl.game, state, chapter, sub, Hooks.new())
	for skill: Variant in fx["skills"]:
		pl.pilots.append(Autopilot.new(Autopilot.PilotPolicy.new("first", float(skill), "knight")))
	pl.game.input.clear_pending()
	pl.game.input.override = null
	pl.scene.resize(float(fx["w"]), float(fx["h"]))
	pl.scene.enter()
	check_eq(pl.walks.size(), 1, "one walk")
	return pl


func _end(pl: Play) -> void:
	pl.scene.exit()
	_free_scene(pl.scene)
	pl.game.input.clear_pending()
	pl.game.input.override = null
	pl.game.audio = pl.audio_was
	pl.sounds.free()
	pl.game.free()
	SvRandom.seed(1)
	Game.window_override = Vector2i.ZERO
	EnvironmentArt.preload_environment_art(_bank_was)
	_wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") \
			and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


## The running walk (a resumed one's inner step), or null.
static func _walk_of(scene: StoryScene) -> WalkStep:
	var cur: Step = scene.current
	if cur is Step.ResumeStep:
		cur = (cur as Step.ResumeStep).inner
	return cur as WalkStep if cur is WalkStep else null


## The row the dump writes (its `snapshot`): {"d": the discrete record, "c": the continuous values}.
static func _snapshot(pl: Play, extra: Dictionary) -> Dictionary:
	var scene: LogScene = pl.scene
	var race: SackRace = pl.race
	var s: SackRaceRules.SackRaceState = race._s
	var p: Zampano = scene.player
	var c: Array = [float(SvRandom.draws), p.gx, p.gy, s.t, s.next, s.lock]
	for k: SackRaceRules.Sack in s.sacks:
		c.append_array([k.x, k.y, k.sprint_left])
	var runners: Array = []
	for x: SackRace.SackRunner in race._runners:
		var a: Actor = scene.actors.get(x.name)
		if a != null:
			c.append_array([a.gx, a.gy])
		var b: Variant = a.behavior if a != null else null
		runners.append([x.name, x.path, x.leg, float(s.sacks.find(x.sack)) if x.sack != null else -1.0, a != null,
			b["kind"] if b != null else null,
			[b["to"].x, b["to"].y] if b != null and b.get("to") != null else null,
			float(b["speed"]) if b != null and b.get("speed") != null else null,
			b.get("run") if b != null else null, (b as Dictionary).keys() if b != null else null])
	var entities: Array = scene.world.entities if scene.world != null else []
	var sack_texture: Texture2D = Textures.textures.get_tex(Manifest.sprite_name("sack", 0)).texture
	var props: Array = []
	for k: Variant in race._props:
		var e: PropEntity = race._props[k]
		c.append_array([e.gx, e.gy, e.fade, e.prev_x, e.prev_y, e.prev_z])
		props.append([float(s.sacks.find(k)), "HeadSack" if e is SackRace.HeadSack else "PropEntity", e.z, e.depth_bias,
			entities.has(e), e.kind, e.map_prop == null, e.fadeable, e.sprite.texture == sack_texture])
	var stage: float = 0
	for e: Variant in entities:
		if e is PropEntity and (e as PropEntity).kind == "sack":
			stage += 1
	var calls: Array = []
	for x: Array in scene.calls:
		if x[0] == "say":
			c.append_array([x[3], x[4]])
			calls.append(x.slice(0, 3))
		else:
			calls.append(x)
	scene.calls.clear()
	var walk: WalkStep = _walk_of(scene)
	var w: WalkStep.WalkState = walk.w if walk != null else null
	var pt: Variant = race._pointer(scene, w)
	if pt != null:
		var at: SvProjection.Vec2 = pt["at"]
		c.append_array([at.x, at.y])
	var hints: Array = []
	for ap: Autopilot in pl.pilots:
		var h: Variant = race._pilot(scene, w, ap)
		if h == null:
			hints.append(null)
			continue
		var target: SvProjection.Vec2 = h["target"]
		c.append_array([target.x, target.y])
		hints.append([h.get("act"), h.get("run")])
	var heaps: Array = []
	for n: float in race._heaps:
		heaps.append(n)
	var posts: Array = []
	for q: SvProjection.Vec2 in race._posts:
		posts.append([q.x, q.y])
	var starts: Array = []
	for q: SvProjection.Vec2 in race._starts:
		starts.append([q.x, q.y])
	var sacks: Array = []
	for k: SackRaceRules.Sack in s.sacks:
		sacks.append([k.run, k.path, k.where, k.sprinted])
	var actors: Array = []
	for n: String in scene.actors.keys():
		var b: Dictionary = scene.actors[n].behavior
		actors.append([n, b.get("kind"), b.get("face")])
	var sounds: Array = pl.sounds.played.duplicate()
	pl.sounds.played.clear()
	var cur: Step = scene.current
	var d: Dictionary = {
		"kind": cur.kind if cur != null else null,
		"race": [s.started, s.last, s.declared, s.lost, race._placed, race._done_when(scene, w), race.kept, heaps,
			race._told.keys(), race._before, [float(race._saved["speed"]), race._saved["noRun"]], race.declared, race.lost],
		"posts": posts,
		"starts": starts,
		"sacks": sacks,
		"runners": runners,
		"props": props,
		"stage": stage,
		"label": [CarrySteps.carrying(scene), CarrySteps.mouth_full(scene)],
		"player": [p.speed_mul, p.no_run],
		"actors": actors,
		"restarts": float(scene.metrics["restarts"]),
		"calls": calls,
		"sounds": sounds,
		"pointer": [pt["label"], pt.get("ring")] if pt != null else null,
		"hints": hints,
	}
	d.merge(extra, true)
	return {"d": d, "c": c}


## Equality as the dump's JSON text sees it (numbers as floats, any NaN equal to any NaN).
static func _same(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return float(a) == float(b) or (is_nan(float(a)) and is_nan(float(b)))
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for k: int in (a as Array).size():
			if not _same(a[k], b[k]):
				return false
		return true
	if a is Dictionary and b is Dictionary:
		if (a as Dictionary).size() != (b as Dictionary).size():
			return false
		for k: Variant in a:
			if not (b as Dictionary).has(k) or not _same(a[k], b[k]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b


## Deep equality as the fixture reads: numbers as floats, exactly (any NaN equals any NaN); dictionaries by their keys
## whatever the order; the rest with ==. The path of the first difference, or "".
static func _diff(got: Variant, want: Variant, path: String) -> String:
	if (got is int or got is float) and (want is int or want is float):
		var g: float = float(got)
		var w: float = float(want)
		return "" if g == w or (is_nan(g) and is_nan(w)) \
			else "%s: %s, want %s" % [path, JsNumber.to_str(g), JsNumber.to_str(w)]
	if got is Array and want is Array:
		if (got as Array).size() != (want as Array).size():
			return "%s: %s, want %s" % [path, str(got), str(want)]
		for k: int in (got as Array).size():
			var d: String = _diff(got[k], want[k], "%s[%d]" % [path, k])
			if d != "":
				return d
		return ""
	if got is Dictionary and want is Dictionary:
		var gk: Array = (got as Dictionary).keys()
		var wk: Array = (want as Dictionary).keys()
		gk.sort()
		wk.sort()
		if gk != wk:
			return "%s: keys %s, want %s" % [path, str(gk), str(wk)]
		for k: Variant in wk:
			var d: String = _diff(got[k], want[k], "%s.%s" % [path, k])
			if d != "":
				return d
		return ""
	if typeof(got) != typeof(want) or got != want:
		return "%s: %s, want %s" % [path, str(got), str(want)]
	return ""


## The continuous values within TOL (a trace's continuous fields), or the first difference.
static func _diff_c(got: Array, want: Array, path: String) -> String:
	if got.size() != want.size():
		return "%s: %d continuous values, want %d" % [path, got.size(), want.size()]
	for k: int in got.size():
		var g: float = float(got[k])
		var w: float = float(want[k])
		if is_nan(g) and is_nan(w):
			continue
		if not (absf(g - w) <= TOL):
			return "%s c[%d]: %s, want %s" % [path, k, JsNumber.to_str(g), JsNumber.to_str(w)]
	return ""


## Compares a row of Godot's with the fixture's: `want_d` the discrete record it stands for ("=" read already).
static func _diff_row(snap: Dictionary, want_d: Variant, want_c: Array, path: String) -> String:
	var d: String = _diff(snap["d"], want_d, path)
	return d if d != "" else _diff_c(snap["c"], want_c, path)


## One `direct`-like case: each op applied, then the row compared (k: the op's index).
func _ops_case(name_of: String) -> void:
	var fx: Dictionary = Fixtures.load("sack_race_walk/" + name_of)
	var c: Dictionary = fx["case"]
	var pl: Play = _play(fx)
	var scene: LogScene = pl.scene
	var race: SackRace = pl.race
	var ops: Array = c["ops"]
	var rows: Array = c["rows"]
	check_eq(ops.size(), rows.size(), "%s: a row per op" % name_of)
	var last_want: Variant = null
	var last_got: Variant = null
	for k: int in mini(ops.size(), rows.size()):
		var op: Array = ops[k]
		var extra: Dictionary = {}
		var walk: WalkStep = _walk_of(scene)
		var w: WalkStep.WalkState = walk.w if walk != null else null
		match str(op[0]):
			"update":
				for s: int in int(op[1]):
					pl.game.input.update(DT)
					scene.update(DT)
					scene.render(1, DT)
			"at":
				scene.player.set_grid_position(float(op[1]), float(op[2]))
			"mark":
				var m: SvProjection.Vec2 = scene.marker(str(op[1]))
				scene.player.set_grid_position(m.x + float(op[2]), m.y + float(op[3]))
			"nearSack":
				var sk: SackRaceRules.Sack = race._s.sacks[int(op[1])]
				scene.player.set_grid_position(sk.x + float(op[2]), sk.y + float(op[3]))
			"set":
				race._s.set(str(op[1]), float(op[2]))
			"fade":
				scene.actor(str(op[1])).fade = float(op[2])
			"sackTo":
				var sk: SackRaceRules.Sack = race._s.sacks[int(op[1])]
				var rr: SackRace.SackRunner = null
				for x: SackRace.SackRunner in race._runners:
					if x.sack == sk:
						rr = x
				var to: SvProjection.Vec2 = scene.actor(rr.name).behavior["to"]
				sk.x = to.x
				sk.y = to.y
			"toLeg":
				var a: Actor = scene.actors.get(str(op[1]))
				var to: Variant = a.behavior.get("to") if a != null else null
				if a != null and to != null:
					a.set_grid_position(to.x, to.y)
			"blow":
				(race.walk()["onBlow"] as Callable).call(scene, w, str(op[1]))
			"perform":
				extra["performed"] = (race.walk()["onPerform"] as Callable).call(scene, w, str(op[1]))
			"knock":
				(race.walk()["onKnockedDown"] as Callable).call(scene, w)
			"restore":
				race._restore(scene)
			"clear":
				race.clear(scene)
			"player":
				scene.player.speed_mul = float(op[1])
				scene.player.no_run = float(op[2]) != 0
			"remove":
				scene.remove_actor(str(op[1]))
			_:
				failures.append("%s: unknown op %s" % [current, op[0]])
				break
		var snap: Dictionary = _snapshot(pl, extra)
		var row: Array = rows[k]
		var want_d: Variant = last_want if row[1] is String and row[1] == SAME else row[1]
		# The dump's "=": the same as its previous row (Godot's must be the same as its own previous too).
		if row[1] is String and row[1] == SAME and not _same(snap["d"], last_got):
			failures.append("%s: %s op %d %s: changed where the TS did not" % [current, name_of, k, str(op)])
			break
		var diff: String = _diff_row(snap, want_d, row[2], "%s op %d %s" % [name_of, k, str(op)])
		if diff != "":
			failures.append("%s: %s" % [current, diff])
			break
		last_want = want_d
		last_got = snap["d"]
	_end(pl)


## Every event of the glue on its own (see the top): placed, started, followed, faded, the pilot's ahead (d = 0), a
## sprint, blows out of and in reach with the lines, picked up, onPerform for every mode, restore, knocked down and
## REPICK, declared at each post, Watson's run and line, a runner leg by leg to the quay, the heap round to its first
## place, kept and doneWhen.
func test_every_event_of_the_glue_as_the_ts() -> void:
	_ops_case("direct")


## clear(): the runners and the sacks still about leave the stage, his label and pace come back, the heaps stay; the
## race goes on without them.
func test_clear_takes_the_runners_and_the_loose_sacks_off_the_stage() -> void:
	_ops_case("clear")


## The race played whole by the dump's stick and presses, its rows compared (every change, every `every` steps).
func test_the_race_played_whole_as_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("sack_race_walk/race")
	var c: Dictionary = fx["case"]
	var pl: Play = _play(fx)
	var scene: LogScene = pl.scene
	var race: SackRace = pl.race
	var game: Game = pl.game
	var steps: int = int(c["steps"])
	var every: int = int(c["every"])
	var moves: Array = c["moves"]
	var presses: Array = c["presses"]
	var ops: Array = c["ops"]
	var rows: Array = c["rows"]
	var move_ptr: int = 0
	var press_ptr: int = 0
	var op_ptr: int = 0
	var row_ptr: int = 0
	var last_want: Variant = null
	var last_got: Variant = null
	var diff: String = ""
	for k: int in range(0, steps + 1):
		var forced: bool = k == 0 or k % every == 0
		if k > 0:
			while op_ptr < ops.size() and int(ops[op_ptr][0]) == k:
				forced = true
				match str(ops[op_ptr][1]):
					"knock":
						_walk_of(scene)._combat.on_knocked_down.call()
					"clear":
						race.clear(scene)
				op_ptr += 1
			while move_ptr < moves.size() and int(moves[move_ptr][0]) <= k:
				var mv: Array = moves[move_ptr]
				game.input.override = SvInput.Override.new(float(mv[1]), float(mv[2]), bool(mv[3]))
				move_ptr += 1
			while press_ptr < presses.size() and int(presses[press_ptr][0]) == k:
				game.input.trigger(str(presses[press_ptr][1]))
				press_ptr += 1
			game.input.update(DT)
			scene.update(DT)
			scene.render(1, DT)
		var snap: Dictionary = _snapshot(pl, {})
		var changed: bool = last_got == null or not _same(snap["d"], last_got)
		var due: bool = changed or forced
		var row: Variant = rows[row_ptr] if row_ptr < rows.size() else null
		var ts_due: bool = row != null and int(row[0]) == k
		if due != ts_due:
			var want_now: Variant = last_want if not ts_due or (row[1] is String and row[1] == SAME) else row[1]
			diff = "race step %d: a row in %s only (%s)" % [k, "Godot" if due else "the TS",
				_diff(snap["d"], want_now, "d")]
			break
		if not due:
			continue
		var want_d: Variant = last_want if row[1] is String and row[1] == SAME else row[1]
		diff = _diff_row(snap, want_d, row[2], "race step %d" % k)
		if diff != "":
			break
		last_want = want_d
		last_got = snap["d"]
		row_ptr += 1
	if diff != "":
		failures.append("%s: %s" % [current, diff])
	else:
		check_eq(row_ptr, rows.size(), "every row met")
		check_eq(press_ptr, presses.size(), "every press applied")
		check_eq(op_ptr, ops.size(), "every op applied")
		check_eq(move_ptr, moves.size(), "every move applied")
		check(race._done_when(scene, null), "every run over")
	_end(pl)


## The fixtures hold what the replays are meant to check (a dump regenerated without a case would pass unseen).
func test_the_fixtures_hold_every_case() -> void:
	var seen: Dictionary = {}
	for name_of: String in ["direct", "clear", "race"]:
		var c: Dictionary = Fixtures.load("sack_race_walk/" + name_of)["case"]
		var was: Dictionary = {}
		for row: Array in c["rows"]:
			if not row[1] is Dictionary:
				continue
			var d: Dictionary = row[1]
			# A sack stopped (running, now lying) with no line said: its runner was gone.
			var says: int = 0
			var stopped: int = 0
			for x: Array in d["calls"]:
				if x[0] == "say":
					says += 1
			for n: int in (d["sacks"] as Array).size():
				if d["sacks"][n][2] == "lying" and was.get(n) == "running":
					stopped += 1
				was[n] = d["sacks"][n][2]
			if stopped > says:
				seen["stopped with no runner"] = true
			for rn: Array in d["runners"]:
				if not rn[4]:
					seen["a runner off the stage"] = true
			var saved: Array = d["race"][10]
			if saved[1] and float(saved[0]) != 1.0:
				seen["his own pace saved"] = true
			for x: Array in d["calls"]:
				seen["%s %s" % [x[0], x[1]]] = true
			for x: Array in d["sounds"]:
				seen["sound %s" % x[0]] = true
			for pr: Array in d["props"]:
				seen["prop %s %s" % [pr[1], JsJson.number_text(float(pr[2]))]] = true
			for sk: Array in d["sacks"]:
				seen["where %s" % sk[2]] = true
				if sk[3]:
					seen["sprinted"] = true
			if d.get("performed") != null:
				seen["performed %s" % str(d["performed"])] = true
			var r: Array = d["race"]
			if r[5]:
				seen["done"] = true
			if r[6]:
				seen["kept"] = true
			for n: Variant in r[7]:
				seen["heap %s" % JsJson.number_text(float(n))] = true
			if d["pointer"] != null:
				seen["pointer %s %s" % [d["pointer"][0], str(d["pointer"][1])]] = true
	for want: String in ["notice A LOOTER RUNS FOR THE SHIPS WITH A SACK!", "notice ANOTHER SACK RUNS FOR THE SHIPS!",
			"say IT WAS LYING IN THE STREET!", "say I WAS TAKING IT TO THE PILE! THE OTHER PILE!", "say NOBODY MADE ME SWEAR!",
			"say TAKE IT, THEN! THERE IS MORE!", "say OOPS, MAN.", "say MMPH!", "say WOOF!",
			"notice A SACK: TO THE PILE, OR TO A POST", "notice YOUR MOUTH IS FULL: TAKE IT TO THE PILE OR A POST",
			"notice SACK DECLARED (1)", "notice SACK DECLARED (7)", "notice A SACK GOT AWAY", "notice THE SACK FALLS",
			"sound click", "sound hit", "sound treat", "sound coin", "sound hurt", "sound bark", "sound swish",
			"prop HeadSack 24", "prop HeadSack 79", "prop HeadSack 81", "prop HeadSack 78", "prop PropEntity 0",
			"where running", "where lying", "where carried", "where declared", "where lost", "sprinted",
			"performed true", "performed false", "done", "kept", "heap 5", "pointer A SACK FOR THE SHIPS <null>",
			"pointer A SACK <null>", "pointer THE PILE true", "pointer A POST true", "stopped with no runner",
			"a runner off the stage", "his own pace saved"]:
		check(seen.has(want), "the fixtures hold: %s" % want)


## A head sack on a man of the 120 px cast rides on his head (his body box's top less 22 px), on a dog on his back (24
## px); it is made 0.02 tiles past him (its previous place too: `setPosition`), the sack's sprite (variant 0), no map
## prop, not fadeable, drawn over him (depthBias 0.6), follows him at each step and takes his fade; a freed runner
## (Godot-only guard) leaves it where it was.
func test_a_head_sack_rides_its_runner() -> void:
	var sack_texture: Texture2D = Textures.textures.get_tex(Manifest.sprite_name("sack", 0)).texture
	for who: String in ["knight", "watson"]:
		Build.ensure_characters([who])
		var a: Actor = Actor.new("r", who, 3.5, 4.25)
		var h: SackRace.HeadSack = SackRace.HeadSack.new(a)
		var body: Manifest.Body = Manifest.CHARACTERS[who].body
		check_eq(h.z, -body.box.y - 22 if body != null else 24.0, "%s: z" % who)
		check_eq(h.kind, "sack", "%s: the sack's sprite" % who)
		check(h.sprite.texture == sack_texture, "%s: the sack's texture, variant 0" % who)
		check(h.map_prop == null and not h.fadeable, "%s: no map prop, not fadeable" % who)
		check_eq(h.depth_bias, 0.6, "%s: depthBias" % who)
		check_eq([h.gx, h.gy], [3.5 + 0.02, 4.25 + 0.02], "%s: beside him" % who)
		check_eq([h.prev_x, h.prev_y], [3.5 + 0.02, 4.25 + 0.02], "%s: made beside him" % who)
		a.set_grid_position(7.25, 1.5)
		a.fade = 0.35
		h.update(DT)
		check_eq([h.gx, h.gy, h.fade], [7.25 + 0.02, 1.5 + 0.02, 0.35], "%s: follows him, his fade" % who)
		a.free()
		h.update(DT)
		check_eq([h.gx, h.gy, h.fade], [7.25 + 0.02, 1.5 + 0.02, 0.35], "%s: his runner freed, it stays" % who)
		h.free()
	check(Manifest.CHARACTERS["knight"].body != null, "the knight is a man of the 120 px cast")
	check(Manifest.CHARACTERS["watson"].body == null, "Watson is a dog")


## The walk's hooks: the TS's keys in its order, each a bound method of the race (no lambda holding it: whoever builds
## the walk keeps the race), and pointer and pilot nothing before the walk placed the race.
func test_the_walk_hooks_are_the_race_s_bound_methods() -> void:
	var race: SackRace = SackRace.new({"paths": [], "runners": [], "lines": [], "posts": []})
	var hooks: Dictionary = race.walk()
	check_eq(hooks.keys(), ["onUpdate", "onPerform", "onBlow", "onKnockedDown", "doneWhen", "pointer", "pilot"],
		"the keys")
	for k: Variant in hooks:
		var f: Callable = hooks[k]
		check(f.get_object() == race and not f.is_custom(), "%s: a bound method of the race" % k)
	check_eq([race.declared, race.lost, race.kept], [0.0, 0.0, false], "nothing declared, lost or kept")
	check(race._pointer(null, null) == null, "no pointer before the walk")
	check(race._pilot(null, null, null) == null, "no hint before the walk")
	check(not race._done_when(null, null), "not done before every run")
