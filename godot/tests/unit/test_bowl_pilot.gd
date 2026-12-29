extends TestCase
## Godot-only (SV-Bowl prompt 01, the bowl pilot): scene 1.3 as the player plays it, the real script on a real stage with
## scripted input (the stick through `input.override`, presses through `input.trigger`). What it holds:
## - the prank needs no tap: another dog sips, the pug's "YOU KNOW THE TOLL." comes before the fright, Watson drags the rim
##   once to (14.6, 2.4) with the hit and one CLONG, Jack's laugh comes after it; no dialogue, ask or card runs before the
##   walk home;
## - the fright runs its SCARE_TIME when he waits, and a bark cuts it short (the gang recoils, no laugh); a bark before
##   the fright is only a bark; control returns the moment he is free;
## - the optional paw exchange: never offered on the ordinary route, not on a press at the pug without having left him,
##   not on a press queued before it was armed, once after a deliberate return; the apology costs 3 Supervillained and
##   sets `pawOffered` once, the refusal costs nothing; a second press asks nothing;
## - the way home: the arcs' treats lie where the scene reserved them (the stage's count kept), a direct walk and a
##   collector's differ in what they eat, the exit line is shown once and stored once, `longWay` is set on every path;
## - the opt-in is narrow: a walk without `treatArcs` lays exactly what the stage's placement gives.

const SCRATCH: String = "user://test-storage/bowl-pilot/"
const DT: float = 1.0 / 60.0
const CAST: Array[String] = ["zampano", "bagnaskiz", "sbrimbrulon", "jack", "watson"]
const LINE: String = "THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY."

var _bank_was: String = ""


class LogScene extends StoryScene:
	## [text, x, y, color]
	var said: Array = []
	var noticed: Array = []
	var applied: Array = []
	## The kinds of the steps that ran, in order (each once).
	var kinds: Array[String] = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func say(text: String, at: SvProjection.Vec2, color: String = Config.C.white) -> void:
		said.append([text, at.x, at.y, color])
		super.say(text, at, color)

	func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
		noticed.append(text)
		super.notice(text, color, delay)

	func apply(fx: Dictionary) -> void:
		applied.append(fx)
		super.apply(fx)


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


class Run extends RefCounted:
	var game: Game
	var sounds: SoundLog
	var audio_was: AudioEngine
	var scene: LogScene
	var steps: int = 0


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
	SvRandom.seed(1)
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


## Scene 1.3 of the game, made and entered (the campaign as `state`, or a new one).
func _scene13(r: Run, state: Dictionary = {}) -> LogScene:
	var chapter: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	var sub: CampaignTypes.SubLevelDef = chapter.sub_levels[3]
	check_eq(sub.id, "1.3", "the sub-level")
	r.scene = LogScene.new(r.game, state if not state.is_empty() else CampaignRules.new_campaign(), chapter, sub, Hooks.new())
	r.scene.resize(216, 400)
	r.scene.enter()
	r.game.input.override = SvInput.Override.new(0.0, 0.0)
	return r.scene


func _step(r: Run) -> void:
	r.steps += 1
	r.game.input.update(DT)
	r.scene.update(DT)
	r.scene.render(1, DT)
	var cur: Step = r.scene.current
	if cur is Step.ResumeStep:
		cur = (cur as Step.ResumeStep).inner
	if cur != null and (r.scene.kinds.is_empty() or r.scene.kinds[r.scene.kinds.size() - 1] != cur.kind):
		r.scene.kinds.append(cur.kind)


static func _walk(scene: StoryScene) -> WalkStep:
	var cur: Step = scene.current
	if cur is Step.ResumeStep:
		cur = (cur as Step.ResumeStep).inner
	return cur as WalkStep if cur is WalkStep else null


## The stick toward grid point (x, y) from where he stands (the screen's vector of the grid one).
func _steer(r: Run, x: float, y: float, mag: float = 0.8) -> void:
	var p: Zampano = r.scene.player
	var dx: float = x - p.gx
	var dy: float = y - p.gy
	var sx: float = dx - dy
	var sy: float = (dx + dy) * 0.5
	var length: float = JsMath.hypot(sx, sy)
	if length < 0.05:
		r.game.input.override = SvInput.Override.new(0.0, 0.0)
		return
	r.game.input.override = SvInput.Override.new(sx / length * mag, sy / length * mag)


