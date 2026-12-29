extends TestCase
## Godot-only (SV-Bowl prompt 07, the winter camp): scenes 6.1 to 6.3 as the player plays them, the real scripts on real stages with
## scripted input (the model is test_vow_and_armour.gd: the stick through `input.override`, presses through `input.trigger`, the
## autopilot where a scene is only to be got through). The numbers it prints (`METRIC ...`, `SPLIT ...`) are what the run log quotes;
## the checks do not depend on them. SV_SLOW=1 runs the whole-scene checks, SV_SPLIT=1 the autopilot's split measurement.

const SCRATCH: String = "user://test-storage/winter/"
const DT: float = 1.0 / 60.0
const CAST: Array[String] = ["zampano", "bagnaskiz", "sbrimbrulon", "jack", "watson", "confusione", "professor", "crowdA",
	"crowdB", "crowdC", "santina", "gomona", "menomale", "fulk", "pilgrim", "clerk", "marquis", "knight", "hound", "bagnaskizMarshal",
	"sbrimbrulonKnight", "zampanoKnight", "venetian", "doge", "watson"]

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


## Scene 6.`n` (1 to 3), made and entered (the campaign as `state`, or a new one); the autopilot attached.
func _scene(r: Run, n: int, state: Dictionary = {}, w: float = 216.0, h: float = 400.0, level: int = 6) -> LogScene:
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


# ------------------------------------------------------------------ 6.1

const RATIONS: String = "BRING IN BREAD, WATER AND FIREWOOD."
const TENTS: String = "TAKE RATIONS ROUND THE TENTS."
const LAST_TENT: String = "FIND ALEAUME AT THE LAST TENT."
const PIERRE_ORDER: String = "BRING IT IN BEFORE DARK. IT IS DARK EARLY NOW."
const LOADS: String = "FORTY LOADS / HALF A LOAF EACH."
const HALF_LOAF_Q: String = "(HE LOOKS AT THE HALF LOAF. THEN HE LOOKS AWAY.)"
const JACK_CALL: String = "DICE! THE WINNER EATS TWICE!"
const ARRAS: String = "I GAVE MINE TO A BOY FROM ARRAS."
const WINE: String = "THE RICH HAVE WINE. WE POOR KNIGHTS HAVE THIS."
const BACK_TO_BACK: String = "THEY EAT BACK TO BACK FOR WARMTH."
const MIDNIGHT: String = "YOU WILL REGRET THIS AT ABOUT MIDNIGHT, BROTHER."
const ONE_OF_US: String = "ONE OF US!"
const HALF_LOAF_MEMORY: String = "THERE WAS HALF A LOAF, AND IT WAS NEVER ENOUGH."
const SHARE: String = "(BREAK IT IN TWO. GIVE HIM THE BIGGER HALF.)"
const DICE: String = "(GO AND PLAY DICE WITH JACK.)"
const TENT_SPOTS: Array = [[5.5, 6.5], [14.5, 6.5], [6.5, 9.5]]
const TENT_CARDS: Array[String] = [
	"A KNIGHT / \"FOR A KNIGHT. IN VENICE MY HORSE ATE BETTER.\"",
	"A SERGEANT / \"A SHIP LEFT FOR SYRIA THIS MORNING. THEY SWORE TO STAY WITH US.\"",
	"A PILGRIM / \"BABYLON? ALEXANDRIA? WITH WHAT MONEY? WITH WHAT FOOD?\"",
]
## Aleaume's tent (marker 3) and where he sits beside him on SHARE.
const ALEAUME_AT: Array[float] = [8.5, 13.5]
const BESIDE_AT: Array[float] = [8.2, 12.85]
const SAFE_61: Array[float] = [11.5, 30.5]


func _pug61(r: Run) -> Actor:
	return r.scene.actor("errand61-0")


func _toll61(r: Run) -> Toll.TollState:
	return _pug61(r).foe.toll


## Drives to the rations' walk, the controls handed over.
func _at_rations(r: Run) -> WalkStep:
	return _to_walk(r, RATIONS, 14000, [])


## Waits out the toll's first countdown far from the pug, then looks for somewhere to stand where he sets off at once for a store in
## his yard (as test_zara's `_stage_toll`, for the pug of 6.1). Whether one was found (the toll has started, he stands there).
func _stage_toll61(r: Run, w: WalkStep) -> bool:
	for k: int in int(Config.COMBAT.TOLL.FIRST / DT) + 20:
		_stand(r)
		_step(r)
	var map: GameMap = r.scene.world.map
	var pug_at: SvProjection.Vec2 = SvProjection.Vec2.new(_pug61(r).gx, _pug61(r).gy)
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
					if _toll61(r).phase != "ready":
						return true
					_step(r)
				_put(r, SAFE_61[0], SAFE_61[1], 60)
				pug_at = SvProjection.Vec2.new(_pug61(r).gx, _pug61(r).gy)
	return false


func test_6_1_the_errand_keeps_44_stores_40_to_find_and_two_lie_in_the_pug_s_yard() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	var w: WalkStep = _at_rations(r)
	check(w != null, "the rations' walk begins")
	check_eq(_coins(w).size(), 44, "44 stores lie")
	check_eq(float(w._def["need"]), 40.0, "40 to find")
	check_eq(str(w._def["counter"]), "SUPPLIES", "the counter")
	check((w._def["fight"] as Dictionary).has("toll"), "the pug takes his toll in this walk")
	var pug: Actor = _pug61(r)
	check(JsMath.hypot(pug.gx - 11.5, pug.gy - 14.5) < 0.01, "the pug stands at the head of the west strip")
	var yard: int = 0
	var nearest_out: float = 99.0
	for q: SvProjection.Vec2 in _coins(w):
		var d: float = JsMath.hypot(q.x - pug.gx, q.y - pug.gy)
		if d <= Config.COMBAT.TOLL.REACH:
			yard += 1
		else:
			nearest_out = minf(nearest_out, d)
	check_eq(yard, 3, "three stores in his yard: the two loaves put there and one of the scatter (the spare supply is four)")
	check(nearest_out > Config.COMBAT.TOLL.RANGE + 0.5, "the other 41 lie beyond his range (nearest %.1f)" % nearest_out)
	check_eq(Toll.spare_for(44.0, 40.0, 0.0), 4.0, "the spare supply is four")
	# Each yard store can be gone for: from at least three of eight sides, a clear stand and a clear way for him.
	var map: GameMap = scene.world.map
	var pug_at: SvProjection.Vec2 = SvProjection.Vec2.new(pug.gx, pug.gy)
	var yard_loaves: Array[SvProjection.Vec2] = Ch6._points(Ch6.YARD_LOAVES)
	for q: SvProjection.Vec2 in yard_loaves:
		var lies: bool = false
		for c: SvProjection.Vec2 in _coins(w):
			if JsMath.hypot(c.x - q.x, c.y - q.y) < 1e-6:
				lies = true
		check(lies, "the loaf at (%.1f, %.1f) lies" % [q.x, q.y])
		var sides: int = 0
		for a: int in 8:
			var ang: float = a * PI / 4.0
			var from: SvProjection.Vec2 = SvProjection.Vec2.new(q.x + JsMath.cos(ang) * 3.5, q.y + JsMath.sin(ang) * 3.5)
			if not map.is_walkable(floori(from.x), floori(from.y)):
				continue
			if Toll.toll_target(map, pug_at, from, [q] as Array[SvProjection.Vec2]) != null:
				sides += 1
		check(sides >= 3, "the yard store (%.1f, %.1f) can be gone for from %d of 8 sides" % [q.x, q.y, sides])
	# The safe line and the cluster: the treats the scene reserves, most of them laid.
	var forage: Forage = Forage.peek(scene)
	var laid: int = 0
	var cluster: int = 0
	for q: SvProjection.Vec2 in Ch6.RATION_ARCS:
		if _treat_at(forage, q):
			laid += 1
			if JsMath.hypot(q.x - 39.5, q.y - 20.5) < 4.5:
				cluster += 1
			else:
				check(JsMath.hypot(q.x - pug.gx, q.y - pug.gy) > Config.COMBAT.TOLL.RANGE, "the safe line's point (%.1f, %.1f) is outside his range" % [q.x, q.y])
	print("METRIC 6.1 arcs: %d of %d laid (%d by the hound), the stage holds %d treats" % [laid, Ch6.RATION_ARCS.size(), cluster, forage._treats.size()])
	check(laid >= 12, "at least twelve of the sixteen arc points are laid (%d)" % laid)
	check(cluster >= 3, "the cluster by the hound is laid (%d)" % cluster)
	_end(r)


