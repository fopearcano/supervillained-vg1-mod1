extends TestCase
## Godot-only (SV-Bowl prompt 04, Venice and the debt): scenes 3.1 to 3.4 as the player plays them, the real scripts on real stages with
## scripted input (the model is test_vow_and_armour.gd: the stick through `input.override`, presses through `input.trigger`, the
## autopilot where a scene is only to be got through). The numbers it prints (`METRIC ...`, `SPLIT ...`) are what the run log quotes;
## the checks do not depend on them. SV_SLOW=1 runs the whole-scene checks, SV_SPLIT=1 the autopilot's split measurement.

const SCRATCH: String = "user://test-storage/venice-debt/"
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


## Scene 3.`n` (1 to 4), made and entered (the campaign as `state`, or a new one); the autopilot attached.
func _scene(r: Run, n: int, state: Dictionary = {}, w: float = 216.0, h: float = 400.0) -> LogScene:
	var chapter: CampaignTypes.ChapterDef = Chapters.CHAPTERS[2]
	var sub: CampaignTypes.SubLevelDef = chapter.sub_levels[n - 1]
	check_eq(sub.id, "3.%d" % n, "the sub-level")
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
		if cur is WalkStep:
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



func _pug(r: Run) -> Actor:
	return r.scene.actor("errand32-1")


func _toll(r: Run) -> Toll.TollState:
	return _pug(r).foe.toll


## The coins lying now (grid points), in the walk's order.
func _coins(w: WalkStep) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for e: WalkStep.PickupEntity in w._pickups:
		out.append(SvProjection.Vec2.new(e.gx, e.gy))
	return out


func _put(r: Run, x: float, y: float, settle: int = 20) -> void:
	r.scene.player.set_grid_position(x, y)
	_stand(r)
	for k: int in settle:
		_step(r)


## Waits out the toll's first countdown (COMBAT.TOLL.FIRST) far from the pug, then looks for somewhere to stand where he sets off
## at once: a denier within his reach, TARGET_MIN to SEEN from the dog and in the view, the dog between MIN and RANGE of him. The
## places tried are the ones round the deniers within his reach of where he stands. Whether one was found (the toll has started, he stands
## there).
func _stage_toll(r: Run, w: WalkStep) -> bool:
	for k: int in int(Config.COMBAT.TOLL.FIRST / DT) + 20:
		_stand(r)
		_step(r)
	var map: GameMap = r.scene.world.map
	var pug_at: SvProjection.Vec2 = SvProjection.Vec2.new(_pug(r).gx, _pug(r).gy)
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
				# The camera centred on him, as it settles: the view the toll will look through.
				var s: SvProjection.Vec2 = SvProjection.grid_to_screen(x, y)
				var there: Depth.Rect = Depth.Rect.new(s.x - view.w / 2.0, s.y - view.h / 2.0, view.w, view.h)
				if Toll.toll_target(map, pug_at, SvProjection.Vec2.new(x, y), Toll.stores_in_view(spare, there)) == null:
					continue
				_put(r, x, y, 1)
				for k: int in 30:
					if _toll(r).phase != "ready":
						return true
					_step(r)
				# Not here: back to where nothing can happen, the camera with him, and on to the next place.
				_put(r, SAFE[0], SAFE[1], 60)
				pug_at = SvProjection.Vec2.new(_pug(r).gx, _pug(r).gy)
	return false


## Steps until the pug's toll leaves `ready` (a toll starts) or `limit`.
func _until_toll_starts(r: Run, limit: int = 600) -> bool:
	for k: int in limit:
		if _toll(r).phase != "ready":
			return true
		_step(r)
	return _toll(r).phase != "ready"



const SAFE: Array[float] = [46.5, 21.5]
const FOLLOW: String = "FOLLOW PIERRE."
const LOOK: String = "LOOK AT THE SHIPS."
const BERTHS: String = "COUNT THE EMPTY BERTHS."
const SHIPS_LINE: String = "THERE WERE SHIPS, AND THEY WERE TALLER THAN THE CHURCH."
const BOWL_LINE: String = "THERE WAS A BOWL, AND IT WAS ALWAYS EMPTY."
const WEEP_LINE: String = "I WAS WEEPING VERY WELL, IN SOMEBODY ELSE'S STORY."
const ZARA_LINE: String = "FIRST ZARA."
## The campanile's bell, as Ch3 hangs it.
const BELL: Array[float] = [13.0, 53.0]


# ------------------------------------------------------------------ 3.1

## What the run showed in words, in order (the steps with no words of their own left out).
func _texts(scene: LogScene) -> Array[String]:
	var out: Array[String] = []
	for s: String in _shown(scene):
		if s != "":
			out.append(s)
	return out


func _has_said(scene: LogScene, text: String) -> bool:
	return _said_texts(scene).has(text)


## The whole scene by the autopilot: what it shows, in order.
func test_3_1_the_ordinary_run_shows_the_cards_the_lines_and_keeps_the_book() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	var before: float = _meter(scene, "sentiment")
	check(_drive(r, func() -> bool: return _finished(r), 60 * 240, []), "the scene finishes")
	var shown: Array[String] = _shown(scene)
	check(not _has_shown(scene, "STAY BEHIND ME"), "Pierre's opening speech is gone")
	check(not _has_shown(scene, "HIS BOOK OF MARVELS"), "the long book tutorial is gone")
	var at_book: int = shown.find("WONDERS BOOK / LOOK TO RECORD A MARVEL.")
	var at_look: int = shown.find(LOOK)
	check(at_book >= 0 and at_look == at_book + 1, "the Book's one cue, then the walk of the ships: %s" % str(shown))
	check_eq(shown.find(FOLLOW), 0, "the first thing the scene does is the walk behind Pierre")
	var turn: int = shown.find("NOW TURN AROUND. COUNT THE EMPTY BERTHS.")
	check(turn > at_look and shown.find(BERTHS) == turn + 1, "Pierre's turn-around line, kept as written, then the berths")
	check(shown.find("THE SHIPS WERE ALL HERE / TOO FEW MEN CAME TO PAY.") > turn, "the card of the empty berths")
	check(not _has_shown(scene, SHIPS_LINE), "the remembered line is not shown as a line")
	check_eq(_count(_remembered(scene), SHIPS_LINE), 1, "it is in the Book, once")
	var items: Array = (scene.state["book"] as Dictionary)["items"]
	check(items.has("THE WONDERS BOOK"), "THE WONDERS BOOK item")
	var marvels: Array = (scene.state["book"] as Dictionary)["marvels"]
	check_eq(marvels.size(), 3, "all three marvels")
	for m: String in ["THE HORSE TRANSPORTS", "THE GALLEYS", "THE GREAT SHIPS"]:
		check(marvels.has(m), m)
	check_near(_meter(scene, "sentiment") - before, 9.0, "+3 Sentiment a marvel")
	for line: String in ["HALF A LOAF TODAY. THE COOK SAYS TOMORROW TOO.", "THEY BUILT IT ALL FOR US. EVERY PLANK.", "WE WAIT HERE UNTIL WE ARE TOLD."]:
		check_eq(_count(scene.said, line), 1, "Pierre on the way: %s" % line)
	var berth_labels: int = 0
	for s: String in ["AN EMPTY BERTH", "ANOTHER EMPTY BERTH", "EMPTY, EMPTY, EMPTY"]:
		berth_labels += _count(scene.said, s)
	check_eq(berth_labels, 3, "all three empty berths are named when counted")
	_metric("3.1 whole", r)
	_end(r)


