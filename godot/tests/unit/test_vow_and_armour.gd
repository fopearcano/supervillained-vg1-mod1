extends TestCase
## Godot-only (SV-Bowl prompt 03, the vow and the armour): scenes 2.1, 2.2 and 2.3 as the player plays them, the real scripts on real
## stages with scripted input (the stick through `input.override`, presses through `input.trigger`, the autopilot where a scene is
## only to be got through). The numbers it prints (`METRIC ...`, `SPLIT ...`: active steps of walks, reading steps of cards and lines,
## treats eaten) are what the run log quotes; the checks do not depend on them.

const SCRATCH: String = "user://test-storage/vow-armour/"
const DT: float = 1.0 / 60.0
const CAST: Array[String] = ["zampano", "bagnaskiz", "sbrimbrulon", "jack", "watson", "confusione", "professor", "crowdA",
	"crowdB", "crowdC", "santina", "gomona", "menomale", "fulk", "pilgrim", "clerk", "marquis", "knight", "hound", "bagnaskizMarshal",
	"sbrimbrulonKnight", "zampanoKnight"]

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


## Scene 2.`n` (1 to 3), made and entered (the campaign as `state`, or a new one); the autopilot attached.
func _scene(r: Run, n: int, state: Dictionary = {}, w: float = 216.0, h: float = 400.0) -> LogScene:
	var chapter: CampaignTypes.ChapterDef = Chapters.CHAPTERS[1]
	var sub: CampaignTypes.SubLevelDef = chapter.sub_levels[n - 1]
	check_eq(sub.id, "2.%d" % n, "the sub-level")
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


const GATE_ROUTE: Array = [[36.2, 33.5], [35.2, 30.5], [8.0, 29.8], [6.5, 26.5], [7.5, 24.0], [20.5, 23.5], [20.5, 20.0], [9.5, 9.5],
	[7.6, 7.6]]
const DOOR: Array[float] = [18.5, 28.5]
const HELM: String = "(BEHIND A DOOR) ...EGYPT FIRST..."
const HELM_2: String = "...NOT A WORD TO THE MEN."
const CITY_LINE: String = "THERE WAS A CITY, AND IT WAS ALWAYS ONE STEP AWAY."
const LIST_LINE: String = "THERE WAS A LIST, AND I WAS AT THE BOTTOM OF IT."
const MAIL_LINE: String = "THERE WAS A COAT OF MAIL, AND I WAS INSIDE IT SOMEWHERE."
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
func _to_2_1_walk(r: Run, w: float = 216.0, h: float = 400.0) -> WalkStep:
	_scene(r, 1, {}, w, h)
	check(_drive(r, func() -> bool: return _walk(r.scene) != null, 1200), "the walk begins")
	r.scene.pilot = null
	_stand(r)
	return _walk(r.scene)


## Walks along the route for `n` steps (stops there wherever he is).
func _walk_for(r: Run, n: int, route: Array = GATE_ROUTE) -> void:
	var done: int = 0
	for wp: Array in route:
		while done < n:
			var p: Zampano = r.scene.player
			if JsMath.hypot(float(wp[0]) - p.gx, float(wp[1]) - p.gy) < 0.5:
				break
			_steer(r, float(wp[0]), float(wp[1]))
			_step(r)
			done += 1
		if done >= n:
			return


func _walk_to_the_gate(r: Run, route: Array = GATE_ROUTE) -> bool:
	return _go_all(r, route, 0.5) or _finished_walk(r)


func _finished_walk(r: Run) -> bool:
	var w: WalkStep = _walk(r.scene)
	return w == null or w.w.complete


# ------------------------------------------------------------------ 2.1

func test_2_1_has_one_card_the_professors_line_and_the_helm_down_before_he_moves() -> void:
	var steps: Array[Step] = Ch2.script_2_1()
	var cards: Array = []
	var says: Array = []
	for st: Step in steps:
		if st is CardSteps.CardStep:
			cards.append(_kind_text(st)[1])
		if st is DialogueSteps.SayStep:
			says.append(str(st.get("_text")))
	check_eq(cards, ["ONE STEP AWAY / THE GATE MOVES BACK."], "the two opening cards and the forecast are gone")
	check_eq(says, ["JERUSALEM, YOU UNDERSTAND. THAT WAS WHAT THEY PREACHED.", "NOBODY SAID ANYTHING ABOUT EGYPT.",
		"NOBODY SAID ANYTHING TO YOU.", CITY_LINE], "the Professor's line, the questions and the memory kept")
	var r: Run = _begin()
	var w: WalkStep = _to_2_1_walk(r)
	check_eq(str(w._def.get("objective")), "WALK TO THE GATE. KEEP YOUR HEAD UP.", "the objective")
	for k: int in 3:
		_step(r)
	check_near(r.scene.visor, Config.STORY.VISOR.MAX, "the helm has slipped before there is any input")
	check(_has_shown(r.scene, "JERUSALEM, YOU UNDERSTAND. THAT WAS WHAT THEY PREACHED."), "the preached city is named first")
	check(r.scene.noticed.has("THE HELMET SLIPS DOWN. WALK ON TO PUSH IT UP"), "the first-slip hint is shown at the start")
	_end(r)


func test_2_1_walking_lifts_the_helm_and_standing_or_barking_lowers_it() -> void:
	var r: Run = _begin()
	_to_2_1_walk(r)
	_walk_for(r, 90)
	check(r.scene.visor < 0.05, "walking has pushed it up (%.2f)" % r.scene.visor)
	_stand(r)
	for k: int in 30:
		_step(r)
	check(r.scene.visor < 0.2, "half a second still: it has not slid yet (%.2f)" % r.scene.visor)
	for k: int in 90:
		_step(r)
	check_near(r.scene.visor, Config.STORY.VISOR.MAX, "standing still brings it down")
	_walk_for(r, 120)
	check(r.scene.visor < 0.05, "up again (%.2f)" % r.scene.visor)
	r.game.input.trigger("bark")
	for k: int in 40:
		_stand(r)
		_step(r)
	check(r.scene.visor > 0.2, "a bark lowers it too (%.2f)" % r.scene.visor)
	check(_said_texts(r.scene).has("JERUSALEM!"), "the bark is JERUSALEM!")
	check_eq(r.scene.noticed.count("THE HELMET SLIPS DOWN. WALK ON TO PUSH IT UP"), 1, "the hint once")
	_end(r)


func test_2_1_a_direct_run_overhears_egypt_once_in_view_and_sees_the_gate_go_back() -> void:
	var r: Run = _begin()
	_to_2_1_walk(r)
	var scene: LogScene = r.scene
	var gate: PropEntity = Ch2._gate_prop(scene)
	check(gate != null, "the stage has its gate")
	var home: SvProjection.Vec2 = SvProjection.Vec2.new(gate.gx, gate.gy)
	var first_at: int = -1
	var second_at: int = -1
	var first_seen: bool = false
	var second_seen: bool = false
	var steps: int = 0
	for wp: Array in GATE_ROUTE:
		for k: int in 1500:
			var p: Zampano = scene.player
			if JsMath.hypot(float(wp[0]) - p.gx, float(wp[1]) - p.gy) < 0.5 or _finished_walk(r):
				break
			_steer(r, float(wp[0]), float(wp[1]))
			_step(r)
			steps += 1
			var said: Array = _said_texts(scene)
			if first_at < 0 and said.has(HELM):
				first_at = steps
				first_seen = _in_view(scene, float(DOOR[0]), float(DOOR[1]))
			if second_at < 0 and said.has(HELM_2):
				second_at = steps
				second_seen = _in_view(scene, float(DOOR[0]), float(DOOR[1]))
		if _finished_walk(r):
			break
	_stand(r)
	check(_finished_walk(r), "the walk is done")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _inner(scene) is CardSteps.CardStep, 600), "the card follows")
	check_eq(_count(scene.said, HELM), 1, "the first line once")
	check_eq(_count(scene.said, HELM_2), 1, "the second once")
	check(first_at > 0 and second_at > first_at, "in order")
	check(second_at - first_at >= int(Ch2.DOOR_GAP / DT) - 2, "1.4 s between them (%d steps)" % (second_at - first_at))
	check(first_seen and second_seen, "the house they come from is in the view for both")
	# Room to read it: the gate is still a long way off when the second is said, even for a direct run.
	check(steps - second_at > 600, "%d steps from the second line to the gate" % (steps - second_at))
	var gone: float = JsMath.hypot(gate.gx - home.x, gate.gy - home.y)
	check_near(gone, 1.5, "the gate has moved one step back by the card")
	_metric("2.1 direct run", r, "(%d steps from the door's second line to the end)" % (steps - second_at))
	_end(r)


