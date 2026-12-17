## Port of src/systems/story/follow.ts
## Following someone past a guard, pure (content/campaign/chapters/helpers.gd `followLeader`: 3.4's
## bread seller past the guard's beat to the council awning). Three rules:
## - the checkpoints: one every `every` tiles of the leader's path, slid to where no guard's beat
##   overlooks the leader or the dog put back behind him (`behind` tiles back along the path), and
##   one at the edge of every stretch a beat overlooks. A catch puts them back at the last one the
##   leader passed, not at the start;
## - the gates: before a stretch of the path a guard's beat overlooks (within his sight range plus a
##   margin of any point of it), the leader waits at its edge;
## - and goes on across it, to a step past its end (`hurry`: at the crossing's pace), only with the
##   dog close behind him and every guard who overlooks it having just turned his back on it (at
##   most `fresh` s ago, so the crossing has the whole of his turned back), or once the dog has
##   stood close `maxWait` s, whatever the guards do (a guard who never turns cannot hold him for
##   ever; a dog hanging back further does not use that wait up, `atGate`).
## Points are grid tiles; the watchers, their beats and facings are given (the glue reads actors).
##
## (A module with no class: `class_name Follow`, its functions static. The TS `Pt` is an `SvProjection.Vec2`, `Box` a
## `Depth.Rect`; the interfaces Watcher, FollowWaypoint, FollowPlanOptions and Turn are inner classes of the same names,
## a waypoint's `gate` ({ stretch, watchers }) the inner class `Follow.Gate`, atGate's `{ go, waited }` the inner class
## `Follow.AtGate`. Renamed (GDScript names): `screenOverlap`, `distToBeat`, `overlookedBy`, `pathLengths`,
## `pointAlong`, `planFollow`, `backTurned`, `nextTurn`, `gateOpen`, `atGate`, `lastCheckpoint` are `screen_overlap`,
## `dist_to_beat`, `overlooked_by`, `path_lengths`, `point_along`, `plan_follow`, `back_turned`, `next_turn`,
## `gate_open`, `at_gate`, `last_checkpoint`; members `awayFor` and `maxWait` are `away_for` and `max_wait`. Indices
## (a waypoint's `src`, a gate's and overlookedBy's watchers, lastCheckpoint's result and `reached`) are ints: they
## index arrays and are written into text (`${wp.src + 1}`, `${k}:${i}`) where a float would read "1.0"; a waypoint's
## `src` is an int or null. A watcher's `beat` is an `Array[SvProjection.Vec2]`. `fits` absent is an empty Callable.
## `nextTurn`'s `prev` undefined is null.)
class_name Follow
extends RefCounted


## Whether a figure of `box` standing at `p` and one of `other` at `q` cover each other on screen
## by `share` of the first's box or more, whichever is drawn in front: the dog or the leader put
## back is never drawn against a guard standing at a point of his beat.
static func screen_overlap(p: SvProjection.Vec2, box: Depth.Rect, q: SvProjection.Vec2, other: Depth.Rect,
		share: float) -> bool:
	var a: SvProjection.Vec2 = SvProjection.grid_to_screen(p.x, p.y)
	var b: SvProjection.Vec2 = SvProjection.grid_to_screen(q.x, q.y)
	var w: float = (JsMath.min(a.x + box.x + box.w, b.x + other.x + other.w)
		- JsMath.max(a.x + box.x, b.x + other.x))
	var h: float = (JsMath.min(a.y + box.y + box.h, b.y + other.y + other.h)
		- JsMath.max(a.y + box.y, b.y + other.y))
	return w > 0 and h > 0 and w * h >= share * box.w * box.h


## Someone who watches the way: the points his beat runs through (one: he stands) and how far he sees, margin included.
class Watcher extends RefCounted:
	var beat: Array[SvProjection.Vec2]
	var reach: float

	func _init(p_beat: Array[SvProjection.Vec2] = [], p_reach: float = 0.0) -> void:
		beat = p_beat
		reach = p_reach


