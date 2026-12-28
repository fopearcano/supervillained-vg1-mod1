extends TestCase
## Godot-only (the TS has no test of these helpers on a real stage): the chapters' helpers (Helpers,
## godot/src/content/campaign/chapters/helpers.gd) on a real StoryScene over a headless Game, stepped as the game steps
## it (the input, the update, the drawing), with the dog put where each case needs him between steps:
## - followLeader without a plan (1.2's: the Professor from S into the study, '3' then '7', at 1.4): the leader sets
##   off at once, waits (idle, facing him) whenever the dog falls further behind than LEAD.WAIT_DISTANCE and goes on
##   when he comes back, onReach once per point in order, and the walk ends only when the leader has arrived and the
##   dog is within LEAD.ARRIVE;
## - caught and sent back (`caught: 'restart'`): the card (the caught text, BACK TO WHERE YOU STARTED), the leader home
##   where he stood when the walk began, idle facing the dog, and off again from the path's first point;
## - followLeader with `checkpoints` and `waitForGuards` on 3.4's stage (lido) with its guard as ch3.ts places them:
##   the plan made on the stage (Helpers._follow_plan) equal to the TS's (follow/plan_3_4, the TS's followLeader plan
##   written out by scripts/godot/dump/follow.dump.ts), and the stage's answers to the plan's `fits` the TS's; then the
##   run: a catch before any checkpoint (the leader home, held until the dog comes within LEAD.CLOSE), the gate held
##   (idle, facing the guard) until the guard's back has just turned with the dog close (the turns replayed with
##   Follow's rules from what the leader saw at each of his updates), never with the dog hanging back, the crossing
##   at LEAD.CROSS_PACE, CHECKPOINT (green, the star) once per checkpoint, a catch after a checkpoint (BACK TO THE LAST
##   CHECKPOINT: the leader at it, the dog LEAD.BEHIND back along the path facing it, the leader held until the dog
##   comes close, the checkpoint not announced again), and the end at the council awning; and a catch at the gate
##   just after the guard turned his back (put back at the gate, the turns forgotten: the gate waits for his next turn,
##   where kept turns would have opened it at once);
## - the plan's rule elsewhere (the city): checkpoints off a wall's edge (room), out of hiding behind the houses and
##   clear of a guard's figure, each part of the rule shown to matter (the TS's rule written out here, each part
##   switchable off), a sighted leader no guard of his own way; the pilot's hint (a step behind him, held within 1.6);
## - `waits` (2026-12-28): the leader who waits out of sight is pointed at after LEAD.NAMED_AFTER s and for NAMED_FOR s at least, by
##   the arrow and his name off the view and by his name alone, above him, behind a house; not while enough of him is in the view
##   (his feet out of it or not), nor beside the dog; every follow walk of the chapters names its leader, and every name fits;
## - lullWalk: its one draw at build time (the first phase), the noise said at the source every LULL.PHRASE_EVERY in
##   its colour and in turn, the HUD's mode (NOISE, then A LULL: NOW!) and objective, a bark too far (WOOF?, TOO FAR),
##   one under the noise (LOST UNDER THE NOISE), a good one in a lull (onGood with the count), a second in the same
##   lull not counted, the walk done at `need`; its pilot hint; the recorded notes and walk options (forage false);
## - sounder (its own clock per sounder, the boundary `t > 0`, the defaults), placeObject (where, what, the tint),
##   inSightNear (the first offset that fits, the search, the fallback), walkableNear (the ring, ties in scan order,
##   the fallback), clearNear, near, distTo, at, patrol, wander, bark, watcherOf.

const SCRATCH: String = "user://test-storage/follow-leader/"
const DT: float = 1.0 / 60.0
const LEAD := Config.STORY.LEAD
const LULL := Config.STORY.LULL

var _bank_was: String = ""


## A StoryScene that writes down what is said and noticed (then says and notices it).
class LogScene extends StoryScene:
	## [text, x, y, color]
	var said: Array = []
	## [text, color]
	var noticed: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func say(text: String, at: SvProjection.Vec2, color: String = Config.C.white) -> void:
		said.append([text, at.x, at.y, color])
		super.say(text, at, color)

	func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
		noticed.append([text, color])
		super.notice(text, color, delay)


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


## A game, its audio written down.
class Run extends RefCounted:
	var game: Game
	var sounds: SoundLog
	var audio_was: AudioEngine
	var scene: LogScene


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin(bank: String = "") -> Run:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(bank if bank != "" else _bank_was)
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


## A scene of a test chapter (level `number`) whose one sub-level's script is `script`: made, laid out 216 x 400, not
## entered.
static func _scene_of(r: Run, number: int, script: Callable) -> LogScene:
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


func _check_at(p: Variant, x: float, y: float, msg: String) -> void:
	if not p is SvProjection.Vec2:
		check(false, "%s: not a point (%s)" % [msg, str(p)])
		return
	check_bits((p as SvProjection.Vec2).x, x, msg + " x")
	check_bits((p as SvProjection.Vec2).y, y, msg + " y")


## The leader's behaviour is a goto to (x, y) at `speed`.
func _check_goto(a: Actor, x: float, y: float, speed: float, msg: String) -> void:
	var b: Dictionary = a.behavior
	check_eq(b.keys(), ["kind", "to", "speed"], msg + ": a goto's keys")
	check_eq(b.get("kind"), "goto", msg + ": goto")
	_check_at(b.get("to"), x, y, msg + ": to")
	check_bits(float(b.get("speed", NAN)), speed, msg + ": speed")


## The dog is put `lag` of the leader's positions behind him (his trail: a position each time he moved).
class Trail extends RefCounted:
	var points: Array[SvProjection.Vec2] = []

	func note(a: Actor) -> void:
		if points.is_empty() or points.back().x != a.gx or points.back().y != a.gy:
			points.push_back(SvProjection.Vec2.new(a.gx, a.gy))

	func behind(lag: int) -> SvProjection.Vec2:
		return points[maxi(0, points.size() - 1 - lag)]


## Steps with the dog on the leader's trail `lag` positions behind him, until `until` (a Callable () -> bool) holds or
## `limit` steps; whether it held.
func _trail_until(r: Run, a: Actor, trail: Trail, lag: int, until: Callable, limit: int) -> bool:
	for k: int in limit:
		if until.call():
			return true
		trail.note(a)
		var p: SvProjection.Vec2 = trail.behind(lag)
		r.scene.player.set_grid_position(p.x, p.y)
		_step(r)
	return until.call()


# ------------------------------------------------------------------ followLeader without a plan (1.2)

## 1.2's call before the follow: the study, the Professor beside S facing him; and Jack far off at '4' (idle: he
## catches only when made hostile).
static func _study_stage(ctx: StoryScene) -> void:
	ctx.set_stage("study", {"skin": "plain", "at": "S", "face": "NW"})
	ctx.add_actor("prof", "professor", _v(ctx.marker("S").x - 0.8, ctx.marker("S").y - 0.6), {"kind": "idle", "face": "player"})
	ctx.add_actor("jack", "jack", "4", {"kind": "idle"})


func test_an_unplanned_follow_waits_for_him_reaches_each_point_once_and_ends_with_both_there() -> void:
	var r: Run = _begin()
	var record: Dictionary = {"reach": [], "done": false, "updates": 0}
	var on_reach: Callable = func(_ctx: StoryScene, k: int) -> void: (record["reach"] as Array).append(k)
	var on_update: Callable = func(_ctx: StoryScene, _w: WalkStep.WalkState, _dt: float) -> void:
		record["updates"] = int(record["updates"]) + 1
	var done: Callable = func(_ctx: StoryScene) -> void: record["done"] = true
	var steps: Array = [S.call_fn(_study_stage), Helpers.follow_leader({"objective": "FOLLOW YOUR FATHER INTO THE STUDY",
		"leader": "prof", "path": ["3", "7"], "speed": 1.4, "onReach": on_reach, "onUpdate": on_update}), S.call_fn(done)]
	var scene: LogScene = _scene_of(r, 1, func() -> Array: return steps)
	scene.enter()
	_step(r)
	check(_walk(scene) != null, "the follow is a walk")
	var a: Actor = scene.actor("prof")
	var home: SvProjection.Vec2 = _v(a.gx, a.gy)
	var m3: SvProjection.Vec2 = scene.marker("3")
	var m7: SvProjection.Vec2 = scene.marker("7")
	# The first update: the path planned (no plan: its points), the leader off to '3' at the speed given.
	_step(r)
	check_eq(record["updates"], 1, "the scene's own onUpdate, once a step")
	_check_goto(a, m3.x, m3.y, 1.4, "off to '3'")
	# The pilot keeps a step (1.1) behind the leader, on the dog's side of him, and holds within 1.6.
	var walk: WalkStep = _walk(scene)
	var pilot: Callable = walk._def["pilot"]
	for d: float in [1.0, 1.6, 1.59, 0.0]:
		scene.player.set_grid_position(a.gx + d * 0.6, a.gy - d * 0.8)
		var dx: float = scene.player.gx - a.gx
		var dy: float = scene.player.gy - a.gy
		var l: float = JsMath.hypot(dx, dy)
		l = l if l != 0.0 else 1.0
		var hint: Dictionary = pilot.call(scene, walk.w, Autopilot.new())
		check_eq(hint.keys(), ["target", "hold"], "the pilot's hint")
		_check_at(hint["target"], a.gx + (dx / l) * 1.1, a.gy + (dy / l) * 1.1, "a step behind him (%s)" % d)
		check_eq(hint["hold"], l < 1.6, "held within 1.6 (%s)" % d)
	# Exactly 1.6 off: not held.
	var was: SvProjection.Vec2 = _v(a.gx, a.gy)
	a.set_grid_position(9.5, 2.4)
	scene.player.set_grid_position(9.5, 4.0)
	check(JsMath.hypot(scene.player.gx - a.gx, scene.player.gy - a.gy) == 1.6, "exactly 1.6")
	check_eq((pilot.call(scene, walk.w, Autopilot.new()) as Dictionary)["hold"], false, "not held at 1.6")
	a.set_grid_position(was.x, was.y)
	scene.player.set_grid_position(scene.marker("S").x, scene.marker("S").y)
	var trail: Trail = Trail.new()
	check(_trail_until(r, a, trail, 20, func() -> bool: return (record["reach"] as Array).size() == 1, 900), "'3' reached")
	check_eq(record["reach"], [0], "onReach(0) at '3'")
	_check_goto(a, m3.x, m3.y, 1.4, "the order for '7' an update later")
	_trail_until(r, a, trail, 20, func() -> bool: return false, 1)
	_check_goto(a, m7.x, m7.y, 1.4, "then off to '7'")
	# He falls behind (further than WAIT_DISTANCE): the leader stops, facing him, until he comes back.
	var far: SvProjection.Vec2 = _v(2.5, 12.5)
	check(scene.world.map.is_walkable(2, 12), "a free tile far off")
	scene.player.set_grid_position(far.x, far.y)
	_step(r)
	check_eq(a.behavior, {"kind": "idle", "face": "player"}, "waiting for him")
	var held_at: SvProjection.Vec2 = _v(a.gx, a.gy)
	check(JsMath.hypot(a.gx - far.x, a.gy - far.y) > LEAD.WAIT_DISTANCE, "he is far")
	for k: int in 60:
		scene.player.set_grid_position(far.x, far.y)
		_step(r)
	check(a.gx == held_at.x and a.gy == held_at.y, "the leader stood where he was")
	check_eq(a.behavior, {"kind": "idle", "face": "player"}, "still waiting")
	check_eq(record["reach"], [0], "no point reached meanwhile")
	# Back behind him: off to '7' again (the order given again).
	var back: SvProjection.Vec2 = trail.behind(20)
	scene.player.set_grid_position(back.x, back.y)
	_step(r)
	_check_goto(a, m7.x, m7.y, 1.4, "off again to '7'")
	check(_trail_until(r, a, trail, 20, func() -> bool: return (record["reach"] as Array).size() == 2, 900), "'7' reached")
	check_eq(record["reach"], [0, 1], "onReach(1) at '7'")
	# Both must be there: the dog between ARRIVE and WAIT_DISTANCE keeps the walk going.
	var mid: SvProjection.Vec2 = _v(m7.x, m7.y + 2.5)
	check(scene.world.map.is_walkable(floori(mid.x), floori(mid.y)), "a free tile 2.5 from '7'")
	for k: int in 30:
		scene.player.set_grid_position(mid.x, mid.y)
		_step(r)
	var d: float = JsMath.hypot(a.gx - mid.x, a.gy - mid.y)
	check(d >= LEAD.ARRIVE and d <= LEAD.WAIT_DISTANCE, "the dog between ARRIVE and WAIT_DISTANCE (%s)" % d)
	check(_walk(scene) != null and not record["done"], "not done without him")
	check_eq(record["reach"], [0, 1], "each point once")
	scene.player.set_grid_position(a.gx, a.gy + 1.0)
	_step(r)
	check(record["done"] == true and _walk(scene) == null, "done with both there")
	check_eq(record["reach"], [0, 1], "each point once, in order")
	check(home.x != a.gx or home.y != a.gy, "the leader walked")
	check_eq(scene.noticed.filter(func(n: Array) -> bool: return n[0] == "CHECKPOINT"), [], "no checkpoint without a plan")
	scene.remove_actor("prof")
	check(pilot.call(scene, walk.w, Autopilot.new()) == null, "no leader: no hint")
	_end(r)