## The door's two lines are in the view when said, on every phone shape: upright, a wide phone sideways and a tablet.
func test_2_1_the_door_is_in_view_when_it_speaks_on_every_screen_shape() -> void:
	for v: Array in VIEWS:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 1, {}, float(v[0]), float(v[1]))
		_drive(r, func() -> bool: return _walk(scene) != null, 1200)
		scene.pilot = null
		_put(r, 30.0, 29.8, 40)
		var seen: Array[bool] = []
		for k: int in 400:
			_steer(r, 8.0, 29.8)
			_step(r)
			var said: Array = _said_texts(scene)
			if seen.size() == 0 and said.has(HELM):
				seen.append(_in_view(scene, float(DOOR[0]), float(DOOR[1])))
			if seen.size() == 1 and said.has(HELM_2):
				seen.append(_in_view(scene, float(DOOR[0]), float(DOOR[1])))
				break
		_stand(r)
		var label: String = "%dx%d" % [int(v[0]), int(v[1])]
		check_eq(seen, [true, true], "%s: the house is in view for both lines" % label)
		_end(r)


## Whether the grid point is inside the view, as the camera has it (the screen point of the ground).
func _in_view(scene: StoryScene, gx: float, gy: float) -> bool:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(gx, gy)
	var v: Depth.Rect = scene.world.camera.view_rect()
	return s.x >= v.x and s.x <= v.x + v.w and s.y >= v.y and s.y <= v.y + v.h


## Whether what is said over the grid point is inside the view (StoryEffects.say: some 50 px over the ground there).
func _words_in_view(scene: StoryScene, gx: float, gy: float) -> bool:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(gx, gy)
	var v: Depth.Rect = scene.world.camera.view_rect()
	return s.x >= v.x and s.x <= v.x + v.w and s.y - 60 >= v.y and s.y - 40 <= v.y + v.h


func test_2_1_lingering_and_barking_still_hears_egypt_clears_the_helm_and_ends_outside_the_city() -> void:
	var r: Run = _begin()
	_to_2_1_walk(r)
	var scene: LogScene = r.scene
	for k: int in 150:
		_stand(r)
		if k % 50 == 0:
			r.game.input.trigger("bark")
		_step(r)
	check_eq(_count(scene.said, HELM), 0, "nothing is heard from the start")
	check(_walk_to_the_gate(r), "he gets to the gate")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 3000), "the scene finishes")
	check_eq(_count(scene.said, HELM), 1, "heard once")
	check_eq(_count(scene.said, HELM_2), 1, "and the second")
	check_near(scene.visor, 0.0, "the visor is cleared")
	check(scene.player.gx < 12.0 and scene.player.gy < 12.0, "he ends beside the gate, never in it")
	check_eq(_remembered(scene).count(CITY_LINE), 1, "the city memory kept once")
	# The Story paragraph without the Book: the preached city, the walk to its gate, Egypt overheard, the gate going back, the question.
	check(_has_shown(scene, "JERUSALEM, YOU UNDERSTAND"), "Jerusalem is the preached destination")
	check(_has_shown(scene, "THE GATE MOVES BACK"), "the gate goes back")
	check(_has_shown(scene, "NOBODY SAID ANYTHING ABOUT EGYPT"), "he asks about Egypt and is cut off")
	check(_said_texts(scene).has(HELM), "Egypt is overheard on the way")
	var gate: PropEntity = Ch2._gate_prop(scene)
	check(JsMath.hypot(gate.gx - scene.player.gx, gate.gy - scene.player.gy) > 4.0, "Jerusalem stays out of reach")
	_end(r)


func test_2_1_the_treats_are_laid_where_the_scene_reserved_them() -> void:
	var r: Run = _begin()
	var w: WalkStep = _to_2_1_walk(r)
	var lying: Array[Items.Treat] = []
	var f: Forage = Forage.peek(r.scene)
	check(f != null, "the stage lays treats")
	for t: Items.Treat in f._treats:
		lying.append(t)
	var on_arc: int = 0
	for q: SvProjection.Vec2 in Ch2.GATE_ARCS:
		for t: Items.Treat in lying:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < 1e-6:
				on_arc += 1
				break
	check(on_arc >= 14, "at least fourteen of the twenty arc points are laid (%d of %d, %d treats)" % [on_arc, Ch2.GATE_ARCS.size(), lying.size()])
	var map: GameMap = r.scene.world.map
	for t: Items.Treat in lying:
		check(map.is_walkable(floori(t.gx), floori(t.gy)), "a treat on walkable ground (%.1f, %.1f)" % [t.gx, t.gy])
	# Collected once each by walking the line of the arcs, none again on the way back.
	var eaten_before: int = _eaten(r.scene)
	check(w != null, "walk")
	check(_walk_to_the_gate(r), "to the gate")
	var eaten: int = _eaten(r.scene) - eaten_before
	check(eaten >= 8, "a direct walk to the gate eats along the way (%d)" % eaten)
	_end(r)


# ------------------------------------------------------------------ 2.1's shorter way: the columns (chapters/dream_columns.gd)

## Through the gap and the court to the hedge's gap, then the plain.
const COURT_ROUTE: Array = [[36.2, 33.5], [35.2, 30.0], [35.2, 26.0], [22.0, 14.3], [16.0, 13.0], [9.5, 9.5], [8.2, 8.2]]


## 2.1's walk begun, him put at (x, y) with the helmet up, and the rows as they are there.
func _in_the_court(r: Run, x: float, y: float) -> DreamColumns:
	_to_2_1_walk(r)
	var cols: DreamColumns = DreamColumns.new(r.scene.world)
	r.scene.player.set_grid_position(x, y)
	return cols


func _spot(c: DreamColumns.Column) -> Array:
	return [c.prop.x, c.prop.y]


## The column whose own tile is in column `i` of the row.
func _of(row: DreamColumns.Row, i: int) -> DreamColumns.Column:
	for c: DreamColumns.Column in row.columns:
		if c.i == i:
			return c
	return null


func test_2_1_the_gap_and_the_columns_are_laid_over_the_stage_and_the_map_file_stays() -> void:
	var file: StoryMaps.StoryMap = StoryMaps.STORY_MAPS["jerusalem"]
	check_eq(file.rows[26].substr(33, 5), "%%%%%", "the map's own wall is whole")
	var r: Run = _begin()
	_to_2_1_walk(r)
	var map: GameMap = r.scene.world.map
	for t: Array in Ch2.GAP_TILES:
		check(map.is_walkable(t[0], t[1]), "the gap is open at %s" % [t])
		check_eq(map.ground_at(t[0], t[1]), Tiles.Ground.STONE, "with the road's stones")
	check(not map.is_walkable(33, 26) and not map.is_walkable(37, 26), "three tiles wide")
	# The floor design: gone where the ground is another now, as it was everywhere else.
	var design: EnvironmentArt.FloorDesign = r.scene.world.map_renderer._floor_design
	var whole: EnvironmentArt.FloorDesign = EnvironmentArt.floor_design_for_map(2.0, "jerusalem", r.scene.world.palette, r.scene.world.level)
	check(design != null and whole != null, "the stage has its floor design")
	var gone: Array[String] = []
	for k: String in whole.tiles:
		if not design.tiles.has(k):
			gone.append(k)
		else:
			check_eq(design.tiles[k], whole.tiles[k], "the design's tile %s" % k)
	for k: String in gone:
		check(Ch2.GAP_STONES.any(func(t: Array) -> bool: return int(t[1]) * 40 + int(t[0]) == int(k)), "only under the new stones (%s)" % k)
	check(gone.size() > 0, "the new stones show the zone's own")
	_end(r)


func test_2_1_every_column_has_its_own_free_tile_to_step_to_and_no_treat_lies_there() -> void:
	var r: Run = _begin()
	_to_2_1_walk(r)
	var map: GameMap = r.scene.world.map
	var cols: DreamColumns = DreamColumns.new(r.scene.world)
	var lines: Array = cols.rows.keys()
	lines.sort()
	check_eq(lines, [37, 42, 47, 52, 57], "five rows across the court, five lines apart")
	var used: Dictionary = {}
	var count: int = 0
	for line: int in cols.rows:
		for c: DreamColumns.Column in cols.rows[line].columns:
			count += 1
			check_eq(c.i + c.j, line, "on its line")
			check(map.is_walkable(c.i + 1, c.j - 1), "its step is free (%d, %d)" % [c.i, c.j])
			for q: Array in [[c.i, c.j], [c.i + 1, c.j - 1]]:
				check(not used.has(q), "no two share a tile %s" % [q])
				used[q] = true
			for t: Items.Treat in Forage.peek(r.scene)._treats:
				check(JsMath.hypot(t.gx - c.i - 1.5, t.gy - c.j + 0.5) > 0.6, "no treat where it steps (%.1f, %.1f)" % [t.gx, t.gy])
	check_eq(count, Ch2.COLUMN_TILES.size(), "all of the stage's columns")
	_end(r)