## The bell: heard from the start (its caption over him), its caption over the campanile whenever the tower is in the view, on
## the three screen shapes, with the bell's own sound each time.
func test_3_1_the_bell_is_captioned_over_the_tower_when_the_tower_is_in_view() -> void:
	for view: Array in VIEWS:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 1, {}, float(view[0]), float(view[1]))
		check(_drive(r, func() -> bool: return _walk(scene) != null, 600), "the walk begins")
		scene.pilot = null
		_stand(r)
		var label: String = "%dx%d" % [int(view[0]), int(view[1])]
		# From the start the tower is far off: the CLONG. is over him.
		for k: int in 60 * 4:
			_step(r)
		check(_count(scene.said, "CLONG.") >= 1, "%s: the bell rings from the start" % label)
		var firsts: Array = scene.said.filter(func(s: Array) -> bool: return s[0] == "CLONG.")
		var first: Array = firsts[0]
		check(JsMath.hypot(float(first[1]) - scene.player.gx, float(first[2]) - scene.player.gy) < 1.5, "%s: heard, not seen: over him" % label)
		check(not _in_view(scene, BELL[0], BELL[1]), "%s: the tower is out of the view from the start" % label)
		# Walking up the Piazza: the tower comes into the view and the bell rings at once, over the tower.
		var rang_at: int = scene.said.size()
		var came: bool = false
		for wp: Array in [[21.5, 11.5], [10.5, 15.5], [10.5, 25.5], [4.5, 32.5], [3.5, 47.5], [5.5, 54.0], [10.5, 54.5], [13.5, 53.5]]:
			for k: int in 1500:
				if JsMath.hypot(float(wp[0]) - scene.player.gx, float(wp[1]) - scene.player.gy) < 0.4:
					break
				_steer(r, float(wp[0]), float(wp[1]))
				_step(r)
				for e: Variant in scene.said.slice(rang_at):
					var s: Array = e
					if s[0] == "CLONG." and absf(float(s[1]) - BELL[0]) < 1e-6 and absf(float(s[2]) - BELL[1]) < 1e-6:
						came = true
				if came:
					break
			if came:
				break
		check(came, "%s: a CLONG. over the tower" % label)
		check(_in_view(scene, BELL[0], BELL[1]), "%s: and the tower is in the view when it rings" % label)
		check(r.sounds.played.count("clang") >= _count(scene.said, "CLONG."), "%s: the bell's own sound with each CLONG." % label)
		_end(r)


## The bell's words are never drawn under the arrow to Pierre or under his name, standing still or walking about, while the bell
## keeps its time; clear of them they are read as ever.
func test_3_1_the_bell_has_no_words_under_the_arrow_or_his_name() -> void:
	for view: Array in VIEWS:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 1, {}, float(view[0]), float(view[1]))
		check(_drive(r, func() -> bool: return _walk(scene) != null, 600), "the walk begins")
		scene.pilot = null
		_stand(r)
		var w: WalkStep = _walk(scene)
		var at: String = "%dx%d" % [int(view[0]), int(view[1])]
		var worded: int = 0
		var bare: int = 0
		var under: int = 0
		var most: int = 0
		var rung: int = r.sounds.played.count("clang")
		var steps: int = 0
		# Pierre stays far up to the right: his arrow and his name are at the view's top right corner. The dog goes where the tower's
		# words come from the middle of the view up to his name, stay, and go back (`off`: how far the tower is from there, 47 px
		# under the name's middle: the words are said 40 px over it and rise 7).
		var tower: SvProjection.Vec2 = SvProjection.grid_to_screen(BELL[0], BELL[1])
		var off: SvProjection.Vec2 = SvProjection.Vec2.new(0, 0)
		for leg: Array in [[0.0, 0.0], [0.0, 1.0], [1.0, 1.0], [1.0, 0.0]]:
			if leg[1] > leg[0]:
				var cam: Depth.Rect = scene.world.camera.view_rect()
				var name_at: Vector2 = w._arrow._caption.position
				off = SvProjection.Vec2.new(name_at.x - (tower.x - cam.x), name_at.y + 47 - (tower.y - cam.y))
			for k: int in 420:
				var f: float = leg[0] + (leg[1] - leg[0]) * float(k) / 420.0
				var g: SvProjection.Vec2 = SvProjection.screen_to_grid(tower.x - off.x * f, tower.y + 30 - off.y * f)
				scene.player.set_grid_position(g.x, g.y)
				var said: int = _count(scene.said, "CLONG.")
				_step(r)
				steps += 1
				var up: Popups.PopupEntry = null
				var many: int = 0
				for p: Popups.PopupEntry in scene.popups._live:
					if p.key.begins_with("CLONG."):
						up = p
						many += 1
				most = maxi(most, many)
				if _count(scene.said, "CLONG.") > said:
					worded += int(up != null)
					bare += int(up == null)
				if up != null:
					# The letters as drawn (their node's place), one step of the camera's to spare.
					var v: Depth.Rect = scene.world.camera.view_rect()
					var sz: Popups.Size = up.size()
					under += int(w.w.pointer_over.call(Depth.Rect.new(up.obj.position.x - v.x - sz.w / 2 + 2, up.obj.position.y - v.y - sz.h + 2, sz.w - 4, sz.h - 4)))
		check_eq(under, 0, "%s: steps with the words under it" % at)
		check_eq(most, 1, "%s: one CLONG. up at a time" % at)
		check(bare >= 1 and worded >= 1, "%s: rung without words %d times, with them %d" % [at, bare, worded])
		var rings: int = r.sounds.played.count("clang") - rung
		var due: int = int(steps / 60.0 / Config.STORY.BELL_EVERY)
		check(rings >= due and rings <= due + 2, "%s: %d strokes in %d steps" % [at, rings, steps])
		_end(r)


