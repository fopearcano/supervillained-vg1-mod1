extends TestCase
## Godot-only (SV-Bowl prompt 02, the park and the neighbourhood): scenes 1.0, 1.1, 1.2, 1.4 and 1.5 as the player plays them,
## the real scripts on real stages with scripted input (the stick through `input.override`, presses through `input.trigger`,
## the autopilot where a scene is only to be got through). What it holds:
## - 1.0: the entry card is the one cue and the replay note; the walk is still its own scene with an empty script;
## - 1.1: both exit moves kept; the lecture-free scene: no recap lines, the memory stored once (a replay adds nothing); the
##   paw comes only after Confusione has had her time to arrive; the walk's treat arcs (the rising curve, the shorter turn,
##   a direct walk) all reach the gate, the arcs are laid where the scene reserved them;
## - 1.2: no heading cards, each of the five lessons named in dialogue and landing on every path (race won or lost, the
##   three biscuit answers, both mirror answers, a replay without notices), Jack's fallback after fourteen pushes without a
##   bark, the end of the scene on the spot 1.3 begins on, facing it, and 1.3 on the same campaign from there;
## - 1.4: no gate caption, no explanation; the pair's banter in motion once; the arcs lie outside the pair's ground; both are
##   routed, the ball is brought back and the dash, the flags and the memory land once;
## - 1.5: the approved sentence once, between the Professor's Venice aside and the sail, after either answer, held-input safe,
##   neither stored nor rewarded, the same on a replay; no HOME card; the ball beside the bed first.
## The numbers it prints (`METRIC ...`: active steps of walks, reading steps of cards and lines, treats eaten) are what the
## run log quotes; the checks do not depend on them.

const SCRATCH: String = "user://test-storage/park-lane/"
const DT: float = 1.0 / 60.0
const CAST: Array[String] = ["zampano", "bagnaskiz", "sbrimbrulon", "jack", "watson", "confusione", "professor", "crowdA",
	"crowdB", "crowdC", "santina", "gomona", "menomale"]
const THOUGHT: String = "IF I WERE A KNIGHT, THEY'D LET ME DRINK."
const BUCKET: String = "THERE WAS A BUCKET, AND IT FELT LIKE A HELMET."
const GATE: String = "THERE WAS A GATE, AND IT WAS A CHIHUAHUA."
const BALL: String = "THERE WAS A BALL, AND IT WAS STRONGER THAN ME."
const BED: String = "THERE WAS A BED, AND IT WAS THE ONLY PLACE THAT WAS MINE."
const SHARDS: Array[String] = ["COURAGE: GO ON, EVEN TREMBLING", "A GREAT HEART: SIZE DOES NOT COUNT",
	"WISDOM: ASK IF IT IS PRUDENT", "SELF-RESPECT: A POOR KNIGHT IS STILL A KNIGHT", "HONOUR: DO NOT TURN BACK"]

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


## Scene 1.`n`, made and entered (the campaign as `state`, or a new one); the autopilot attached.
func _scene(r: Run, n: int, state: Dictionary = {}, w: float = 216.0, h: float = 400.0) -> LogScene:
	var chapter: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	var sub: CampaignTypes.SubLevelDef = chapter.sub_levels[n]
	check_eq(sub.id, "1.%d" % n, "the sub-level")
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


## Steps until `until` holds, at most `limit`; whether it did. `picks` answer the scene's questions in turn (an index each);
## `lose_race` stands still through 1.2's race until Confusione has the desk.
func _drive(r: Run, until: Callable, limit: int, picks: Array = [], lose_race: bool = false) -> bool:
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
		var w: WalkStep = _walk(scene)
		if lose_race and not r.race_done and w != null and str(w._def.get("objective")) == "FIRST TO THE DESK!" and scene.pilot != null:
			scene.pilot = null
		if scene.pilot == null and w != null and str(w._def.get("objective")) == "FIRST TO THE DESK!":
			_stand(r)
			var conf: Actor = scene.actor("conf")
			if JsMath.hypot(conf.gx - 5.4, conf.gy - 4.0) < 0.5:
				scene.pilot = r.pilot_on
				r.race_done = true
		elif scene.pilot == null and lose_race:
			scene.pilot = r.pilot_on
		_step(r)
	return until.call()


func _finished(r: Run) -> bool:
	return bool(r.scene.debug_state()["finished"])


## A card line's text: a String, or the spans `Names.with_names` makes of it (their texts joined).
static func _flat(v: Variant) -> String:
	if v is String:
		return v
	var out: String = ""
	for sp: Variant in v:
		out += str((sp as Dictionary)["text"]) if sp is Dictionary else str(sp)
	return out


func _book(scene: StoryScene, key: String) -> Array:
	return (scene.state["book"] as Dictionary)[key]


func _count(arr: Array, text: String) -> int:
	var n: int = 0
	for s: Array in arr:
		if s[0] == text:
			n += 1
	return n


func _index(arr: Array, text: String) -> int:
	for k: int in arr.size():
		if (arr[k] as Array)[1] == text:
			return k
	return -1


func _eaten(scene: StoryScene) -> int:
	return int((scene.state["belly"] as Dictionary)["treats"])


func _treats(scene: StoryScene) -> Array[Items.Treat]:
	var f: Forage = Forage.peek(scene)
	var out: Array[Items.Treat] = []
	if f != null:
		for t: Items.Treat in f._treats:
			out.append(t)
	return out


func _meter(scene: StoryScene, key: String) -> float:
	return float((scene.state["meters"] as Dictionary)[key])


func _metric(label: String, r: Run, extra: String = "") -> void:
	print("METRIC %s: walk %.1f s, reading %.1f s, other %.1f s (steps at 60/s)%s" % [label, r.active * DT, r.reading * DT,
		r.other * DT, " " + extra if extra != "" else ""])


## Drives the walk of `objective` begun (its first step).
func _to_walk(r: Run, objective: String, limit: int = 3000) -> bool:
	return _drive(r, func() -> bool:
		var w: WalkStep = _walk(r.scene)
		return w != null and str(w._def.get("objective")) == objective, limit)