func test_6_1_the_toll_stopped_by_a_bark_foiled_by_the_player_and_taken_twice_at_most() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	var w: WalkStep = _at_rations(r)
	if w == null:
		_end(r)
		return
	var coins: float = float(scene.state["coins"])
	# 1. a bark stops it.
	check(_stage_toll61(r, w), "a place with a store to be gone for")
	var bait: SvProjection.Vec2 = SvProjection.Vec2.new(_toll61(r).target.x, _toll61(r).target.y)
	check_eq(_toll61(r).phase, "go", "he trots to it")
	check(_said(scene).has(Errand.TOLL_LINES["go"]), "his demand is said: %s" % Errand.TOLL_LINES["go"])
	var stopped: bool = false
	for k: int in 400:
		var pug: Actor = _pug61(r)
		if JsMath.hypot(pug.gx - scene.player.gx, pug.gy - scene.player.gy) > Config.COMBAT.BARK.RADIUS - 0.3:
			_steer(r, pug.gx, pug.gy)
		else:
			_stand(r)
			r.game.input.trigger("bark")
		_step(r)
		if _toll61(r).phase == "ready" and _toll61(r).t >= Config.COMBAT.TOLL.COOLDOWN - 0.5:
			stopped = true
			break
	check(stopped, "a bark stopped it")
	check_eq(w._combat.tolls_taken, 0.0, "no toll taken")
	check(w._toll_lies(bait), "the store he was gone for still lies: nothing lost")
	# 2. the player first: run to it.
	_put(r, SAFE_61[0], SAFE_61[1], 60 * 9)
	check(_stage_toll61(r, w), "a second toll starts")
	var lying1: int = _coins(w).size()
	var col1: float = w.w.collected
	var target: SvProjection.Vec2 = SvProjection.Vec2.new(_toll61(r).target.x, _toll61(r).target.y)
	var first: bool = false
	for k: int in 400:
		_steer(r, target.x, target.y)
		_step(r)
		if _toll61(r).phase == "ready":
			first = true
			break
	check(first, "he is beaten to it: the toll ends")
	check_eq(w._combat.tolls_taken, 0.0, "no toll taken")
	check(w.w.collected >= col1 + 1.0, "the store is his, counted")
	check(not w._toll_lies(target), "and no longer lying")
	check_eq(_coins(w).size(), lying1 - int(w.w.collected - col1), "fewer lying, only because they were picked up")
	# 3. allowed: the rest of the yard is taken, twice at most, and not counted for him.
	var taken_lines: int = 0
	for attempt: int in 3:
		if w._combat.tolls_taken >= 2.0:
			break
		_put(r, SAFE_61[0], SAFE_61[1], 60 * 9)
		if not _stage_toll61(r, w):
			break
		var before: float = w._combat.tolls_taken
		var lying: int = _coins(w).size()
		var col: float = w.w.collected
		for k: int in 900:
			_stand(r)
			_step(r)
			if w._combat.tolls_taken > before:
				break
		check_eq(w._combat.tolls_taken, before + 1.0, "toll %d is taken" % int(before + 1.0))
		check_eq(_coins(w).size(), lying - 1, "one store lost")
		check_near(w.w.collected, col, "and nothing counted for him")
		taken_lines += 1
	check(taken_lines >= 1, "at least one toll was taken (%d)" % taken_lines)
	check(taken_lines <= 2, "never more than two (%d)" % taken_lines)
	check(_said(scene).has(Errand.TOLL_LINES["take"]), "THE USUAL APOLOGY.")
	# 4. the arithmetic: what lies is enough, whatever was taken, and a third toll is never allowed.
	var need_left: float = 40.0 - w.w.collected
	check(float(_coins(w).size()) >= need_left, "the quota is still within reach: %d lie, %d to find" % [_coins(w).size(), int(need_left)])
	check(not Toll.toll_allowed(Toll.spare_for(float(_coins(w).size()), 40.0, w.w.collected), 2.0), "no third toll")
	check_near(float(scene.state["coins"]), coins, "the purse is as it was")
	# 5. the last legal pickup completes the walk from what is left.
	var got: int = 0
	for q: SvProjection.Vec2 in _coins(w):
		if w.w.collected >= 40.0 or _walk(scene) != w:
			break
		_put(r, q.x, q.y, 3)
		got += 1
	check(w.w.collected >= 40.0 or _walk(scene) != w, "the quota is reached from what is left (%d picked)" % got)
	_end(r)


## The wide route: the 40 stores beyond his range, the yard left alone: the pug never starts a toll and the walk is done.
func test_6_1_a_wide_route_meets_no_toll_and_completes_the_walk() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	var w: WalkStep = _at_rations(r)
	if w == null:
		_end(r)
		return
	var pug: Actor = _pug61(r)
	var wide: Array[SvProjection.Vec2] = []
	for q: SvProjection.Vec2 in _coins(w):
		if JsMath.hypot(q.x - pug.gx, q.y - pug.gy) > Config.COMBAT.TOLL.REACH:
			wide.append(q)
	check_eq(wide.size(), 41, "41 stores outside the yard")
	for k: int in int(Config.COMBAT.TOLL.FIRST / DT) + 20:
		_stand(r)
		_step(r)
	var started: bool = false
	for q: SvProjection.Vec2 in wide:
		if _walk(scene) != w:
			break
		_put(r, q.x, q.y, 3)
		if _toll61(r).phase != "ready":
			started = true
	check(not started, "no toll started on the wide route")
	check_eq(w._combat.tolls_taken, 0.0, "none taken")
	check(w.w.collected >= 40.0 or _walk(scene) != w, "the 40 are enough: the walk is done (%d)" % int(w.w.collected))
	_end(r)


func test_6_1_the_run_opens_on_pierre_s_order_and_the_cut_lines_are_gone() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	check(_drive(r, func() -> bool: return _finished(r), 30000, [0, 0]), "6.1 finishes")
	var got: Array[String] = _beats(scene)
	check(_in_order(got, [RATIONS, LOADS, TENTS, LAST_TENT, ARRAS, WINE, HALF_LOAF_Q, BACK_TO_BACK, MIDNIGHT, HALF_LOAF_MEMORY]),
		"the errand, the tally, the tents, Aleaume, his two lines, the question, the answer and the memory, in order: %s" % str(got))
	check(_noticed(scene).has(PIERRE_ORDER), "Pierre's order is read in motion, as a notice")
	check_eq(_count_of(_noticed(scene), PIERRE_ORDER), 1, "once")
	for gone: String in ["WINTER QUARTERS / AT ZARA. NOBODY SAILS IN WINTER, AND NOBODY EATS VERY MUCH EITHER.",
			"BREAD FROM THE STORES ON THE QUAY AND THE OVENS BY THE SOUTH ROAD, LITTLE ONE. WATER FROM THE WELLS, WOOD FROM THE WOOD. BRING IT IN BEFORE DARK. IT IS DARK EARLY NOW.",
			"THE STRAY DOGS OF ZARA ARE AS HUNGRY AS THE HOST, AND THEY KNOW WHERE THE BREAD IS. THE PUG KNOWS TOO. HE IS NOT HUNGRY. HE NEVER WAS.",
			"THE TENTS. HALF A LOAF A MAN, AND THE REST FOR TOMORROW, WHICH WILL ALSO BE WINTER.",
			"(SHIVERING) I GAVE MINE TO A BOY FROM ARRAS. CLERKS ARE NOT MEANT TO BE HUNGRY. WE ARE MEANT TO BE WISE.",
			"(FROM THE FIRE) DICE! DICE! THE WINNER EATS TWICE! MAGNIFICENT!"]:
		check(not got.has(gone), "cut: " + gone.substr(0, 40))
	# The ration size is told once, on the card; the knight's tent no longer says it again.
	var size_told: int = 0
	for e: Array in scene.ran:
		if str(e[1]).contains("HALF A LOAF") and str(e[0]) != "AskStep":
			size_told += 1
	check_eq(size_told, 2, "HALF A LOAF is read on the card and in the memory only")
	_end(r)


func test_6_1_the_tents_carry_the_ration_news_and_the_last_card_is_heard_whichever_stop_is_last() -> void:
	for last: int in 3:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 1)
		var w: WalkStep = _to_walk(r, TENTS, 14000, [0, 0])
		check(w != null, "the tents' walk begins (last %d)" % last)
		if w == null:
			_end(r)
			continue
		check_eq(_carried(scene), "HALF A LOAF", "the half loaf is over his head")
		check(not CarrySteps.mouth_full(scene), "and does not fill his mouth: a treat can be eaten")
		var order: Array[int] = []
		for j: int in 3:
			if j != last:
				order.append(j)
		order.append(last)
		var heard: int = 0
		for at: int in order:
			heard += 1
			_put(r, float(TENT_SPOTS[at][0]), float(TENT_SPOTS[at][1]), 3)
			r.scene.pilot = r.pilot_on
			for s: int in 900:
				_step(r)
				if w.w.collected >= float(heard) and _walk(scene) != null:
					break
			r.scene.pilot = null
			_stand(r)
		var cards: Array[String] = []
		for e: Array in scene.ran:
			if e[0] == "CardStep":
				cards.append(str(e[1]))
		for c: String in TENT_CARDS:
			check(cards.has(c), "last %d: heard %s" % [last, c.substr(0, 30)])
		_end(r)

func _strs(a: Array) -> Array[String]:
	var out: Array[String] = []
	for s: Variant in a:
		out.append(str(s))
	return out


## Drives to the last approach's walk, the controls handed over (the pilot off, the stick still).
func _at_last_tent(r: Run) -> WalkStep:
	return _to_walk(r, LAST_TENT, 14000, [0, 0])


