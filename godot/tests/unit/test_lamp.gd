extends TestCase
## Godot-only (SV-Bowl prompt 11, the lamp and the common pile): scene 7.9 as the player plays it, the real script on real stages with
## scripted input (the model is test_oath.gd: the stick through `input.override`, presses through `input.trigger`, the autopilot where
## a part is only to be got through). The numbers it prints (`SPLIT ...`, `WALKS ...`, `LYING ...`) are what the run log quotes; the
## checks do not depend on them. SV_SPLIT=1 runs ONLY the autopilot's split measurement (every other test returns at once) (SV_KNIGHT=1:
## armed); SV_TEST=<part of a name> runs only the tests whose name holds it (the mutation checks).
const SCRATCH: String = "user://test-storage/lamp/"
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
	## The test's step count when each line was said (said's 5th field) and when the screen flashed.
	var tick: int = 0
	var flashes: Array[int] = []
	## [kind, text] of every step that ran, in order (each once).
	var ran: Array = []
	var _last: Step = null

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func say(text: String, at: SvProjection.Vec2, color: String = Config.C.white) -> void:
		said.append([text, at.x, at.y, color, tick])
		super.say(text, at, color)

	func say_over(a: Actor, text: String, color: String = Config.C.white) -> void:
		said.append([text, a.gx, a.gy, color, tick])
		super.say_over(a, text, color)

	func flash(color: float = 0xffffff, alpha: float = 0.9) -> void:
		flashes.append(tick)
		super.flash(color, alpha)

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


## Scene 7.`n`, made and entered (the campaign as `state`, or a new one); the autopilot attached.
func _scene(r: Run, n: int, state: Dictionary = {}, w: float = 216.0, h: float = 400.0, level: int = 7) -> LogScene:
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
	r.scene.tick = r.steps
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


## Drives on (the autopilot back on) to the walk of `objective`, then hands the controls over (no pilot, the stick still).
func _next_walk(r: Run, objective: String, limit: int = 6000) -> WalkStep:
	r.scene.pilot = r.pilot_on
	return _to_walk(r, objective, limit, [])


## The treats lying within `tol` of grid point `q`.
func _treat_at(forage: Forage, q: SvProjection.Vec2, tol: float = 1e-6) -> bool:
	for t: Items.Treat in forage._treats:
		if JsMath.hypot(t.gx - q.x, t.gy - q.y) < tol:
			return true
	return false



func _knight_state() -> Dictionary:
	var state: Dictionary = CampaignRules.new_campaign()
	(state["abilities"] as Array).append("knight")
	return state




func _push(r: Run, x: float, y: float, run: bool) -> void:
	var p: Zampano = r.scene.player
	var dx: float = x - p.gx
	var dy: float = y - p.gy
	var sx: float = dx - dy
	var sy: float = (dx + dy) * 0.5
	var length: float = JsMath.hypot(sx, sy)
	if length < 0.05:
		r.game.input.override = SvInput.Override.new(0.0, 0.0)
		return
	var mag: float = 1.0 if run else 0.6
	r.game.input.override = SvInput.Override.new(sx / length * mag, sy / length * mag, run)


## Pushes toward (x, y) until within `near` or `limit` steps; whether it got there.
func _run_to(r: Run, x: float, y: float, run: bool, limit: int = 900, near: float = 0.6) -> bool:
	for k: int in limit:
		var p: Zampano = r.scene.player
		if JsMath.hypot(x - p.gx, y - p.gy) < near:
			_stand(r)
			return true
		_push(r, x, y, run)
		_step(r)
	_stand(r)
	return false


## Taps through whatever card or line is up (a person's thumb) until the walk is the current step, or the steps run out.
func _tap_to_walk(r: Run, limit: int = 900) -> bool:
	for k: int in limit:
		if _walk(r.scene) != null:
			return true
		if k % 12 == 6:
			r.game.input.push_tap(100.0, 100.0)
		_step(r)
	return _walk(r.scene) != null


func _sight_spots(scene: StoryScene) -> Array[SvProjection.Vec2]:
	return [scene.marker("8"), scene.marker("1"), scene.marker("5"), Ch7.CITY_SPOTS["courtyard"]]


func _remembered_texts(scene: StoryScene) -> Array[String]:
	var out: Array[String] = []
	for v: Variant in _remembered(scene):
		out.append(str(v))
	return out



## A campaign for 7.7 and 7.8: `comrade` (the half loaf shared in 6.1: `comradeship`), `armed` (the knight's abilities as level 7 has them).
func _state(comrade: bool = false, armed: bool = false) -> Dictionary:
	var state: Dictionary = _knight_state() if armed else CampaignRules.new_campaign()
	if comrade:
		(state["flags"] as Dictionary)["comradeship"] = true
	return state


## Scene 7.`n` with the autopilot of `ending` ("knight": calls in the lull; "alpha": stands silent).
func _scene_as(r: Run, n: int, state: Dictionary, ending: String = "knight") -> LogScene:
	var scene: LogScene = _scene(r, n, state)
	r.pilot_on = Autopilot.new(Autopilot.PilotPolicy.new("first", 0.7, ending, 1.0))
	scene.pilot = r.pilot_on
	return scene


## The beats of a scene, with its mini-games as "MiniGame".
func _run_scene(r: Run, scene: LogScene, picks: Array = [0, 0]) -> void:
	check(_drive(r, func() -> bool: return _finished(r), 60000, picks), "7.x finishes")




## A campaign for 7.9: `armed` (the knight's abilities), Supervillained at `sv` (a fresh campaign's when negative).
func _lamp_state(armed: bool = false, sv: float = -1.0) -> Dictionary:
	var state: Dictionary = _state(false, armed)
	if sv >= 0.0:
		(state["meters"] as Dictionary)["supervillained"] = sv
	return state


## The ash errand's walk (its objective begins with GATHER), or null.
func _ash_walk(scene: StoryScene) -> WalkStep:
	var w: WalkStep = _walk(scene)
	return w if w != null and str(w._def.get("objective")).begins_with("GATHER") else null


# ------------------------------------------------------------------ measurements (SV_SPLIT=1 only)

