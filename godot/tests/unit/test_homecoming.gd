extends TestCase
## Godot-only (SV-Bowl prompt 12, the homecoming): scenes 8.1 to 8.4 as the player plays them, the real scripts on real stages with
## scripted input (the models are test_oath.gd and test_lamp.gd: the stick through `input.override`, presses through `input.trigger`,
## the autopilot where a scene is only to be got through). The numbers it prints (`METRIC ...`, `SPLIT ...`) are what the run log
## quotes; the checks do not depend on them. SV_SPLIT=1 runs ONLY the autopilot's split measurement; SV_TEST=<part of a name> runs only
## the tests whose name holds it.
const SCRATCH: String = "user://test-storage/homecoming/"
const DT: float = 1.0 / 60.0
const CAST: Array[String] = ["zampano", "bagnaskiz", "sbrimbrulon", "jack", "watson", "confusione", "professor", "crowdA",
	"crowdB", "crowdC", "santina", "gomona", "menomale", "fulk", "pilgrim", "clerk", "marquis", "knight", "hound", "bagnaskizMarshal",
	"sbrimbrulonKnight", "zampanoKnight", "venetian", "doge", "watson", "niketas", "varangian", "bagnaskizEmperor", "jackKnight",
	"cook", "greek", "prince"]

var _bank_was: String = ""


class LogScene extends StoryScene:
	## [text, x, y, color]
	var said: Array = []
	var noticed: Array = []
	var applied: Array = []
	## [kind, text] of every step that ran, in order (each once).
	var ran: Array = []
	var _last: Step = null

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

	## [color, the step's kind when it flashed]
	var flashes: Array = []

	func flash(color: float = 0xffffff, alpha: float = 0.9) -> void:
		flashes.append([color, _last.kind if _last != null else ""])
		super.flash(color, alpha)

	## [text, actor's name] of the popups said over a character.
	var over: Array = []

	func say_over(a: Actor, text: String, color: String = Config.C.white) -> void:
		over.append([text, a.label, color])
		super.say_over(a, text, color)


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
	## Steps by what the scene was doing: a walk (the player in control), a card or line to read, anything else (a wait).
	var active: int = 0
	var reading: int = 0
	var other: int = 0
	## Steps in a mini-game (the parade, the skiff, the rowing).
	var played: int = 0
	var asks: int = 0
	var ask_step: Step = null
	var pilot_on: Autopilot = null
	var race_done: bool = false
	## Steps of each walk, by its objective.
	var by_walk: Dictionary = {}
	## Who said each line (its words -> the speaker's key), as the dialogue box was shown.
	var speakers: Dictionary = {}


## Whether this test is left out: the split runs only the measurements (SV_SPLIT=1); SV_TEST=<part of a name> runs only the tests whose
## name holds it (the mutation checks run the one test that must catch each mutation).
func _skip() -> bool:
	if OS.get_environment("SV_SPLIT") != "":
		return true
	var only: String = OS.get_environment("SV_TEST")
	return only != "" and not str(get_stack()[1]["function"]).contains(only)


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


## Scene 8.`n` (1 to 4), made and entered (the campaign as `state`, or a new one); the autopilot attached.
func _scene(r: Run, n: int, state: Dictionary = {}, w: float = 216.0, h: float = 400.0, level: int = 8) -> LogScene:
	var chapter: CampaignTypes.ChapterDef = Chapters.CHAPTERS[level - 1]
	var sub: CampaignTypes.SubLevelDef = chapter.sub_levels[n - 1]
	check_eq(sub.id, "%d.%d" % [level, n], "the sub-level")
	r.scene = LogScene.new(r.game, state if not state.is_empty() else CampaignRules.new_campaign(), chapter, sub, Hooks.new())
	r.scene.resize(w, h)
	r.scene.enter()
	r.game.input.override = SvInput.Override.new(0.0, 0.0)
	r.pilot_on = Autopilot.new(Autopilot.PilotPolicy.new("first", 0.7, "knight", 1.0))
	r.scene.pilot = r.pilot_on
	return r.scene


static func _inner(scene: StoryScene) -> Step:
	var cur: Step = scene.current
	if cur is Step.ResumeStep:
		cur = (cur as Step.ResumeStep).inner
	return cur


static func _walk(scene: StoryScene) -> WalkStep:
	var cur: Step = _inner(scene)
	return cur as WalkStep if cur is WalkStep else null


static func _kind_text(cur: Step) -> Array:
	if cur is WalkStep:
		return ["WalkStep", str((cur as WalkStep)._def.get("objective"))]
	if cur is DialogueSteps.SayStep:
		return ["SayStep", str(cur.get("_text"))]
	if cur is DialogueSteps.AskStep:
		return ["AskStep", str(cur.get("_prompt"))]
	if cur is CardSteps.CardStep:
		return ["CardStep", "%s / %s" % [str(cur.get("_big")), str(cur.get("_small"))]]
	return [cur.kind, ""]


func _step(r: Run) -> void:
	r.steps += 1
	r.game.input.update(DT)
	r.scene.update(DT)
	r.scene.render(1, DT)
	var cur: Step = _inner(r.scene)
	if cur != null:
		if cur != r.scene._last:
			r.scene._last = cur
			r.scene.ran.append(_kind_text(cur))
		if cur.play == "mini":
			r.played += 1
		elif cur is WalkStep:
			r.active += 1
			var obj: String = str((cur as WalkStep)._def.get("objective"))
			r.by_walk[obj] = int(r.by_walk.get(obj, 0)) + 1
		elif cur is DialogueSteps.SayStep or cur is DialogueSteps.AskStep or cur is CardSteps.CardStep:
			r.reading += 1
			if cur is DialogueSteps.SayStep:
				r.speakers[str(cur.get("_text"))] = str(cur.get("_speaker"))
		else:
			r.other += 1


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


func _go_all(r: Run, route: Array, near: float = 0.35) -> bool:
	for wp: Array in route:
		if not _go(r, wp[0], wp[1], 1500, near):
			return false
	return true