func _stand(r: Run) -> void:
	r.game.input.override = SvInput.Override.new(0.0, 0.0)


## Steps until `until` holds, at most `limit`; whether it did.
func _until(r: Run, until: Callable, limit: int) -> bool:
	for k: int in limit:
		if until.call():
			return true
		_step(r)
	return until.call()


## Walks to (x, y) (a step limit), steering each step.
func _go(r: Run, x: float, y: float, limit: int = 900, near: float = 0.35) -> bool:
	for k: int in limit:
		var p: Zampano = r.scene.player
		if JsMath.hypot(x - p.gx, y - p.gy) < near:
			_stand(r)
			return true
		_steer(r, x, y)
		_step(r)
	_stand(r)
	return false


func _phase(scene: StoryScene) -> String:
	var w: WalkStep = _walk(scene)
	return str(w.w.data.get("phase", "approach")) if w != null else "none"


func _d1(scene: StoryScene) -> float:
	var w: WalkStep = _walk(scene)
	return w.w.time - float(w.w.data["t1"]) if w != null and w.w.data.has("t1") else -1.0


## From the start into the fright (walking to the bowl), stopped on the step the fright begins.
func _into_fright(r: Run) -> void:
	var scene: LogScene = _scene13(r)
	var ok: bool = false
	for k: int in 900:
		_steer(r, 12.7, 3.5)
		_step(r)
		if _phase(scene) == "fright":
			ok = true
			break
	check(ok, "the fright begins")
	_stand(r)


func _bowl(scene: StoryScene) -> PropEntity:
	for e: Entity in scene.world.entities:
		if e is PropEntity and (e as PropEntity).kind == "bowl":
			return e
	return null


func _played(r: Run, sound: String) -> int:
	return r.sounds.played.count(sound)


## Walks the waypoints (each given a step limit) until the exit card shows; whether it did.
func _home(r: Run, route: Array) -> bool:
	for wp: Array in route:
		for k: int in 1500:
			if r.scene.current is CardSteps.CardStep:
				_stand(r)
				return true
			if JsMath.hypot(wp[0] - r.scene.player.gx, wp[1] - r.scene.player.gy) < 0.35:
				break
			_steer(r, wp[0], wp[1])
			_step(r)
	_stand(r)
	return r.scene.current is CardSteps.CardStep


func _count(arr: Array, text: String) -> int:
	var n: int = 0
	for s: Array in arr:
		if s[0] == text:
			n += 1
	return n


func _index(arr: Array, text: String) -> int:
	for k: int in arr.size():
		if (arr[k] as Array)[0] == text:
			return k
	return -1


# ------------------------------------------------------------------ the prank