## The autopilot's split of 7.9's time: both lamp answers, with the dream's hold (a fresh campaign's Supervillained) and without it (90).
func test_the_split_of_the_scene_s_time_is_measured() -> void:
	if OS.get_environment("SV_SPLIT") == "":
		return
	var armed: bool = OS.get_environment("SV_KNIGHT") != ""
	var only: String = OS.get_environment("SV_ONLY")
	for variant: Array in [[0, -1.0], [1, -1.0], [0, 90.0], [1, 90.0]]:
		if only != "" and only != "%d-%s" % [variant[0], "fresh" if variant[1] < 0 else "90"]:
			continue
		var r: Run = _begin()
		var scene: LogScene = _scene_as(r, 9, _lamp_state(armed, variant[1]))
		var lying: Dictionary = {}
		var tolls: Array[String] = []
		var done: bool = _drive(r, func() -> bool:
			var w: WalkStep = _ash_walk(scene)
			if w != null and not lying.has("ash"):
				var tollable: int = 0
				for e: WalkStep.PickupEntity in w._pickups:
					if WalkStep._tollable(e.def):
						tollable += 1
				lying["ash"] = "%d things, need %s, tollable %d" % [w._pickups.size(), JsJson.number_text(w._need), tollable]
				var at: Array[String] = []
				for e: WalkStep.PickupEntity in w._pickups:
					at.append("%s(%.1f,%.1f)" % [str(e.def.get("sprite")), e.gx, e.gy])
				lying["at"] = " ".join(at)
				var f: Forage = Forage.peek(scene)
				lying["treats"] = -1 if f == null else f._treats.size()
			return _finished(r), 90000, [variant[0]])
		check(done, "7.9 finishes")
		var says: int = 0
		var cards: int = 0
		var asks: int = 0
		var words: int = 0
		for e: Array in scene.ran:
			if e[0] == "SayStep":
				says += 1
				words += _words(str(e[1]))
			elif e[0] == "CardStep":
				cards += 1
				words += _words(str(e[1]).replace(" / ", " "))
			elif e[0] == "AskStep":
				asks += 1
				words += _words(str(e[1]))
		for t: String in _said(scene):
			if t.contains("VILLANO") or t.contains("TOLL") or t.contains("CROWN") or t.contains("PAY"):
				tolls.append(t)
		print("SPLIT 7.9 (%s, sv %s, %s): walk %.1f s, games %.1f s, reading %.1f s, other %.1f s | %d lines, %d cards, %d questions, %d words | treats eaten %d | notices %d, popups %d | lamp %s, grace %s, sv %s" % [
			"declared" if variant[0] == 0 else "kept", "fresh" if variant[1] < 0 else str(variant[1]), "armed" if armed else "unarmed",
			r.active * DT, r.played * DT, r.reading * DT, r.other * DT, says, cards, asks, words, _eaten(scene), scene.noticed.size(),
			scene.said.size(), str(_flag(scene, "lamp")), JsJson.number_text(_meter(scene, "grace")), JsJson.number_text(_meter(scene, "supervillained"))])
		var parts: Array[String] = []
		for k: String in r.by_walk:
			parts.append("%s %.1f" % [k, int(r.by_walk[k]) * DT])
		print("WALKS 7.9: %s" % " | ".join(parts))
		print("LYING 7.9: %s | toll lines %s" % [str(lying), str(tolls)])
		_end(r)


# ------------------------------------------------------------------ the words of the scene

const LAMP_OBJ: String = "PICK UP THE LAMP."
const LAMP_CARD: String = "THE LAMP FROM NIKETAS'S COURTYARD / DROPPED AS THEY FLED. STILL WARM."
const SWORE: String = "WE SWORE TO BRING EVERYTHING IN, BROTHER. EVERYTHING. EVEN LAMPS."
const DECLARED_REPLY: String = "THE PILE GETS HER LAMP. WHAT DOES SHE GET?"
const HANGED: String = " / SAINT-POL HANGS A KNIGHT WHO KEPT SOMETHING BACK."
const HEAVY: String = "(THE LAMP IS VERY HEAVY.)"
const REVISIT_OBJ: String = "REVISIT THE PEDESTAL AND COLUMN."
const PEDESTAL_CARD: String = "AN EMPTY PEDESTAL / THE BRONZE HERCULES IS GONE. THROWN DOWN, AND MELTED FOR COIN, THEY SAY"
const COLUMN_CARD: String = "THE CARVED COLUMN / SHIPS, LADDERS, LITTLE MEN CLIMBING. NOW EVERYONE SAYS THEY KNEW WHAT IT MEANT"
const SACKS_CARD: String = "SACKS FOR THE SHIPS / BARK AT OR CATCH A RUNNER. TAKE THE SACK TO THE PILE OR A POST. SLOWLY, MOUTH FULL."
const ASH_OBJ: String = "GATHER TREASURE IN THE ASHES."
const LOST_LINE: String = "(FROM THE DECK OF A SHIP, WAVING) EVERYONE PAYS, SIGNOR VILLANO. SOME PAY ME."
const KEPT_OATH: String = "MOST REACHED THE PILE. WE KEPT OUR OATH."
const ONLY_SACKS: String = "MOST OF THE SACKS, BROTHER. I'M ONLY COUNTING SACKS."
const UNDER_CLOAK: String = "(ONE LAMP STAYS UNDER THE CLOAK.)"
const PILE_OBJ: String = "GO TO THE COMMON PILE."
const PILE_CARD: String = "THE PILE / GOLD FOR THE RICH. COARSE SILVER FOR POOR KNIGHTS."
const HORSES: String = "THE FOUR BRONZE HORSES GO TO VENICE, ON OUR SHIPS."
const KINGS: String = "THE FOUR RED KINGS TOO. SAN MARCO HAS A CORNER FOR THEM."
const TOO_BIG: String = "(TOO BIG FOR A SACK.)"
const PROFESSOR: String = "HORSES AND EMPERORS, STILL AT SAN MARCO. NOTHING WENT BACK."
const CLERK: String = "A CLERK GOT A KNIGHT'S SHARE. SAINT-POL SAID SO. I DID NOT ARGUE."
const DIVIDED: String = "THEY DIVIDED THE HOUSES WHILE WE WERE AT THE WALLS."
const MEMORY: String = "THERE WAS GOLD, AND THEN THERE WAS SILVER, AND THEN THERE WAS ME."
const LOADING: String = "JERUSALEM / LOADING..."
const DEMAND: String = "SIGNOR VILLANO. YOU KNOW THE TOLL."
## What the TS said here and the scene no longer does (cut or moved into play).
const GONE: Array[String] = [
	"THE BURNED QUARTER / ON THE WAY TO THE PILE. THE LOOTERS HAVE BEEN THROUGH IT ALL NIGHT, AND DROPPED HALF OF WHAT THEY TOOK.",
	"THE BOOTY IS GATHERED IN THAT ABBEY, UNDER GUARD. WE SWORE TO BRING IN EVERYTHING, BROTHER: THE TREASURES AND THE LAMPS IN THE ASHES TOO.",
	"NOT EVERYONE SWORE AS LOUD AS WE DID. JACK IS OUT THERE WITH A SACK, AND HE HAS FRIENDS. ONE OF THEM STILL WEARS A CROWN.",
	"(FROM THE ASHES, UNDER A DIFFERENT CROWN) SIGNOR VILLANO. YOU KNOW THE TOLL. EVEN NOW.",
	"AND WATCH THE STREETS TO THE QUAY. THEY RUN FOR THE SHIPS WITH SACKS, AND A SACK ON A SHIP IS A SACK NOBODY SHARES. BRING THEM TO THE PILE, OR TO ONE OF OUR POSTS.",
	"I WILL WAIT AT THE PILE. A CLERK HAS TO STAND IN LINE FOR HIS SHARE.",
	"THE GOLD WENT TO LI RIKE HOMME. LI POVRE CHEVALIER GOT THE SILVER.",
	" / THE PASTEL CITY NEVER LOADS",
	"(TOO BIG FOR A SACK. THEY NEED A SHIP. THEY HAVE ONE.)",
]


## The crowned Bagnaskiz of the ash errand (the errand's sixth foe), or null.
func _pug(scene: StoryScene) -> Actor:
	return scene.actors.get("errand79-5")


func _toll(scene: StoryScene) -> Toll.TollState:
	var a: Actor = _pug(scene)
	return a.foe.toll if a != null and a.foe != null else null


## The SackRace the errand's walk runs (its doneWhen is the race's bound method).
func _race(w: WalkStep) -> SackRace:
	return (w._def["doneWhen"] as Callable).get_object() as SackRace


