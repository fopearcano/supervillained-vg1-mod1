extends TestCase
## Godot-only (the TS has no test of the walk): the dream walk (WalkStep, godot/src/story/walk/walk_step.gd; the TS's
## src/story/walk/walkStep.ts) on a real StoryScene over a stage, made as godot/tests/unit/test_story_steps.gd and
## test_follow_leader.gd make theirs (a headless Game, a test chapter of level 1 whose one sub-level's script stages
## `lawn`, level 1's lawn, runs the walk and notes its end), stepped as the game steps it (the input, the update, the
## drawing), with the dog put where each case needs him between steps; where a case needs the random draws alone, the
## walk's own `update` is called (the scene's other draws left out). Mirrors of the TS's rules check what the walk did:
## - completion: a reach goal (strictly inside GOAL_RADIUS or the goal's `radius`), `survive` with a goal and alone
##   (done at its time exactly: `>=`), pickups (all by default without a goal, `need`, none with a goal), `doneWhen` (false holds the walk, null counts
##   as true), `w.complete`, a walk with nothing to do that never ends by itself, the fight-less combat (no FightDef:
##   `fought`, never the fight's own end);
## - the objective's counter (`counter`: "OBJ - C n/need", the count held at `need`);
## - pickups picked backwards (the last within reach first) with their sounds (star, coin, treat), effects, label (said
##   in yellow for a marvel, cyan else), detail close-up and text card (the walk resumed after it), the burst's draws,
##   a treat gathered as a thing eaten (the belly), at PICKUP_RADIUS exactly (picked: `>` skips), `onPickup`'s
##   arguments, `w.spawn` from a hook; PickupEntity (its draw, its sprite, lying or bobbing, the marvel's pulse);
## - checkpoints (passed at 1.2 exactly, once per place, CHECKPOINT in green with the star, the restart point moved);
## - sight cones (the alert filled by dt x ALERT_GAIN x the difficulty's, emptied by ALERT_DECAY, clamped) and being
##   caught (the cone full, a hostile closer than HOSTILE_TOUCH, not at it): the sound, the shake, every alert emptied,
##   `metrics.caught`, `restart` (the card: caughtText or SPOTTED!, caughtBack or BACK TO WHERE YOU STARTED; then back
##   to the start, `restarts`, the nerve, `onReset`) and a callback's steps; nothing without `caught`;
## - pace and nerve (each step's delta mirrored: KEEP THE PACE, DO NOT CHARGE!, DO NOT TURN BACK!, the gain, the
##   pressure less what companions who follow him relieve (not bystanders, not names absent), unshakeable, the warnings
##   every WARN_EVERY, the HUD's NERVE, the line broken: its card, the reset), walking pace; the branches at their
##   boundaries (CHARGE_MAG, STILL_SPEED, the 0.3 speed, BACK_DOT, a companion's relief beyond the pressure giving
##   nothing) and the first update with dt 0 (the warning timer at 0 exactly warns);
## - thirst (the drain, the speed, the HUD's THIRST) and the mirage (it jumps toward the goal, or up-left without one,
##   THE LAKE MOVED; a point given is moved itself, as the TS's);
## - scramble (its one draw every EVERY s: options[floor(r * 4)] over seeds meeting every option, the first update with
##   dt 0 drawing (the timer at 0 exactly), the notice and the glitch, the stick turned; settled for good near the goal);
## - fire (startAfter, the first tile, FIRE! and the siren; then every `spread` s PER_TICK picks of two draws each, the
##   ignite rules: walkable, not the goal's tile, not burning; the knockback toward the restart point, HOT!, not while
##   hurt);
## - the goal pointer's caption (the goal's label, none when hidden, the nearest spot's or shard's label, never a
##   marvel's or a coin's, nothing once gathered, the scene's `pointer` with its label and ring) and the goal's `top`;
## - the forage's walk record (lay, goal, things, kit, the bullies only in a free walk) and a bark's `onBlow`;
## - the action button: onPerform taking over, a scene's own action on Space and on B when it is a BARK, a bark, a
##   sword swing that does not happen (no knight: no onBlow), the shield;
## - resume() keeping the action mode after a card, and a new walk starting on the first;
## - stop(): the pickups gone from the world, the flames no longer standing, the drawings and the pointer out of their
##   layers and queued for deletion, the controls off, the HUD's mode cleared, his speed and RUN back; a walk built and
##   never started frees its drawings when released;
## - S.walk's recording (a token and the def encoded) and its step outside recording.
## Elsewhere: a fight's own end, the pointer's STILL STANDING and the walk's autopilot in a fight (pilotFight, the
## dodges) are played by test_fight.gd's runs (phase 10: the fights, against the TS step by step) and by the level 1 to 3
## traces (`npm run trace -- --story=1.1`, `2.1`...).
## Then the fixtures of scripts/godot/dump/walk_sight.dump.ts (area walk_sight): lineOfSight and canSee computed by the
## TS on `lido` (the one stage where a sighted actor stands: 3.4's guard), `lawn` and `farms` (bushes): every line of
## sight exactly; every canSee exactly, except where Math.cos decides at the cone's edge (the fixture's `edge` rows),
## where a flip is allowed only if JsMath.cos(halfAngle) differs from the TS's Math.cos: the flips are listed (none
## measured: Godot's cos of every half angle of the fixtures, 170, equals Chromium's bit for bit); the bush rule's
## boundary rows (a bush exactly BUSH_HIDE away by Math.hypot: seen; just beyond: hidden) exactly.

const SCRATCH: String = "user://test-storage/walk-step/"
const DT: float = 1.0 / 60.0
const STORY := Config.STORY
const CAST: Array[String] = ["zampano", "jack", "knight", "professor"]
## The boundary flips measured at the cone's edge (map, group, row); none.
const COS_FLIPS: Array = []

var _bank_was: String = ""


## A StoryScene that writes down what is said, noticed, applied and shaken (then does it).
class LogScene extends StoryScene:
	## [text, x, y, color]
	var said: Array = []
	## [text, color]
	var noticed: Array = []
	var applied: Array = []
	var shaken: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func say(text: String, at: SvProjection.Vec2, color: String = Config.C.white) -> void:
		said.append([text, at.x, at.y, color])
		super.say(text, at, color)

	func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
		noticed.append([text, color])
		super.notice(text, color, delay)

	func apply(fx: Dictionary) -> void:
		applied.append(fx)
		super.apply(fx)

	func shake(amount: float) -> void:
		shaken.append(amount)
		super.shake(amount)


## The sounds played, in order (then played).
class SoundLog extends AudioEngine:
	var played: Array[String] = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append(sound_name)
		return super.play(sound_name, opts)


class Hooks extends StoryHooks:
	func on_finished(_scene: StoryScene) -> void:
		pass

	func on_menu(_scene: StoryScene) -> void:
		pass


## A game, its audio written down, the scene.
class Run extends RefCounted:
	var game: Game
	var sounds: SoundLog
	var audio_was: AudioEngine
	var scene: LogScene
	## What the script's last call noted (the walk over).
	var done: bool = false


## What the hooks of a case write down.
class Rec extends RefCounted:
	var calls: Array = []


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin() -> Run:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(_bank_was)
	Build.ensure_characters(CAST)
	var r: Run = Run.new()
	r.game = Game.new()
	r.audio_was = r.game.audio
	r.sounds = SoundLog.new(r.game.settings)
	r.game.audio = r.sounds
	r.game.input.clear_pending()
	return r


func _end(r: Run) -> void:
	if r.scene != null:
		_free_scene(r.scene)
	r.game.audio = r.audio_was
	r.sounds.free()
	r.game.input.override = null
	r.game.input.clear_pending()
	r.game.free()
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


## A scene of a test chapter of level 1 whose script is `steps` (built once): made, laid out 216 x 400, not entered.
static func _scene_of(r: Run, steps: Array) -> LogScene:
	var script: Callable = func() -> Array: return steps
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("T.1", "Test scene", "A TEST.", "ADAPTATION", script)
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = 1
	chapter.title = "Test level"
	chapter.intro = "A TEST."
	chapter.cast = "NOBODY"
	chapter.theme = "study"
	chapter.music = "medieval"
	chapter.sub_levels = [sub]
	chapter.professor = {"text": "A TEST."}
	r.scene = LogScene.new(r.game, CampaignRules.new_campaign(), chapter, sub, Hooks.new())
	r.scene.resize(216, 400)
	return r.scene


## The scene left, its world and the nodes its exit queues freed now (the test runner never flushes the queue).
static func _free_scene(scene: StoryScene) -> void:
	var w: World = scene.world
	scene.exit()
	if w != null and is_instance_valid(w.root):
		var parent: Node = w.root.get_parent()
		if parent != null:
			parent.remove_child(w.root)
		w.root.free()
	for n: Variant in [scene.world_fx, scene.particles, scene.popups, scene.root]:
		if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
			var parent: Node = (n as Node).get_parent()
			if parent != null:
				parent.remove_child(n)
			(n as Node).free()
	if is_instance_valid(scene.root):
		scene.root.free()


## One step of the game for the scene: the input, the update, the drawing.
static func _step(r: Run) -> void:
	r.game.input.update(DT)
	r.scene.update(DT)
	r.scene.render(1, DT)


## The walk running now (a resumed one's own), or null.
static func _walk(scene: StoryScene) -> WalkStep:
	var cur: Step = scene.current
	if cur is Step.ResumeStep:
		cur = (cur as Step.ResumeStep).inner
	return cur as WalkStep if cur is WalkStep else null


static func _v(x: float, y: float) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(x, y)


## The scene staging `lawn` (him at S facing NW, `setup` called after), the walk of `def`, then a call noting its end;
## entered and stepped once: the walk started, not yet updated.
func _walk_scene(r: Run, def: Dictionary, setup: Callable = Callable()) -> WalkStep:
	var stage: Callable = func(ctx: StoryScene) -> void:
		ctx.set_stage("lawn", {"skin": "plain", "at": "S", "face": "NW"})
		if setup.is_valid():
			setup.call(ctx)
	var done: Callable = func(_ctx: StoryScene) -> void: r.done = true
	var scene: LogScene = _scene_of(r, [S.call_fn(stage), S.walk(def), S.call_fn(done)])
	scene.enter()
	_step(r)
	var w: WalkStep = _walk(scene)
	check(w != null, "the walk runs")
	return w


## He is put at (x, y) and the game steps once.
static func _step_at(r: Run, x: float, y: float) -> void:
	r.scene.player.set_grid_position(x, y)
	_step(r)


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


## The HUD's objective as shown.
static func _objective(scene: StoryScene) -> String:
	return _text_of(scene.hud._objective)