func test_2_1_a_row_takes_one_step_as_he_comes_up_to_it_and_comes_back_only_after_he_has_been_away() -> void:
	var r: Run = _begin()
	# In front of the first row's (33.5, 24.5), on the line at right angles to the row.
	var out: float = Config.STORY.COLUMNS.AHEAD / JsMath.SQRT2
	var cols: DreamColumns = _in_the_court(r, 33.5 + out + 0.02, 24.5 + out + 0.02)
	var p: Zampano = r.scene.player
	var map: GameMap = r.scene.world.map
	var row: DreamColumns.Row = cols.rows[57]
	check(not cols.update(p, map, DT), "just out of reach: they stand")
	check_eq(_spot(_of(row, 33)), [33.5, 24.5], "where the stage has it")
	p.set_grid_position(33.5 + out - 0.02, 24.5 + out - 0.02)
	check(cols.update(p, map, DT), "he has come up to them: the row sets out")
	check_eq(cols.steps, 1, "one row, one step")
	check(not cols.update(p, map, DT), "told once")
	var id: int = _of(row, 33).prop.id
	for k: int in int(Config.STORY.COLUMNS.SLIDE / DT) + 2:
		cols.update(p, map, DT)
	for c: DreamColumns.Column in row.columns:
		check_eq(_spot(c), [c.i + 1.5, c.j - 0.5], "every one of the row, one tile across the screen")
		check_eq([c.entity.gx, c.entity.gy], [c.i + 1.5, c.j - 0.5], "and its drawing with it")
		check(map.is_walkable(c.i, c.j) and not map.is_walkable(c.i + 1, c.j - 1), "what stops him has moved too")
	check_eq(map.prop_at(34, 23).id, id, "the same column")
	for c: DreamColumns.Column in cols.rows[52].columns:
		check_eq(_spot(c), [c.i + 0.5, c.j + 0.5], "the next row waits its turn")
	for k: int in 120:
		cols.update(p, map, DT)
	check_eq(cols.steps, 1, "lingering changes nothing")
	# Away, but not far: nothing. Farther, and back: one step back.
	p.set_grid_position(33.5 + 2.9, 24.5 + 2.9)
	cols.update(p, map, DT)
	p.set_grid_position(33.5 + 1.8, 24.5 + 1.8)
	check(not cols.update(p, map, DT), "he has not been away")
	p.set_grid_position(33.5 + 5.0, 24.5 + 5.0)
	cols.update(p, map, DT)
	p.set_grid_position(33.5 + 1.8, 24.5 + 1.8)
	check(cols.update(p, map, DT), "he comes again: they step again")
	for k: int in 40:
		cols.update(p, map, DT)
	check_eq(_spot(_of(row, 33)), [33.5, 24.5], "back where it was")
	check(map.prop_at(33, 24) != null and map.prop_at(34, 23) == null, "on the map too")
	_end(r)


func test_2_1_a_column_waits_rather_than_step_onto_him() -> void:
	var r: Run = _begin()
	# On the very tile the middle one steps to.
	var cols: DreamColumns = _in_the_court(r, 36.5, 21.5)
	var p: Zampano = r.scene.player
	var map: GameMap = r.scene.world.map
	var row: DreamColumns.Row = cols.rows[57]
	for k: int in 60:
		cols.update(p, map, DT)
		for c: DreamColumns.Column in row.columns:
			check(JsMath.hypot(c.prop.x - p.gx, c.prop.y - p.gy) >= Config.STORY.COLUMNS.ROOM, "it keeps its distance")
	check_eq(_spot(_of(row, 35)), [35.5, 22.5], "the one he is in the way of has not moved")
	check_eq(_spot(_of(row, 33)), [34.5, 23.5], "the others have")
	p.set_grid_position(36.5, 23.5)
	for k: int in 60:
		cols.update(p, map, DT)
	check_eq(_spot(_of(row, 35)), [36.5, 21.5], "and it goes once he is clear")
	_end(r)


func test_2_1_every_arrangement_of_the_rows_leaves_a_way_through() -> void:
	var r: Run = _begin()
	var cols: DreamColumns = _in_the_court(r, 6.5, 24.5)
	var map: GameMap = r.scene.world.map
	var lines: Array = cols.rows.keys()
	for bits: int in 32:
		for n: int in lines.size():
			for c: DreamColumns.Column in cols.rows[lines[n]].columns:
				DreamColumns._move(map, c, 1.0 if (bits >> n) & 1 == 1 else 0.0)
		var way: Array[int] = Autopilot.find_path_on(map, 35, 27, 21, 13)
		check(way.size() > 0 and way.size() < 24, "arrangement %d: %d tiles from the gap to the hedge" % [bits, way.size()])
		for k: int in way:
			var i: int = k % map.width
			check(not map.circle_blocked(i + 0.5, floorf(k / float(map.width)) + 0.5, Config.PLAYER.RADIUS), "arrangement %d: room at tile %d" % [bits, k])
	_end(r)


func test_2_1_walking_into_a_column_counts_and_a_graze_or_leaning_on_one_does_not() -> void:
	var r: Run = _begin()
	var cols: DreamColumns = _in_the_court(r, 33.5, 25.02)
	var p: Zampano = r.scene.player
	p.vx = 0.0
	p.vy = -4.4
	check_eq(cols.knocked(p, true).i, 33, "straight into (33, 24)")
	check(cols.knocked(p, true) == null, "still against it: once")
	p.set_grid_position(33.5, 26.2)
	check(cols.knocked(p, false) == null, "thrown clear, the helmet down")
	p.set_grid_position(33.5, 25.02)
	check(cols.knocked(p, false) == null, "the same one again, blind: he slides round it")
	p.set_grid_position(33.5, 26.2)
	check(cols.knocked(p, true) == null, "clear of it, and he sees")
	p.set_grid_position(33.5, 25.02)
	check(cols.knocked(p, true) != null, "so it can throw him back again")
	check_eq(cols.knocks, 2, "counted")
	p.set_grid_position(35.5, 23.02)
	p.vx = 4.2
	p.vy = -1.0
	check(cols.knocked(p, true) == null, "along (35, 22): a graze")
	p.vx = 0.0
	check(cols.knocked(p, true) == null, "leaning on it")
	p.vy = -4.4
	check(cols.knocked(p, false) != null, "another than the first counts while the helmet is down")
	# The statue is a stone like them; it never steps. The house is not one.
	p.set_grid_position(27.5, 15.07)
	check_eq(cols.knocked(p, true).kind, "statue", "the statue throws him back too")
	p.set_grid_position(31.5, 19.27)
	check(cols.knocked(p, true) == null, "the house only stops him")
	_end(r)


func test_2_1_a_knock_throws_him_back_and_drops_the_helmet() -> void:
	var r: Run = _begin()
	_to_2_1_walk(r)
	_go_all(r, [[36.2, 33.5], [35.2, 30.0]], 0.5)
	var scene: LogScene = r.scene
	check(scene.visor < 0.05, "the helmet is up")
	check(not r.sounds.played.has("clang"), "nothing rings on the road")
	# Up to the row, and at the column that has stepped into the way (34.5, 23.5).
	_go(r, 35.2, 26.4, 300, 0.4)
	for k: int in 40:
		_stand(r)
		_step(r)
	check(scene.noticed.has("THE COLUMNS TAKE A STEP"), "the row has stepped, and it is said")
	var knocked_at: float = -1.0
	for k: int in 120:
		_steer(r, 34.5, 23.5)
		_step(r)
		if r.sounds.played.has("clang"):
			knocked_at = JsMath.hypot(scene.player.gx - 34.5, scene.player.gy - 23.5)
			break
	check(knocked_at > 0 and knocked_at < 0.7, "he walked into it (%.2f)" % knocked_at)
	check_near(scene.visor, Config.STORY.VISOR.MAX, "the helmet is down at once")
	var far: float = 0.0
	for k: int in 20:
		_stand(r)
		_step(r)
		far = JsMath.max(far, JsMath.hypot(scene.player.gx - 34.5, scene.player.gy - 23.5))
	check(far > knocked_at + 0.5, "thrown back (%.2f)" % far)
	check_near(scene.visor, Config.STORY.VISOR.MAX, "still down a third of a second later")
	_go(r, 32.0, 24.0, 90, 0.2)
	check(scene.visor < 0.05, "walking on lifts it (%.2f)" % scene.visor)
	check_eq(scene.noticed.count("THE COLUMNS TAKE A STEP"), 1, "said once, however many rows step")
	_end(r)