## Steps until `until` holds, at most `limit`; whether it did. `picks` answer the scene's questions in turn (an index each).
func _drive(r: Run, until: Callable, limit: int, picks: Array = []) -> bool:
	var scene: LogScene = r.scene
	for k: int in limit:
		if until.call():
			return true
		var cur: Step = _inner(scene)
		if cur is DialogueSteps.AskStep and cur != r.ask_step and str(cur.get("_phase")) == "choosing":
			r.ask_step = cur
			var pick: int = int(picks[r.asks]) if r.asks < picks.size() else 0
			r.asks += 1
			cur.set("_forced", pick)
		_step(r)
	return until.call()


func _finished(r: Run) -> bool:
	return bool(r.scene.debug_state()["finished"])


static func _words(s: String) -> int:
	var n: int = 0
	for w: String in s.split(" ", false):
		if w.strip_edges() != "":
			n += 1
	return n


func _eaten(scene: StoryScene) -> int:
	return int((scene.state["belly"] as Dictionary)["treats"])


func _meter(scene: StoryScene, key: String) -> float:
	return float((scene.state["meters"] as Dictionary)[key])



const VIEWS: Array = [[216.0, 400.0], [430.0, 200.0], [341.0, 211.0]]


func _count(arr: Array, text: String) -> int:
	var n: int = 0
	for s: Variant in arr:
		if (s is Array and (s as Array)[0] == text) or (s is String and s == text):
			n += 1
	return n


func _metric(label: String, r: Run, extra: String = "") -> void:
	print("METRIC %s: walk %.1f s, reading %.1f s, other %.1f s (steps at 60/s)%s" % [label, r.active * DT, r.reading * DT,
		r.other * DT, " " + extra if extra != "" else ""])


func _kinds(scene: LogScene) -> Array:
	return scene.ran