## The notices noted since `from`, their texts.
static func _notices(scene: LogScene, from: int = 0) -> Array:
	var out: Array = []
	for n: Array in scene.noticed.slice(from):
		out.append(n[0])
	return out


## Steps until `until` (() -> bool) holds, at most `limit` steps; whether it held.
func _step_until(r: Run, until: Callable, limit: int) -> bool:
	for k: int in limit:
		if until.call():
			return true
		_step(r)
	return until.call()


# ------------------------------------------------------------------ completion

func test_a_reach_walk_is_done_strictly_inside_the_goal_radius() -> void:
	var r: Run = _begin()
	var w: WalkStep = _walk_scene(r, {"objective": "GO TO SEVEN", "goal": {"reach": "7"}, "forage": false})
	var g: SvProjection.Vec2 = r.scene.marker("7")
	check_eq(_objective(r.scene), "GO TO SEVEN", "the objective")
	check_eq([w._need, w._combat.active, w._combat.won], [0.0, false, true], "no count to make, no fight")
	_step_at(r, g.x + 1.0, g.y)
	check(not r.done and _walk(r.scene) == w, "1 tile off: running")
	_step_at(r, g.x + 0.81, g.y)
	check(not r.done, "0.81 off: running")
	_step_at(r, g.x + 0.79, g.y)
	check(r.done and _walk(r.scene) == null, "0.79 off (GOAL_RADIUS 0.8): done")
	_end(r)
	# Its own radius: at 1.5 exactly not reached (`<`), just inside it reached.
	r = _begin()
	w = _walk_scene(r, {"objective": "GO", "goal": {"reach": "7", "radius": 1.5}, "forage": false})
	g = r.scene.marker("7")
	_step_at(r, g.x + 1.5, g.y)
	check(not r.done, "at the radius exactly: running")
	_step_at(r, g.x + 1.49, g.y)
	check(r.done, "just inside its radius: done")
	_end(r)


func test_survive_holds_a_reached_goal_and_ends_a_walk_alone() -> void:
	var r: Run = _begin()
	var w: WalkStep = _walk_scene(r, {"objective": "WAIT THERE", "goal": {"reach": "7"}, "survive": 0.5, "forage": false})
	var g: SvProjection.Vec2 = r.scene.marker("7")
	var last: float = 0.0
	for k: int in 40:
		if r.done:
			break
		last = w.w.time
		_step_at(r, g.x, g.y)
	check(r.done, "done")
	check(last < 0.5 and w.w.time >= 0.5, "done at the first update with time >= survive (%s, %s)" % [last, w.w.time])
	_end(r)
	r = _begin()
	w = _walk_scene(r, {"objective": "HOLD ON", "survive": 0.25, "forage": false})
	var t: float = 0.0
	for k: int in 40:
		_step(r)
		t += DT
		check_eq(r.done, t >= 0.25, "a stand with nothing else ends once survived (%s)" % t)
		if r.done:
			break
	check(r.done, "done")
	_end(r)
	# Survived at the time itself (`>=`): `survive` the clock's own sum after 10 steps.
	var t10: float = 0.0
	for k: int in 10:
		t10 += DT
	r = _begin()
	w = _walk_scene(r, {"objective": "HOLD ON", "survive": t10, "forage": false})
	for k: int in 9:
		_step(r)
	check(not r.done, "9 steps: running")
	_step(r)
	check_eq([w.w.time, r.done], [t10, true], "at its time exactly: done")
	_end(r)


func test_pickups_count_all_by_default_need_or_none_with_a_goal_and_the_counter_shows_them() -> void:
	var r: Run = _begin()
	var pickups: Array = [{"at": "2", "kind": "coin"}, {"at": "6", "kind": "coin"}, {"at": "9", "kind": "relic"}]
	var w: WalkStep = _walk_scene(r, {"objective": "GATHER", "pickups": pickups, "counter": "LOAVES", "forage": false})
	check_eq([w._need, _objective(r.scene)], [3.0, "GATHER - LOAVES 0/3"], "all of them, the counter")
	var at: SvProjection.Vec2 = r.scene.marker("2")
	_step_at(r, at.x, at.y)
	check_eq([w.w.collected, _objective(r.scene), r.sounds.played.back()], [1.0, "GATHER - LOAVES 1/3", "coin"], "one")
	at = r.scene.marker("6")
	_step_at(r, at.x, at.y)
	check(not r.done, "two of three: running")
	at = r.scene.marker("9")
	_step_at(r, at.x, at.y)
	check_eq([r.done, w.w.collected, r.sounds.played.back()], [true, 3.0, "treat"], "the third (a relic: treat) ends it")
	_end(r)
	# need 1 of 2 lying together: both picked in one update, the counter held at need.
	r = _begin()
	var p: SvProjection.Vec2 = _v(5.5, 20.5)
	w = _walk_scene(r, {"objective": "ONE", "pickups": [{"at": p, "kind": "coin"}, {"at": p, "kind": "coin"}], "need": 1.0,
		"counter": "C", "forage": false})
	check_eq(_objective(r.scene), "ONE - C 0/1", "need 1")
	_step_at(r, p.x, p.y)
	check_eq([r.done, w.w.collected, _objective(r.scene)], [true, 2.0, "ONE - C 1/1"], "two gathered, count capped at 1/1")
	check(not r.scene.hud._objective.visible, "the next beat does not ask him to gather again")
	r.scene.resize(430, 200)
	check(not r.scene.hud._objective_shown, "turning the screen does not restore the retired objective")
	r.scene.hud.set_objective("THE NEXT WALK")
	check(r.scene.hud._objective_shown, "the next objective is visible")
	_end(r)
	# With a goal the count is none (need 0): the goal alone ends it.
	r = _begin()
	w = _walk_scene(r, {"objective": "GO", "goal": {"reach": "7"}, "pickups": [{"at": "2", "kind": "coin"}], "forage": false})
	check_eq(w._need, 0.0, "a goal: need 0")
	var g: SvProjection.Vec2 = r.scene.marker("7")
	_step_at(r, g.x, g.y)
	check_eq([r.done, w.w.collected], [true, 0.0], "done at the goal, nothing gathered")
	_end(r)
	# A goal and `need`: both.
	r = _begin()
	w = _walk_scene(r, {"objective": "BOTH", "goal": {"reach": "7", "label": "THE GATE"},
		"pickups": [{"at": "2", "kind": "spot", "label": "THE KEY"}], "need": 1.0,
		"forage": false})
	g = r.scene.marker("7")
	_step_at(r, g.x, g.y)
	check(not r.done, "at the gate without the key: running")
	check_eq(w._arrow._caption_text, "THE KEY", "point to what is missing")
	at = r.scene.marker("2")
	_step_at(r, at.x, at.y)
	check(not r.done, "the key away from the gate: running")
	check_eq(w._arrow._caption_text, "THE GATE", "now the gate can be reached")
	_step_at(r, g.x, g.y)
	check(r.done, "both: done")
	_end(r)


func test_extras_cannot_block_a_walk_or_buy_a_toll() -> void:
	var r: Run = _begin()
	var extra: Dictionary = {"at": _v(13.5, 22.5), "kind": "relic", "extra": true}
	var w: WalkStep = _walk_scene(r, {"objective": "HEAR THE NEWS", "forage": false,
		"pickups": [extra, {"at": "2", "kind": "spot", "label": "THE TENT"}]})
	_step(r)
	check_eq([w._need, w._arrow._caption_text], [1.0, "THE TENT"], "ignore the nearer bonus in the quota and pointer")
	var at: SvProjection.Vec2 = r.scene.marker("2")
	_step_at(r, at.x, at.y)
	check(r.done and w.w.collected == 1, "the discovery was optional")
	_end(r)

	r = _begin()
	var shared: SvProjection.Vec2 = _v(5.5, 20.5)
	var story: Dictionary = {"at": shared, "kind": "relic", "text": "HIS LETTER."}
	w = _walk_scene(r, {"objective": "GATHER", "forage": false, "need": 1.0,
		"pickups": [story, {"at": shared, "kind": "coin"}, extra]})
	check(w._toll_spare().is_empty(), "the extra cannot be used to calculate spare stores")
	w.w.spawn.call({"at": "2", "kind": "coin"})
	check_eq(w._toll_spare().size(), 2, "only the ordinary coins can be taken")
	check(w._toll_take(shared), "a coin can be taken from the shared spot")
	check(not w._toll_lies(shared) and w._pickups[0].def == story, "the story pickup remains protected")
	_end(r)


func test_a_required_foe_who_leaves_the_view_gets_an_edge_arrow() -> void:
	var r: Run = _begin()
	var setup: Callable = func(ctx: StoryScene) -> void:
		ctx.add_actor("bully", "jack", "7", {"kind": "idle"})
	var w: WalkStep = _walk_scene(r, {"objective": "BARK", "fight": {"foes": ["bully"]}, "forage": false}, setup)
	_step(r)
	check(w._arrow._arrow_at != null, "a distant opponent can be found again")
	var p: Zampano = r.scene.player
	r.scene.actor("bully").set_grid_position(p.gx - 1.0, p.gy)
	_step(r)
	check(w._arrow._arrow_at == null and w._arrow._caption_text == null, "nothing covers a foe already in view")
	_end(r)