func test_the_prank_runs_without_a_tap_and_in_order() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene13(r)
	var scared_at: int = -1
	var said_at_scare: int = -1
	var home: bool = false
	var scared_steps: int = 0
	for k: int in 1800:
		_steer(r, 12.7, 3.5)
		_step(r)
		if scene.player.state == "scared":
			scared_steps += 1
			if scared_at < 0:
				scared_at = k
				said_at_scare = scene.said.size()
		var w: WalkStep = _walk(scene)
		if w != null and w.w.data.has("over") and str(w._def["objective"]) == "REACH SANTINA'S GATE.":
			home = true
			break
		if w != null and str(w._def["objective"]) == "REACH SANTINA'S GATE.":
			home = true
			break
	check(home, "the walk home begins")
	check(scared_at > 0, "he was frightened")
	check(not scene.kinds.has("SayStep") and not scene.kinds.has("AskStep") and not scene.kinds.has("CardStep"),
		"no line, question or card before the walk home: %s" % str(scene.kinds))
	check_eq(_count(scene.said, "DRINK, SBRIMBRULON. TAKE YOUR TIME."), 1, "the invitation once")
	check_eq(_count(scene.said, "YOU KNOW THE TOLL."), 1, "the demand once")
	check_eq(_count(scene.said, "CLONG."), 1, "one CLONG")
	var toll: int = _index(scene.said, "YOU KNOW THE TOLL.")
	var clong: int = _index(scene.said, "CLONG.")
	var invite: int = _index(scene.said, "DRINK, SBRIMBRULON. TAKE YOUR TIME.")
	check(invite < toll and toll < said_at_scare, "the invitation, then the demand, both before the fright")
	check(clong >= said_at_scare, "the CLONG after the fright begins")
	check_eq(_played(r, "hit"), 1, "one hit")
	var bowl: PropEntity = _bowl(scene)
	check(bowl != null, "the bowl stands on the lawn")
	if bowl != null:
		check_near(bowl.gx, 14.6, "the rim ends at 14.6")
		check_near(bowl.gy, 2.4, "and 2.4")
	check_eq(scene.noticed.has("BARK BACK!"), true, "the bark cue is shown while he waits")
	# Jack's laugh comes after the CLONG and not on top of it.
	var laugh: int = _index(scene.said, "HA! HE JUMPED!")
	check(laugh > clong, "Jack laughs after the CLONG")
	var n: int = 0
	for s: Array in scene.said:
		if s[0] == "HA! HE JUMPED!":
			n += 1
	check_eq(n, 1, "once")
	check_eq(scared_steps >= 140 and scared_steps <= 148, true, "he waited the fright out: 2.4 s (%d steps)" % scared_steps)
	_end(r)


## Sbrimbrulon's sip shows the bowl: he stands beside it on the screen, level with it and turned to it, from the first step to the paw,
## and the pug stands clear above them (SV-Bowl prompt 14: from below the bowl his back hid it as long as he drank).
func test_the_sip_before_the_toll_shows_the_bowl() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene13(r)
	var bowl: PropEntity = _bowl(scene)
	var sips: int = 0
	for k: int in 60:
		_step(r)
		var sb: Actor = scene.actor("sbrim")
		if str(sb._emote_anim) != "eat":
			continue
		sips += 1
		var beside: float = ((sb.gx - sb.gy) - (bowl.gx - bowl.gy)) * 16.0
		var below: float = ((sb.gx + sb.gy) - (bowl.gx + bowl.gy)) * 8.0
		if sb.animator.dir != "W" or beside < 12.0 or absf(below) > 4.0:
			check(false, "step %d: beside the bowl and turned to it (%s, %.1f, %.1f)" % [k, sb.animator.dir, beside, below])
			break
	check(sips > 30, "he drinks (%d steps)" % sips)
	var bag: Actor = scene.actor("bag")
	check((bag.gx + bag.gy) * 8.0 <= (bowl.gx + bowl.gy) * 8.0 - 12.0, "the pug above the bowl, not over it")
	_end(r)


func test_a_bark_frees_him_at_once_and_the_gang_recoils() -> void:
	var r: Run = _begin()
	_into_fright(r)
	var scene: LogScene = r.scene
	var p: Zampano = scene.player
	check_eq(p.state, "scared", "frightened")
	for k: int in 12:
		_step(r)
	r.game.input.trigger("bark")
	_step(r)
	check_eq(p.state, "bark", "the bark took the fright away")
	_step(r)
	check(p.controllable, "and he can move")
	_stand(r)
	var w: WalkStep = _walk(scene)
	check(bool(w.w.data.get("barked", false)), "the bark is noted")
	_until(r, func() -> bool: return _walk(scene) != null and str(_walk(scene)._def["objective"]) == "REACH SANTINA'S GATE.", 300)
	check_eq(_count(scene.said, "CLONG."), 1, "the CLONG still sounds once")
	check_eq(_count(scene.said, "HA! HE JUMPED!"), 0, "no laugh at a dog who barked")
	check_eq(scene.noticed.has("BARK BACK!"), false, "no cue for one who had already barked")
	check_eq(r.scene.state["flags"].has("pawOffered"), false, "nothing was charged")
	_end(r)