# ------------------------------------------------------------------ 1.0

func test_1_0_the_entry_card_is_one_cue_and_the_replay_note() -> void:
	var ch: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	var sub: CampaignTypes.SubLevelDef = ch.sub_levels[0]
	check_eq(sub.id, "1.0", "the park")
	check_eq(sub.happens, "EAT THE TREATS BEFORE HUNGER WINS.", "the entry cue")
	check_eq(sub.green_zone, 1, "still the Green Zone walk, its own scene")
	check_eq(sub.script_fn.call().size(), 0, "its script is empty by design")
	var first: Array = StoryCards.sub_level_card(ch, sub, false)
	var texts: Array[String] = []
	for line: Dictionary in first:
		texts.append(_flat(line["text"]))
	check(texts.has("EAT THE TREATS BEFORE HUNGER WINS."), "the card says the cue")
	check_eq(texts.size(), 3, "the level, its title and the cue: no preamble, no preview of the bowl")
	for t: String in texts:
		check(not t.contains("WATER BOWL") and not t.contains("BAGNASKIZ"), "no neighbourhood preamble: %s" % t)
	var replay: Array = StoryCards.sub_level_card(ch, sub, true)
	check_eq(replay.size(), 4, "the replay note kept")
	check_eq(str((replay[3] as Dictionary)["text"]), "REPLAY: THE CAMPAIGN WILL NOT CHANGE", "the replay notice")
	# The briefing and the walk's own tips teach hunger, cleaning and barking (the park's scene, unchanged).
	check(FileAccess.file_exists("res://src/core/flow/green_zone/green_zone_scene.gd"), "the park's scene is its own file")


# ------------------------------------------------------------------ 1.1

func test_1_1_has_no_recap_lines_and_keeps_both_exit_moves() -> void:
	var steps: Array[Step] = Ch1.script_1_1()
	var cards: Array = []
	var says: Array = []
	for s: Step in steps:
		if s.kind == "Object":
			continue
		if s is CardSteps.CardStep:
			cards.append(_kind_text(s)[1])
		if s is DialogueSteps.SayStep:
			says.append(str(s.get("_text")))
	check_eq(cards, [" / HE DOZES OFF.", "CLONK / ", "SLAP! / "], "three cards, one line each, none for the paw")
	check_eq(says, ["OOPS, MAN. IT SUITS YOU.", "THE WHOLE LANE SAW.", "I WAS KEEPING MY HEAD UP."], "the lines left")
	var src: String = FileAccess.get_file_as_string("res://src/content/campaign/chapters/ch1.gd")
	var part: String = src.substr(src.find("static func script_1_1()"), src.find("static func _sub_1_2()") - src.find("static func script_1_1()"))
	check_eq(part.count("S.move(\"zampano\""), 2, "both automatic exit moves are kept")
	check(part.contains("SvProjection.Vec2.new(12.5, 7.4)") and part.contains("SvProjection.Vec2.new(12.5, 5.4)"),
		"through the gap and under the arch")
	check(not part.contains("THE GATE IS RIGHT HERE"), "the recap after the slap is gone")
	check(not part.contains("A PAW COMES IN FROM OUTSIDE THE FRAME"), "the paw's description is gone")


func test_1_1_confusione_has_her_time_to_arrive_and_the_scene_plays_through() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	var slap_at: int = -1
	var came_at: int = -1
	var wait_steps: int = 0
	for k: int in 6000:
		_step(r)
		var cur: Step = _inner(scene)
		if cur is ControlSteps.WaitStep:
			wait_steps += 1
		if came_at < 0 and scene.actors.has("conf"):
			came_at = r.steps
		if slap_at < 0 and cur is CardSteps.CardStep and str(cur.get("_big")) == "SLAP!":
			slap_at = r.steps
		if _finished(r):
			break
	check(_finished(r), "the scene finishes")
	check(slap_at > 0 and came_at > 0, "she comes in and the slap card shows")
	# The card that held her run-in (0.9 s, nothing else on screen) is a wait of the same length now.
	check(wait_steps >= 54, "the wait that holds her arrival ran its 0.9 s (%d steps)" % wait_steps)
	check(slap_at - came_at >= 54, "at least 0.9 s between her coming in and the paw (%d steps)" % (slap_at - came_at))
	check_eq(_book(scene, "remembered").count(BUCKET), 1, "the bucket memory kept once")
	check_eq(_count(scene.said, "THE WHOLE LANE SAW."), 0, "it is a line, not a bubble")
	var ran: Array = scene.ran
	check(_index(ran, "SLAP! / ") >= 0 and _index(ran, "THE WHOLE LANE SAW.") > _index(ran, "SLAP! / "), "the line follows the slap")
	check(_index(ran, "I WAS KEEPING MY HEAD UP.") > _index(ran, "THE WHOLE LANE SAW."), "his answer follows")
	_metric("1.1 autopilot", r, "treats eaten %d" % _eaten(scene))
	# A replay on the same campaign: the Book still holds it once.
	var state: Dictionary = scene.state
	_free_scene(scene)
	r.scene = null
	var again: LogScene = _scene(r, 1, state)
	for k: int in 6000:
		_step(r)
		if _finished(r):
			break
	check(_finished(r), "the replay finishes")
	check_eq(_book(again, "remembered").count(BUCKET), 1, "a replay stores it once")
	_end(r)