## What the walk's pointer draws now: [an arrow at the view's edge, the name shown ("" for none)].
static func _pointed(scene: StoryScene) -> Array:
	var arrow: OffscreenArrow = _walk(scene)._arrow
	var words: String = ""
	if arrow._caption != null and arrow._caption.visible:
		for span: Variant in arrow._caption.content:
			words += str((span as Dictionary)["text"])
	return [arrow._g.instructions.size() > 0, words]


## Steps with the dog kept at (x, y) until the pointer shows (at most `limit`): how many steps it took, -1 for never.
func _until_pointed(r: Run, x: float, y: float, limit: int) -> int:
	for k: int in limit:
		if _pointed(r.scene) != [false, ""]:
			return k
		r.scene.player.set_grid_position(x, y)
		_step(r)
	return -1


## The follow of 1.2 with its name, the walk begun and the leader on his way: [the scene, the leader].
func _named_follow(r: Run, more: Dictionary = {}) -> Array:
	var o: Dictionary = {"objective": "FOLLOW YOUR FATHER.", "leader": "prof", "path": ["3", "7"], "speed": 1.4,
		"waits": "YOUR FATHER WAITS"}.merged(more, true)
	var steps: Array = [S.call_fn(_study_stage), Helpers.follow_leader(o)]
	var scene: LogScene = _scene_of(r, 1, func() -> Array: return steps)
	scene.enter()
	for k: int in 3:
		_step(r)
	return [scene, scene.actor("prof")]


func test_a_leader_who_waits_off_the_view_gets_the_arrow_and_his_name_after_a_moment() -> void:
	var moment: float = LEAD.NAMED_AFTER * 60.0
	var r: Run = _begin()
	var f: Array = _named_follow(r)
	var scene: LogScene = f[0]
	var a: Actor = f[1]
	check_eq(_pointed(scene), [false, ""], "beside him: nothing")
	var n: int = _until_pointed(r, 2.5, 12.5, 200)
	check(absf(n - moment) <= 2.0, "left behind: after %.1f s (%d steps)" % [LEAD.NAMED_AFTER, n])
	check_eq(_pointed(scene), [true, "YOUR FATHER WAITS"], "the arrow and his name")
	var own: Dictionary = (_walk(scene)._def["pointer"] as Callable).call(scene, _walk(scene).w)
	_check_at(own["at"], a.gx, a.gy, "it points at him")
	# Back within his patience, once it has been up long enough to read: gone at once; and a moment again at the next time.
	for k: int in int(LEAD.NAMED_FOR * 60.0) + 2:
		scene.player.set_grid_position(2.5, 12.5)
		_step(r)
	check_eq(_pointed(scene), [true, "YOUR FATHER WAITS"], "as long as he is away")
	scene.player.set_grid_position(a.gx, a.gy + LEAD.WAIT_DISTANCE - 0.1)
	_step(r)
	check_eq(_pointed(scene), [false, ""], "with him again: nothing")
	for k: int in 3:
		n = _until_pointed(r, 2.5, 12.5, int(moment) - 6)
		check_eq(n, -1, "left for less than that: nothing (%d)" % k)
		scene.player.set_grid_position(a.gx, a.gy + 1.0)
		_step(r)
	n = _until_pointed(r, 2.5, 12.5, 200)
	check(absf(n - moment) <= 2.0, "left behind once more: the moment again (%d steps)" % n)
	# The dog near enough at once, the leader still out of the view (a made-up narrow one): it stays up to be read, then goes.
	scene.resize(20, 100)
	var up: int = 0
	while _pointed(scene) != [false, ""] and up < 300:
		scene.player.set_grid_position(a.gx + 2.2, a.gy - 2.2)
		_step(r)
		up += 1
	check(absf(up - LEAD.NAMED_FOR * 60.0) <= 2.0, "%.1f s to read it, though he is back (%d steps)" % [LEAD.NAMED_FOR, up])
	scene.resize(216, 400)
	scene.remove_actor("prof")
	check_eq((_walk(scene)._def["pointer"] as Callable).call(scene, _walk(scene).w), null, "no leader: no pointer")
	_end(r)


## Enough of him in the view and nothing before him: he is seen, whatever side he stands on, his feet under the view's bottom edge
## included (a phone held sideways shows a tall man to the knee there: the arrow pointed past him).
func test_a_leader_who_waits_in_plain_sight_is_not_named() -> void:
	for view: Array in [[216.0, 400.0], [430.0, 200.0], [480.0, 216.0]]:
		var r: Run = _begin()
		var f: Array = _named_follow(r)
		var scene: LogScene = f[0]
		var a: Actor = f[1]
		scene.resize(view[0], view[1])
		var seen: int = 0
		var gone: int = 0
		for q: Array in [[-2.83, 2.83], [-3.0, -3.0], [-4.0, -4.0], [-5.0, -5.0], [-6.1, -3.6], [-6.5, 3.5], [8.0, 0.5], [9.5, -4.0], [-8.0, 3.0]]:
			var x: float = a.gx + q[0]
			var y: float = a.gy + q[1]
			if not scene.world.map.is_walkable(floori(x), floori(y)):
				continue
			for k: int in 200:
				scene.player.set_grid_position(x, y)
				_step(r)
			var at: String = "%.0f x %.0f, the dog at (%.1f, %.1f) from him" % [view[0], view[1], q[0], q[1]]
			check_eq(a.behavior, {"kind": "idle", "face": "player"}, at + ": he waits")
			# How much of him is on the glass, below the HUD.
			var s: SvProjection.Vec2 = SvProjection.grid_to_screen(a.gx, a.gy)
			var top_left: SvProjection.Vec2 = _v(s.x - (scene.world.camera.x - view[0] / 2) + a.cull_box.x, s.y - (scene.world.camera.y - view[1] / 2) + a.cull_box.y)
			var share: float = GoalPointer.share_in_play(Depth.Rect.new(top_left.x, top_left.y, a.cull_box.w, a.cull_box.h), view[0], view[1], scene.hud.bottom)
			if share >= LEAD.IN_SIGHT:
				seen += 1
				check_eq(_pointed(scene), [false, ""], "%s: %.2f of him in the view" % [at, share])
			else:
				gone += 1
				check_eq(_pointed(scene)[1], "YOUR FATHER WAITS", "%s: %.2f of him in the view" % [at, share])
		check(seen >= 3 and gone >= 1, "%.0f x %.0f: seen from %d places, not from %d" % [view[0], view[1], seen, gone])
		_end(r)


## An entity that counts how often the stage asks where it is drawn.
class Counted extends Entity:
	var asked: int = 0

	func screen_rect() -> Depth.Rect:
		asked += 1
		return Depth.Rect.new(-9999, -9999, 1, 1)


## 3.1's Venice: he stands in the calle by San Marco, a house in front of him (nothing of him shows).
func test_a_leader_who_waits_behind_a_house_has_his_name_over_it() -> void:
	var r: Run = _begin()
	var at: SvProjection.Vec2 = _v(3.73, 44.11)
	var stage: Callable = func(ctx: StoryScene) -> void:
		ctx.set_stage("venice", {"at": "S"})
		ctx.add_actor("sbrim", "sbrimbrulonKnight", at, {"kind": "idle", "face": "player"})
	var steps: Array = [S.call_fn(stage), Helpers.follow_leader({"objective": "FOLLOW PIERRE.", "leader": "sbrim", "path": ["7"],
		"waits": "PIERRE WAITS"})]
	var scene: LogScene = _scene_of(r, 3, func() -> Array: return steps)
	scene.enter()
	scene.player.set_grid_position(4.0, 40.2)
	_step(r)
	var a: Actor = scene.actor("sbrim")
	check(_until_pointed(r, 4.0, 40.2, 200) > 0, "he is named")
	check_eq(_pointed(scene), [false, "PIERRE WAITS"], "his name alone, no arrow: the place is in the view")
	# Above his head, whole (a place where only the houses' boxes hide him shows him under it).
	var caption: PixelText = _walk(scene)._arrow._caption
	var feet: float = SvProjection.grid_to_screen(a.gx, a.gy).y - (scene.world.camera.y - scene.h / 2)
	check(caption.position.y + caption.text_height / 2 <= feet + a.cull_box.y, "above his head (%.0f, his feet at %.0f)" % [caption.position.y, feet])
	# Standing in the open campo instead, by the well: nothing; nor when a man stands in front of him there.
	for man: bool in [false, true]:
		if man:
			scene.add_actor("man", "pilgrim", _v(10.9, 14.6), {"kind": "idle"})
			check(scene.world.hides_spot(10.5, 14.2, a.cull_box, [a] as Array[Entity]), "the man before him")
		a.set_grid_position(10.5, 14.2)
		check(man or not scene.world.hides_spot(a.gx, a.gy, a.cull_box, [a] as Array[Entity]), "in the open")
		scene.player.set_grid_position(10.5, 15.2)
		_step(r)
		for k: int in 120:
			a.set_grid_position(10.5 + (0.01 if man else 0.0), 14.2)
			scene.player.set_grid_position(10.7, 18.2)
			_step(r)
		check_eq(_pointed(scene), [false, ""], "nothing over him in the open (a man before him: %s)" % man)
	# He is looked at once where he stands, however long he waits there (every tall thing of the stage is asked).
	var counted: Counted = Counted.new()
	counted.fadeable = true
	scene.world.add_entity(counted)
	scene.player.set_grid_position(10.5, 15.2)
	_step(r)
	counted.asked = 0
	_step(r)
	var idle: int = counted.asked
	a.set_behavior({"kind": "idle", "face": "player"})
	a.set_grid_position(10.52, 14.2)
	counted.asked = 0
	for k: int in 120:
		scene.player.set_grid_position(10.7, 18.2)
		_step(r)
	check_eq(counted.asked, 120 * idle + 1, "looked at once in 120 steps (%d asked in a step without a look)" % idle)
	_end(r)