func test_6_1_jack_calls_on_the_approach_the_run_settles_and_nothing_lies_by_aleaume() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	var w: WalkStep = _at_last_tent(r)
	check(w != null, "the last approach begins")
	if w == null:
		_end(r)
		return
	# Nothing to eat within three tiles of Aleaume (nor of where he sits beside him).
	var forage: Forage = Forage.peek(scene)
	var lying: int = 0
	for t: Items.Treat in forage._treats:
		for q: SvProjection.Vec2 in Ch6.TENT_CLEAR:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < Ch6.TENT_CLEAR_RADIUS:
				lying += 1
	check_eq(lying, 0, "no treat within %.1f tiles of Aleaume" % Ch6.TENT_CLEAR_RADIUS)
	check_eq(_carried(scene), "HALF A LOAF", "the half loaf is still over his head")
	# Standing still, Jack's call comes once, over Jack, within a second of the walk's start.
	var said_before: int = _count_of(_said(scene), JACK_CALL)
	for k: int in 90:
		_stand(r)
		_step(r)
	check_eq(_count_of(_said(scene), JACK_CALL) - said_before, 1, "Jack calls once")
	var jack: Actor = scene.actor("jack")
	var call_at: Array = []
	for e: Array in scene.said:
		if str(e[0]) == JACK_CALL:
			call_at = e
	check(not call_at.is_empty() and JsMath.hypot(float(call_at[1]) - jack.gx, float(call_at[2]) - jack.gy) < 0.5, "over Jack at his fire")
	check(JACK_CALL.length() <= 28, "a short line, for a popup read on the move")
	for k: int in 240:
		_stand(r)
		_step(r)
	check_eq(_count_of(_said(scene), JACK_CALL), 1, "and not again")
	# He arrives: the walk ends, and the run settles before the first line: nothing said or noticed for SETTLE seconds.
	_put(r, ALEAUME_AT[0], ALEAUME_AT[1] + 0.8, 1)
	check(_drive(r, func() -> bool: return _walk(scene) != w, 60, []), "the walk ends on reaching him")
	var said_n: int = scene.said.size()
	var noticed_n: int = scene.noticed.size()
	var cur: Step = _inner(scene)
	var held: int = 0
	for k: int in int(Ch6.SETTLE / DT) - 12:
		_stand(r)
		_step(r)
		cur = _inner(scene)
		if cur != null and cur.kind != "SayStep" and not (cur is DialogueSteps.SayStep):
			held += 1
	check(held > 0, "the settle holds the scene without a line (%d steps)" % held)
	check_eq(scene.said.size(), said_n, "nothing said while it settles")
	check_eq(scene.noticed.size(), noticed_n, "nothing noticed while it settles")
	_end(r)


## The question as it shows with `sentiment`, the pick forced; the state before and after.
func _ask61(sentiment: float, pick: int, state: Dictionary = {}) -> Dictionary:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1, state)
	var out: Dictionary = {}
	check(_drive(r, func() -> bool:
		(scene.state["meters"] as Dictionary)["sentiment"] = sentiment
		var cur: Step = _inner(scene)
		return cur is DialogueSteps.AskStep and str(cur.get("_phase")) == "choosing", 20000, [0, 0]), "the question is shown")
	var ask: Step = _inner(scene)
	out["views"] = (ask.get("_views") as Array).duplicate(true)
	var names: Array[String] = ["sentiment", "standing", "grace", "supervillained"]
	var before: Dictionary = {}
	for k: String in names:
		before[k] = _meter(scene, k)
	out["carried_at_ask"] = _carried(scene)
	out["conf_at_ask"] = [scene.actor("conf").gx, scene.actor("conf").gy]
	r.scene.pilot = null
	_stand(r)
	ask.set("_forced", pick)
	for k: int in 120:
		_step(r)
		if _inner(scene) != ask:
			break
	out["still_asking"] = _inner(scene) == ask
	var after: Dictionary = {}
	for k: String in names:
		after[k] = _meter(scene, k)
	out["delta"] = {}
	for k: String in names:
		out["delta"][k] = float(after[k]) - float(before[k])
	out["noticed"] = scene.noticed.duplicate()
	out["flags"] = (scene.state["flags"] as Dictionary).duplicate()
	out["values"] = ((scene.state["book"] as Dictionary)["values"] as Array).duplicate()
	r.scene.pilot = r.pilot_on
	var left: float = 0.0
	var beside: Array = []
	for k: int in 1500:
		_step(r)
		if _finished(r):
			break
		var c: Step = _inner(scene)
		if c is DialogueSteps.SayStep and str(c.get("_text")) == MIDNIGHT:
			beside = [scene.player.gx, scene.player.gy]
	out["beside"] = beside
	out["conf_end"] = [scene.actor("conf").gx, scene.actor("conf").gy] if scene.actors.has("conf") else []
	out["carried_end"] = _carried(scene)
	out["said"] = _texts(scene)
	out["flags_end"] = (scene.state["flags"] as Dictionary).duplicate()
	out["finished"] = _finished(r)
	out["memory"] = _remembered(scene).duplicate()
	_end(r)
	return out


func test_6_1_sharing_costs_eight_sentiment_and_a_locked_try_leaves_the_choice_usable() -> void:
	var cost: float = Config.STORY.COST.SHARE
	check_eq(cost, 8.0, "the cost of sharing")
	# Exactly at the cost: open, charged once, the share's effects, the seat beside Aleaume, the two lines, the memory.
	var at: Dictionary = _ask61(cost, 0)
	var v: Dictionary = (at["views"] as Array)[0]
	check_eq(at["carried_at_ask"], "HALF A LOAF", "the half loaf is over his head as he is asked")
	check(not v.has("locked"), "at 8 the sharing is open")
	check(str(v.get("label", "")).contains("(-8 SENTIMENT)"), "the cost is in the label: %s" % str(v.get("label", "")))
	check_eq(float(at["delta"]["sentiment"]), -8.0, "8 Sentiment is spent, once")
	check_eq(float(at["delta"]["supervillained"]), 8.0, "+8 Supervillained")
	check_eq(float(at["delta"]["standing"]), 0.0, "Standing is as it was")
	check_eq(at["flags"].get("comradeship"), true, "comradeship is true")
	check((at["values"] as Array).has("Comradeship"), "the value Comradeship is recorded")
	check(not bool(at["still_asking"]), "the question is answered")
	check_eq(at["carried_end"], "", "the half loaf is put down")
	check(JsMath.hypot(float((at["beside"] as Array)[0]) - BESIDE_AT[0], float((at["beside"] as Array)[1]) - BESIDE_AT[1]) < 0.4 if not (at["beside"] as Array).is_empty() else false,
		"he sits beside Aleaume (%s), clear of the table" % str(at["beside"]))
	check(_in_order(_strs(at["said"]), [BACK_TO_BACK, MIDNIGHT, HALF_LOAF_MEMORY]), "the two lines and the memory, in order")
	check((at["memory"] as Array).has(HALF_LOAF_MEMORY), "the memory is kept")
	check(bool(at["finished"]), "the scene finishes")
	# One under the cost: locked with its reason, the question stays, nothing spent, the dice open.
	var under: Dictionary = _ask61(cost - 1.0, 0)
	var vu: Dictionary = (under["views"] as Array)[0]
	check(vu.has("locked"), "at 7 the sharing is locked")
	check(str(vu.get("locked", "")).contains("NEEDS 8 SENTIMENT"), "it says why: %s" % str(vu.get("locked", "")))
	check((under["noticed"] as Array).has(str(vu.get("locked", ""))), "and the notice says it too")
	check(bool(under["still_asking"]), "the question stays on")
	check_eq(float(under["delta"]["sentiment"]), 0.0, "nothing is spent")
	check(not ((under["views"] as Array)[1] as Dictionary).has("locked"), "the dice stay open")


func test_6_1_the_dice_cost_no_sentiment_pay_four_standing_and_aleaume_walks_off() -> void:
	var d: Dictionary = _ask61(Config.STORY.COST.SHARE, 1)
	var views: Array = d["views"]
	check(not str((views[1] as Dictionary).get("label", "")).contains("SENTIMENT"), "the dice carry no Sentiment cost")
	check_eq(float(d["delta"]["sentiment"]), 0.0, "no Sentiment is spent")
	check_eq(float(d["delta"]["standing"]), 4.0, "+4 Standing")
	check_eq(float(d["delta"]["supervillained"]), 0.0, "no Supervillained")
	check_eq(d["flags"].get("comradeship"), false, "comradeship is false")
	check(not (d["values"] as Array).has("Comradeship"), "no value is recorded")
	check_eq(d["carried_end"], "", "the half loaf is put down")
	var said: Array[String] = _strs(d["said"])
	check(said.has(ONE_OF_US), "Jack: ONE OF US!")
	check(not said.has("ALEAUME WALKS OFF INTO THE COLD. HE DOES NOT LOOK BACK."), "the narrator's line is cut")
	check(not said.has(BACK_TO_BACK) and not said.has(MIDNIGHT), "the sharing's lines are not said")
	check((d["memory"] as Array).has(HALF_LOAF_MEMORY), "the memory is kept")
	var a: Array = d["conf_at_ask"]
	var b: Array = d["conf_end"]
	check(not b.is_empty() and JsMath.hypot(float(b[0]) - float(a[0]), float(b[1]) - float(a[1])) > 2.5, "Aleaume has walked off (%s -> %s): the departure is seen" % [str(a), str(b)])
	check(bool(d["finished"]), "the scene finishes")
	# Different costs: the one pays Sentiment and Supervillained, the other Standing; neither takes the other's.
	var s: Dictionary = _ask61(Config.STORY.COST.SHARE, 0)
	check(float(s["delta"]["sentiment"]) != float(d["delta"]["sentiment"]), "the two choices carry different costs")