## The three ways up to the ivy gate, steered by hand with the bucket on: the rising curve over the yard, the shorter turn
## along the foot of it, and a direct walk that ignores the treats.
func _lawn_route(mode: String) -> Dictionary:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	check(_to_walk(r, "WALK TO THE IVY GATE. KEEP YOUR HEAD UP."), "%s: the walk begins" % mode)
	var s0: int = r.steps
	var lead: Array = [[4.0, 16.4], [4.3, 14.6], [4.5, 12.9]]
	var route: Array = []
	if mode == "rising":
		route = lead + [[6.3, 11.3], [6.4, 9.9], [7.1, 8.5], [8.3, 7.7], [10.4, 7.5], [12.4, 7.5], [12.5, 6.5]]
	elif mode == "turn":
		route = lead + [[5.5, 11.6], [7.0, 11.5], [8.1, 10.6], [9.4, 9.9], [11.2, 9.5], [12.5, 9.2], [12.5, 6.5]]
	else:
		route = [[4.5, 13.2], [5.6, 11.7], [7.0, 11.6], [8.3, 10.3], [9.6, 9.8], [11.5, 9.4], [12.5, 9.0], [12.5, 6.5]]
	var laid: int = _treats(scene).size()
	var ok: bool = true
	for wp: Array in route:
		ok = ok and _go(r, wp[0], wp[1], 1500, 0.35)
		if not ok:
			break
	var walked: int = r.steps - s0
	# The walk completes when he is within the goal's radius of the gate.
	var reached: bool = _drive(r, func() -> bool: return _walk(scene) == null or str(_walk(scene)._def.get("objective")) != "WALK TO THE IVY GATE. KEEP YOUR HEAD UP.", 400)
	var out: Dictionary = {"ok": ok, "reached": reached, "steps": walked, "eaten": _eaten(scene), "laid": laid,
		"treats": _treats(scene).size()}
	_end(r)
	return out


func test_1_1_the_three_ways_to_the_gate_all_arrive() -> void:
	for mode: String in ["rising", "turn", "direct"]:
		var res: Dictionary = _lawn_route(mode)
		check(bool(res["ok"]), "%s: every waypoint is reachable by hand" % mode)
		check(bool(res["reached"]), "%s: the walk ends at the ivy gate" % mode)
		print("METRIC 1.1 route %s: %d steps (%.1f s) from the start to the gate, treats eaten %d of %d laid" % [mode, res["steps"],
			float(res["steps"]) * DT, res["eaten"], res["laid"]])
		if mode != "direct":
			check(int(res["eaten"]) >= 7, "%s: a collector eats most of the arc (%d)" % [mode, res["eaten"]])


func test_1_1_the_arcs_are_laid_where_the_scene_reserved_them() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 1)
	check(_to_walk(r, "WALK TO THE IVY GATE. KEEP YOUR HEAD UP."), "the walk begins")
	var treats: Array[Items.Treat] = _treats(scene)
	var arcs: Array[SvProjection.Vec2] = Ch1.LAWN_ARCS
	check_eq(arcs.size(), 12, "twelve reserved")
	var on_arc: int = 0
	for q: SvProjection.Vec2 in arcs:
		for t: Items.Treat in treats:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < 0.001:
				on_arc += 1
				break
	check_eq(on_arc, arcs.size(), "every arc point is a treat (all legal)")
	check_eq(treats.size(), 15, "the stage's nominal count (the baseline laid 14: its clusters left one out)")
	# The line up the lawn is one chain: each point within 2 tiles of the one before; the arcs fork after the third.
	for k: int in range(1, 3):
		check(JsMath.hypot(arcs[k].x - arcs[k - 1].x, arcs[k].y - arcs[k - 1].y) < 2.0, "the lead is a chain at %d" % k)
	for k: int in range(4, 7):
		check(JsMath.hypot(arcs[k].x - arcs[k - 1].x, arcs[k].y - arcs[k - 1].y) < 2.0, "the rising curve is a chain at %d" % k)
	for k: int in range(8, 12):
		check(JsMath.hypot(arcs[k].x - arcs[k - 1].x, arcs[k].y - arcs[k - 1].y) < 2.0, "the shorter turn is a chain at %d" % k)
	# None within the gate's clearance.
	var gate: SvProjection.Vec2 = scene.marker("6")
	for t: Items.Treat in treats:
		check(JsMath.hypot(t.gx - gate.x, t.gy - gate.y) >= Config.TREAT.ROUTE_END_GAP, "none within the gate's clearance")
	_end(r)


# ------------------------------------------------------------------ 1.2

## The campaign's gains in `scene` since `before` (a meters copy).
func _gain(scene: StoryScene, before: Dictionary, key: String) -> float:
	return _meter(scene, key) - float(before[key])


## One whole run of 1.2 by the autopilot with the given answers (the biscuit, then the mirror); the race lost on purpose or not.
func _play_12(picks: Array, lose_race: bool, state: Dictionary = {}) -> Dictionary:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2, state)
	var before: Dictionary = (scene.state["meters"] as Dictionary).duplicate()
	var done: bool = _drive(r, func() -> bool: return _finished(r), 12000, picks, lose_race)
	var out: Dictionary = {"done": done, "shards": _book(scene, "shards").duplicate(), "remembered": _book(scene, "remembered").duplicate(),
		"supervillained": _gain(scene, before, "supervillained"), "sentiment": _gain(scene, before, "sentiment"),
		"noticed": scene.noticed.duplicate(), "ran": scene.ran.duplicate(), "said": scene.said.duplicate(),
		"eaten": _eaten(scene), "x": scene.player.gx, "y": scene.player.gy, "facing": scene.player.facing,
		"active": r.active, "reading": r.reading, "other": r.other, "state": scene.state.duplicate(true)}
	_end(r)
	return out