func test_a_bark_before_the_fright_is_only_a_bark() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene13(r)
	r.game.input.trigger("bark")
	for k: int in 10:
		_steer(r, 12.7, 3.5)
		_step(r)
	check_eq(_phase(scene), "approach", "still the approach")
	_into_fright_continue(r)
	var w: WalkStep = _walk(scene)
	check_eq(bool(w.w.data.get("barked", false)), false, "an early bark is not the answer to the fright")
	_end(r)


func test_a_held_stick_cannot_outrun_the_prank_or_skip_the_hedge() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene13(r)
	for k: int in 420:
		_steer(r, 21.5, 3.5, 1.0)
		_step(r)
		if _phase(scene) == "fright":
			break
	check_eq(_phase(scene), "fright", "straight on from the gate reaches the prank")
	check(scene.player.gx < Home.LAWN_RIM.x, "he is still on the near side of the water")
	check_eq(_count(scene.said, "YOU KNOW THE TOLL."), 1, "the demand once")
	r.game.input.trigger("bark")
	for k: int in 75:
		_steer(r, 21.5, 3.5, 1.0)
		r.game.input.override.run = true
		_step(r)
	check(scene.player.gx < 18.0, "an immediate bark and sprint cannot pass Jack before the CLONG")
	_stand(r)
	check(_until(r, func() -> bool:
		var w: WalkStep = _walk(scene)
		return w != null and w._def["objective"] == "REACH SANTINA'S GATE.", 240), "the detour starts")
	var walk: WalkStep = _walk(scene)
	if walk != null and walk._def.has("pointer"):
		var pointer: Callable = walk._def["pointer"]
		var at: SvProjection.Vec2 = pointer.call(scene, walk.w)["at"]
		check_near(at.x, scene.marker("6").x, "pointer shows the hedge gap first")
		check(at.y > scene.marker("6").y, "the target lies just past its checkpoint")
		check(_go(r, 12.5, 3.5), "back to the turn")
		check(_go(r, 12.5, 7.8), "through the gap")
		check(pointer.call(scene, walk.w) == null, "the ordinary goal takes over beyond it")
	else:
		check(false, "the detour has a pointer")
	_end(r)


func test_backing_out_of_the_demand_delays_the_scare_until_he_returns() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene13(r)
	check(_go(r, 12.7, 3.5), "approach")
	check(_until(r, func() -> bool: return _count(scene.said, "YOU KNOW THE TOLL.") == 1, 180), "the paw comes down")
	check(_go(r, 9.0, 3.5), "back away")
	for k: int in 120:
		_step(r)
	check_eq(_phase(scene), "cover", "the gang waits by the water")
	check_eq(_played(r, "hit"), 0, "no shove behind his back")
	_into_fright_continue(r)
	check_eq(_count(scene.said, "YOU KNOW THE TOLL."), 1, "no repeated demand on his return")
	_end(r)


func _into_fright_continue(r: Run) -> void:
	for k: int in 900:
		_steer(r, 12.7, 3.5)
		_step(r)
		if _phase(r.scene) == "fright":
			return
	check(false, "the fright begins")


func test_waiting_out_the_fright_gives_control_back_and_the_walk_home_starts() -> void:
	var r: Run = _begin()
	_into_fright(r)
	var scene: LogScene = r.scene
	var p: Zampano = scene.player
	# He holds the stick toward the gap the whole time: the fright keeps him, then he goes at once.
	var y0: float = p.gy
	for k: int in 120:
		_steer(r, 12.5, 7.0)
		_step(r)
	check_near(p.gy, y0, "held still while frightened")
	var moved: bool = _until(r, func() -> bool:
		_steer(r, 12.5, 7.0)
		return p.gy > y0 + 0.3, 200)
	check(moved, "he moves the moment he is free")
	var w: WalkStep = _walk(scene)
	check(w != null and str(w._def["objective"]) == "REACH SANTINA'S GATE.", "the walk home")
	_end(r)


# ------------------------------------------------------------------ the optional paw

## To the walk home (waiting the fright out), standing where he is.
func _to_walk_home(r: Run) -> void:
	_into_fright(r)
	_until(r, func() -> bool:
		var w: WalkStep = _walk(r.scene)
		return w != null and str(w._def["objective"]) == "REACH SANTINA'S GATE.", 600)
	_stand(r)