func test_pickups_are_picked_backwards_with_their_sounds_effects_labels_close_up_and_card() -> void:
	var r: Run = _begin()
	var rec: Rec = Rec.new()
	var on_pickup: Callable = func(ctx: StoryScene, d: Dictionary, ws: WalkStep.WalkState) -> void:
		rec.calls.append([ctx == r.scene, d["kind"], ws.collected])
	var p: SvProjection.Vec2 = _v(5.5, 20.5)
	var coin: Dictionary = {"at": p, "kind": "coin", "label": "A COIN", "text": "SHINY."}
	var marvel: Dictionary = {"at": p, "kind": "marvel", "label": "MARVEL: A DOME", "effects": {"sentiment": 2.0}}
	var shard: Dictionary = {"at": p, "kind": "shard", "label": "A SHARD", "detail": "shard"}
	var walk_def: Dictionary = {"objective": "FIND", "pickups": [coin, marvel, shard], "onPickup": on_pickup, "forage": false}
	var w: WalkStep = _walk_scene(r, walk_def)
	check_eq(w._pickups.size(), 3, "three lying")
	for e: WalkStep.PickupEntity in w._pickups:
		check(r.scene.world.entities.has(e), "in the world")
	var played: int = r.sounds.played.size()
	var sentiment: float = float(r.scene.state["meters"]["sentiment"])
	# The burst's draws: one burst made alone, counted.
	SvRandom.seed(7)
	r.scene.particles.burst(0, 0, {"count": 10, "textures": ["sparkle", "pixel"], "colors": [0xffffff, 0xffe23a, 0x5ac8ff],
		"speed": [30, 70], "life": [0.4, 0.8], "drag": 3})
	var per_burst: int = SvRandom.draws
	var said: int = r.scene.said.size()
	var applied: int = r.scene.applied.size()
	r.scene.player.set_grid_position(p.x, p.y)
	SvRandom.seed(7)
	w.update(DT, r.scene)
	check_eq(SvRandom.draws, 3 * per_burst, "three bursts' draws, nothing else")
	check_eq(rec.calls, [[true, "shard", 1.0], [true, "marvel", 2.0], [true, "coin", 3.0]], "the last first")
	check_eq(r.sounds.played.slice(played, played + 3), ["treat", "star", "coin"], "their sounds in that order")
	check_eq(r.scene.applied.slice(applied), [{"sentiment": 2.0}], "the marvel's effects")
	check_bits(float(r.scene.state["meters"]["sentiment"]), sentiment + 2.0, "applied")
	var lines: Array = []
	for s: Array in r.scene.said.slice(said):
		lines.append(s)
	check_eq(lines, [["A SHARD", 5.5, 20.5, Config.C.cyan], ["MARVEL: A DOME", 5.5, 20.5, Config.C.yellow],
		["A COIN", 5.5, 20.5, Config.C.cyan]], "the labels said where they lay")
	check_eq([r.scene.showcase.visible, _text_of(r.scene.showcase._caption)], [true, "A SHARD"], "the shard's close-up")
	check(r.scene.current is CardSteps.CardStep, "the coin's card cut in")
	if r.scene.current is CardSteps.CardStep:
		var card: CardSteps.CardStep = r.scene.current
		check_eq([card._big, card._small, card._opts], ["A COIN", "SHINY.", {"color": Config.C.yellow, "seconds": 3.2, "dim": 0.35}],
			"the card")
	check(r.scene._runner.queue.size() >= 1 and r.scene._runner.queue[0] is Step.ResumeStep, "the walk resumes after it")
	check_eq([w._pickups.size(), w.w.collected], [0, 3.0], "all gathered")
	_end(r)


func test_a_resumed_walk_plays_every_final_pickup_card_in_collection_order_before_finishing() -> void:
	var r: Run = _begin()
	var picked: Array[String] = []
	var first: SvProjection.Vec2 = _v(5.5, 20.5)
	var last: SvProjection.Vec2 = _v(7.5, 20.5)
	var w: WalkStep = _walk_scene(r, {
		"objective": "HEAR ALL THREE.", "forage": false,
		"pickups": [
			{"at": first, "kind": "spot", "label": "ONE", "text": "FIRST."},
			{"at": last, "kind": "spot", "label": "THREE", "text": "LAST.", "effects": {"coins": 2.0}},
			{"at": last, "kind": "spot", "label": "TWO", "text": "SECOND."},
		],
		"onPickup": func(_ctx: StoryScene, d: Dictionary, _ws: WalkStep.WalkState) -> void: picked.append(d["label"]),
	})
	_step_at(r, first.x, first.y)
	check(r.scene.current is CardSteps.CardStep, "the first card opens")
	r.scene.debug_skip()
	check(_walk(r.scene) == w, "resumed the original walk")
	_step_at(r, last.x, last.y)
	for label: String in ["TWO", "THREE"]:
		var card: CardSteps.CardStep = r.scene.current as CardSteps.CardStep
		check(card != null and card._big == label, "a full turn for " + label)
		check(not r.done and not r.scene.controls_wanted, "still reading " + label)
		_step(r)
		check(r.scene.current == card, "the walk cannot dismiss " + label)
		r.scene.debug_skip()
	check(_walk(r.scene) == w, "only one resume after both cards")
	_step(r)
	check(r.done, "the next beat starts when the resumed walk checks its goal")
	check_eq(picked, ["ONE", "TWO", "THREE"], "each callback once")
	check_eq(r.scene.state["coins"], 2.0, "the reward once")
	_end(r)


func test_a_pickup_at_the_radius_is_picked_and_a_treat_gathered_as_a_thing_is_eaten() -> void:
	var r: Run = _begin()
	# 1.4 - 0.7 is 0.7 exactly (1.4 is 2 x 0.7): him at x 0.7 (in the wall's column: only the distance counts).
	var p: SvProjection.Vec2 = _v(1.4, 20.5)
	var w: WalkStep = _walk_scene(r, {"objective": "EAT", "pickups": [{"at": p, "kind": "coin", "sprite": "treat"},
		{"at": "2", "kind": "coin"}], "forage": false})
	var belly: Dictionary = r.scene.state["belly"]
	var treats: float = float(belly["treats"])
	_step_at(r, 0.6999999999999998, p.y)
	check(p.x - 0.6999999999999998 > STORY.PICKUP_RADIUS, "just beyond")
	check_eq(w.w.collected, 0.0, "just beyond PICKUP_RADIUS: left")
	_step_at(r, 0.7, p.y)
	check_bits(JsMath.hypot(p.x - 0.7, 0), STORY.PICKUP_RADIUS, "the distance is the radius")
	check_eq(w.w.collected, 1.0, "at PICKUP_RADIUS exactly: picked (`>` skips)")
	check_eq(float(belly["treats"]), treats + 1.0, "the treat eaten (the belly)")
	_end(r)


func test_spawn_adds_a_pickup_while_the_walk_runs() -> void:
	var r: Run = _begin()
	var rec: Rec = Rec.new()
	var on_update: Callable = func(ctx: StoryScene, ws: WalkStep.WalkState, dt: float) -> void:
		rec.calls.append([ctx == r.scene, dt])
		if rec.calls.size() == 2:
			ws.spawn.call({"at": "3", "kind": "shard", "label": "A WORD"})
	var w: WalkStep = _walk_scene(r, {"objective": "CATCH", "onUpdate": on_update, "forage": false})
	_step(r)
	check_eq(w._pickups.size(), 0, "none yet")
	_step(r)
	check_eq(rec.calls, [[true, DT], [true, DT]], "onUpdate (ctx, w, dt) once a step")
	check_eq(w._pickups.size(), 1, "spawned")
	var e: WalkStep.PickupEntity = w._pickups[0]
	var at: SvProjection.Vec2 = r.scene.marker("3")
	check_eq([e.gx, e.gy, r.scene.world.entities.has(e)], [at.x, at.y, true], "at its marker, in the world")
	_step(r)
	check_eq(w._arrow._caption_text, "A WORD", "the pointer names the shard (no goal)")
	_end(r)


func test_a_pickup_entity_draws_once_and_lies_or_bobs() -> void:
	var r: Run = _begin()
	SvRandom.seed(11)
	var r0: float = SvRandom.random()
	SvRandom.seed(11)
	var e: WalkStep.PickupEntity = WalkStep.PickupEntity.new({"at": "1", "kind": "marvel"}, 2.5, 3.5)
	check_eq(SvRandom.draws, 1, "one draw")
	check_bits(e._t, r0 * 6, "t = random * 6")
	check_eq([e.gx, e.gy, e.depth_bias, e.cull_box.x, e.cull_box.y, e.cull_box.w, e.cull_box.h], [2.5, 3.5, -0.2, -8.0, -24.0, 16.0, 26.0],
		"place, depth, cull box")
	check(e.sprite != null and e.sprite.scale == Vector2(2, 2), "a marvel: the sparkle, doubled")
	check_eq(e.get_child_count(), 2, "its shadow and its sprite")
	e.update(0.25)
	var t: float = r0 * 6 + 0.25
	check_eq(e.sprite.position.y, -6 - JsMath.round((JsMath.sin(t * 3) + 1) * 2), "it bobs")
	check(absf(e.sprite.modulate.a - (0.6 + 0.4 * JsMath.sin(t * 6))) < 1e-6, "the marvel pulses")
	e.free()
	var spot: WalkStep.PickupEntity = WalkStep.PickupEntity.new({"at": "1", "kind": "spot"}, 1.5, 1.5)
	check(spot.sprite == null and spot.get_child_count() == 0, "a spot has no sprite")
	spot.update(0.5)
	spot.free()
	var lying: WalkStep.PickupEntity = WalkStep.PickupEntity.new({"at": "1", "kind": "spot", "sprite": "treat"}, 1.5, 1.5)
	check(lying.sprite != null and lying._lying, "a thing with a sprite lies")
	lying.update(0.5)
	check_eq(lying.sprite.position.y, 0.0, "still")
	lying.free()
	var bob: WalkStep.PickupEntity = WalkStep.PickupEntity.new({"at": "1", "kind": "coin", "sprite": "treat", "bob": true}, 1.5, 1.5)
	check(not bob._lying, "bob: it floats")
	check_eq(bob.sprite.texture, Textures.textures.get_tex(Manifest.sprite_name("treat")).texture, "its own sprite")
	bob.free()
	_end(r)


func test_done_when_and_complete_and_a_walk_with_nothing_to_do() -> void:
	var r: Run = _begin()
	var gate: Dictionary = {"open": false, "args": []}
	var done_when: Callable = func(ctx: StoryScene, ws: WalkStep.WalkState) -> Variant:
		(gate["args"] as Array).append([ctx == r.scene, ws.time > 0])
		return gate["open"]
	var w: WalkStep = _walk_scene(r, {"objective": "GO", "goal": {"reach": "7"}, "doneWhen": done_when, "forage": false})
	var g: SvProjection.Vec2 = r.scene.marker("7")
	_step_at(r, g.x, g.y)
	check(not r.done, "doneWhen false holds it")
	check_eq(gate["args"], [[true, true]], "called once a step with (ctx, w)")
	gate["open"] = null
	_step_at(r, g.x, g.y)
	check(r.done, "doneWhen null counts as true (`?? true`)")
	_end(r)
	# Nothing to do: never done by itself; `complete` ends it.
	r = _begin()
	var calls: Array = [0]
	var on_update: Callable = func(_ctx: StoryScene, ws: WalkStep.WalkState, _dt: float) -> void:
		calls[0] = int(calls[0]) + 1
		if calls[0] == 30:
			ws.complete = true
	w = _walk_scene(r, {"objective": "WANDER", "onUpdate": on_update, "forage": false})
	for k: int in 29:
		_step(r)
	check(not r.done and _walk(r.scene) == w, "no goal, no pickups, no survive, no fight: running")
	_step(r)
	check(r.done, "w.complete: done")
	_end(r)


# ------------------------------------------------------------------ checkpoints, sight, caught