func test_1_2_names_every_lesson_in_dialogue_and_has_no_heading_card() -> void:
	var res: Dictionary = _play_12([0, 0], false)
	check(bool(res["done"]), "the scene finishes")
	var texts: Array[String] = []
	var cards: Array[String] = []
	for e: Array in res["ran"]:
		if e[0] == "CardStep":
			cards.append(str(e[1]))
		elif e[0] == "SayStep":
			texts.append(str(e[1]))
	for heading: String in ["I. COURAGE", "II. A GREAT HEART", "III. WISDOM", "IV. A POOR KNIGHT", "V. HONOUR", "OUTSIDE"]:
		for c: String in cards:
			check(not c.begins_with(heading), "no heading card: %s" % c)
	check_eq(cards, [" / THE PROFESSOR'S SLIPPER."], "the one card left is the slipper")
	var all: String = " | ".join(texts)
	for must: String in ["COURAGE? EVEN THE BRAVEST TREMBLED. THEY WENT ON AT A WALK.", "A GREAT HEART IN THAT LITTLE BODY?",
			"A WISE KNIGHT TOOK COUNSEL.", "A POOR KNIGHT IS STILL A KNIGHT.", "AND HONOUR. THE COUNT OF FLANDERS TURNED BACK."]:
		check(all.contains(must), "named in a line: %s" % must)
	check(all.contains("AND A DOG DREAMS LECTURES."), "the voice to protect, shown")
	var said: Array = res["said"]
	var cue: int = -1
	for k: int in said.size():
		if said[k][0] == "BEHIND THE ARMCHAIR, SIR KNIGHT.":
			cue = k
	check(cue >= 0, "the corner cue is spoken in motion")
	if cue >= 0:
		check_near(float(said[cue][1]), 2.5, "at the chair (x)")
		check_near(float(said[cue][2]), 11.5, "at the chair (y)")
	check_eq((res["shards"] as Array).size(), 5, "five lessons in the Book")
	for s: String in SHARDS:
		check((res["shards"] as Array).has(s), "the lesson %s" % s)
	check_eq(_count(res["noticed"].map(func(t: String) -> Array: return [t]), "LESSON: COURAGE: GO ON, EVEN TREMBLING"), 1, "the lesson notice, first time")
	check_eq((res["remembered"] as Array).count("AND A DOG DREAMS LECTURES."), 1, "the dreams line stored once")
	check_eq((res["remembered"] as Array).count(GATE), 1, "the gate memory stored once")
	print("METRIC 1.2 autopilot first path: walk %.1f s, reading %.1f s, other %.1f s, treats eaten %d, gain %+.0f supervillained" % [
		float(res["active"]) * DT, float(res["reading"]) * DT, float(res["other"]) * DT, res["eaten"], res["supervillained"]])


func test_1_2_every_lesson_pays_on_every_path() -> void:
	# [picks (biscuit, mirror), lose the race, expected Supervillained, expected Sentiment]
	var cases: Array = [
		["jump, stand, race won", [0, 0], false, 3.0 + 3.0 + 0.0 + 3.0 + 3.0, 2.0],
		["look, look away, race lost", [1, 1], true, 3.0 + 1.0 + 3.0 + 0.0 + 3.0, 0.0],
		["counsel, stand, race won", [2, 0], false, 3.0 + 3.0 + 3.0 + 3.0 + 3.0, 4.0],
		["jump, look away, race lost", [0, 1], true, 3.0 + 1.0 + 0.0 + 0.0 + 3.0, 0.0],
	]
	for c: Array in cases:
		var res: Dictionary = _play_12(c[1], bool(c[2]))
		var name: String = str(c[0])
		check(bool(res["done"]), "%s: finishes" % name)
		check_eq((res["shards"] as Array).size(), 5, "%s: all five lessons still register" % name)
		check_near(float(res["supervillained"]), float(c[3]), "%s: Supervillained" % name)
		check_near(float(res["sentiment"]), float(c[4]), "%s: Sentiment (jumping and looking away give none)" % name)
		var ran: Array = res["ran"]
		var lost: bool = false
		var won: bool = false
		for e: Array in ran:
			lost = lost or e[1] == "SECOND ASHORE. STILL ASHORE."
			won = won or e[1] == "THE HEART WAS BIGGER THAN THE LEGS."
		check_eq(lost, bool(c[2]), "%s: the lost race is answered with the second-ashore line" % name)
		check_eq(won, not bool(c[2]), "%s: the won race with the heart line" % name)
		var lessons: int = 0
		for t: Variant in res["noticed"]:
			if str(t).begins_with("LESSON: "):
				lessons += 1
		check_eq(lessons, 5, "%s: five lesson notices on a first run" % name)


func test_1_2_a_replay_shows_the_lessons_without_notices() -> void:
	var first: Dictionary = _play_12([0, 0], false)
	var state: Dictionary = first["state"]
	var again: Dictionary = _play_12([0, 0], false, state)
	check(bool(again["done"]), "the replay finishes")
	var lessons: int = 0
	for t: Variant in again["noticed"]:
		if str(t).begins_with("LESSON: "):
			lessons += 1
	check_eq(lessons, 0, "no lesson notice on a replay")
	check_eq((again["shards"] as Array).size(), 5, "the Book keeps its five, none twice")
	check_eq((again["remembered"] as Array).count(GATE), 1, "the gate memory still once")
	check_eq((again["remembered"] as Array).count("AND A DOG DREAMS LECTURES."), 1, "the dreams line still once")
	var all: String = ""
	for e: Array in again["ran"]:
		if e[0] == "SayStep":
			all += " | " + str(e[1])
	for must: String in ["COURAGE? EVEN THE BRAVEST", "A GREAT HEART IN THAT LITTLE BODY?", "A WISE KNIGHT TOOK COUNSEL.",
			"A POOR KNIGHT IS STILL A KNIGHT.", "AND HONOUR. THE COUNT OF FLANDERS TURNED BACK."]:
		check(all.contains(must), "the replay still says: %s" % must)


func test_1_2_the_other_dog_has_passed_before_everybody_except_you() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	var line: Callable = func() -> bool:
		var cur: Step = _inner(scene)
		return cur is DialogueSteps.SayStep and str(cur.get("_text")) == "EVERYBODY EXCEPT YOU."
	var first: Callable = func() -> bool:
		var cur: Step = _inner(scene)
		return cur is DialogueSteps.SayStep and str(cur.get("_text")) == "GO ON. EVERYBODY PASSES."
	check(_drive(r, first, 8000), "Jack says GO ON. EVERYBODY PASSES.")
	var dog: Actor = scene.actor("d1")
	check(dog.gx < 8.45, "the other dog is still on his way as Jack says it (x %.1f)" % dog.gx)
	# The fastest reader: a press on every frame, so each line goes as soon as its guard and typing allow.
	scene.pilot = null
	var seen_at: int = -1
	for k: int in 900:
		var cur: Step = _inner(scene)
		if cur is DialogueSteps.SayStep:
			r.game.input.trigger("confirm")
		_step(r)
		if line.call():
			seen_at = k
			break
	check(seen_at > 0, "EVERYBODY EXCEPT YOU. follows")
	check(dog.gx > 8.45, "the other dog is through Jack's gap before it (x %.1f)" % dog.gx)
	var jack: Actor = scene.actor("jack")
	var gate: SvProjection.Vec2 = scene.marker("2")
	check(JsMath.hypot(jack.gx - gate.x, jack.gy - gate.y) < 0.6, "and Jack stands in the gap again (%.1f, %.1f)" % [jack.gx, jack.gy])
	_end(r)