## The stroke at the tower's first sight comes at once, the last one's words still up over the dog: they go as it is said (nobody
## watched them any more, and PIERRE WAITS came up over them).
func test_3_1_the_stroke_at_the_tower_s_first_sight_takes_the_last_one_s_words_away() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	check(_drive(r, func() -> bool: return _walk(scene) != null, 600), "the walk begins")
	scene.pilot = null
	_stand(r)
	var up: Callable = func() -> Array:
		return scene.popups._live.filter(func(p: Popups.PopupEntry) -> bool: return p.key.begins_with("CLONG."))
	while up.call().is_empty() and r.steps < 2000:
		_step(r)
	var first: Popups.PopupEntry = up.call()[0]
	check(first.life > 1.0 and not _in_view(scene, BELL[0], BELL[1]), "just said over him, the tower far off")
	# Beside the tower the next moment, Pierre with him (no arrow).
	for k: int in 40:
		scene.actor("sbrim").set_grid_position(13.5, 52.5)
		scene.player.set_grid_position(13.5, 53.5)
		_step(r)
		check(up.call().size() <= 1, "step %d: one at a time" % k)
		if first.life <= 0:
			break
	check(up.call().size() == 1 and up.call()[0] != first, "the tower's own words up, the first ones gone")
	_end(r)


## The three stops in reverse order, the pulley skipped and then played: both reach the Book and the three empty berths.
func test_3_1_any_order_of_piers_with_or_without_the_pulley_opens_the_book_and_reaches_the_berths() -> void:
	for pulley: bool in [false, true]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 1)
		var w: WalkStep = _to_walk(r, LOOK, 6000, [])
		check(w != null, "the walk of the ships begins")
		if w == null:
			_end(r)
			return
		check(((scene.state["book"] as Dictionary)["items"] as Array).has("THE WONDERS BOOK"), "the Book is in his hands before the first look")
		check_eq(CarrySteps.carrying(scene), null, "nothing carried")
		# Reverse: the third pier, the second, the first.
		check(_go_all(r, [[22.5, 52.5], [22.5, 65.5], [26.5, 65.5]], 0.5), "the third pier")
		if pulley:
			check(_go_all(r, [[22.5, 65.5], [22.5, 70.5], [24.6, 71.5]], 0.5), "out onto the pulley's pier")
			_stand(r)
			scene.player.set_grid_position(25.6, 71.5)
			for k: int in 30:
				_step(r)
			r.game.input.trigger("action")
			for k: int in 30:
				_step(r)
			check(_has_said(scene, "EE-YIK!"), "the pulley squeaks when played")
			_go_all(r, [[22.5, 70.5], [22.5, 65.5]], 0.5)
		else:
			_go_all(r, [[22.5, 65.5]], 0.5)
		check(_go_all(r, [[22.5, 57.5], [26.5, 57.5]], 0.5), "the second pier")
		check(_go_all(r, [[22.5, 57.5], [22.5, 48.5], [26.5, 48.5]], 0.5), "the first pier")
		# Pierre's line is read (the autopilot dismisses it), then the berths are his.
		scene.pilot = r.pilot_on
		check(_drive(r, func() -> bool:
			var ww: WalkStep = _walk(scene)
			return ww != null and str(ww._def.get("objective")) == BERTHS, 1200, []), "the walk of the berths begins (pulley %s)" % str(pulley))
		check_eq(((scene.state["book"] as Dictionary)["marvels"] as Array).size(), 3, "three marvels (pulley %s)" % str(pulley))
		scene.pilot = null
		check(_go_all(r, [[22.5, 48.5], [22.5, 29.5], [26.5, 29.5]], 0.5), "the first berth")
		check(_go_all(r, [[22.5, 29.5], [22.5, 11.5], [26.5, 11.5]], 0.5), "the second berth")
		check(_go_all(r, [[22.5, 11.5], [22.5, 2.5], [26.5, 2.5]], 0.5), "the last berth")
		check(_drive(r, func() -> bool: return _finished(r), 3000, []), "the scene finishes (pulley %s)" % str(pulley))
		for s: String in ["AN EMPTY BERTH", "ANOTHER EMPTY BERTH", "EMPTY, EMPTY, EMPTY"]:
			check_eq(_count(scene.said, s), 1, "%s once (pulley %s)" % [s, str(pulley)])
		check_eq(_count(_remembered(scene), SHIPS_LINE), 1, "the remembered line once (pulley %s)" % str(pulley))
		_end(r)


## The card of the last ship he looks at is heard too, whichever it is.
func test_3_1_the_card_of_the_last_ship_is_heard_too() -> void:
	const CARDS: Dictionary = {"1": "THE HORSE TRANSPORTS / UISSIERS. HORSES WALK IN THE SIDE DOOR. KNIGHTS WILL RIDE OUT.",
		"2": "THE GALLEYS / LONG, LOW AND ALL OARS", "3": "THE GREAT SHIPS / TALLER THAN THE CHURCH AT HOME"}
	for order: Array in [["1", "2", "3"], ["3", "1", "2"], ["2", "3", "1"]]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 1)
		check(_to_walk(r, LOOK, 6000, []) != null, "%s: the walk of the ships" % str(order))
		var before: float = _meter(scene, "sentiment")
		for m: String in order:
			var at: SvProjection.Vec2 = scene.marker(m)
			_put(r, at.x, at.y, 3)
			check(_inner(scene) is CardSteps.CardStep and _texts(scene).back() == CARDS[m], "%s: %s is up" % [order, CARDS[m]])
			for k: int in 60:
				_step(r)
			check_eq(_texts(scene).back(), CARDS[m], "%s: and stays up" % str(order))
			for k: int in 200:
				if k % 4 == 0:
					r.game.input.trigger("confirm")
				_step(r)
				if not _inner(scene) is CardSteps.CardStep:
					break
		scene.pilot = r.pilot_on
		check(_drive(r, func() -> bool:
			var ww: WalkStep = _walk(scene)
			return ww != null and str(ww._def.get("objective")) == BERTHS, 1200, []), "%s: then the berths" % str(order))
		check_near(_meter(scene, "sentiment") - before, 9.0, "%s: +3 each, once" % str(order))
		_end(r)


## The treats the scene reserved for the stage: eight arc points, legal ground, and the same eleven in all.
func test_3_1_the_quay_arcs_are_laid_on_legal_ground() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	check(_drive(r, func() -> bool: return _walk(scene) != null, 600), "the walk begins")
	var forage: Forage = Forage.peek(scene)
	var laid: int = 0
	for q: SvProjection.Vec2 in Ch3.QUAY_ARCS:
		for t: Items.Treat in forage._treats:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < 1e-6:
				laid += 1
				check(scene.world.map.is_walkable(floori(q.x), floori(q.y)), "legal ground at %s" % str(q))
				break
	check(laid >= 7, "at least seven of the eight arc points are laid (%d)" % laid)
	# The nominal count of the stage (19), of which the arcs take eight and the rest are laid as before: the baseline's own placement
	# laid eleven of the nineteen (it under-fills with its clusters), so the stage holds more treats now.
	check(forage._treats.size() >= 11 and forage._treats.size() <= 19, "the stage's own treats in all (%d)" % forage._treats.size())
	# The ones leading to the pulley are south of the last pier.
	var south: int = 0
	for t: Items.Treat in forage._treats:
		if t.gy > 66.0 and t.gx > 21.0:
			south += 1
	check(south >= 4, "a trail runs on past the last pier towards the pulley (%d)" % south)
	_end(r)