## 5.2's porter: [A BOLT OF RED CLOTH] over him while the dog is with him, THE CLOTH WAITS when he is left behind, never both.
func test_5_2_the_cloth_is_said_while_he_is_with_it_and_named_when_he_is_not() -> void:
	const CLOTH: String = "[A BOLT OF RED CLOTH]"
	var r: Run = _begin()
	var steps: Array = Ch5.script_5_2()
	var from: int = -1
	for k: int in steps.size():
		if steps[k] is WalkStep and str((steps[k] as WalkStep)._def.get("objective")).begins_with("FOLLOW THE RED CLOTH"):
			from = k - 1
	check(from > 0, "the walk behind the cloth, its stage before it")
	var scene: LogScene = _scene_of(r, 5, func() -> Array: return steps.slice(from, from + 2))
	scene.enter()
	_step(r)
	var said: Callable = func() -> int:
		return scene.said.filter(func(s: Variant) -> bool: return (s[0] if s is Array else s) == CLOTH).size()
	for k: int in 60:
		var a: Actor = scene.actor("porter")
		scene.player.set_grid_position(a.gx - 0.8, a.gy)
		_step(r)
	var with_him: int = said.call()
	check(with_him >= 1, "said beside him: %d" % with_him)
	check(_until_pointed(r, 2.5, 28.5, 200) > 0, "left behind: named")
	check_eq(_pointed(scene), [true, "THE CLOTH WAITS"])
	for k: int in 200:
		scene.player.set_grid_position(2.5, 28.5)
		_step(r)
	check(said.call() == with_him, "not said meanwhile (%d)" % [said.call() - with_him])
	_end(r)


## In 3.1's Venice with OPTIONS > WORLD on each look: Pierre twenty-two tiles along a street that goes up to the right is pointed at from
## the upper part of the view's side, never downwards (on the GLOBE the dome's drop, which grows with the square of the distance
## sideways too, put the arrow low and turned it down).
func test_on_a_curved_world_the_arrow_stands_high_for_a_leader_far_up_the_street() -> void:
	for look: String in ["flat", "curved", "globe"]:
		var r: Run = _begin()
		r.game.world_look = look
		var stage: Callable = func(ctx: StoryScene) -> void:
			ctx.set_stage("venice", {"at": "S"})
			ctx.add_actor("sbrim", "sbrimbrulonKnight", _v(10.5, 25.5), {"kind": "idle", "face": "player"})
		var steps: Array = [S.call_fn(stage), Helpers.follow_leader({"objective": "FOLLOW PIERRE.", "leader": "sbrim", "path": ["7"],
			"waits": "PIERRE WAITS"})]
		var scene: LogScene = _scene_of(r, 3, func() -> Array: return steps)
		scene.enter()
		_step(r)
		check(_until_pointed(r, 10.5, 47.5, 200) > 0, "%s: named" % look)
		check(_pointed(scene)[0], "%s: by the arrow" % look)
		var curve: WorldCurve = scene.world.curve
		check((curve.drop_at(0, 0) != 0.0) == (look != "flat"), "%s: the world is so" % look)
		# The arrow's first corner is its tip.
		var arrow: OffscreenArrow = _walk(scene)._arrow
		var tip: PackedFloat64Array = ((arrow._g.instructions[0] as SvGraphics.Fill).shapes[0] as SvGraphics.PolyShape).points
		check(tip[1] < (tip[3] + tip[5]) / 2 + 0.5 and tip[0] > tip[2] and tip[0] > tip[4], "%s: right, not down (%s)" % [look, tip])
		check(tip[1] < 120 and tip[0] > 190, "%s: high on that side (%s)" % [look, tip])
		_end(r)


## 6.3's own pointer (Pierre's men, and PIERRE WAITS wherever he is) comes instead of it.
func test_a_scenes_own_pointer_comes_before_the_leaders_name() -> void:
	var r: Run = _begin()
	var f: Array = _named_follow(r, {"pointer": func(_ctx: StoryScene, _w: WalkStep.WalkState) -> Variant:
		return {"at": _v(2.5, 2.5), "label": "THE SCENE'S"}})
	for k: int in 90:
		(f[0] as LogScene).player.set_grid_position(2.5, 12.5)
		_step(r)
	check_eq(_pointed(f[0])[1], "THE SCENE'S")
	_end(r)


## Every walk behind a leader, as the scripts build it, says how he is named (or points by itself), and every name fits the
## caption in two lines. His line, said over him as he stops, is over before his name comes.
func test_every_follow_walk_of_the_chapters_names_its_leader() -> void:
	var names: Dictionary = {}
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
			if sub.script_fn.is_null():
				continue
			S.begin_recording()
			sub.script_fn.call()
			for rec: Dictionary in S.end_recording():
				if rec.get("h") == "followLeader":
					var o: Dictionary = (rec["a"] as Array)[0]
					check(o.has("waits") or o.has("pointer"), "%s: a follow walk with no name" % sub.id)
					names[sub.id] = o.get("waits")
	check_eq(names, {"1.2": "YOUR FATHER WAITS", "2.3": "PIERRE WAITS", "3.1": "PIERRE WAITS", "3.4": "THE SELLER WAITS",
		"5.2": "THE CLOTH WAITS", "6.3": null, "7.2": "THE DOGE WAITS"})
	var arrow: OffscreenArrow = OffscreenArrow.new()
	for words: Variant in names.values():
		if words == null:
			continue
		arrow.set_caption(words)
		check(arrow._caption.text_width <= Config.STORY.GOAL_POINTER.CAPTION_MAX_W and arrow._caption.text_height <= 20.0,
			"%s: %.0f x %.0f" % [words, arrow._caption.text_width, arrow._caption.text_height])
	arrow.free()
	var r: Run = _begin()
	var scene: LogScene = _named_follow(r)[0]
	scene.say("HE EXPECTED PAY.", _v(9.5, 6.5))
	check(scene.popups.last.life < LEAD.NAMED_AFTER, "a line lasts %s s" % scene.popups.last.life)
	_end(r)


func test_caught_and_sent_back_the_leader_goes_home_and_sets_off_again_from_the_first_point() -> void:
	var r: Run = _begin()
	var record: Dictionary = {"reach": [], "done": false}
	var on_reach: Callable = func(_ctx: StoryScene, k: int) -> void: (record["reach"] as Array).append(k)
	var done: Callable = func(_ctx: StoryScene) -> void: record["done"] = true
	var steps: Array = [S.call_fn(_study_stage), Helpers.follow_leader({"objective": "FOLLOW HIM", "leader": "prof",
		"path": ["3", "7"], "speed": 1.4, "onReach": on_reach, "caught": "restart", "caughtText": "CAUGHT"}),
		S.call_fn(done)]
	var scene: LogScene = _scene_of(r, 1, func() -> Array: return steps)
	scene.enter()
	_step(r)
	var a: Actor = scene.actor("prof")
	var jack: Actor = scene.actor("jack")
	var home: SvProjection.Vec2 = _v(a.gx, a.gy)
	var start: SvProjection.Vec2 = scene.marker("S")
	var m3: SvProjection.Vec2 = scene.marker("3")
	var trail: Trail = Trail.new()
	check(_trail_until(r, a, trail, 20, func() -> bool: return (record["reach"] as Array).size() == 1, 900), "'3' reached")
	# Caught on the way to '7' (Jack, hostile, on him).
	jack.hostile = true
	jack.set_grid_position(scene.player.gx, scene.player.gy)
	_step(r)
	check_eq(float(scene.metrics["caught"]), 1.0, "caught")
	jack.hostile = false
	jack.set_grid_position(scene.marker("4").x, scene.marker("4").y)
	var shown: Variant = null
	for k: int in 300:
		_step(r)
		if shown == null and scene.cards._shown != null:
			shown = (scene.cards._shown as Dictionary).duplicate()
		if scene.current is Step.ResumeStep:
			break
	check(scene.current is Step.ResumeStep, "the walk resumed after the card")
	check(shown is Dictionary and shown["big"] == "CAUGHT" and shown["small"] == "BACK TO WHERE YOU STARTED",
		"the card: %s" % str(shown))
	check_bits(a.gx, home.x, "the leader home x")
	check_bits(a.gy, home.y, "the leader home y")
	check_eq(a.behavior, {"kind": "idle", "face": "player"}, "facing the dog")
	check(scene.player.gx == start.x and scene.player.gy == start.y, "the dog where the walk began")
	# Not held (no plan): off at once, from the path's first point again.
	_step(r)
	_check_goto(a, m3.x, m3.y, 1.4, "off to '3' again")
	trail = Trail.new()
	check(_trail_until(r, a, trail, 20, func() -> bool: return record["done"] == true, 1500), "done")
	check_eq(record["reach"], [0, 0, 1], "'3' reached again, then '7'")
	_end(r)


# ------------------------------------------------------------------ 3.4: checkpoints and a guard's beat

## LIDO_PLACES (content/maps/venicePlan.ts, godot/data/plans/venice.json).
static func _lido(key: String) -> SvProjection.Vec2:
	var p: Dictionary = StoryMaps.VENICE_PLAN["LIDO_PLACES"][key]
	return _v(float(p["x"]), float(p["y"]))


## 3.4's path: '9', LIDO_PLACES.SEL, '8'.
static func _path_3_4() -> Array:
	var path: Array = ["9"]
	for p: Variant in (StoryMaps.VENICE_PLAN["LIDO_PLACES"]["SEL"] as Array):
		path.append(_v(float(p["x"]), float(p["y"])))
	path.append("8")
	return path