## The texts of what the ordinary path showed (cards joined, lines, questions), in order.
func _shown(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.ran:
		out.append(str(e[1]))
	return out


func _has_shown(scene: LogScene, part: String) -> bool:
	for t: String in _shown(scene):
		if t.contains(part):
			return true
	return false


func _said_texts(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.said:
		out.append(str(e[0]))
	return out


func _remembered(scene: StoryScene) -> Array:
	return (scene.state["book"] as Dictionary)["remembered"]


## Drives scene 2.1 to the walk (the autopilot reads the Professor's line), then takes the controls: no pilot, the stick still.



## Whether the grid point is inside the view, as the camera has it (the screen point of the ground).
func _in_view(scene: StoryScene, gx: float, gy: float) -> bool:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(gx, gy)
	var v: Depth.Rect = scene.world.camera.view_rect()
	return s.x >= v.x and s.x <= v.x + v.w and s.y >= v.y and s.y <= v.y + v.h



## Drives to the walk of `objective` and hands the controls over (no pilot, the stick still).
func _to_walk(r: Run, objective: String, limit: int = 6000, picks: Array = [0, 0]) -> WalkStep:
	var ok: bool = _drive(r, func() -> bool:
		var w: WalkStep = _walk(r.scene)
		return w != null and str(w._def.get("objective")) == objective, limit, picks)
	check(ok, "the walk %s begins" % objective)
	r.scene.pilot = null
	_stand(r)
	return _walk(r.scene)




# ------------------------------------------------------------------ helpers

func _put(r: Run, x: float, y: float, settle: int = 20) -> void:
	r.scene.player.set_grid_position(x, y)
	_stand(r)
	for k: int in settle:
		_step(r)


## The things lying now (grid points), in the walk's order.
func _coins(w: WalkStep) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for e: WalkStep.PickupEntity in w._pickups:
		out.append(SvProjection.Vec2.new(e.gx, e.gy))
	return out



func _texts(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.ran:
		out.append(str(e[1]))
	return out


## What the player met, in order: a walk's objective, a line, a card as its words; one for each run of a step.
func _beats(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.ran:
		var b: String = ""
		if e[0] == "WalkStep" or e[0] == "SayStep" or e[0] == "AskStep" or e[0] == "CardStep":
			b = str(e[1])
		elif str(e[0]).contains("Game") or str(e[0]) == "MiniGameStep":
			b = "MiniGame"
		if b != "" and (out.is_empty() or out[out.size() - 1] != b):
			out.append(b)
	return out


func _noticed(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for t: Variant in scene.noticed:
		out.append(str(t))
	return out


func _said(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.said:
		out.append(str(e[0]))
	return out




# ------------------------------------------------------------------ the words

const DEMAND: String = "YOU KNOW THE TOLL."
const APPROACH_OBJ: String = "NO ARMOUR. AT A WALK, TO THE BOWL."
const DRINK_OBJ: String = "DRINK. LEAVE THE BOWL FOR THE NEXT DOG."
const STEPPED_ASIDE: String = "MAN. HE STEPPED ASIDE."
const FLINCH: String = "HE FLINCHES. THEY WAIT FOR HIM"
const FALL_IN: String = "SBRIMBRULON AND CONFUSIONE FALL IN BESIDE HIM"
const ANY_DOG: String = "THERE WAS A BOWL, AND ANY DOG COULD REACH IT."
const ONE_STEP: String = "THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY."
const TITLE: String = "SUPER\nVILLAINED / "
const QUESTION: String = "AND WHO TOLD YOU THEY SAID THAT?"
const STORED_QUESTION: String = "WHO TOLD YOU THEY SAID THAT?"
const ERRAND_OBJ: String = "EAT TREATS. BARK OFF STRAYS AND CATS."
const PUSH_OBJ: String = "PUSH THE BALL THROUGH THE BARS."
## Where 1.3 leaves the bowl (Watson's drag) and its rim (1.3's marker "1"), as ch1.gd's script_1_3 has them.
const DRAGGED: Array = [14.6, 2.4]
const RIM: Array = [13.5, 3.5]


## 8.3 with the controls handed over at the approach (the pilot off, the stick still); `state` the campaign.
func _lawn(r: Run, state: Dictionary = {}, w: float = 216.0, h: float = 400.0) -> WalkStep:
	_scene(r, 3, state, w, h)
	r.scene.pilot = null
	_stand(r)
	var ok: bool = _drive(r, func() -> bool: return _walk(r.scene) != null, 600)
	check(ok, "the approach begins")
	return _walk(r.scene)


func _bowl(scene: StoryScene) -> PropEntity:
	for e: Entity in scene.world.entities:
		if e is PropEntity and (e as PropEntity).kind == "bowl":
			return e
	return null


func _bowls(scene: StoryScene) -> int:
	var n: int = 0
	for e: Entity in scene.world.entities:
		if e is PropEntity and (e as PropEntity).kind == "bowl":
			n += 1
	return n


func _objective(scene: StoryScene) -> String:
	var w: WalkStep = _walk(scene)
	return str(w._def.get("objective")) if w != null else ""


func _values(scene: StoryScene) -> Array:
	return (scene.state["book"] as Dictionary).get("values", [])


func _over_texts(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.over:
		out.append(str(e[0]))
	return out


# ------------------------------------------------------------------ 8.3: the same bowl

## The lawn as 1.3 left it, with no line to dismiss before the walk: the bowl where Watson dragged it, the pug over it at the toll's
## stand turned to it, the same four words over him, once, as soon as he is on the view, with the paw down; Watson leans to the bowl.
func test_8_3_the_demand_and_the_paw_are_1_3_s_and_nothing_is_read_before_the_walk() -> void:
	if _skip():
		return
	for v: Array in VIEWS:
		var r: Run = _begin()
		var w: WalkStep = _lawn(r, {}, float(v[0]), float(v[1]))
		var scene: LogScene = r.scene
		var tag: String = "%dx%d" % [int(v[0]), int(v[1])]
		check_eq(_objective(scene), APPROACH_OBJ, tag + ": the approach's objective")
		for e: Array in scene.ran:
			check(e[0] != "SayStep" and e[0] != "CardStep", tag + ": nothing to read before the walk: %s" % str(e))
		var bowl: PropEntity = _bowl(scene)
		check_near(bowl.gx, DRAGGED[0], tag + ": the bowl where Watson left it (x)")
		check_near(bowl.gy, DRAGGED[1], tag + ": (y)")
		var bag: Actor = scene.actor("bag")
		var lean: float = Config.COMBAT.TOLL.STAND / JsMath.SQRT2
		check_near(bag.gx, DRAGGED[0] - lean, tag + ": the pug at the toll's stand over the bowl (x)")
		check_near(bag.gy, DRAGGED[1] - lean, tag + ": (y)")
		check_eq(bag.animator.dir, "S", tag + ": turned to it")
		# Walk up the lane until the demand is said.
		var said_at: int = -1
		var paw: String = ""
		for k: int in 600:
			_steer(r, 12.4, 3.5)
			_step(r)
			if _count(scene.said, DEMAND) > 0:
				said_at = k
				paw = str(bag._emote_anim)
				break
		check(said_at >= 0, tag + ": the demand is said")
		var e0: Array = scene.said[scene.said.size() - 1]
		check_eq(e0[0], DEMAND, tag + ": the four words, the same as the morning's")
		check_eq(e0[3], "#f0b060", tag + ": in the lawn's colour")
		check(_in_view(scene, bag.gx, bag.gy), tag + ": when the pug is on the view")
		check_eq(paw, "eat", tag + ": the paw down over the bowl")
		check(w._pointer_target(scene).get("label") == null, tag + ": no label across the paw")
		var watson: Actor = scene.actor("watson")
		_step(r)
		check_eq(watson.animator.dir, "NW", tag + ": Watson leans to the bowl (up the screen and left of him)")
		for k: int in 240:
			_steer(r, 12.4, 3.5)
			_step(r)
		check_eq(_count(scene.said, DEMAND), 1, tag + ": said once")
		check_eq(_count(scene.said, "SIGNOR VILLANO. THE PAW. YOU KNOW THE TOLL."), 0, tag + ": the longer form is gone")
		_end(r)


## No armour or attack wins it: barking at the gang, pressing the action, standing in front of the pug: he does not move, the bowl does
## not move and the walk does not end; only walking on does it.
func test_8_3_no_bark_and_no_press_moves_the_pug_only_walking_on() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var w: WalkStep = _lawn(r)
	var scene: LogScene = r.scene
	check(_go(r, 11.6, 3.5), "up the lane")
	check_eq(r.scene.player.animator.key, "zampano", "no armour")
	for k: int in 180:
		if k % 15 == 0:
			r.game.input.trigger("bark")
		if k % 15 == 7:
			r.game.input.trigger("action")
		_step(r)
	var bag: Actor = scene.actor("bag")
	var lean: float = Config.COMBAT.TOLL.STAND / JsMath.SQRT2
	check_near(bag.gx, DRAGGED[0] - lean, "the pug stays over the bowl (x)")
	check_near(bag.gy, DRAGGED[1] - lean, "(y)")
	check_eq(str(bag.behavior.get("kind")), "idle", "he does not step aside")
	check_near(_bowl(scene).gx, DRAGGED[0], "the bowl stays")
	check(_walk(scene) == w, "the walk goes on")
	check(w.w.data.get("yieldT") == null, "no yield for a bark")
	check_eq(_flag(scene, "lawnHeld"), null, "nothing earned")
	# Walking on: he gives way.
	for k: int in 60:
		_steer(r, 14.0, 3.0)
		_step(r)
	check(w.w.data.get("yieldT") != null, "walking on, he yields")
	_end(r)


## Stopping, or stepping back, and both friends wait (once he has stopped 0.6 s); walking on, both follow again; the notices once each.
func test_8_3_the_friends_wait_when_he_hesitates_and_go_on_with_him() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var w: WalkStep = _lawn(r)
	var scene: LogScene = r.scene
	check(_go(r, 8.5, 3.5), "past the gate where they fall in")
	check_eq(_count(scene.noticed, FALL_IN), 1, "they fall in beside him")
	for a: String in ["sbrim", "conf"]:
		check_eq(str(scene.actor(a).behavior.get("kind")), "follow", a + " follows")
	# A step back (not as far as the gate posts), then still: they wait.
	for k: int in 10:
		_steer(r, 6.0, 3.5)
		_step(r)
	_stand(r)
	for k: int in 45:
		_step(r)
	for a: String in ["sbrim", "conf"]:
		check_eq(str(scene.actor(a).behavior.get("kind")), "idle", a + " waits for him")
	check_eq(_count(scene.noticed, FLINCH), 1, "the flinch is told once")
	# Standing still: still waiting, no second notice.
	_stand(r)
	for k: int in 60:
		_step(r)
	check_eq(_count(scene.noticed, FLINCH), 1, "still once")
	# On again: they follow.
	for k: int in 10:
		_steer(r, 12.0, 3.5)
		_step(r)
	for a: String in ["sbrim", "conf"]:
		check_eq(str(scene.actor(a).behavior.get("kind")), "follow", a + " goes on with him")
	check(w.w.data.get("yieldT") == null, "no yield yet, far from the pug")
	_end(r)


## Walking on: the pug lifts the paw and steps aside, Jack steps back, Watson's MAN after it; the approach ends only once the pug stands
## where he stepped to, off the bowl and off the lane, and the DRINK walk follows at once with nothing to read: the last of the way is
## the player's own (no scripted move of him at the seam).
func test_8_3_the_pug_clears_the_path_before_the_drink_and_he_walks_the_last_of_it() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var w: WalkStep = _lawn(r)
	var scene: LogScene = r.scene
	check(_go(r, 11.0, 3.5), "up the lane")
	_stand(r)
	for k: int in 70:
		_step(r)
	var bag: Actor = scene.actor("bag")
	var seam: Array = []
	var drink_seen: bool = false
	for k: int in 600:
		_steer(r, 12.6, 3.4, 0.35)
		var before: Array = [scene.player.gx, scene.player.gy]
		_step(r)
		var now: WalkStep = _walk(scene)
		if now != null and str(now._def.get("objective")) == DRINK_OBJ:
			seam = before
			drink_seen = true
			break
		if w.w.data.get("yieldT") != null and not w.w.data.get("clear", false):
			check(_walk(scene) == w, "the approach runs while the pug walks off")
	check(drink_seen, "the DRINK walk begins")
	check(JsMath.hypot(bag.gx - Ch8.LAWN_ASIDE.x, bag.gy - Ch8.LAWN_ASIDE.y) < 0.35, "the pug stands aside (%.2f, %.2f)" % [bag.gx, bag.gy])
	var bowl: PropEntity = _bowl(scene)
	check(JsMath.hypot(bag.gx - bowl.gx, bag.gy - bowl.gy) > 1.6, "off the bowl")
	check(bag.gy < 3.0, "off the lane")
	var jack: Actor = scene.actor("jack")
	check(jack.gx > 15.5, "Jack steps back")
	check(_in_order(_over_texts(scene), [STEPPED_ASIDE] as Array[String]), "Watson's MAN")
	check_eq(_count_of(_over_texts(scene), STEPPED_ASIDE), 1, "once")
	check(JsMath.hypot(scene.player.gx - float(seam[0]), scene.player.gy - float(seam[1])) < 0.1, "no move of his at the seam")
	check(Helpers.dist_to(scene, SvProjection.Vec2.new(bowl.gx, bowl.gy)) > 1.6, "the bowl still out of his reach: he walks the last of it")
	check_eq(r.scene.ran.filter(func(e: Array) -> bool: return e[0] == "SayStep" or e[0] == "CardStep").size(), 0, "nothing read on the way")
	_end(r)


## DRINK too far does nothing; beside the bowl he is seen drinking where he stands, then the bowl slides back to the rim (13.5, 3.5) and
## is seen there, Confusione clear of it, before the title: no press or tap shortens any of it (SV-Bowl prompt 14: the card used to cover
## it all on the press's own step). Resistance, Supervillained +25 and lawnHeld, applied once however many presses; then the title with
## its upper line and the second bowl line.
func test_8_3_drink_far_and_near_moves_the_bowl_once_and_pays_once() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var state: Dictionary = CampaignRules.new_campaign()
	var before: float = float((state["meters"] as Dictionary)["supervillained"])
	_lawn(r, state)
	var scene: LogScene = r.scene
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _objective(scene) == DRINK_OBJ, 1200), "to the DRINK walk")
	scene.pilot = null
	_stand(r)
	var w: WalkStep = _walk(scene)
	var bowl: PropEntity = _bowl(scene)
	check_eq(w._action(), "DRINK", "the action is DRINK")
	# Too far: 2 tiles from the bowl.
	_put(r, bowl.gx - 1.42, bowl.gy + 1.42, 2)
	r.sounds.played.clear()
	r.game.input.trigger("action")
	for k: int in 3:
		_step(r)
	check_near(bowl.gx, DRAGGED[0], "too far: the bowl stays")
	check(_walk(scene) == w, "too far: the walk goes on")
	check(not r.sounds.played.has("drink"), "too far: no drink")
	check_eq(_flag(scene, "lawnHeld"), null, "too far: nothing earned")
	# Beside it, and pressed again and again.
	_put(r, bowl.gx - 0.6, bowl.gy + 0.6, 2)
	var drank: int = 0
	var back: int = 0
	var early: bool = false
	var room: bool = true
	for k: int in 400:
		if k % 3 == 0:
			r.game.input.trigger("action")
			r.game.input.push_tap(100.0, 100.0)
		_step(r)
		if _inner(scene) is CardSteps.CardStep:
			break
		if absf(bowl.gx - RIM[0]) < 1e-9 and absf(bowl.gy - RIM[1]) < 1e-9:
			back += 1
			var conf: Actor = scene.actor("conf")
			room = room and absf((conf.gx - conf.gy) - (bowl.gx - bowl.gy)) * 16.0 > 16.0
		elif absf(bowl.gx - DRAGGED[0]) < 1e-9 and scene.player.state == "eat":
			drank += 1
		if _flag(scene, "lawnHeld") != null and back == 0:
			early = true
	check(_inner(scene) is CardSteps.CardStep, "the title comes")
	check(drank >= 40, "he is seen drinking before the bowl moves (%d steps)" % drank)
	check(back >= 55, "the bowl is seen back at the rim before the title (%d steps)" % back)
	check(room, "Confusione stands clear of the rim")
	check(not early, "nothing earned before the bowl is back")
	check_near(bowl.gx, RIM[0], "the bowl back at the rim (x)")
	check_near(bowl.gy, RIM[1], "(y)")
	check_eq(r.sounds.played.count("drink"), 1, "one drink")
	check_eq(_flag(scene, "lawnHeld"), true, "lawnHeld")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 2000), "the scene ends")
	check_near(_meter(scene, "supervillained"), JsMath.min(before + 25.0, 100.0), "Supervillained +25 once")
	check_eq(_values(scene).count("Resistance"), 1, "Resistance once")
	var lawn: int = 0
	for fx: Dictionary in scene.applied:
		if (fx.get("flags", {}) as Dictionary).has("lawnHeld"):
			lawn += 1
	check_eq(lawn, 1, "lawnHeld applied once")
	check(_in_order(_beats(scene), [TITLE, ANY_DOG] as Array[String]), "the title, then the second bowl line: %s" % str(_beats(scene)))
	check_eq(_count_of(_remembered_texts(scene), ANY_DOG), 1, "the second bowl line kept once")
	check_eq(_count_of(_remembered_texts(scene), ONE_STEP), 0, "never the first one here")
	check(not _has_shown(scene, "THE LANE STAYS OPEN"), "no voice over the open lane")
	var titled: bool = false
	for e: Array in scene.ran:
		if e[0] == "CardStep" and str(e[1]) == TITLE:
			titled = true
	check(titled, "the title card")
	_end(r)


## With or without the paw offered in 1.3, the same lawn and the same words: nothing assumes the optional exchange happened.
func test_8_3_plays_the_same_with_or_without_the_paw_offered_in_1_3() -> void:
	if _skip():
		return
	var runs: Array = []
	for offered: bool in [false, true]:
		var r: Run = _begin()
		var state: Dictionary = CampaignRules.new_campaign()
		if offered:
			(state["flags"] as Dictionary)["pawOffered"] = true
		_scene(r, 3, state)
		check(_drive(r, func() -> bool: return _finished(r), 3000), "8.3 finishes (paw offered: %s)" % str(offered))
		runs.append([_beats(r.scene), _said(r.scene), _over_texts(r.scene)])
		check(not _has_shown(r.scene, "PAAARDON"), "no paw imitation")
		check(not _has_shown(r.scene, "PARDON"), "no apology assumed")
		_end(r)
	check_eq(runs[0], runs[1], "the same scene either way")


## Only Santina's ball uses PUSH: level 8's walks with an action of their own are 8.2's LOOK, 8.3's DRINK and 8.4's PUSH, once each.
func test_only_the_ball_uses_push() -> void:
	if _skip():
		return
	var actions: Array[String] = []
	for sub: CampaignTypes.SubLevelDef in Ch8.CH8.sub_levels:
		for st: Step in sub.script_fn.call():
			if st is WalkStep and (st as WalkStep)._def.get("action") != null:
				actions.append("%s %s" % [sub.id, str((st as WalkStep)._def["action"])])
	check_eq(actions, ["8.3 DRINK", "8.4 PUSH"] as Array[String], "the walks' own actions")


# ------------------------------------------------------------------ 8.4: the gate, the bowl and the next dog

## A campaign that has played 8.3 (the bowl left at the rim) and the flags of `flags`.
func _home(flags: Dictionary = {}) -> Dictionary:
	var state: Dictionary = CampaignRules.new_campaign()
	(state["flags"] as Dictionary).merge(flags, true)
	(state["flags"] as Dictionary)["lawnHeld"] = true
	return state


## 8.4 from Santina's gate on (the errand's walk ended by hand), the pilot on.
func _at_gate(r: Run, state: Dictionary, w: float = 216.0, h: float = 400.0) -> LogScene:
	_scene(r, 4, state, w, h)
	var walk: WalkStep = _to_walk(r, ERRAND_OBJ, 3000)
	check(walk != null, "the long way round begins")
	walk.w.complete = true
	r.scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return r.scene.map_key == "neighborhood", 600), "to the gate")
	return r.scene


## After the neighbourhood is loaded again, the bowl is there, at the rim where 8.3 left it, one of it, a prop and nothing to press.
func test_8_4_the_bowl_is_on_the_reloaded_lawn_at_the_rim_once() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _at_gate(r, _home())
	check_eq(_bowls(scene), 1, "one bowl")
	var bowl: PropEntity = _bowl(scene)
	check_near(bowl.gx, RIM[0], "at the rim (x)")
	check_near(bowl.gy, RIM[1], "(y)")
	# A stage that has one already keeps it (no second).
	check(Ch8.stage_bowl(scene) == bowl, "a bowl already standing is the one used")
	check_eq(_bowls(scene), 1, "still one")
	_end(r)


## Behind him, while Santina waits: the other dog walks up to the bowl and drinks (the paw-down `eat` clip, 1.3's sip pose, the drink),
## all of it before CUT; nothing is said over it and no answer is written; the bowl, Zampano, the dog and Santina are on the view in
## each view; tapping through as fast as a thumb can does not skip the sip; the ending's flags and the stored question once.
func test_8_4_the_next_dog_drinks_before_cut_and_the_question_stays_unanswered() -> void:
	if _skip():
		return
	for v: Array in VIEWS:
		for rapid: bool in [false, true]:
			var r: Run = _begin()
			var tag: String = "%dx%d%s" % [int(v[0]), int(v[1]), " rapid" if rapid else ""]
			var scene: LogScene = _at_gate(r, _home({"vanguard": true, "santinaBall": "ranOff", "bulliesRouted": true}),
				float(v[0]), float(v[1]))
			check(_drive(r, func() -> bool:
				var cur: Step = _inner(scene)
				return cur is DialogueSteps.SayStep and str(cur.get("_text")) == QUESTION, 6000), tag + ": to her question")
			var asked: int = scene.ran.size()
			var sip: bool = false
			var sip_in_view: bool = false
			var dog_in_view_at_sip: bool = false
			var cut_after_sip: bool = false
			var drink_sound: bool = false
			r.sounds.played.clear()
			for k: int in 1500:
				if rapid and k % 4 == 0:
					r.game.input.push_tap(100.0, 100.0)
					r.game.input.trigger("action")
				_step(r)
				if scene.actors.has("dog"):
					var dog: Actor = scene.actor("dog")
					if str(dog._emote_anim) == "eat" and not sip:
						sip = true
						check(not scene.hud._objective_shown, tag + ": no PUSH prompt while the next dog drinks")
						var bowl: PropEntity = _bowl(scene)
						sip_in_view = _in_view(scene, bowl.gx, bowl.gy) and _in_view(scene, scene.player.gx, scene.player.gy) \
							and _in_view(scene, scene.actor("santina").gx, scene.actor("santina").gy)
						dog_in_view_at_sip = _in_view(scene, dog.gx, dog.gy)
						check(JsMath.hypot(dog.gx - Home.sip_at().x, dog.gy - Home.sip_at().y) < 0.25, tag + ": the dog at the rim")
						check(JsMath.hypot(dog.gx - bowl.gx, dog.gy - bowl.gy) < 0.9, tag + ": by the bowl")
						check_eq(dog.animator.dir, "W", tag + ": turned to it, 1.3's sip")
						var beside: float = ((dog.gx - dog.gy) - (bowl.gx - bowl.gy)) * 16.0
						var below: float = ((dog.gx + dog.gy) - (bowl.gx + bowl.gy)) * 8.0
						check(beside >= 12.0 and absf(below) <= 4.0, tag + ": beside the bowl, not over it: both seen (%.1f, %.1f)" % [beside, below])
						drink_sound = r.sounds.played.has("drink")
				var cur: Step = _inner(scene)
				if cur is CardSteps.CardStep and str(cur.get("_big")) == "CUT.":
					cut_after_sip = sip
					break
			check(sip, tag + ": the dog drinks")
			check(drink_sound, tag + ": the drink is heard")
			check(sip_in_view, tag + ": the bowl, Zampano and Santina on the view at the sip")
			check(dog_in_view_at_sip, tag + ": and the dog")
			check(cut_after_sip, tag + ": CUT comes after the sip")
			check_eq(scene.actor("dog").animator.key, "sbrimbrulon", tag + ": a dog who can be seen drinking")
			for k: int in range(asked, scene.ran.size()):
				var e: Array = scene.ran[k]
				check(e[0] != "SayStep" and e[0] != "AskStep", tag + ": no line and no answer after the question: %s" % str(e))
			check(not _has_shown(scene, "ANOTHER DOG"), tag + ": no caption over the sip")
			check(_drive(r, func() -> bool: return _finished(r), 600), tag + ": the scene ends")
			check_eq(_flag(scene, "courtesy84"), "unanswered", tag + ": unanswered")
			check_eq(_flag(scene, "ballReturned"), true, tag + ": the ball returned")
			check_eq(_count_of(_remembered_texts(scene), STORED_QUESTION), 1, tag + ": the question kept once, without its AND")
			check_eq(_count_of(_remembered_texts(scene), QUESTION), 0, tag + ": not with it")
			_end(r)


## The gate: the automatic approach, her question about his day, the angel boast, WHO HEARD THEM?, then the player's PUSH: away from the
## ball a pose (the ball stays), beside it the push (the ball through the bars, once); I STAYED.; each callback only on its branch:
## the shouting (vanguard), the statistic (ranOff), the bullies come and run with their lines over them and her quiet day (bulliesRouted).
func test_8_4_the_gate_the_push_and_the_callbacks_on_their_branches() -> void:
	if _skip():
		return
	for told: bool in [true, false]:
		var r: Run = _begin()
		var flags: Dictionary = {"vanguard": true, "santinaBall": "ranOff", "bulliesRouted": true} if told else {}
		var scene: LogScene = _at_gate(r, _home(flags))
		check(_drive(r, func() -> bool: return _objective(scene) == PUSH_OBJ, 6000), "to the PUSH")
		scene.pilot = null
		_stand(r)
		var ball: PropEntity = null
		for e: Entity in scene.world.entities:
			if e is PropEntity and (e as PropEntity).kind == "ball":
				ball = e
		var at: Array = [ball.gx, ball.gy]
		_put(r, ball.gx - 2.0, ball.gy, 2)
		r.game.input.trigger("action")
		for k: int in 3:
			_step(r)
		check_near(ball.gx, float(at[0]), "away from it: the ball stays")
		check_eq(_count(scene.said, "(HE STRIKES A POSE INSTEAD.)"), 1, "away from it: a pose")
		_put(r, ball.gx - 0.6, ball.gy, 2)
		r.game.input.trigger("action")
		for k: int in 3:
			_step(r)
		check(ball.gx > float(at[0]) + 0.5, "beside it: the ball goes through")
		scene.pilot = r.pilot_on
		check(_drive(r, func() -> bool: return _finished(r), 6000), "the scene ends")
		var beats: Array[String] = _beats(scene)
		check(_in_order(beats, ["HOW WAS YOUR DAY?", "AND THE LADIES ON THE WALLS... THEY THOUGHT I LOOKED LIKE AN ANGEL.", "WHO HEARD THEM?",
			PUSH_OBJ, "THANK YOU, ZAMPANO.", "I STAYED.", QUESTION] as Array[String]), "the gate in order: %s" % str(beats))
		check_eq(_count_of(beats, "THEY WERE SHOUTING. WE WENT ON. AT A WALK."), 1 if told else 0, "the shouting on the vanguard branch")
		check_eq(_count_of(beats, "YOU DID NOT RUN OFF WITH IT THIS TIME. STATISTICALLY, THAT IS ALMOST A MEANING."), 1 if told else 0,
			"the statistic on ranOff")
		check_eq(_count_of(beats, "THEY HAVEN'T BEEN NEAR MY GATE SINCE THIS MORNING. I WAS BORED. IT WAS NICE."), 1 if told else 0,
			"her quiet day on bulliesRouted")
		check_eq(_count_of(_over_texts(scene), "UGH. THE BARKER."), 1 if told else 0, "Gomona's line over her")
		check_eq(_count_of(_over_texts(scene), "IT'S HIM AGAIN!"), 1 if told else 0, "Menomale's over him")
		check_eq(scene.actors.has("gomona"), told, "the bullies only when routed in 1.4")
		for cut: String in ["THE LONG WAY ROUND", "SANTINA'S GATE", "HIS BEST KNIGHTLY POSE", "I HAD ACCEPTED ITS LOSS",
				"MADE OF ROOFS", "ROLLS THROUGH THE BARS", "QUITE A PUSH", "THE TREATS ARE BACK"]:
			check(not _has_shown(scene, cut), "cut: %s" % cut)
		_end(r)


## The long way round: 34 treats, 27 to eat; twelve on the two forks (LONG_WAY_FORKS) first, each on free ground he can reach, the rest
## scattered by the seed; no other forage on the stage; the bark card before it and his line over him as it starts.
func test_8_4_the_long_way_round_keeps_27_of_34_with_twelve_on_the_forks() -> void:
	if _skip():
		return
	var r: Run = _begin()
	_scene(r, 4)
	var w: WalkStep = _to_walk(r, ERRAND_OBJ, 3000)
	var scene: LogScene = r.scene
	var coins: Array[SvProjection.Vec2] = _coins(w)
	check_eq(coins.size(), 34, "34 treats")
	check_eq(w._need, 27.0, "27 to eat")
	var map: GameMap = scene.world.map
	var reach: PackedInt32Array = map.bfs(floori(scene.player.gx), floori(scene.player.gy))
	for k: int in 12:
		var q: SvProjection.Vec2 = Ch8.LONG_WAY_FORKS[k]
		check(JsMath.hypot(coins[k].x - q.x, coins[k].y - q.y) < 1e-9, "fork treat %d where it is laid" % k)
	for c: SvProjection.Vec2 in coins:
		var i: int = floori(c.x)
		var j: int = floori(c.y)
		check(map.is_walkable(i, j) and map.prop_at(i, j) == null and reach[map.index(i, j)] >= 0, "free ground he can reach: %s" % str([c.x, c.y]))
	# The forks: each track's three treats a short hop apart, and each fork near one of the strays.
	for t: int in 4:
		for k: int in 2:
			var a: SvProjection.Vec2 = Ch8.LONG_WAY_FORKS[t * 3 + k]
			var b: SvProjection.Vec2 = Ch8.LONG_WAY_FORKS[t * 3 + k + 1]
			check(JsMath.hypot(a.x - b.x, a.y - b.y) <= 4.5, "track %d: a short hop" % t)
	check(Forage.peek(scene) == null or Forage.peek(scene)._treats.is_empty(), "no forage laid besides")
	check(_in_order(_beats(scene), ["BARK TWICE / ROUND BUTTON, DOUBLE TAP OVER BUTTONS, OR B. DRIVE OFF A STRAY.", ERRAND_OBJ] as Array[String]),
		"the bark card, then the walk: %s" % str(_beats(scene)))
	check_eq(_count(scene.said, "MMF. NO SWORD. JUST ME."), 1, "his line over him, once")
	check_eq(_carried(scene), "SANTINA'S BALL", "the ball in his mouth")
	_end(r)


# ------------------------------------------------------------------ 8.1 and 8.2

## 8.1: the roll call and the strays' voice line are cut; a flash with the first glitch and one at the shatter; the one loss card; the
## objectives; the study's card and the waking line; nothing physical comes with him.
func test_8_1_one_loss_card_two_flashes_and_the_waking_line() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	check(_drive(r, func() -> bool: return _finished(r), 60000), "8.1 finishes")
	var beats: Array[String] = _beats(scene)
	check(_in_order(beats, ["WAIT. I HAVE NOT FINISHED. I HAVE TO TELL IT, AFTER. ALL OF IT.", "GET THE DREAM SCRAPS BEFORE THE STRAYS.",
		"THROUGH HIS PAWS / HE CAN ONLY KEEP WHAT HE CAN TELL.", "FOLLOW THE KNOCKING AND THE SCENT OF YOUR BED.",
		"THE STUDY / THE FLOOR HOLDS STILL.", "THERE WAS A DOG, AND HE WAS WAKING UP."] as Array[String]), "8.1 in order: %s" % str(beats))
	for cut: String in ["THE LAST OF THE DREAM", "OUTSIDE THE WINDOW", "FALLING TO PIECES", "HIS CHAIR LEG"]:
		check(not _has_shown(scene, cut), "cut: %s" % cut)
	check_eq(scene.flashes.size(), 2, "two flashes: %s" % str(scene.flashes))
	check_eq(_count_of(_remembered_texts(scene), "THERE WAS A DOG, AND HE WAS WAKING UP."), 1, "the waking line kept once")
	check_eq(_carried(scene), "", "nothing carried out of the dream")
	_end(r)


## The card of the last thing of the study he looks at is heard too, whichever it is.
func test_8_2_the_card_of_the_last_thing_in_the_study_is_heard_too() -> void:
	for last: int in Ch8.STUDY_SPOTS.size():
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 2, _home())
		check(_to_walk(r, "LOOK AROUND THE STUDY") != null, "last %d: the walk round the study" % last)
		var order: Array[int] = []
		for k: int in Ch8.STUDY_SPOTS.size():
			if k != last:
				order.append(k)
		order.append(last)
		for k: int in order:
			var spot: Dictionary = Ch8.STUDY_SPOTS[k]
			var at: SvProjection.Vec2 = spot["at"]
			_put(r, at.x, at.y, 3)
			check(_inner(scene) is CardSteps.CardStep and _texts(scene).back().contains(str(spot["plain"])),
				"last %d: %s is up (%s)" % [last, spot["plain"], _texts(scene).back()])
			for s: int in 200:
				if s % 4 == 0:
					r.game.input.trigger("confirm")
				_step(r)
				if not _inner(scene) is CardSteps.CardStep:
					break
		scene.pilot = r.pilot_on
		check(_drive(r, func() -> bool:
			var ww: WalkStep = _walk(scene)
			return ww == null or str(ww._def.get("objective")) != "LOOK AROUND THE STUDY", 1200, []), "last %d: then the scene goes on" % last)
		_end(r)


