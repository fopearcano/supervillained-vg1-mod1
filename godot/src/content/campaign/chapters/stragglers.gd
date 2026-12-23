## Pierre's men in 6.3 (ADAPTATION; Villehardouin has more than half the host ready to stay behind at Corfu, and Clari what they said of
## Constantinople, not these men): the leader walks the long way to his camp and stops where some of his own are scattered. A bark beside a man
## calls him (an asleep one takes two): he says a word and falls in behind the leader, one after the other, and once a group is in, one of them
## says why they want to stay. On the way the last men turn back, toward the ships, the wood, the town: a bark beside one brings him back in
## line; one who gets where he is going stays there. Nothing is failed by it: fewer men stand in the camp when the leaders kneel.
##
## The scene gives the men and the places (its level data, `def`): `leader`; `stops` ({at: the point of the leader's path, asks: his line,
## men: [{name, who, at: [x, y], face, says, asleep: what he says at the first bark}], tells: [who, line]}); `turns` ({at: the point of the
## path, men: [{way: [[x, y]...], says, lost}] for the last of the line, the next to last...}); `camp` (the last point of the path, and where
## the men stand there, each: `camp_at`, `camp`), `back` (what a man called back says) and the objectives (`objective`; `call`, which a count
## follows; `fetch`: one man turns back, two do). The numbers are STORY.STRAGGLERS; how fast they walk off goes by the difficulty as a
## foe's steps do. The scene's walk holds it through its hooks; it holds nothing of the scene.
class_name Stragglers
extends RefCounted


## One of the leader's men.
class Man extends RefCounted:
	var name: String
	## waiting (to be called), line (behind the leader), astray, gone (he got where he was going), camp (standing in the camp).
	var state: String = "waiting"
	## Barks he still needs before he comes.
	var barks: int = 1
	## Where he goes back to, what is left of the way, and what is said when he gets there.
	var way: Array = []
	var lost: String = ""
	## Seconds until he sets off, or snores again.
	var wait: float = 0.0
	## His level data ({name, who, at, face, says, asleep?}).
	var def: Dictionary

	func _init(p_def: Dictionary) -> void:
		def = p_def
		name = def["name"]
		barks = 2 if def.has("asleep") else 1


var def: Dictionary
var men: Array[Man] = []
## The men behind the leader, in order.
var line: Array[Man] = []
## The stop the leader stands at (-1: none).
var stop: int = -1
## How many were called back, and how many got away.
var fetched: int = 0
var gone: int = 0
## In the camp: seconds since the men went to their places (-1: not there yet).
var _camp: float = -1.0
## Seconds until one of them says why (everybody called at a stop; -1: not yet).
var _tell: float = -1.0
var _on: bool = false
var _backs: int = 0
var _objective: String = ""
## The autopilot saw this man turn back (by name).
var _seen: Dictionary[String, bool] = {}


func _init(p_def: Dictionary) -> void:
	def = p_def


## Every man at his place.
func stand(ctx: StoryScene) -> void:
	_on = true
	for s: Dictionary in def["stops"]:
		for d: Dictionary in s["men"]:
			men.append(Man.new(d))
			ctx.add_actor(d["name"], d["who"], _vec(d["at"]), {"kind": "idle", "face": d["face"]})


## The leader's onReach: a stop, a place where men turn back, or the camp.
func reach(ctx: StoryScene, k: int) -> void:
	for n: int in (def["stops"] as Array).size():
		if int(def["stops"][n]["at"]) == k:
			stop = n
			ctx.interrupt([S.say(def["speaks"], def["stops"][n]["asks"])] as Array[Step])
	for t: Dictionary in def["turns"]:
		if int(t["at"]) == k:
			_turn(ctx, t["men"])
	if k == int(def["camp_at"]):
		_camp = 0.0


## The leader stands while his men are being called, and in the camp until each has his place.
func stays(_ctx: StoryScene) -> bool:
	return stop >= 0 or _camp >= 0