## ch3.ts, 3.4: the call before the follow (the lido at MARKET, the seller at '9', the guard g1 walking his beat with
## his sight, Pierre); and Jack far off, idle (he catches only when made hostile).
static func _lido_stage(ctx: StoryScene) -> void:
	ctx.set_stage("lido", {"at": _lido("MARKET")})
	ctx.add_actor("seller", "venetian", "9", {"kind": "idle", "face": "player"})
	var g: Actor = ctx.add_actor("g1", "knight", _lido("GUARD_A"), Helpers.patrol(ctx, [_lido("GUARD_A"), _lido("GUARD_B")],
		1, 1.2))
	g.sight = Actor.Sight.new(3, 0.5)
	ctx.add_actor("pierre", "sbrimbrulonKnight", _lido("PIERRE_MARKET"), {"kind": "idle", "face": "player"})


static func _follow_3_4(extra: Dictionary) -> Dictionary:
	return {"objective": "FOLLOW THE BREAD SELLER TO THE COUNCIL AWNING", "leader": "seller", "path": _path_3_4(),
		"speed": 1.8, "caught": "restart", "caughtText": "A GUARD SAW YOU", "checkpoints": true,
		"waitForGuards": true}.merged(extra, true)


## A fixture waypoint `[x, y, along, src, back, gate, hurry]` against one of the plan.
func _check_waypoint(wp: Follow.FollowWaypoint, f: Array, msg: String) -> void:
	_check_at(wp.at, float(f[0]), float(f[1]), msg + ": at")
	check_bits(wp.along, float(f[2]), msg + ": along")
	check_eq(wp.src == null, f[3] == null, msg + ": src or none")
	if wp.src != null and f[3] != null:
		check_eq(int(wp.src), int(f[3]), msg + ": src")
	check_eq(wp.back == null, f[4] == null, msg + ": back or none")
	if wp.back != null and f[4] != null:
		_check_at(wp.back, float(f[4][0]), float(f[4][1]), msg + ": back")
	check_eq(wp.gate == null, f[5] == null, msg + ": gate or none")
	if wp.gate != null and f[5] != null:
		var g: Dictionary = f[5]
		check_eq(wp.gate.watchers, [0] as Array[int], msg + ": the gate's watchers")
		check_eq(wp.gate.stretch.size(), (g["stretch"] as Array).size(), msg + ": the stretch")
		for k: int in mini(wp.gate.stretch.size(), (g["stretch"] as Array).size()):
			_check_at(wp.gate.stretch[k], float(g["stretch"][k][0]), float(g["stretch"][k][1]), msg + ": stretch %d" % k)
	check_eq(wp.hurry, f[6] == 1.0, msg + ": hurry")


func test_3_4s_plan_on_the_stage_is_the_ts_one_and_the_stage_answers_its_fits_as_the_ts() -> void:
	var f: Dictionary = Fixtures.load("follow/plan_3_4")
	var r: Run = _begin(str(f["bank"]))
	var scene: LogScene = _scene_of(r, 3, func() -> Array: return [])
	_lido_stage(scene)
	var a: Actor = scene.actor("seller")
	var st: Helpers.FollowState = Helpers.FollowState.new(_follow_3_4({}))
	check(st.planned, "planned (checkpoints, waitForGuards)")
	var plan: Array[Follow.FollowWaypoint] = Helpers._follow_plan(st, scene, a)
	var want: Array = f["plan"]
	check_eq(plan.size(), want.size(), "the plan's waypoints")
	for k: int in mini(plan.size(), want.size()):
		_check_waypoint(plan[k], want[k], "waypoint %d" % k)
	# The guards and what each overlooks.
	check(st.guards == ([scene.actor("g1")] as Array[Actor]), "the one guard: the sighted actor other than the leader")
	check_eq(st.watchers.size(), 1, "one watcher")
	if st.watchers.size() == 1:
		var fw: Dictionary = (f["watchers"] as Array)[0]
		check_bits(st.watchers[0].reach, float(fw["reach"]), "his reach: sight plus SIGHT_MARGIN")
		check_eq(st.watchers[0].beat.size(), (fw["beat"] as Array).size(), "his beat")
		for k: int in mini(st.watchers[0].beat.size(), (fw["beat"] as Array).size()):
			_check_at(st.watchers[0].beat[k], float(fw["beat"][k][0]), float(fw["beat"][k][1]), "his beat %d" % k)
	# The stage answers the plan's questions as the TS's did (room, hidden past the people), the boxes the TS's.
	var lb: Array = f["leaderBox"]
	check_eq([a.cull_box.x, a.cull_box.y, a.cull_box.w, a.cull_box.h], [float(lb[0]), float(lb[1]), float(lb[2]),
		float(lb[3])], "the leader's box")
	var people: Array[Entity] = []
	for e: Actor in scene.actors.values():
		people.append(e)
	var wrong: Array = []
	for c: Variant in (f["calls"] as Array):
		var call_row: Array = c
		var box: Depth.Rect = a.cull_box if call_row[2] == "leader" else Actor.CAST_BOX
		var x: float = float(call_row[0])
		var y: float = float(call_row[1])
		var blocked: bool = scene.world.map.circle_blocked(x, y, Config.STORY.SPOT_ROOM)
		var hidden: bool = scene.world.hides_spot(x, y, box, people)
		if blocked != (call_row[3] == 1.0) or hidden != (call_row[4] == 1.0):
			wrong.append(call_row)
	check_eq(wrong, [], "the stage's answers")
	_end(r)


## What the leader saw at each of his updates (the scene's own onUpdate is called once at the end of each, before the
## actors move): the guard, the distance to the dog, the leader's behaviour and facing after it, the scene's time.
class Seen extends RefCounted:
	var time: float
	var gx: float
	var gy: float
	var facing: SvProjection.Vec2
	var d: float
	var behavior: Dictionary
	var leader_facing: SvProjection.Vec2
	var leader_at: SvProjection.Vec2


static func _back_turned(e: Seen, stretch: Array[SvProjection.Vec2], reach: float) -> bool:
	return Follow.back_turned(_v(e.gx, e.gy), e.facing, stretch, reach)


## The gate's rule replayed over the leader's updates `from` to `to` (the turn from `turn`, or none: just cleared), at
## each update where he stood at the gate deciding (his behaviour after it the gate's `{ kind: 'idle' }`): shut at
## each, facing the guard, except at `go_at` (-1: none; -2: not checked, only the first open one looked for); the first
## update the rule opened it at (-1: none).
func _check_gate(seen: Array[Seen], from: int, to: int, go_at: int, turn: Follow.Turn, stretch: Array[SvProjection.Vec2],
		reach: float, msg: String) -> int:
	var waited: float = -1.0
	var first: int = -1
	for k: int in range(from, to + 1):
		var e: Seen = seen[k]
		turn = Follow.next_turn(turn, _back_turned(e, stretch, reach), DT)
		if e.behavior != {"kind": "idle"}:
			continue
		if waited < 0:
			waited = 0
		var res: Follow.AtGate = Follow.at_gate(waited, [turn] as Array[Follow.Turn], e.d <= LEAD.CLOSE, DT, LEAD.FRESH,
			LEAD.MAX_WAIT)
		if res.go and first < 0:
			first = k
			if go_at == -2:
				return first
		if go_at == -2:
			waited = res.waited
			continue
		if k == go_at:
			check(res.go, "%s: the gate open when he went (turn %s %s, waited %s)" % [msg, turn.away, turn.away_for,
				res.waited])
			check(turn.away and turn.away_for <= LEAD.FRESH, msg + ": his back just turned")
		elif res.go:
			check(false, "%s: the gate open at update %d (turn %s %s) and he stayed" % [msg, k, turn.away, turn.away_for])
		else:
			# Facing the guard as he waits.
			var gd: float = JsMath.hypot(e.gx - e.leader_at.x, e.gy - e.leader_at.y)
			check(absf(e.leader_facing.x - (e.gx - e.leader_at.x) / gd) < 1e-9
				and absf(e.leader_facing.y - (e.gy - e.leader_at.y) / gd) < 1e-9, "%s: facing the guard at %d" % [msg, k])
		waited = res.waited
	return first