## Distance from `p` to a polyline (a single point: to that point).
static func dist_to_beat(p: SvProjection.Vec2, beat: Array[SvProjection.Vec2]) -> float:
	if beat.size() == 1:
		return JsMath.hypot(p.x - beat[0].x, p.y - beat[0].y)
	var best: float = INF
	for k: int in range(1, beat.size()):
		var a: SvProjection.Vec2 = beat[k - 1]
		var b: SvProjection.Vec2 = beat[k]
		var dx: float = b.x - a.x
		var dy: float = b.y - a.y
		var l2: float = dx * dx + dy * dy
		var t: float = JsMath.max(0.0, JsMath.min(1.0, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l2)) if l2 > 0 else 0.0
		best = JsMath.min(best, JsMath.hypot(p.x - (a.x + dx * t), p.y - (a.y + dy * t)))
	return best


## The watchers whose beat overlooks `p` (indices into `watchers`).
static func overlooked_by(p: SvProjection.Vec2, watchers: Array[Watcher]) -> Array[int]:
	var out: Array[int] = []
	for k: int in watchers.size():
		var w: Watcher = watchers[k]
		if Follow.dist_to_beat(p, w.beat) <= w.reach:
			out.push_back(k)
	return out


## Cumulative lengths of a polyline: `lengths[k]` is the way from its first point to point k.
static func path_lengths(path: Array[SvProjection.Vec2]) -> Array[float]:
	var out: Array[float] = [0.0]
	for k: int in range(1, path.size()):
		out.push_back(out[k - 1] + JsMath.hypot(path[k].x - path[k - 1].x, path[k].y - path[k - 1].y))
	return out


## The point `s` tiles along a polyline (clamped to its ends).
static func point_along(path: Array[SvProjection.Vec2], lengths: Array[float], s: float) -> SvProjection.Vec2:
	if s <= 0 or path.size() == 1:
		return SvProjection.Vec2.new(path[0].x, path[0].y)
	for k: int in range(1, path.size()):
		if s > lengths[k] and k < path.size() - 1:
			continue
		var a: SvProjection.Vec2 = path[k - 1]
		var b: SvProjection.Vec2 = path[k]
		var l: float = lengths[k] - lengths[k - 1]
		var t: float = JsMath.min(1.0, (s - lengths[k - 1]) / l) if l > 0 else 1.0
		return SvProjection.Vec2.new(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)
	var last: SvProjection.Vec2 = path[path.size() - 1]
	return SvProjection.Vec2.new(last.x, last.y)


## A gate: the stretch just after it that a beat overlooks (its points) and who overlooks it.
class Gate extends RefCounted:
	var stretch: Array[SvProjection.Vec2]
	var watchers: Array[int]

	func _init(p_stretch: Array[SvProjection.Vec2] = [], p_watchers: Array[int] = []) -> void:
		stretch = p_stretch
		watchers = p_watchers


## One point the leader walks to: a point of his path, a checkpoint or a gate the plan put on it.
class FollowWaypoint extends RefCounted:
	var at: SvProjection.Vec2
	## Tiles along the path from where the leader starts.
	var along: float
	## Its index in the path given (without the start), an int; null: a point the plan put in.
	var src: Variant
	## Where the dog is put back, a catch after the leader passed it (null: not a checkpoint).
	var back: SvProjection.Vec2
	## A gate: the stretch just after it that a beat overlooks (its points) and who overlooks it.
	var gate: Gate
	## The end of a stretch a beat overlooks: the leader walks to it from the gate at the crossing's pace.
	var hurry: bool

	func _init(p_at: SvProjection.Vec2, p_along: float, p_src: Variant, p_back: SvProjection.Vec2, p_gate: Gate,
			p_hurry: bool) -> void:
		at = p_at
		along = p_along
		src = p_src
		back = p_back
		gate = p_gate
		hurry = p_hurry


class FollowPlanOptions extends RefCounted:
	## A checkpoint every this many tiles of the path (0: none).
	var every: float
	## The dog is put back this far behind a checkpoint, along the path.
	var behind: float
	## The path is tried every this many tiles.
	var step: float
	var watchers: Array[Watcher]
	## Gates before the stretches a beat overlooks.
	var gates: bool
	## Where the leader, or the dog, may be put (room enough, not hidden): none given (an empty Callable), everywhere.
	## Called with (p: SvProjection.Vec2, who: String, "leader" or "dog") and returns a bool.
	var fits: Callable

	func _init(p_every: float = 0.0, p_behind: float = 0.0, p_step: float = 0.0, p_watchers: Array[Watcher] = [],
			p_gates: bool = false, p_fits: Callable = Callable()) -> void:
		every = p_every
		behind = p_behind
		step = p_step
		watchers = p_watchers
		gates = p_gates
		fits = p_fits