## Both saves through 7.7: sharing brings Aleaume's voice at the breach, the dice leave only the rattle of his mail; both finish.
func _breach(flag: bool) -> Dictionary:
	var first: Dictionary = _ask61(Config.STORY.COST.SHARE, 0 if flag else 1)
	check_eq(first["flags_end"].get("comradeship"), flag, "6.1 left comradeship %s" % str(flag))
	var r: Run = _begin()
	var state: Dictionary = CampaignRules.new_campaign()
	(state["flags"] as Dictionary)["comradeship"] = flag
	var scene: LogScene = _scene(r, 7, state, 216.0, 400.0, 7)
	var out: Dictionary = {}
	var voice: String = "FOLLOW HIS VOICE IN."
	var rattle: String = "FOLLOW THE RATTLE OF HIS MAIL."
	out["reached"] = _drive(r, func() -> bool:
		var w: WalkStep = _walk(scene)
		return w != null and (str(w._def.get("objective")) == voice or str(w._def.get("objective")) == rattle), 90000, [0, 0, 0, 0])
	var w: WalkStep = _walk(scene)
	out["objective"] = str(w._def.get("objective")) if w != null else ""
	out["hidden"] = bool(((w._def["goal"]) as Dictionary).get("hidden", false)) if w != null else false
	out["said"] = _texts(scene)
	_end(r)
	return out


func test_6_1_the_shared_bread_changes_the_guide_in_7_7_and_the_dice_leave_the_rattle() -> void:
	# SV_FAST=1 leaves out this one (two whole runs of 7.7) for the mutation checks, which none of them touch.
	if OS.get_environment("SV_FAST") != "":
		return
	var shared: Dictionary = _breach(true)
	check(bool(shared["reached"]), "7.7 reaches the breach (shared)")
	check_eq(shared["objective"], "FOLLOW HIS VOICE IN.", "shared: the voice guides him")
	check(not bool(shared["hidden"]), "shared: the goal is shown")
	check(_count_of(_strs(shared["said"]), "BROTHER! THIS WAY! I OWE YOU HALF A LOAF. FOLLOW MY VOICE.") == 1, "shared: Aleaume's call, once")
	var dice: Dictionary = _breach(false)
	check(bool(dice["reached"]), "7.7 reaches the breach (dice)")
	check_eq(dice["objective"], "FOLLOW THE RATTLE OF HIS MAIL.", "dice: the rattle guides him")
	check(bool(dice["hidden"]), "dice: the goal is hidden")
	check(_count_of(_strs(dice["said"]), "BROTHER! THIS WAY! I OWE YOU HALF A LOAF. FOLLOW MY VOICE.") == 0, "dice: no voice")


## The guarantee behind the quiet beside Aleaume: a treat that lay 2.5 to 3.2 tiles from him (the goal's own clearance is 2.5) is taken
## off the ground when the last approach begins (`treatClear`).
func test_6_1_a_treat_laid_beside_aleaume_is_cleared_when_the_last_approach_begins() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	var w: WalkStep = _to_walk(r, TENTS, 14000, [0, 0])
	check(w != null, "the tents' walk begins")
	if w == null:
		_end(r)
		return
	var forage: Forage = Forage.peek(scene)
	var near: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(ALEAUME_AT[0], ALEAUME_AT[1] + 2.8), SvProjection.Vec2.new(ALEAUME_AT[0] + 2.9, ALEAUME_AT[1])]
	var far: SvProjection.Vec2 = SvProjection.Vec2.new(ALEAUME_AT[0] + 5.0, ALEAUME_AT[1])
	for q: SvProjection.Vec2 in near:
		forage._add_treat(q.x, q.y, 0.0)
	forage._add_treat(far.x, far.y, 0.0)
	check(_treat_at(forage, near[0]) and _treat_at(forage, near[1]) and _treat_at(forage, far), "three treats lie before")
	w.w.complete = true
	r.scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool:
		var nxt: WalkStep = _walk(scene)
		return nxt != null and nxt != w and str(nxt._def.get("objective")) == LAST_TENT, 2000, []), "the last approach begins")
	check(not _treat_at(forage, near[0], 0.05) and not _treat_at(forage, near[1], 0.05), "the two within 3.2 tiles are gone")
	check(_treat_at(forage, far, 0.05), "the one five tiles off stays")
	_end(r)


# ------------------------------------------------------------------ 6.2

const TALK: String = "FOLLOW THE TALK TO THE COUNCIL TENT."
const LEADERS: String = "THE LEADERS AGREE / ONLY A DOZEN SWEAR."
const WHO_PAYS: String = "ALEXIOS GETS A SHIP TO CONSTANTINOPLE. HIS FATHER ISAAC GETS HIS THRONE BACK. WHO PAYS FOR THE SHIP?"
const PRINCE_PAYS: String = "THE PRINCE. AS SOON AS HIS FATHER IS BACK ON THE THRONE."
const PRINCE_MEMORY: String = "THERE WAS A PRINCE, AND HE WAS PAYING WITH A THRONE HE DID NOT HAVE."
const CLUE_CARDS: Array[String] = [
	"\"BONIFACE\" / THE COOK: \"...THE GOOD WINE IS FOR THE MARQUIS BONIFACE...\"",
	"\"BONIFACE\" / A TENT: \"...GERMANS, FROM KING PHILIP. ENVOYS...\"",
	"\"BONIFACE\" / ANOTHER TENT: \"...A PRINCE. A GREEK PRINCE. HIS FATHER WAS DEPOSED...\"",
	"\"BONIFACE\" / THE COUNCIL TENT: \"...BONIFACE SPEAKS FOR HIM...\"",
]


func _clues(w: WalkStep) -> Array[String]:
	var out: Array[String] = []
	for e: WalkStep.PickupEntity in w._pickups:
		out.append("%.1f,%.1f" % [e.gx, e.gy])
	return out


func test_6_2_the_talk_starts_at_the_cook_and_each_clue_unlocks_the_next_only_when_it_is_picked_up() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var w: WalkStep = _to_walk(r, TALK, 4000, [])
	check(w != null, "the walk begins")
	if w == null:
		_end(r)
		return
	check(not _said(scene).has("THE GOOD WINE IS FOR THE MARQUIS BONIFACE, THE LOMBARD. HE HAS GUESTS FROM GERMANY."), "the cook's second telling is cut")
	var spots: Array = [[float(Ch6.FIRST_CLUE_AT[0]), float(Ch6.FIRST_CLUE_AT[1])]]
	for k: String in ["9", "4", "5"]:
		var m: SvProjection.Vec2 = scene.marker(k)
		spots.append([m.x, m.y])
	# The first clue lies at the cook's feet, a step from where he starts; nothing else yet.
	check_eq(_clues(w).size(), 1, "one clue lies")
	var e0: WalkStep.PickupEntity = w._pickups[0]
	check(JsMath.hypot(e0.gx - float(spots[0][0]), e0.gy - float(spots[0][1])) < 0.01, "at the cook")
	var cook: Actor = scene.actor("cook")
	check(JsMath.hypot(cook.gx - e0.gx, cook.gy - e0.gy) < 1.2, "within a step of the cook himself (%.2f)" % JsMath.hypot(cook.gx - e0.gx, cook.gy - e0.gy))
	check(JsMath.hypot(scene.player.gx - e0.gx, scene.player.gy - e0.gy) > Config.STORY.PICKUP_RADIUS, "a step from the start, not on it")
	for k: int in 4:
		check_eq(w.w.collected, float(k), "%d heard" % k)
		_put(r, float(spots[k][0]), float(spots[k][1]), 2)
		r.scene.pilot = r.pilot_on
		for s: int in 300:
			_step(r)
			if w.w.collected >= float(k + 1) and not (_inner(scene) is CardSteps.CardStep):
				break
		r.scene.pilot = null
		_stand(r)
		if k < 3:
			check_eq(_clues(w).size(), 1, "after clue %d only the next lies" % (k + 1))
			var nx: WalkStep.PickupEntity = w._pickups[0]
			check(JsMath.hypot(nx.gx - float(spots[k + 1][0]), nx.gy - float(spots[k + 1][1])) < 0.01, "the next is at its own place (%d)" % (k + 1))
	var cards: Array[String] = []
	for e: Array in scene.ran:
		if e[0] == "CardStep":
			cards.append(str(e[1]))
	for k: int in 4:
		check(cards.has(CLUE_CARDS[k]), "clue %d is heard: %s" % [k + 1, CLUE_CARDS[k].substr(0, 40)])
	check_eq(_count_of(cards, CLUE_CARDS[0]), 1, "the cook's clue once")
	# The walk ends on the fourth, and the word game follows.
	check(_drive(r, func() -> bool: return _inner(scene) is MiniGame.MiniGameStep, 600, []), "the word game follows the fourth clue")
	_end(r)


