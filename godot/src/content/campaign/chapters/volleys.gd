## The bolts of 7.2 (ADAPTATION; Villehardouin has the landing under the walls, not these volleys): the towers loose, again and again, at
## whoever is within their reach. Each volley shows where it will fall, rings on the ground that fill, and then falls: one ring where he
## stands and one where his way takes him, the others about him. Nothing falls close to the banner (the men round it hold their shields over
## it), and with no volley in the air the Doge walks on: near the banner he is safe, away from it he must be out of the rings when they are
## full, or have the shield up. Hit, he loses a heart and is thrown back; with none left he gets up beside the banner.
##
## The scene gives the places (its level data, `def`): `cover` (who carries the banner), `halts` (he stops while the bolts are in the
## air), `every` (the seconds between a volley and the next one's rings), `reach` (the towers' reach, [x0, y0, x1, y1] each), `notice`
## (said at the first one) and `knocked` (the second line of the card KNOCKED DOWN). The numbers are STORY.VOLLEY; how long the rings take
## to fill goes by the difficulty as a foe's raised arm does. The scene's walk holds it through its hooks; it holds nothing of the scene.
class_name Volleys
extends RefCounted

var def: Dictionary
## Where the volley in the air will fall (none: no volley).
var rings: Array[SvProjection.Vec2] = []
var hearts: float = 0.0
var max_hearts: float = 0.0
## Volleys fallen so far.
var fallen: int = 0
## Seconds left: before the volley in the air falls, or before the next one.
var left: float = 0.0
## How long this volley's rings take to fill.
var _warn: float = 0.0
var _marks: VolleyMarks = null
## The carrier's own behaviour while he is made to stand, and the one he stands with.
var _was: Variant = null
var _halt: Dictionary = {}
## The autopilot saw this volley (-1: not asked yet).
var _seen: int = -1


func _init(p_def: Dictionary) -> void:
	def = p_def
	left = float(def["every"]) * 0.5