func test_checkpoints_pass_at_their_distance_once_and_move_the_restart_point() -> void:
	var r: Run = _begin()
	var cp: SvProjection.Vec2 = _v(2.4, 22.5)
	var same: SvProjection.Vec2 = _v(2.4, 22.5)
	var setup: Callable = func(ctx: StoryScene) -> void:
		ctx.add_actor("bully", "jack", _v(12.5, 3.5), {"kind": "idle"})
	var w: WalkStep = _walk_scene(r, {"objective": "RUN", "goal": {"reach": "7"}, "checkpoints": [cp, same, "9"],
		"caught": "restart", "forage": false}, setup)
	var start: SvProjection.Vec2 = r.scene.marker("S")
	check_eq([w._start0.x, w._start0.y], [start.x, start.y], "the restart point: where he began")
	var n: int = r.scene.noticed.size()
	var played: int = r.sounds.played.size()
	_step_at(r, 1.1999999999999997, 22.5)
	check(2.4 - 1.1999999999999997 > 1.2, "just beyond 1.2")
	check_eq(_notices(r.scene, n), [], "beyond 1.2: not passed")
	_step_at(r, 1.2, 22.5)
	check_bits(2.4 - 1.2, 1.2, "1.2 exactly")
	check_eq(r.scene.noticed.slice(n), [["CHECKPOINT", Config.C.green]], "passed at 1.2, once for both entries")
	check_eq(r.sounds.played.slice(played), ["star"], "the star")
	check_eq([w._start0.x, w._start0.y], [2.4, 22.5], "the restart point moved")
	check(w._start0 != cp, "a copy")
	_step_at(r, 2.4, 22.5)
	check_eq(r.scene.noticed.slice(n).size(), 1, "never again")
	# Caught (the bully, hostile, on him): back to the checkpoint.
	var bully: Actor = r.scene.actor("bully")
	bully.hostile = true
	bully.set_grid_position(6.5, 20.5)
	_step_at(r, 6.5, 20.5)
	check(r.scene.current is CardSteps.CardStep, "the caught card")
	bully.hostile = false
	bully.set_grid_position(12.5, 3.5)
	check(_step_until(r, func() -> bool: return _walk(r.scene) != null, 200), "the walk again")
	check_eq([r.scene.player.gx, r.scene.player.gy], [2.4, 22.5], "at the checkpoint")
	_end(r)


## The guard at (8.5, 20.5), facing him (idle, `face: player`), range 3, half angle 0.5; him 2 tiles east.
func _guard_scene(r: Run, def: Dictionary) -> WalkStep:
	var setup: Callable = func(ctx: StoryScene) -> void:
		var g: Actor = ctx.add_actor("guard", "knight", _v(8.5, 20.5), {"kind": "idle", "face": "player"})
		g.sight = Actor.Sight.new(3, 0.5)
		ctx.player.set_grid_position(10.5, 20.5)
	return _walk_scene(r, def, setup)


func test_a_sight_cone_fills_and_empties_and_a_full_one_sends_him_back() -> void:
	var r: Run = _begin()
	var resets: Array = []
	var on_reset: Callable = func(ctx: StoryScene, ws: WalkStep.WalkState) -> void: resets.append([ctx == r.scene, ws.nerve])
	var w: WalkStep = _guard_scene(r, {"objective": "SNEAK", "goal": {"reach": "7"}, "caught": "restart", "onReset": on_reset,
		"forage": false})
	var g: Actor = r.scene.actor("guard")
	var start: SvProjection.Vec2 = _v(w._start0.x, w._start0.y)
	check_eq([start.x, start.y], [10.5, 20.5], "the walk began where the setup put him")
	check_eq(w._alert_gain, 1.0, "KNIGHT")
	var alert: float = 0.0
	var steps: int = 0
	while steps < 100:
		_step_at(r, 10.5, 20.5)
		steps += 1
		alert = JsMath.max(0, JsMath.min(1, alert + DT * STORY.ALERT_GAIN * 1.0))
		check_eq(r.scene.current is CardSteps.CardStep, alert >= 1, "caught when full, not before (step %d)" % steps)
		if r.scene.current is CardSteps.CardStep:
			break
		check_bits(g.alert, alert, "the alert at step %d" % steps)
		check(not w._cones._g.instructions.is_empty(), "the cone drawn")
	check(r.scene.current is CardSteps.CardStep, "caught")
	if not (r.scene.current is CardSteps.CardStep):
		_end(r)
		return
	var card: CardSteps.CardStep = r.scene.current
	check_eq([card._big, card._small, card._opts], ["SPOTTED!", "BACK TO WHERE YOU STARTED", {"color": Config.C.red, "seconds": 1.6}],
		"the default texts")
	check_eq([g.alert, float(r.scene.metrics["caught"]), r.scene.shaken.back(), r.sounds.played.back() == "hurt" or
		r.sounds.played.has("hurt")], [0.0, 1.0, 3.0, true], "emptied, counted, shaken, hurt")
	check_eq(resets, [], "not reset until the card is over")
	# Out of his sight meanwhile: when the reset comes he is put back, the nerve and the hook.
	w.w.nerve = 0.5
	check(_step_until(r, func() -> bool: return _walk(r.scene) != null, 200), "the walk resumed")
	check_eq([r.scene.player.gx, r.scene.player.gy, float(r.scene.metrics["restarts"]), w.w.nerve], [10.5, 20.5, 1.0, 1.0],
		"back at the start, a restart, the nerve whole")
	check_eq(resets, [[true, 1.0]], "onReset (ctx, w) after the nerve is reset")
	# Behind his back the alert empties by ALERT_DECAY.
	g.alert = 0.5
	g.behavior = {"kind": "idle"}
	g.facing = _v(-1, 0)
	_step_at(r, 10.5, 20.5)
	check_bits(g.alert, JsMath.max(0, JsMath.min(1, 0.5 - DT * STORY.ALERT_DECAY)), "decay")
	g.alert = 0.01
	_step_at(r, 10.5, 20.5)
	check_eq(g.alert, 0.0, "clamped at 0")
	_end(r)


func test_the_difficulty_scales_the_alert_and_without_caught_nothing_happens() -> void:
	var r: Run = _begin()
	r.game.set_difficulty("squire")
	var w: WalkStep = _guard_scene(r, {"objective": "SNEAK", "goal": {"reach": "7"}, "forage": false})
	var g: Actor = r.scene.actor("guard")
	check_eq(w._alert_gain, float(Config.DIFFICULTY.LEVELS["squire"]["ALERT_GAIN"]), "SQUIRE's gain")
	_step_at(r, 10.5, 20.5)
	check_bits(g.alert, DT * STORY.ALERT_GAIN * w._alert_gain, "dt x ALERT_GAIN x 0.6")
	for k: int in 200:
		_step_at(r, 10.5, 20.5)
	check_eq([g.alert, float(r.scene.metrics["caught"]), _walk(r.scene) == w], [1.0, 0.0, true],
		"full, but no `caught`: nothing")
	_end(r)


func test_a_hostile_catches_closer_than_hostile_touch_and_a_callback_cuts_in() -> void:
	var r: Run = _begin()
	var got: Array = []
	var caught: Callable = func(ctx: StoryScene, ws: WalkStep.WalkState) -> Array:
		got.append([ctx == r.scene, ws.time > 0])
		return [S.card("GOT YOU")]
	var setup: Callable = func(ctx: StoryScene) -> void:
		ctx.add_actor("bully", "jack", _v(12.5, 3.5), {"kind": "idle"})
	var w: WalkStep = _walk_scene(r, {"objective": "RUN", "goal": {"reach": "7"}, "caught": caught, "caughtText": "NO",
		"forage": false}, setup)
	var bully: Actor = r.scene.actor("bully")
	bully.hostile = true
	# 0.6 apart exactly (1.2 - 0.6): not caught (`<`).
	bully.set_grid_position(1.2, 22.5)
	_step_at(r, 0.6, 22.5)
	check_bits(1.2 - 0.6, 0.6, "HOSTILE_TOUCH exactly")
	check(_walk(r.scene) == w and got.is_empty(), "at HOSTILE_TOUCH: free")
	bully.set_grid_position(1.1999999999999997, 22.5)
	_step_at(r, 0.6, 22.5)
	check_eq(got, [[true, true]], "closer: caught, the callback (ctx, w)")
	check(r.scene.current is CardSteps.CardStep and (r.scene.current as CardSteps.CardStep)._big == "GOT YOU", "its steps cut in")
	check(r.scene._runner.queue[0] is Step.ResumeStep, "then the walk")
	check_eq(float(r.scene.metrics["caught"]), 1.0, "counted")
	check_eq(float(r.scene.metrics["restarts"]), 0.0, "no reset with a callback")
	_end(r)


# ------------------------------------------------------------------ pace and nerve

## The nerve's delta of one step (walkStep.ts updatePace), from what the walk reads.
static func _pace_delta(mag: float, vx: float, vy: float, fwd_x: float, fwd_y: float, pressure: float, beside: float,
		unshakeable: bool) -> Array:
	var P := Config.STORY.PACE
	var v: float = JsMath.hypot(vx, vy)
	var fwd: float = (vx * fwd_x + vy * fwd_y) / v if v > 0.2 else 0.0
	var delta: float = P.GAIN
	var warn: String = ""
	if mag >= P.CHARGE_MAG:
		delta = P.CHARGE
		warn = "DO NOT CHARGE!"
	elif v > 0.3 and fwd < P.BACK_DOT:
		delta = P.TURN_BACK
		warn = "DO NOT TURN BACK!"
	elif v < P.STILL_SPEED:
		delta = P.STILL
		warn = "KEEP THE PACE"
	delta -= JsMath.max(0, pressure - beside * P.COMPANION_RELIEF)
	if delta < 0 and unshakeable:
		delta *= P.UNSHAKEABLE
	return [delta, warn]