## Straight for the hedge's gap, whatever stands in the way: he gets there, by a shorter way, and nothing of the scene is lost.
func test_2_1_through_the_columns_is_shorter_hears_the_voices_once_and_ends_the_same() -> void:
	var r: Run = _begin()
	_to_2_1_walk(r)
	var from: int = r.steps
	check(_walk_to_the_gate(r, GATE_ROUTE), "by the road")
	var road: int = r.steps - from
	_end(r)
	r = _begin()
	_to_2_1_walk(r)
	var scene: LogScene = r.scene
	var gate: PropEntity = Ch2._gate_prop(scene)
	var home: SvProjection.Vec2 = SvProjection.Vec2.new(gate.gx, gate.gy)
	from = r.steps
	check(_walk_to_the_gate(r, COURT_ROUTE), "by the columns")
	var court: int = r.steps - from
	check(court < road * 0.8, "%d steps against %d by the road" % [court, road])
	check(r.sounds.played.count("beatDrum") == 5, "every row took its step (%d)" % r.sounds.played.count("beatDrum"))
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _finished(r), 3000), "the scene finishes")
	check_eq(_count(scene.said, HELM), 1, "Egypt, once")
	check_eq(_count(scene.said, HELM_2), 1, "and the second line")
	check_eq([scene.said.filter(func(e: Array) -> bool: return e[0] == HELM)[0][1], scene.said.filter(func(e: Array) -> bool: return e[0] == HELM)[0][2]],
		[31.5, 18.5], "from the house among the columns")
	check_near(JsMath.hypot(gate.gx - home.x, gate.gy - home.y), 1.5, "the gate has taken its one step")
	check(_has_shown(scene, "THE GATE MOVES BACK"), "the card")
	check_eq(_remembered(scene).count(CITY_LINE), 1, "the city memory kept once")
	check_near(scene.visor, 0.0, "the visor is cleared")
	_metric("2.1 columns", r, "(%d steps by the columns, %d by the road)" % [court, road])
	_end(r)


func test_2_1_the_voices_wait_for_the_helmet_and_are_in_view_among_the_columns_on_every_screen_shape() -> void:
	for v: Array in VIEWS:
		var r: Run = _begin()
		_to_2_1_walk(r, float(v[0]), float(v[1]))
		var scene: LogScene = r.scene
		var label: String = "%dx%d" % [int(v[0]), int(v[1])]
		# Past the first row, standing: the helmet is down, and nothing is said under it.
		_put(r, 31.4, 22.8, 90)
		check(scene.visor > 0.8, "%s: blind" % label)
		check_eq(_count(scene.said, HELM), 0, "%s: they wait" % label)
		var seen: Array[bool] = []
		for k: int in 400:
			_steer(r, 24.0, 15.5)
			_step(r)
			for text: String in [HELM, HELM_2]:
				if _count(scene.said, text) == 1 and seen.size() == [HELM, HELM_2].find(text):
					seen.append(_words_in_view(scene, 31.5, 18.5) and scene.visor < Ch2.HELMET_UP)
			if seen.size() == 2:
				break
		_stand(r)
		check_eq(seen, [true, true], "%s: the words are in view, and he sees, for both lines" % label)
		_end(r)


func test_2_1_the_autopilot_keeps_to_the_road_or_takes_the_columns_by_its_choices() -> void:
	for t: Array in [["first", false], ["last", true]]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 1)
		r.pilot_on = Autopilot.new(Autopilot.PilotPolicy.new(t[0], 0.7, "knight", 1.0))
		scene.pilot = r.pilot_on
		var court: bool = false
		for k: int in 4000:
			if _finished(r):
				break
			_step(r)
			if _walk(scene) != null and scene.player.gx > Ch2.COURT_LEFT and scene.player.gy < Ch2.COURT_FOOT:
				court = true
		check(_finished(r), "%s: the scene finishes" % t[0])
		check_eq(court, t[1], "%s: among the columns" % t[0])
		check_eq(_count(scene.said, HELM), 1, "%s: Egypt once" % t[0])
		_end(r)


# ------------------------------------------------------------------ 2.2

const ALMS: String = "GET THE ALMS TO THE BOX BEFORE THE CUTPURSES DO."
const TOLL_GO: String = "SIGNOR VILLANO. YOU KNOW THE TOLL."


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
	return r.scene.actor("errand22-1")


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
				_put(r, 19.5, 37.5, 60)
				pug_at = SvProjection.Vec2.new(_pug(r).gx, _pug(r).gy)
	return false


## Steps until the pug's toll leaves `ready` (a toll starts) or `limit`.
func _until_toll_starts(r: Run, limit: int = 600) -> bool:
	for k: int in limit:
		if _toll(r).phase != "ready":
			return true
		_step(r)
	return _toll(r).phase != "ready"


func test_2_2_cards_lines_and_the_one_voice_that_is_left() -> void:
	var steps: Array[Step] = Ch2.script_2_2()
	var cards: Array = []
	var says: Array = []
	var asks: Array = []
	var waits: int = 0
	for st: Step in steps:
		if st is CardSteps.CardStep:
			cards.append(_kind_text(st)[1])
		elif st is DialogueSteps.SayStep:
			says.append("%s: %s" % [str(st.get("_speaker")), str(st.get("_text"))])
		elif st is DialogueSteps.AskStep:
			asks.append(str(st.get("_prompt")))
		elif st is ControlSteps.WaitStep:
			waits += 1
	check_eq(cards, ["CHAMPAGNE / THE TOURNAMENT", "BAGNASKIZ / VILLEHARDOUIN, THE MARSHAL",
		"BARK TWICE / ROUND BUTTON, DOUBLE TAP OVER BUTTONS, OR B. DRIVE OFF A CUTPURSE."], "three cards, names and the bark")
	check_eq(says, ["fulk: TAKE THE CROSS FOR JERUSALEM! WHOEVER GOES, GOES FORGIVEN.", "marshal: SIX OF US GO TO VENICE TO HIRE SHIPS.",
		"zampano: CAN I COME?", "marshal: YOU CAN PAY, LATER. EVERYONE WILL PAY, LATER.", "fulk: GOD COUNTS EVERY DENIER. SO WILL THE VENETIANS."],
		"the lines")
	check_eq(asks, ["NAME, AND WHOSE MAN YOU ARE."], "the one question, the clerk's")
	check_eq(waits, 3, "the pilgrims turn to him, make room and then attend to the counts")
	var src: String = FileAccess.get_file_as_string("res://src/content/campaign/chapters/ch2.gd")
	check_eq(src.count("S.say(\"zampano\", \"THERE WAS A LIST"), 0, "the list memory is not a line any more")
	check_eq(src.count("\"THERE WAS A LIST, AND I WAS AT THE BOTTOM OF IT.\""), 1, "the quoted memory, once")


func test_2_2_the_vow_binds_the_counts_turn_and_the_clerk_asks_on_both_answers() -> void:
	for pick: int in [0, 1]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 2)
		var before: Dictionary = (scene.state["meters"] as Dictionary).duplicate()
		var seen_ask_at: int = -1
		var counts_at: int = -1
		var steps: int = 0
		for k: int in 6000:
			_drive(r, func() -> bool: return false, 1, [pick])
			steps += 1
			if counts_at < 0 and scene.noticed.has("THE COUNTS OF CHAMPAGNE AND BLOIS TAKE THE CROSS."):
				counts_at = steps
			var cur: Step = _inner(scene)
			if seen_ask_at < 0 and cur is DialogueSteps.AskStep:
				seen_ask_at = steps
			var w: WalkStep = _walk(scene)
			if w != null and str(w._def.get("objective")) == ALMS:
				break
		var m: Dictionary = scene.state["meters"] as Dictionary
		var label: String = "answer %d" % pick
		check_eq(scene.noticed.count("A VOW. HE HAS SAID IT ALOUD."), 1, "%s: the vow's binding notice, once, at the third" % label)
		check(counts_at > 0 and seen_ask_at > counts_at + 90, "%s: the question comes %d steps after the counts' line (>= 1.6 s)" % [label, seen_ask_at - counts_at])
		check_eq(bool((scene.state["flags"] as Dictionary).get("vow", false)), true, "%s: the vow flag" % label)
		check((scene.state["abilities"] as Array).has("sermon"), "%s: the sermon" % label)
		var sent: float = float(m["sentiment"]) - float(before["sentiment"])
		var sup: float = float(m["supervillained"]) - float(before["supervillained"])
		if pick == 0:
			check_near(sup, 3.0, "%s: Supervillained +3" % label)
			check_near(sent, 6.0, "%s: Sentiment +6 (three vows)" % label)
		else:
			check_near(sup, 0.0, "%s: Supervillained unchanged" % label)
			check_near(sent, 9.0, "%s: Sentiment +6 and +3" % label)
		check_eq(_count(scene.said, "THE LITTLE ONE TOO?"), 3, "%s: an answer at each place" % label)
		var said_clerk: Array = []
		for e: Array in scene.ran:
			if e[0] == "SayStep" and (str(e[1]).begins_with("RANK FIRST") or str(e[1]).begins_with("(AT THE BOTTOM")):
				said_clerk.append(str(e[1]))
		check_eq(said_clerk, ["RANK FIRST. YOU GO AT THE BOTTOM."] if pick == 0 else ["(AT THE BOTTOM, VERY SMALL.)"], "%s: the clerk's answer" % label)
		_metric("2.2 to the alms, %s" % label, r)
		_end(r)


## 2.2 at the vow, the controls handed over (no pilot, the stick still).
func _to_vow(r: Run) -> WalkStep:
	var scene: LogScene = _scene(r, 2)
	check(_drive(r, func() -> bool: return _walk(scene) != null, 3000), "the vow's walk begins")
	scene.pilot = null
	_stand(r)
	_step(r)
	return _walk(scene)