# ------------------------------------------------------------------ 3.2

const TENTS: String = "TAKE THE BOWL ROUND SIX TENTS."
const SHOW: String = "SHOW THE MARSHAL THE BOWL."
const FARES: String = "COLLECT FARES ACROSS THE ISLAND."
const LORDS: String = "TAKE THE GREAT LORDS' PLATE."
const HAND: String = "HAND THE BOWL TO THE MARSHAL."
const TOLL_GO: String = "SIGNOR VILLANO. YOU KNOW THE TOLL."
const BOWL: String = "COLLECTING BOWL"


## The whole scene by the autopilot: the cards and lines in order, the bowl in his keeping at every walk, both counts and the
## shortfall, and the purse as it was.
func test_3_2_the_bowl_is_kept_through_every_walk_and_both_counts_stay_distinct() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var coins: float = float(scene.state["coins"])
	var carrying: Dictionary = {}
	var order: Array[String] = []
	var done: bool = false
	for k: int in 60 * 400:
		_drive(r, func() -> bool: return false, 1, [])
		var w: WalkStep = _walk(scene)
		if w != null:
			var obj: String = str(w._def.get("objective"))
			if not carrying.has(obj):
				carrying[obj] = CarrySteps.carrying(scene)
				order.append(obj)
		if _finished(r):
			done = true
			break
	check(done, "the scene finishes")
	for obj: String in [TENTS, SHOW, FARES, LORDS, HAND]:
		check(carrying.has(obj), "the walk %s ran" % obj)
		check_eq(carrying.get(obj), BOWL, "the bowl is kept at %s" % obj)
	check_eq(order, [TENTS, SHOW, FARES, LORDS, HAND], "the five walks, in order")
	check_eq(CarrySteps.carrying(scene), null, "the bowl is put down at the end")
	var shown: Array[String] = _shown(scene)
	check_eq(shown.find("I SIGNED FOR 85,000 MARKS. WHERE IS MY ARMY?"), 0, "the Marshal's one opening line, first")
	for gone: String in ["A MARK IS NOT A COIN", "THE WHOLE ARMY DID NOT COME", "THE ISLAND OF SAINT NICHOLAS", "THE DOGE HAS MEN ON THE ISLAND",
			"AMONG THE ISLAND DOGS", "A FULL BOWL, AND NOT HALF", "THIS IS THE FAULT OF THE MEN"]:
		check(not _has_shown(scene, gone), "gone: %s" % gone)
	var correction: int = shown.find("SIX TENTS? THE WHOLE ISLAND, LITTLE KNIGHT.")
	var fifty: int = shown.find("50,000 STILL OWED / BY CLARI'S COUNT")
	var thirty_six: int = shown.find("36,000 STILL OWED / BY CLARI'S COUNT")
	var thirty_four: int = shown.find("THIRTY-FOUR THOUSAND STILL OWED.")
	check(shown.find(SHOW) < correction and correction < shown.find(FARES), "the correction comes at the first handoff, before the fares")
	check(shown.find(FARES) < fifty and fifty < shown.find(LORDS), "Clari's 50,000 after the island")
	check(shown.find(LORDS) < thirty_six and thirty_six < shown.find(HAND), "Clari's 36,000 after the lords")
	check(shown.find(HAND) < thirty_four, "the Marshal's 34,000 only at the handoff, after the walk back")
	check_eq(shown.find("I COUNTED THIRTY-SIX."), thirty_four + 1, "Zampano's count answers it")
	check_eq(shown.find("THEN ONE OF US IS WRONG, AND IT IS NOT THE ONE WHO SIGNED."), thirty_four + 2, "the retort about who signed")
	check_near(float((scene.state["flags"] as Dictionary)["shortfall"]), 36000.0, "Clari's count is the saved shortfall")
	check_eq(_count(scene.noticed, "AGAIN. THE GREAT LORDS THIS TIME. TAKE THEIR PLATE."), 1, "the third order, once, as the round begins")
	check_eq(_count(_remembered(scene), BOWL_LINE), 1, "the empty-bowl memory once")
	check_eq(shown.back(), BOWL_LINE, "and it is the last line, as it was")
	check_near(float(scene.state["coins"]), coins, "no fare reached the purse")
	var lords: int = 0
	var tents: int = 0
	for s: String in _said_texts(scene):
		lords += 1 if s.begins_with("A LORD: ") else 0
		tents += 1 if s == "A PILGRIM: WHAT HE HAS" else 0
	check_eq(lords, 5, "the five lords gave up their plate")
	check(tents >= 6, "the six tents paid (%d)" % tents)
	_metric("3.2 whole", r)
	_end(r)


## The island: thirty fares as the seed has always put them (a layout by five camps was tried and shortened the walk), twenty-six to
## find, the squires in the pug's pitch.
func test_3_2_thirty_fares_twenty_six_to_find_eight_in_the_pugs_pitch() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var w: WalkStep = _to_walk(r, FARES, 8000, [])
	if w == null:
		_end(r)
		return
	check_eq(_coins(w).size(), 30, "thirty fares lie")
	check_near(w._need, 26.0, "twenty-six to find")
	var coin: Array[SvProjection.Vec2] = _coins(w)
	var seen: Dictionary = {}
	var squires: int = 0
	for q: SvProjection.Vec2 in coin:
		var key: String = "%.2f,%.2f" % [q.x, q.y]
		check(not seen.has(key), "no two fares on one spot")
		seen[key] = true
		check(scene.world.map.is_walkable(floori(q.x), floori(q.y)), "a fare on legal ground")
		if q.x >= 55.0 and q.x < 64.0 and q.y >= 13.0 and q.y < 23.0:
			squires += 1
	check(squires >= 8, "at least the eight squires lie in the pug's pitch (%d)" % squires)
	# The pug's reach holds the contested ones.
	var near_pug: int = 0
	var pug: Actor = _pug(r)
	for q: SvProjection.Vec2 in coin:
		if JsMath.hypot(q.x - pug.gx, q.y - pug.gy) <= Config.COMBAT.TOLL.REACH:
			near_pug += 1
	check(near_pug >= 4, "fares within the pug's reach (%d)" % near_pug)
	# The fares cross the island: from the precinct in the west to the second battalion in the east.
	var west: bool = false
	var east: bool = false
	for q: SvProjection.Vec2 in coin:
		west = west or q.x < 24.0
		east = east or q.x > 55.0
	check(west and east, "fares in the west and in the east")
	_end(r)