func _ask(scene: StoryScene) -> DialogueSteps.AskStep:
	return scene.current as DialogueSteps.AskStep if scene.current is DialogueSteps.AskStep else null


func test_the_paw_is_never_offered_on_the_ordinary_route() -> void:
	var r: Run = _begin()
	_to_walk_home(r)
	var scene: LogScene = r.scene
	var asked: bool = false
	var arrived: bool = false
	for wp: Array in [[12.5, 7.8], [12.5, 10.5], [20.5, 10.5], [20.5, 7.0], [21.5, 3.6]]:
		for k: int in 1500:
			if _ask(scene) != null:
				asked = true
			if scene.current is CardSteps.CardStep:
				arrived = true
				break
			if JsMath.hypot(wp[0] - scene.player.gx, wp[1] - scene.player.gy) < 0.35:
				break
			_steer(r, wp[0], wp[1])
			_step(r)
		if arrived:
			break
	check(arrived, "the exit card runs")
	check(not asked, "no question on the way")
	check_eq(scene.state["flags"].has("pawOffered"), false, "no apology recorded")
	check_eq(scene.state["flags"].get("longWay"), true, "longWay is set at the gate")
	var memories: Array = scene.state["book"]["remembered"]
	check_eq(memories.count(LINE), 1, "the first bowl memory is stored once")
	check_eq(float(scene.state["meters"]["supervillained"]), 10.0, "Supervillained untouched")
	_end(r)


func test_a_press_at_the_pug_without_having_left_him_is_only_a_bark() -> void:
	var r: Run = _begin()
	_to_walk_home(r)
	var scene: LogScene = r.scene
	for k: int in 90:
		_stand(r)
		_step(r)
	r.game.input.trigger("bark")
	_step(r)
	_step(r)
	check(_ask(scene) == null, "no question: he never went away from him")
	check_eq(scene.noticed.has("BAGNASKIZ WAITS. PRESS J TO FACE HIM"), false, "no prompt on the ordinary route")
	_end(r)


func _return_to_pug(r: Run) -> void:
	# He goes away, then comes back by the rim and stands there.
	check(_go(r, 9.0, 3.5), "away from the pug")
	check(_go(r, 12.2, 3.4), "and back to him")


func test_a_deliberate_return_asks_once_and_the_apology_costs_three() -> void:
	var r: Run = _begin()
	_to_walk_home(r)
	var scene: LogScene = r.scene
	_return_to_pug(r)
	# The press that comes at once is not read as an answer (nothing has armed it).
	r.game.input.trigger("bark")
	_step(r)
	check(_ask(scene) == null, "a press at once is only a bark")
	for k: int in 40:
		_stand(r)
		_step(r)
	check_eq(scene.noticed.has("BAGNASKIZ WAITS. PRESS J TO FACE HIM"), true, "the prompt appears only now")
	# A press queued in the very step it arms is not an answer either.
	for k: int in 6:
		_stand(r)
		_step(r)
	r.game.input.trigger("bark")
	_step(r)
	_until(r, func() -> bool: return _ask(scene) != null, 3)
	check(_ask(scene) != null, "the question after a fresh press")
	var ask: DialogueSteps.AskStep = _ask(scene)
	if ask != null:
		ask._forced = 0
	# Through the choice and its reply, a tap on each line.
	for k: int in 240:
		_step(r)
		r.game.input.trigger("pee")
		var w: WalkStep = _walk(scene)
		if w != null and str(w._def["objective"]) == "REACH SANTINA'S GATE." and _ask(scene) == null and k > 20:
			break
	check_eq(scene.state["flags"].get("pawOffered"), true, "the apology is recorded")
	check_eq(float(scene.state["meters"]["supervillained"]), 7.0, "and costs three")
	check_eq(_count(scene.said, "AND THE OTHER ONE."), 0, "(the reply is a line of the exchange, not a bubble)")
	# Pressed again: only a bark.
	_stand(r)
	for k: int in 60:
		_step(r)
	r.game.input.trigger("bark")
	_step(r)
	_step(r)
	check(_ask(scene) == null, "no second question")
	check_eq(float(scene.state["meters"]["supervillained"]), 7.0, "no second charge")
	_end(r)