func test_pace_mirrored_step_by_step_with_its_warnings_companions_and_the_line_broken() -> void:
	var r: Run = _begin()
	var setup: Callable = func(ctx: StoryScene) -> void:
		ctx.add_actor("friend", "jack", _v(13.5, 22.5), {"kind": "follow", "target": ctx.player, "distance": 1.0, "speed": 2.0})
		ctx.add_actor("stranger", "knight", _v(12.5, 21.5), {"kind": "idle"})
	var resets: Array = []
	var on_reset: Callable = func(_ctx: StoryScene, ws: WalkStep.WalkState) -> void: resets.append(ws.nerve)
	var pace: Dictionary = {"pressure": 0.05, "companions": ["friend", "stranger", "nobody"]}
	var w: WalkStep = _walk_scene(r, {"objective": "KEEP IN LINE", "goal": {"reach": "7"}, "pace": pace, "onReset": on_reset,
		"forage": false}, setup)
	var p: Zampano = r.scene.player
	var g: SvProjection.Vec2 = r.scene.marker("7")
	var s0: SvProjection.Vec2 = r.scene.marker("S")
	var l: float = JsMath.hypot(g.x - s0.x, g.y - s0.y)
	check_eq([w._forward.x, w._forward.y], [(g.x - s0.x) / l, (g.y - s0.y) / l], "forward: start to goal")
	check_eq([p.no_run, r.scene.controls._run_allowed], [true, false], "walking pace")
	var nerve: float = 1.0
	var warn_t: float = 0.0
	var plan: Array = [[0.0, 0.0, 70], [0.6, -0.6, 70], [1.0, 0.0, 40], [-0.6, 0.6, 50], [0.0, 0.0, 30]]
	var seen: Dictionary = {}
	var input: SvInput = r.game.input
	var friend: Actor = r.scene.actor("friend")
	for seg: Array in plan:
		input.override = SvInput.Override.new(float(seg[0]), float(seg[1]))
		for k: int in int(seg[2]):
			if _walk(r.scene) != w or not (r.scene.current is WalkStep):
				break
			var vx: float = p.vx
			var vy: float = p.vy
			var beside: float = 1.0 if (friend.behavior.get("kind") == "follow"
				and JsMath.hypot(friend.gx - p.gx, friend.gy - p.gy) < STORY.PACE.COMPANION_RANGE) else 0.0
			var n: int = r.scene.noticed.size()
			_step(r)
			var mag: float = JsMath.hypot(float(seg[0]), float(seg[1]))
			var dw: Array = _pace_delta(mag, vx, vy, w._forward.x, w._forward.y, 0.05, beside, false)
			nerve = JsMath.max(0, JsMath.min(1, nerve + float(dw[0]) * DT))
			check_bits(w.w.nerve, nerve, "the nerve (%s, step %d)" % [str(seg), k])
			warn_t -= DT
			var want: Array = []
			if dw[1] == "":
				seen["gain"] = true
			if dw[1] != "" and warn_t <= 0:
				warn_t = STORY.PACE.WARN_EVERY
				want = [[dw[1], Config.C.orange]]
				seen[dw[1]] = true
			var got: Array = r.scene.noticed.slice(n).filter(func(x: Array) -> bool: return x[1] == Config.C.orange)
			check_eq(got, want, "the warning (%s, step %d)" % [str(seg), k])
			var m: StoryHud.Mode = r.scene.hud._mode
			check(m != null and m.label == "NERVE" and m.value == w.w.nerve and m.color == float(0xff7a1f), "the HUD's NERVE")
			if beside > 0:
				seen["beside"] = true
	input.override = null
	check(seen.has("KEEP THE PACE") and seen.has("DO NOT CHARGE!") and seen.has("DO NOT TURN BACK!") and seen.has("gain")
			and seen.has("beside"),
		"the cases met (%s)" % str(seen.keys()))
	_end(r)


func test_the_nerve_breaks_with_its_card_and_unshakeable_drains_less() -> void:
	var r: Run = _begin()
	var w: WalkStep = _walk_scene(r, {"objective": "HOLD", "goal": {"reach": "7"}, "pace": {"pressure": 0.5,
		"broken": {"title": "YOU RAN", "text": "BACK IN LINE"}}, "forage": false})
	r.scene.player.set_grid_position(6.5, 20.5)
	check(_step_until(r, func() -> bool: return r.scene.current is CardSteps.CardStep, 400), "broken")
	var card: CardSteps.CardStep = r.scene.current
	check_eq([card._big, card._small, card._opts], ["YOU RAN", "BACK IN LINE", {"color": Config.C.red, "seconds": 2.2}], "its card")
	check_eq([w.w.nerve, float(r.scene.metrics["nerveBroken"])], [0.0, 1.0], "at 0, counted")
	check(_step_until(r, func() -> bool: return _walk(r.scene) != null, 300), "the walk again")
	var s0: SvProjection.Vec2 = r.scene.marker("S")
	check_eq([w.w.nerve, r.scene.player.gx, r.scene.player.gy, float(r.scene.metrics["restarts"])], [1.0, s0.x, s0.y, 1.0], "reset")
	_end(r)
	# The default card; unshakeable: the label and the drain times UNSHAKEABLE.
	r = _begin()
	w = _walk_scene(r, {"objective": "HOLD", "goal": {"reach": "7"}, "pace": {"pressure": 0.5}, "forage": false})
	(r.scene.state["meters"] as Dictionary)["supervillained"] = float(Config.STORY.SUPERVILLAINED.EXIT)
	_step(r)
	var dw: Array = _pace_delta(0, 0, 0, w._forward.x, w._forward.y, 0.5, 0, true)
	check_bits(w.w.nerve, 1.0 + float(dw[0]) * DT, "unshakeable: the drain times 0.4")
	check_eq(r.scene.hud._mode.label, "NERVE (UNSHAKEABLE)", "its label")
	(r.scene.state["meters"] as Dictionary)["supervillained"] = 0.0
	check(_step_until(r, func() -> bool: return r.scene.current is CardSteps.CardStep, 400), "broken")
	card = r.scene.current
	check_eq([card._big, card._small], ["THE LINE BROKE", "HOLD THE PACE: NO CHARGE, NO TURNING BACK"], "the default card")
	_end(r)


## The pace's branches at their boundaries, the walk's own update called with his velocity and the stick set: [stick x,
## stick y, vx, vy, the warning]; forward (0, -1) (`pace.forward`), pressure 0.005 and a companion beside him (its
## relief, 0.012, more than the pressure: no gain from it, `max(0, ...)`).
func test_the_pace_branches_at_their_boundaries() -> void:
	var r: Run = _begin()
	var setup: Callable = func(ctx: StoryScene) -> void:
		ctx.add_actor("friend", "jack", _v(13.5, 23.5), {"kind": "follow", "target": ctx.player, "distance": 5.0, "speed": 2.0})
	var w: WalkStep = _walk_scene(r, {"objective": "MARCH", "goal": {"reach": "7"}, "pace": {"forward": _v(0, -1),
		"pressure": 0.005, "companions": ["friend"]}, "forage": false}, setup)
	check_eq([w._forward.x, w._forward.y], [0.0, -1.0], "the forward given")
	var p: Zampano = r.scene.player
	var input: SvInput = r.game.input
	var P := STORY.PACE
	# The first update with dt 0: the warning timer at 0 exactly warns (`<= 0`).
	var n: int = r.scene.noticed.size()
	input.override = SvInput.Override.new(0, 0)
	input.update(DT)
	p.vx = 0.0
	p.vy = 0.0
	w.update(0.0, r.scene)
	check_eq(r.scene.noticed.slice(n), [["KEEP THE PACE", Config.C.orange]], "dt 0: the timer at 0 warns")
	check_eq(w.w.nerve, 1.0, "dt 0: no change")
	var cases: Array = [
		[0.0, 0.0, 0.0, 0.0, "KEEP THE PACE"],
		[0.0, 0.0, 0.0, -0.25, ""],
		[0.0, 0.0, 0.0, -0.24999999999999997, "KEEP THE PACE"],
		[0.95, 0.0, 0.0, -2.0, "DO NOT CHARGE!"],
		[0.9499999999999998, 0.0, 0.0, -2.0, ""],
		[0.0, 0.0, 0.0, 0.3, ""],
		[0.0, 0.0, 0.0, 0.30000000000000004, "DO NOT TURN BACK!"],
		[0.0, 0.0, 1.0, 0.5, "DO NOT TURN BACK!"],
		[0.0, 0.0, 2.0, 0.5, ""],
		[0.0, 0.0, 1.0, -1.0, ""],
	]
	# fwd exactly BACK_DOT (-0.3 / 1): not back (`<`).
	var bx: float = JsMath.sqrt(0.91)
	for k: int in 8:
		if JsMath.hypot(bx, 0.3) == 1.0:
			break
		bx = bx + (1e-16 if JsMath.hypot(bx, 0.3) < 1.0 else -1e-16)
	check_eq(JsMath.hypot(bx, 0.3), 1.0, "a velocity of 1 whose fwd is -0.3 exactly")
	cases.append([0.0, 0.0, bx, 0.3, ""])
	for c: Array in cases:
		w.w.nerve = 0.5
		w._warn_t = 0.0
		p.set_grid_position(14.5, 23.5)
		input.override = SvInput.Override.new(float(c[0]), float(c[1]))
		input.update(DT)
		p.vx = float(c[2])
		p.vy = float(c[3])
		n = r.scene.noticed.size()
		w.update(DT, r.scene)
		var v: float = JsMath.hypot(p.vx, p.vy)
		var fwd: float = (p.vx * 0.0 + p.vy * -1.0) / v if v > 0.2 else 0.0
		var dw: Array = _pace_delta(JsMath.hypot(float(c[0]), float(c[1])), p.vx, p.vy, 0.0, -1.0, 0.005, 1.0, false)
		check_eq(dw[1], c[4], "the mirror's branch for %s (fwd %s)" % [str(c), fwd])
		check_bits(w.w.nerve, 0.5 + float(dw[0]) * DT, "the nerve for %s" % str(c))
		var warned: Array = _notices(r.scene, n)
		check_eq(warned, [c[4]] if c[4] != "" else [], "the warning for %s" % str(c))
	# The companion's relief beyond the pressure gives nothing: the gain alone.
	w.w.nerve = 0.5
	p.vx = 0.0
	p.vy = -1.0
	input.override = SvInput.Override.new(0.5, 0)
	input.update(DT)
	w.update(DT, r.scene)
	check_bits(w.w.nerve, 0.5 + P.GAIN * DT, "the gain alone")
	input.override = null
	_end(r)


# ------------------------------------------------------------------ thirst, scramble, fire