## A fare is the bowl's and nothing else: not the purse, not a Treat; a Treat is not a fare.
func test_3_2_a_fare_never_reaches_the_purse_or_the_treats_and_a_treat_is_never_a_fare() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var w: WalkStep = _to_walk(r, FARES, 8000, [])
	if w == null:
		_end(r)
		return
	var forage: Forage = Forage.peek(scene)
	var coins: float = float(scene.state["coins"])
	var belly: int = _eaten(scene)
	var treats: int = forage._treats.size()
	# A fare no treat lies near (and no foe): put him on it.
	var target: SvProjection.Vec2 = null
	for q: SvProjection.Vec2 in _coins(w):
		var clear: bool = true
		for t: Items.Treat in forage._treats:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < 2.0:
				clear = false
		if clear and JsMath.hypot(q.x - _pug(r).gx, q.y - _pug(r).gy) > 8.0:
			target = q
			break
	check(target != null, "a fare with no treat near it")
	if target != null:
		var collected: float = w.w.collected
		_put(r, target.x, target.y, 4)
		check_near(w.w.collected, collected + 1.0, "the fare is counted")
		check_near(float(scene.state["coins"]), coins, "the purse is as it was")
		check_eq(_eaten(scene), belly, "no treat eaten by a fare")
		check_eq(forage._treats.size(), treats, "the treats lying are as they were")
	# And a Treat is not a fare: standing on one counts nothing.
	var t0: Items.Treat = forage._treats[0]
	var collected2: float = w.w.collected
	_put(r, t0.gx, t0.gy, 4)
	check_near(w.w.collected, collected2, "a treat is no fare")
	check_eq(_eaten(scene), belly + 1, "it is eaten")
	check_near(float(scene.state["coins"]), coins, "and the purse is still as it was")
	_end(r)


## The island's treats: the roads round the pug's pitch, outside his range.
func test_3_2_the_arcs_signal_the_way_round_outside_the_pugs_range() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var w: WalkStep = _to_walk(r, TENTS, 3000, [])
	if w == null:
		_end(r)
		return
	var forage: Forage = Forage.peek(scene)
	var laid: int = 0
	for q: SvProjection.Vec2 in Ch3.ISLAND_ARCS:
		check(JsMath.hypot(q.x - 59.5, q.y - 16.5) > Config.COMBAT.TOLL.RANGE, "outside the pug's range: %s" % str(q))
		for t: Items.Treat in forage._treats:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < 1e-6:
				laid += 1
				break
	check(laid >= 14, "at least fourteen of the eighteen arc points are laid (%d)" % laid)
	check_eq(_coins(w).size(), 6, "six tents lie, and none is a Treat")
	_end(r)


## The pug's toll on island fares only: stopped by a bark, foiled by reaching the fare first, allowed (twice at most, the quota
## kept), the loss kept over a knockdown; the purse and the treats untouched throughout. (Staging a toll walks him over other fares
## now and then, so each phase is held to the numbers it starts from.)
func test_3_2_the_toll_stopped_by_a_bark_foiled_by_the_player_and_allowed_twice_at_most() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var w: WalkStep = _to_walk(r, FARES, 8000, [])
	if w == null:
		_end(r)
		return
	var forage: Forage = Forage.peek(scene)
	var coins: float = float(scene.state["coins"])
	check_eq(_coins(w).size(), 30, "thirty fares lie")
	# 1. a bark.
	check(_stage_toll(r, w), "a place with a fare to be gone for")
	var bait: SvProjection.Vec2 = SvProjection.Vec2.new(_toll(r).target.x, _toll(r).target.y)
	check_eq(_toll(r).phase, "go", "he trots to it")
	check(_said_texts(scene).has(TOLL_GO), "YOU KNOW THE TOLL. is said")
	check(scene.noticed.has("BAGNASKIZ'S TOLL: BARK, OR TAKE IT FIRST"), "the toll's own hint shows once")
	var stopped: bool = false
	for k: int in 400:
		var pug: Actor = _pug(r)
		if JsMath.hypot(pug.gx - scene.player.gx, pug.gy - scene.player.gy) > Config.COMBAT.BARK.RADIUS - 0.3:
			_steer(r, pug.gx, pug.gy)
		else:
			_stand(r)
			r.game.input.trigger("bark")
		_step(r)
		if _toll(r).phase == "ready" and _toll(r).t >= Config.COMBAT.TOLL.COOLDOWN - 0.5:
			stopped = true
			break
	check(stopped, "a bark stopped it")
	check_eq(w._combat.tolls_taken, 0.0, "no toll taken")
	check(w._toll_lies(bait), "the fare he was gone for is still lying: nothing lost")
	# 2. the player first: let the cooldown pass far from him, stage a second toll and run to its fare.
	_put(r, SAFE[0], SAFE[1], 60 * 9)
	check(_stage_toll(r, w), "a second toll starts")
	var lying1: int = _coins(w).size()
	var col1: float = w.w.collected
	var target: SvProjection.Vec2 = SvProjection.Vec2.new(_toll(r).target.x, _toll(r).target.y)
	var first: bool = false
	for k: int in 400:
		_steer(r, target.x, target.y)
		_step(r)
		if _toll(r).phase == "ready":
			first = true
			break
	check(first, "he is beaten to it: the toll ends")
	check_eq(w._combat.tolls_taken, 0.0, "no toll taken")
	check(w.w.collected >= col1 + 1.0, "the fare is his, counted")
	check(not w._toll_lies(target), "and no longer lying")
	check_eq(_coins(w).size(), lying1 - int(w.w.collected - col1), "fewer lying, only because they were picked up")
	# 3. allowed: the first loss is no fare of his.
	_put(r, SAFE[0], SAFE[1], 60 * 9)
	check(_stage_toll(r, w), "a third toll starts")
	var lying2: int = _coins(w).size()
	var col2: float = w.w.collected
	for k: int in 900:
		_stand(r)
		_step(r)
		if w._combat.tolls_taken > 0:
			break
	check_eq(w._combat.tolls_taken, 1.0, "the toll is taken")
	check_eq(_coins(w).size(), lying2 - 1, "one lost")
	check_near(w.w.collected, col2, "and nothing counted for him")
	check(_said_texts(scene).has(Errand.TOLL_LINES["take"]), "THE USUAL APOLOGY.")
	# 4. the quota's arithmetic: the second loss is allowed too (thirty fares, twenty-six to find: spare over KEEP, TAKES two), and no third.
	check(Toll.toll_allowed(Toll.spare_for(float(_coins(w).size()), 26.0, w.w.collected), 1.0), "one more may be taken")
	check(not Toll.toll_allowed(Toll.spare_for(float(_coins(w).size()), 26.0, w.w.collected), 2.0), "but no third, whatever the spare")
	var lying4: int = _coins(w).size()
	# 5. a knockdown keeps the loss.
	w._on_knocked_down()
	check_eq(w._combat.tolls_taken, 1.0, "kept over a knockdown")
	check_eq(_coins(w).size(), lying4, "the lost fare stays lost")
	# The purse and the treats were never in the toll's reach: a Treat is no store.
	check_near(float(scene.state["coins"]), coins, "the purse is as it was")
	check(forage._treats.size() > 0, "the treats lie on")
	# 6. the last legal pickup completes the walk: what is still to find lies there to be found.
	var lying: Array[SvProjection.Vec2] = _coins(w)
	var got: int = 0
	for q: SvProjection.Vec2 in lying:
		if w.w.collected >= 26.0 or _walk(scene) == null:
			break
		_put(r, q.x, q.y, 3)
		got += 1
	check(w.w.collected >= 26.0 or _walk(scene) == null or w.w.complete, "the quota is reached from what is left (%d picked)" % got)
	_end(r)