func test_refusing_costs_nothing_and_asks_once() -> void:
	var r: Run = _begin()
	_to_walk_home(r)
	var scene: LogScene = r.scene
	_return_to_pug(r)
	for k: int in 50:
		_stand(r)
		_step(r)
	r.game.input.trigger("pee")
	_step(r)
	_until(r, func() -> bool: return _ask(scene) != null, 3)
	check(_ask(scene) != null, "the question")
	var ask: DialogueSteps.AskStep = _ask(scene)
	if ask != null:
		ask._forced = 1
	for k: int in 240:
		_step(r)
		r.game.input.trigger("pee")
		var w: WalkStep = _walk(scene)
		if w != null and str(w._def["objective"]) == "REACH SANTINA'S GATE." and _ask(scene) == null and k > 20:
			break
	check_eq(scene.state["flags"].has("pawOffered"), false, "nothing recorded")
	check_eq(float(scene.state["meters"]["supervillained"]), 10.0, "nothing charged")
	_end(r)


# ------------------------------------------------------------------ the way home and its treats

func _treats(scene: StoryScene) -> Array[Items.Treat]:
	var f: Forage = Forage.peek(scene)
	return f._treats if f != null else ([] as Array[Items.Treat])


func test_the_arcs_hold_their_share_of_the_stages_treats() -> void:
	var r: Run = _begin()
	_to_walk_home(r)
	var scene: LogScene = r.scene
	var treats: Array[Items.Treat] = _treats(scene)
	check_eq(treats.size(), 20, "the stage's own count (the baseline lays 20 here), kept")
	var arcs: Array[SvProjection.Vec2] = Ch1.BOWL_ARCS
	var on_arc: int = 0
	for q: SvProjection.Vec2 in arcs:
		for t: Items.Treat in treats:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < 0.001:
				on_arc += 1
				break
	check_eq(on_arc, arcs.size(), "every arc point of the scene is a treat (all %d are legal)" % arcs.size())
	check_eq(arcs.size(), 17, "seventeen reserved")
	# No later walk lays them again, and the walk's goal and the rest stay clear.
	for t: Items.Treat in treats:
		check(JsMath.hypot(t.gx - 21.5, t.gy - 3.5) >= Config.TREAT.ROUTE_END_GAP, "none within the gate's clearance")
	_end(r)


func _eaten(scene: StoryScene) -> int:
	return int((scene.state["belly"] as Dictionary)["treats"])


func test_the_direct_walk_and_the_collectors_differ_in_what_they_eat() -> void:
	var results: Dictionary = {}
	for mode: String in ["direct", "inside", "outer"]:
		var r: Run = _begin()
		_to_walk_home(r)
		var scene: LogScene = r.scene
		var s0: int = r.steps
		var route: Array = []
		if mode == "outer":
			route = [[12.5, 5.0], [12.5, 7.4], [13.6, 10.4], [13.9, 11.5], [14.5, 12.5], [15.7, 13.5], [17.6, 13.6], [19.6, 13.6],
				[21.3, 12.8], [21.4, 11.4], [20.5, 8.8], [20.5, 7.0], [21.5, 3.6]]
		elif mode == "inside":
			route = [[12.5, 5.0], [12.5, 7.4], [13.6, 10.4], [14.8, 10.5], [16.2, 10.5], [17.6, 10.5], [19.0, 10.2], [20.5, 8.8],
				[20.5, 7.0], [21.5, 3.6]]
		else:
			route = [[12.5, 7.8], [12.5, 10.5], [20.5, 10.5], [20.5, 7.0], [21.5, 3.6]]
		var finished: bool = _home(r, route)
		results[mode] = {"eaten": _eaten(scene), "steps": r.steps - s0, "finished": finished}
		_end(r)
	for m: String in results:
		check(results[m]["finished"], "%s reaches Santina's gate" % m)
	check(results["outer"]["eaten"] > results["inside"]["eaten"], "the outer sweep eats more than the inside bend: %s" % str(results))
	check(results["inside"]["eaten"] >= results["direct"]["eaten"], "the inside bend eats at least what the direct walk meets: %s" % str(results))
	check(results["outer"]["steps"] > results["inside"]["steps"], "and takes longer: %s" % str(results))
	print("bowl pilot routes (steps at 60 per second, treats eaten): ", results)