func test_thirst_drains_and_slows_him_and_the_mirage_moves_away() -> void:
	var r: Run = _begin()
	var lake: SvProjection.Vec2 = _v(6.5, 18.5)
	var w: WalkStep = _walk_scene(r, {"objective": "THE LAKE", "goal": {"reach": "7"}, "thirst": {"mirage": lake, "drain": 0.2},
		"speed": 0.8, "forage": false})
	check(w._mirage == lake, "the point given is the mirage itself (the TS's marker returns it)")
	var thirst: float = 1.0
	var p: Zampano = r.scene.player
	var g: SvProjection.Vec2 = r.scene.marker("7")
	for k: int in 3:
		_step_at(r, 14.5, 23.5)
		thirst = JsMath.max(0, thirst - 0.2 * DT)
		check_bits(w.w.thirst, thirst, "the thirst")
		check_bits(p.speed_mul, 0.8 * (STORY.THIRST.MIN_SPEED + (1 - STORY.THIRST.MIN_SPEED) * thirst), "the speed")
		check_eq([r.scene.hud._mode.label, r.scene.hud._mode.value, r.scene.hud._mode.color], ["THIRST", thirst, float(0x5ac8ff)],
			"the HUD's THIRST")
	var n: int = r.scene.noticed.size()
	# Just beyond MIRAGE_NEAR: it stays; within: it jumps toward the goal.
	_step_at(r, lake.x + 3.5, lake.y)
	check_eq([lake.x, lake.y, _notices(r.scene, n)], [6.5, 18.5, []], "at 3.5: still")
	var dx: float = g.x - lake.x
	var dy: float = g.y - lake.y
	var dl: float = JsMath.hypot(dx, dy)
	var want_x: float = lake.x + (dx / dl) * STORY.THIRST.MIRAGE_JUMP
	var want_y: float = lake.y + (dy / dl) * STORY.THIRST.MIRAGE_JUMP
	_step_at(r, lake.x + 3.25, lake.y)
	check_eq([lake.x, lake.y], [want_x, want_y], "jumped toward the goal")
	check_eq(r.scene.noticed.slice(n), [["THE LAKE MOVED", Config.C.cyan]], "the notice")
	# Drained to 0: held there.
	w.w.thirst = 0.001
	_step_at(r, 14.5, 23.5)
	check_eq(w.w.thirst, 0.0, "clamped at 0")
	_end(r)
	# Without a goal: up-left; a marker gives a fresh point.
	r = _begin()
	w = _walk_scene(r, {"objective": "THE LAKE", "thirst": {"mirage": "9", "drain": 0.1}, "survive": 99.0, "forage": false})
	var m9: SvProjection.Vec2 = r.scene.marker("9")
	_step_at(r, m9.x, m9.y)
	var k1: float = -1.0 / JsMath.hypot(-1, -1)
	check_eq([w._mirage.x, w._mirage.y], [m9.x + k1 * STORY.THIRST.MIRAGE_JUMP, m9.y + k1 * STORY.THIRST.MIRAGE_JUMP], "up-left")
	_end(r)


func test_scramble_draws_one_angle_every_few_seconds_turns_the_stick_and_settles_near_the_goal() -> void:
	var options: Array[float] = [PI / 2, PI, -PI / 2, PI * 0.75]
	# Every option drawn in turn (seeds whose first draw falls in each quarter), the first update with dt 0 (the timer
	# at 0 exactly draws: `<= 0`).
	var met: Dictionary = {}
	for sd: int in range(1, 13):
		var rs: Run = _begin()
		var ws: WalkStep = _walk_scene(rs, {"objective": "WALK", "goal": {"reach": "7"}, "scramble": true, "forage": false})
		SvRandom.seed(sd)
		var rr: float = SvRandom.random()
		SvRandom.seed(sd)
		ws.update(0.0, rs.scene)
		check_eq(SvRandom.draws, 1, "dt 0: one draw (seed %d)" % sd)
		check_bits(ws._scramble_angle, options[floori(rr * 4)], "options[floor(r * 4)] (seed %d)" % sd)
		met[floori(rr * 4)] = true
		_end(rs)
	check_eq(met.size(), 4, "every option met")
	var r: Run = _begin()
	var w: WalkStep = _walk_scene(r, {"objective": "WALK", "goal": {"reach": "7"}, "scramble": true, "forage": false})
	var p: Zampano = r.scene.player
	r.game.input.override = SvInput.Override.new(1.0, 0.0)
	r.game.input.update(DT)
	var n: int = r.scene.noticed.size()
	var played: int = r.sounds.played.size()
	SvRandom.seed(21)
	var r0: float = SvRandom.random()
	SvRandom.seed(21)
	w.update(DT, r.scene)
	check_eq(SvRandom.draws, 1, "one draw")
	var angle: float = options[floori(r0 * 4)]
	check_bits(w._scramble_angle, angle, "options[floor(r * 4)]")
	check_eq(r.scene.noticed.slice(n), [["THE CONTROLS SCRAMBLE", "#b070ff"]], "its notice")
	check_eq(r.sounds.played.slice(played), ["glitch"], "the glitch")
	check_bits(p._intent_x, 1.0 * JsMath.cos(angle) - 0.0 * JsMath.sin(angle), "the stick turned (x)")
	check_bits(p._intent_y, 1.0 * JsMath.sin(angle) + 0.0 * JsMath.cos(angle), "the stick turned (y)")
	check_bits(w._scramble_t, STORY.SCRAMBLE.EVERY, "the next in EVERY s")
	# No draw until the timer runs out, then one.
	SvRandom.seed(22)
	var steps: int = 0
	while SvRandom.draws == 0 and steps < 400:
		w.update(DT, r.scene)
		steps += 1
	var t: float = STORY.SCRAMBLE.EVERY
	var want: int = 0
	while t > 0:
		t -= DT
		want += 1
	check_eq(steps, want, "the next draw after EVERY s")
	# Near the goal (left / total < SETTLE_AT): settled for good, no draw ever again.
	var g: SvProjection.Vec2 = r.scene.marker("7")
	var s0: SvProjection.Vec2 = w._start0
	var total: float = JsMath.hypot(g.x - s0.x, g.y - s0.y)
	p.set_grid_position(g.x, g.y + total * STORY.SCRAMBLE.SETTLE_AT * 0.99)
	n = r.scene.noticed.size()
	SvRandom.seed(23)
	w.update(DT, r.scene)
	check_eq([w._scramble_settled, w._scramble_angle, SvRandom.draws], [true, 0.0, 0], "settled")
	check_eq(r.scene.noticed.slice(n), [["THE CONTROLS SETTLE", Config.C.green]], "its notice")
	p.set_grid_position(s0.x, s0.y)
	for k: int in 400:
		w.update(DT, r.scene)
	check_eq([SvRandom.draws, w._scramble_angle], [0, 0.0], "never again")
	check_bits(p._intent_x, 1.0, "the stick straight")
	r.game.input.override = null
	_end(r)


## The fire's spread over `burning` (keys in lighting order), as walkStep.ts updateFire/ignite do it, drawing from
## SvRandom: the tiles lit, in order.
static func _spread(map: GameMap, burning: Array[int], goal: SvProjection.Vec2) -> Array[int]:
	var lit: Array[int] = []
	var snapshot: Array[int] = burning.duplicate()
	var dirs: Array = [[1, 0], [-1, 0], [0, 1], [0, -1]]
	var n: int = 0
	while n < Config.STORY.FIRE.PER_TICK and snapshot.size() > 0:
		var k: int = snapshot[floori(SvRandom.random() * snapshot.size())]
		var i: int = k % map.width
		var j: int = int(float(k - i) / map.width)
		var dij: Array = dirs[floori(SvRandom.random() * 4)]
		var ti: int = i + int(dij[0])
		var tj: int = j + int(dij[1])
		var ok: bool = map.is_walkable(ti, tj) and not (goal != null and floori(goal.x) == ti and floori(goal.y) == tj)
		var tk: int = map.index(ti, tj)
		if ok and not burning.has(tk) and not lit.has(tk):
			lit.append(tk)
		n += 1
	return lit


func test_fire_starts_spreads_with_two_draws_a_pick_and_knocks_him_back() -> void:
	var r: Run = _begin()
	var start_after: Callable = func(ws: WalkStep.WalkState) -> bool: return ws.time > 0.04
	var w: WalkStep = _walk_scene(r, {"objective": "RUN", "goal": {"reach": "0"}, "fire": {"from": "5", "spread": 0.25,
		"startAfter": start_after}, "forage": false})
	var map: GameMap = r.scene.world.map
	var p: Zampano = r.scene.player
	var goal: SvProjection.Vec2 = r.scene.marker("0")
	p.set_grid_position(14.5, 23.5)
	w.update(DT, r.scene)
	w.update(DT, r.scene)
	check(not w._fire_on and w._fire.keys().is_empty(), "not before startAfter")
	var played: int = r.sounds.played.size()
	w.update(DT, r.scene)
	var from: SvProjection.Vec2 = r.scene.marker("5")
	check(w._fire_on, "on")
	check_eq(w._fire.keys(), [map.index(floori(from.x), floori(from.y))] as Array[int], "its first tile")
	check(r.scene.current is CardSteps.CardStep, "the card")
	if r.scene.current is CardSteps.CardStep:
		var card: CardSteps.CardStep = r.scene.current
		check_eq([card._big, card._small, card._opts], ["FIRE!", "A FIRE EATS A GREAT PART OF THE CITY. RUN!",
			{"color": Config.C.orange, "seconds": 2.0}], "FIRE!")
	check_eq(r.sounds.played.slice(played), ["siren"], "the siren")
	check_eq(w._fire_t, 0.0, "the spread timer untouched that step")
	# The spreads, mirrored draw for draw; a burning tile next to the goal's never lights the goal's.
	var ticks: int = 0
	for k: int in 240:
		var before: Array[int] = w._fire.keys()
		var seed_k: int = 100 + k
		SvRandom.seed(seed_k)
		var spreads: bool = w._fire_t - DT <= 0
		var want: Array[int] = _spread(map, before, goal) if spreads else ([] as Array[int])
		var drawn: int = SvRandom.draws
		SvRandom.seed(seed_k)
		w.update(DT, r.scene)
		check_eq(SvRandom.draws, drawn, "the draws (step %d)" % k)
		var after: Array[int] = w._fire.keys()
		var expect: Array[int] = before.duplicate()
		expect.append_array(want)
		check_eq(after, expect, "the tiles lit (step %d)" % k)
		if spreads:
			ticks += 1
			check_eq(drawn, 2 * int(Config.STORY.FIRE.PER_TICK), "two draws a pick")
			check_bits(w._fire_t, 0.25, "the next spread")
	check(ticks >= 14, "spread %d times" % ticks)
	check(not w._fire.has(map.index(floori(goal.x), floori(goal.y))), "never the goal's tile")
	for k: int in w._fire.keys():
		check(map.is_walkable(k % map.width, int(float(k - k % map.width) / map.width)), "only walkable tiles")
	# The ignite rules alone: not a wall, not the goal's tile, not one burning.
	var keys_before: Array[int] = w._fire.keys()
	w._ignite(r.scene, 0, 0)
	w._ignite(r.scene, floori(goal.x), floori(goal.y))
	w._ignite(r.scene, keys_before[0] % map.width, int(float(keys_before[0] - keys_before[0] % map.width) / map.width))
	check_eq(w._fire.keys(), keys_before, "a wall, the goal's tile, a burning one: nothing lit")
	var free_tile: Vector2i = Vector2i(-1, -1)
	for j: int in map.height:
		for i: int in map.width:
			if free_tile.x < 0 and map.is_walkable(i, j) and not w._fire.has(map.index(i, j)) \
					and not (i == floori(goal.x) and j == floori(goal.y)):
				free_tile = Vector2i(i, j)
	w._ignite(r.scene, free_tile.x, free_tile.y)
	check_eq(w._fire.keys().back(), map.index(free_tile.x, free_tile.y), "a free walkable tile lit")
	# On a burning tile: knocked back toward the restart point, hurt, HOT!; not again while hurt.
	var k0: int = w._fire.keys()[0]
	var ti: int = k0 % map.width
	var tj: int = int(float(k0 - ti) / map.width)
	p.set_grid_position(ti + 0.5, tj + 0.5)
	var n: int = r.scene.noticed.size()
	played = r.sounds.played.size()
	SvRandom.seed(5)
	w._fire_t = 10.0
	w.update(DT, r.scene)
	var dx: float = w._start0.x - p.gx
	var dy: float = w._start0.y - p.gy
	var dl: float = JsMath.hypot(dx, dy)
	check_eq([p.knock_x, p.knock_y], [(dx / dl) * STORY.FIRE.KNOCKBACK, (dy / dl) * STORY.FIRE.KNOCKBACK], "knocked back toward the start")
	check_eq([p.state, p.state_duration], ["hurt", STORY.FIRE.HURT_TIME], "hurt")
	check_eq(r.scene.noticed.slice(n), [["HOT!", Config.C.red]], "HOT!")
	check_eq(r.sounds.played.slice(played), ["hurt"], "the sound")
	n = r.scene.noticed.size()
	w.update(DT, r.scene)
	check_eq(_notices(r.scene, n), [], "not while hurt")
	_end(r)