## 7.9 from the burned quarter on: the real script's first step (the city, the woman, Aleaume), then everything from the stage change
## after the pedestal's walk; the lamp's answer as `lamp` in the flags (the cases the ask would have set).
func _ash_scene(r: Run, state: Dictionary, lamp: String = "declared", w: float = 216.0, h: float = 400.0) -> LogScene:
	var chapter: CampaignTypes.ChapterDef = Chapters.CHAPTERS[6]
	var sub: CampaignTypes.SubLevelDef = chapter.sub_levels[8]
	check_eq(sub.id, "7.9", "the sub-level")
	var all: Array[Step] = sub.script_fn.call()
	var from: int = -1
	for k: int in all.size():
		if all[k] is WalkStep and str((all[k] as WalkStep)._def.get("objective")) == REVISIT_OBJ:
			from = k + 1
	check(from > 1, "the pedestal's walk is in the script")
	var picked: Array[Step] = [all[0]]
	for k: int in range(from, all.size()):
		picked.append(all[k])
	var mine: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new(sub.id, sub.title, sub.happens, sub.source,
		func() -> Array[Step]: return picked)
	var st: Dictionary = state if not state.is_empty() else CampaignRules.new_campaign()
	(st["flags"] as Dictionary)["lamp"] = lamp
	r.scene = LogScene.new(r.game, st, chapter, mine, Hooks.new())
	r.scene.resize(w, h)
	r.scene.enter()
	r.game.input.override = SvInput.Override.new(0.0, 0.0)
	r.pilot_on = Autopilot.new(Autopilot.PilotPolicy.new("first", 0.7, "knight", 1.0))
	r.scene.pilot = r.pilot_on
	return r.scene


## 7.9's tail: the real script's first step (a stage), then everything from the memory of the division on (the hold, the glitch, the
## loading card, the flash), Supervillained at `sv`.
func _tail_scene(r: Run, sv: float) -> LogScene:
	var chapter: CampaignTypes.ChapterDef = Chapters.CHAPTERS[6]
	var sub: CampaignTypes.SubLevelDef = chapter.sub_levels[8]
	var all: Array[Step] = sub.script_fn.call()
	var from: int = -1
	for k: int in all.size():
		if all[k] is DialogueSteps.SayStep and str(all[k].get("_text")) == MEMORY:
			from = k + 1
	check(from > 1, "the memory is in the script")
	var picked: Array[Step] = [all[0]]
	for k: int in range(from, all.size()):
		picked.append(all[k])
	var mine: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new(sub.id, sub.title, sub.happens, sub.source,
		func() -> Array[Step]: return picked)
	var st: Dictionary = CampaignRules.new_campaign()
	(st["meters"] as Dictionary)["supervillained"] = sv
	r.scene = LogScene.new(r.game, st, chapter, mine, Hooks.new())
	r.scene.resize(216.0, 400.0)
	r.scene.enter()
	r.game.input.override = SvInput.Override.new(0.0, 0.0)
	r.pilot_on = Autopilot.new(Autopilot.PilotPolicy.new("first", 0.7, "knight", 1.0))
	r.scene.pilot = r.pilot_on
	return r.scene


## Ends the race as if `declared` sacks reached a post and `lost` got away (every run started, nothing left running or lying).
func _settle_race(scene: StoryScene, w: WalkStep, declared: float, lost: float) -> void:
	var race: SackRace = _race(w)
	race.clear(scene)
	race._s.sacks.clear()
	race._s.started = Config.STORY.SACKS.RUNS
	race._s.declared = declared
	race._s.lost = lost


## Routs every looter still standing (the fight's own landing of a routing blow): the errand's walk ends only with all of them gone.
func _rout_all(scene: StoryScene, w: WalkStep) -> void:
	for a: Actor in w._combat.foes:
		if a.foe != null and not a.foe.routed:
			a.foe.routed = true
			w._combat._land(scene, a, "routed")


## Picks up what lies (nearest first) until the quota is met: the things counted for him.
func _gather(r: Run, w: WalkStep) -> void:
	for k: int in 40:
		if _walk(r.scene) != w or w.w.collected >= w._need:
			return
		var best: SvProjection.Vec2 = null
		var p: Zampano = r.scene.player
		for q: SvProjection.Vec2 in _coins(w):
			if best == null or JsMath.hypot(q.x - p.gx, q.y - p.gy) < JsMath.hypot(best.x - p.gx, best.y - p.gy):
				best = q
		if best == null:
			return
		_put(r, best.x, best.y, 3)


## Waits out the toll's first countdown far from the pug, then looks for somewhere to stand where he sets off at once for a store
## by his spot (test_winter.gd's `_stage_toll61`, for the crowned pug of 7.9). Whether one was found (the toll has started).
func _stage_toll(r: Run, w: WalkStep, safe: SvProjection.Vec2) -> bool:
	for k: int in int(Config.COMBAT.TOLL.FIRST / DT) + 20:
		_stand(r)
		_step(r)
	var map: GameMap = r.scene.world.map
	var pug_at: SvProjection.Vec2 = SvProjection.Vec2.new(_pug(r.scene).gx, _pug(r.scene).gy)
	var spare: Array[SvProjection.Vec2] = w._toll_spare()
	var view: Depth.Rect = r.scene.world.camera.view_rect()
	for q: SvProjection.Vec2 in spare:
		if JsMath.hypot(q.x - pug_at.x, q.y - pug_at.y) > Config.COMBAT.TOLL.REACH:
			continue
		for radius: float in [3.0, 3.6, 4.2]:
			for a: int in 16:
				var ang: float = a * PI / 8.0
				var x: float = q.x + JsMath.cos(ang) * radius
				var y: float = q.y + JsMath.sin(ang) * radius
				var d: float = JsMath.hypot(x - pug_at.x, y - pug_at.y)
				if d < Config.COMBAT.TOLL.MIN + 0.3 or d > Config.COMBAT.TOLL.RANGE - 0.2 or not map.is_walkable(floori(x), floori(y)):
					continue
				if map.circle_blocked(x, y, 0.4):
					continue
				var s: SvProjection.Vec2 = SvProjection.grid_to_screen(x, y)
				var there: Depth.Rect = Depth.Rect.new(s.x - view.w / 2.0, s.y - view.h / 2.0, view.w, view.h)
				if Toll.toll_target(map, pug_at, SvProjection.Vec2.new(x, y), Toll.stores_in_view(spare, there)) == null:
					continue
				_put(r, x, y, 1)
				for k: int in 30:
					if _toll(r.scene).phase != "ready":
						return true
					_step(r)
				_put(r, safe.x, safe.y, 60)
				pug_at = SvProjection.Vec2.new(_pug(r.scene).gx, _pug(r.scene).gy)
	return false


## The ticks (test steps) of the lines said that hold SIGNOR VILLANO, in order: [text, tick].
func _villano(scene: LogScene) -> Array:
	var out: Array = []
	for e: Array in scene.said:
		if str(e[0]).contains("SIGNOR VILLANO"):
			out.append([str(e[0]), int(e[4])])
	return out


# ------------------------------------------------------------------ the lamp

