extends TestCase
## Godot-only (the TS tests the walk only through its pure rules and the playtest): the dream walk (WalkStep,
## godot/src/story/walk/walk_step.gd, with the forage, godot/src/story/walk/forage.gd, and what they drive: the
## markers, the goal pointer, the HUD, the notices, the actors) played as scripted traces on a Game built headless
## outside the tree (Storage in a scratch folder, the dump's art bank), against the TS's
## (scripts/godot/dump/walk_step.dump.ts: a StoryScene over the booted game with a test chapter of the run's level and
## bullies, resized 216 x 400 and entered by hand, its script built from a spec with the real factories, the walk's
## hooks named in the spec and written here as the dump writes them; Math.random counted from the run's seed, as
## SvRandom counts it here). Each run's script is built here from the fixture's spec with the Godot factories (S.stage,
## S.call_fn, S.card, S.wait, S.walk), each step stepped as the dump steps it (the recorded inputs first: the move as
## the input's override, the presses as triggers; then input.update, scene.update, scene.render), and compared as a
## trace (README, section 6): the discrete channels exactly (the draws, the running step's kind, collected / complete /
## pickups left, w.data, the notices' words, the sounds of the step, the scene's says, notices, says over a head and
## close-ups with their colours, the card shown, the HUD's objective and mode, the burning tiles and
## the sum of their keys, the arrow's caption, place and Graphics, the cones' and markers' Graphics, the forage's debug
## state, the metrics, his state / noRun / the action mode, the actors), the continuous values within 1e-6 (his place,
## w.time, w.nerve, w.thirst and his speedMul, the visor, the camera's place and shake, each actor's place and alert,
## the mirage, each arrow's points summed; measured with EPS 0, every run comes out bit for bit). The arrow is the TsArrow:
## the game's own stands elsewhere since 2026-12-28 (test_goal_pointer.gd). The runs
## (walk_step/run_*):
## - bucket: 1.1's walk on the neighborhood (a goal with the ivy landmark the walk itself places, noRun, the bucket's
##   onAction and onUpdate, the visor), still at first, treats eaten on the way (the digestion's warning, the hiding
##   place's tip, the squat and the pile), presses of every kind (action, PEE, BARK, the switch, SWORD and SHIELD), a
##   stop;
## - pickups: level 2 (a bully at the treats: barked off), a shard, a marvel with effects, a coin with effects, a relic
##   with a text (its card cut in), a spot (its ring, the pointer's caption), a tear, a thing with a sprite and a
##   close-up, a treat gathered as a thing (eaten), `need`, a counter, checkpoints, onPickup spawning one more; the
##   SWORD and SHIELD not had yet (level 2's notices);
## - pace: 1.2's dark corner on the study (pressure, a companion falling in, a charge breaking the line and the reset,
##   a turn back, stops, the warnings, Supervillained 95 making him unshakeable);
## - guard: the lawn, a guard's sight cone and a hostile's touch, caught: 'restart' twice (caughtText, caughtBack,
##   onReset, a checkpoint as the new start), a scene action that is not a bark (HIDE), forage off;
## - thirst: the lawn, a mirage moving ahead of him, his speed, running;
## - scramble: the neighborhood lane, the controls scrambled and settled (draws), a goal with `top`, `survive`, the
##   scene's own pointer (with its ring) then the walk's, `doneWhen`, a kit piece hidden;
## - fire: the neighborhood, the fire started, spreading (draws), HOT! (knocked back), run round;
## - pilot_bucket, pilot_pace: the bucket's and the pace's scripts played by the Autopilot (skill 0.7, choice first,
##   seed 1); pilot_pace_lawn: a pace walk up the neighborhood's lawn, past its treats, by the same Autopilot;
## - edge_radius, edge_charge, edge_fire, edge_squat: the edges a mutation check found the runs missing (a pickup
##   exactly at PICKUP_RADIUS, a stick exactly at CHARGE_MAG, the fire under him while he is hurt and the warning held
##   meanwhile, the poop held while he barks).