func test_6_2_the_arcs_are_laid_round_the_tents_and_the_ordinary_run_reveals_the_dependence_after_the_puzzle() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var w: WalkStep = _to_walk(r, TALK, 4000, [])
	var forage: Forage = Forage.peek(scene)
	var laid: int = 0
	for q: SvProjection.Vec2 in Ch6.TALK_ARCS:
		if _treat_at(forage, q):
			laid += 1
	print("METRIC 6.2 arcs: %d of %d laid, the stage holds %d treats" % [laid, Ch6.TALK_ARCS.size(), forage._treats.size()])
	check(laid >= 6, "at least six of the eight arc points are laid (%d)" % laid)
	check(w != null, "the walk begins")
	r.scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 30000, []), "6.2 finishes")
	var got: Array[String] = _beats(scene)
	check_eq(_count_of(got, WHO_PAYS), 1, "the question is asked once: %s" % str(got))
	check(_in_order(got, [TALK, "MiniGame", LEADERS, WHO_PAYS, PRINCE_PAYS, PRINCE_MEMORY]), "the walk, the puzzle, the count, the question, the answer and the memory: %s" % str(got))
	# Alexios and Isaac are named only after the puzzle (the puzzle's own pieces aside), and the question asks who pays.
	var puzzle_at: int = got.find("MiniGame")
	for k: int in puzzle_at:
		check(not got[k].contains("ISAAC") and not got[k].contains("WHO PAYS"), "nothing before the puzzle names Isaac or asks who pays: %s" % got[k].substr(0, 30))
	check(WHO_PAYS.contains("ALEXIOS") and WHO_PAYS.contains("ISAAC"), "the son and his deposed father are named")
	for gone: String in ["SO THAT IS WHY THE FLEET IS TURNING EAST. AND THE MONEY?", "THE LEADERS SAY YES / ONLY A DOZEN OF THEM SWEAR TO IT"]:
		check(not got.has(gone), "cut or rewritten: " + gone.substr(0, 30))
	_end(r)


func _rumour(scene: StoryScene) -> WordGames.RumourGame:
	var cur: Step = _inner(scene)
	if cur is MiniGame.MiniGameStep and (cur as MiniGame.MiniGameStep).game is WordGames.RumourGame:
		return (cur as MiniGame.MiniGameStep).game as WordGames.RumourGame
	return null


func _tap_piece(r: Run, game: WordGames.RumourGame, id: String) -> void:
	for k: int in 300:
		if game.guard_t <= 0.0:
			break
		_step(r)
	var b: ButtonList.ListButton = _button(game, id)
	check(b != null, "the piece " + id)
	if b == null:
		return
	r.game.input.push_tap(b.x + b.w / 2.0, b.y + b.h / 2.0)
	for k: int in 6:
		_step(r)


func _button(game: WordGames.WordGame, id: String) -> ButtonList.ListButton:
	for b: ButtonList.ListButton in game.buttons:
		if b.id == id:
			return b
	return null


## 6.2 played to the puzzle and the puzzle played with `slips` (ids tapped out of turn, each tapped twice as it blinks), then in order.
func _play_rumour(slips: Array) -> Dictionary:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	check(_drive(r, func() -> bool: return _rumour(scene) != null, 6000, []), "the puzzle opens")
	var game: WordGames.RumourGame = _rumour(scene)
	r.scene.pilot = null
	_stand(r)
	for k: int in 900:
		if game.buttons.size() >= 6:
			break
		_step(r)
	check_eq(game.buttons.size(), 6, "six pieces lie on the paper")
	var before: float = _meter(scene, "supervillained")
	var banners: Array = []
	for id: String in slips:
		_tap_piece(r, game, id)
		_tap_piece(r, game, id)
	for n: int in 6:
		_tap_piece(r, game, str(n))
	var ending: String = ""
	for k: int in 600:
		_step(r)
		if _rumour(scene) == null:
			break
	var out: Dictionary = {"mistakes": game._s.mistakes, "gain": _meter(scene, "supervillained") - before}
	r.scene.pilot = r.pilot_on
	_drive(r, func() -> bool: return _finished(r), 3000, [])
	out["texts"] = _texts(scene)
	out["finished"] = _finished(r)
	_end(r)
	return out


func test_6_2_the_same_wrong_piece_twice_is_one_slip_two_pieces_are_two_and_both_finish() -> void:
	var clean: Dictionary = _play_rumour(["3"])
	check_eq(float(clean["mistakes"]), 1.0, "the same wrong piece tapped repeatedly is one slip")
	check_eq(float(clean["gain"]), 3.0, "a clean offer pays +3 Supervillained")
	check(bool(clean["finished"]), "and the scene goes on to the end")
	check((clean["texts"] as Array).has(WHO_PAYS), "the question is asked after it")
	var rough: Dictionary = _play_rumour(["3", "4"])
	check_eq(float(rough["mistakes"]), 2.0, "two distinct wrong pieces are two slips")
	check_eq(float(rough["gain"]), 2.0, "a rough offer pays +2 Supervillained")
	check(bool(rough["finished"]), "completion despite the mistakes")
	check((rough["texts"] as Array).has(WHO_PAYS), "and the same reveal")
	var none: Dictionary = _play_rumour([])
	check_eq(float(none["mistakes"]), 0.0, "no slip")
	check_eq(float(none["gain"]), 3.0, "a perfect offer pays +3 too")


# ------------------------------------------------------------------ 6.3

const CORFU_CARD: String = "CORFU / SPRING 1203"
const PRINCE_LINE: String = "I AM ALEXIOS, SON OF ISAAC. PUT MY FATHER BACK ON HIS THRONE AND I WILL PAY."
const SHORTER: String = "HE IS SHORTER THAN HIS PROMISE."
const PIERRE_BAH: String = "BAH. WHAT HAVE WE TO DO IN CONSTANTINOPLE? WE STAY AND SEND FOR SHIPS TO SYRIA."
const FOLLOW_PIERRE: String = "FOLLOW PIERRE TO THE DISSENTERS' CAMP."
const KNEEL_CARD: String = "THE LEADERS KNEEL / THEY WILL NOT RISE UNTIL THE HOST AGREES TO STAY."
const MARSHAL_STAY: String = "IF YOU GO, JERUSALEM IS LOST. STAY."
const KNEES: String = "THEY ARE ON THEIR KNEES, LITTLE ONE. WHAT DO WE DO?"
const SOFTER: String = "YOU ARE SOFTER THAN YOU LOOK."
const HARDER: String = "YOU ARE HARDER THAN YOU LOOK."
const MICHAELMAS: String = "WE SAIL WITH THEM UNTIL MICHAELMAS. THAT WAS THE BARGAIN."
const BISHOPS_CARD: String = "THE BISHOPS APPROVE / THE PRINCE SWEARS ON RELICS."
const LOAD: String = "LOAD WATER FROM SPRINGS AND BISCUIT FROM TOWN."
const PENTECOST_CARD: String = "EVE OF PENTECOST / FOR CONSTANTINOPLE"
const KNEES_MEMORY: String = "THERE WERE LORDS ON THEIR KNEES, AND I WAS TALLER THAN THEM FOR A MINUTE."
const JACK_63: Array[float] = [19.5, 26.5]
const WATSON_63: Array[float] = [25.5, 12.5]


## 6.3 played to its end with the question's pick: what the answer paid, what came after it, the errand it opened.
func _corfu(pick: int) -> Dictionary:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3)
	var before: Dictionary = {}
	var seen: Dictionary = {"objectives": [] as Array[String]}
	var armed: Dictionary = {"done": false}
	var done: bool = _drive(r, func() -> bool:
		var w: WalkStep = _walk(scene)
		if w != null:
			var o: String = str(w._def.get("objective"))
			if not (seen["objectives"] as Array).has(o):
				(seen["objectives"] as Array).append(o)
		var cur: Step = _inner(scene)
		if cur is DialogueSteps.AskStep and not armed["done"]:
			armed["done"] = true
			for k: String in ["standing", "supervillained", "grace", "sentiment"]:
				before[k] = _meter(scene, k)
		return _finished(r), 60000, [pick])
	var out: Dictionary = {"finished": done, "texts": _texts(scene), "beats": _beats(scene), "flags": (scene.state["flags"] as Dictionary).duplicate(),
		"objectives": seen["objectives"]}
	for k: String in ["standing", "supervillained"]:
		out["delta_" + k] = _meter(scene, k) - float(before.get(k, 0.0))
	out["noticed"] = _noticed(scene)
	_end(r)
	return out