func test_1_2_jack_gives_way_after_fourteen_pushes_without_a_bark() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	check(_to_walk(r, "GET PAST JACK. DO NOT TURN BACK.", 8000), "the lane walk begins")
	scene.pilot = null
	_stand(r)
	var pushed: int = 0
	for k: int in 2400:
		if _walk(scene) == null or str(_walk(scene)._def.get("objective")) != "GET PAST JACK. DO NOT TURN BACK.":
			break
		# Into the gap from the west, again and again; never a bark.
		var p: Zampano = scene.player
		if p.gx < 6.3:
			_steer(r, 9.0, 3.5)
		else:
			_steer(r, 9.0, 3.5)
		_step(r)
		pushed = _count(scene.said, "NOPE!")
	check(_walk(scene) == null or str(_walk(scene)._def.get("objective")) != "GET PAST JACK. DO NOT TURN BACK.", "the walk is over")
	check(pushed >= 8, "Jack said NOPE to the pushes (%d)" % pushed)
	check(scene.noticed.has("JACK WILL NOT MOVE. BARK?"), "the hint appears")
	check_eq(_count(scene.said, "WOOF!"), 0, "no bark was needed")
	_stand(r)
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _walk(scene) != null and str(_walk(scene)._def.get("objective")) == "THROUGH THE GATE TO THE BOWL.", 1500),
		"the way to the bowl opens after his line")
	_end(r)


# ------------------------------------------------------------------ 1.2 -> 1.3

func test_1_2_ends_on_the_spot_1_3_begins_on() -> void:
	var res: Dictionary = _play_12([0, 0], false)
	check(bool(res["done"]), "1.2 finishes")
	var spawn: SvProjection.Vec2 = SvProjection.Vec2.new(Ch1.BOWL_SPAWN_X, Ch1.BOWL_SPAWN_Y)
	var off: float = JsMath.hypot(float(res["x"]) - spawn.x, float(res["y"]) - spawn.y)
	check(off < Config.STORY.GOAL_RADIUS, "1.2 ends within the goal radius of 1.3's spawn (%.2f tiles)" % off)
	# He ends heading along the lane (SE on the screen); 1.3 turns him to face E as it begins, across the glitch and its card.
	check(["SE", "E"].has(str(res["facing"])), "heading along the lane: %s" % res["facing"])
	# And 1.3 on the same campaign starts exactly there, with the first bowl step, and walks the first walk without forage.
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 3, res["state"])
	check_near(scene.player.gx, Ch1.BOWL_SPAWN_X, "1.3 starts at x")
	check_near(scene.player.gy, Ch1.BOWL_SPAWN_Y, "1.3 starts at y")
	check_eq(scene.player.facing, "E", "1.3 starts facing east")
	check_eq(Ch1.BOWL_SPAWN_X, 10.5, "the pilot's spawn x")
	check_eq(Ch1.BOWL_SPAWN_Y, 3.5, "the pilot's spawn y")
	# The lane's treats ended where 1.3 begins: none of 1.3's own lie on that stretch, and its first walk lays none.
	check(_drive(r, func() -> bool: return _walk(scene) != null, 300), "1.3's first walk begins")
	check_eq(_treats(scene).size(), 0, "1.3's walk to the bowl lays no treat on the lane again")
	for q: SvProjection.Vec2 in Ch1.LANE_ARCS:
		check(q.x <= Ch1.BOWL_SPAWN_X - 0.4, "the lane's trail ends before the spawn (%.1f)" % q.x)
	for q: SvProjection.Vec2 in Ch1.BOWL_ARCS:
		check(q.x >= Ch1.BOWL_SPAWN_X + 2.0, "1.3's arcs begin well past it (%.1f)" % q.x)
	# From its spawn the dog never needs the gate again: the bowl is 3 tiles on, Jack's gap lies behind him.
	check(Ch1.BOWL_SPAWN_X > 8.45, "east of Jack's gap")
	_end(r)


func test_1_2_the_lane_trails_lead_up_to_jack_and_on_toward_the_water() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 2)
	check(_to_walk(r, "GET PAST JACK. DO NOT TURN BACK.", 8000), "the lane walk begins")
	scene.pilot = null
	_stand(r)
	var eaten0: int = _eaten(scene)
	var treats: Array[Items.Treat] = _treats(scene)
	var arcs: Array[SvProjection.Vec2] = Ch1.LANE_ARCS
	check_eq(arcs.size(), 6, "six reserved")
	var on_arc: int = 0
	for q: SvProjection.Vec2 in arcs:
		for t: Items.Treat in treats:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < 0.001:
				on_arc += 1
				break
	check_eq(on_arc, arcs.size(), "every arc point is a treat")
	check_eq(treats.size(), 16, "the stage's nominal count (the baseline laid 15)")
	for t: Items.Treat in treats:
		check(not (t.gx > 6.5 and t.gx < 8.5 and t.gy > 2.0 and t.gy < 5.0), "no treat in Jack's gap")
	# The direct walk along the lane: up to the gate, three barks, through, to the spot.
	var s0: int = r.steps
	check(_go(r, 6.2, 3.5, 900), "up to the gate")
	var eaten_to_gate: int = _eaten(scene) - eaten0
	for k: int in 3:
		r.game.input.trigger("action")
		for j: int in 40:
			_step(r)
	scene.pilot = r.pilot_on
	check(_drive(r, func() -> bool: return _walk(scene) != null and str(_walk(scene)._def.get("objective")) == "THROUGH THE GATE TO THE BOWL.", 2400),
		"Jack gave way")
	scene.pilot = null
	scene.pilot = null
	var spawn: SvProjection.Vec2 = SvProjection.Vec2.new(Ch1.BOWL_SPAWN_X, Ch1.BOWL_SPAWN_Y)
	var stop_at: float = Config.STORY.GOAL_RADIUS - 0.05
	var got: bool = false
	for k: int in 900:
		var ended: bool = _walk(scene) == null or str(_walk(scene)._def.get("objective")) != "THROUGH THE GATE TO THE BOWL."
		if ended:
			got = true
			break
		_steer(r, spawn.x, spawn.y)
		_step(r)
	_stand(r)
	check(got, "the walk ends on the spot")
	check(JsMath.hypot(scene.player.gx - spawn.x, scene.player.gy - spawn.y) < stop_at + 0.15, "within the goal radius of it")
	check_eq(eaten_to_gate, 3, "three treats up to Jack's gate")
	check_eq(_eaten(scene) - eaten0, 6, "three more past him: the whole trail, once each")
	print("METRIC 1.2 lane direct walk: %d steps (%.1f s) from the first walk to the spot, treats eaten %d" % [r.steps - s0,
		float(r.steps - s0) * DT, _eaten(scene) - eaten0])
	_end(r)