## The closures of planFollow (`at`, `backK`, `safe`, `checkpoint`, `near`) over its locals.
class _Plan extends RefCounted:
	var path: Array[SvProjection.Vec2]
	var lengths: Array[float]
	var o: FollowPlanOptions
	var watched: Array = []
	var taken: Array[int] = []
	var gap: int = 0

	func _init(p_path: Array[SvProjection.Vec2], p_lengths: Array[float], p_o: FollowPlanOptions) -> void:
		path = p_path
		lengths = p_lengths
		o = p_o

	func at(k: int) -> SvProjection.Vec2:
		return Follow.point_along(path, lengths, k * o.step)

	func back_k(k: int) -> int:
		return maxi(0, k - int(JsMath.round(o.behind / o.step)))

	## A checkpoint can be at sample k: no beat overlooks the leader there, the dog behind him or the
	## way between, and both fit where they are put.
	func safe(k: int) -> bool:
		for j: int in range(back_k(k), k + 1):
			if (watched[j] as Array).size() > 0:
				return false
		return ((bool(o.fits.call(at(k), "leader")) if o.fits.is_valid() else true)
			and (bool(o.fits.call(at(back_k(k)), "dog")) if o.fits.is_valid() else true))

	func checkpoint(k: int, gate: Gate) -> FollowWaypoint:
		return FollowWaypoint.new(at(k), k * o.step, null, at(back_k(k)), gate, false)

	func near(k: int) -> bool:
		for t: int in taken:
			if absi(t - k) < gap:
				return true
		return false


## The leader's waypoints: `path[0]` is where he starts (not a waypoint), the others his path's
## points in order (`src` k - 1), with the checkpoints and gates of the options put in at their
## place along it. With neither checkpoints nor gates, the path's own points alone, unchanged.
static func plan_follow(path: Array[SvProjection.Vec2], o: FollowPlanOptions) -> Array[FollowWaypoint]:
	var lengths: Array[float] = Follow.path_lengths(path)
	var total: float = lengths[lengths.size() - 1]
	var own: Array[FollowWaypoint] = []
	for k: int in range(0, path.size() - 1):
		var at: SvProjection.Vec2 = path[k + 1]
		own.push_back(FollowWaypoint.new(SvProjection.Vec2.new(at.x, at.y), lengths[k + 1], k, null, null, false))
	if o.every <= 0 and not o.gates:
		return own
	var n: int = floori(total / o.step)
	var pl: _Plan = _Plan.new(path, lengths, o)
	var watched: Array = []
	for k: int in n + 1:
		watched.push_back(Follow.overlooked_by(pl.at(k), o.watchers))
	pl.watched = watched
	var extra: Array[FollowWaypoint] = []
	# Samples taken by the start, a gate or a checkpoint: no checkpoint within half the spacing of one.
	var taken: Array[int] = [0]
	pl.taken = taken
	var gap: int = maxi(1, int(JsMath.round(o.every / 2 / o.step)))
	pl.gap = gap
	# A gate at the edge of every overlooked stretch the leader walks into from free ground, and its
	# end, a step past the stretch, that he hurries to from it.
	if o.gates:
		for k: int in range(1, n + 1):
			if (watched[k] as Array).size() == 0 or (watched[k - 1] as Array).size() > 0:
				continue
			var end: int = k
			while end + 1 <= n and (watched[end + 1] as Array).size() > 0:
				end += 1
			var seen: Dictionary[int, bool] = {}
			for j: int in range(k, end + 1):
				for i: int in (watched[j] as Array):
					seen[i] = true
			var who: Array[int] = []
			who.assign(seen.keys())
			StableSort.sort(who, func(a: int, b: int) -> float: return float(a - b))
			var stretch: Array[SvProjection.Vec2] = []
			for j: int in end - k + 1:
				stretch.push_back(pl.at(k + j))
			var edge: int = k - 1
			while edge > 0 and not pl.safe(edge):
				edge -= 1
			if edge > 0:
				extra.push_back(pl.checkpoint(edge, Gate.new(stretch, who)))
				taken.push_back(edge)
				var out: int = mini(n, end + 1)
				extra.push_back(FollowWaypoint.new(pl.at(out), out * o.step, null, null, null, true))
	# The checkpoints every `every` tiles, slid back (else forward, less than the spacing) to a safe place.
	if o.every > 0:
		var each: int = int(JsMath.round(o.every / o.step))
		var c: int = each
		while c <= n - gap:
			var pick: int = -1
			var k: int = c
			while k > 0 and pick < 0:
				if not pl.near(k) and pl.safe(k):
					pick = k
				k -= 1
			k = c + 1
			while k <= mini(n - gap, c + each - 1) and pick < 0:
				if not pl.near(k) and pl.safe(k):
					pick = k
				k += 1
			if pick < 0 or pl.near(pick):
				c += each
				continue
			extra.push_back(pl.checkpoint(pick, null))
			taken.push_back(pick)
			c += each
	# In order along the path; a point the plan put in comes before a path point at the same place.
	var all: Array[FollowWaypoint] = []
	all.append_array(own)
	all.append_array(extra)
	StableSort.sort(all, func(a: FollowWaypoint, b: FollowWaypoint) -> float: return Follow._by_along(a, b))
	return all