func test_6_3_both_answers_sail_and_open_the_same_loading_run_with_pierre_replying_differently() -> void:
	var stay: Dictionary = _corfu(0)
	check(bool(stay["finished"]), "stay finishes")
	check_eq(stay["flags"].get("corfu"), "stay", "stay: the flag")
	check_eq(float(stay["delta_standing"]), 6.0, "stay: +6 Standing")
	check_eq(float(stay["delta_supervillained"]), 0.0, "stay: Supervillained as it was")
	check((stay["texts"] as Array).has(SOFTER), "stay: Pierre answers SOFTER")
	check(not (stay["texts"] as Array).has(HARDER), "stay: not HARDER")
	var syria: Dictionary = _corfu(1)
	check(bool(syria["finished"]), "syria finishes")
	check_eq(syria["flags"].get("corfu"), "syria", "syria: the flag")
	check_eq(float(syria["delta_standing"]), -3.0, "syria: -3 Standing")
	check_eq(float(syria["delta_supervillained"]), 3.0, "syria: +3 Supervillained")
	check((syria["texts"] as Array).has(HARDER), "syria: Pierre answers HARDER")
	check(not (syria["texts"] as Array).has(SOFTER), "syria: not SOFTER")
	for d: Dictionary in [stay, syria]:
		var got: Array[String] = _strs(d["beats"])
		check(_in_order(got, [CORFU_CARD, PRINCE_LINE, SHORTER, PIERRE_BAH, FOLLOW_PIERRE, KNEEL_CARD, MARSHAL_STAY, KNEES, MICHAELMAS, BISHOPS_CARD, LOAD, PENTECOST_CARD, KNEES_MEMORY]),
			"the scene in order: %s" % str(got))
		check(_strs(d["objectives"]).has(LOAD), "the same loading run opens: %s" % str(d["objectives"]))
		for gone: String in ["BEFORE PENTECOST / THE SHIPS MUST BE FILLED FOR THE VOYAGE: WATER FROM THE SPRINGS, BISCUIT FROM THE OVENS IN THE TOWN.",
				"IF WE STAY TOGETHER, WE SAIL TOGETHER, AND NOBODY SAILS THIRSTY. WATER SKINS FROM THE SPRINGS, LITTLE ONE, AND BISCUIT FROM THE TOWN.",
				"THE SHIPS ARE FULL, LITTLE ONE. NOBODY WILL SAY WE SAILED HUNGRY.", "THE LEADERS KNEEL / IN FRONT OF THEIR OWN MEN, WEEPING. THEY WILL NOT GET UP UNTIL THE HOST STAYS TOGETHER.",
				"CORFU / SPRING 1203. THE PRINCE IS HERE IN PERSON.", "THE EVE OF PENTECOST / THE FLEET SAILS FOR CONSTANTINOPLE"]:
			check(not _strs(d["beats"]).has(gone), "cut: " + gone.substr(0, 40))
		check((d["texts"] as Array).has(KNEES_MEMORY), "the memory is kept")
	# Alexios is named once, by himself, with his deposed father; Pierre's objection keeps the chronicle's words; the Michaelmas pledge is short.
	check(PRINCE_LINE.contains("ALEXIOS") and PRINCE_LINE.contains("ISAAC") and PRINCE_LINE.contains("FATHER"), "he names himself and his father")
	check(PIERRE_BAH.contains("WHAT HAVE WE TO DO IN CONSTANTINOPLE?"), "Pierre's objection")


## 6.3 up to the walk behind Pierre, the controls handed over (the pilot off, the stick still): his men, each at his place.
func _to_men(r: Run, difficulty: String = "knight", w: float = 216.0, h: float = 400.0) -> Stragglers:
	var scene: LogScene = _scene(r, 3, {}, w, h)
	r.game.difficulty = difficulty
	check(_drive(r, func() -> bool: return _walk(scene) != null, 20000), "the walk behind Pierre begins")
	scene.pilot = null
	_stand(r)
	_step(r)
	return _walk(scene).w.data["stragglers"]


func _the_man(men: Stragglers, man_name: String) -> Stragglers.Man:
	for m: Stragglers.Man in men.men:
		if m.name == man_name:
			return m
	return null


## Pierre set down at point `k` of his way and the dog beside him, then the lines read until the walk goes on.
func _pierre_at(r: Run, k: int) -> void:
	var at: SvProjection.Vec2 = r.scene.marker(Ch6.PIERRES_WAY[k])
	r.scene.actor("pierre").set_grid_position(at.x, at.y)
	_put(r, at.x + 0.9, at.y + 0.3, 2)


## Steps, the lines tapped away, until `until` holds.
func _read_until(r: Run, until: Callable, limit: int) -> bool:
	for k: int in limit:
		if until.call():
			return true
		if _walk(r.scene) == null and k % 20 == 0:
			r.game.input.trigger("action")
		_step(r)
	return until.call()


## Everybody of the stop Pierre stands at called, each from beside him (twice for the sleeper).
func _call_all(r: Run, men: Stragglers) -> void:
	var n: int = men.stop
	for m: Stragglers.Man in men.men:
		if m.state != "waiting" or men._stop_of(m) != n:
			continue
		var a: Actor = r.scene.actor(m.name)
		_put(r, a.gx + 0.6, a.gy + 0.4, 2)
		for k: int in m.barks:
			r.game.input.trigger("bark")
			_step(r)
			_step(r)


## Follows Pierre (the dog put beside him every step he is far) until `until` holds; nobody is fetched back.
func _beside_pierre(r: Run, until: Callable, limit: int) -> bool:
	return _read_until(r, func() -> bool:
		var a: Actor = r.scene.actor("pierre")
		if _walk(r.scene) != null and JsMath.hypot(a.gx - r.scene.player.gx, a.gy - r.scene.player.gy) > 1.6:
			r.scene.player.set_grid_position(a.gx + 0.8, a.gy + 0.4)
		return until.call(), limit)


func test_6_3_pierre_goes_the_long_way_by_the_shore_and_the_wood_and_every_place_of_his_men_is_open_ground() -> void:
	var r: Run = _begin()
	var men: Stragglers = _to_men(r)
	var scene: LogScene = r.scene
	var map: GameMap = scene.world.map
	var at: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(scene.actor("pierre").gx, scene.actor("pierre").gy)]
	for q: Variant in Ch6.PIERRES_WAY:
		at.append(scene.marker(q))
	var tiles: float = 0.0
	for k: int in range(1, at.size()):
		check(map.line_clear(at[k - 1].x, at[k - 1].y, at[k].x, at[k].y, 0.3), "Pierre's way is clear to point %d" % (k - 1))
		tiles += JsMath.hypot(at[k].x - at[k - 1].x, at[k].y - at[k - 1].y)
	print("METRIC 6.3 Pierre's way: %.1f tiles" % tiles)
	check(tiles > 38.0, "the long way (%.1f tiles; it was 17)" % tiles)
	check(at[3].x > 18.0 and at[3].y > 19.0, "the first stop is on the shore south of the lagoon")
	check(at[9].x > 18.0 and at[9].y < 13.0, "the second at the wood's edge")
	check_eq(men.men.size(), 6, "six men")
	check_eq((men.def["camp"] as Array).size(), 6, "a place in the camp for each")
	for m: Stragglers.Man in men.men:
		var a: Actor = scene.actor(m.name)
		check_eq(a.behavior["kind"], "idle", m.name + " stands")
		check(not map.circle_blocked(a.gx, a.gy, 0.35), m.name + " stands on open ground")
		check(JsMath.hypot(a.gx - at[3 if men._stop_of(m) == 0 else 9].x, a.gy - at[3 if men._stop_of(m) == 0 else 9].y) < 7.0, m.name + " is near his stop")
	for q: Array in men.def["camp"]:
		check(not map.circle_blocked(float(q[0]), float(q[1]), 0.35), "open ground in the camp: %s" % str(q))
		check(not scene.world.hides_spot(float(q[0]), float(q[1]), Actor.CAST_BOX), "nothing hides who stands at %s" % str(q))
	# Where a man turns back: a clear way there from where the line walks, long enough to run after him.
	for t: Dictionary in men.def["turns"]:
		var from_last: SvProjection.Vec2 = at[int(t["at"])]
		for d: Dictionary in t["men"]:
			var here: SvProjection.Vec2 = from_last
			var far: float = 0.0
			for q: Array in d["way"]:
				var to: SvProjection.Vec2 = SvProjection.Vec2.new(float(q[0]), float(q[1]))
				check(map.line_clear(here.x, here.y, to.x, to.y, 0.3), "%s: clear to %s" % [d["says"], str(q)])
				far += JsMath.hypot(to.x - here.x, to.y - here.y)
				here = to
			check(far >= 5.0, "%s: %.1f tiles" % [d["says"], far])
	_end(r)