## Without going near the pug nothing is taken, and the autopilot gets through.
func test_3_2_nothing_is_taken_far_from_the_pug() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var w: WalkStep = _to_walk(r, FARES, 8000, [])
	if w == null:
		_end(r)
		return
	_put(r, SAFE[0], SAFE[1], 60 * 20)
	check_eq(w._combat.tolls_taken, 0.0, "nothing taken far from him")
	check_eq(_coins(w).size(), 30, "thirty lie")
	_end(r)


# ------------------------------------------------------------------ 3.3

const FRONT: String = "TAKE THE MARSHAL'S PLACE AT THE FRONT."
const WEEP: String = "KNEEL. WEEP WHEN THE CHURCH FALLS QUIET."
const DROWNED: String = "A SOB UNDER A CHANT GETS LOST. WAIT"


## The whole scene by the autopilot: one dated frame, the Marshal's line, the walk to the front, the weeping, the church's YES, the
## promise and the date of the island; the memory in the Book without a line; no treats in the church.
func test_3_3_the_memory_is_one_dated_frame_and_the_weeping_is_the_scene() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3)
	var before: float = _meter(scene, "sentiment")
	check(_drive(r, func() -> bool: return _finished(r), 60 * 120, []), "the scene finishes")
	check_eq(_texts(scene), [
		"SAINT MARK'S, 1201 / THE MARSHAL REMEMBERS. ZAMPANO WASN'T THERE.",
		"NO MONEY. JUST A PLEA FOR JERUSALEM. TAKE MY PLACE.",
		FRONT, WEEP,
		"YES! YES! / ",
		"THEY PROMISED THE SHIPS. WE PROMISED THE MONEY.",
		"THE ISLAND, 1202 / THE MEMORY ENDS. THE BILL DOES NOT."], "what the ordinary run shows, in order")
	check_eq(_count(_remembered(scene), WEEP_LINE), 1, "the memory of weeping in somebody else's story, once, in the Book")
	check(not _has_shown(scene, WEEP_LINE), "and not as a line")
	check_eq((scene.state["flags"] as Dictionary).get("weptWell"), true, "weptWell")
	check_near(_meter(scene, "sentiment") - before, 10.0, "two successes, +5 each")
	var forage: Forage = Forage.peek(scene)
	check(forage == null or forage._treats.size() == 0, "no treats in the church")
	check(not scene.noticed.has("THE FIRST VENETIAN IS MOVED. HIS NEIGHBOUR LOOKS AT HIM"), "the first Venetian's sob replaces the notice")
	check(_count(scene.said, "SOB...") >= 1, "the first Venetian sobs")
	_metric("3.3 whole", r)
	_end(r)


## The timing lesson by hand: a press in the chant pays nothing and is told it was lost, a press in the lull pays and the first
## Venetian sobs, a press in the next lull pays again and the church answers; the WEEP button is only in the second walk.
func test_3_3_a_press_in_the_chant_pays_nothing_and_two_in_the_lulls_pay_five_each() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3)
	var w0: WalkStep = _to_walk(r, FRONT, 3000, [])
	if w0 == null:
		_end(r)
		return
	check_eq(w0._def.get("action"), null, "no WEEP button on the way to the front")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool:
		var ww: WalkStep = _walk(scene)
		return ww != null and str(ww._def.get("objective")) == WEEP, 1500, []), "the walk of the weeping begins")
	scene.pilot = null
	_stand(r)
	var w: WalkStep = _walk(scene)
	check_eq(w._def.get("action"), "WEEP", "the WEEP instruction is there, at the front")
	var base: float = _meter(scene, "sentiment")
	# Into the chant, not yet a lull: press.
	var pressed_chant: bool = false
	for k: int in 60 * 40:
		if w.w.data.get("lull") == false:
			r.game.input.trigger("action")
			for j: int in 6:
				_step(r)
			pressed_chant = true
			break
		_step(r)
	check(pressed_chant, "there is a chant to press into")
	check_near(_meter(scene, "sentiment"), base, "a press in the chant pays nothing")
	check(scene.noticed.has(DROWNED) or _said_texts(scene).has(DROWNED), "and it is told: a sob under a chant gets lost")
	check_eq(_count(scene.said, "SOB..."), 0, "no Venetian sobs yet")
	# The first lull.
	var paid: int = 0
	for k: int in 60 * 40:
		if w.w.data.get("lull") == true:
			r.game.input.trigger("action")
			for j: int in 6:
				_step(r)
			paid = 1
			break
		_step(r)
	check_eq(paid, 1, "a lull to press in")
	check_near(_meter(scene, "sentiment"), base + 5.0, "the first well-timed press pays +5")
	check_eq(_count(scene.said, "SOB..."), 1, "one Venetian sobs")
	check(not scene.noticed.has("THE FIRST VENETIAN IS MOVED. HIS NEIGHBOUR LOOKS AT HIM"), "no notice describes it")
	check(_walk(scene) == w and not w.w.complete, "the walk goes on")
	# The next lull: a second press, a different lull.
	var seen_chant: bool = false
	for k: int in 60 * 60:
		if w.w.data.get("lull") == false:
			seen_chant = true
		if seen_chant and w.w.data.get("lull") == true:
			r.game.input.trigger("action")
			for j: int in 6:
				_step(r)
			break
		_step(r)
	check_near(_meter(scene, "sentiment"), base + 10.0, "the second pays +5")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 2400, []), "the church answers and the island's date returns")
	check_eq(_count(_remembered(scene), WEEP_LINE), 1, "the memory once")
	check_eq((scene.state["flags"] as Dictionary).get("weptWell"), true, "weptWell")
	_end(r)