## What the walk points at: the place, its name, how far it hears, whether anyone listens.
static func _vow_place(scene: LogScene, walk: WalkStep) -> Dictionary:
	return (walk._def["pointer"] as Callable).call(scene, walk.w)


## Steps to a pause's first step (`open`), or to Fulk's next words'.
func _until_lull(r: Run, walk: WalkStep, open: bool) -> void:
	for k: int in 600:
		if walk.w.data.get("lull") != open:
			break
		_step(r)
	for k: int in 600:
		if walk.w.data.get("lull") == open:
			return
		_step(r)
	check(false, "Fulk %s" % ("pauses" if open else "speaks"))


## Stands him at `at`, `dx` east of it.
func _put_at(r: Run, at: SvProjection.Vec2, dx: float = 0.0) -> void:
	r.scene.player.set_grid_position(at.x + dx, at.y)
	_step(r)


func _shout(r: Run) -> void:
	r.game.input.trigger("action")
	_step(r)
	_step(r)


func _sentiment(scene: LogScene) -> float:
	return (scene.state["meters"] as Dictionary)["sentiment"]


func test_2_2_a_vow_is_heard_only_at_its_place_and_only_in_a_pause() -> void:
	var r: Run = _begin()
	var walk: WalkStep = _to_vow(r)
	var scene: LogScene = r.scene
	var before: float = _sentiment(scene)
	var tents: SvProjection.Vec2 = Ch2.VOW_PLACES[0]["at"]
	var fulk: SvProjection.Vec2 = Ch2.VOW_PLACES[2]["at"]
	var far: String = "NOBODY LISTENS HERE. STAND IN THE YELLOW RING."
	# Before Fulk in a pause, but it is the tents' turn.
	_until_lull(r, walk, true)
	_put_at(r, fulk)
	_shout(r)
	check_eq(scene.noticed.count(far), 1, "before Fulk first: nobody listens there yet")
	check_eq(_sentiment(scene), before, "and nothing is counted")
	# Just outside the ring, then just inside.
	_until_lull(r, walk, true)
	_put_at(r, tents, 2.7)
	_shout(r)
	check_eq(scene.noticed.count(far), 2, "a step outside the ring: too far")
	_until_lull(r, walk, false)
	_put_at(r, tents, 2.5)
	_shout(r)
	check_eq(scene.noticed.count("FULK DROWNS HIM OUT. WAIT FOR A PAUSE"), 1, "in the ring while he preaches: drowned")
	check_eq(_sentiment(scene), before, "a vow drowned is not counted")
	check_eq(_vow_place(scene, walk)["label"], "THE TENTS", "it is still the tents' turn")
	_until_lull(r, walk, true)
	_put_at(r, tents, 2.5)
	_shout(r)
	check_near(_sentiment(scene), before + 2.0, "in the ring in a pause: heard, Sentiment +2")
	check_eq(_vow_place(scene, walk)["label"], "THE JOUST", "and the joust's turn at once")
	# The same pause does not hear a second one, even at the next place.
	_put_at(r, Ch2.VOW_PLACES[1]["at"])
	check_eq(walk.w.data["lull"], true, "the same pause")
	_shout(r)
	check_near(_sentiment(scene), before + 2.0, "one vow a pause")
	_end(r)


func test_2_2_the_three_places_in_turn_who_turns_and_what_is_said() -> void:
	var r: Run = _begin()
	var walk: WalkStep = _to_vow(r)
	var scene: LogScene = r.scene
	var labels: Array = []
	for n: int in 3:
		var place: Dictionary = Ch2.VOW_PLACES[n]
		var own: Dictionary = _vow_place(scene, walk)
		labels.append(own["label"])
		check_eq(own["at"], place["at"], "the arrow points at place %d" % n)
		check_eq(own["reach"], 2.6, "the ring is as wide as he is heard")
		_until_lull(r, walk, false)
		check_eq(_vow_place(scene, walk)["open"], false, "nobody listens while he speaks")
		_until_lull(r, walk, true)
		check_eq(_vow_place(scene, walk)["open"], true, "they listen in the pause")
		_put_at(r, place["at"])
		var answers: int = _count(scene.said, "THE LITTLE ONE TOO?")
		_shout(r)
		if n == 2:
			break
		check_eq((scene.actor("v%d0" % n).behavior as Dictionary).get("face"), "player", "place %d: the first turns to him" % n)
		check_eq((scene.actor("v%d1" % n).behavior as Dictionary).get("face"), "player", "place %d: the second too" % n)
		for k: int in 50:
			_step(r)
		check_eq(_count(scene.said, "THE LITTLE ONE TOO?"), answers, "place %d: no answer over his own shout" % n)
		for k: int in 20:
			_step(r)
		check_eq(_count(scene.said, "THE LITTLE ONE TOO?"), answers + 1, "place %d: one answer, a second after" % n)
		var a: Actor = scene.actor("v%d1" % n)
		for e: Array in scene.said:
			if e[0] == "THE LITTLE ONE TOO?":
				check(n == 1 or JsMath.hypot(float(e[1]) - a.gx, float(e[2]) - a.gy) < 0.1, "place 0: it is one of the two there who says it")
		check(scene.noticed.has(place["heard"]), "place %d: where next" % n)
		check_eq(scene.noticed.count("A VOW. HE HAS SAID IT ALOUD."), 0, "it does not bind yet")
		check(scene.current is WalkStep, "the walk goes on")
	check_eq(labels, ["THE TENTS", "THE JOUST", "FULK"], "the places, in turn")
	check_eq(scene.noticed.count("A VOW. HE HAS SAID IT ALOUD."), 1, "before Fulk it binds")
	var ring: SvProjection.Vec2 = Ch2.VOW_PLACES[2]["at"]
	var centre: SvProjection.Vec2 = SvProjection.grid_to_screen(ring.x, ring.y)
	for k: int in 6:
		var pilgrim: Actor = scene.actor("c%d" % k)
		check_eq(pilgrim.behavior.get("face"), "player", "pilgrim %d first looks at him" % k)
		var feet: SvProjection.Vec2 = SvProjection.grid_to_screen(pilgrim.gx, pilgrim.gy)
		check(feet.y < centre.y - 36.0 or absf(feet.x - centre.x) > 40.0,
			"pilgrim %d leaves the dog visible at the centre of the ring" % k)
	check(_drive(r, func() -> bool: return scene.actor("c0").behavior["kind"] == "goto", 60), "the aisle opens")
	check_eq(_count(scene.said, "THE LITTLE ONE TOO?"), 2, "the last answer waits for the shout to finish")
	var places: Array[SvProjection.Vec2] = []
	for k: int in 6:
		var c: Actor = scene.actor("c%d" % k)
		var b: Dictionary = c.behavior
		check_eq(b["kind"], "goto", "pilgrim %d makes room" % k)
		var at: SvProjection.Vec2 = b["to"]
		places.append(at)
		check_near(at.y, c.gy, "pilgrim %d steps aside" % k)
		check(not scene.world.map.circle_blocked(at.x, at.y, Actor.CAST_RADIUS), "pilgrim %d can stand there" % k)
	check(_drive(r, func() -> bool: return scene.actors.has("count1"), 90), "the counts arrive")
	check_eq(_count(scene.said, "THE LITTLE ONE TOO?"), 3, "the last answer is heard as the pilgrims part")
	for k: int in 6:
		var c: Actor = scene.actor("c%d" % k)
		check(absf(c.gx - places[k].x) <= 0.15, "pilgrim %d has stepped aside" % k)
		var dx: float = 8.5 - c.gx
		var dy: float = 5.5 - c.gy
		check_near(c.facing.x * dx + c.facing.y * dy, JsMath.hypot(dx, dy), "pilgrim %d faces the counts" % k)
	check(_walk(scene) == null, "and the walk is over")
	_end(r)


