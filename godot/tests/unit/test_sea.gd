extends TestCase
## Godot-only (SV-Bowl prompt 05, the sea): scenes 4.1 to 4.3 as the player plays them, the real scripts on real stages with
## scripted input (the model is test_vow_and_armour.gd: the stick through `input.override`, presses through `input.trigger`, the
## autopilot where a scene is only to be got through). The numbers it prints (`METRIC ...`, `SPLIT ...`) are what the run log quotes;
## the checks do not depend on them. SV_SLOW=1 runs the whole-scene checks, SV_SPLIT=1 the autopilot's split measurement.

const SCRATCH: String = "user://test-storage/sea/"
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


## Scene 4.`n` (1 to 3), made and entered (the campaign as `state`, or a new one); the autopilot attached.
func _scene(r: Run, n: int, state: Dictionary = {}, w: float = 216.0, h: float = 400.0) -> LogScene:
	var chapter: CampaignTypes.ChapterDef = Chapters.CHAPTERS[3]
	var sub: CampaignTypes.SubLevelDef = chapter.sub_levels[n - 1]
	check_eq(sub.id, "4.%d" % n, "the sub-level")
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

const WATSON_ORDER: String = "BISCUIT, WATER, ROPE. TO THE GALLEYS, MAN."
const STORES: String = "BISCUIT, WATER AND ROPE TO THE GALLEYS."
const BOW: String = "WALK TO THE BOW."
const STERN: String = "GO TO THE STERN. WATCH VENICE GO."
const SHIELD: String = "SHIELD UP ON THE BEAT, MAN."
const SHIP_LINE: String = "THERE WAS A SHIP, AND IT WAS SINGING."
const FEED: String = "FEED THE THREE HORSES BELOW DECK."
const BUCKET_LINE: String = "THERE WAS A BUCKET, AND IT WAS ALWAYS ONE STEP AWAY."
const ASK_FOUR: String = "ASK FOUR MEN WHERE THE FLEET IS GOING."
const ASK_MARSHAL: String = "ASK THE MARSHAL AT THE BOW."
const SQUALL: String = "CROSS THE DECKS FOR BISCUIT, ROPE AND WATER."
const FIVE_LINE: String = "THERE WERE FOUR DESTINATIONS, AND WE WENT TO A FIFTH."
const JACK_AT: Array[float] = [29.5, 29.5]