func test_the_exit_line_is_shown_without_a_tap_and_stored_once() -> void:
	var r: Run = _begin()
	_to_walk_home(r)
	var scene: LogScene = r.scene
	check(_home(r, [[12.5, 7.8], [12.5, 10.5], [20.5, 10.5], [20.5, 7.0], [21.5, 3.6]]), "the card with the line runs")
	check_eq((scene.state["book"]["remembered"] as Array).count(LINE), 1, "the line is in the Book as soon as the card shows")
	# No input at all: the card closes by itself.
	var closed: bool = _until(r, func() -> bool: return not (scene.current is CardSteps.CardStep), 400)
	check(closed, "the card goes by itself")
	check_eq((scene.state["book"]["remembered"] as Array).count(LINE), 1, "and it is stored once")
	check_eq(scene.state["flags"].get("longWay"), true, "longWay")
	_end(r)


# ------------------------------------------------------------------ the opt-in is narrow

func test_a_walk_without_arcs_lays_what_the_placement_gives() -> void:
	var r: Run = _begin()
	var chapter: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	var sub: CampaignTypes.SubLevelDef = chapter.sub_levels[3]
	var script: Callable = func() -> Array:
		return [S.call_fn(func(ctx: StoryScene) -> void: ctx.set_stage("neighborhood", {"skin": "plain", "at": SvProjection.Vec2.new(12.4, 3.5), "face": "E"})),
			S.walk({"objective": "GO", "goal": {"reach": "8"}})]
	var own: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("1.3", sub.title, sub.happens, sub.source, script)
	var test_chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	test_chapter.number = 1
	test_chapter.title = chapter.title
	test_chapter.intro = chapter.intro
	test_chapter.cast = chapter.cast
	test_chapter.theme = chapter.theme
	test_chapter.music = chapter.music
	test_chapter.sub_levels = [own]
	test_chapter.professor = chapter.professor
	r.scene = LogScene.new(r.game, CampaignRules.new_campaign(), test_chapter, own, Hooks.new())
	r.scene.resize(216, 400)
	r.scene.enter()
	for k: int in 4:
		_step(r)
	var got: Array[Items.Treat] = _treats(r.scene)
	var map: GameMap = r.scene.world.map
	var from: Level.TilePoint = Level.TilePoint.new(12, 3)
	var ends: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(12.4, 3.5), r.scene.marker("8")]
	var want: Array[SvProjection.Vec2] = Placement.place_treats(map, {"count": 20.0}, ForageRules.forage_seed("1.3", "neighborhood"),
		Placement.TreatRoute.new(from, ends, [] as Array[SvProjection.Vec2], Config.STORY.FORAGE.PICKUP_CLEAR))
	check_eq(got.size(), want.size(), "the same count")
	for k: int in mini(got.size(), want.size()):
		check_bits(got[k].gx, want[k].x, "treat %d x" % k)
		check_bits(got[k].gy, want[k].y, "treat %d y" % k)
	_end(r)


# ------------------------------------------------------------------ what the retired 1.3-lane case held

func test_jack_covers_the_straight_road_tells_it_once_and_no_joke_is_heard_below() -> void:
	var r: Run = _begin()
	_to_walk_home(r)
	var scene: LogScene = r.scene
	var jack: Actor = scene.actor("jack")
	for k: int in 150:
		_stand(r)
		_step(r)
	check_abs(jack.gx, 18.5, 0.3, "Jack stands in the east gate once the fright is over")
	check_abs(jack.gy, 3.5, 0.3, "(he walked there: visible)")
	# Along the lane toward the gate: put back out, told once, bounced.
	var told: int = 0
	for k: int in 600:
		_steer(r, 19.5, 3.5)
		_step(r)
		if scene.player.gx > 18.95:
			break
	check(scene.player.gx <= 18.95, "he cannot go through Jack")
	check(_count(scene.said, "NOT THIS WAY, SIGNOR!") >= 1, "NOT THIS WAY, SIGNOR!")
	for n: String in scene.noticed:
		if n == "JACK CUTS HIM OFF. THE HEDGE IS ALWAYS OPEN":
			told += 1
	check_eq(told, 1, "the cut-off is told once")
	# From the lower lane: no joke is heard (the old scene looped four).
	_go(r, 12.5, 7.8)
	_go(r, 14.0, 10.5)
	for k: int in 300:
		_stand(r)
		_step(r)
	for joke: String in ["AND THEN HE OFFERED THE OTHER PAW!", "HA HA HA!", "THE OTHER PAW!", "HA HA!"]:
		check_eq(_count(scene.said, joke), 0, "no joke: %s" % joke)
	_end(r)