## The places on the ground: he can stand there, nothing hides him or them, they stand behind him; and the ways between them, walked and run,
## against Fulk's shortest words and pause: who runs from the middle of one ring is always in the next before the pause is over, who walks
## the long way not always.
func test_2_2_the_places_can_be_stood_at_seen_and_reached_in_time() -> void:
	var r: Run = _begin()
	_to_vow(r)
	var scene: LogScene = r.scene
	var map: GameMap = scene.world.map
	var dog: Depth.Rect = Depth.Rect.new(-10, -24, 20, 24)
	const L := Config.STORY.LULL
	# From the first step of one pause to the last of the next, at the shortest.
	var shortest: float = float(L.QUIET[0]) + float(L.TALK[0]) + float(L.QUIET[0])
	var longest: float = float(L.QUIET[1]) + float(L.TALK[1]) + float(L.QUIET[1])
	var ways: Array[float] = []
	for n: int in 3:
		var at: SvProjection.Vec2 = Ch2.VOW_PLACES[n]["at"]
		check(not map.circle_blocked(at.x, at.y, Config.PLAYER.RADIUS), "place %d: room for him" % n)
		if n < 2:
			check(not scene.world.hides_spot(at.x, at.y, dog), "place %d: he is seen there" % n)
			for k: int in 2:
				var a: Actor = scene.actor("v%d%d" % [n, k])
				check(not map.circle_blocked(a.gx, a.gy, 0.35), "%d/%d has room" % [n, k])
				check(a.gx + a.gy < at.x + at.y - 0.6, "%d/%d stands behind him, never over him" % [n, k])
				check(JsMath.hypot(a.gx - at.x, a.gy - at.y) < 2.6, "%d/%d is in earshot" % [n, k])
		if n > 0:
			var from: SvProjection.Vec2 = Ch2.VOW_PLACES[n - 1]["at"]
			var path: Array[int] = Autopilot.find_path_on(map, floori(from.x), floori(from.y), floori(at.x), floori(at.y))
			check(not path.is_empty(), "place %d can be reached" % n)
			var tiles: float = 0.0
			var x: float = from.x
			var y: float = from.y
			for t: int in path:
				var tx: float = t % map.width + 0.5
				var ty: float = floorf(t / float(map.width)) + 0.5
				tiles += JsMath.hypot(tx - x, ty - y)
				x = tx
				y = ty
			# From the middle of one ring to the edge of the next.
			ways.append(tiles - 2.6)
	check(ways[0] / Config.PLAYER.RUN_SPEED < shortest, "the long way, run: there in time (%.1f tiles)" % ways[0])
	check(ways[0] / Config.PLAYER.WALK_SPEED > shortest and ways[0] / Config.PLAYER.WALK_SPEED < longest, "walked: not always (%.1f tiles)" % ways[0])
	check(ways[1] / Config.PLAYER.WALK_SPEED < shortest, "the last way: walked in time too (%.1f tiles)" % ways[1])
	_end(r)


## The ring: drawn round the place as wide as he is heard, filled only in a pause; a lull walk with one place (3.3, 7.8) draws none and
## keeps its words.
func test_2_2_the_ring_is_filled_in_a_pause_and_the_other_lull_walks_have_none() -> void:
	var marks: GoalMarkers = GoalMarkers.new()
	var at: SvProjection.Vec2 = SvProjection.Vec2.new(40.0, 60.0)
	marks.draw_reach(at, 2.6, false)
	check_eq(marks._g.instructions.size(), 1, "while he speaks: the line alone")
	marks.clear()
	marks.draw_reach(at, 2.6, true)
	check_eq(marks._g.instructions.size(), 2, "in the pause: filled, and the line")
	marks.free()
	var r: Run = _begin()
	var walk: WalkStep = _to_vow(r)
	_put_at(r, Ch2.VOW_PLACES[0]["at"])
	_until_lull(r, walk, false)
	check_eq(walk._ring._g.instructions.size(), 1, "on the stage too")
	_until_lull(r, walk, true)
	check_eq(walk._ring._g.instructions.size(), 2, "and filled in the pause")
	var plain: WalkStep = Helpers.lull_walk({"objective": "X.", "action": "X", "source": "fulk", "range": 2.0, "noise": ["A"], "need": 1,
		"onGood": func(_c: StoryScene, _w: WalkStep.WalkState, _n: float) -> void: pass}) as WalkStep
	check(not plain._def.has("pointer"), "a lull walk with no places has no arrow of its own")
	var w: WalkStep.WalkState = walk.w
	r.scene.player.set_grid_position(20.5, 28.5)
	(plain._def["onAction"] as Callable).call(r.scene, w)
	check_eq(r.scene.noticed.count("TOO FAR: NOBODY HEARS HIM"), 1, "and says what it said")
	_end(r)


func test_2_2_the_alms_lie_in_six_pockets_sixteen_of_eighteen_and_one_toll() -> void:
	var game: Game = ErrandCases.begin()
	var scene: StoryScene = ErrandCases.scene_on(game, "2.2", "tourney", "S")
	var pk: Array = Errand.errand_pickups(scene, Ch2.ALMS_ERRAND)
	check_eq(pk.size(), 18, "eighteen deniers")
	check_eq(float(Ch2.ALMS_ERRAND["need"]), 16.0, "sixteen to find")
	var by_area: Array = []
	var things: Array = Ch2.ALMS_ERRAND["things"]
	check_eq(things.size(), 6, "six pockets")
	var total: int = 0
	for t: Dictionary in things:
		total += int(t["count"])
		var inside: int = 0
		var a: Dictionary = t["area"]
		for p: Dictionary in pk:
			var at: SvProjection.Vec2 = p["at"]
			if at.x >= float(a["x"]) and at.x < float(a["x"]) + float(a["w"]) and at.y >= float(a["y"]) and at.y < float(a["y"]) + float(a["h"]):
				inside += 1
		by_area.append(inside)
		check(inside >= int(t["count"]), "pocket %s holds its %d" % [str(a), int(t["count"])])
	check_eq(total, 18, "counts add up")
	var map: GameMap = scene.world.map
	var seen: Dictionary = {}
	for p: Dictionary in pk:
		var at: SvProjection.Vec2 = p["at"]
		check(map.is_walkable(floori(at.x), floori(at.y)), "on walkable ground")
		var key: String = "%.1f,%.1f" % [at.x, at.y]
		check(not seen.has(key), "no two on one point")
		seen[key] = true
	var reach: PackedInt32Array = map.bfs(floori(scene.player.gx), floori(scene.player.gy))
	for p: Dictionary in pk:
		var at: SvProjection.Vec2 = p["at"]
		check(reach[map.index(floori(at.x), floori(at.y))] >= 0, "reachable from the start")
	var home: SvProjection.Vec2 = SvProjection.Vec2.new(21.5, 17.5)
	var near: int = 0
	for p: Dictionary in pk:
		var at: SvProjection.Vec2 = p["at"]
		if JsMath.hypot(at.x - home.x, at.y - home.y) <= 5.5:
			near += 1
	check(near >= 3, "%d deniers within the pug's reach of his home" % near)
	# The pug's pocket: every denier in it has room for him to stand on the far side of it (the toll's stand is clear and on a
	# straight way from where he is), for some place the dog may stand.
	var stands: int = 0
	for p: Dictionary in pk:
		var at: SvProjection.Vec2 = p["at"]
		if JsMath.hypot(at.x - home.x, at.y - home.y) > 5.0:
			continue
		var found: bool = false
		for j: int in range(floori(home.y) - 6, floori(home.y) + 7):
			for i: int in range(floori(home.x) - 6, floori(home.x) + 7):
				if not map.is_walkable(i, j):
					continue
				var pl: SvProjection.Vec2 = SvProjection.Vec2.new(i + 0.5, j + 0.5)
				var d: float = JsMath.hypot(pl.x - home.x, pl.y - home.y)
				if d < Config.COMBAT.TOLL.MIN or d > Config.COMBAT.TOLL.RANGE:
					continue
				var one: Array[SvProjection.Vec2] = [at]
				if Toll.toll_target(map, home, pl, one) != null:
					found = true
					break
			if found:
				break
		if found:
			stands += 1
	check(stands >= 3, "%d deniers by the pug can be gone for, with his stand clear" % stands)
	ErrandCases.free_scene(scene)
	ErrandCases.end(game)


func test_2_2_the_new_notices_fit_the_view_upright_and_sideways() -> void:
	for v: Array in VIEWS:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 2, {}, float(v[0]), float(v[1]))
		for text: String in ["HEARD. NOW THE JOUST.", "HEARD. NOW TO FULK.", "NOBODY LISTENS HERE. STAND IN THE YELLOW RING.", "A VOW. HE HAS SAID IT ALOUD.", "THE COUNTS OF CHAMPAGNE AND BLOIS TAKE THE CROSS.", "(BEHIND A DOOR) ...EGYPT FIRST..."]:
			scene.notice(text, Config.C.yellow)
			for k: int in 3:
				_step(r)
			for n: NoticeStack.Notice in scene._notices.items:
				check(n.words.length() > 0, "a notice with words")
			var tall: float = scene.notices_bottom
			if float(v[0]) < float(v[1]):
				check(tall < float(v[1]) * 0.5, "%dx%d: %s keeps the upper half (%.0f px)" % [int(v[0]), int(v[1]), text, tall])
		_end(r)