## The whole scene by the autopilot, both answers (Supervillained 90: no hold): the beats in order, the cut lines gone, each line's speaker,
## the lamp's card heard although it ends its walk, the effects of each answer once.
func test_7_9_the_run_in_order_on_both_lamp_answers_with_the_cut_lines_gone() -> void:
	if _skip():
		return
	for pick: int in [0, 1]:
		var r: Run = _begin()
		var scene: LogScene = _scene_as(r, 9, _lamp_state(false, 90.0))
		# The lamps lying on the pile as its card is read (the pile's own, and the declared one laid there).
		var on_pile: Array[int] = []
		var done: bool = _drive(r, func() -> bool:
			var cur: Step = _inner(scene)
			if on_pile.is_empty() and cur is CardSteps.CardStep and str(cur.get("_big")) == "THE PILE":
				var p: SvProjection.Vec2 = scene.marker("0")
				var n: int = 0
				for e: Entity in scene.world.entities:
					if e is PropEntity and (e as PropEntity).kind == "lamp" and JsMath.hypot(e.gx - p.x, e.gy - p.y) < 1.2:
						n += 1
				on_pile.append(n)
			return _finished(r), 90000, [pick])
		check(done, "7.9 finishes (%d)" % pick)
		var got: Array[String] = _beats(scene)
		var wants: Array[String] = [LAMP_OBJ, LAMP_CARD, SWORE]
		if pick == 0:
			wants.append(DECLARED_REPLY)
		else:
			wants.append_array([HANGED, HEAVY])
		wants.append_array([REVISIT_OBJ, SACKS_CARD, ASH_OBJ])
		if pick == 1:
			wants.append(UNDER_CLOAK)
		wants.append_array([PILE_OBJ, PILE_CARD, HORSES, KINGS, TOO_BIG, PROFESSOR, CLERK, DIVIDED, MEMORY, LOADING])
		check(_in_order(got, wants), "%d: the beats in order: %s" % [pick, str(got)])
		for g: String in GONE:
			check(not got.has(g), "%d: cut: %s" % [pick, g])
		if pick == 0:
			check(not got.has(HANGED) and not got.has(HEAVY) and not got.has(UNDER_CLOAK), "declared: no hanged knight, no weight, no cloak")
		else:
			check(not got.has(DECLARED_REPLY), "kept: no reply about the pile")
		# The pedestal and the column: both cards heard, whichever came last.
		check(got.has(PEDESTAL_CARD) and got.has(COLUMN_CARD), "%d: the pedestal's and the column's cards are both heard" % pick)
		check_eq(_count_of(got, LAMP_CARD), 1, "the lamp's card once")
		check_eq(on_pile, [2] if pick == 0 else [1], "%d: declared, the lamp lies on the pile with the church's own; kept, only the church's" % pick)
		# Speakers.
		check_eq(str(r.speakers.get(DECLARED_REPLY if pick == 0 else HEAVY)), "confusione" if pick == 0 else "zampano", "the answer's speaker")
		check_eq(str(r.speakers.get(HORSES)), "venetian", "the horses: the Venetian")
		check_eq(str(r.speakers.get(CLERK)), "confusione", "the clerk's share: Aleaume")
		check_eq(str(r.speakers.get(TOO_BIG)), "zampano", "TOO BIG FOR A SACK: Zampano")
		# The effects: the answer's once, the pedestal's +4, the column flag, the pile's 2 coins, the memory once.
		check_eq(str(_flag(scene, "lamp")), "declared" if pick == 0 else "kept", "the lamp flag")
		check(bool(_flag(scene, "columnAgain")), "columnAgain")
		check(((scene.state["book"] as Dictionary)["marvels"] as Array).has("AN EMPTY PEDESTAL"), "the pedestal in the Book")
		check_eq(_count_of(_remembered_texts(scene), MEMORY), 1, "the memory once")
		var values: Array = (scene.state["book"] as Dictionary).get("values", [])
		check_eq(values.has("An honest share"), pick == 0, "An honest share only when declared")
		var grace_fx: float = 0.0
		var coin_fx: float = 0.0
		for fx: Dictionary in scene.applied:
			grace_fx += float(fx.get("grace", 0.0))
			coin_fx += float(fx.get("coins", 0.0))
		check(grace_fx == 6.0 or grace_fx == 8.0 if pick == 0 else grace_fx == -8.0 or grace_fx == -6.0,
			"%d: the answer's Grace once (and the race's +2 if kept): %s" % [pick, str(grace_fx)])
		check(coin_fx >= (2.0 if pick == 0 else 5.0), "%d: the pile's 2 coins (and the 3 of the kept lamp): %s" % [pick, str(coin_fx)])
		_end(r)


## The lamp's owner is on the view before the choice (the woman of 7.4 to 7.8, in her courtyard at 7.4's spot, the door drawn), in three
## views; she watches him while he holds it and turns back into the courtyard once he has chosen, either way.
func test_7_9_the_woman_of_the_courtyard_is_seen_before_the_choice_and_turns_away_after_it() -> void:
	if _skip():
		return
	for pick: int in [0, 1]:
		var r: Run = _begin()
		var scene: LogScene = _scene_as(r, 9, _lamp_state(false, 90.0))
		var asked: bool = _drive(r, func() -> bool:
			var cur: Step = _inner(scene)
			return cur is DialogueSteps.AskStep, 6000, [])
		check(asked, "the question comes")
		var woman: Actor = scene.actor("woman")
		check(woman != null, "the woman is there")
		if woman == null:
			_end(r)
			continue
		check_eq(woman.who, "householdWoman", "the household's woman (7.4, 7.5, 7.8)")
		check(JsMath.hypot(woman.gx - 41.1, woman.gy - 49.4) < 0.05, "at 7.4's spot in the courtyard")
		check(_carried(scene) == "A LAMP", "he holds the lamp as he is asked")
		var door: bool = false
		for e: Entity in scene.world.entities:
			if e is PropEntity and (e as PropEntity).kind == "exitLandmark":
				var gate: SvProjection.Vec2 = scene.marker(Ch7.DOORWAY)
				if JsMath.hypot(e.gx - gate.x, e.gy - gate.y) < 1.0:
					door = true
		check(door, "her gate is drawn at Niketas's doorway")
		for v: Array in VIEWS:
			scene.resize(float(v[0]), float(v[1]))
			scene.world.snap_camera()
			check(_in_view(scene, woman.gx, woman.gy), "%dx%d: she is on the view as he is asked" % [int(v[0]), int(v[1])])
			check(_in_view(scene, scene.player.gx, scene.player.gy), "%dx%d: and so is he" % [int(v[0]), int(v[1])])
		scene.resize(216.0, 400.0)
		check_eq(str(woman.behavior.get("face")), "player", "she watches him")
		var turned: bool = _drive(r, func() -> bool: return str(woman.behavior.get("face")) == "NW", 3000, [pick])
		check(turned, "%d: she turns back into the courtyard once he has chosen" % pick)
		check(_flag(scene, "lamp") != null, "after the choice")
		_end(r)


## The lamp's card is heard though the pickup ends its walk, and both of the next walk's cards whichever of the two comes last.
func test_7_9_every_card_is_heard_when_its_pickup_ends_the_walk() -> void:
	if _skip():
		return
	for order: Array in [[Ch7.HERCULES, Ch7.COLUMN], [Ch7.COLUMN, Ch7.HERCULES]]:
		var r: Run = _begin()
		var scene: LogScene = _scene_as(r, 9, _lamp_state(false, 90.0))
		var w: WalkStep = _to_walk(r, LAMP_OBJ, 3000, [])
		check(w != null, "the lamp's walk")
		# Walked into, as a player does (a teleport takes the pickup in another order of the update).
		var lamp_at: SvProjection.Vec2 = Ch7.LAMP_STREET["lamp"]
		for k: int in 900:
			if _walk(scene) != w:
				break
			_steer(r, lamp_at.x, lamp_at.y, 0.6)
			_step(r)
		_stand(r)
		check(_tap_to_walk(r, 900) or _inner(scene) is DialogueSteps.AskStep, "on to the question")
		check(_has_shown(scene, "DROPPED AS THEY FLED. STILL WARM."), "the lamp's card was shown")
		r.scene.pilot = r.pilot_on
		var w2: WalkStep = _to_walk(r, REVISIT_OBJ, 6000, [0])
		check(w2 != null, "the pedestal's walk")
		for m: String in order:
			var at: SvProjection.Vec2 = scene.marker(m)
			_put(r, at.x, at.y, 2)
			_tap_to_walk(r, 400)
		for k: int in 600:
			if _walk(scene) != w2:
				break
			if k % 12 == 6:
				r.game.input.push_tap(100.0, 100.0)
			_step(r)
		check(_walk(scene) != w2, "the walk ends")
		check(_has_shown(scene, "THE BRONZE HERCULES IS GONE"), "%s last: the pedestal's card heard" % order[1])
		check(_has_shown(scene, "NOW EVERYONE SAYS THEY KNEW"), "%s last: the column's card heard" % order[1])
		check(bool(_flag(scene, "columnAgain")), "columnAgain")
		_end(r)