func test_3_4s_follow_holds_at_the_gate_announces_checkpoints_and_puts_them_back_at_the_last_one() -> void:
	var f: Dictionary = Fixtures.load("follow/plan_3_4")
	var r: Run = _begin(str(f["bank"]))
	var want: Array = f["plan"]
	var gate_at: SvProjection.Vec2 = _v(float(want[2][0]), float(want[2][1]))
	var gate_back: SvProjection.Vec2 = _v(float(want[2][4][0]), float(want[2][4][1]))
	var cross_to: SvProjection.Vec2 = _v(float(want[3][0]), float(want[3][1]))
	var stretch: Array[SvProjection.Vec2] = []
	for p: Variant in (want[2][5]["stretch"] as Array):
		stretch.append(_v(float(p[0]), float(p[1])))
	var reach: float = float(f["watchers"][0]["reach"])
	var record: Dictionary = {"reach": [], "done": false}
	var seen: Array[Seen] = []
	var on_reach: Callable = func(_ctx: StoryScene, k: int) -> void: (record["reach"] as Array).append(k)
	var on_update: Callable = func(ctx: StoryScene, _w: WalkStep.WalkState, _dt: float) -> void:
		var g: Actor = ctx.actor("g1")
		var s: Actor = ctx.actor("seller")
		var e: Seen = Seen.new()
		e.time = ctx.time
		e.gx = g.gx
		e.gy = g.gy
		e.facing = _v(g.facing.x, g.facing.y)
		e.d = JsMath.hypot(s.gx - ctx.player.gx, s.gy - ctx.player.gy)
		e.behavior = s.behavior.duplicate()
		e.leader_facing = _v(s.facing.x, s.facing.y)
		e.leader_at = _v(s.gx, s.gy)
		seen.append(e)
	var done: Callable = func(_ctx: StoryScene) -> void: record["done"] = true
	var steps: Array = [S.call_fn(_lido_stage), S.call_fn(func(ctx: StoryScene) -> void: ctx.add_actor("jack", "jack",
		_v(60.5, 33.5), {"kind": "idle"})), Helpers.follow_leader(_follow_3_4({"onReach": on_reach,
		"onUpdate": on_update})), S.call_fn(done)]
	var scene: LogScene = _scene_of(r, 3, func() -> Array: return steps)
	scene.enter()
	_step(r)
	_step(r)
	check(_walk(scene) != null, "the follow is a walk")
	var a: Actor = scene.actor("seller")
	var jack: Actor = scene.actor("jack")
	var home: SvProjection.Vec2 = _v(a.gx, a.gy)
	var market: SvProjection.Vec2 = _lido("MARKET")
	var trail: Trail = Trail.new()
	var catch_dog: Callable = func() -> Dictionary:
		jack.hostile = true
		jack.set_grid_position(scene.player.gx, scene.player.gy)
		_step(r)
		jack.hostile = false
		jack.set_grid_position(60.5, 33.5)
		var card: Variant = null
		for k: int in 300:
			_step(r)
			if card == null and scene.cards._shown != null:
				card = (scene.cards._shown as Dictionary).duplicate()
			if scene.current is Step.ResumeStep:
				break
		return card if card != null else {}

	# --- A catch before any checkpoint: back to where they started; the leader held until the dog is close.
	check(_trail_until(r, a, trail, 12, func() -> bool: return (record["reach"] as Array).size() == 2, 600), "SEL[0] reached")
	check_eq(scene.noticed.filter(func(n: Array) -> bool: return n[0] == "CHECKPOINT"), [], "no checkpoint yet")
	var card: Dictionary = catch_dog.call()
	check(card.get("big") == "A GUARD SAW YOU" and card.get("small") == "BACK TO WHERE YOU STARTED", "the card: %s" % card)
	check_bits(a.gx, home.x, "home x")
	check_bits(a.gy, home.y, "home y")
	check_eq(a.behavior, {"kind": "idle", "face": "player"}, "facing the dog")
	check(scene.player.gx == market.x and scene.player.gy == market.y, "the dog where the walk began")
	check(JsMath.hypot(a.gx - market.x, a.gy - market.y) > LEAD.CLOSE, "the dog not close yet")
	var reset_at: int = seen.size()
	for k: int in 90:
		_step(r)
	check_bits(a.gx, home.x, "held while the dog is not close x")
	check_bits(a.gy, home.y, "held while the dog is not close y")
	check_eq(a.behavior, {"kind": "idle", "face": "player"}, "held: no order")
	check_eq(record["reach"], [0, 1], "nothing reached while held")
	# The dog comes close: off again from the path's first point ('9', where he stands: reached at once).
	scene.player.set_grid_position(home.x + 0.5, home.y + 0.5)
	_step(r)
	trail = Trail.new()

	# --- To the gate, and held there.
	check(_trail_until(r, a, trail, 12, func() -> bool: return a.behavior == {"kind": "idle"}, 900), "at the gate")
	check(JsMath.hypot(a.gx - gate_at.x, a.gy - gate_at.y) < 0.5, "at the plan's gate")
	check_eq(record["reach"], [0, 1, 0, 1], "'9' and SEL[0] again on the way")
	var notices: Array = scene.noticed.filter(func(n: Array) -> bool: return n[0] == "CHECKPOINT")
	check_eq(notices, [["CHECKPOINT", Config.C.green]], "the gate is a checkpoint: announced on reaching it")
	check_eq(r.sounds.played.count("star"), 1, "its star")
	# The dog hangs back at the checkpoint's put-back point (2.5 tiles: not close): the leader stays even when the guard's
	# back has just turned (the turns replayed from what the leader saw since the put-back home, which cleared them).
	var turn: Follow.Turn = null
	var upto: int = reset_at
	var fresh_at: int = -1
	for k: int in 900:
		scene.player.set_grid_position(gate_back.x, gate_back.y)
		_step(r)
		while upto < seen.size():
			turn = Follow.next_turn(turn, _back_turned(seen[upto], stretch, reach), DT)
			upto += 1
		if turn.away and turn.away_for <= LEAD.FRESH:
			fresh_at = upto - 1
			break
	check(fresh_at >= 0, "the guard's back just turned while the dog hung back")
	check_eq(a.behavior, {"kind": "idle"}, "held all the same: the dog not close")
	check(JsMath.hypot(a.gx - gate_at.x, a.gy - gate_at.y) < 0.5, "still at the gate")
	_check_gate(seen, reset_at, upto - 1, -1, null, stretch, reach, "while the dog hung back")
	# Caught there, the guard's back still fresh: put back at the gate (the last checkpoint he passed). The turns are
	# forgotten (the guard turned while the card was up, unseen: a back turned then is no fresh turn).
	card = catch_dog.call()
	check(card.get("big") == "A GUARD SAW YOU" and card.get("small") == "BACK TO THE LAST CHECKPOINT", "the card: %s" % card)
	check_bits(a.gx, gate_at.x, "the leader at the gate x")
	check_bits(a.gy, gate_at.y, "the leader at the gate y")
	check_bits(scene.player.gx, gate_back.x, "the dog behind it x")
	check_bits(scene.player.gy, gate_back.y, "the dog behind it y")
	var kept: Follow.Turn = turn
	while upto < seen.size():
		kept = Follow.next_turn(kept, _back_turned(seen[upto], stretch, reach), DT)
		upto += 1
	var put_back: int = seen.size()
	# Close behind him at once: he goes when the guard's back has just turned again, not before.
	var left_at: int = -1
	var close_by: SvProjection.Vec2 = trail.behind(12)
	check(JsMath.hypot(close_by.x - gate_at.x, close_by.y - gate_at.y) <= LEAD.CLOSE, "a place close behind him")
	for k: int in 900:
		scene.player.set_grid_position(close_by.x, close_by.y)
		_step(r)
		var b: Dictionary = a.behavior
		if b.get("kind") == "goto" and (b["to"] as SvProjection.Vec2).x == cross_to.x:
			# The gate opened at the update before (he went on to the next waypoint; its order comes an update later).
			left_at = seen.size() - 2
			break
	check(left_at >= 0, "he crossed")
	_check_goto(a, cross_to.x, cross_to.y, 1.8 * LEAD.CROSS_PACE, "across at CROSS_PACE to the stretch's end")
	var first: int = _check_gate(seen, put_back, left_at, left_at, null, stretch, reach, "after the put-back")
	check(first == left_at, "he went at the first open gate (%d, %d)" % [first, left_at])
	# Had the turns been kept, the gate would have opened at once (the case means something).
	var would: int = _check_gate(seen, put_back, left_at, -2, kept, stretch, reach, "")
	check(would >= 0 and would < left_at, "kept turns would have let him go at %d, before %d" % [would, left_at])

	# --- Across, then on to the next checkpoint (4: along 18): announced once.
	trail = Trail.new()
	var two_checkpoints: Callable = func() -> bool:
		return scene.noticed.filter(func(n: Array) -> bool: return n[0] == "CHECKPOINT").size() == 2
	check(_trail_until(r, a, trail, 8, two_checkpoints, 900), "the second checkpoint")
	check_eq(r.sounds.played.count("star"), 2, "its star")
	var cp: SvProjection.Vec2 = _v(float(want[4][0]), float(want[4][1]))
	var cp_back: SvProjection.Vec2 = _v(float(want[4][4][0]), float(want[4][4][1]))
	# On a little past it, then caught: back to it, the dog BEHIND back along the path, facing it.
	for k: int in 40:
		trail.note(a)
		var p: SvProjection.Vec2 = trail.behind(8)
		scene.player.set_grid_position(p.x, p.y)
		_step(r)
	check(JsMath.hypot(a.gx - cp.x, a.gy - cp.y) > 0.5, "past the checkpoint")
	card = catch_dog.call()
	check(card.get("big") == "A GUARD SAW YOU" and card.get("small") == "BACK TO THE LAST CHECKPOINT", "the card: %s" % card)
	check_bits(a.gx, cp.x, "the leader at the checkpoint x")
	check_bits(a.gy, cp.y, "the leader at the checkpoint y")
	check_bits(scene.player.gx, cp_back.x, "the dog behind it x")
	check_bits(scene.player.gy, cp_back.y, "the dog behind it y")
	check_eq(scene.player.facing, SvProjection.dir_from_grid_vector(cp.x - cp_back.x, cp.y - cp_back.y), "facing it")
	check_eq(a.behavior, {"kind": "idle", "face": "player"}, "the leader facing the dog")
	for k: int in 60:
		_step(r)
	check(a.gx == cp.x and a.gy == cp.y, "held at the checkpoint while the dog is not close")
	# Close: on again; the checkpoint he stands at is not announced again.
	var reach_before: int = (record["reach"] as Array).size()
	trail = Trail.new()
	scene.player.set_grid_position(cp.x + 0.5, cp.y)
	check(_trail_until(r, a, trail, 8, func() -> bool: return record["done"] == true, 1800), "done at the awning")
	check_eq((record["reach"] as Array).slice(reach_before), [2, 3, 4], "SEL[1], SEL[2] and '8' reached")
	notices = scene.noticed.filter(func(n: Array) -> bool: return n[0] == "CHECKPOINT")
	check_eq(notices.size(), 3, "three checkpoints, each announced once (the gate, along 18, along 24)")
	check_eq(r.sounds.played.count("star"), 3, "a star each")
	_end(r)


# ------------------------------------------------------------------ lullWalk

## A study for a lull: the Professor at '1' (the source), the dog at S.
static func _lull_stage(ctx: StoryScene) -> void:
	ctx.set_stage("study", {"skin": "plain", "at": "S", "face": "NW"})
	ctx.add_actor("prof", "professor", "1", {"kind": "idle", "face": "player"})


## The noise said so far: [text, x, y, color] of the lines in `noise`.
static func _noise_said(scene: LogScene, noise: Array) -> Array:
	return scene.said.filter(func(s: Array) -> bool: return noise.has(s[0]))


static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


## The walk's pilot hint now.
static func _hint(scene: StoryScene) -> Dictionary:
	var walk: WalkStep = _walk(scene)
	return (walk._def["pilot"] as Callable).call(scene, walk.w, Autopilot.new())