# ------------------------------------------------------------------ 1.4

func test_1_4_has_no_gate_caption_no_explanation_and_the_banter_in_motion() -> void:
	var steps: Array[Step] = Ch1.script_1_4()
	var cards: Array = []
	var says: Array = []
	for s: Step in steps:
		if s is CardSteps.CardStep:
			cards.append(_kind_text(s)[1])
		if s is DialogueSteps.SayStep:
			says.append(str(s.get("_text")))
	check_eq(cards, [], "no card at all: the gate caption and the ball in his mouth are gone")
	check_eq(says, ["MINE NOW, FOUR-EYES.", "THEY TOOK MY BALL. NOTHING MATTERS. IT WAS RED.", "IT STILL MEANS NOTHING. BUT IT IS MY NOTHING.",
		"THROUGH THE BARS, PLEASE.", "SORRY! I CAN'T STOP IT!!", "...OBVIOUSLY. EVERYTHING ROUND LEAVES."], "the lines, with Santina's one dismissal first")
	# He stands and waits: the banter is said once each in turn, apart, and no line blocks the walk.
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	scene.pilot = null
	for k: int in 1500:
		var cur: Step = _inner(scene)
		if cur is DialogueSteps.SayStep:
			r.game.input.trigger("confirm")
		if cur is WalkStep:
			break
		_step(r)
	check(_walk(scene) != null, "the walk begins")
	var t0: int = r.steps
	var asked_at: int = -1
	var answered_at: int = -1
	for k: int in 480:
		_step(r)
		for e: Array in scene.said:
			if e[0] == "AM I BEING MEAN ENOUGH?" and asked_at < 0:
				asked_at = r.steps
			if e[0] == "BARELY, MENOMALE." and answered_at < 0:
				answered_at = r.steps
	check(asked_at > 0 and answered_at > 0, "both bubbles are said while he stands")
	check(answered_at - asked_at >= 90, "the answer comes at least 1.5 s after the question (%d steps)" % (answered_at - asked_at))
	check(asked_at - t0 < 120, "the question comes within the first two seconds")
	check_eq(_count(scene.said, "AM I BEING MEAN ENOUGH?"), 1, "the question once")
	check_eq(_count(scene.said, "BARELY, MENOMALE."), 1, "the answer once")
	# The treats lie outside the ground the pair range over.
	var gom: Dictionary = (scene.actor("gomona") as Actor).behavior
	var men: Dictionary = (scene.actor("menomale") as Actor).behavior
	var gc: SvProjection.Vec2 = gom["center"]
	var mc: SvProjection.Vec2 = men["center"]
	for q: SvProjection.Vec2 in Ch1.KEEP_AWAY_ARCS:
		check(JsMath.hypot(q.x - gc.x, q.y - gc.y) > float(gom["radius"]) + 0.1, "outside Gomona's ground: (%.1f, %.1f)" % [q.x, q.y])
		check(JsMath.hypot(q.x - mc.x, q.y - mc.y) > float(men["radius"]) + 0.1, "outside Menomale's ground: (%.1f, %.1f)" % [q.x, q.y])
	var treats: Array[Items.Treat] = _treats(scene)
	var on_arc: int = 0
	for q: SvProjection.Vec2 in Ch1.KEEP_AWAY_ARCS:
		for t: Items.Treat in treats:
			if JsMath.hypot(t.gx - q.x, t.gy - q.y) < 0.001:
				on_arc += 1
				break
	check_eq(on_arc, Ch1.KEEP_AWAY_ARCS.size(), "every arc point is a treat")
	check_eq(Ch1.KEEP_AWAY_ARCS.size(), 10, "ten reserved")
	check_eq(treats.size(), 17, "the stage's nominal count (the baseline laid 14)")
	_end(r)


func test_1_4_both_run_the_ball_comes_back_and_the_dash_lands_once() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene(r, 4)
	var before: Dictionary = (scene.state["meters"] as Dictionary).duplicate()
	check(_drive(r, func() -> bool: return _finished(r), 9000), "the scene finishes")
	var flags: Dictionary = scene.state["flags"]
	check_eq(flags.get("bulliesRouted"), true, "both bullies routed")
	check_eq(flags.get("santinaBall"), "ranOff", "the ball ran off")
	check_near(_gain(scene, before, "supervillained"), Config.STORY.BULLIES.COURAGE, "the courage paid once")
	check_eq(_book(scene, "remembered").count(BALL), 1, "the ball memory kept once")
	check_eq(_count(scene.said, "SORRY! I CAN'T STOP IT!!"), 0, "(a line, not a bubble)")
	var ran: Array = scene.ran
	check(_index(ran, "THROUGH THE BARS, PLEASE.") > _index(ran, "IT STILL MEANS NOTHING. BUT IT IS MY NOTHING."), "the order of the return")
	check(_index(ran, "SORRY! I CAN'T STOP IT!!") > _index(ran, "THROUGH THE BARS, PLEASE."), "the shake and the dash after it")
	check_eq(_index(ran, " / THE BALL IS RED. THE BALL IS ROUND. THE BALL IS IN HIS MOUTH."), -1, "the ball card is gone")
	var objectives: Array[String] = []
	for e: Array in ran:
		if e[0] == "WalkStep":
			objectives.append(str(e[1]))
	check_eq(objectives, ["BARK GOMONA AND MENOMALE OFF THE BALL.", "PICK UP SANTINA'S BALL", "BRING THE BALL TO SANTINA."], "the three walks")
	_metric("1.4 autopilot", r, "treats eaten %d" % _eaten(scene))
	_end(r)