const SCRATCH: String = "user://test-storage/walk-runs/"
## The trace's tolerance for continuous fields (README, section 6).
const EPS: float = 1e-6
const DT: float = 1.0 / 60.0
## The view the dump lays its scenes out for.
const W: float = 216
const H: float = 400
const CAST: Array[String] = ["zampano", "watson", "jack", "jackKnight", "professor", "confusione"]
## The discrete record's channels (the dump's CHANNELS).
const CHANNELS: Array[String] = ["draws", "kind", "walk", "data", "notices", "sounds", "calls", "card", "hud", "fire",
	"arrow", "marks", "forage", "metrics", "player", "actors"]
## Where the game no longer does as the TS did (DECISIONS.md, "The round button keeps the scene's action"): the TS's walk came back from a
## card on BARK and stayed on it; now it comes back on the mode it had. By run, what the "player" channel holds from a step on: guard's
## walk is on HIDE after each of its two caught cards (up from 109 and 513), and on BARK again while a card is up and once the walk is over.
const MODE_KEPT: Dictionary = {"guard": [[207, ["free", false, "scene"]], [513, ["free", false, "bark"]], [611, ["free", false, "scene"]],
	[670, ["free", false, "bark"]]]}
## The pace scene's corner (1.2's CORNER).
static var CORNER: SvProjection.Vec2 = SvProjection.Vec2.new(3.5, 12.4)

var _bank_was: String = ""


## The AudioEngine with its `play` calls written down (the dump wraps `game.audio.play` the same way).
class SoundLog extends AudioEngine:
	var played: Array[String] = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append(sound_name)
		return super.play(sound_name, opts)


## The showcase with its `show_sprite` calls written down (the dump wraps `scene.showcase.show`).
class LogShowcase extends Showcase:
	var calls: Array

	func _init(view: Showcase.ShowcaseView, p_calls: Array) -> void:
		super(view)
		calls = p_calls

	func show_sprite(key: String, caption: String, opts: Dictionary = {}) -> void:
		calls.append(["showcase", key, caption])
		super.show_sprite(key, caption, opts)


## A scene whose says, notices and says over a head are written down (the dump wraps them), its showcase a
## LogShowcase in the place of the scene's.
class LogScene extends StoryScene:
	var calls: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)
		var old: Showcase = showcase
		var at: int = old.get_index()
		showcase = LogShowcase.new(old._view, calls)
		ui_layer.add_child(showcase)
		ui_layer.move_child(showcase, at)
		ui_layer.remove_child(old)
		old.free()

	func say(text: String, at: SvProjection.Vec2, color: String = Config.C.white) -> void:
		calls.append(["say", text, color])
		super.say(text, at, color)

	func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
		calls.append(["notice", text, color, delay])
		super.notice(text, color, delay)

	func say_over(a: Actor, text: String, color: String = Config.C.white) -> void:
		calls.append(["sayOver", text, color])
		super.say_over(a, text, color)


## Hooks writing their names into `fired`.
class Hooks extends StoryHooks:
	var fired: Array

	func _init(p_fired: Array) -> void:
		fired = p_fired

	func on_finished(_scene: StoryScene) -> void:
		fired.append("finished")

	func on_menu(_scene: StoryScene) -> void:
		fired.append("menu")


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


## The nodes a scene's exit queues (the test runner never flushes the queue): freed here, with the scene's world.
static func _free_scene(scene: StoryScene) -> void:
	_free_queued(scene.world_fx)
	_free_queued(scene.particles)
	_free_queued(scene.popups)
	_free_queued(scene.root)
	if is_instance_valid(scene.root):
		scene.root.free()


## A queued node freed now (a freed one is skipped: hence a Variant).
static func _free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


## `got` against `want` (a decoded fixture value): numbers within `eps` (exactly when 0), the rest equal, arrays and
## dictionaries walked (keys in the same order). The first difference ("" when none).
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


# ------------------------------------------------------------------ the hooks (the dump's)

## A call step's hook by name (the dump's CALLS).
static func _call_hook(hook_name: String) -> Callable:
	match hook_name:
		"guard":
			return func(ctx: StoryScene) -> void: ctx.actor("guard").sight = Actor.Sight.new(3.5, 0.6)
		"hostile":
			return func(ctx: StoryScene) -> void: ctx.actor("pug").hostile = true
		"follow":
			return func(ctx: StoryScene) -> void: ctx.actor("conf").set_behavior({"kind": "follow", "target": ctx.player,
				"distance": 1.2, "speed": 2.6})
	push_error("no call %s" % hook_name)
	return func(_ctx: StoryScene) -> void: pass


