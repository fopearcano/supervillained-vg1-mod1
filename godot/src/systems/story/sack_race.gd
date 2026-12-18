## Port of src/systems/story/sackRace.ts
## 7.9, the sacks, pure. In the burned quarter, looters run for the ships with sacks along the
## streets (their paths, door to quay: level data in content/campaign/chapters/ch7.gd), one every
## EVERY s, never more than AT_ONCE at a time, each from the door nearest Zampanò but not on top of
## him. A touch, a bark or a swing makes one drop his sack, and run on empty-handed; Zampanò picks
## it up and carries it, slowly, to the common pile or to one of the posts. A runner who reaches
## the quay gets away with his. The game glue (actors, props, the label, the pilot):
## story/walk/sack_race.gd; the numbers: STORY.SACKS. ADAPTATION: the oath to bring everything in
## (Clari 68), the things kept back (Villehardouin pp. 65-66), played as a chase.
##
## The runners move as actors (straight segments, the map's collision); the glue copies their
## positions into the sacks before each step, and moves a runner on to the next point of his path.
##
## Godot: the TS interface SackConfig is a Dictionary with STORY.SACKS's keys (`tuned()`, Godot-only, gives
## Config.STORY.SACKS's constants, fresh); `Pt` is SvProjection.Vec2; Sack and SackRaceState are the inner classes `Sack`
## and `SackRaceState` (RefCounted: a sack keeps its identity, as the glue's Map and `x.sack === k` need), their fields
## in snake_case (`sprintLeft` is `sprint_left`); every number a float (the run, the path and the counts too). SackWhere
## is a String with the TS text ('running', 'lying', 'carried', 'declared', 'lost'). A SackEvent is a Dictionary with the
## TS literal's keys in its order: {"kind", "sack"} and, for 'stopped', "by" ('touch' | 'bark' | 'sword'), for
## 'declared', "post" (a float). SackAim is the inner class `SackAim`; `ahead` a Callable (Sack) -> SvProjection.Vec2.
class_name SackRaceRules
extends RefCounted


## The numbers STORY.SACKS holds, as a fresh Dictionary with String keys in its order (Godot-only: the TS passes
## STORY.SACKS itself).
static func tuned() -> Dictionary:
	var out: Dictionary = {}
	var map: Dictionary = (Config.STORY.SACKS as GDScript).get_script_constant_map()
	for k: Variant in map:
		out[String(k)] = map[k]
	return out


# Running (a looter has it), lying in the street, carried by him, declared at a post, got away.
# SackWhere: 'running' | 'lying' | 'carried' | 'declared' | 'lost' (Strings).

class Sack:
	## Which run (0, 1...): who runs it and what he says are level data by run.
	var run: float
	## Which path the runner takes.
	var path: float
	var where: String
	var x: float
	var y: float
	## The runner's sprint: seconds left of it, and whether he has had it (once each).
	var sprint_left: float
	var sprinted: bool

	func _init(p_run: float, p_path: float, p_where: String, p_x: float, p_y: float, p_sprint_left: float,
			p_sprinted: bool) -> void:
		run = p_run
		path = p_path
		where = p_where
		x = p_x
		y = p_y
		sprint_left = p_sprint_left
		sprinted = p_sprinted


class SackRaceState:
	## The race's clock (s).
	var t: float = 0.0
	## When the next run starts (it waits for a free slot past it).
	var next: float = 0.0
	var started: float = 0.0
	## The last run's path (-1: none yet): two runs never take the same one in a row.
	var last: float = -1.0
	var sacks: Array[Sack] = []
	## After a fall, seconds before a sack can be picked up again.
	var lock: float = 0.0
	var declared: float = 0.0
	var lost: float = 0.0


# SackEvent: a Dictionary (see the header):
#   { kind: 'start', sack } | { kind: 'sprint', sack } | { kind: 'stopped', sack, by: 'touch' | 'bark' | 'sword' }
#   | { kind: 'picked', sack } | { kind: 'declared', sack, post } | { kind: 'lost', sack } | { kind: 'fell', sack }

static func new_sack_race(cfg: Dictionary) -> SackRaceState:
	var s: SackRaceState = SackRaceState.new()
	s.t = 0
	s.next = float(cfg["FIRST"])
	s.started = 0
	s.last = -1
	s.lock = 0
	s.declared = 0
	s.lost = 0
	return s