## planFollow's comparator: `a.along - b.along || (a.src === null ? -1 : 0) - (b.src === null ? -1 : 0)`.
static func _by_along(a: FollowWaypoint, b: FollowWaypoint) -> float:
	var d: float = a.along - b.along
	if d != 0.0 and not is_nan(d):
		return d
	return (-1.0 if a.src == null else 0.0) - (-1.0 if b.src == null else 0.0)


## Whether a watcher has his back to a stretch: every point of it behind him or beyond his reach.
static func back_turned(at: SvProjection.Vec2, facing: SvProjection.Vec2, stretch: Array[SvProjection.Vec2],
		reach: float) -> bool:
	for q: SvProjection.Vec2 in stretch:
		var dx: float = q.x - at.x
		var dy: float = q.y - at.y
		if not (JsMath.hypot(dx, dy) > reach or dx * facing.x + dy * facing.y <= 0):
			return false
	return true


## A watcher's back, as the leader saw it: turned or not, and since when (INF: never seen turning).
class Turn extends RefCounted:
	var away: bool
	var away_for: float

	func _init(p_away: bool = false, p_away_for: float = 0.0) -> void:
		away = p_away
		away_for = p_away_for


## The turn after `dt` s more (`away`: his back is turned now).
static func next_turn(prev: Turn, away: bool, dt: float) -> Turn:
	if prev == null:
		return Turn.new(away, INF)
	if not away:
		return Turn.new(false, 0.0)
	return Turn.new(true, prev.away_for + dt if prev.away else 0.0)


## Whether the leader, waiting `waited` s at a gate, goes on across it: every watcher of the
## stretch has his back turned, the last of them at most `fresh` s ago; or he has waited `max_wait` s.
static func gate_open(turns: Array[Turn], waited: float, fresh: float, max_wait: float) -> bool:
	if waited >= max_wait:
		return true
	for t: Turn in turns:
		if not (t.away and t.away_for <= fresh):
			return false
	return true


## atGate's result: whether he goes on now, and the seconds waited.
class AtGate extends RefCounted:
	var go: bool
	var waited: float

	func _init(p_go: bool = false, p_waited: float = 0.0) -> void:
		go = p_go
		waited = p_waited


## The leader at a gate, `dt` s on: whether he goes on now, and the seconds he has waited there with
## the dog close behind him (`close`). He goes only with the dog close, when `gate_open` says so. The
## longest wait counts only the time the dog has stood close since he last came: a dog hanging back
## further starts it again, else a wait used up while he hung back would send the leader across the
## moment he came, whatever the guard was doing.
static func at_gate(waited: float, turns: Array[Turn], close: bool, dt: float, fresh: float,
		max_wait: float) -> AtGate:
	if not close:
		return AtGate.new(false, 0.0)
	if Follow.gate_open(turns, waited, fresh, max_wait):
		return AtGate.new(true, waited)
	return AtGate.new(false, waited + dt)


## The last checkpoint the leader has passed (index into the waypoints, -1: none), `reached`
## waypoints reached so far: the one he stands at counts (a gate he waits at, announced as he
## reached it, is where a catch puts him back).
static func last_checkpoint(waypoints: Array[FollowWaypoint], reached: int) -> int:
	var k: int = mini(reached, waypoints.size()) - 1
	while k >= 0:
		if waypoints[k].back != null:
			return k
		k -= 1
	return -1