## 1.1's bucket echo (the dump's ON_ACTION.bucket).
static func _bucket_action(ctx: StoryScene, w: WalkStep.WalkState) -> void:
	ctx.player.start_action("bark", 0.3)
	BandSteps.play_instrument(ctx, "echo-bucket")
	ctx.say("BWOOF! (IT ECHOES INSIDE THE BUCKET.)", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy))
	if not w.data.get("bwoof", false):
		w.data["bwoof"] = true
		ctx.hush_music()
	BandSteps.discover_instrument(ctx, "echo-bucket")
	w.data["bow"] = 0.8


## A scene's own action that is not a bark (ON_ACTION.hush).
static func _hush_action(ctx: StoryScene, w: WalkStep.WalkState) -> void:
	w.data["hush"] = float(w.data.get("hush", 0.0)) + 1
	ctx.notice("HUSH...", Config.C.cyan)


## 1.1's bucket sliding down (ON_UPDATE.bucket).
static func _bucket_update(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
	var p: Zampano = ctx.player
	var still: bool = JsMath.hypot(p.vx, p.vy) < 0.2
	var still_t: float = float(w.data.get("stillT", 0.0)) + dt if still else 0.0
	var bow: float = JsMath.max(0, float(w.data.get("bow", 0.0)) - dt)
	w.data["stillT"] = still_t
	w.data["bow"] = bow
	var down: bool = still_t > Config.STORY.VISOR.STILL_AFTER or bow > 0
	ctx.visor = (JsMath.min(Config.STORY.VISOR.MAX, ctx.visor + Config.STORY.VISOR.DOWN_RATE * dt) if down
		else JsMath.max(0, ctx.visor - Config.STORY.VISOR.UP_RATE * dt))
	if not w.data.get("told", false) and w.time > 0.6:
		w.data["told"] = true
		ctx.notice("WALK ON TO PUSH THE BUCKET UP. STOP AND IT SLIDES DOWN", Config.C.cyan)


## 1.2's creak in the dark corner; past 4.4 s he is made unshakeable (ON_UPDATE.creak).
static func _creak_update(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
	var t: float = float(w.data.get("creak", Config.STORY.LESSONS.CREAK_EVERY)) - dt
	w.data["creak"] = t
	if t <= 0:
		w.data["creak"] = Config.STORY.LESSONS.CREAK_EVERY
		ctx.say("CREAK.", CORNER, "#9aa4c0")
		ctx.shake(1.5)
	if not w.data.get("brave", false) and w.time > 4.4:
		w.data["brave"] = true
		(ctx.state["meters"] as Dictionary)["supervillained"] = 95.0


## The first coin drops a shard elsewhere (ON_PICKUP.spawnOnce).
static func _spawn_once(_ctx: StoryScene, p: Dictionary, w: WalkStep.WalkState) -> void:
	w.data["last"] = p["label"] if p.get("label") != null else p["kind"]
	if p["kind"] == "coin" and not w.data.get("spawned", false):
		w.data["spawned"] = true
		w.spawn.call({"at": SvProjection.Vec2.new(8.5, 2.5), "kind": "shard", "label": "A SHARD THAT FELL"})


## A WalkDef from its spec (the dump's `walkDef`): the points as Vec2s, the hooks' names replaced by the hooks.
static func _walk_def(spec: Dictionary) -> Dictionary:
	var def: Dictionary = _points(spec)
	var hooks: Dictionary = {
		"onAction": {
			"bucket": func(ctx: StoryScene, w: WalkStep.WalkState) -> void: _bucket_action(ctx, w),
			"hush": func(ctx: StoryScene, w: WalkStep.WalkState) -> void: _hush_action(ctx, w),
		},
		"onUpdate": {
			"bucket": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void: _bucket_update(ctx, w, dt),
			"creak": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void: _creak_update(ctx, w, dt),
		},
		"onPickup": {
			"spawnOnce": func(ctx: StoryScene, p: Dictionary, w: WalkStep.WalkState) -> void: _spawn_once(ctx, p, w),
		},
		"caughtBack": {
			"again": func(_ctx: StoryScene, w: WalkStep.WalkState) -> String:
				return "AGAIN, FROM THE CHECKPOINT" if float(w.data.get("resets", 0.0)) > 0 else "BACK TO WHERE YOU STARTED, QUIETLY",
		},
		"onReset": {
			"count": func(_ctx: StoryScene, w: WalkStep.WalkState) -> void: w.data["resets"] = float(w.data.get("resets", 0.0)) + 1,
		},
		"pointer": {
			"lookHere": func(_ctx: StoryScene, w: WalkStep.WalkState) -> Variant:
				return {"at": SvProjection.Vec2.new(4.5, 2.5), "label": "LOOK HERE", "ring": true} if w.time < 2.5 else null,
		},
		"doneWhen": {
			"late": func(_ctx: StoryScene, w: WalkStep.WalkState) -> bool: return w.time > 6,
		},
	}
	for key: String in hooks:
		if def.get(key) is String:
			var table: Dictionary = hooks[key]
			if not table.has(def[key]):
				push_error("no %s hook %s" % [key, def[key]])
			def[key] = table.get(def[key])
	if def.get("fire") != null:
		var f: Dictionary = def["fire"]
		if f["startAfter"] == "after06":
			f["startAfter"] = func(w: WalkStep.WalkState) -> bool: return w.time > 0.6
		else:
			push_error("no startAfter %s" % f["startAfter"])
	return def


## A fixture's value with every {x, y} as a Vec2 (dictionaries and arrays copied, key order kept).
static func _points(v: Variant) -> Variant:
	if v is Dictionary:
		var dct: Dictionary = v
		if dct.size() == 2 and dct.has("x") and dct.has("y"):
			return SvProjection.Vec2.new(float(dct["x"]), float(dct["y"]))
		var out: Dictionary = {}
		for key: Variant in dct:
			out[key] = _points(dct[key])
		return out
	if v is Array:
		var arr: Array = []
		for x: Variant in v:
			arr.append(_points(x))
		return arr
	return v


## Builds a step from its spec with the Godot factories; a walk is noted in `walks`.
static func _build(spec: Array, walks: Array) -> Step:
	var a: Array = spec.slice(1)
	match str(spec[0]):
		"stage":
			return S.stage(a[0], _points(a[1]) if a.size() > 1 else [], _points(a[2]) if a.size() > 2 else {})
		"call":
			return S.call_fn(_call_hook(a[0]))
		"card":
			return S.card(a[0], a[1], a[2])
		"wait":
			return S.wait(float(a[0]))
		"gearOn":
			var style: String = a[0]
			return S.call_fn(func(ctx: StoryScene) -> void: HeadGearSteps.put_on_head_gear(ctx, style))
		"visor":
			var v: float = a[0]
			return S.call_fn(func(ctx: StoryScene) -> void: ctx.visor = v)
		"walk":
			var s: WalkStep = S.walk(_walk_def(a[0]))
			# Its arrow where the TS put it, so that every field of the run is still the TS's.
			s._arrow.free()
			s._arrow = TsArrow.new()
			walks.append(s)
			return s
	push_error("no step %s" % str(spec[0]))
	return null


## The dump's test chapter (level `number`, its bullies `raiders`) and its one sub-level, whose script is `script`.
static func _chapter_of(number: int, raiders: Array, script: Callable) -> CampaignTypes.ChapterDef:
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("T.1", "Test scene", "A TEST.", "ADAPTATION", script)
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = number
	chapter.title = "Test level"
	chapter.intro = "A TEST."
	chapter.cast = "NOBODY"
	chapter.theme = "study"
	chapter.music = "medieval"
	chapter.sub_levels = [sub]
	chapter.professor = {"text": "A TEST."}
	var defs: Array = []
	for r: Dictionary in raiders:
		var lines: Array[String] = []
		lines.assign(r["lines"])
		defs.append(CampaignTypes.RaiderDef.new(r["who"], r["speaker"], lines))
	chapter.raiders = defs
	return chapter


# ------------------------------------------------------------------ the runs

func test_the_bucket_walk_to_a_goal_with_its_landmark_eating_on_the_way_as_the_ts() -> void:
	_run("bucket")


func test_pickups_of_every_kind_a_counter_checkpoints_and_a_bully_barked_off_as_the_ts() -> void:
	_run("pickups")


func test_a_pace_walk_its_nerve_broken_and_reset_as_the_ts() -> void:
	_run("pace")


func test_a_guard_and_a_hostile_catching_him_restart_as_the_ts() -> void:
	_run("guard")


func test_thirst_and_the_mirage_as_the_ts() -> void:
	_run("thirst")


func test_the_scrambled_controls_and_the_scenes_own_pointer_as_the_ts() -> void:
	_run("scramble")


func test_the_fire_spreading_and_burning_him_as_the_ts() -> void:
	_run("fire")


func test_the_autopilot_through_the_bucket_walk_as_the_ts() -> void:
	_run("pilot_bucket")


func test_the_autopilot_through_the_pace_walk_as_the_ts() -> void:
	_run("pilot_pace")


## The autopilot in a pace walk leaves the lawn's treats be (no forage advice while his nerve is held).
func test_the_autopilot_up_the_lawn_at_a_walk_past_the_treats_as_the_ts() -> void:
	_run("pilot_pace_lawn")


## The edges the long runs miss (each let a mutation through): a pickup exactly PICKUP_RADIUS away is taken (`>` skips
## only a farther one: 1.95 - 1.25 is the double 0.7 itself); a stick pushed exactly CHARGE_MAG is a charge (`>=`); in
## the fire at his own start (a knockback of nothing) the burn waits for the hurt to end before it burns again, and a
## digestion warning carried over full waits while he is hurt; barking all through a warning, the poop waits till he is
## free. (The pace runs start past full too: no warning while his nerve is held.)
func test_a_pickup_exactly_at_the_pickup_radius_is_taken_as_the_ts() -> void:
	_run("edge_radius")


func test_a_stick_pushed_exactly_charge_mag_is_a_charge_as_the_ts() -> void:
	_run("edge_charge")


func test_standing_in_the_fire_burns_again_only_once_the_hurt_is_over_as_the_ts() -> void:
	_run("edge_fire")


func test_the_poop_waits_till_he_is_free_barking_all_through_a_warning_as_the_ts() -> void:
	_run("edge_squat")


func _run(run_name: String) -> void:
	var fx: Dictionary = Fixtures.load("walk_step/run_" + run_name)
	var lay: Dictionary = Fixtures.load("walk_step/run_%s_cont" % run_name)
	var bin: PackedFloat64Array = Fixtures.doubles("walk_step/run_%s_cont.bin" % run_name)
	check_eq(bin.size(), int(lay["moves"]) + int(lay["values"]), "the binary's doubles")
	var game: Game = _begin(str(fx["bank"]))
	var audio_was: AudioEngine = game.audio
	var sounds: SoundLog = SoundLog.new(game.settings)
	game.audio = sounds
	SvRandom.seed(int(fx["seed"]))
	var walks: Array = []
	var fired: Array = []
	var state: Dictionary = CampaignRules.new_campaign()
	if fx["belly"] != null:
		(state["belly"] as Dictionary)["digestion"] = float(fx["belly"])
	var spec: Array = fx["script"]
	var script: Callable = func() -> Array:
		var out: Array = []
		for s: Array in spec:
			out.append(_build(s, walks))
		return out
	var chapter: CampaignTypes.ChapterDef = _chapter_of(int(fx["level"]), fx["raiders"], script)
	var scene: LogScene = LogScene.new(game, state, chapter, chapter.sub_levels[0], Hooks.new(fired))
	scene.resize(W, H)
	var pilot: Autopilot = null
	if fx["pilot"] != null:
		var pp: Dictionary = fx["pilot"]
		pilot = Autopilot.new(Autopilot.PilotPolicy.new(pp["choice"], float(pp["skill"]), "knight", float(pp["seed"])))
	game.input.clear_pending()
	game.input.override = null
	scene.pilot = pilot
	scene.enter()
	check_eq(walks.size(), 1, "one walk")
	var walk: WalkStep = walks[0]
	var steps: int = int(fx["steps"])
	var channels: Dictionary = (fx["channels"] as Dictionary).duplicate()
	if MODE_KEPT.has(run_name):
		channels["player"] = (channels["player"] as Array) + (MODE_KEPT[run_name] as Array)
	var fields: Array = fx["fields"]
	var counts: Array = fx["counts"]
	var runs: Array = fx["runs"]
	var presses: Array = fx["presses"]
	var t: RunTrace = RunTrace.new(channels, counts, int(lay["moves"]))
	var diff: String = _compare(t, _row(scene, walk, sounds), _values(scene, walk, fields), bin, 0)
	var run_ptr: int = 0
	var run_now: bool = false
	var press_ptr: int = 0
	var scripted: bool = fx["pilot"] == null
	for k: int in range(1, steps + 1):
		if diff != "":
			break
		if scripted:
			while run_ptr < runs.size() and int(runs[run_ptr][0]) <= k:
				run_now = runs[run_ptr][1]
				run_ptr += 1
			game.input.override = SvInput.Override.new(bin[(k - 1) * 2], bin[(k - 1) * 2 + 1], run_now)
			while press_ptr < presses.size() and int(presses[press_ptr][0]) == k:
				game.input.trigger(presses[press_ptr][1])
				press_ptr += 1
		game.input.update(DT)
		scene.update(DT)
		scene.render(1, DT)
		diff = _compare(t, _row(scene, walk, sounds), _values(scene, walk, fields), bin, k)
	if diff != "":
		failures.append("%s: %s" % [current, diff])
	else:
		check_eq(t.off, bin.size(), "every continuous value read")
		check_eq(press_ptr, presses.size(), "every press applied")
	scene.exit()
	_deep_check(fired, fx["fired"], "the hooks")
	check_eq((fx["errors"] as Array).size(), 0, "the TS logged no error")
	game.audio = audio_was
	sounds.free()
	game.input.clear_pending()
	_free_scene(scene)
	_end(game)


func _deep_check(got: Variant, want: Variant, msg: String) -> void:
	var d: String = _diff(got, want, msg)
	if d != "":
		failures.append("%s: %s" % [current, d])


## A run's expected record: the discrete channels as they change ([step, value] each), the continuous values' counts
## ([step, n]) and the offset of the next continuous value in the binary (after the moves).
class RunTrace extends RefCounted:
	var channels: Dictionary
	var ptr: Dictionary = {}
	var want: Dictionary = {}
	var counts: Array
	var count_ptr: int = 0
	var count: int = 0
	var off: int

	func _init(p_channels: Dictionary, p_counts: Array, p_off: int) -> void:
		channels = p_channels
		counts = p_counts
		off = p_off


## Step `k`'s record (`row`, `values`) against the dump's: "" when they agree, else the first difference.
static func _compare(t: RunTrace, row: Dictionary, values: Array, bin: PackedFloat64Array, k: int) -> String:
	for n: String in CHANNELS:
		var list: Array = t.channels[n]
		var at: int = int(t.ptr.get(n, 0))
		while at < list.size() and int(list[at][0]) <= k:
			t.want[n] = list[at][1]
			at += 1
		t.ptr[n] = at
		var d: String = _diff(row[n], t.want.get(n), "step %d %s" % [k, n])
		if d != "":
			return d
	while t.count_ptr < t.counts.size() and int(t.counts[t.count_ptr][0]) <= k:
		t.count = int(t.counts[t.count_ptr][1])
		t.count_ptr += 1
	if values.size() != t.count:
		return "step %d: %d continuous values, expected %d" % [k, values.size(), t.count]
	var want_values: Array = Array(bin.slice(t.off, t.off + t.count))
	t.off += t.count
	return _diff(values, want_values, "step %d continuous" % k, EPS)


## The walk runs (or runs on, resumed after a cut-in).
static func _walking(scene: StoryScene) -> bool:
	var cur: Step = scene.current
	if cur == null:
		return false
	var inner: Step = (cur as Step.ResumeStep).inner if cur is Step.ResumeStep else cur
	return inner is WalkStep


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


## The instructions with a shape (walk_markers.dump.ts's gfxOf keeps those).
static func _shaped(g: SvGraphics) -> Array[SvGraphics.Instruction]:
	var out: Array[SvGraphics.Instruction] = []
	for ins: SvGraphics.Instruction in g.instructions:
		if not ins.shapes.is_empty():
			out.append(ins)
	return out


## The arrows the pointer filled: the sum of each one's points.
static func _fill_sums(g: SvGraphics) -> Array:
	var out: Array = []
	for ins: SvGraphics.Instruction in _shaped(g):
		if not (ins is SvGraphics.Fill):
			continue
		var sum: float = 0.0
		for x: float in (ins.shapes[0] as SvGraphics.PolyShape).points:
			sum += x
		out.append(sum)
	return out


## The discrete record of the step (the dump's `row`), channel by channel.
static func _row(scene: LogScene, walk: WalkStep, sounds: SoundLog) -> Dictionary:
	var cur: Step = scene.current
	var w: WalkStep.WalkState = walk.w
	var world: World = scene.world
	var pl: Zampano = world.player if world != null else null
	var f: Forage = Forage.peek(scene)
	var mode: StoryHud.Mode = scene.hud._mode
	var keys: Array[int] = walk._fire.keys()
	var key_sum: float = 0.0
	for key: int in keys:
		key_sum += key
	var arrow: OffscreenArrow = walk._arrow
	var drawn: bool = _walking(scene)
	var notices: Array = []
	for n: NoticeStack.Notice in scene._notices.items:
		notices.append(n.words)
	var played: Array = sounds.played.duplicate()
	sounds.played.clear()
	var calls: Array = scene.calls.duplicate(true)
	scene.calls.clear()
	var actors: Array = []
	for actor_name: String in scene.actors:
		actors.append([actor_name, scene.actors[actor_name].behavior["kind"]])
	var arrow_row: Variant = null
	var marks: Variant = null
	if drawn:
		var cap: PixelText = arrow._caption
		arrow_row = [arrow._caption_text, cap.visible if cap != null else null,
			[cap.position.x, cap.position.y] if cap != null and cap.visible else null,
			float(_shaped(arrow._g).size()), float(_fill_sums(arrow._g).size())]
		marks = [float(_shaped(walk._cones._g).size()), float(_shaped(walk._ring._g).size())]
	return {
		"draws": float(SvRandom.draws),
		"kind": cur.kind if cur != null else null,
		"walk": [w.collected, w.complete, float(walk._pickups.size())],
		"data": w.data.duplicate(true),
		"notices": notices,
		"sounds": played,
		"calls": calls,
		"card": [scene.cards.visible, scene.cards._shown],
		"hud": [_text_of(scene.hud._objective), [mode.label, mode.color] if mode != null else null],
		"fire": [float(keys.size()), key_sum],
		"arrow": arrow_row,
		"marks": marks,
		"forage": f.debug_state() if f != null else null,
		"metrics": [scene.metrics["restarts"], scene.metrics["caught"], scene.metrics["nerveBroken"]],
		"player": [pl.state, pl.no_run, scene.action_mode] if pl != null else null,
		"actors": actors,
	}


## The continuous record of the step (the dump's `values`): the run's fields, each actor's place and alert, the
## mirage, the arrows' points summed.
static func _values(scene: StoryScene, walk: WalkStep, fields: Array) -> Array:
	var w: WalkStep.WalkState = walk.w
	var world: World = scene.world
	var pl: Zampano = world.player if world != null else null
	var out: Array = []
	for n: String in fields:
		match n:
			"gx":
				out.append(pl.gx if pl != null else 0.0)
			"gy":
				out.append(pl.gy if pl != null else 0.0)
			"time":
				out.append(w.time)
			"nerve":
				out.append(w.nerve)
			"thirst":
				out.append(w.thirst)
			"speedMul":
				out.append(pl.speed_mul if pl != null else 0.0)
			"visor":
				out.append(scene.visor)
	if world != null:
		out.append_array([world.camera.x, world.camera.y, world.camera.shake_x])
	for actor_name: String in scene.actors:
		var a: Actor = scene.actors[actor_name]
		out.append_array([a.gx, a.gy, a.alert])
	if walk._mirage != null:
		out.append_array([walk._mirage.x, walk._mirage.y])
	if _walking(scene):
		out.append_array(_fill_sums(walk._arrow._g))
	return out