## A fire the scene lays (`lights`) in a walk with no goal: back the way he came, whatever burns.
func test_the_fire_of_a_walk_with_no_goal_throws_him_back_the_way_he_came() -> void:
	var r: Run = _begin()
	var w: WalkStep = _walk_scene(r, {"objective": "LOOK", "pickups": [{"at": "7", "kind": "coin"}], "forage": false,
		"fire": {"still": true, "from": "5", "startAfter": func(_w: WalkStep.WalkState) -> bool: return true, "lights": func(_ctx: StoryScene, _w: WalkStep.WalkState) -> Array: return []}})
	var p: Zampano = r.scene.player
	_step_at(r, 13.5, 22.5)
	_step_at(r, 13.5, 22.5)
	check(w._fire_on and w._goal == null, "it burns, and there is no goal")
	w._ignite(r.scene, 14, 22)
	p.set_grid_position(14.2, 22.5)
	w.update(DT, r.scene)
	check(p.state == "hurt" and p.knock_x < 0.0 and absf(p.knock_y) < 1e-9, "back to the left (%.2f, %.2f)" % [p.knock_x, p.knock_y])
	_end(r)


# ------------------------------------------------------------------ the pointer

func test_the_pointer_names_the_goal_the_nearest_spot_or_shard_or_the_scenes_own() -> void:
	var r: Run = _begin()
	var w: WalkStep = _walk_scene(r, {"objective": "GO", "goal": {"reach": "7", "label": "THE GATE", "top": 12.0}, "forage": false})
	_step(r)
	check_eq([w._arrow._caption_text, w._goal_top], ["THE GATE", 12.0], "the goal's label, its top")
	check(not w._ring._g.instructions.is_empty(), "its ring")
	_end(r)
	r = _begin()
	w = _walk_scene(r, {"objective": "LISTEN", "goal": {"reach": "7", "label": "THE GATE", "hidden": true}, "forage": false})
	_step(r)
	check_eq([w._arrow._caption_text, w._goal_top], [null, 0.0], "hidden: no name")
	_end(r)
	# No goal: the nearest pickup; named only if it is a spot or a shard.
	var cases: Array = [["spot", "A HORSE"], ["shard", "A WORD"], ["marvel", null], ["coin", null], ["relic", null]]
	for c: Array in cases:
		r = _begin()
		var near: Dictionary = {"at": _v(13.5, 22.5), "kind": c[0], "label": "A HORSE" if c[0] == "spot" else ("A WORD" if c[0] == "shard" else "X")}
		var far: Dictionary = {"at": "7", "kind": "spot", "label": "FAR"}
		w = _walk_scene(r, {"objective": "FIND", "pickups": [far, near], "forage": false})
		_step_at(r, 14.5, 23.5)
		check_eq(w._arrow._caption_text, c[1], "the nearest is a %s" % c[0])
		_end(r)
	# Everything gathered (need met): no pointer, no name.
	r = _begin()
	w = _walk_scene(r, {"objective": "ENOUGH", "pickups": [{"at": _v(13.5, 22.5), "kind": "shard", "label": "A"},
		{"at": "7", "kind": "shard", "label": "B"}], "need": 1.0, "doneWhen": func(_c: StoryScene, _w: WalkStep.WalkState) -> bool: return false,
		"forage": false})
	_step_at(r, 13.5, 22.5)
	_step_at(r, 14.5, 23.5)
	check_eq([w.w.collected, w._arrow._caption_text], [1.0, null], "gathered: nothing named")
	_end(r)
	# The scene's own pointer comes first, with its name and its ring; null: the walk's own.
	r = _begin()
	var own: Dictionary = {"on": true}
	var spot: SvProjection.Vec2 = _v(4.5, 12.5)
	var pointer: Callable = func(_c: StoryScene, _w: WalkStep.WalkState) -> Variant:
		return {"at": spot, "label": "THE SACK", "ring": true} if own["on"] else null
	w = _walk_scene(r, {"objective": "GO", "goal": {"reach": "7", "label": "THE GATE"}, "pointer": pointer, "forage": false})
	_step(r)
	check_eq(w._arrow._caption_text, "THE SACK", "its own name")
	own["on"] = false
	_step(r)
	check_eq(w._arrow._caption_text, "THE GATE", "null: the goal's")
	_end(r)


# ------------------------------------------------------------------ the forage's record, the buttons

func test_the_forage_walk_record_and_the_bullies_only_in_a_free_walk() -> void:
	var rows: Array = [
		[{"objective": "FREE", "goal": {"reach": "7"}}, true, true],
		[{"objective": "NO TREATS", "goal": {"reach": "7"}, "forage": false}, false, false],
		[{"objective": "PACE", "goal": {"reach": "7"}, "pace": {}}, true, false],
		[{"objective": "ACT", "goal": {"reach": "7"}, "onAction": func(_c: StoryScene, _w: WalkStep.WalkState) -> void: pass}, true, false],
		[{"objective": "CAUGHT", "goal": {"reach": "7"}, "caught": "restart"}, true, false],
		[{"objective": "WALK", "goal": {"reach": "7"}, "noRun": true}, true, false],
		[{"objective": "STAND", "goal": {"reach": "7"}, "survive": 0.0}, true, false],
		[{"objective": "SCRAMBLE", "goal": {"reach": "7"}, "scramble": true}, true, false],
	]
	for row: Array in rows:
		var r: Run = _begin()
		var w: WalkStep = _walk_scene(r, row[0])
		var fw: Forage.ForageWalk = w._forage._walk
		check_eq([fw.lay, fw.raiders, fw.kit, fw.goal == w._goal], [row[1], row[2], "", true], str(row[0]["objective"]))
		_end(r)
	# Watched: a sighted actor or a hostile who is no foe.
	var r2: Run = _begin()
	var w2: WalkStep = _guard_scene(r2, {"objective": "WATCHED", "goal": {"reach": "7"}})
	check_eq(w2._forage._walk.raiders, false, "a guard: no bullies")
	_end(r2)
	r2 = _begin()
	var p: SvProjection.Vec2 = _v(5.5, 20.5)
	w2 = _walk_scene(r2, {"objective": "THINGS", "pickups": [{"at": p, "kind": "coin"}], "kit": "lance"})
	check_eq([w2._forage._walk.kit, w2._forage._walk.things.size(), w2._forage._walk.things[0].x, w2._forage._walk.things[0].y],
		["lance", 1, 5.5, 20.5], "its things, its kit")
	_end(r2)


func test_the_buttons_perform_and_blow() -> void:
	var r: Run = _begin()
	var rec: Rec = Rec.new()
	var on_perform: Callable = func(_c: StoryScene, _w: WalkStep.WalkState, mode: String) -> bool:
		rec.calls.append(["perform", mode])
		return mode == "shield"
	var on_action: Callable = func(_c: StoryScene, _w: WalkStep.WalkState) -> void: rec.calls.append(["action"])
	var on_blow: Callable = func(_c: StoryScene, _w: WalkStep.WalkState, k: String) -> void: rec.calls.append(["blow", k])
	var w: WalkStep = _walk_scene(r, {"objective": "SNIFF", "action": "SNIFF", "goal": {"reach": "7"}, "onPerform": on_perform,
		"onAction": on_action, "onBlow": on_blow, "forage": false})
	check_eq([r.scene.action_modes, r.scene.action_mode], [["scene", "bark"], "scene"], "the scene's own action first")
	var input: SvInput = r.game.input
	input.trigger("pee")
	_step(r)
	input.trigger("bark")
	_step(r)
	input.trigger("strike")
	_step(r)
	input.trigger("guard")
	_step(r)
	input.trigger("action")
	_step(r)
	check_eq(rec.calls, [["perform", "scene"], ["action"], ["perform", "bark"], ["blow", "bark"], ["perform", "sword"],
		["perform", "shield"], ["perform", "scene"], ["action"]],
		"Space: its action; B with SNIFF: a bark (onBlow); no knight: no swing (no onBlow); the shield taken over; J in its mode")
	check(r.scene.said.any(func(s: Array) -> bool: return s[0] == "WOOF!"), "a WOOF!")
	_end(r)
	# Its own action a BARK: B does it too.
	r = _begin()
	rec.calls.clear()
	w = _walk_scene(r, {"objective": "ECHO", "goal": {"reach": "7"}, "onAction": on_action, "onBlow": on_blow, "forage": false})
	check_eq(r.scene.action_modes, ["scene"], "own BARK: one mode")
	r.game.input.trigger("bark")
	_step(r)
	check_eq(rec.calls, [["action"]], "B: the scene's own bark")
	_end(r)
	# No action of its own: the action button barks.
	r = _begin()
	rec.calls.clear()
	w = _walk_scene(r, {"objective": "BARK", "goal": {"reach": "7"}, "onBlow": on_blow, "forage": false})
	r.game.input.trigger("action")
	_step(r)
	r.game.input.trigger("pee")
	_step(r)
	check_eq(rec.calls, [["blow", "bark"], ["blow", "bark"]], "J and Space bark")
	_end(r)