## The walk's onUpdate (the walk's data keeps it as "stragglers", for the checks).
func update(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
	w.data["stragglers"] = self
	if not _on:
		stand(ctx)
	for m: Man in men:
		if m.state == "waiting" and m.barks > 1:
			_snore(ctx, m, dt)
		elif m.state == "astray":
			_stray(ctx, m, dt)
	_file(ctx)
	if _tell >= 0:
		_tell -= dt
		if _tell < 0:
			var tells: Array = def["stops"][stop]["tells"]
			stop = -1
			ctx.interrupt([S.say(tells[0], tells[1])] as Array[Step])
	if _camp >= 0 and astray() == null:
		_gather(ctx, dt)
	var o: String = _asks()
	if o != _objective:
		_objective = o
		w.objective = o
		ctx.hud.set_objective(o)


## The walk's onAction: his bark, and whoever hears it.
func bark(ctx: StoryScene, _w: WalkStep.WalkState) -> void:
	var p: Zampano = ctx.player
	p.start_action("bark", 0.3)
	ctx.game.audio.play("bark")
	var heard: bool = false
	for m: Man in men:
		if _far(ctx, m) > Config.STORY.STRAGGLERS.CALL:
			continue
		if m.state == "waiting" and _stop_of(m) == stop:
			heard = true
			m.barks -= 1
			_says(ctx, m, m.def["asleep"] if m.barks > 0 else m.def["says"])
			if m.barks <= 0:
				_join(ctx, m)
		elif m.state == "astray":
			heard = true
			fetched += 1
			_says(ctx, m, def["back"][_backs % (def["back"] as Array).size()])
			_backs += 1
			_join(ctx, m)
	if not heard:
		ctx.say("WOOF!", SvProjection.Vec2.new(p.gx, p.gy))
	elif stop >= 0 and _waiting(stop) == 0 and _tell < 0:
		_tell = Config.STORY.STRAGGLERS.TELL


## What the pointer shows: who turns back, who is still to be called, the leader when he is far.
func pointer(ctx: StoryScene) -> Variant:
	var m: Man = astray()
	if m != null:
		return {"at": _at(ctx, m), "label": "HE TURNS BACK"}
	m = _nearest_waiting(ctx)
	if m != null:
		return {"at": _at(ctx, m), "label": "PIERRE'S MAN"}
	var a: Actor = ctx.actor(def["leader"])
	if _tell >= 0 or JsMath.hypot(a.gx - ctx.player.gx, a.gy - ctx.player.gy) <= Config.STORY.LEAD.WAIT_DISTANCE:
		return null
	return {"at": SvProjection.Vec2.new(a.gx, a.gy), "label": "PIERRE WAITS"}


## The autopilot: beside whoever turns back (if it saw him: skill) or is still to be called, and a bark; else as it follows.
func pilot(ctx: StoryScene, p: Autopilot) -> Variant:
	var m: Man = null
	for q: Man in men:
		if q.state != "astray":
			continue
		if not _seen.has(q.name):
			_seen[q.name] = p.random() < 0.5 + 0.5 * p.policy.skill
		if _seen[q.name] and (m == null or _left(ctx, q) < _left(ctx, m)):
			m = q
	var run: bool = m != null
	if m == null:
		m = _nearest_waiting(ctx)
	if m == null:
		return null
	return {"target": _at(ctx, m), "run": run, "act": _far(ctx, m) < Config.STORY.STRAGGLERS.CALL * Config.STORY.STRAGGLERS.PILOT_NEAR}


## The man with the fewest points of his way left (null: nobody turns back).
func astray() -> Man:
	var best: Man = null
	for m: Man in men:
		if m.state == "astray" and (best == null or m.way.size() < best.way.size()):
			best = m
	return best


## How many of a stop's men are still to be called.
func _waiting(n: int) -> int:
	var k: int = 0
	for m: Man in men:
		if m.state == "waiting" and _stop_of(m) == n:
			k += 1
	return k


func _stop_of(m: Man) -> int:
	for n: int in (def["stops"] as Array).size():
		if (def["stops"][n]["men"] as Array).has(m.def):
			return n
	return -1


func _nearest_waiting(ctx: StoryScene) -> Man:
	var best: Man = null
	if stop >= 0:
		for m: Man in men:
			if m.state == "waiting" and _stop_of(m) == stop and (best == null or _far(ctx, m) < _far(ctx, best)):
				best = m
	return best


## The last men of the line set out for where they would rather be.
func _turn(ctx: StoryScene, ways: Array) -> void:
	for d: Dictionary in ways:
		if line.is_empty():
			return
		var m: Man = line.pop_back()
		m.state = "astray"
		m.way = (d["way"] as Array).duplicate()
		m.lost = d["lost"]
		m.wait = Config.STORY.STRAGGLERS.TURN
		_seen.erase(m.name)
		ctx.actor(m.name).set_behavior({"kind": "idle", "face": "player"})
		_says(ctx, m, d["says"])
	ctx.game.audio.play("empty")


func _stray(ctx: StoryScene, m: Man, dt: float) -> void:
	var a: Actor = ctx.actor(m.name)
	if m.wait > 0:
		m.wait -= dt
		if m.wait <= 0:
			_go(ctx, a, m)
	elif a.arrived:
		m.way.pop_front()
		if m.way.is_empty():
			m.state = "gone"
			gone += 1
			a.set_behavior({"kind": "idle"})
			ctx.notice(m.lost, Config.C.orange)
		else:
			_go(ctx, a, m)


func _go(ctx: StoryScene, a: Actor, m: Man) -> void:
	a.set_behavior({"kind": "goto", "to": _vec(m.way[0]),
		"speed": Config.STORY.STRAGGLERS.ASTRAY * float(Config.DIFFICULTY.LEVELS[ctx.game.difficulty]["FOE_SPEED"])})


## (Heard only from near: a popup beyond the view's side is shown at its edge.)
func _snore(ctx: StoryScene, m: Man, dt: float) -> void:
	m.wait -= dt
	if m.wait <= 0 and _far(ctx, m) < Config.STORY.STRAGGLERS.HEARD:
		m.wait = Config.STORY.STRAGGLERS.SNORE
		ctx.say("ZZZ", _at(ctx, m), Config.C.cyan)


func _join(ctx: StoryScene, m: Man) -> void:
	m.state = "line"
	line.append(m)
	ctx.actor(m.name).set_behavior({"kind": "idle"})


## Each man of the line behind the one before him (told again only when that changes).
func _file(ctx: StoryScene) -> void:
	var before: Actor = ctx.actor(def["leader"])
	for m: Man in line:
		var a: Actor = ctx.actor(m.name)
		if m.state == "line" and a.behavior.get("target") != before:
			a.set_behavior({"kind": "follow", "target": before, "distance": Config.STORY.STRAGGLERS.GAP,
				"speed": Config.STORY.STRAGGLERS.SPEED, "trail": true})
		before = a


## In the camp: each to his place, then turned to the leader, and the walk goes on to its end.
func _gather(ctx: StoryScene, dt: float) -> void:
	if _camp == 0:
		for k: int in line.size():
			line[k].state = "camp"
			ctx.actor(line[k].name).set_behavior({"kind": "goto", "to": _vec(def["camp"][k]), "speed": Config.STORY.STRAGGLERS.SPEED})
		ctx.notice("%d OF %d MEN CAME" % [line.size(), men.size()], Config.C.green if line.size() == men.size() else Config.C.yellow)
	_camp += dt
	for m: Man in line:
		if not ctx.actor(m.name).arrived and _camp < Config.STORY.STRAGGLERS.GATHER:
			return
	for m: Man in line:
		var a: Actor = ctx.actor(m.name)
		var to: Actor = ctx.actor(def["leader"])
		a.set_behavior({"kind": "idle"})
		a.face_toward(to.gx, to.gy)
	_camp = -1.0
	line.clear()


## The objective: the walk's own, or what is to be done now.
func _asks() -> String:
	var out: int = 0
	for m: Man in men:
		out += 1 if m.state == "astray" else 0
	if out > 0:
		return def["fetch"][mini(out, 2) - 1]
	if stop >= 0:
		var all: int = (def["stops"][stop]["men"] as Array).size()
		return "%s %d/%d" % [def["call"], all - _waiting(stop), all]
	return def["objective"]


func _says(ctx: StoryScene, m: Man, text: String) -> void:
	ctx.say(text, _at(ctx, m), Config.C.orange)


func _at(ctx: StoryScene, m: Man) -> SvProjection.Vec2:
	var a: Actor = ctx.actor(m.name)
	return SvProjection.Vec2.new(a.gx, a.gy)


func _far(ctx: StoryScene, m: Man) -> float:
	var a: Actor = ctx.actor(m.name)
	return JsMath.hypot(a.gx - ctx.player.gx, a.gy - ctx.player.gy)


## How far he still has to go to where he turned back for.
func _left(ctx: StoryScene, m: Man) -> float:
	var from: SvProjection.Vec2 = _at(ctx, m)
	var d: float = 0.0
	for q: Array in m.way:
		var to: SvProjection.Vec2 = _vec(q)
		d += JsMath.hypot(to.x - from.x, to.y - from.y)
		from = to
	return d


static func _vec(q: Array) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(float(q[0]), float(q[1]))