# ------------------------------------------------------------------ 1.5

## 1.5 played by the autopilot up to the moment the thought begins (its say step current); the answer picked.
func _to_thought(r: Run, pick: int, state: Dictionary = {}) -> LogScene:
	var scene: LogScene = _scene(r, 5, state)
	var got: bool = _drive(r, func() -> bool:
		var cur: Step = _inner(scene)
		return cur is DialogueSteps.SayStep and str(cur.get("_text")) == THOUGHT, 6000, [pick])
	check(got, "the thought is reached (answer %d)" % pick)
	return scene


func test_1_5_the_thought_comes_once_after_either_answer_before_the_sail() -> void:
	for pick: int in [0, 1]:
		var r: Run = _begin()
		var scene: LogScene = _to_thought(r, pick)
		var flags: Dictionary = scene.state["flags"]
		check_eq(flags.get("ballPromise", false), pick == 0, "answer %d: only the promise sets ballPromise" % pick)
		var ball: PropEntity = null
		for e: Entity in scene.world.entities:
			if e is PropEntity and (e as PropEntity).kind == "ball":
				ball = e
		check(ball != null, "answer %d: the red ball already lies beside the bed" % pick)
		var done: bool = _drive(r, func() -> bool: return _finished(r), 3000, [pick])
		check(done, "answer %d: the scene finishes" % pick)
		var ran: Array = scene.ran
		var at: int = _index(ran, THOUGHT)
		var prof: int = _index(ran, "IN SPRING, VENICE. THE SHIPS WERE THERE. THE MONEY WAS ANOTHER MATTER.")
		var sail: int = _index(ran, "UNDER THE DESK / THE HEM OF HIS FATHER'S TROUSERS BECOMES A SAIL.")
		check(prof >= 0 and at == prof + 1 and sail > at, "answer %d: Venice, then the thought, then the sail" % pick)
		var n: int = 0
		for e: Array in ran:
			if e[1] == THOUGHT:
				n += 1
		check_eq(n, 1, "answer %d: once" % pick)
		check_eq(_index(ran, "HOME / TIRED OF THE RUNS AND THE BULLIES"), -1, "answer %d: no HOME card" % pick)
		var cards: int = 0
		for e: Array in ran:
			if e[0] == "CardStep":
				cards += 1
		check_eq(cards, 1, "answer %d: the sail is the only card" % pick)
		# No new memory, reward or Book entry.
		check_eq(_book(scene, "remembered"), [BED], "answer %d: the bed memory only" % pick)
		check_eq(_book(scene, "shards").size(), 0, "answer %d: no lesson" % pick)
		check_near(float(scene.state["meters"]["sentiment"]) - float(CampaignRules.new_campaign()["meters"]["sentiment"]), 3.0 if pick == 0 else 0.0,
			"answer %d: the promise's 3 Sentiment, nothing else" % pick)
		check_eq(_count(scene.said, "IF I WERE A KNIGHT, THEY'D LET ME DRINK."), 0, "answer %d: not a bubble as well" % pick)
		_metric("1.5 answer %d" % pick, r, "treats eaten %d" % _eaten(scene))
		_end(r)


func test_1_5_the_thought_needs_a_fresh_press_and_a_held_key_does_not_skip_it() -> void:
	var r: Run = _begin()
	var scene: LogScene = _to_thought(r, 0)
	scene.pilot = null
	var input: SvInput = r.game.input
	# A press that arrives inside the guard (the player's double press on the Professor's line) is not the thought's.
	input.trigger("confirm")
	for k: int in 6:
		_step(r)
	check(_inner(scene) is DialogueSteps.SayStep and str(_inner(scene).get("_text")) == THOUGHT, "a press inside the 0.15 s guard is dropped")
	# Nothing pressed for three seconds (a key still held down sends no new press): it stays.
	for k: int in 180:
		_step(r)
	check(_inner(scene) is DialogueSteps.SayStep and str(_inner(scene).get("_text")) == THOUGHT, "it waits for a fresh press")
	check(not _finished(r), "the scene has not gone on")
	# A fresh press ends it (the text is already typed out by now).
	input.trigger("confirm")
	for k: int in 3:
		_step(r)
	check(not (_inner(scene) is DialogueSteps.SayStep and str(_inner(scene).get("_text")) == THOUGHT), "a fresh press moves on")
	_end(r)


func test_1_5_rapid_presses_still_give_it_a_readable_beat() -> void:
	var r: Run = _begin()
	var scene: LogScene = _to_thought(r, 1)
	scene.pilot = null
	var shown: int = 0
	var gone: bool = false
	for k: int in 240:
		r.game.input.trigger("confirm")
		_step(r)
		var cur: Step = _inner(scene)
		if cur is DialogueSteps.SayStep and str(cur.get("_text")) == THOUGHT:
			shown += 1
		else:
			gone = true
			break
	check(gone, "mashing moves it on")
	check(shown >= 9, "but only after the guard and the typing: on screen %d frames (at least 9, 0.15 s)" % shown)
	_end(r)