func test_lull_walk_draws_its_first_phase_when_built_and_hears_him_only_in_a_lull() -> void:
	var r: Run = _begin()
	var record: Dictionary = {"good": [], "done": false}
	var noise: Array = ["BLAH", "BLAH BLAH", "AND SO ON"]
	var on_good: Callable = func(_ctx: StoryScene, _w: WalkStep.WalkState, count: float) -> void:
		(record["good"] as Array).append(count)
	var o: Dictionary = {"objective": "BARK IN THE LULLS", "action": "BARK", "source": "prof", "noise": noise, "need": 2,
		"onGood": on_good}
	# Its one draw, made as it is built: the first phase (TALK's draw x 0.6).
	SvRandom.seed(4242)
	var r0: float = SvRandom.random()
	var r1: float = SvRandom.random()
	SvRandom.seed(4242)
	var lull: Step = Helpers.lull_walk(o)
	check_bits(SvRandom.random(), r1, "one draw when built")
	var talk: Array = LULL.TALK
	var phase0: float = (float(talk[0]) + r0 * (float(talk[1]) - float(talk[0]))) * 0.6
	var done: Callable = func(_ctx: StoryScene) -> void: record["done"] = true
	var steps: Array = [S.call_fn(_lull_stage), lull, S.call_fn(done)]
	var scene: LogScene = _scene_of(r, 1, func() -> Array: return steps)
	scene.enter()
	_step(r)
	var prof: Actor = scene.actor("prof")
	var walk: WalkStep = _walk(scene)
	check(walk != null, "a walk")
	# The first update: talking, the first line said at the source in orange, the HUD's NOISE meter and the objective.
	_step(r)
	var mode: StoryHud.Mode = scene.hud._mode
	check_eq(mode.label, "NOISE", "the noise's label")
	check_bits(mode.value, JsMath.min(1, (phase0 - DT) / float(talk[1])), "the noise's meter: its phase left over TALK[1]")
	check_bits(mode.color, float(0xff7a1f), "the noise's colour")
	check_eq(_noise_said(scene, noise), [["BLAH", prof.gx, prof.gy, Config.C.orange]], "the first line, at the source")
	check_eq(_text_of(scene.hud._objective), "BARK IN THE LULLS (0/2)", "the objective and the count")
	check_eq(walk.w.data.get("lull"), false, "no lull")
	# Too far from the source: WOOF?, and nobody hears him.
	var far: float = Helpers.dist_to(scene, _v(prof.gx, prof.gy))
	check(far > LULL.RANGE, "the dog out of range (%s)" % far)
	var hint: Dictionary = _hint(scene)
	_check_at(hint["target"], prof.gx, prof.gy, "the pilot goes to the source")
	check_eq([hint["hold"], hint["act"]], [false, false], "the pilot neither holds nor acts far off")
	r.game.input.trigger("pee")
	_step(r)
	check_eq(scene.said.back(), ["WOOF?", scene.player.gx, scene.player.gy, Config.C.white], "WOOF?")
	check_eq(scene.noticed.back(), ["TOO FAR: NOBODY HEARS HIM", Config.C.orange], "too far")
	check_eq(scene.player.state, "bark", "he barks")
	check(r.sounds.played.has("bark"), "the bark's sound")
	# Close, under the noise: lost.
	var close: SvProjection.Vec2 = _v(7.5, 7.5)
	check(scene.world.map.is_walkable(7, 7) and JsMath.hypot(close.x - prof.gx, close.y - prof.gy) < LULL.RANGE - 0.6,
		"a free tile close to the source")
	scene.player.set_grid_position(close.x, close.y)
	_step(r)
	hint = _hint(scene)
	check_eq([hint["hold"], hint["act"]], [true, false], "the pilot holds there, waiting")
	r.game.input.trigger("pee")
	_step(r)
	check_eq(scene.said.back(), ["WOOF!", close.x, close.y, Config.C.white], "WOOF!")
	check_eq(scene.noticed.back(), ["LOST UNDER THE NOISE. WAIT FOR A LULL", Config.C.orange], "drowned")
	check_eq(record["good"], [], "not heard")
	# The noise goes on, a line every PHRASE_EVERY, in turn, until the lull.
	var lull_from: int = -1
	for k: int in 600:
		scene.player.set_grid_position(close.x, close.y)
		_step(r)
		if scene.hud._mode.label != "NOISE":
			lull_from = k
			break
	check(lull_from >= 0, "a lull")
	var said: Array = _noise_said(scene, noise)
	check(said.size() >= 3, "lines said (%d)" % said.size())
	for k: int in said.size():
		check_eq(said[k], [noise[k % noise.size()], prof.gx, prof.gy, Config.C.orange], "line %d in turn" % k)
	check(absf(float(said.size()) - ceilf(phase0 / LULL.PHRASE_EVERY)) <= 1, "a line every PHRASE_EVERY (%d in %s s)" % [
		said.size(), phase0])
	mode = scene.hud._mode
	check_eq([mode.label, mode.color], ["A LULL: NOW!", float(0x5ac8ff)], "the lull's meter")
	check(mode.value > 0 and mode.value <= 1, "its phase left over QUIET[1]")
	check_eq(walk.w.data.get("lull"), true, "a lull")
	# In the lull: heard, once.
	hint = _hint(scene)
	check_eq([hint["hold"], hint["act"]], [true, true], "the pilot acts in the lull")
	var notices_before: int = scene.noticed.size()
	r.game.input.trigger("pee")
	_step(r)
	check_eq(record["good"], [1.0], "heard: onGood with the count")
	check_eq(_text_of(scene.hud._objective), "BARK IN THE LULLS (1/2)", "the count")
	hint = _hint(scene)
	check_eq(hint["act"], false, "the pilot acts once a lull")
	r.game.input.trigger("pee")
	_step(r)
	check_eq(scene.said.back(), ["WOOF!", close.x, close.y, Config.C.white], "he barks again")
	check_eq(record["good"], [1.0], "a second bark in the same lull not counted")
	check_eq(scene.noticed.size(), notices_before, "nothing noticed")
	check_eq(_noise_said(scene, noise).size(), said.size(), "no noise in the lull")
	# The noise again, then the next lull: heard, and the walk done at `need`.
	var talking_again: bool = false
	for k: int in 900:
		scene.player.set_grid_position(close.x, close.y)
		_step(r)
		if scene.hud._mode.label == "NOISE":
			talking_again = true
		if talking_again and scene.hud._mode.label != "NOISE":
			break
	check(talking_again and walk.w.data.get("lull") == true, "the next lull")
	check(_noise_said(scene, noise).size() > said.size(), "the noise in between")
	r.game.input.trigger("pee")
	_step(r)
	check_eq(record["good"], [1.0, 2.0], "heard again")
	check(record["done"] == true, "the walk done at need")
	_end(r)


func test_lull_walk_options_the_stand_range_texts_colours_and_the_pilots_say() -> void:
	var r: Run = _begin()
	var noise: Array = ["TARANTARA"]
	var on_good: Callable = func(_ctx: StoryScene, _w: WalkStep.WalkState, _count: float) -> void: pass
	var acts: Callable = func(_p: Autopilot) -> bool: return false
	# The noise from a marker ('2'), heard only at '7' (range 1.5).
	var o: Dictionary = {"objective": "SHOUT", "action": "SHOUT", "source": "2", "noise": noise, "noiseColor": "#c8d0ff",
		"noiseLabel": "TRUMPETS", "need": 1, "stand": "7", "range": 1.5, "onGood": on_good, "drowned": "DROWNED",
		"actText": "HEY!", "pilotActs": acts, "forage": false}
	var steps: Array = [S.call_fn(_lull_stage), Helpers.lull_walk(o)]
	var scene: LogScene = _scene_of(r, 1, func() -> Array: return steps)
	scene.enter()
	_step(r)
	_step(r)
	var m2: SvProjection.Vec2 = scene.marker("2")
	var m7: SvProjection.Vec2 = scene.marker("7")
	check_eq(_noise_said(scene, noise), [["TARANTARA", m2.x, m2.y, "#c8d0ff"]], "the noise at the marker, in its colour")
	check_eq(scene.hud._mode.label, "TRUMPETS", "its label")
	var hint: Dictionary = _hint(scene)
	_check_at(hint["target"], m7.x, m7.y, "the pilot goes to the stand")
	# Close to the source but out of the stand's range: too far.
	var near_source: SvProjection.Vec2 = _v(m2.x + 2, m2.y)
	check(scene.world.map.is_walkable(floori(near_source.x), floori(near_source.y)), "a free tile by the source")
	check(JsMath.hypot(near_source.x - m7.x, near_source.y - m7.y) > 1.5, "out of the stand's range")
	check(JsMath.hypot(near_source.x - m2.x, near_source.y - m2.y) < LULL.RANGE, "in the default range of the source")
	scene.player.set_grid_position(near_source.x, near_source.y)
	r.game.input.trigger("pee")
	_step(r)
	check_eq(scene.noticed.back(), ["TOO FAR: NOBODY HEARS HIM", Config.C.orange], "too far from the stand")
	# At the stand, under the noise: its own bark and drowned texts.
	scene.player.set_grid_position(m7.x + 1.0, m7.y)
	r.game.input.trigger("pee")
	_step(r)
	check_eq(scene.said.back(), ["HEY!", m7.x + 1.0, m7.y, Config.C.white], "actText")
	check_eq(scene.noticed.back(), ["DROWNED", Config.C.orange], "drowned")
	# The pilot holds within range - 0.6 and never acts (pilotActs), even in a lull.
	for k: int in 600:
		scene.player.set_grid_position(m7.x + 0.5, m7.y)
		_step(r)
		if _walk(scene).w.data.get("lull") == true:
			break
	check_eq(_walk(scene).w.data.get("lull"), true, "a lull")
	hint = _hint(scene)
	check_eq([hint["hold"], hint["act"]], [true, false], "held, never acting")
	# The walk's options: no treats laid (forage false), BARK's own action.
	check_eq(_walk(scene)._def.get("forage"), false, "forage false passed on")
	_end(r)


func test_the_helpers_record_their_notes_and_their_walks_options_in_the_ts_order() -> void:
	var on_good: Callable = func(_ctx: StoryScene, _w: WalkStep.WalkState, _count: float) -> void: pass
	var lull: Dictionary = {"objective": "O", "action": "A", "source": "1", "noise": ["N"], "need": 1, "onGood": on_good}
	# The stream as the builds draw it: one draw per lullWalk, while recording too.
	SvRandom.seed(9)
	var stream: Array[float] = []
	for k: int in 4:
		stream.append(SvRandom.random())
	SvRandom.seed(9)
	S.begin_recording()
	Helpers.lull_walk(lull)
	Helpers.lull_walk(lull.merged({"forage": false}))
	Helpers.lull_walk(lull.merged({"forage": true}))
	var gap: Dictionary = {"x0": 1, "x1": 2, "y0": 3, "y1": 4}
	Helpers.block_gap(gap)
	Helpers.sounder("CLINK")
	Helpers.sounder("RATTLE", "#b8b8c8", 0.5)
	Helpers.follow_leader({"objective": "F", "leader": "x", "path": ["1"]})
	Helpers.follow_leader({"objective": "F", "leader": "x", "path": ["1"], "checkpoints": true, "noRun": true})
	var rec: Array = S.end_recording()
	check_bits(SvRandom.random(), stream[3], "three draws: the three lullWalks' first phases")
	var notes: Array = rec.filter(func(x: Dictionary) -> bool: return x.has("h"))
	check_eq(notes.map(func(x: Dictionary) -> String: return x["h"]), ["lullWalk", "lullWalk", "lullWalk", "blockGap",
		"sounder", "sounder", "followLeader", "followLeader"], "the notes")
	check_eq(notes[3]["a"], [{"x0": 1.0, "x1": 2.0, "y0": 3.0, "y1": 4.0}], "blockGap's gap")
	check_eq(notes[4]["a"], ["CLINK", Config.C.cyan, S.encode(Config.STORY.HEAR_EVERY)], "sounder's defaults")
	check_eq(notes[5]["a"], ["RATTLE", "#b8b8c8", S.encode(0.5)], "sounder's own")
	var walks: Array = rec.filter(func(x: Dictionary) -> bool: return x.has("f"))
	check_eq(walks.map(func(x: Dictionary) -> String: return x["f"]), ["walk", "walk", "walk", "walk", "walk"], "the walks")
	check_eq((walks[0]["a"][0] as Dictionary).keys(), ["objective", "action", "need", "pilot", "onAction", "onUpdate"],
		"lullWalk's walk")
	check_eq((walks[1]["a"][0] as Dictionary).keys(), ["objective", "action", "need", "forage", "pilot", "onAction",
		"onUpdate"], "lullWalk's walk with forage false: the key after need")
	check_eq(walks[1]["a"][0]["forage"], false, "forage false")
	check_eq((walks[2]["a"][0] as Dictionary).keys(), ["objective", "action", "need", "pilot", "onAction", "onUpdate"],
		"forage true: no key")
	check_eq(walks[0]["a"][0]["need"], 0.0, "need 0")
	var keys: Array = ["objective", "action", "onAction", "pickups", "need", "caught", "caughtText", "caughtBack", "noRun",
		"pilot", "onReset", "onUpdate"]
	check_eq((walks[3]["a"][0] as Dictionary).keys(), keys, "followLeader's walk")
	check_eq([walks[3]["a"][0]["caughtBack"], walks[3]["a"][0]["noRun"], walks[3]["a"][0]["pilot"]], [null, null,
		"<fn:pilot>"], "no caughtBack without checkpoints")
	check_eq([walks[4]["a"][0]["caughtBack"], walks[4]["a"][0]["noRun"]], ["<fn:caughtBack>", true], "with checkpoints")