func test_6_3_a_bark_beside_a_man_calls_him_the_sleeper_takes_two_and_pierre_waits_for_all_three() -> void:
	var r: Run = _begin()
	var men: Stragglers = _to_men(r)
	var scene: LogScene = r.scene
	var barefoot: Actor = scene.actor("barefoot")
	# Before Pierre has asked, nobody comes.
	_put(r, barefoot.gx + 0.6, barefoot.gy, 2)
	r.game.input.trigger("bark")
	_step(r)
	_step(r)
	check_eq(men.line.size(), 0, "nobody comes before Pierre has asked")
	for k: int in 200:
		_step(r)
	check_eq(_said(scene).count("ZZZ"), 0, "the sleeper is not heard from the shore")
	r.game.input.trigger("bark")
	_step(r)
	_step(r)
	check_eq(_said(scene)[-1], "WOOF!", "only his bark")
	_pierre_at(r, 1)
	check(_beside_pierre(r, func() -> bool: return men.stop == 0 and _walk(scene) != null, 1200), "Pierre stops at the shore")
	check(_texts(scene).has("OURS CAME DOWN HERE TO LOOK AT THE WATER. CALL THEM, LITTLE ONE."), "he asks for his men")
	check_eq(_walk(scene).w.objective, "BARK BESIDE PIERRE'S MEN. 0/3", "the count")
	var shown: Dictionary = (_walk(scene)._def["pointer"] as Callable).call(scene, _walk(scene).w)
	check_eq(shown["label"], "PIERRE'S MAN", "the walk's pointer shows the nearest of them")
	# A bark too far away calls nobody; the edge of its reach does.
	var c: float = Config.STORY.STRAGGLERS.CALL
	_put(r, barefoot.gx - c - 0.1, barefoot.gy, 0)
	r.game.input.trigger("bark")
	_step(r)
	check_eq(men.line.size(), 0, "too far")
	_put(r, barefoot.gx - c + 0.05, barefoot.gy, 0)
	r.game.input.trigger("bark")
	_step(r)
	check_eq(men.line.size(), 1, "near enough")
	check_eq(men.line[0].name, "barefoot", "the barefoot man")
	check(_said(scene).has("JERUSALEM, THEY SAID."), "he says his word")
	_step(r)
	check_eq(_walk(scene).w.objective, "BARK BESIDE PIERRE'S MEN. 1/3", "one of three")
	var there: SvProjection.Vec2 = SvProjection.Vec2.new(scene.actor("pierre").gx, scene.actor("pierre").gy)
	_put(r, there.x + 0.9, there.y + 0.3, 2)
	for k: int in 240:
		_step(r)
	check(JsMath.hypot(scene.actor("pierre").gx - there.x, scene.actor("pierre").gy - there.y) < 0.01, "Pierre stands while two are missing")
	check(JsMath.hypot(barefoot.gx - there.x, barefoot.gy - there.y) < 2.0, "the barefoot man has come to him")
	_call_all(r, men)
	check_eq(men.line.size(), 3, "all three")
	check(men.stop == 0, "Pierre stands until one of them has said why")
	check(_read_until(r, func() -> bool: return men.stop < 0 and _walk(scene) != null, 900), "and then goes on")
	check(_texts(scene).has("TWICE THEY SAID ONE LAST THING. THIS IS THE THIRD."), "why they want to stay")
	check_eq(_walk(scene).w.objective, "FOLLOW PIERRE TO THE DISSENTERS' CAMP.", "the walk's own objective again")
	# The wood: the sleeper answers the first bark and comes at the second.
	_pierre_at(r, 7)
	(scene.actor("pierre")).set_behavior({"kind": "idle"})
	men.reach(scene, 8)
	check(_read_until(r, func() -> bool: return men.stop == 1 and _walk(scene) != null, 900), "the second stop")
	var sleeper: Actor = scene.actor("sleeper")
	var snores: int = _said(scene).count("ZZZ")
	_put(r, sleeper.gx + 6.0, sleeper.gy, 200)
	check(_said(scene).count("ZZZ") > snores, "he is heard from the other side of the wood")
	_put(r, sleeper.gx + 0.5, sleeper.gy, 2)
	r.game.input.trigger("bark")
	_step(r)
	_step(r)
	check_eq(_said(scene)[-1], "FIVE MORE MINUTES.", "the first bark")
	check_eq(_the_man(men, "sleeper").state, "waiting", "he sleeps on")
	r.game.input.trigger("bark")
	_step(r)
	_step(r)
	check_eq(_said(scene)[-1], "I WAS IN JERUSALEM. ASLEEP.", "the second")
	check_eq(_the_man(men, "sleeper").state, "line", "he comes")
	_end(r)


func test_6_3_a_man_who_turns_back_is_fetched_by_a_bark_and_one_left_alone_stays_where_he_went() -> void:
	var r: Run = _begin()
	var men: Stragglers = _to_men(r)
	var scene: LogScene = r.scene
	_pierre_at(r, 1)
	check(_beside_pierre(r, func() -> bool: return men.stop == 0 and _walk(scene) != null, 1200), "the shore")
	_call_all(r, men)
	var last: Stragglers.Man = men.line[-1]
	check(_beside_pierre(r, func() -> bool: return men.astray() != null, 3000), "on the way a man turns back")
	var m: Stragglers.Man = men.astray()
	check_eq(m, last, "the last of the line")
	check_eq(men.line.size(), 2, "the others go on")
	check(_said(scene).has("THE PRINCE PAYS, THOUGH."), "he says why")
	_step(r)
	check_eq(_walk(scene).w.objective, "A MAN TURNS BACK. BARK BESIDE HIM.", "the objective says so")
	check_eq(men.pointer(scene)["label"], "HE TURNS BACK", "and the pointer")
	for k: int in 90:
		_step(r)
	var a: Actor = scene.actor(m.name)
	check_eq(a.behavior["kind"], "goto", "he walks away")
	_put(r, a.gx + 0.8, a.gy + 0.5, 1)
	r.game.input.trigger("bark")
	_step(r)
	_step(r)
	check_eq(m.state, "line", "a bark beside him and he is back in line")
	check_eq(men.line[-1], m, "the last of it")
	check_eq(men.fetched, 1, "one fetched")
	check(_said(scene).has("ALL RIGHT, ALL RIGHT."), "grumbling")
	# The wood, and the next one is left alone.
	check(_beside_pierre(r, func() -> bool: return men.stop == 1 and _walk(scene) != null, 3000), "the wood")
	_call_all(r, men)
	check(_beside_pierre(r, func() -> bool: return men.line.size() == 5 and men.astray() != null, 3000), "after the wood another one")
	var lone: Stragglers.Man = men.astray()
	check(_beside_pierre(r, func() -> bool: return lone.state == "gone", 3000), "nobody fetches him")
	check(_noticed(scene).has("HE STAYS WITH HIS HAT."), "he stays there")
	var where: Actor = scene.actor(lone.name)
	check(JsMath.hypot(where.gx - 24.5, where.gy - 11.3) < 0.5, "at the wood's end")
	# Two at once before the camp; both fetched. Pierre waits in the camp for them.
	check(_beside_pierre(r, func() -> bool: return men.line.size() == 3 and men.astray() != null, 4000), "two turn back at once")
	_step(r)
	check_eq(_walk(scene).w.objective, "TWO MEN TURN BACK. BARK BESIDE THEM.", "the objective counts them")
	check(_beside_pierre(r, func() -> bool: return men._camp >= 0, 1200), "Pierre is in the camp")
	for k: int in 30:
		_step(r)
	check(_walk(scene) != null and men._camp == 0.0, "the walk does not end while they are out")
	for q: Stragglers.Man in men.men:
		if q.state == "astray":
			var b: Actor = scene.actor(q.name)
			_put(r, b.gx + 0.6, b.gy + 0.3, 1)
			r.game.input.trigger("bark")
			_step(r)
			_step(r)
	check_eq(men.fetched, 3, "three fetched")
	check_eq(men.gone, 1, "one gone")
	check(_beside_pierre(r, func() -> bool: return scene.actors.has("l1"), 3000), "the leaders kneel")
	check(_noticed(scene).has("5 OF 6 MEN CAME"), "five of six")
	var places: Array = (men.def["camp"] as Array).slice(0, 5)
	for q: Stragglers.Man in men.men:
		if q.state == "gone":
			continue
		var b: Actor = scene.actor(q.name)
		var near: float = INF
		for w: Array in places:
			near = JsMath.min(near, JsMath.hypot(b.gx - float(w[0]), b.gy - float(w[1])))
		check(q.state == "camp" and near < 0.3, "%s stands in the camp (%.2f)" % [q.name, near])
		for o: Stragglers.Man in men.men:
			if o != q and o.state == "camp":
				check(JsMath.hypot(b.gx - scene.actor(o.name).gx, b.gy - scene.actor(o.name).gy) > 0.8, "%s and %s each at his own place" % [q.name, o.name])
	_end(r)


func test_6_3_the_autopilot_brings_all_six_and_one_who_never_looks_back_two_and_nothing_is_failed() -> void:
	for skill: float in [1.0, 0.0]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 3)
		r.pilot_on.policy.skill = skill
		check(_drive(r, func() -> bool: return _walk(scene) != null and (_walk(scene).w.data as Dictionary).has("stragglers"), 20000), "the walk")
		var men: Stragglers = _walk(scene).w.data["stragglers"]
		check(_drive(r, func() -> bool:
			if skill == 0.0:
				# (A skill of 0 still sees half of those who turn back: here none.)
				for m: Stragglers.Man in men.men:
					men._seen[m.name] = false
			return scene.actors.has("l1"), 12000), "skill %.0f: the leaders kneel" % skill)
		check_eq(men.men.size() - men.gone, 6 if skill == 1.0 else 2, "skill %.0f: in the camp" % skill)
		check(_noticed(scene).has("6 OF 6 MEN CAME" if skill == 1.0 else "2 OF 6 MEN CAME"), "skill %.0f: the count" % skill)
		check_eq(float(scene.metrics["restarts"]), 0.0, "nothing sent him back")
		_end(r)