func test_1_5_a_replay_shows_it_once_again_and_keeps_the_book_as_it_was() -> void:
	var r: Run = _begin()
	var scene: LogScene = _to_thought(r, 0)
	_drive(r, func() -> bool: return _finished(r), 3000, [0])
	var state: Dictionary = scene.state
	var book: Dictionary = (state["book"] as Dictionary).duplicate(true)
	_free_scene(scene)
	r.scene = null
	r.asks = 0
	r.ask_step = null
	var again: LogScene = _to_thought(r, 1, state)
	check(again != null, "the replay reaches it")
	_drive(r, func() -> bool: return _finished(r), 3000, [1])
	var n: int = 0
	for e: Array in again.ran:
		if e[1] == THOUGHT:
			n += 1
	check_eq(n, 1, "once on the replay")
	check_eq(again.state["book"], book, "the Book is exactly as the first run left it")
	_end(r)


func test_1_5_the_thought_fits_the_dialogue_box_upright_and_sideways() -> void:
	for size: Vector2i in [Vector2i(216, 400), Vector2i(430, 200), Vector2i(341, 211)]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 5, {}, float(size.x), float(size.y))
		var got: bool = _drive(r, func() -> bool:
			var cur: Step = _inner(scene)
			return cur is DialogueSteps.SayStep and str(cur.get("_text")) == THOUGHT, 6000, [0])
		check(got, "%s: reached" % size)
		for k: int in 90:
			_step(r)
		var box: DialogueBox = scene.dialogue
		check(box._box_h <= float(size.y) * 0.5, "%s: the box (%.0f px) takes at most half the view" % [size, box._box_h])
		check(not box.typing, "%s: typed out" % size)
		_end(r)


# ------------------------------------------------------------------ text fit, the pace failure

## Every line the five scripts say (and ask) fits the dialogue box, upright and sideways: its box takes at most half the view.
func test_every_line_of_the_five_scenes_fits_the_dialogue_box() -> void:
	var lines: Array[String] = []
	for n: int in [1, 2, 4, 5]:
		var steps: Array[Step] = (Chapters.CHAPTERS[0].sub_levels[n] as CampaignTypes.SubLevelDef).script_fn.call()
		for s: Step in steps:
			if s is DialogueSteps.SayStep:
				lines.append(str(s.get("_text")))
			elif s is DialogueSteps.AskStep:
				lines.append(str(s.get("_prompt")))
				for o: Dictionary in s.get("_options"):
					lines.append(str(o["label"]))
					for inner: Variant in o.get("then", []):
						if inner is DialogueSteps.SayStep:
							lines.append(str((inner as Step).get("_text")))
	check(lines.size() > 40, "%d lines collected" % lines.size())
	for size: Vector2i in [Vector2i(216, 400), Vector2i(430, 200), Vector2i(341, 211), Vector2i(320, 198)]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, 5, {}, float(size.x), float(size.y))
		var worst: float = 0.0
		var worst_line: String = ""
		for text: String in lines:
			scene.dialogue.show_line("professor", text)
			scene.dialogue.finish()
			if scene.dialogue._box_h > worst:
				worst = scene.dialogue._box_h
				worst_line = text
		check(worst <= float(size.y) * 0.5, "%s: the tallest box (%.0f px, \"%s\") takes at most half the view" % [size, worst, worst_line.left(30)])
		print("METRIC text fit %s: tallest dialogue box %.0f px of %d" % [size, worst, size.y])
		_end(r)


func test_the_pace_failure_says_keep_walking() -> void:
	var found: String = ""
	var objective: String = ""
	for s: Step in Ch1.script_1_2():
		if s is WalkStep and str((s as WalkStep)._def.get("objective")).begins_with("DARK CORNER"):
			objective = str((s as WalkStep)._def.get("objective"))
			found = str(((s as WalkStep)._def["pace"] as Dictionary)["broken"]["text"])
	check_eq(objective, "DARK CORNER. WALK WITHOUT STOPPING OR CHARGING.", "the corner's objective")
	check_eq(found, "KEEP WALKING. DON'T STOP, CHARGE OR TURN BACK.", "under HE RAN BACK")


# ------------------------------------------------------------------ the split of a scene's time (printed, for the run log)

## Words in a text.
static func _words(s: String) -> int:
	var n: int = 0
	for w: String in s.split(" ", false):
		if w.strip_edges() != "":
			n += 1
	return n


## One whole run of each of the four scenes by the autopilot ("first" answers): the walk's seconds (the player in control), the
## seconds on a card or a line (reading), the rest, the lines, cards and questions the player is shown and their words, the
## Treats eaten. Printed as `SPLIT ...`; the checks are only that each finishes. (The run log compares it with the same run on
## the commit before.)
func test_the_split_of_each_scenes_time_is_measured() -> void:
	for n: int in [1, 2, 4, 5]:
		var r: Run = _begin()
		var scene: LogScene = _scene(r, n)
		var done: bool = _drive(r, func() -> bool: return _finished(r), 12000, [0, 0])
		check(done, "1.%d finishes" % n)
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
		print("SPLIT 1.%d: walk %.1f s, reading %.1f s, other %.1f s | %d lines, %d cards, %d questions, %d words | treats eaten %d" % [
			n, r.active * DT, r.reading * DT, r.other * DT, says, cards, asks, words, _eaten(scene)])
		_end(r)


# ------------------------------------------------------------------ the sentence

func test_the_sentence_is_in_the_source_once() -> void:
	var hits: int = 0
	var dirs: Array[String] = ["res://src/"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub: String in DirAccess.get_directories_at(d):
			dirs.append(d.path_join(sub))
		for f: String in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				hits += FileAccess.get_file_as_string(d.path_join(f)).count("IF I WERE A KNIGHT, THEY'D LET ME DRINK.")
	# One rendering only: the scene's say (a comment of the script names it too, so the count is of the quoted form).
	check(hits >= 1 and hits <= 2, "the sentence is written in the game's source once (%d mentions, one a comment)" % hits)
	var src: String = FileAccess.get_file_as_string("res://src/content/campaign/chapters/ch1.gd")
	check_eq(src.count("\"IF I WERE A KNIGHT, THEY'D LET ME DRINK.\""), 1, "the quoted line, once")