func test_the_pilots_way_round_goes_through_the_gap_and_does_not_stall() -> void:
	var r: Run = _begin()
	_to_walk_home(r)
	var scene: LogScene = r.scene
	var w: WalkStep = _walk(scene)
	var hint: Variant = (w._def["pilot"] as Callable).call(scene, w.w, null)
	check(hint != null and (hint as Dictionary)["target"].y > 7.0, "from the bowl room: toward the hedge gap and past it")
	scene.player.set_grid_position(12.5, 6.8)
	hint = (w._def["pilot"] as Callable).call(scene, w.w, null)
	check_near((hint as Dictionary)["target"].x, 12.5, "still straight down inside the gap (the old pilot turned east at once and stood there)")
	scene.player.set_grid_position(12.5, 7.4)
	hint = (w._def["pilot"] as Callable).call(scene, w.w, null)
	check_near((hint as Dictionary)["target"].x, 20.5, "then along the lower lane to the far gap")
	scene.player.set_grid_position(20.2, 5.0)
	hint = (w._def["pilot"] as Callable).call(scene, w.w, null)
	check(hint == null, "and nothing to say once past it")
	_end(r)


# ------------------------------------------------------------------ the picture, upright and sideways

## The rim, the pug, Watson, Jack and Zampanò are all inside what the game counts as visible (the goal pointer's band,
## below the HUD) when the rim is dragged away, in both orientations: nothing of the prank happens off screen.
func test_the_prank_stays_in_view_upright_and_sideways() -> void:
	for size: Vector2 in [Vector2(216, 400), Vector2(430, 200), Vector2(341, 211)]:
		var r: Run = _begin()
		var scene: LogScene = _scene13(r)
		scene.resize(size.x, size.y)
		var sideways: bool = size.x > size.y
		for k: int in 900:
			_steer(r, 12.7, 3.5)
			_step(r)
			if _phase(scene) == "fright" and _d1(scene) >= 0.9:
				break
		_stand(r)
		var view: Depth.Rect = scene.world.camera.view_rect()
		var top: float = Config.STORY.GOAL_POINTER.LANDSCAPE_VISIBLE_TOP if sideways else Config.STORY.GOAL_POINTER.VISIBLE_TOP
		var bottom: float = Config.STORY.GOAL_POINTER.VISIBLE_BOTTOM
		var who: Dictionary = {
			"zampano": [scene.player.gx, scene.player.gy],
			"pug": [scene.actor("bag").gx, scene.actor("bag").gy],
			"watson": [scene.actor("watson").gx, scene.actor("watson").gy],
			"jack": [scene.actor("jack").gx, scene.actor("jack").gy],
			"bowl": [_bowl(scene).gx, _bowl(scene).gy],
		}
		for n: String in who:
			var s: SvProjection.Vec2 = SvProjection.grid_to_screen(who[n][0], who[n][1])
			var ok: bool = s.x > view.x + Config.STORY.GOAL_POINTER.EDGE and s.x < view.x + view.w - Config.STORY.GOAL_POINTER.EDGE \
				and s.y > view.y + top and s.y < view.y + view.h - bottom
			check(ok, "%s in view at %dx%d: screen (%.0f, %.0f) in x %.0f..%.0f, y %.0f..%.0f" % [n, size.x, size.y, s.x, s.y,
				view.x, view.x + view.w, view.y + top, view.y + view.h - bottom])
		_end(r)