## 8.2 on both oaths and both lamps: the right voice credited, the lamp accounted for (kept: it is not here), the old lines gone; the
## drawing of the bowl always there to choose, with a bare Book.
func test_8_2_credits_the_right_voice_and_the_lamp_on_every_branch() -> void:
	if _skip():
		return
	for oath: String in ["enforced", "silent", "undecided"]:
		for lamp: String in ["kept", "declared"]:
			var r: Run = _begin()
			var state: Dictionary = CampaignRules.new_campaign()
			(state["flags"] as Dictionary)["oath"] = oath
			(state["flags"] as Dictionary)["lamp"] = lamp
			var scene: LogScene = _scene(r, 2, state)
			check(_drive(r, func() -> bool: return _finished(r), 60000, [3]), "8.2 finishes (%s, %s)" % [oath, lamp])
			var tag: String = "%s/%s" % [oath, lamp]
			var beats: Array[String] = _beats(scene)
			check(_in_order(beats, ["CLARI WENT HOME AND WROTE IT DOWN. HIS WAY.", "WHEN JACK TOOK HER, WHO MADE THEM LISTEN?"] as Array[String]),
				tag + ": the question: %s" % str(beats))
			if oath == "enforced":
				check(_in_order(beats, ["\"NO HAND ON A WOMAN! YOU SWORE!\"", "I SAID THAT. IN THE LULL. IN MY OWN WORDS.",
					"I HEARD YOU. YOU BARK IN YOUR SLEEP."] as Array[String]), tag + ": his own words: %s" % str(beats))
				check(not _has_shown(scene, "NIKETAS"), tag + ": not Niketas's")
			else:
				check(_in_order(beats, ["\"YOU SWORE AN OATH! LET HER GO!\"", "...THAT WAS NIKETAS. HIS DOORWAY. HIS WORDS.",
					"THEN THAT IS THE STORY. TELL IT THAT WAY."] as Array[String]), tag + ": Niketas's words: %s" % str(beats))
				check(not _has_shown(scene, "IN MY OWN WORDS"), tag + ": not his")
			check(not _has_shown(scene, "SAID NOTHING"), tag + ": never that he said nothing")
			check_eq(_count_of(beats, "I KEPT THE LAMP. IT IS NOT HERE. IT WAS NEVER MINE."), 1 if lamp == "kept" else 0, tag + ": kept")
			check_eq(_count_of(beats, "I DECLARED THE LAMP. WHOSE HOUSE IS IT IN NOW?"), 1 if lamp == "declared" else 0, tag + ": declared")
			check(_has_shown(scene, "WHAT GOES UNDER THE DESK FOR TOMORROW?"), tag + ": the drawing's question")
			check_eq(_flag(scene, "drawing"), "bowl", tag + ": the bowl's drawing, with a bare Book")
			for cut: String in ["UNDER THE DESK / HIS BED", "THE DOOR / THE CAT", "PICARDY", "FROM THE BEGINNING"]:
				check(not _has_shown(scene, cut), tag + ": cut: %s" % cut)
			check_eq(_count_of(_remembered_texts(scene), "THERE WAS A STORY, AND I WAS IN IT, SMALLER THAN I THOUGHT."), 1, tag + ": the story's line once")
			check_eq(_flag(scene, "told"), true, tag + ": told")
			_end(r)