## `dist(a, b)`: Math.hypot(a.x - b.x, a.y - b.y), with each point's x and y.
static func _dist(ax: float, ay: float, bx: float, by: float) -> float:
	return JsMath.hypot(ax - bx, ay - by)


## The path for the next run: the one whose door is nearest him, at least `min_start` away and not
## the last one taken; if every door is too near, the farthest (not the last, when there is another).
static func choose_path(starts: Array, me: SvProjection.Vec2, last: float, min_start: float) -> float:
	var best: float = -1
	var bd: float = INF
	for k: int in starts.size():
		if k == last and starts.size() > 1:
			continue
		var sk: SvProjection.Vec2 = starts[k]
		var d: float = _dist(sk.x, sk.y, me.x, me.y)
		if d >= min_start and d < bd:
			best = k
			bd = d
	if best >= 0:
		return best
	var far: float = -INF
	for k: int in starts.size():
		if k == last and starts.size() > 1:
			continue
		var sk: SvProjection.Vec2 = starts[k]
		var d: float = _dist(sk.x, sk.y, me.x, me.y)
		if d > far:
			best = k
			far = d
	return best


static func running_count(s: SackRaceState) -> float:
	var n: float = 0
	for k: Sack in s.sacks:
		if k.where == "running":
			n += 1
	return n


static func carried_sack(s: SackRaceState) -> Sack:
	for k: Sack in s.sacks:
		if k.where == "carried":
			return k
	return null


## How fast a runner goes now (tiles/s).
static func runner_speed(k: Sack, cfg: Dictionary) -> float:
	return float(cfg["SPRINT"]) if k.sprint_left > 0 else float(cfg["SPEED"])


## One step: the clock and a new run, the runners' sprints, a touch, a sack picked up, a sack
## carried to a post. `me`: where he stands; `starts`: each path's door; `posts`: the pile and the
## posts. Runners' positions are the glue's (copied in before the step).
static func step_sack_race(s: SackRaceState, me: SvProjection.Vec2, starts: Array, posts: Array, dt: float,
		cfg: Dictionary) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	s.t += dt
	s.lock = JsMath.max(0, s.lock - dt)
	if s.started < float(cfg["RUNS"]) and s.t >= s.next and running_count(s) < float(cfg["AT_ONCE"]) \
			and starts.size() > 0:
		var path: float = choose_path(starts, me, s.last, float(cfg["MIN_START"]))
		# No door chosen (-1: only when every distance is NaN): the TS's `starts[path]!` is undefined and `at.x` throws
		# (Chromium's TypeError), the clock and the lock already moved; Godot's starts[-1] would be the last door.
		if path < 0:
			push_error("Cannot read properties of undefined (reading 'x')")
			return ev
		var at: SvProjection.Vec2 = starts[int(path)]
		var sack: Sack = Sack.new(s.started, path, "running", at.x, at.y, 0, false)
		s.sacks.append(sack)
		s.started += 1
		s.last = path
		s.next = s.t + float(cfg["EVERY"])
		ev.append({"kind": "start", "sack": sack})
	for k: Sack in s.sacks:
		if k.where != "running":
			continue
		var d: float = _dist(k.x, k.y, me.x, me.y)
		k.sprint_left = JsMath.max(0, k.sprint_left - dt)
		if not k.sprinted and d < float(cfg["SPRINT_NEAR"]):
			k.sprinted = true
			k.sprint_left = float(cfg["SPRINT_TIME"])
			ev.append({"kind": "sprint", "sack": k})
		if d < float(cfg["TOUCH"]):
			k.where = "lying"
			ev.append({"kind": "stopped", "sack": k, "by": "touch"})
	var held: Sack = carried_sack(s)
	if held == null and s.lock <= 0:
		var best: Sack = null
		for k: Sack in s.sacks:
			if k.where == "lying" and _dist(k.x, k.y, me.x, me.y) <= float(cfg["PICKUP"]) \
					and (best == null or _dist(k.x, k.y, me.x, me.y) < _dist(best.x, best.y, me.x, me.y)):
				best = k
		if best != null:
			best.where = "carried"
			held = best
			ev.append({"kind": "picked", "sack": best})
	if held != null:
		held.x = me.x
		held.y = me.y
		for p: int in posts.size():
			var post: SvProjection.Vec2 = posts[p]
			if _dist(post.x, post.y, me.x, me.y) > float(cfg["DELIVER"]):
				continue
			held.where = "declared"
			s.declared += 1
			ev.append({"kind": "declared", "sack": held, "post": float(p)})
			break
	return ev