func test_a_button_and_its_shortcut_on_one_tick_perform_once_without_losing_distinct_actions() -> void:
	var r: Run = _begin()
	var calls: Array[String] = []
	var on_action: Callable = func(_ctx: StoryScene, _w: WalkStep.WalkState) -> void: calls.append("drink")
	var on_blow: Callable = func(_ctx: StoryScene, _w: WalkStep.WalkState, kind: String) -> void: calls.append(kind)
	_walk_scene(r, {"objective": "DRINK", "action": "DRINK", "onAction": on_action, "onBlow": on_blow, "forage": false})
	for key: String in ["action", "pee", "bark"]:
		r.game.input.trigger(key)
	_step(r)
	_step(r)
	check_eq(calls, ["drink", "bark"], "DRINK once, BARK still works, no press carried to the next tick")
	r.scene.cycle_action_mode()
	r.game.input.trigger("action")
	r.game.input.trigger("pee")
	_step(r)
	check_eq(calls.back(), "drink", "Space still drinks with the button set to BARK")
	_end(r)

	r = _begin()
	calls.clear()
	var echo: Callable = func(_ctx: StoryScene, _w: WalkStep.WalkState) -> void: calls.append("echo")
	_walk_scene(r, {"objective": "ECHO", "onAction": echo, "forage": false})
	for key: String in ["action", "pee", "bark"]:
		r.game.input.trigger(key)
	_step(r)
	check_eq(calls, ["echo"], "the bucket echoes once across all three bindings")
	r.game.input.trigger("bark")
	_step(r)
	check_eq(calls, ["echo", "echo"], "a fresh press still works on the very next tick")
	_end(r)


func test_resume_keeps_the_action_mode_and_a_new_walk_starts_on_the_first() -> void:
	var r: Run = _begin()
	var on_action: Callable = func(_c: StoryScene, _w: WalkStep.WalkState) -> void: pass
	var p: SvProjection.Vec2 = _v(13.5, 22.5)
	var w: WalkStep = _walk_scene(r, {"objective": "LOOK", "action": "LOOK", "onAction": on_action, "goal": {"reach": "7"},
		"pickups": [{"at": p, "kind": "shard", "label": "A", "text": "READ THIS."}], "forage": false})
	check_eq(r.scene.action_mode, "scene", "starts on the scene's action")
	r.scene.cycle_action_mode()
	check_eq(r.scene.action_mode, "bark", "switched")
	_step_at(r, p.x, p.y)
	check(r.scene.current is CardSteps.CardStep, "a card cuts in")
	check(_step_until(r, func() -> bool: return _walk(r.scene) != null, 400), "resumed")
	check_eq([r.scene.action_mode, w._resumed, r.scene.controls_wanted], ["bark", true, true], "the mode kept")
	check_eq(_objective(r.scene), "LOOK", "the objective again")
	_end(r)


## The scene's own action is still the button's after a card in the middle of the walk (it came back as BARK), and pressing it does it.
func test_the_round_button_keeps_the_scenes_own_action_after_a_card() -> void:
	var r: Run = _begin()
	var looks: Array = []
	var on_action: Callable = func(_c: StoryScene, _w: WalkStep.WalkState) -> void: looks.append(1)
	var on_blow: Callable = func(_c: StoryScene, _w: WalkStep.WalkState, k: String) -> void: looks.append(k)
	var a: SvProjection.Vec2 = _v(13.5, 22.5)
	var b: SvProjection.Vec2 = _v(13.5, 24.5)
	_walk_scene(r, {"objective": "LOOK", "action": "LOOK", "onAction": on_action, "onBlow": on_blow, "goal": {"reach": "7"},
		"pickups": [{"at": a, "kind": "shard", "label": "A", "text": "READ THIS."}, {"at": b, "kind": "shard", "label": "B", "text": "AND THIS."}],
		"forage": false})
	for at: SvProjection.Vec2 in [a, b]:
		_step_at(r, at.x, at.y)
		check(r.scene.current is CardSteps.CardStep, "a card cuts in")
		check(_step_until(r, func() -> bool: return _walk(r.scene) != null, 400), "resumed")
		check_eq(r.scene.action_mode, "scene", "LOOK again")
		r.game.input.trigger("action")
		_step(r)
	check_eq(looks, [1, 1], "the round button looks, it does not bark")
	_end(r)


# ------------------------------------------------------------------ stop

func test_stop_takes_everything_away_and_an_unstarted_walk_frees_its_drawings() -> void:
	var r: Run = _begin()
	var start_after: Callable = func(_ws: WalkStep.WalkState) -> bool: return true
	var w: WalkStep = _walk_scene(r, {"objective": "GO", "goal": {"reach": "7"}, "speed": 0.5, "noRun": true,
		"pickups": [{"at": "2", "kind": "coin"}], "fire": {"from": "5", "spread": 1.0, "startAfter": start_after},
		"thirst": {"mirage": "9", "drain": 0.01}, "forage": false})
	var world: World = r.scene.world
	_step_at(r, 14.5, 23.5)
	var e: WalkStep.PickupEntity = w._pickups[0]
	check(world.entities.has(e) and w._deco.get_parent() == world.decal_layer and w._arrow.get_parent() == r.scene.ui_layer,
		"in place")
	check_eq(w._arrow.get_index(), r.scene.screen_overlay.get_index() + 1, "the pointer right above the screen overlay")
	check(world._standing.has(w._fire), "the flames stand")
	check_eq([r.scene.player.speed_mul != 1.0, r.scene.player.no_run], [true, true], "his pace")
	w.stop(r.scene)
	check(not world.entities.has(e) and w._pickups.is_empty(), "the pickups gone")
	check(not world._standing.has(w._fire), "the flames no longer stand")
	check(w._deco.get_parent() == null and w._deco.is_queued_for_deletion(), "the drawings out and queued")
	check(w._cones.get_parent() == w._deco and w._ring.get_parent() == w._deco and w._fire.get_parent() == w._deco,
		"the cones, rings and flames with them")
	check(w._arrow.get_parent() == null and w._arrow.is_queued_for_deletion(), "the pointer out and queued")
	check_eq([r.scene.controls_wanted, r.scene.hud._mode, r.scene.player.speed_mul, r.scene.player.no_run], [false, null, 1.0, false],
		"the controls off, no mode, his pace back")
	_end(r)
	# A walk built and never started: its drawings go with it.
	var built: WalkStep = WalkStep.walk({"objective": "NEVER"})
	var ids: Array[int] = []
	for n: Node in [built._deco, built._cones, built._ring, built._fire, built._arrow]:
		ids.append(n.get_instance_id())
	built = null
	for id: int in ids:
		check(not is_instance_id_valid(id), "freed with the walk")


# ------------------------------------------------------------------ S.walk

func test_s_walk_records_its_def_and_makes_the_step_otherwise() -> void:
	var on_update: Callable = func(_c: StoryScene, _w: WalkStep.WalkState, _dt: float) -> void: pass
	var def: Dictionary = {"objective": "GO", "goal": {"reach": "7", "radius": 1.5}, "need": 2.0, "onUpdate": on_update}
	S.begin_recording()
	var t: Step = S.walk(def)
	var recs: Array = S.end_recording()
	check(t is S.Token and (t as S.Token).t == 0, "a token")
	check_eq(recs, [{"t": 0, "f": "walk", "a": [{"objective": "GO", "goal": {"reach": "7", "radius": "d:3ff8000000000000"}, "need": 2.0,
		"onUpdate": "<fn:onUpdate>"}]}], "the record")
	var s: Step = S.walk(def)
	check(s is WalkStep and s.kind == "WalkStep" and s.play == "walk", "a WalkStep outside recording")
	check((s as WalkStep)._def == def, "its def")


# ------------------------------------------------------------------ the fixtures (walk_sight)

func _check_los(key: String) -> void:
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
	var map: GameMap = GameMap.new(Level.parse_ascii_map(def.rows, def.base, false))
	var rows: Array = Fixtures.load("walk_sight/los_" + key)
	check(rows.size() > 700, "%s: the rows (%d)" % [key, rows.size()])
	var bad: int = 0
	var seen: int = 0
	for row: Array in rows:
		var got: bool = WalkStep.line_of_sight(map, float(row[0]), float(row[1]), float(row[2]), float(row[3]))
		seen += 1 if got else 0
		if got != (int(row[4]) == 1):
			bad += 1
			if bad <= 5:
				failures.append("%s: %s los %s: expected %s" % [current, key, str(row.slice(0, 4)), row[4]])
	check_eq(bad, 0, "%s: lines of sight that differ" % key)
	check(seen > 100 and seen < rows.size() - 100, "%s: both answers met (%d seen)" % [key, seen])


func test_line_of_sight_as_the_ts_on_lido() -> void:
	_check_los("lido")


func test_line_of_sight_as_the_ts_on_lawn() -> void:
	_check_los("lawn")


func test_line_of_sight_as_the_ts_on_farms() -> void:
	_check_los("farms")


func _check_see(key: String) -> void:
	Build.ensure_characters(["knight"])
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
	var map: GameMap = GameMap.new(Level.parse_ascii_map(def.rows, def.base, false))
	var groups: Array = Fixtures.load("walk_sight/see_" + key)
	var a: Actor = Actor.new("g", "knight", 0, 0)
	var flips: Array = []
	var total: int = 0
	var edges: int = 0
	var seen: int = 0
	for gi: int in groups.size():
		var g: Array = groups[gi]
		a.gx = float(g[0])
		a.gy = float(g[1])
		a.facing = _v(float(g[2]), float(g[3]))
		a.sight = Actor.Sight.new(float(g[4]), float(g[5]))
		var cos_same: bool = JsNumber.raw(JsMath.cos(float(g[5]))) == JsNumber.raw(float(g[6]))
		check_near(JsMath.cos(float(g[5])), float(g[6]), "%s group %d: cos(halfAngle)" % [key, gi])
		var rows: Array = g[7]
		for ri: int in rows.size():
			var row: Array = rows[ri]
			total += 1
			edges += int(row[3])
			var got: bool = WalkStep.can_see(map, a, float(row[0]), float(row[1]))
			seen += 1 if got else 0
			if got == (int(row[2]) == 1):
				continue
			if int(row[3]) == 1 and not cos_same:
				flips.append([key, gi, ri])
				continue
			failures.append("%s: %s group %d row %d (%s): expected %s" % [current, key, gi, ri, str(row), row[2]])
	a.free()
	check_eq(flips, COS_FLIPS.filter(func(f: Array) -> bool: return f[0] == key), "%s: the boundary flips" % key)
	check(total > 1500 and edges > 50 and seen > 200 and seen < total - 200, "%s: %d rows, %d at the edge, %d seen" % [key, total, edges, seen])


func test_can_see_as_the_ts_on_lido() -> void:
	_check_see("lido")


func test_can_see_as_the_ts_on_lawn() -> void:
	_check_see("lawn")


func test_can_see_as_the_ts_on_farms() -> void:
	_check_see("farms")