func test_6_3_a_walk_skipped_still_has_the_leaders_and_his_men_turn_back_faster_for_a_crusader() -> void:
	var r: Run = _begin()
	var men: Stragglers = _to_men(r)
	r.scene.debug_skip()
	for k: int in 30:
		_step(r)
	check(r.scene.actors.has("l1") and r.scene.actors.has("l2"), "the leaders are there")
	check_eq(men.line.size(), 0, "no man behind Pierre")
	_end(r)
	var paces: Array[float] = []
	for level: String in ["squire", "knight", "crusader"]:
		var q: Run = _begin()
		var his: Stragglers = _to_men(q, level)
		his._join(q.scene, his.men[0])
		his._turn(q.scene, his.def["turns"][0]["men"])
		for k: int in ceili(Config.STORY.STRAGGLERS.TURN / DT) + 2:
			his._stray(q.scene, his.men[0], DT)
		paces.append(float(q.scene.actor("barefoot").behavior["speed"]))
		_end(q)
	check(paces[0] < paces[1] and paces[1] < paces[2], "slower for a squire, faster for a crusader: %s" % str(paces))
	check_eq(paces[1], Config.STORY.STRAGGLERS.ASTRAY, "KNIGHT as tuned")


func test_6_3_what_his_men_say_fits_the_view_upright_and_sideways() -> void:
	for v: Array in VIEWS:
		var r: Run = _begin()
		var men: Stragglers = _to_men(r, "knight", float(v[0]), float(v[1]))
		var scene: LogScene = r.scene
		var label: String = "%dx%d" % [int(v[0]), int(v[1])]
		for o: String in [men.def["objective"], men.def["call"] + " 3/3", men.def["fetch"][0], men.def["fetch"][1]]:
			scene.hud.set_objective(o)
			_step(r)
			check(scene.hud.bottom < float(v[1]) * 0.5, "%s: %s keeps the upper half (%.0f)" % [label, o, scene.hud.bottom])
		var words: Array[String] = _strs(men.def["back"])
		for s: Dictionary in men.def["stops"]:
			for m: Dictionary in s["men"]:
				words.append(m["says"])
				words.append(str(m.get("asleep", "")))
		for t: Dictionary in men.def["turns"]:
			for d: Dictionary in t["men"]:
				words.append(d["says"])
				check((d["lost"] as String).length() <= 26, "a short notice: %s" % d["lost"])
		for t: String in words:
			check(t.length() <= 28, "a word in passing: %s" % t)
			check_eq(t, t.to_upper(), "in capitals")
		_end(r)


func _loading(r: Run) -> WalkStep:
	return _to_walk(r, LOAD, 30000, [0])


func test_6_3_the_loading_run_holds_22_stores_20_to_find_with_two_arcs_and_the_groups_on_both_sides() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3)
	var w: WalkStep = _loading(r)
	check(w != null, "the loading run begins")
	if w == null:
		_end(r)
		return
	var lying: Array[SvProjection.Vec2] = _coins(w)
	check_eq(lying.size(), 22, "22 stores lie")
	check_eq(float(w._def["need"]), 20.0, "20 to find")
	check_eq(str(w._def["counter"]), "STORES", "the counter")
	var fight: Dictionary = w._def["fight"]
	check(fight.has("cutOff") and fight.has("trick") and not fight.has("toll"), "Jack cuts across, Watson plays his trick, no toll")
	var jack: Actor = scene.actor("errand63-0")
	var watson: Actor = scene.actor("errand63-1")
	check(JsMath.hypot(jack.gx - JACK_63[0], jack.gy - JACK_63[1]) < 0.01, "Jack stands at his lane")
	check(JsMath.hypot(watson.gx - WATSON_63[0], watson.gy - WATSON_63[1]) < 0.01, "Watson stands at his corner")
	var near_jack: int = 0
	var near_watson: int = 0
	for q: SvProjection.Vec2 in lying:
		if JsMath.hypot(q.x - jack.gx, q.y - jack.gy) < 11.0:
			near_jack += 1
		if JsMath.hypot(q.x - watson.gx, q.y - watson.gy) < 11.0:
			near_watson += 1
	print("METRIC 6.3 stores: %d within 11 of Jack, %d within 11 of Watson" % [near_jack, near_watson])
	check(near_jack >= 4, "four or more stores on Jack's side (%d)" % near_jack)
	check(near_watson >= 4, "four or more stores on Watson's side (%d)" % near_watson)
	var forage: Forage = Forage.peek(scene)
	var laid: int = 0
	var south: int = 0
	var north: int = 0
	var closest_j: float = 99.0
	var closest_w: float = 99.0
	for k: int in Ch6.CORFU_ARCS.size():
		var q: SvProjection.Vec2 = Ch6.CORFU_ARCS[k]
		if _treat_at(forage, q):
			laid += 1
			if k < 6:
				south += 1
				closest_j = minf(closest_j, JsMath.hypot(q.x - jack.gx, q.y - jack.gy))
			else:
				north += 1
				closest_w = minf(closest_w, JsMath.hypot(q.x - watson.gx, q.y - watson.gy))
	print("METRIC 6.3 arcs: %d of %d laid (%d south, %d north), the stage holds %d treats; nearest Jack %.1f, Watson %.1f" % [
		laid, Ch6.CORFU_ARCS.size(), south, north, forage._treats.size(), closest_j, closest_w])
	check(south >= 4 and north >= 4, "both arcs are laid (%d, %d)" % [south, north])
	check(closest_j < 6.0, "the southern arc passes Jack (%.1f)" % closest_j)
	check(closest_w >= 3.0, "the northern arc skirts Watson at three tiles and more (%.1f)" % closest_w)
	_end(r)


# ------------------------------------------------------------------ text fit

func test_the_new_cards_and_notices_fit_the_view_upright_and_sideways() -> void:
	var cards: Array = [
		["FORTY LOADS", "HALF A LOAF EACH."],
		["THE LEADERS AGREE", "ONLY A DOZEN SWEAR."],
		["CORFU", "SPRING 1203"],
		["THE LEADERS KNEEL", "THEY WILL NOT RISE UNTIL THE HOST AGREES TO STAY."],
		["THE BISHOPS APPROVE", "THE PRINCE SWEARS ON RELICS."],
		["EVE OF PENTECOST", "FOR CONSTANTINOPLE"],
	]
	var r: Run = _begin()
	for v: Array in VIEWS:
		for c: Array in cards:
			var layer: CardLayer = CardLayer.new()
			layer.layout(float(v[0]), float(v[1]))
			layer.show_card(str(c[0]), str(c[1]))
			var label: String = "%dx%d %s" % [int(v[0]), int(v[1]), str(c[0])]
			var top: float = layer.big.position.y - layer.big.text_height / 2.0
			check(top >= 0.0, "%s: not over the top (%.0f)" % [label, top])
			var bottom: float = layer.small.position.y + layer.small.text_height
			check(bottom < float(v[1]), "%s: inside the view (%.0f of %.0f)" % [label, bottom, float(v[1])])
			check(bottom < layer.tap.position.y, "%s: above the TAP line (%.0f < %.0f)" % [label, bottom, layer.tap.position.y])
			layer.root.free()
	_end(r)
	for v: Array in VIEWS:
		var q: Run = _begin()
		var scene: LogScene = _scene(q, 1, {}, float(v[0]), float(v[1]))
		scene.notice(PIERRE_ORDER, Config.C.yellow)
		for k: int in 3:
			_step(q)
		var tall: float = scene.notices_bottom
		if float(v[0]) < float(v[1]):
			check(tall < float(v[1]) * 0.5, "%dx%d: Pierre's order keeps the upper half (%.0f px)" % [int(v[0]), int(v[1]), tall])
		_end(q)


# ------------------------------------------------------------------ the split


## One whole run of each of the three scenes by the autopilot ("first" answers): the walk's seconds (the player in control), the
## mini-games' seconds, the seconds on a card or a line (reading), the rest, the lines, cards and questions the player is shown and
## their words, the Treats eaten. Printed as `SPLIT ...`; the checks are only that each finishes. Run only with SV_SPLIT=1 in the
## environment (SV_ONLY=n for one scene; SV_KNIGHT=1 for the campaign as level 6 has it, armed).
func test_the_split_of_each_scenes_time_is_measured() -> void:
	if OS.get_environment("SV_SPLIT") == "":
		return
	var only: String = OS.get_environment("SV_ONLY")
	for n: int in [1, 2, 3]:
		if only != "" and only != str(n):
			continue
		var r: Run = _begin()
		var scene: LogScene = _scene(r, n, _knight_state() if OS.get_environment("SV_KNIGHT") != "" else {})
		var done: bool = _drive(r, func() -> bool: return _finished(r), 60000, [0, 0])
		check(done, "6.%d finishes" % n)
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
		print("SPLIT 6.%d: walk %.1f s, games %.1f s, reading %.1f s, other %.1f s | %d lines, %d cards, %d questions, %d words | treats eaten %d" % [
			n, r.active * DT, r.played * DT, r.reading * DT, r.other * DT, says, cards, asks, words, _eaten(scene)])
		var parts: Array[String] = []
		for k: String in r.by_walk:
			parts.append("%s %.1f" % [k, int(r.by_walk[k]) * DT])
		print("WALKS 6.%d: %s" % [n, " | ".join(parts)])
		_end(r)