# ------------------------------------------------------------------ helpers (test_oath.gd's)

func _count_of(list: Array[String], text: String) -> int:
	var n: int = 0
	for t: String in list:
		if t == text:
			n += 1
	return n


## Whether `wants` appear in `got` in that order (others between them allowed).
func _in_order(got: Array[String], wants: Array[String]) -> bool:
	var k: int = 0
	for t: String in got:
		if k < wants.size() and t == wants[k]:
			k += 1
	return k == wants.size()


func _flag(scene: StoryScene, key: String) -> Variant:
	return (scene.state["flags"] as Dictionary).get(key)


## What he carries (its text), or "".
func _carried(scene: StoryScene) -> String:
	var c: Variant = CarrySteps._entry(scene)
	return str((c as Dictionary)["text"]) if c != null else ""


func _remembered_texts(scene: StoryScene) -> Array[String]:
	var out: Array[String] = []
	for v: Variant in _remembered(scene):
		out.append(str(v))
	return out


# ------------------------------------------------------------------ measurements (SV_SPLIT=1 only)

## The autopilot's split of each scene of level 8 ("first" answers, seed 1, steps at 60/s): walk, reading and other time, the lines,
## cards and questions shown and their words, the Treats eaten. Runs only with SV_SPLIT=1 (a measurement, no check).
func test_split_level_8() -> void:
	if OS.get_environment("SV_SPLIT") == "":
		return
	for n: int in [1, 2, 3, 4]:
		for ending: String in ["knight", "alpha"]:
			var r: Run = _begin()
			var state: Dictionary = CampaignRules.new_campaign()
			(state["flags"] as Dictionary)["oath"] = "enforced" if ending == "knight" else "silent"
			(state["flags"] as Dictionary)["lamp"] = "declared"
			if n == 4:
				(state["flags"] as Dictionary).merge({"vanguard": true, "santinaBall": "ranOff", "bulliesRouted": true}, true)
			var scene: LogScene = _scene(r, n, state)
			r.pilot_on = Autopilot.new(Autopilot.PilotPolicy.new("first", 0.7, ending, 1.0))
			scene.pilot = r.pilot_on
			var ok: bool = _drive(r, func() -> bool: return _finished(r), 60000, [3, 3, 3])
			var lines: int = 0
			var cards: int = 0
			var asks: int = 0
			var words: int = 0
			for e: Array in scene.ran:
				if e[0] == "SayStep":
					lines += 1
					words += _words(str(e[1]))
				elif e[0] == "CardStep":
					cards += 1
					words += _words(str(e[1]).replace("/", " "))
				elif e[0] == "AskStep":
					asks += 1
					words += _words(str(e[1]))
			print("SPLIT 8.%d %s: ok %s, walk %.1f s, reading %.1f s, other %.1f s, lines/cards/questions %d/%d/%d, words %d, treats %d" % [
				n, ending, str(ok), r.active * DT, r.reading * DT, r.other * DT, lines, cards, asks, words, _eaten(scene)])
			_end(r)