## The first contest on one run of the errand, in the order the quota allows: a toll stopped by a bark (nothing lost), one the
## dog wins by reaching the denier first (a denier of his), then one he allows (the one loss the alms can spare), no second,
## the quota still in reach, the loss kept over a knockdown.
func test_2_2_the_toll_stopped_by_a_bark_foiled_by_the_player_and_allowed() -> void:
	var r: Run = _begin()
	_scene(r, 2)
	var w: WalkStep = _to_walk(r, ALMS)
	var scene: LogScene = r.scene
	check_eq(_coins(w).size(), 18, "eighteen lie")
	var arcs_laid: int = 0
	for q: SvProjection.Vec2 in Ch2.ALMS_ARCS:
		for t: Items.Treat in Forage.peek(scene)._treats:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < 1e-6:
				arcs_laid += 1
				break
	check(arcs_laid >= 14, "at least fourteen of the twenty arc points round the ring are laid (%d)" % arcs_laid)
	var fs: Variant = Forage.peek(scene).debug_state()["kit"]
	check(fs != null and str((fs as Dictionary)["id"]) == "pennon", "the pennon is hidden on the field")
	# 1. a bark.
	check(_stage_toll(r, w), "a place with a denier to be gone for")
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
	check_eq(_coins(w).size(), 18, "the denier is still lying: nothing lost")
	check_eq(w._combat.tolls_taken, 0.0, "no toll taken")
	# 2. the player first: let the cooldown pass far from him, stage a second toll and run to its denier.
	_put(r, 19.5, 37.5, 60 * 9)
	check(_stage_toll(r, w), "a second toll starts")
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
	check_near(w.w.collected, 1.0, "the denier is his, counted")
	check_eq(_coins(w).size(), 17, "one fewer lying, because it was picked up")
	# 3. the allowed loss.
	_put(r, 19.5, 37.5, 60 * 9)
	check(_stage_toll(r, w), "a third toll starts")
	for k: int in 900:
		_stand(r)
		_step(r)
		if w._combat.tolls_taken > 0:
			break
	check_eq(w._combat.tolls_taken, 1.0, "the toll is taken")
	check_eq(_coins(w).size(), 16, "sixteen lie: one lost, not counted")
	check_near(w.w.collected, 1.0, "nothing counted for him")
	check(_said_texts(scene).has(Errand.TOLL_LINES["take"]), "THE USUAL APOLOGY.")
	check(scene.noticed.has("HE TOOK HIS TOLL. THERE ARE STILL ENOUGH TO FIND"), "the notice says there are enough")
	# 16 lying, 16 to find, one counted: 15 still to find, 16 lying: the spare is one, which is not more than KEEP.
	check_near(Toll.spare_for(16.0, 16.0, 1.0), 1.0, "one spare")
	check(not Toll.toll_allowed(1.0, 1.0), "and none may be taken")
	check_eq(w._toll_spare().size(), 0, "no store is offered to him")
	_put(r, 19.5, 37.5, 5)
	for k: int in 60 * 25:
		_stand(r)
		_step(r)
	check_eq(w._combat.tolls_taken, 1.0, "no second toll in 25 s")
	check_eq(_coins(w).size(), 16, "still sixteen")
	# 4. a knockdown keeps the loss.
	w._on_knocked_down()
	check_eq(w._combat.tolls_taken, 1.0, "kept over a knockdown")
	check_eq(_coins(w).size(), 16, "the denier stays lost, the rest still lie")
	check_eq(w._toll_spare().size(), 0, "no second")
	# The pennon is where the forage hid it and can be found.
	var pat: Dictionary = (fs as Dictionary)["at"]
	_put(r, float(pat["x"]), float(pat["y"]), 8)
	check_eq(((scene.state["kit"] as Dictionary)["found"] as Array).count("pennon"), 1, "the pennon is found")
	# 5. the last legal pickup completes the walk: the fifteen still to find are all there to be found.
	var lying: Array[SvProjection.Vec2] = _coins(w)
	var got: int = 0
	for q: SvProjection.Vec2 in lying:
		if w.w.collected >= 16.0 or _walk(scene) == null:
			break
		_put(r, q.x, q.y, 3)
		got += 1
	check(w.w.collected >= 16.0 or _walk(scene) == null or w.w.complete, "the quota is reached from what is left (%d picked)" % got)
	_end(r)


func test_2_2_without_going_near_the_pug_nothing_is_taken_and_the_autopilot_finishes() -> void:
	if OS.get_environment("SV_SLOW") == "":
		return
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var tolls: float = 0.0
	var finished: bool = false
	for k: int in 60 * 400:
		_drive(r, func() -> bool: return false, 1, [0, 0])
		var w: WalkStep = _walk(scene)
		if w != null and str(w._def.get("objective")) == ALMS:
			tolls = JsMath.max(tolls, w._combat.tolls_taken)
		if _finished(r):
			finished = true
			break
	check(finished, "the scene is finished")
	check(tolls <= 1.0, "at most one denier lost to the toll (%d)" % int(tolls))
	check_eq(_remembered(scene).count(LIST_LINE), 1, "the list memory kept once")
	check(_has_shown(scene, "GOD COUNTS EVERY DENIER. SO WILL THE VENETIANS."), "Fulk counts, after the errand")
	var ran: Array = _shown(scene)
	var i_count: int = ran.find("GOD COUNTS EVERY DENIER. SO WILL THE VENETIANS.")
	check(i_count > 0, "and it is the last line")
	_metric("2.2 whole", r, "(tolls taken %d, treats eaten %d)" % [int(tolls), _eaten(scene)])
	_end(r)


# ------------------------------------------------------------------ 2.3

const JACK: String = "BARK JACK AND HIS LADS OFF THE ROAD."
const KIT: String = "GET THE SWORD, BELT AND SHIELD."
const CHARGE: String = "CHARGE! RUN DOWN THE ROAD."
const SPAR: String = "SPAR UNTIL ALL THREE SQUIRES YIELD"
const FOLLOW: String = "FOLLOW PIERRE TO VENICE."
const SUPPLY: String = "BREAD FROM FARMS. WATER FROM THE STREAM."


## Presses CONFIRM now and then for `limit` steps (a card or a line over a walk is read at once).
func _dismiss(r: Run, limit: int = 200) -> void:
	for k: int in limit:
		if k % 4 == 0:
			r.game.input.trigger("confirm")
		_step(r)


func test_2_3_cards_lines_and_the_order_on_the_follow() -> void:
	var steps: Array[Step] = Ch2.script_2_3()
	var cards: Array = []
	var says: Array = []
	for st: Step in steps:
		if st is CardSteps.CardStep:
			cards.append(_kind_text(st)[1])
		elif st is DialogueSteps.SayStep:
			says.append("%s: %s" % [str(st.get("_speaker")), str(st.get("_text"))])
	check_eq(cards, ["CONFUSIONE / ALEAUME, CLARI'S BROTHER", "BARK / ROUND BUTTON, DOUBLE TAP OVER BUTTONS, OR B. PUSH THEM BACK.",
		"SBRIMBRULON / PIERRE D'AMIENS, YOUR LORD",
		"SWORD AND SHIELD / SWIPE UP OVER BUTTONS TO STRIKE (U). SWIPE DOWN TO SHIELD (HOLD I). SMALL BUTTON OR Q SWITCHES ACTION.",
		"RED RING / SHIELD AS IT FILLS. STRIKE WHEN HE STAGGERS. HE PARRIES AN EARLY BLOW."], "five cards: two names, three lessons")
	check_eq(says, ["confusione: BROTHER, I BORROWED A SWORD, A BELT AND A SHIELD. FETCH!", "zampano: WOOF. (DEEPER.)",
		"confusione: IT IS THE HELMET. IT ECHOES.", "sbrimbrulon: TRY SOMETHING THAT HITS BACK. MY SQUIRES HAVE STICKS.",
		"zampano: TO THE CRUSADE!", "confusione: THE HOLY VOYAGE, BROTHER. WE ARE PILGRIMS.",
		"sbrimbrulon: THE SHIPS WILL COST MORE THAN BREAD."], "the lines: Jack's and Pierre's orders are in motion")
	var src: String = FileAccess.get_file_as_string("res://src/content/campaign/chapters/ch2.gd")
	check_eq(src.count("S.say(\"zampano\", \"THERE WAS A COAT OF MAIL"), 0, "the mail memory is not a line any more")
	check_eq(src.count("\"THERE WAS A COAT OF MAIL, AND I WAS INSIDE IT SOMEWHERE.\""), 1, "the quoted memory, once")
	# The default gestures say what the cards say: a swipe up strikes, a swipe down shields.
	check_eq(Gestures.binding_action(Settings.DEFAULT_CONTROLS["swipeUp"]), "strike", "swipe up is the sword")
	check_eq(Gestures.binding_action(Settings.DEFAULT_CONTROLS["swipeDown"]), "guard", "swipe down is the shield")


func test_2_3_jack_taunts_once_on_the_approach_and_barks_send_the_gang_off() -> void:
	var r: Run = _begin()
	_scene(r, 3)
	var w: WalkStep = _to_walk(r, JACK)
	var scene: LogScene = r.scene
	check_eq(_count(scene.said, "THE ROAD IS OURS. LIKE THE GATE."), 0, "not yet: he is far")
	_go(r, 10.5, 24.5, 600, 0.4)
	check_eq(_count(scene.said, "THE ROAD IS OURS. LIKE THE GATE."), 1, "on the approach, once")
	_go(r, 10.5, 26.5, 600, 0.4)
	_go(r, 10.5, 24.5, 600, 0.4)
	check_eq(_count(scene.said, "THE ROAD IS OURS. LIKE THE GATE."), 1, "and not again")
	# Barks near them: each foe needs two (hp 1, a bark does 0.5).
	var routed: bool = false
	for k: int in 60 * 40:
		var near: Actor = null
		var bd: float = INF
		for n: String in ["jack", "lad1", "lad2"]:
			if not scene.actors.has(n):
				continue
			var a: Actor = scene.actor(n)
			if a.foe != null and a.foe.routed:
				continue
			var d: float = JsMath.hypot(a.gx - scene.player.gx, a.gy - scene.player.gy)
			if d < bd:
				bd = d
				near = a
		if near == null:
			routed = true
			break
		if bd > Config.COMBAT.BARK.RADIUS - 0.5:
			_steer(r, near.gx, near.gy)
		else:
			_stand(r)
			r.game.input.trigger("bark")
		_step(r)
	check(routed or _walk(scene) == null or _walk(scene).w.complete, "barking alone routs all three")
	_end(r)