# ------------------------------------------------------------------ the ash errand and the crowned toll

## The population: 16 things (the literal's 13 lines: the three lamps by his spot are both placed and scattered), 12 to find, the
## toll's spare supply 4; three church lamps within his reach; every thing on walkable, reachable, free ground and an eligible store; the
## household lamp and the sacks are never pickups (the lamp is a label over him, a sack a prop).
func test_7_9_the_ash_errand_keeps_16_things_12_to_find_and_only_ash_things_are_tolled() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _ash_scene(r, _lamp_state(), "declared")
	var w: WalkStep = _to_walk(r, ASH_OBJ, 3000, [])
	check(w != null, "the ash walk begins")
	if w == null:
		_end(r)
		return
	check_eq(_coins(w).size(), 16, "16 things lie")
	check_eq(w._need, 12.0, "12 to find")
	check_eq(Toll.spare_for(16.0, 12.0, 0.0), 4.0, "the spare supply is four")
	check_eq(str(w._def["counter"]), "FOR THE PILE", "the counter")
	check_eq(_carried(scene), "A LAMP", "declared: he carries the household lamp into the burned quarter")
	var pug: Actor = _pug(scene)
	check(pug != null and pug.foe != null and pug.foe.toll != null, "the crowned Bagnaskiz takes the toll")
	check_eq(pug.who if pug != null else "", "bagnaskizEmperor", "crowned")
	var map: GameMap = scene.world.map
	var reach: PackedInt32Array = map.bfs(floori(scene.player.gx), floori(scene.player.gy))
	var yard: int = 0
	for e: WalkStep.PickupEntity in w._pickups:
		check(WalkStep._tollable(e.def), "%s is an eligible store" % str(e.def.get("label")))
		check(["AN ENAMEL OF THE ARCHANGEL", "A SILVER PATEN", "A RELIQUARY OF THE CROSS", "A BOLT OF SAMITE", "A CHURCH LAMP"].has(str(e.def.get("label"))),
			"an ash thing: %s" % str(e.def.get("label")))
		check(not str(e.def.get("label")).contains("NIKETAS"), "the household lamp is not a store")
		check(str(e.def.get("sprite")) != "sack", "no sack is a store")
		var i: int = floori(e.gx)
		var j: int = floori(e.gy)
		check(map.is_walkable(i, j) and map.prop_at(i, j) == null and reach[map.index(i, j)] >= 0,
			"(%.1f, %.1f) lies on free ground he can reach" % [e.gx, e.gy])
		if JsMath.hypot(e.gx - pug.gx, e.gy - pug.gy) <= Config.COMBAT.TOLL.REACH:
			yard += 1
	check_eq(yard, 3, "three church lamps within his reach")
	# The household lamp over his head: wherever he stands, the toll's stores are the ash things only.
	var spare: Array[SvProjection.Vec2] = w._toll_spare()
	check_eq(spare.size(), 16, "the toll may go for any of the 16 ash things, nothing else")
	for q: SvProjection.Vec2 in spare:
		check(JsMath.hypot(q.x - scene.player.gx, q.y - scene.player.gy) > 0.5, "never the lamp he carries")
	_end(r)


## The crowned Bagnaskiz's presence: EVEN NOW, SIGNOR VILLANO. over him once, the first time he is on the view, before any toll; then the
## full demand only with a real toll, never within TAUNT_GAP of it; on the narrowest upright view and sideways.
func test_7_9_the_taunt_comes_once_before_the_pursuit_and_the_demand_only_with_a_real_toll() -> void:
	if _skip():
		return
	for v: Array in VIEWS:
		var r: Run = _begin()
		var scene: LogScene = _ash_scene(r, _lamp_state(), "declared", float(v[0]), float(v[1]))
		var w: WalkStep = _to_walk(r, ASH_OBJ, 3000, [])
		check(w != null, "the ash walk begins")
		if w == null:
			_end(r)
			continue
		var label: String = "%dx%d" % [int(v[0]), int(v[1])]
		var pug: Actor = _pug(scene)
		_stand(r)
		for k: int in 10:
			_step(r)
		check(not _said(scene).has(Ch7.TAUNT) or _in_view(scene, pug.gx, pug.gy), "%s: no taunt while he is off the view" % label)
		# Up the avenue towards him, at a walk, until the toll starts or a while has passed.
		var taunt_tick: int = -1
		var phase_at_taunt: String = ""
		var t_at_taunt: float = -1.0
		for k: int in 900:
			if taunt_tick < 0 and _said(scene).has(Ch7.TAUNT):
				taunt_tick = r.steps
				phase_at_taunt = _toll(scene).phase
				t_at_taunt = _toll(scene).t
			if _toll(scene).phase != "ready":
				break
			if JsMath.hypot(pug.gx - scene.player.gx, pug.gy - scene.player.gy) > 4.0:
				_steer(r, pug.gx, pug.gy, 0.6)
			else:
				_stand(r)
			_step(r)
		check(taunt_tick >= 0, "%s: the taunt is said" % label)
		check_eq(_count_of(_said(scene), Ch7.TAUNT), 1, "%s: once" % label)
		check_eq(phase_at_taunt, "ready", "%s: before any toll of his" % label)
		check(t_at_taunt >= Ch7.TAUNT_GAP - 2.0 * DT, "%s: his toll then waits %.2f s at least (%.2f)" % [label, Ch7.TAUNT_GAP, t_at_taunt])
		for e: Array in scene.said:
			if str(e[0]) == Ch7.TAUNT:
				check_eq(str(e[3]), Config.C.violet, "%s: in the toll's colour" % label)
				check(JsMath.hypot(float(e[1]) - pug.gx, float(e[2]) - pug.gy) < 2.0, "%s: over him" % label)
		# The demand, if a toll started: once per toll, and never within the gap of the taunt.
		for k: int in 600:
			if _toll(scene).phase != "ready":
				break
			_stand(r)
			_step(r)
		var lines: Array = _villano(scene)
		check(lines.size() >= 1 and str(lines[0][0]) == Ch7.TAUNT, "%s: the taunt is the first SIGNOR VILLANO: %s" % [label, str(lines)])
		for k: int in range(1, lines.size()):
			check(str(lines[k][0]) != Ch7.TAUNT, "%s: never a second taunt" % label)
			check(int(lines[k][1]) - int(lines[k - 1][1]) >= int(Ch7.TAUNT_GAP / DT) - 2,
				"%s: %s comes %.2f s after %s" % [label, lines[k][0], (int(lines[k][1]) - int(lines[k - 1][1])) * DT, lines[k - 1][0]])
		if _toll(scene).phase != "ready":
			check(_said(scene).has(DEMAND), "%s: a real toll says the full demand" % label)
		check(not Ch7.TAUNT.contains("TOLL"), "the taunt leaves the demand to the toll")
		_end(r)