# ------------------------------------------------------------------ 3.4

const FOOD: String = "BRING THE BOATS' FOOD TO THE TENTS."
const SELLER: String = "FOLLOW THE BREAD SELLER. STAY HIDDEN."
const COUNCIL: String = "STAY CLOSE TO HEAR THE COUNCIL."
const GANGPLANK: String = "BACK TO THE GANGPLANK."
const ZARA_CARD: String = "ZARA / THE LEADERS' SECRET. TAKE ZARA FOR VENICE AND THE DEBT CAN WAIT."


## The whole scene by the autopilot: from the ban on bread to the pickup, the bargain, the cross, the steering joke, FIRST ZARA.
func test_3_4_the_ordinary_run_cuts_from_the_ban_to_the_bread_and_ends_on_the_cross() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	check(_drive(r, func() -> bool: return _finished(r), 60 * 240, []), "the scene finishes")
	check_eq(_texts(scene), [
		"UNTIL YOU PAY, NOBODY LEAVES. NOT A LOAF CROSSES THE LAGOON.",
		FOOD,
		"HALF A LOAF FOR US. WHO'S THAT SELLER TAKING THE REST TO?",
		SELLER, COUNCIL, ZARA_CARD, GANGPLANK,
		"SAINT MARK'S / ON SUNDAY THE DOGE TAKES THE CROSS ON HIS COTTON HAT.",
		"I AM OLD AND BLIND. I WILL GO. SOMEBODY HAS TO STEER.",
		"WHERE ARE THE TURKS?",
		ZARA_LINE], "what the ordinary run shows, in order")
	check_eq(_count(scene.noticed, "HIS BOATMEN UNLOAD IT ANYWAY. GET IT TO OUR TENTS."), 1, "Pierre's order, once, as a notice")
	check_eq((scene.state["flags"] as Dictionary).get("zaraDeal"), true, "zaraDeal")
	check_eq(_count(_remembered(scene), ZARA_LINE), 1, "FIRST ZARA., once")
	for gone: String in ["YOU ORDERED SHIPS FOR AN ARMY", "THE LANDING", "NOBODY LEAVES THE ISLAND. THE CAMP", "A BREAD SELLER SLIPS", "NOBODY IN THE ARMY KNOWS"]:
		check(not _has_shown(scene, gone), "gone: %s" % gone)
	_metric("3.4 whole", r)
	_end(r)


## The errand: eighteen of the food, sixteen to find, the arc on the safe edge, the foes where they were.
func test_3_4_the_food_errand_keeps_sixteen_of_eighteen_and_a_short_arc_on_the_south_road() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	var w: WalkStep = _to_walk(r, FOOD, 3000, [])
	if w == null:
		_end(r)
		return
	check_eq(_coins_any(w).size(), 18, "eighteen lie")
	check_near(w._need, 16.0, "sixteen to find")
	var forage: Forage = Forage.peek(scene)
	var laid: int = 0
	for q: SvProjection.Vec2 in Ch3.FOOD_ARCS:
		for t: Items.Treat in forage._treats:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < 1e-6:
				laid += 1
				break
	check(laid >= 4, "at least four of the six arc points are laid (%d)" % laid)
	_end(r)


func _coins_any(w: WalkStep) -> Array[SvProjection.Vec2]:
	return _coins(w)


## No treat lies on the seller's way, at the guards' beat or round the awning while he must keep hidden or quiet; the baseline's
## treats did lie there.
func test_3_4_no_treat_tempts_him_off_the_seller_s_way_or_while_listening() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	var w: WalkStep = _to_walk(r, FOOD, 3000, [])
	if w == null:
		_end(r)
		return
	var forage: Forage = Forage.peek(scene)
	var route: Array[SvProjection.Vec2] = Ch3._along(Ch3._points([[60.5, 31.5], [57.5, 28.5], [38.5, 28.5], [38.5, 22.5], [35.0, 22.0], [51.5, 30.5], [51.5, 32.5]]), 2.5)
	var before: int = _near_count(forage, route, 2.0)
	check(before >= 1, "treats do lie on the way when the errand is done (%d)" % before)
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool:
		var ww: WalkStep = _walk(scene)
		return ww != null and str(ww._def.get("objective")) == SELLER, 60 * 120, []), "the follow begins")
	# (The stage was set again for the seller: its layer is a new one, the treats as he left them.)
	forage = Forage.peek(scene)
	check_eq(_near_count(forage, route, 2.0), 0, "none within two tiles of the seller's way, the awning and the guards")
	check(forage._treats.size() > 0, "the rest of the treats lie on")
	check(_drive(r, func() -> bool:
		var ww: WalkStep = _walk(scene)
		return ww != null and str(ww._def.get("objective")) == COUNCIL, 60 * 120, []), "the eavesdropping begins")
	forage = Forage.peek(scene)
	check_eq(_near_count(forage, [SvProjection.Vec2.new(35.0, 22.0), SvProjection.Vec2.new(38.5, 22.5)], 4.0), 0, "none round the awning")
	_end(r)


func _near_count(forage: Forage, points: Array[SvProjection.Vec2], radius: float) -> int:
	var n: int = 0
	for t: Items.Treat in forage._treats:
		for q: SvProjection.Vec2 in points:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < radius:
				n += 1
				break
	return n


## Listening pauses when he leaves earshot and resumes when he is back; at five seconds the bargain is told whatever was whispered.
func test_3_4_listening_pauses_and_resumes_and_the_bargain_is_told() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	var w: WalkStep = _to_walk(r, COUNCIL, 60 * 300, [])
	if w == null:
		_end(r)
		return
	var awning: SvProjection.Vec2 = scene.marker("8")
	var pointer: Callable = w._def["pointer"]
	var meter: Callable = func() -> float: return (scene.hud._mode as StoryHud.Mode).value
	# Out of earshot: nothing heard.
	_put(r, awning.x + 6.0, awning.y + 0.0, 4)
	var ring: Dictionary = pointer.call(scene, w.w)
	check_near((ring["at"] as SvProjection.Vec2).x, awning.x, "the ring marks the awning")
	check_near((ring["at"] as SvProjection.Vec2).y, awning.y, "where the seller left him")
	check_near(ring["reach"], 1.8, "ring shows the listening distance")
	check_eq(ring["open"], false, "outside the ring")
	for k: int in 60 * 2:
		_step(r)
	check_near(meter.call(), 0.0, "nothing heard from afar")
	# Close: two seconds.
	_put(r, awning.x + 1.0, awning.y + 0.5, 2)
	check_eq(pointer.call(scene, w.w)["open"], true, "the ring fills in earshot")
	for k: int in 60 * 2:
		_step(r)
	var heard: float = meter.call()
	check(heard > 0.3 and heard < 0.5, "two seconds of five (%f)" % heard)
	# Away again for three seconds: it holds.
	_put(r, awning.x + 6.0, awning.y, 2)
	for k: int in 60 * 3:
		_step(r)
	check(absf(float(meter.call()) - heard) < 0.02, "the listening waits where it was")
	check(not w.w.complete, "not done")
	# Back: it goes on to five seconds, then the bargain.
	_put(r, awning.x + 1.0, awning.y + 0.5, 2)
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool:
		var ww: WalkStep = _walk(scene)
		return ww == null or str(ww._def.get("objective")) != COUNCIL, 60 * 5, []), "the walk is done after five seconds in all")
	check(_drive(r, func() -> bool: return (scene.state["flags"] as Dictionary).get("zaraDeal") == true, 600, []), "zaraDeal")
	check(_has_shown(scene, ZARA_CARD), "the bargain is told on the card")
	_end(r)