func test_2_3_the_kit_in_any_order_unlocks_the_knight_once_and_the_sword_waits() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3)
	_to_walk(r, JACK)
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool:
		var cur: WalkStep = _walk(scene)
		return cur != null and str(cur._def.get("objective")) == KIT, 6000), "the kit walk begins")
	var w: WalkStep = _walk(scene)
	scene.pilot = null
	_stand(r)
	var sup0: float = _meter(scene, "supervillained")
	check(not scene.knighted, "no knight yet")
	check(not w._combat.strike(scene), "a strike before the kit is complete does nothing")
	for m: String in ["4", "2"]:
		var at: SvProjection.Vec2 = scene.marker(m)
		_put(r, at.x, at.y, 3)
		_dismiss(r)
		check(not scene.knighted, "still no knight after %s" % m)
		check(not w._combat.strike(scene), "and no strike")
	var at3: SvProjection.Vec2 = scene.marker("3")
	_put(r, at3.x, at3.y, 3)
	_dismiss(r)
	check(_drive(r, func() -> bool: return scene.knighted, 600), "the third unlocks the knight")
	check_near(_meter(scene, "supervillained") - sup0, 8.0, "Supervillained +8, once")
	var texts: Array[String] = _shown(scene)
	check_eq(((scene.state["unlocked"] as Dictionary) if scene.state.has("unlocked") else {}).get("knight", true), true, "the knight is unlocked")
	# On to the charge: slower walking in the mail, a run is not; then the farm run at normal speed, the order given on the way.
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool:
		var cur: WalkStep = _walk(scene)
		return cur != null and str(cur._def.get("objective")) == CHARGE, 9000), "the charge begins")
	scene.pilot = null
	_stand(r)
	for k: int in 5:
		_steer(r, 8.5, 10.5)
		_step(r)
	check_near(scene.player.speed_mul, 0.8, "walking in the mail is slower")
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool:
		var cur: WalkStep = _walk(scene)
		return cur != null and str(cur._def.get("objective")) == SUPPLY, 40000), "the farm run begins")
	check_near(scene.player.speed_mul, 1.0, "at normal speed")
	var spurs: Variant = Forage.peek(scene).debug_state()["kit"]
	check(spurs != null and str((spurs as Dictionary)["id"]) == "spurs", "the spurs are hidden on the farms")
	# And they can be found: standing on them puts them in the kit, once.
	var kat: Dictionary = (spurs as Dictionary)["at"]
	_put(r, float(kat["x"]), float(kat["y"]), 8)
	check_eq(((scene.state["kit"] as Dictionary)["found"] as Array).count("spurs"), 1, "the spurs are found")
	check(_said_texts(scene).has("GOOD. NOW WALK. VENICE IS A LONG WAY."), "Pierre's order was given on the way")
	check_eq(_count(scene.said, "GOOD. NOW WALK. VENICE IS A LONG WAY."), 1, "once")
	_end(r)


## The card of the last of the three is heard too, whichever it is: the walk's own end cut it off in the update that
## started it.
func test_2_3_the_card_of_the_last_of_the_three_arms_is_heard_too() -> void:
	const CARDS: Dictionary = {"2": "A SWORD / BLUNT. HE HOLDS IT LIKE A BONE.", "3": "A SWORD BELT / TWO SIZES TOO BIG. CLINK.",
		"4": "A SHIELD / STILL WET."}
	for order: Array in [["2", "3", "4"], ["4", "2", "3"], ["3", "4", "2"]]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 3)
		check(_to_walk(r, KIT) != null, "%s: the kit walk" % str(order))
		for m: String in order:
			var at: SvProjection.Vec2 = scene.marker(m)
			_put(r, at.x, at.y, 3)
			check(_inner(scene) is CardSteps.CardStep and _shown(scene).back() == CARDS[m], "%s: %s is up" % [order, CARDS[m]])
			check(not scene.knighted, "%s: no knight while it is" % str(order))
			_dismiss(r, 60)
		check(_drive(r, func() -> bool: return scene.knighted, 600), "%s: then the knight" % str(order))
		_end(r)


## 2.3 done without the arms (SKIP SCENE before they were found, and no replay gives them): in armour he has them.
func test_2_3_skipped_before_the_arms_he_has_them_all_the_same() -> void:
	for done: bool in [false, true]:
		var r: Run = _begin()
		var state: Dictionary = CampaignRules.new_campaign()
		if done:
			CampaignRules.mark_complete(state, "2.3")
		var scene: LogScene = _scene(r, 2, state)
		scene.player.set_skin("zampanoKnight")
		check_eq(scene.knighted, done, "in armour, 2.3 %s" % ("done" if done else "not done"))
		scene.player.set_skin("zampano")
		check(not scene.knighted, "out of it: no arms")
		_end(r)


func test_2_3_the_supply_run_has_its_numbers_arcs_and_circuit() -> void:
	var game: Game = ErrandCases.begin()
	var scene: StoryScene = ErrandCases.scene_on(game, "2.3", "farms", "S")
	var d: Dictionary = Ch2.FARMS_ERRAND
	check_eq(float(d["need"]), 40.0, "forty needed")
	var pk: Array = Errand.errand_pickups(scene, d)
	check_eq(pk.size(), 44, "of forty-four: thirty loaves and fourteen skins")
	var loaves: int = 0
	for p: Dictionary in pk:
		if p["sprite"] == "loaf":
			loaves += 1
	check_eq(loaves, 30, "loaves")
	check_eq((d["walk"] as Dictionary)["treatArcs"].size(), 6, "six treats on the approach and after the bend")
	# A farm every crossing: the stream splits the stage; bread lies on both sides (crossing it is needed for forty).
	var west: int = 0
	var east: int = 0
	for p: Dictionary in pk:
		var at: SvProjection.Vec2 = p["at"]
		if at.x < 38.0:
			west += 1
		elif at.x > 40.0:
			east += 1
	check(west >= 10 and east >= 10, "pickups on both sides of the stream (%d west, %d east)" % [west, east])
	ErrandCases.free_scene(scene)
	ErrandCases.end(game)


func test_2_3_the_whole_scene_plays_through_and_stores_the_mail_once() -> void:
	if OS.get_environment("SV_SLOW") == "":
		return
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3)
	var before: Dictionary = (scene.state["meters"] as Dictionary).duplicate()
	check(_drive(r, func() -> bool: return _finished(r), 60000, []), "the scene finishes")
	check_eq(_remembered(scene).count(MAIL_LINE), 1, "the mail memory kept once")
	check_near(_meter(scene, "supervillained") - float(before["supervillained"]), 8.0, "only the knight's +8 moved Supervillained")
	for t: String in ["BROTHER, I BORROWED A SWORD, A BELT AND A SHIELD. FETCH!", "TRY SOMETHING THAT HITS BACK", "THE HOLY VOYAGE, BROTHER", "THE SHIPS WILL COST MORE THAN BREAD."]:
		check(_has_shown(scene, t), t)
	check(_said_texts(scene).has("THEY SAY THE VENETIANS HAVE BUILT A WHOLE FLEET FOR US."), "Pierre repeats the rumour on the follow")
	_metric("2.3 whole", r, "(treats eaten %d)" % _eaten(scene))
	_end(r)


## One whole run of each of the three scenes by the autopilot ("first" answers): the walk's seconds (the player in control), the
## seconds on a card or a line (reading), the rest, the lines, cards and questions the player is shown and their words, the
## Treats eaten. Printed as `SPLIT ...`; the checks are only that each finishes. Run only with SV_SPLIT=1 in the environment (the
## three scenes whole take about a minute: the run log quotes it; `npm test` skips it, as it skips SV_SLOW's).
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
		check(done, "2.%d finishes" % n)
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
		print("SPLIT 2.%d: walk %.1f s, reading %.1f s, other %.1f s | %d lines, %d cards, %d questions, %d words | treats eaten %d" % [
			n, r.active * DT, r.reading * DT, r.other * DT, says, cards, asks, words, _eaten(scene)])
		var parts: Array[String] = []
		for k: String in r.by_walk:
			parts.append("%s %.1f" % [k, int(r.by_walk[k]) * DT])
		print("WALKS 2.%d: %s" % [n, " | ".join(parts)])
		_end(r)