# ------------------------------------------------------------------ sounder, placeObject

## A scene with the study as its stage (not entered).
func _study_scene(r: Run) -> LogScene:
	var scene: LogScene = _scene_of(r, 1, func() -> Array: return [])
	_lull_stage(scene)
	return scene


func test_sounder_keeps_its_own_clock_says_when_it_runs_out_and_takes_the_ts_defaults() -> void:
	var r: Run = _begin()
	var scene: LogScene = _study_scene(r)
	var where: SvProjection.Vec2 = _v(3.5, 4.5)
	# Every 0.5 s, called every 0.25 s: at once, then whenever its clock reaches 0 (not only below it).
	var rattle: Callable = Helpers.sounder("RATTLE", "#b8b8c8", 0.5)
	var clink: Callable = Helpers.sounder("CLINK")
	var heard: Array = []
	for k: int in 7:
		var before: int = scene.said.size()
		rattle.call(scene, where, 0.25)
		heard.append(scene.said.size() - before)
	check_eq(heard, [1, 0, 1, 0, 1, 0, 1], "every 0.5 s, its clock at exactly 0 too")
	check_eq(scene.said[0], ["RATTLE", 3.5, 4.5, "#b8b8c8"], "where, in its colour")
	# The defaults (C.cyan, STORY.HEAR_EVERY), its own clock (the other's calls do not move it), the place as it is now.
	var t: float = 0.0
	var want: Array = []
	var got: Array = []
	for k: int in 12:
		t -= 0.4
		var says: bool = not (t > 0)
		if says:
			t = Config.STORY.HEAR_EVERY
		want.append(1 if says else 0)
		var before: int = scene.said.size()
		var at: SvProjection.Vec2 = _v(1.5 + k, 2.5)
		clink.call(scene, at, 0.4)
		got.append(scene.said.size() - before)
		if says and scene.said.size() > before:
			check_eq(scene.said.back(), ["CLINK", at.x, at.y, Config.C.cyan], "the default colour, where it is now")
		rattle.call(scene, where, 0.1)
	check_eq(got, want, "every HEAR_EVERY, on a clock of its own")
	_end(r)


func test_place_object_puts_the_thing_on_the_stage_tinted_or_not() -> void:
	var r: Run = _begin()
	var scene: LogScene = _study_scene(r)
	var world: World = scene.world
	var n: int = world.entities.size()
	var ball: PropEntity = Helpers.place_object(scene, "ball", _v(16.9, 3.7), 0xff4040)
	check(world.entities.size() == n + 1 and world.entities.back() == ball, "added to the stage, last")
	check(ball.get_parent() == world.object_layer, "in the object layer")
	check_eq([ball.kind, ball.gx, ball.gy, ball.fadeable], ["ball", 16.9, 3.7, false], "the ball where it was put")
	check_eq(ball.sprite.self_modulate, Color.hex(0xff4040ff), "tinted")
	var m1: SvProjection.Vec2 = scene.marker("1")
	var bowl: PropEntity = Helpers.place_object(scene, "bowl", "1")
	check_eq([bowl.kind, bowl.gx, bowl.gy], ["bowl", m1.x, m1.y], "at a marker")
	check_eq(bowl.sprite.self_modulate, Color(1, 1, 1, 1), "no tint")
	var black: PropEntity = Helpers.place_object(scene, "ball", "1", 0)
	check_eq(black.sprite.self_modulate, Color(0, 0, 0, 1), "a tint of 0 is a tint (black)")
	_end(r)


# ------------------------------------------------------------------ places: walkableNear, clearNear, inSightNear

func test_walkable_near_the_nearest_ring_ties_in_scan_order_and_the_fallback() -> void:
	var r: Run = _begin()
	var scene: LogScene = _study_scene(r)
	var map: GameMap = scene.world.map
	# On walkable ground: its own tile's centre (a new point).
	var p: SvProjection.Vec2 = _v(7.3, 7.8)
	check(map.is_walkable(7, 7), "walkable")
	var got: SvProjection.Vec2 = Helpers.walkable_near(scene, p)
	check(got != p, "a new point")
	_check_at(got, 7.5, 7.5, "its tile's centre")
	# A wall tile with walkable neighbours: the nearest (the four sides, at 1; the corners at sqrt 2), ties to the first
	# in scan order (rows down, then columns right).
	var ties: int = 0
	for j: int in map.height:
		for i: int in map.width:
			if map.is_walkable(i, j):
				continue
			var sides: Array = [[i, j - 1], [i - 1, j], [i + 1, j], [i, j + 1]].filter(
				func(t: Array) -> bool: return map.is_walkable(t[0], t[1]))
			if sides.is_empty():
				continue
			var q: SvProjection.Vec2 = _v(i + 0.5, j + 0.5)
			got = Helpers.walkable_near(scene, q)
			_check_at(got, sides[0][0] + 0.5, sides[0][1] + 0.5, "the first side of (%d, %d) in scan order" % [i, j])
			if sides.size() >= 2:
				ties += 1
	check(ties > 0, "ties met")
	# Nothing within max_r: where the player stands (a new point).
	var wall: SvProjection.Vec2 = _v(0.5, 0.5)
	check(not map.is_walkable(0, 0), "a wall")
	scene.player.set_grid_position(10.25, 10.75)
	got = Helpers.walkable_near(scene, wall, 0)
	_check_at(got, 10.25, 10.75, "the player's place")
	# Rings further out: the corner of the map's wall, walkable ground two tiles in.
	got = Helpers.walkable_near(scene, _v(-1.5, -1.5))
	check(map.is_walkable(floori(got.x), floori(got.y)), "walkable")
	var best: float = INF
	for j: int in range(-8, 6):
		for i: int in range(-8, 6):
			if map.is_walkable(i, j):
				best = minf(best, maxf(absf(i + 1.5), absf(j + 1.5)))
	check_eq(maxf(absf(floori(got.x) + 1.5), absf(floori(got.y) + 1.5)), best, "on the nearest ring with ground")
	_end(r)


func test_clear_near_keeps_a_place_with_room_and_moves_one_without() -> void:
	var r: Run = _begin()
	var scene: LogScene = _study_scene(r)
	var map: GameMap = scene.world.map
	var free: SvProjection.Vec2 = _v(7.3, 7.8)
	check(Helpers.clear_near(scene, free) == free, "room: the same point")
	var wall: SvProjection.Vec2 = _v(0.5, 5.5)
	check(map.circle_blocked(wall.x, wall.y, Config.STORY.SPOT_ROOM), "no room")
	var got: SvProjection.Vec2 = Helpers.clear_near(scene, wall)
	var want: SvProjection.Vec2 = Helpers.walkable_near(scene, wall)
	_check_at(got, want.x, want.y, "the nearest walkable tile")
	_end(r)


## A city scene for inSightNear (the TS's 7.5 use).
func _city_scene(r: Run) -> LogScene:
	var scene: LogScene = _scene_of(r, 7, func() -> Array: return [])
	scene.set_stage("city")
	return scene


func test_in_sight_near_the_first_offset_that_fits_else_the_nearest_tile_else_clear_near() -> void:
	var r: Run = _begin()
	var scene: LogScene = _city_scene(r)
	var world: World = scene.world
	var map: GameMap = world.map
	var around: SvProjection.Vec2 = _v(62.5, 5.5)
	scene.player.set_grid_position(around.x, around.y)
	var ok: Callable = func(p: SvProjection.Vec2, radius: float, box: Depth.Rect) -> bool:
		return not map.circle_blocked(p.x, p.y, radius) and not world.hides_spot(p.x, p.y, box)
	# Offsets of every kind round him: free, hidden behind a building, blocked; and one blocked for a body but not
	# for a point.
	var free: Array[SvProjection.Vec2] = []
	var hidden: Array[SvProjection.Vec2] = []
	var blocked: Array[SvProjection.Vec2] = []
	var thin: Array[SvProjection.Vec2] = []
	for b: int in range(-10, 11):
		for a: int in range(-10, 11):
			var o: SvProjection.Vec2 = _v(a * 0.2, b * 0.2)
			var p: SvProjection.Vec2 = _v(around.x + o.x, around.y + o.y)
			if map.circle_blocked(p.x, p.y, Actor.CAST_RADIUS):
				blocked.append(o)
				if not map.circle_blocked(p.x, p.y, 0.0) and not world.hides_spot(p.x, p.y, Actor.CAST_BOX):
					thin.append(o)
			elif world.hides_spot(p.x, p.y, Actor.CAST_BOX):
				hidden.append(o)
			else:
				free.append(o)
	check(free.size() >= 2 and hidden.size() >= 1 and blocked.size() >= 1 and thin.size() >= 1,
		"offsets of every kind (%d free, %d hidden, %d blocked, %d thin)" % [free.size(), hidden.size(), blocked.size(),
		thin.size()])
	if free.size() < 2 or hidden.is_empty() or blocked.is_empty() or thin.is_empty():
		_end(r)
		return
	# The first offset that fits.
	var got: SvProjection.Vec2 = Helpers.in_sight_near(scene, around, [hidden[0], blocked[0], free[0], free[1]])
	_check_at(got, around.x + free[0].x, around.y + free[0].y, "the first that fits")
	# The body's radius and the figure's box are the ones given.
	got = Helpers.in_sight_near(scene, around, [thin[0], free[0]], 0.0)
	_check_at(got, around.x + thin[0].x, around.y + thin[0].y, "a point fits where a body does not")
	var tiny: Depth.Rect = Depth.Rect.new(-1, -1, 2, 2)
	var shown: Array[SvProjection.Vec2] = hidden.filter(func(o: SvProjection.Vec2) -> bool:
		return not world.hides_spot(around.x + o.x, around.y + o.y, tiny))
	check(not shown.is_empty(), "a hidden offset where a small figure shows")
	if not shown.is_empty():
		got = Helpers.in_sight_near(scene, around, [shown[0], free[0]], Actor.CAST_RADIUS, tiny)
		_check_at(got, around.x + shown[0].x, around.y + shown[0].y, "a small figure shows where a dog is hidden")
	# None fits: the nearest tile centre at least a tile away (rows down, then columns right; the first of a tie).
	got = Helpers.in_sight_near(scene, around, [hidden[0], blocked[0]])
	var want: SvProjection.Vec2 = null
	var bd: float = INF
	for j: int in range(floori(around.y) - 3, floori(around.y) + 4):
		for i: int in range(floori(around.x) - 3, floori(around.x) + 4):
			var c: SvProjection.Vec2 = _v(i + 0.5, j + 0.5)
			var d: float = JsMath.hypot(c.x - around.x, c.y - around.y)
			if d >= 1 and d < bd and map.is_walkable(i, j) and ok.call(c, Actor.CAST_RADIUS, Actor.CAST_BOX):
				want = c
				bd = d
	check(want != null, "a tile near him fits")
	if want != null:
		_check_at(got, want.x, want.y, "the nearest tile that fits")
	# Nothing fits a body that big: clearNear of the first offset (room for a point there: itself).
	var first: SvProjection.Vec2 = hidden[0]
	got = Helpers.in_sight_near(scene, around, [first, blocked[0]], 5.0)
	_check_at(got, around.x + first.x, around.y + first.y, "clearNear of the first offset")
	got = Helpers.in_sight_near(scene, around, [blocked[0], first], 5.0)
	var cn: SvProjection.Vec2 = Helpers.clear_near(scene, _v(around.x + blocked[0].x, around.y + blocked[0].y))
	_check_at(got, cn.x, cn.y, "clearNear of a blocked first offset")
	_end(r)