## A toll that starts before he is on the view (or at once) is the only SIGNOR VILLANO: no taunt then or later.
func test_7_9_a_toll_that_starts_first_is_never_doubled_by_the_taunt() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _ash_scene(r, _lamp_state(), "declared")
	var w: WalkStep = _to_walk(r, ASH_OBJ, 3000, [])
	if w == null:
		_end(r)
		return
	# The toll's first wait run out far from him, then straight onto a spot where he sets off at once.
	var started: bool = _stage_toll(r, w, SvProjection.Vec2.new(8.5, 40.5))
	check(started, "a toll starts")
	for k: int in 240:
		_stand(r)
		_step(r)
	var lines: Array = _villano(scene)
	if _count_of(_said(scene), Ch7.TAUNT) == 0:
		check(lines.size() >= 1 and str(lines[0][0]) == DEMAND, "the demand alone: %s" % str(lines))
		check(bool(w.w.data.get("taunted", false)), "and the taunt is spent")
	else:
		# The taunt came on the view first (a wide view): the toll then waited the gap.
		check(int(lines[1][1]) - int(lines[0][1]) >= int(Ch7.TAUNT_GAP / DT) - 2 if lines.size() > 1 else true, "the gap: %s" % str(lines))
	for k: int in 600:
		_stand(r)
		_step(r)
	check(_count_of(_said(scene), Ch7.TAUNT) <= 1, "never twice")
	_end(r)
	# The rule itself on the real scene: with a toll of his under way when he comes on the view, no taunt, then or later; with none, the
	# taunt and the gap.
	var q: Run = _begin()
	var s2: LogScene = _ash_scene(q, _lamp_state(), "declared")
	var w2: WalkStep = _to_walk(q, ASH_OBJ, 3000, [])
	if w2 == null:
		_end(q)
		return
	var pug: Actor = _pug(s2)
	_put(q, pug.gx - 3.0, pug.gy + 1.0, 1)
	s2.world.snap_camera()
	check(_in_view(s2, pug.gx, pug.gy), "he is on the view")
	_toll(s2).phase = "go"
	Ch7._crowned_taunt(s2, w2.w)
	check(not _said(s2).has(Ch7.TAUNT), "a toll under way: no taunt")
	check(bool(w2.w.data.get("taunted", false)), "and it is spent")
	_toll(s2).phase = "ready"
	Ch7._crowned_taunt(s2, w2.w)
	check(not _said(s2).has(Ch7.TAUNT), "not later either")
	w2.w.data["taunted"] = false
	_toll(s2).t = 0.0
	Ch7._crowned_taunt(s2, w2.w)
	check_eq(_count_of(_said(s2), Ch7.TAUNT), 1, "no toll under way: the taunt")
	check(_toll(s2).t >= Ch7.TAUNT_GAP, "and his toll waits the gap")
	_end(q)


## Normal theft and prevented theft: a bark stops a toll (A DIFFERENT CROWN, THEN.; nothing lost), a toll allowed to run takes one
## spare store (THE USUAL APOLOGY.; not counted for him, the notice once), two at most; the quota stays within reach (the safe surplus)
## and the purse is untouched; the walk is done from what is left.
func test_7_9_the_toll_stopped_by_a_bark_taken_twice_at_most_and_the_quota_always_within_reach() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _ash_scene(r, _lamp_state(), "kept")
	var w: WalkStep = _to_walk(r, ASH_OBJ, 3000, [])
	if w == null:
		_end(r)
		return
	var safe: SvProjection.Vec2 = SvProjection.Vec2.new(8.5, 40.5)
	var coins: float = float(scene.state["coins"])
	# 1. prevented: a bark stops it.
	check(_stage_toll(r, w, safe), "a toll starts")
	var bait: SvProjection.Vec2 = SvProjection.Vec2.new(_toll(scene).target.x, _toll(scene).target.y)
	check(_said(scene).has(DEMAND), "the full demand with the real toll")
	var stopped: bool = false
	for k: int in 400:
		var pug: Actor = _pug(scene)
		if JsMath.hypot(pug.gx - scene.player.gx, pug.gy - scene.player.gy) > Config.COMBAT.BARK.RADIUS - 0.3:
			_steer(r, pug.gx, pug.gy)
		else:
			_stand(r)
			r.game.input.trigger("bark")
		_step(r)
		if _toll(scene).phase == "ready" and _toll(scene).t >= Config.COMBAT.TOLL.COOLDOWN - 0.5:
			stopped = true
			break
	check(stopped, "a bark stopped it")
	for k: int in int(Config.COMBAT.TRICK.LINE_GAP / DT) + 10:
		_stand(r)
		_step(r)
	check(_said(scene).has("A DIFFERENT CROWN, THEN."), "his crowned stop line")
	check_eq(w._combat.tolls_taken, 0.0, "nothing taken")
	check(w._toll_lies(bait), "the store he went for still lies")
	# 2. allowed: twice at most.
	var taken: int = 0
	for attempt: int in 4:
		if w._combat.tolls_taken >= 2.0 or _pug(scene).foe.routed:
			break
		_put(r, safe.x, safe.y, 60 * 9)
		if not _stage_toll(r, w, safe):
			break
		var before: float = w._combat.tolls_taken
		var lying: int = _coins(w).size()
		var col: float = w.w.collected
		for k: int in 900:
			_stand(r)
			_step(r)
			if w._combat.tolls_taken > before or _toll(scene).phase == "ready":
				break
		if w._combat.tolls_taken > before:
			taken += 1
			check_eq(_coins(w).size(), lying - 1, "one store lost")
			check_near(w.w.collected, col, "and nothing counted for him")
	check(taken >= 1, "at least one toll was taken (%d)" % taken)
	check(w._combat.tolls_taken <= 2.0, "never more than two")
	check(_said(scene).has("THE USUAL APOLOGY."), "THE USUAL APOLOGY.")
	check_eq(_count_of(_noticed(scene), "HE TOOK HIS TOLL. THERE ARE STILL ENOUGH TO FIND"), 1, "the notice once")
	check(float(_coins(w).size()) >= w._need - w.w.collected, "the quota is within reach: %d lie" % _coins(w).size())
	check(not Toll.toll_allowed(Toll.spare_for(float(_coins(w).size()), w._need, w.w.collected), w._combat.tolls_taken)
		or w._combat.tolls_taken < 2.0, "no third toll")
	check_near(float(scene.state["coins"]), coins, "the purse is as it was")
	# 3. the last legal pickup: the quota from what is left; the race settled, the walk is done.
	_gather(r, w)
	check(w.w.collected >= 12.0, "twelve found from what is left (%s)" % JsJson.number_text(w.w.collected))
	_settle_race(scene, w, 5.0, 3.0)
	_rout_all(scene, w)
	for k: int in 30:
		_step(r)
	check(_walk(scene) != w, "the walk is done")
	_end(r)