## The walk's onUpdate (the walk's data keeps it as "volleys", for the checks).
func update(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
	w.data["volleys"] = self
	if _marks == null:
		_marks = VolleyMarks.new()
		_marks.attach(ctx.world)
		max_hearts = CombatRules.hearts_for(Config.STORY.VOLLEY.HEARTS, _level(ctx))
		hearts = max_hearts
	var p: Zampano = ctx.player
	if rings.is_empty():
		if Volleys.within(def["reach"], p.gx, p.gy):
			left -= dt
			if left <= 0:
				_loose(ctx)
	else:
		left -= dt
		if left <= 0:
			_land(ctx)
	if not rings.is_empty():
		_hold(ctx)
	_marks.paint(rings, 1.0 - left / _warn if _warn > 0 else 0.0, left, banner(ctx), ctx.world.curve)


## Where the banner is.
func banner(ctx: StoryScene) -> SvProjection.Vec2:
	var a: Actor = ctx.actor(def["cover"])
	return SvProjection.Vec2.new(a.gx, a.gy)


## The walk is over: the rings gone, the Doge his own man again (the fallen bolts stay).
func end(ctx: StoryScene) -> void:
	rings.clear()
	_release(ctx)
	if _marks != null:
		_marks.clear()


## The pilot's hint: the shield up as the bolts come down on him, if he saw them (skill), else nothing.
func pilot(ctx: StoryScene, pl: Autopilot) -> Variant:
	if rings.is_empty():
		_seen = -1
		return null
	if _seen < 0:
		_seen = 1 if pl.random() < Config.COMBAT.PILOT.GUARD_REACT * (0.5 + 0.5 * pl.policy.skill) else 0
	var p: Zampano = ctx.player
	if _seen == 0 or left > Config.STORY.VOLLEY.PILOT_GUARD or Volleys.near(rings, p.gx, p.gy) > Config.STORY.VOLLEY.RADIUS + 0.8:
		return null
	return {"guard": true}


## Up again, whole, beside the banner (at SQUIRE where he fell, as in a fight).
func back(ctx: StoryScene) -> void:
	ctx.metrics["restarts"] = float(ctx.metrics["restarts"]) + 1
	hearts = max_hearts
	left = float(def["every"])
	if not bool(_level(ctx)["FORGIVE_KNOCKDOWN"]):
		var at: SvProjection.Vec2 = banner(ctx)
		ctx.player.set_grid_position(at.x, at.y + 1.2)
		ctx.world.snap_camera()
	_show(ctx)


func _level(ctx: StoryScene) -> Dictionary:
	return Config.DIFFICULTY.LEVELS[ctx.game.difficulty]


func _loose(ctx: StoryScene) -> void:
	var p: Zampano = ctx.player
	_warn = Config.STORY.VOLLEY.WARN * float(_level(ctx)["FOE_WINDUP"]) * (Config.STORY.VOLLEY.FIRST if fallen == 0 else 1.0)
	rings = Volleys.places(ctx.world.map, SvProjection.Vec2.new(p.gx, p.gy),
		SvProjection.Vec2.new(p.gx + p.motion_x * _warn, p.gy + p.motion_y * _warn), banner(ctx))
	left = _warn if not rings.is_empty() else float(def["every"])
	if rings.is_empty():
		return
	ctx.game.audio.play("warning")
	if fallen == 0:
		ctx.notice(def["notice"], Config.C.orange)
		_show(ctx)


func _land(ctx: StoryScene) -> void:
	var p: Zampano = ctx.player
	var hit: bool = Volleys.near(rings, p.gx, p.gy) < Config.STORY.VOLLEY.RADIUS
	_marks.stick(rings)
	rings.clear()
	_release(ctx)
	fallen += 1
	left = float(def["every"])
	ctx.game.audio.play("swish")
	var at: SvProjection.Vec2 = banner(ctx)
	if JsMath.hypot(p.gx - at.x, p.gy - at.y) <= Config.STORY.VOLLEY.COVER:
		_clang(ctx, at)
	elif hit and p.guarding:
		_clang(ctx, SvProjection.Vec2.new(p.gx, p.gy))
	elif hit:
		_hurt(ctx, at)


## Wood and iron take it.
func _clang(ctx: StoryScene, at: SvProjection.Vec2) -> void:
	ctx.game.audio.play("clang")
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(at.x, at.y)
	ctx.particles.burst(s.x, s.y - 26, {"count": 8, "textures": ["pixel"], "colors": [0xffffff, 0xffe23a, 0x9ad8ff], "speed": [40, 100],
		"life": [0.15, 0.35], "drag": 5})
	ctx.say("CLANG!", at, Config.C.yellow)


func _hurt(ctx: StoryScene, at: SvProjection.Vec2) -> void:
	var p: Zampano = ctx.player
	hearts -= 1
	p.knockback(at.x - p.gx, at.y - p.gy, Config.COMBAT.HURT.KNOCK)
	p.start_action("hurt", Config.COMBAT.HURT.TIME)
	ctx.game.audio.play("hurt")
	ctx.shake(2)
	ctx.metrics["caught"] = float(ctx.metrics["caught"]) + 1
	_show(ctx)
	if hearts <= 0:
		ctx.interrupt([CardSteps.card("KNOCKED DOWN", def["knocked"], {"color": Config.C.red, "seconds": 1.8}),
			ControlSteps.call_fn(back)] as Array[Step])


func _show(ctx: StoryScene) -> void:
	ctx.hud.set_mode(StoryHud.Mode.new("HEALTH", JsMath.max(0, hearts) / max_hearts, 0xff4a4a))


## The banner stands while the bolts are in the air; what the scene has told its carrier meanwhile is kept for after.
func _hold(ctx: StoryScene) -> void:
	if not bool(def["halts"]):
		return
	var a: Actor = ctx.actor(def["cover"])
	if is_same(a.behavior, _halt):
		return
	_was = a.behavior
	_halt = {"kind": "idle", "face": "N"}
	a.set_behavior(_halt)


func _release(ctx: StoryScene) -> void:
	if _was == null:
		return
	var a: Actor = ctx.actor(def["cover"])
	if is_same(a.behavior, _halt):
		a.set_behavior(_was)
	_was = null
	_halt = {}


## Is (x, y) in one of these rooms ([x0, y0, x1, y1])?
static func within(rooms: Array, x: float, y: float) -> bool:
	for q: Array in rooms:
		if x >= float(q[0]) and y >= float(q[1]) and x < float(q[2]) and y < float(q[3]):
			return true
	return false


## How far (x, y) is from the middle of the nearest ring.
static func near(at: Array[SvProjection.Vec2], x: float, y: float) -> float:
	var d: float = INF
	for q: SvProjection.Vec2 in at:
		d = JsMath.min(d, JsMath.hypot(q.x - x, q.y - y))
	return d


## Where a volley falls: on him and on his way (`ahead`) unless he is under the banner, then about him (or about the banner) until there are
## COUNT; on open ground, GAP apart (room for a dog between two), and none so near the banner that its ring would touch the cover.
static func places(map: GameMap, him: SvProjection.Vec2, ahead: SvProjection.Vec2, cover: SvProjection.Vec2) -> Array[SvProjection.Vec2]:
	const V := Config.STORY.VOLLEY
	var out: Array[SvProjection.Vec2] = []
	var safe: float = V.COVER + V.RADIUS
	var covered: bool = JsMath.hypot(him.x - cover.x, him.y - cover.y) <= V.COVER
	var fits: Callable = func(q: SvProjection.Vec2) -> bool:
		return (map.is_walkable(floori(q.x), floori(q.y)) and Volleys.near(out, q.x, q.y) >= V.GAP
			and JsMath.hypot(q.x - cover.x, q.y - cover.y) >= safe - 1e-6)
	if not covered:
		for q: SvProjection.Vec2 in [him, ahead]:
			var d: float = JsMath.hypot(q.x - cover.x, q.y - cover.y)
			var k: float = safe / d if d > 0 and d < safe else 1.0
			var at: SvProjection.Vec2 = SvProjection.Vec2.new(cover.x + (q.x - cover.x) * k, cover.y + (q.y - cover.y) * k)
			if fits.call(at):
				out.append(at)
	var c: SvProjection.Vec2 = cover if covered else him
	for n: int in int(V.TRIES):
		if out.size() >= int(V.COUNT):
			break
		var turn: float = SvRandom.random() * 2 * PI
		var far: float = (safe if covered else V.GAP) + SvRandom.random() * V.SPREAD
		var q: SvProjection.Vec2 = SvProjection.Vec2.new(c.x + JsMath.cos(turn) * far, c.y + JsMath.sin(turn) * far)
		if fits.call(q):
			out.append(q)
	return out