func _texts(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.ran:
		out.append(str(e[1]))
	return out


## What the player met, in order: a walk's objective, a line, a card as its words; a mini-game by its class; one for each run
## of a step (a walk that a card interrupted is one), the plain steps (a call, a wait) left out.
func _beats(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.ran:
		var b: String = ""
		if e[0] == "WalkStep" or e[0] == "SayStep" or e[0] == "AskStep" or e[0] == "CardStep":
			b = str(e[1])
		elif str(e[0]).contains("Game") or str(e[0]) == "MiniGameStep":
			b = "RhythmGame"
		if b != "" and (out.is_empty() or out[out.size() - 1] != b):
			out.append(b)
	return out


func _said(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for e: Array in scene.said:
		out.append(str(e[0]))
	return out


func _count_of(list: Array[String], text: String) -> int:
	var n: int = 0
	for s: String in list:
		if s == text:
			n += 1
	return n


func _sounds_of(r: Run, name_of: String) -> int:
	var n: int = 0
	for s: String in r.sounds.played:
		if s == name_of:
			n += 1
	return n


## The pilot reads whatever is not a walk (a line, a card) until a walk begins again, the scene is over or `until` holds.
func _read_on(r: Run, until: Callable = Callable(), limit: int = 3000) -> void:
	r.scene.pilot = r.pilot_on
	for k: int in limit:
		if _finished(r) or (until.is_valid() and until.call()):
			break
		_step(r)
		if _walk(r.scene) != null and k > 2 and not until.is_valid():
			break
	r.scene.pilot = null
	_stand(r)


## A scene with the controls handed over at the walk of `objective` (the pilot reads what comes before).
func _at_walk(r: Run, n: int, objective: String, state: Dictionary = {}, skill: float = 0.7) -> WalkStep:
	var scene: LogScene = _scene(r, n, state)
	r.pilot_on = Autopilot.new(Autopilot.PilotPolicy.new("first", skill, "knight", 1.0))
	scene.pilot = r.pilot_on
	return _to_walk(r, objective, 12000)


# ------------------------------------------------------------------ 4.1

func _put(r: Run, x: float, y: float, settle: int = 20) -> void:
	r.scene.player.set_grid_position(x, y)
	_stand(r)
	for k: int in settle:
		_step(r)


## The coins lying now (grid points), in the walk's order.
func _coins(w: WalkStep) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for e: WalkStep.PickupEntity in w._pickups:
		out.append(SvProjection.Vec2.new(e.gx, e.gy))
	return out


## The sentiment a mini-game's result earned, from the effects the scene applied (the marvel's: THE FLEET LEAVING VENICE).
func _paid(scene: LogScene, marvel: String) -> Array[float]:
	var out: Array[float] = []
	for fx: Dictionary in scene.applied:
		var m: Variant = fx.get("marvel")
		if m != null and str(m).to_upper() == marvel:
			out.append(float(fx.get("sentiment", 0.0)))
	return out


func test_4_1_the_run_opens_on_the_stores_and_the_cut_cards_and_lines_are_gone() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	check(_drive(r, func() -> bool: return _finished(r), 60000, [0, 0]), "4.1 finishes")
	var ran: Array[String] = _beats(scene)
	check(ran[0] == STORES, "the first thing the player meets is the stores' walk, no card and no line before it (%s)" % ran[0])
	for gone: String in ["A FAMILIAR FACE", "THE DAY OF SAILING", "MIND THE DOGS", "THE SAIL FILLS", "WHEN THEY SING, MAN, YOU RAISE", "BISCUIT FROM THE OVENS"]:
		check(not _has_shown(scene, gone), "%s is not shown" % gone)
	# Watson's first order is said over him once (non-blocking: it is no step), and the objective carries it.
	check_eq(_count_of(_said(scene), WATSON_ORDER), 1, "Watson's first order, once")
	var order: Array = []
	for s: Array in scene.said:
		if s[0] == WATSON_ORDER:
			order = s
	check(str(order[3]) == "#d8d4c8", "in Watson's colour")
	var want: Array[String] = [STORES, "ALL ABOARD, MAN. NOW THEY SING.", BOW, SHIELD, "RhythmGame", STERN,
		"WHERE ARE WE GOING?", "WHERE THE DOGE STEERS, MAN.", SHIP_LINE]
	var got: Array[String] = []
	for b: String in ran:
		if b in want and (got.is_empty() or got[got.size() - 1] != b):
			got.append(b)
	check_eq(got, want, "the beats in order: stores, the call, the bow, the shield line, the parade, the stern, the question and the answer, the memory")
	check_eq(_count(_remembered(scene), SHIP_LINE), 1, "the ship's line is remembered once")
	_end(r)


func test_4_1_the_parade_pays_the_same_marvel_once_on_a_win_and_on_a_loss() -> void:
	for skill: float in [1.0, 0.0]:
		var r: Run = _begin()
		r.game.difficulty = "knight" if skill > 0.5 else "crusader"
		var scene: LogScene = _scene(r, 1)
		r.pilot_on = Autopilot.new(Autopilot.PilotPolicy.new("first", skill, "knight", 1.0))
		scene.pilot = r.pilot_on
		check(_drive(r, func() -> bool: return _finished(r), 90000, [0, 0]), "4.1 finishes at skill %.1f" % skill)
		var paid: Array[float] = _paid(scene, "THE FLEET LEAVING VENICE")
		check_eq(paid.size(), 1, "one marvel award at skill %.1f" % skill)
		check(paid[0] == 8.0 or paid[0] == 2.0, "8 won, 2 on going on after a loss (%.0f)" % paid[0])
		print("METRIC 4.1 skill %.1f: the parade paid %.0f" % [skill, paid[0]])
		check(_texts(scene).has(STERN), "the stern is reached")
		_end(r)


func test_4_1_each_district_holds_more_stores_than_the_quota_can_skip() -> void:
	var r: Run = _begin()
	var w: WalkStep = _at_walk(r, 1, STORES)
	var coins: Array[SvProjection.Vec2] = _coins(w)
	check_eq(coins.size(), 26, "26 stores lie")
	var west: int = 0
	var mid: int = 0
	var east: int = 0
	var south_water: int = 0
	for q: SvProjection.Vec2 in coins:
		if q.x < 18.0:
			west += 1
		elif q.x < 38.0:
			mid += 1
			if q.y >= 36.0:
				south_water += 1
		else:
			east += 1
	print("METRIC 4.1 stores: west %d, middle %d, east %d, water skins south of the lanes %d" % [west, mid, east, south_water])
	var skippable: int = 26 - 22
	check(west > skippable and mid > skippable and east > skippable, "no district can be left out: the quota is 22 of 26 (%d/%d/%d)" % [west, mid, east])
	check(south_water >= 7, "the seven water skins lie south of Jack's lane mouths (%d)" % south_water)
	_end(r)

# ------------------------------------------------------------------ 4.2

const STALLS: Array[String] = ["8", "2", "7"]
const THIRST: String = "(NOW I AM THIRSTY TOO.)"
const OOPS: String = "OOPS, MAN."


## The bucket on the stage now (the prop `bowl` the last beat places), or null.
func _bucket(r: Run) -> PropEntity:
	for e: Entity in r.scene.world.entities:
		if e is PropEntity and (e as PropEntity).kind == "bowl":
			return e as PropEntity
	return null


func _horses_at(scene: StoryScene) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for m: String in STALLS:
		out.append(scene.marker(m))
	return out


## Feeds the three horses in `order` (markers), hands over to the pilot at the last card, and stops with the bucket on the stage and
## the thirst line to read: [the bucket, the stall he fed last, where he stood].
func _feed_until_bucket(r: Run, order: Array[String]) -> bool:
	for k: int in order.size():
		var at: SvProjection.Vec2 = r.scene.marker(order[k])
		# Steers to the horse until its card cuts in (the pickup's radius is wider than the stop).
		var arrived: bool = false
		for n: int in 1500:
			if _walk(r.scene) == null:
				arrived = true
				break
			_steer(r, at.x, at.y)
			_step(r)
		_stand(r)
		if not arrived:
			print("DEBUG he did not reach %s: at (%.2f, %.2f)" % [order[k], r.scene.player.gx, r.scene.player.gy])
			return false
		if k < order.size() - 1:
			_read_on(r)
			if _walk(r.scene) == null:
				return false
	r.scene.pilot = r.pilot_on
	return _drive(r, func() -> bool: return _bucket(r) != null, 1500)


func test_4_2_the_bucket_goes_out_of_reach_after_every_last_stall_clean_or_rough() -> void:
	var orders: Array = [["8", "2", "7"], ["8", "7", "2"], ["2", "8", "7"], ["2", "7", "8"], ["7", "8", "2"], ["7", "2", "8"]]
	var crossings: Array = [[1.0, "knight", 4.0], [0.0, "crusader", 2.0]]
	for cr: Array in crossings:
		for o: Array in orders:
			var order: Array[String] = []
			for m: Variant in o:
				order.append(str(m))
			var label: String = "last %s after %s, skill %.0f" % [order[2], "/".join(order), float(cr[0])]
			var r: Run = _begin()
			r.game.difficulty = str(cr[1])
			var w: WalkStep = _at_walk(r, 2, FEED, {}, float(cr[0]))
			check(w != null, label + ": the feeding walk")
			if w == null:
				_end(r)
				continue
			var paid: Array[float] = []
			for fx: Dictionary in (r.scene as LogScene).applied:
				if fx.has("sentiment"):
					paid.append(float(fx["sentiment"]))
			check(paid.size() == 1 and (paid[0] == 4.0 or paid[0] == 2.0), label + ": the crossing paid once (%s)" % str(paid))
			var scene: LogScene = r.scene
			var hits_before: int = _sounds_of(r, "hit")
			if not _feed_until_bucket(r, order):
				check(false, label + ": the bucket appears after the last horse")
				_end(r)
				continue
			var b: PropEntity = _bucket(r)
			var p: Zampano = scene.player
			var horses: Array[SvProjection.Vec2] = _horses_at(scene)
			var from: SvProjection.Vec2 = SvProjection.Vec2.new(b.gx, b.gy)
			# Beside him, on his right unless the deck has no room, in the view, and drawn clear of every horse.
			var ds: SvProjection.Vec2 = SvProjection.grid_to_screen(from.x - p.gx, from.y - p.gy)
			check(absf(ds.x) > 20.0 and absf(ds.x) < 46.0 and absf(ds.y) < 16.0, label + ": beside him on the screen's width (%.0f, %.0f px)" % [ds.x, ds.y])
			check(_in_view(scene, from.x, from.y), label + ": the bucket is in the view")
			for h: SvProjection.Vec2 in horses:
				check(not _covered_by(from, h), label + ": not behind the horse at (%.1f, %.1f)" % [h.x, h.y])
			check(scene.world.map.is_walkable(floori(from.x), floori(from.y)), label + ": on the deck")
			var watson: Actor = scene.actor("watson")
			var seen_clong: Array = []
			# The scene goes on by itself: the thirst, the hit, the slide, CLONG., OOPS, MAN., the memory.
			check(_drive(r, func() -> bool: return _finished(r), 3000), label + ": the scene finishes")
			var said: Array[String] = _said(scene)
			check_eq(_count_of(said, "CLONG."), 1, label + ": one CLONG.")
			check_eq(_sounds_of(r, "hit") - hits_before, 1, label + ": one hit")
			var to: SvProjection.Vec2 = SvProjection.Vec2.new(b.gx, b.gy)
			var slid: float = JsMath.hypot(to.x - from.x, to.y - from.y)
			check(absf(slid - 1.1 * JsMath.SQRT2) < 1e-9 or absf(slid - 0.7 * JsMath.SQRT2) < 1e-9, label + ": the slide is the lawn's 1.1 along the screen's width (0.7 by the deck's edge): %.3f" % slid)
			check_near(SvProjection.grid_to_screen(to.x - from.x, to.y - from.y).y, 0.0, label + ": level with the screen")
			var beats: Array[String] = _beats(scene)
			var i_thirst: int = beats.find(THIRST)
			var i_oops: int = beats.find(OOPS)
			var i_memory: int = beats.find(BUCKET_LINE)
			check(i_thirst > 0 and i_oops > i_thirst and i_memory > i_oops, label + ": thirst, OOPS, MAN., the memory in order %s" % str(beats.slice(maxi(0, beats.size() - 5))))
			check_eq(_count(_remembered(scene), BUCKET_LINE), 1, label + ": the bucket's line is remembered once")
			# What is not there: no DRINK, no toll, no question, no extra explanation, no failed input.
			for t: String in _beats(scene) + _said(scene):
				check(not t.contains("YOU KNOW THE TOLL") and t != "DRINK" and not t.contains("DRINK?") and not t.contains("NOT YET"), label + ": no toll or DRINK in %s" % t)
			check(not _beats(scene).has("(HE DRAGS THE BUCKET JUST OUT OF REACH.) OOPS, MAN."), label + ": no narration of the trick")
			var asks: int = 0
			for e: Array in scene.ran:
				if e[0] == "AskStep":
					asks += 1
			check_eq(asks, 0, label + ": nothing is asked")
			check(JsMath.hypot(watson.gx - to.x, watson.gy - to.y) < 1.6, label + ": Watson stands by the bucket he moved")
			if o == orders[0] or o == orders[5]:
				print("METRIC 4.2 %s: paid %s, the bucket at (%.1f, %.1f) -> (%.1f, %.1f), he at (%.1f, %.1f)" % [label, str(paid), from.x, from.y, to.x, to.y, p.gx, p.gy])
			_end(r)


## The test's own rule for a bucket the horse covers (not Ch4's: a mutant of that rule must be caught): the horse is 40 px wide and
## 31 px tall on its feet; the bucket, 14 px wide, is hidden when its feet are at or behind the horse's feet on the screen and
## inside that body.
static func _covered_by(b: SvProjection.Vec2, h: SvProjection.Vec2) -> bool:
	var bx: float = (b.x - b.y) * 16.0
	var by: float = (b.x + b.y) * 8.0
	var hx: float = (h.x - h.y) * 16.0
	var hy: float = (h.x + h.y) * 8.0
	return absf(bx - hx) < 27.0 and by <= hy + 1.0 and by + 2.0 > hy - 31.0


## Wherever he stands round the last stall (the pickup's radius), the plan has the bucket, its slide and Watson on the deck, in
## the view, the bucket clear of every horse (or the first that fits when none is clear).
func test_4_2_the_plan_fits_all_round_each_stall() -> void:
	var r: Run = _begin()
	var w: WalkStep = _at_walk(r, 2, FEED)
	check(w != null, "the walk")
	var scene: LogScene = r.scene
	var horses: Array[SvProjection.Vec2] = _horses_at(scene)
	var clear: int = 0
	var worst: int = 0
	for s: String in STALLS:
		var c: SvProjection.Vec2 = scene.marker(s)
		for k: int in 8:
			var a: float = float(k) * PI / 4.0
			for rad: float in [0.25, 0.5]:
				var x: float = c.x + JsMath.cos(a) * rad
				var y: float = c.y + JsMath.sin(a) * rad
				_put(r, x, y, 2)
				var plan: Dictionary = Ch4.shove_plan(scene, horses)
				var from: SvProjection.Vec2 = plan["from"]
				var to: SvProjection.Vec2 = plan["to"]
				var at: SvProjection.Vec2 = plan["watson"]
				var label: String = "stall %s, %.0f deg, %.2f" % [s, a * 180.0 / PI, rad]
				var map: GameMap = scene.world.map
				check(map.is_walkable(floori(from.x), floori(from.y)) and map.is_walkable(floori(to.x), floori(to.y)) and map.is_walkable(floori(at.x), floori(at.y)), label + ": deck underfoot")
				check(not map.circle_blocked(at.x, at.y, Actor.CAST_RADIUS), label + ": Watson fits")
				check(_in_view(scene, from.x, from.y) and _in_view(scene, to.x, to.y) and _in_view(scene, at.x, at.y), label + ": all three in the view")
				var hidden: bool = false
				for h: SvProjection.Vec2 in horses:
					if _covered_by(from, h) or _covered_by(to, h):
						hidden = true
				if hidden:
					print("HIDDEN %s: he (%.2f,%.2f) bucket (%.2f,%.2f) -> (%.2f,%.2f)" % [label, x, y, from.x, from.y, to.x, to.y])
					worst += 1
				else:
					clear += 1
	print("METRIC 4.2 plans: %d of %d clear of every horse, %d with a horse drawn over the bucket" % [clear, clear + worst, worst])
	check_eq(worst, 0, "the bucket is never drawn behind a horse, wherever he stands at a stall")
	_end(r)

# ------------------------------------------------------------------ 4.1 arcs

func test_4_1_the_quay_arcs_are_laid_and_the_sweeps_keep_clear_of_jack() -> void:
	var r: Run = _begin()
	var w: WalkStep = _at_walk(r, 1, STORES)
	check(w != null, "the stores' walk begins")
	var forage: Forage = Forage.peek(r.scene)
	var laid: int = 0
	var near_jack: int = 0
	for k: int in Ch4.QUAY_ARCS.size():
		var q: SvProjection.Vec2 = Ch4.QUAY_ARCS[k]
		var found: bool = false
		for t: Items.Treat in forage._treats:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < 1e-6:
				laid += 1
				found = true
				if k != 0 and k != 1 and k != 8 and k != 9 and JsMath.hypot(q.x - JACK_AT[0], q.y - JACK_AT[1]) < 4.5:
					near_jack += 1
				break
		if not found:
			print("MISSING quay arc point (%.1f, %.1f)" % [q.x, q.y])
	print("METRIC 4.1 arcs: %d of %d laid, the stage holds %d treats" % [laid, Ch4.QUAY_ARCS.size(), forage._treats.size()])
	check(laid >= 14, "at least fourteen of the sixteen arc points are laid (%d)" % laid)
	check_eq(near_jack, 0, "no sweep point is inside Jack's cut-off range (4.5)")
	# Jack stands where the scene puts him, in the middle of the plaza between the two sweeps.
	var jack: Actor = r.scene.actor("errand41-4")
	check(jack != null and JsMath.hypot(jack.gx - JACK_AT[0], jack.gy - JACK_AT[1]) < 0.5, "Jack stands in the plaza")
	_end(r)


## The parade's bell and the trumpeter stay what they were: the stern walk is completed without a bark.
func test_4_1_the_trumpet_is_voluntary_the_stern_ends_the_walk_without_a_bark() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	check(_drive(r, func() -> bool: return _finished(r), 60000, [0, 0]), "finishes with no bark")
	check(not _said(scene).has("BAH!"), "no answer was asked for")
	_end(r)


# ------------------------------------------------------------------ 4.3

const SHIP_RECTS: Array = [[2.0, 2.0, 9.0, 16.0], [15.0, 4.0, 23.0, 18.0], [30.0, 2.0, 37.0, 16.0],
	[2.0, 22.0, 9.0, 36.0], [15.0, 24.0, 23.0, 38.0], [30.0, 22.0, 37.0, 36.0]]
const MARSHAL_ORDER: String = "BRING BACK BISCUIT, ROPE AND WATER SKINS."
const SQUALL_CARD: String = "A SQUALL / THE DECKS ARE CLOSE ENOUGH TO CROSS."


func test_4_3_the_ordinary_run_asks_four_men_then_the_marshal_and_rows_from_the_last_pickup() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3)
	check(_drive(r, func() -> bool: return _finished(r), 60000, [0, 0]), "4.3 finishes")
	var beats: Array[String] = _beats(scene)
	for gone: String in ["JACK IS ALREADY PLAYING DICE", "THE WIND HAS THROWN THE STORES", "KEEP THE HOST TOGETHER", "A SQUALL IN THE NIGHT",
			"A CROWDED DECK", "ZARA. A CITY ON THIS COAST", "GOOD. THAT IS WHAT KEEPING"]:
		check(not _has_shown(scene, gone), "%s is not shown" % gone)
	var want: Array[String] = ["EVERYBODY KNOWS. NOBODY AGREES.", ASK_FOUR, ASK_MARSHAL, "WE AGREED TO TAKE ZARA FOR VENICE. THE DOGE WILL WAIT FOR HIS MONEY.",
		"AND JERUSALEM?", "IF THE HOST BREAKS UP, NOBODY GOES ANYWHERE.", SQUALL_CARD, SQUALL, "THAT IS WHAT HOLDS US TOGETHER. BISCUIT.",
		"RhythmGame", "ZARA / THE EVE OF SAINT MARTIN, 1202", FIVE_LINE]
	var got: Array[String] = []
	for b: String in beats:
		if b in want and (got.is_empty() or got[got.size() - 1] != b):
			got.append(b)
	check_eq(got, want, "the beats in order")
	# The rumours are each at their man, in their words, and each said once.
	for line: String in ["BABYLON. THAT IS EGYPT, MY COUSIN SAYS.", "ALEXANDRIA. THE RICHEST PORT IN THE WORLD.", "JERUSALEM! BY TUESDAY! I HEARD IT FROM A COOK!",
			"NOWHERE, UNTIL THE DEBT IS PAID."]:
		check(_has_shown(scene, line), "the rumour: %s" % line)
	check_eq(_count_of(_said(scene), MARSHAL_ORDER), 1, "the marshal's one order, said once over him")
	check(bool((scene.state["flags"] as Dictionary).get("heardZara", false)), "heardZara is set once the marshal has spoken")
	check_eq(_count(_remembered(scene), FIVE_LINE), 1, "the fifth destination is remembered once")
	# The place card lands after the last stroke (after the rowing), the marshal's line before it.
	check(beats.find("RhythmGame") < beats.find("ZARA / THE EVE OF SAINT MARTIN, 1202"), "the card after the rowing")
	_end(r)


func test_4_3_the_four_men_stand_along_the_deck_and_the_marshal_is_not_reached_before_them() -> void:
	var r: Run = _begin()
	var w: WalkStep = _at_walk(r, 3, ASK_FOUR)
	check(w != null, "the first walk begins")
	var spots: Array[SvProjection.Vec2] = _coins(w)
	check_eq(spots.size(), 4, "four men to ask")
	var lo: float = 1000.0
	var hi: float = -1000.0
	for k: int in spots.size():
		lo = minf(lo, spots[k].y)
		hi = maxf(hi, spots[k].y)
		for j: int in range(k + 1, spots.size()):
			check(JsMath.hypot(spots[k].x - spots[j].x, spots[k].y - spots[j].y) >= 3.0, "two men are not within three tiles of each other")
	print("METRIC 4.3 rumours: the four spots span %.1f tiles of the deck (y %.1f to %.1f)" % [hi - lo, lo, hi])
	check(hi - lo >= 7.0, "the four stand along the deck, not in a knot (%.1f tiles)" % (hi - lo))
	# He goes straight to the bow first: nothing is said by the marshal, the walk is still the four men's.
	var scene: LogScene = r.scene
	var marshal: Vec2Holder = Vec2Holder.new(scene.marker("3"))
	_put(r, marshal.v.x, marshal.v.y + 0.4, 30)
	check(_walk(scene) != null and str(_walk(scene)._def.get("objective")) == ASK_FOUR, "still asking the four")
	check(not (scene.state["flags"] as Dictionary).has("heardZara"), "no Zara yet")
	for e: Array in scene.ran:
		check(str(e[1]) != "WE AGREED TO TAKE ZARA FOR VENICE. THE DOGE WILL WAIT FOR HIS MONEY.", "the marshal has not spoken")
	# The four, bow-most first, and then the marshal (he is already at the bow).
	var order: Array[SvProjection.Vec2] = spots.duplicate()
	order.reverse()
	for q: SvProjection.Vec2 in order:
		var stopped: bool = false
		for n: int in 1500:
			if _walk(scene) == null:
				stopped = true
				break
			_steer(r, q.x, q.y)
			_step(r)
		_stand(r)
		check(stopped, "he reaches the man at (%.1f, %.1f)" % [q.x, q.y])
		_read_on(r)
	var again: bool = _drive(r, func() -> bool: return _walk(scene) != null and str(_walk(scene)._def.get("objective")) == ASK_MARSHAL, 600)
	check(again, "only then the marshal's walk begins")
	_end(r)


class Vec2Holder extends RefCounted:
	var v: SvProjection.Vec2

	func _init(p_v: SvProjection.Vec2) -> void:
		v = p_v


func test_4_3_every_ship_holds_a_store_and_the_planks_are_laid_with_treats() -> void:
	var r: Run = _begin()
	var w: WalkStep = _at_walk(r, 3, SQUALL)
	check(w != null, "the squall's walk begins")
	var coins: Array[SvProjection.Vec2] = _coins(w)
	check_eq(coins.size(), 19, "nineteen stores lie, eighteen are needed")
	var per: Array[int] = [0, 0, 0, 0, 0, 0]
	for q: SvProjection.Vec2 in coins:
		per[(0 if q.x < 12.0 else (1 if q.x < 27.0 else 2)) + (3 if q.y >= 20.0 else 0)] += 1
	print("METRIC 4.3 stores by ship (upper left, middle, right; lower left, middle, right): %s" % str(per))
	for k: int in per.size():
		check(per[k] >= 1, "ship %d holds a store" % k)
	check_eq(per[0] + per[1] + per[2] + per[3] + per[4] + per[5], 19, "all nineteen are on a ship")
	var forage: Forage = Forage.peek(r.scene)
	var laid: int = 0
	for q: SvProjection.Vec2 in Ch4.DECK_ARCS:
		var found: bool = false
		for t: Items.Treat in forage._treats:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < 1e-6:
				laid += 1
				found = true
				check(r.scene.world.map.is_walkable(floori(q.x), floori(q.y)), "legal ground at %s" % str(q))
				break
		if not found:
			print("MISSING arc point (%.1f, %.1f)" % [q.x, q.y])
	print("METRIC 4.3 arcs: %d of %d laid, the stage holds %d treats" % [laid, Ch4.DECK_ARCS.size(), forage._treats.size()])
	check(laid >= 11, "at least eleven of the fifteen plank points are laid (%d)" % laid)
	# Watson squats on the lower right ship, and no plank point is inside the range of his trick.
	var watson: Actor = r.scene.actor("errand43-4")
	check(watson != null, "Watson is on the stage")
	if watson != null:
		for q: SvProjection.Vec2 in Ch4.DECK_ARCS:
			check(JsMath.hypot(q.x - watson.gx, q.y - watson.gy) >= 4.5, "a plank point %s is not on his squat" % str(q))
	check_eq(_count_of(_said(r.scene), MARSHAL_ORDER), 1, "the marshal's order, once")
	_end(r)


func test_4_3_the_new_cards_fit_the_view_upright_and_sideways() -> void:
	var cards: Array = [["A SQUALL", "THE DECKS ARE CLOSE ENOUGH TO CROSS."], ["ZARA", "THE EVE OF SAINT MARTIN, 1202"]]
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
			check(bottom < layer.tap.position.y, "%s: above the TAP line" % label)
			layer.root.free()
	_end(r)

# ------------------------------------------------------------------ the split


## One whole run of each of the three scenes by the autopilot ("first" answers): the walk's seconds (the player in control), the
## mini-games' seconds, the seconds on a card or a line (reading), the rest, the lines, cards and questions the player is shown and
## their words, the Treats eaten. Printed as `SPLIT ...`; the checks are only that each finishes. Run only with SV_SPLIT=1 in the
## environment (the run log quotes it; `npm test` skips it).
func test_the_split_of_each_scenes_time_is_measured() -> void:
	if OS.get_environment("SV_SPLIT") == "":
		return
	var only: String = OS.get_environment("SV_ONLY")
	for n: int in [1, 2, 3]:
		if only != "" and only != str(n):
			continue
		var r: Run = _begin()
		var scene: LogScene = _scene(r, n)
		var done: bool = _drive(r, func() -> bool: return _finished(r), 60000, [0, 0])
		check(done, "4.%d finishes" % n)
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
		print("SPLIT 4.%d: walk %.1f s, games %.1f s, reading %.1f s, other %.1f s | %d lines, %d cards, %d questions, %d words | treats eaten %d" % [
			n, r.active * DT, r.played * DT, r.reading * DT, r.other * DT, says, cards, asks, words, _eaten(scene)])
		var parts: Array[String] = []
		for k: String in r.by_walk:
			parts.append("%s %.1f" % [k, int(r.by_walk[k]) * DT])
		print("WALKS 4.%d: %s" % [n, " | ".join(parts)])
		_end(r)