## No event: a route that leaves his spot alone (the north and the quay's groups: 13 things, 12 enough) meets no toll and is done.
func test_7_9_a_route_clear_of_his_spot_meets_no_toll_and_completes_the_walk() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _ash_scene(r, _lamp_state(), "declared")
	var w: WalkStep = _to_walk(r, ASH_OBJ, 3000, [])
	if w == null:
		_end(r)
		return
	var pug: Actor = _pug(scene)
	var wide: Array[SvProjection.Vec2] = []
	for q: SvProjection.Vec2 in _coins(w):
		if JsMath.hypot(q.x - pug.gx, q.y - pug.gy) > Config.COMBAT.TOLL.REACH + Config.COMBAT.TOLL.RANGE:
			wide.append(q)
	check_eq(wide.size(), 13, "13 things lie clear of his spot")
	var started: bool = false
	for q: SvProjection.Vec2 in wide:
		if w.w.collected >= 12.0:
			break
		_put(r, q.x, q.y, 3)
		if _toll(scene).phase != "ready":
			started = true
	check(not started, "no toll on that route")
	check_eq(w._combat.tolls_taken, 0.0, "none taken")
	check(not _said(scene).has(DEMAND), "no demand")
	check(w.w.collected >= 12.0, "the twelve found")
	_settle_race(scene, w, 8.0, 0.0)
	_rout_all(scene, w)
	for k: int in 30:
		_step(r)
	check(_walk(scene) != w, "the walk is done")
	_end(r)


## Retry: knocked down, he gets up where he fell with what was taken still taken and no second taunt; the scene played again (RESTART
## SCENE builds the script again) lays the same 16 things at the same places, a fresh race and one taunt again.
func test_7_9_a_retry_keeps_the_toll_s_count_and_a_new_play_starts_fresh() -> void:
	if _skip():
		return
	var spots: Array = []
	for play: int in 2:
		var r: Run = _begin()
		var scene: LogScene = _ash_scene(r, _lamp_state(), "declared")
		var w: WalkStep = _to_walk(r, ASH_OBJ, 3000, [])
		if w == null:
			_end(r)
			return
		var here: Array[String] = []
		for q: SvProjection.Vec2 in _coins(w):
			here.append("%.2f,%.2f" % [q.x, q.y])
		spots.append(here)
		check_eq(_race(w)._s.started, 0.0, "play %d: a fresh race" % play)
		check(not bool(w.w.data.get("taunted", false)), "play %d: no taunt yet" % play)
		var pug: Actor = _pug(scene)
		var said: bool = false
		for k: int in 900:
			if _said(scene).has(Ch7.TAUNT) or _toll(scene).phase != "ready":
				said = _said(scene).has(Ch7.TAUNT)
				break
			_steer(r, pug.gx, pug.gy, 0.6)
			_step(r)
		check(said, "play %d: the taunt" % play)
		if play == 0:
			w._combat.tolls_taken = 1.0
			w._on_knocked_down()
			for k: int in 120:
				_stand(r)
				_step(r)
			check_eq(_walk(scene), w, "knocked down: the same walk goes on")
			check_eq(w._combat.tolls_taken, 1.0, "what was taken stays taken")
			check_eq(_count_of(_said(scene), Ch7.TAUNT), 1, "no second taunt")
		_end(r)
	check_eq(spots[0], spots[1], "the same 16 places both plays")


# ------------------------------------------------------------------ the sacks

## Four against five declared: five keeps the oath (MOST REACHED THE PILE. WE KEPT OUR OATH., +2 Grace once), four does not (4 SACKS WENT
## TO THE SHIPS. WE SWORE. THEY DID NOT., no Grace); any sack lost brings the crowned Bagnaskiz's line from a ship, once, and none lost
## brings none; that line is his own, not a toll's.
func test_7_9_four_or_five_sacks_and_the_lost_sack_line() -> void:
	if _skip():
		return
	for c: Array in [[5.0, 3.0, "declared"], [4.0, 4.0, "declared"], [8.0, 0.0, "declared"], [5.0, 3.0, "kept"]]:
		var r: Run = _begin()
		var scene: LogScene = _ash_scene(r, _lamp_state(), c[2])
		var w: WalkStep = _to_walk(r, ASH_OBJ, 3000, [])
		if w == null:
			_end(r)
			return
		_gather(r, w)
		var grace0: float = _meter(scene, "grace")
		_settle_race(scene, w, float(c[0]), float(c[1]))
		r.scene.pilot = r.pilot_on
		var ok: bool = _drive(r, func() -> bool:
			var w2: WalkStep = _walk(scene)
			return w2 != null and str(w2._def.get("objective")) == PILE_OBJ, 3000, [])
		check(ok, "on to the pile")
		var got: Array[String] = _beats(scene)
		var label: String = "%s declared, %s lost, lamp %s" % [JsJson.number_text(float(c[0])), JsJson.number_text(float(c[1])), c[2]]
		check_eq(_count_of(got, LOST_LINE), 1 if float(c[1]) > 0.0 else 0, "%s: the line from the ship" % label)
		if float(c[1]) > 0.0:
			check_eq(str(r.speakers.get(LOST_LINE)), "emperor", "%s: said by the crowned emperor" % label)
		if float(c[0]) >= 5.0:
			check_eq(_count_of(got, KEPT_OATH), 1 if c[2] == "declared" else 0, "%s: the oath kept only if the lamp was declared" % label)
			check_eq(_count_of(got, ONLY_SACKS), 1 if c[2] == "kept" else 0, "%s: only the sacks counted with the lamp hidden" % label)
			check_near(_meter(scene, "grace") - grace0, 2.0, "%s: +2 Grace once" % label)
		else:
			check_eq(_count_of(got, "%s SACKS WENT TO THE SHIPS. WE SWORE. THEY DID NOT." % JsJson.number_text(float(c[1]))), 1,
				"%s: the count of what got away" % label)
			check_near(_meter(scene, "grace") - grace0, 0.0, "%s: no Grace" % label)
		for t: String in Errand.TOLL_LINES.values():
			check(LOST_LINE != t and not LOST_LINE.contains("YOU KNOW THE TOLL"), "the lost-sack line is not a toll line")
		_end(r)


## A sack in his mouth: the Treats of the ways out are not eaten on the way to a post (mouth full), and are without one.
func test_7_9_the_treats_lie_on_the_ways_out_and_a_full_mouth_cannot_eat_them() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _ash_scene(r, _lamp_state(), "kept")
	var w: WalkStep = _to_walk(r, ASH_OBJ, 3000, [])
	if w == null:
		_end(r)
		return
	var forage: Forage = Forage.peek(scene)
	var laid: Array[SvProjection.Vec2] = []
	for q: SvProjection.Vec2 in Ch7.ASH_ARCS:
		if _treat_at(forage, q):
			laid.append(q)
	print("METRIC 7.9 arcs: %d of %d laid, the stage holds %d treats" % [laid.size(), Ch7.ASH_ARCS.size(), forage._treats.size()])
	check(laid.size() >= 12, "most of the arc points are laid (%d)" % laid.size())
	for k: int in range(1, Ch7.ASH_ARCS.size()):
		var a: SvProjection.Vec2 = Ch7.ASH_ARCS[k - 1]
		var b: SvProjection.Vec2 = Ch7.ASH_ARCS[k]
		var hop: float = JsMath.hypot(b.x - a.x, b.y - a.y)
		check(hop <= 2.2 or hop > 8.0, "a line's hops are short (%.1f, %.1f): %.2f" % [b.x, b.y, hop])
	for q: SvProjection.Vec2 in Ch7.ASH_ARCS:
		check(q.x > 19.0 and q.x < 36.0, "(%.1f, %.1f): between the posts' street and the quay's, on the way out to the runners" % [q.x, q.y])
		for m: String in ["2", "3"]:
			var g: SvProjection.Vec2 = scene.marker(m)
			check(JsMath.hypot(q.x - g.x, q.y - g.y) > 2.0, "(%.1f, %.1f): clear of the pile's guards" % [q.x, q.y])
	# A sack in his mouth: over a Treat, nothing eaten.
	var t0: SvProjection.Vec2 = laid[0]
	var eaten0: int = _eaten(scene)
	CarrySteps.set_carried(scene, "A SACK", true)
	_put(r, t0.x, t0.y, 40)
	check(_treat_at(forage, t0), "with a sack in his mouth the Treat stays")
	check_eq(_eaten(scene), eaten0, "nothing eaten")
	CarrySteps.set_carried(scene, null)
	_put(r, t0.x + 0.05, t0.y, 120)
	check(not _treat_at(forage, t0), "with his mouth empty it is eaten")
	_end(r)