## A bark or a swing: every runner within its reach drops his sack.
static func blow_at(s: SackRaceState, me: SvProjection.Vec2, blow_kind: String, cfg: Dictionary) -> Array[Dictionary]:
	var reach: float = float(cfg["BARK_RANGE"]) if blow_kind == "bark" else float(cfg["SWORD_RANGE"])
	var ev: Array[Dictionary] = []
	for k: Sack in s.sacks:
		if k.where != "running" or _dist(k.x, k.y, me.x, me.y) > reach:
			continue
		k.where = "lying"
		ev.append({"kind": "stopped", "sack": k, "by": blow_kind})
	return ev


## A runner reached the quay with his sack: it got away.
static func escaped(s: SackRaceState, k: Sack) -> Array[Dictionary]:
	if k.where != "running":
		return []
	k.where = "lost"
	s.lost += 1
	return [{"kind": "lost", "sack": k}]


## Knocked down: the sack he carries lies where he fell, not to be picked up for REPICK s.
static func fall(s: SackRaceState, me: SvProjection.Vec2, cfg: Dictionary) -> Array[Dictionary]:
	var k: Sack = carried_sack(s)
	if k == null:
		return []
	k.where = "lying"
	k.x = me.x
	k.y = me.y
	s.lock = float(cfg["REPICK"])
	return [{"kind": "fell", "sack": k}]


## Every run started, and every sack declared or got away.
static func sack_race_done(s: SackRaceState, cfg: Dictionary) -> bool:
	if not (s.started >= float(cfg["RUNS"])):
		return false
	for k: Sack in s.sacks:
		if not (k.where == "declared" or k.where == "lost"):
			return false
	return true


## The oath kept: GOOD sacks or more declared.
static func oath_kept(s: SackRaceState, cfg: Dictionary) -> bool:
	return s.declared >= float(cfg["GOOD"])


class SackAim:
	var target: SvProjection.Vec2
	## Bark now (a runner in reach).
	var act: bool
	var run: bool

	func _init(p_target: SvProjection.Vec2, p_act: bool, p_run: bool) -> void:
		target = p_target
		act = p_act
		run = p_run


## `nearest(xs)` of pilotAim: the first of `xs` nearest `me` (null for none). `xs` holds SvProjection.Vec2s or Sacks.
static func _nearest(xs: Array, me: SvProjection.Vec2) -> Variant:
	var best: Variant = null
	for x: Variant in xs:
		if best == null or _dist(x.x, x.y, me.x, me.y) < _dist(best.x, best.y, me.x, me.y):
			best = x
	return best


## Autopilot: carrying, to the nearest post; a sack lying in the street, to it; a runner within
## `chase`, to where he will be PILOT_LEAD s on (`ahead`: his position then), barking when he is
## within reach; otherwise nothing (the errand's own business).
static func pilot_aim(s: SackRaceState, me: SvProjection.Vec2, posts: Array, ahead: Callable, chase: float,
		cfg: Dictionary) -> SackAim:
	if carried_sack(s) != null:
		var p: Variant = _nearest(posts, me)
		return SackAim.new(SvProjection.Vec2.new(p.x, p.y), false, false) if p != null else null
	var lying_list: Array = []
	for k: Sack in s.sacks:
		if k.where == "lying":
			lying_list.append(k)
	var lying: Variant = _nearest(lying_list, me)
	if lying != null:
		return SackAim.new(SvProjection.Vec2.new(lying.x, lying.y), false, true)
	var running_list: Array = []
	for k: Sack in s.sacks:
		if k.where == "running" and _dist(k.x, k.y, me.x, me.y) <= chase:
			running_list.append(k)
	var runner: Variant = _nearest(running_list, me)
	if runner == null:
		return null
	var r: Sack = runner
	return SackAim.new(ahead.call(r), _dist(r.x, r.y, me.x, me.y) <= float(cfg["BARK_RANGE"]) * 0.9, true)