# ------------------------------------------------------------------ the small helpers

func test_at_patrol_wander_near_dist_to_bark_and_watcher_of() -> void:
	var r: Run = _begin()
	var scene: LogScene = _study_scene(r)
	var m1: SvProjection.Vec2 = scene.marker("1")
	var m2: SvProjection.Vec2 = scene.marker("2")
	var m3: SvProjection.Vec2 = scene.marker("3")
	var pts: Array[SvProjection.Vec2] = Helpers.at(scene, ["1", _v(2.5, 3.5)])
	check_eq(pts.size(), 2, "at: one point a marker")
	_check_at(pts[0], m1.x, m1.y, "at: a marker")
	_check_at(pts[1], 2.5, 3.5, "at: a point")
	var p: Dictionary = Helpers.patrol(scene, ["1", "2"])
	check_eq(p.keys(), ["kind", "points", "speed", "pause"], "patrol's keys")
	check_eq([p["kind"], p["speed"], p["pause"]], ["patrol", 1.4, 0.8], "patrol's defaults")
	_check_at(p["points"][1], m2.x, m2.y, "patrol's points")
	p = Helpers.patrol(scene, ["1", "2"], 1, 1.2)
	check_eq([p["speed"], p["pause"]], [1.0, 1.2], "patrol's own")
	var wd: Dictionary = Helpers.wander(scene, "3", 2.0)
	check_eq(wd.keys(), ["kind", "center", "radius", "speed"], "wander's keys")
	check_eq([wd["kind"], wd["radius"], wd["speed"]], ["wander", 2.0, 1.0], "wander's default speed")
	_check_at(wd["center"], m3.x, m3.y, "wander's centre")
	# near: within the radius, the radius itself included; nobody of that name: no.
	var prof: Actor = scene.actor("prof")
	scene.player.set_grid_position(prof.gx + 1.5, prof.gy)
	check(Helpers.near(scene, "prof", 1.5), "at the radius")
	check(not Helpers.near(scene, "prof", 1.4999), "beyond it")
	check(not Helpers.near(scene, "nobody", 99), "nobody")
	check_bits(Helpers.dist_to(scene, _v(prof.gx, prof.gy + 2)), JsMath.hypot(-1.5, 2), "distTo")
	# bark: the action, the sound, the word at him.
	Helpers.bark(scene)
	check_eq(scene.player.state, "bark", "the bark's action")
	check_eq(r.sounds.played.back(), "bark", "the bark's sound")
	check_eq(scene.said.back(), ["WOOF!", scene.player.gx, scene.player.gy, Config.C.white], "WOOF!")
	Helpers.bark(scene, "GRR")
	check_eq(scene.said.back()[0], "GRR", "its own word")
	# watcherOf: a patrol's points, a wanderer's centre and radius, anyone else where he stands; sight plus the margin.
	var guard: Actor = scene.add_actor("g", "jack", "1", Helpers.patrol(scene, ["1", "2"]))
	guard.sight = Actor.Sight.new(3, 0.5)
	var w: Follow.Watcher = Helpers._watcher_of(guard)
	check_eq(w.beat.size(), 2, "a patrol's beat")
	_check_at(w.beat[1], m2.x, m2.y, "its points")
	check_bits(w.reach, 3 + LEAD.SIGHT_MARGIN, "sight plus the margin")
	guard.set_behavior(Helpers.wander(scene, "3", 2.0))
	w = Helpers._watcher_of(guard)
	check_eq(w.beat.size(), 1, "a wanderer's centre")
	_check_at(w.beat[0], m3.x, m3.y, "the centre")
	check_bits(w.reach, 3 + LEAD.SIGHT_MARGIN + 2.0, "plus his radius")
	guard.set_behavior({"kind": "idle"})
	guard.set_grid_position(4.25, 6.75)
	w = Helpers._watcher_of(guard)
	_check_at(w.beat[0], 4.25, 6.75, "where he stands")
	check_bits(w.reach, 3 + LEAD.SIGHT_MARGIN, "sight plus the margin")
	_end(r)


# ------------------------------------------------------------------ the plan's rule on other ground

## The plan's `fits` written out from the TS (helpers.ts's `plan`), each part of it switchable off (`drop`: "blocked",
## "hidden", "covered" or ""), and planFollow with it: what the helper's plan must equal, and how a plan missing a part
## would differ.
static func _oracle_plan(scene: StoryScene, leader: Actor, path: Array[SvProjection.Vec2], watchers: Array[Follow.Watcher],
		guards: Array[Actor], gates: bool, drop: String) -> Array[Follow.FollowWaypoint]:
	var world: World = scene.world
	var people: Array[Entity] = []
	for e: Actor in scene.actors.values():
		people.append(e)
	var fits: Callable = func(p: SvProjection.Vec2, who: String) -> bool:
		var box: Depth.Rect = leader.cull_box if who == "leader" else Actor.CAST_BOX
		if drop != "blocked" and world.map.circle_blocked(p.x, p.y, Config.STORY.SPOT_ROOM):
			return false
		if drop != "hidden" and world.hides_spot(p.x, p.y, box, people):
			return false
		if drop != "covered":
			for i: int in guards.size():
				for q: SvProjection.Vec2 in watchers[i].beat:
					if Follow.screen_overlap(p, box, q, guards[i].cull_box, Config.STORY.SPOT_HIDDEN):
						return false
		return true
	var points: Array[SvProjection.Vec2] = [_v(leader.gx, leader.gy)]
	points.append_array(path)
	return Follow.plan_follow(points, Follow.FollowPlanOptions.new(LEAD.CHECKPOINT_EVERY, LEAD.BEHIND, LEAD.STEP, watchers,
		gates, fits))


static func _plan_text(plan: Array[Follow.FollowWaypoint]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for wp: Follow.FollowWaypoint in plan:
		parts.append("%s,%s,%s,%s,%s,%s,%s" % [JsNumber.bits(wp.at.x), JsNumber.bits(wp.at.y), JsNumber.bits(wp.along),
			str(wp.src), "-" if wp.back == null else JsNumber.bits(wp.back.x) + ";" + JsNumber.bits(wp.back.y),
			"-" if wp.gate == null else "%s:%s" % [wp.gate.watchers, wp.gate.stretch.size()], wp.hurry])
	return "|".join(parts)


func test_the_plan_keeps_checkpoints_off_walls_out_of_hiding_and_clear_of_a_guards_figure() -> void:
	var r: Run = _begin()
	var scene: LogScene = _scene_of(r, 7, func() -> Array: return [])
	scene.set_stage("city")
	var map: GameMap = scene.world.map
	# Along a street's edge, a hair from the wall above it (every point on the path is blocked): checkpoints only.
	var edge: Array = []
	for j: int in range(1, map.height):
		for i: int in range(0, map.width - 11):
			var run: bool = true
			for k: int in 11:
				if not map.is_walkable(i + k, j) or map.is_walkable(i + k, j - 1):
					run = false
					break
			if run:
				edge = [i, j]
				break
		if not edge.is_empty():
			break
	check(not edge.is_empty(), "a street along a wall")
	var lead: Actor = scene.add_actor("lead", "venetian", _v(edge[0] + 0.5, edge[1] + 0.5), {"kind": "idle"})
	lead.set_grid_position(edge[0] + 0.5, edge[1] + 0.03)
	var path: Array[SvProjection.Vec2] = [_v(edge[0] + 10.5, edge[1] + 0.03), _v(edge[0] + 10.5, edge[1] + 0.5)]
	var st: Helpers.FollowState = Helpers.FollowState.new({"leader": "lead", "path": path, "checkpoints": true})
	var plan: Array[Follow.FollowWaypoint] = Helpers._follow_plan(st, scene, lead)
	var none: Array[Follow.Watcher] = []
	var nobody: Array[Actor] = []
	var want: String = _plan_text(_oracle_plan(scene, lead, path, none, nobody, false, ""))
	check_eq(_plan_text(plan), want, "by the wall: the plan of the TS's rule")
	check(_plan_text(_oracle_plan(scene, lead, path, none, nobody, false, "blocked")) != want,
		"by the wall: room matters (the case means something)")
	scene.remove_actor("lead")
	# Across a guard's ground in the streets (hidden places behind the houses, his figure at his post).
	lead = scene.add_actor("lead", "venetian", _v(36.5, 41.5), {"kind": "idle"})
	var guard: Actor = scene.add_actor("g", "knight", _v(41.5, 39.0), {"kind": "idle"})
	guard.sight = Actor.Sight.new(3, 0.5)
	path = [_v(46.5, 41.5), _v(46.5, 33.5)]
	# A leader with a sight of his own is no guard of his own way.
	lead.sight = Actor.Sight.new(2, 0.5)
	st = Helpers.FollowState.new({"leader": "lead", "path": path, "checkpoints": true, "waitForGuards": true})
	plan = Helpers._follow_plan(st, scene, lead)
	var watchers: Array[Follow.Watcher] = [Follow.Watcher.new([_v(41.5, 39.0)] as Array[SvProjection.Vec2],
		3 + LEAD.SIGHT_MARGIN)]
	var guards: Array[Actor] = [guard]
	want = _plan_text(_oracle_plan(scene, lead, path, watchers, guards, true, ""))
	check_eq(_plan_text(plan), want, "in the streets: the plan of the TS's rule")
	check(_plan_text(_oracle_plan(scene, lead, path, watchers, guards, true, "hidden")) != want,
		"in the streets: hidden places matter")
	check(_plan_text(_oracle_plan(scene, lead, path, watchers, guards, true, "covered")) != want,
		"in the streets: the guard's figure matters")
	check(st.guards == guards and st.watchers.size() == 1, "the guard")
	_end(r)