## The two orders that are notices fit the view upright and sideways (the upper half upright).
func test_3_2_and_3_4_the_new_notices_fit_the_view_upright_and_sideways() -> void:
	for v: Array in VIEWS:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 2, {}, float(v[0]), float(v[1]))
		for text: String in ["AGAIN. THE GREAT LORDS THIS TIME. TAKE THEIR PLATE.", "HIS BOATMEN UNLOAD IT ANYWAY. GET IT TO OUR TENTS."]:
			scene.notice(text, Config.C.yellow)
			for k: int in 3:
				_step(r)
			var tall: float = scene.notices_bottom
			if float(v[0]) < float(v[1]):
				check(tall < float(v[1]) * 0.5, "%dx%d: %s keeps the upper half (%.0f px)" % [int(v[0]), int(v[1]), text, tall])
		_end(r)


## Caught by the guard's sight in the follow: the walk resets him to where the seller waited for him (the start, or the last checkpoint
## the seller passed) with the guard's warning, and the follow goes on from there.
func test_3_4_a_guard_who_sees_him_sends_him_back_to_the_seller_and_the_follow_goes_on() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	var w: WalkStep = _to_walk(r, SELLER, 60 * 200, [])
	if w == null:
		_end(r)
		return
	var start: SvProjection.Vec2 = SvProjection.Vec2.new(scene.player.gx, scene.player.gy)
	var seller: Actor = scene.actor("seller")
	var guard_a: Actor = scene.actor("g1")
	var caught: bool = false
	# Walk into the guard's beat, in front of him: the nearest place his sight reaches.
	for off: Array in [[1.5, 0.0], [-1.5, 0.0], [0.0, 1.5], [0.0, -1.5], [1.0, 1.0], [-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0]]:
		_put(r, guard_a.gx + float(off[0]), guard_a.gy + float(off[1]), 2)
		for k: int in 90:
			_step(r)
			if _has_shown(scene, "A GUARD SAW YOU"):
				caught = true
				break
		if caught:
			break
	check(caught, "a guard who sees him says so (a card: A GUARD SAW YOU)")
	if caught:
		check(_has_shown(scene, "A GUARD SAW YOU / BACK TO WHERE YOU STARTED") or _has_shown(scene, "A GUARD SAW YOU / BACK TO THE LAST CHECKPOINT"),
			"and where he goes back to")
		for k: int in 150:
			_step(r)
		var back: float = JsMath.hypot(scene.player.gx - guard_a.gx, scene.player.gy - guard_a.gy)
		check(back > 4.0, "he is sent back from the guard (%.1f tiles)" % back)
		check(JsMath.hypot(scene.player.gx - seller.gx, scene.player.gy - seller.gy) < 6.0, "to where the seller waits for him")
		check(_walk(scene) == w and not w.w.complete, "the follow goes on")
	_end(r)


# ------------------------------------------------------------------ the cards fit

## Every new card, laid out upright and sideways: its text inside the view, above the TAP line, nothing over the top.
func test_the_new_cards_fit_the_view_upright_and_sideways() -> void:
	var cards: Array = [
		["WONDERS BOOK", "LOOK TO RECORD A MARVEL."],
		["THE SHIPS WERE ALL HERE", "TOO FEW MEN CAME TO PAY."],
		["SAINT MARK'S, 1201", "THE MARSHAL REMEMBERS. ZAMPANO WASN'T THERE."],
		["YES! YES!", ""],
		["ZARA", "THE LEADERS' SECRET. TAKE ZARA FOR VENICE AND THE DEBT CAN WAIT."],
		["SAINT MARK'S", "ON SUNDAY THE DOGE TAKES THE CROSS ON HIS COTTON HAT."],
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
			var bottom: float = layer.big.position.y + layer.big.text_height / 2.0
			if str(c[1]) != "":
				bottom = layer.small.position.y + layer.small.text_height
			check(bottom < float(v[1]), "%s: inside the view (%.0f of %.0f)" % [label, bottom, float(v[1])])
			check(bottom < layer.tap.position.y, "%s: above the TAP line (%.0f < %.0f)" % [label, bottom, layer.tap.position.y])
			layer.root.free()
	_end(r)


# ------------------------------------------------------------------ the split


## One whole run of each of the four scenes by the autopilot ("first" answers): the walk's seconds (the player in control), the
## seconds on a card or a line (reading), the rest, the lines, cards and questions the player is shown and their words, the
## Treats eaten. Printed as `SPLIT ...`; the checks are only that each finishes. Run only with SV_SPLIT=1 in the environment (the
## three scenes whole take about a minute: the run log quotes it; `npm test` skips it, as it skips SV_SLOW's).
func test_the_split_of_each_scenes_time_is_measured() -> void:
	if OS.get_environment("SV_SPLIT") == "":
		return
	var only: String = OS.get_environment("SV_ONLY")
	for n: int in [1, 2, 3, 4]:
		if only != "" and only != str(n):
			continue
		var r: Run = _begin()
		var scene: LogScene = _scene(r, n)
		var done: bool = _drive(r, func() -> bool: return _finished(r), 60000, [0, 0])
		check(done, "3.%d finishes" % n)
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
		print("SPLIT 3.%d: walk %.1f s, reading %.1f s, other %.1f s | %d lines, %d cards, %d questions, %d words | treats eaten %d" % [
			n, r.active * DT, r.reading * DT, r.other * DT, says, cards, asks, words, _eaten(scene)])
		var parts: Array[String] = []
		for k: String in r.by_walk:
			parts.append("%s %.1f" % [k, int(r.by_walk[k]) * DT])
		print("WALKS 3.%d: %s" % [n, " | ".join(parts)])
		_end(r)

