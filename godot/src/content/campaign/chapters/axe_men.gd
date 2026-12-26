## The axe-men of 7.6's way out (ADAPTATION; Villehardouin has the envoys leave Blachernae glad to be alive): the emperor's guards, hostile
## while an envoy walks out under them. Some bar a way: each keeps himself between the player and it, sliding along his line faster than anyone
## walks. The others stand along the rooms and step toward him once he comes near: slower than his walk, so the way is to go on, round them,
## and never to stop; a run would do it too, and envoys do not run. Whoever lays a hand on him (the walk's `caught`) or sees him run puts him
## back at the last doorway he came through, and everyone back at his post (and they let him come a little nearer than before).
##
## The places are the scene's (its level data, `def`): `bars` ({name, x: [from, to], y: [from, to], dx: how far beside him along the line}),
## `posts` ({name, at: [x, y], late: he joins only when the player has left the first room}), `ways` ({at, label: what the pointer shows,
## back: where a stopped player starts again, past_x / past_y: the line beyond which the next way counts, left_y: the line above which the arrow
## shows this way again}), `hall` ([x, y]: left of x is the throne room; there the first way is the one, or below y, beyond the bars, the last) and
## `beside` (the player's own people, put back beside him). The numbers are STORY.AXE_MEN. The scene's walk holds it through its hooks; it holds nothing of the scene.
class_name AxeMen
extends RefCounted

var def: Dictionary
## The farthest of the `ways` he has come to: where he starts again. (What the pointer shows goes by where he is: `pointer`.)
var way: int = 0
var _on: bool = false
## Seconds since he set out (again).
var _since: float = 0.0
var _awake: Dictionary[String, bool] = {}
## The difficulty's factor on how fast they step (FOE_SPEED).
var _pace: float = 1.0
## How near he must come before they step: a little less each time he was put back (STORY.AXE_MEN.EASE).
var _notice: float = Config.STORY.AXE_MEN.NOTICE


func _init(p_def: Dictionary) -> void:
	def = p_def


## Every one of them at his post, harmless: part of the room until the walk out begins. (Those the scene has placed itself are left.)
func stand(ctx: StoryScene) -> void:
	for d: Dictionary in def["bars"] + def["posts"]:
		if not ctx.actors.has(d["name"]):
			var at: SvProjection.Vec2 = _post(d)
			ctx.add_actor(d["name"], def["who"], at, {"kind": "idle", "face": "player"})


## The walk's onUpdate.
func update(ctx: StoryScene, dt: float) -> void:
	if not _on:
		_on = true
		_pace = float(Config.DIFFICULTY.LEVELS[ctx.game.difficulty]["FOE_SPEED"])
	_since += dt
	var p: Zampano = ctx.player
	var here: Dictionary = def["ways"][way]
	if (here.has("past_x") and p.gx > float(here["past_x"])) or (here.has("past_y") and p.gy > float(here["past_y"])):
		way += 1
	for d: Dictionary in def["bars"]:
		var a: Actor = ctx.actor(d["name"])
		a.hostile = true
		_go(a, _bar_at(d, p), Config.STORY.AXE_MEN.BAR_SPEED)
	for d: Dictionary in def["posts"]:
		var a: Actor = ctx.actor(d["name"])
		var late: bool = WalkStep._truthy(d.get("late"))
		if late:
			if way > 0 or _since > Config.STORY.AXE_MEN.LATE:
				_awake[d["name"]] = true
		elif JsMath.hypot(a.gx - p.gx, a.gy - p.gy) < _notice:
			_awake[d["name"]] = true
		a.hostile = not late or _awake.has(d["name"])
		if _awake.has(d["name"]):
			_go(a, SvProjection.Vec2.new(p.gx, p.gy), Config.STORY.AXE_MEN.SPEED * _pace)


## What the pointer shows: the way on from the room he is in, also when he was put back or has turned back. (Straight on to the farthest he had
## come to, it led through a wall to an opening they bar.)
func pointer(p: Entity) -> Dictionary:
	var ways: Array = def["ways"]
	var k: int = way
	if p.gx < float(def["hall"][0]):
		k = 0 if p.gy <= float(def["hall"][1]) else ways.size() - 1
	else:
		# Well back in the room before, not at a step over the line: he dodges them in the doorways too.
		while k > 0 and p.gy < float(ways[k - 1].get("left_y", 0.0)):
			k -= 1
	return {"at": _vec(ways[k]["at"]), "label": ways[k]["label"]}


## Stopped, or seen running: back at the last doorway, everyone at his post.
func back(ctx: StoryScene) -> void:
	var at: SvProjection.Vec2 = _vec(def["ways"][way]["back"])
	ctx.player.set_grid_position(at.x, at.y)
	for k: int in (def["beside"] as Array).size():
		ctx.actor(def["beside"][k]).set_grid_position(at.x + (0.7 if k % 2 == 1 else -0.7), at.y)
	ctx.world.snap_camera()
	_since = 0.0
	_notice *= Config.STORY.AXE_MEN.EASE
	_awake.clear()
	for d: Dictionary in def["bars"] + def["posts"]:
		var a: Actor = ctx.actor(d["name"])
		var post: SvProjection.Vec2 = _post(d)
		a.set_grid_position(post.x, post.y)
	stand_down(ctx)


## They stop where they are, harmless.
func stand_down(ctx: StoryScene) -> void:
	for d: Dictionary in def["bars"] + def["posts"]:
		var a: Actor = ctx.actor(d["name"])
		a.hostile = false
		a.set_behavior({"kind": "idle", "face": "player"})


static func _vec(q: Array) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(float(q[0]), float(q[1]))


static func _post(d: Dictionary) -> SvProjection.Vec2:
	if d.has("at"):
		return _vec(d["at"])
	return SvProjection.Vec2.new((float(d["x"][0]) + float(d["x"][1])) / 2.0 + float(d.get("dx", 0.0)), (float(d["y"][0]) + float(d["y"][1])) / 2.0)


## Where a bar stands for a player at `p`: the nearest place of his line, `dx` beside him.
static func _bar_at(d: Dictionary, p: Entity) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(
		JsMath.max(float(d["x"][0]), JsMath.min(float(d["x"][1]), p.gx)) + float(d.get("dx", 0.0)),
		JsMath.max(float(d["y"][0]), JsMath.min(float(d["y"][1]), p.gy)))


## Toward a place, then facing the player.
static func _go(a: Actor, to: SvProjection.Vec2, speed: float) -> void:
	var near: bool = JsMath.hypot(to.x - a.gx, to.y - a.gy) < 0.15
	if near:
		if a.behavior.get("kind") != "idle":
			a.set_behavior({"kind": "idle", "face": "player"})
	elif a.behavior.get("kind") != "goto":
		a.set_behavior({"kind": "goto", "to": to, "speed": speed})
	else:
		a.behavior["to"] = to