# ------------------------------------------------------------------ the hold, the loading, the end

## 89 against 90 before the hold: 89 holds him (THE DREAM HOLDS HIM, the shortfall, the flash, one trial: +10, capped at 99 in the dream),
## 90 lets him go; either way the glitch, JERUSALEM / LOADING... and the flash that ends it, and the scene is over: no walk after it.
func test_7_9_eighty_nine_holds_him_ninety_lets_him_go_and_jerusalem_never_loads() -> void:
	if _skip():
		return
	for sv: float in [89.0, 90.0]:
		var r: Run = _begin()
		var scene: LogScene = _tail_scene(r, sv)
		var done: bool = _drive(r, func() -> bool: return _finished(r), 30000, [])
		check(done, "%s: the scene finishes" % JsJson.number_text(sv))
		var got: Array[String] = _beats(scene)
		var held: String = "THE DREAM HOLDS HIM / SUPERVILLAINED 89. 1 SHORT OF 90. STAND."
		if sv == 89.0:
			check(_in_order(got, [held, "FACE THEM. DO NOT RUN", LOADING]), "89: held, one trial, then the loading: %s" % str(got))
			check(not _has_shown(scene, "NOT YET"), "one trial is enough")
			check_near(_meter(scene, "supervillained"), 99.0, "89 + 10 is capped at 99 in the dream")
		else:
			check(not _has_shown(scene, "THE DREAM HOLDS HIM"), "90: not held")
			check(not got.has("FACE THEM. DO NOT RUN"), "90: no trial")
			check_near(_meter(scene, "supervillained"), 90.0, "90: as it was")
		check_eq(got.back(), LOADING, "%s: the loading card is the last beat" % JsJson.number_text(sv))
		check(r.sounds.played.has("glitch"), "the glitch")
		var last_card: int = -1
		for k: int in scene.ran.size():
			if str(scene.ran[k][1]) == LOADING:
				last_card = k
		check(last_card >= 0, "the loading card")
		check(scene.flashes.size() >= 1 and scene.flashes.back() > 0, "the flash that ends it")
		var walks_after: int = 0
		for k: int in range(last_card, scene.ran.size()):
			if scene.ran[k][0] == "WalkStep":
				walks_after += 1
		check_eq(walks_after, 0, "Jerusalem is never a stage")
		check(not _has_shown(scene, "PASTEL"), "the cut caption")
		_end(r)


## Repeated trials: from 60, three (THE DREAM HOLDS HIM, NOT YET, NOT YET), +10 each, then he leaves at 90.
func test_7_9_the_trials_repeat_until_ninety() -> void:
	if _skip():
		return
	var r: Run = _begin()
	var scene: LogScene = _tail_scene(r, 60.0)
	check(_drive(r, func() -> bool: return _finished(r), 60000, []), "the scene finishes")
	var got: Array[String] = _beats(scene)
	check(_in_order(got, ["THE DREAM HOLDS HIM / SUPERVILLAINED 60. 30 SHORT OF 90. STAND.", "NOT YET / SUPERVILLAINED 70. 20 SHORT OF 90. STAND.",
		"NOT YET / SUPERVILLAINED 80. 10 SHORT OF 90. STAND.", LOADING]), "three trials: %s" % str(got))
	check_near(_meter(scene, "supervillained"), 90.0, "he leaves at 90")
	_end(r)


## The ending follows the oath alone: both lamp answers, with each oath.
func test_7_9_the_lamp_never_selects_the_ending() -> void:
	if _skip():
		return
	for lamp: String in ["declared", "kept"]:
		for oath: String in ["enforced", "silent", "undecided"]:
			var st: Dictionary = CampaignRules.new_campaign()
			(st["flags"] as Dictionary)["lamp"] = lamp
			(st["flags"] as Dictionary)["oath"] = oath
			check_eq(CampaignRules.ending(st), "knight" if oath == "enforced" else "alpha", "%s lamp, %s oath" % [lamp, oath])


# ------------------------------------------------------------------ fit

func test_the_new_cards_and_objectives_fit_the_view_upright_and_sideways() -> void:
	if _skip():
		return
	var cards: Array = [
		["", "SAINT-POL HANGS A KNIGHT WHO KEPT SOMETHING BACK."],
		["SACKS FOR THE SHIPS", "BARK AT OR CATCH A RUNNER. TAKE THE SACK TO THE PILE OR A POST. SLOWLY, MOUTH FULL."],
		["THE PILE", "GOLD FOR THE RICH. COARSE SILVER FOR POOR KNIGHTS."],
		["THE DREAM HOLDS HIM", "SUPERVILLAINED 89.5. 0.5 SHORT OF 90. STAND."],
		["NOT YET", "SUPERVILLAINED 79.5. 10.5 SHORT OF 90. STAND."],
		["JERUSALEM", "LOADING..."],
	]
	var r: Run = _begin()
	for v: Array in VIEWS:
		for c: Array in cards:
			var layer: CardLayer = CardLayer.new()
			layer.layout(float(v[0]), float(v[1]))
			layer.show_card(str(c[0]), str(c[1]))
			var label: String = "%dx%d %s" % [int(v[0]), int(v[1]), str(c[1])]
			var top: float = layer.big.position.y - layer.big.text_height / 2.0
			check(top >= 0.0, "%s: not over the top (%.0f)" % [label, top])
			var bottom: float = layer.small.position.y + layer.small.text_height
			check(bottom < float(v[1]), "%s: inside the view (%.0f of %.0f)" % [label, bottom, float(v[1])])
			check(bottom < layer.tap.position.y, "%s: above the TAP line (%.0f < %.0f)" % [label, bottom, layer.tap.position.y])
			layer.root.free()
	_end(r)
	for o: String in [LAMP_OBJ, REVISIT_OBJ, ASH_OBJ, PILE_OBJ]:
		var q: Run = _begin()
		var scene: LogScene = _scene_as(q, 9, _lamp_state(false, 90.0)) if o == LAMP_OBJ or o == REVISIT_OBJ else _ash_scene(q, _lamp_state(), "declared")
		var w: WalkStep = null
		if o == PILE_OBJ:
			var w0: WalkStep = _to_walk(q, ASH_OBJ, 3000, [])
			if w0 != null:
				_gather(q, w0)
				_settle_race(scene, w0, 5.0, 3.0)
			q.scene.pilot = q.pilot_on
		w = _to_walk(q, o, 30000, [0])
		check(w != null, "%s begins" % o)
		if w != null:
			for v: Array in VIEWS:
				scene.resize(float(v[0]), float(v[1]))
				for k: int in 6:
					_step(q)
				var band: float = scene.hud.text_band_bottom
				check(band < float(v[1]) * 0.45, "%dx%d: %s fits the band (%.0f)" % [int(v[0]), int(v[1]), o, band])
		_end(q)
