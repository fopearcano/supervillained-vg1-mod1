## Port of src/story/pilot/autopilot.ts
## Story autopilot for automated playtests (`npm run godot:playtest`, `--auto=1`).
##
## It plays through the same inputs a person uses: it presses confirm on dialogue, picks choices,
## steers the movement vector along a path (avoiding what guards can see, hostile animals and
## fire), and each mini-game supplies its own strategy. `skill` (0..1) adds human error: timing
## noise in rhythm games, slower tapping, late reactions to scrambled controls.
##
## Steps opt in with an optional `pilot(dt, ctx, pilot)` method (see Step).
##
## (The TS interfaces PilotPolicy and NavOptions are the inner classes `Autopilot.PilotPolicy` and
## `Autopilot.NavOptions` (their absent members are their defaults: a NavOptions made with no arguments is the TS's
## `{}`; `danger` an empty Callable for none, else (i: int, j: int) -> float; `seed` is `seed_value`, a Variant null for
## the TS's undefined: GDScript has a global `seed`); DEFAULT_POLICY is a static var. An Action is a String. The
## xorshift works on ints through JsMath (`shl`, `ushr`, `i32`, `u32`, `imul`: JS's 32-bit operators); the timers and
## the prompts seen are Dictionaries (insertion order, as the TS Maps); the path is an Array[int] of tile indices;
## `findPath`'s typed arrays are packed arrays (Float64Array, Int32Array, Uint8Array) and its `memo` closure is
## written out in the loop. `pickFor` and `pickIndex` take and give ints (a count and an index). Godot-only:
## `find_path`'s body is the static `find_path_on(map, ...)` (it reads nothing of the scene but its map), so a test
## gives a map alone. Renamed (GDScript names): `beginStep`, `pickFor`, `pickIndex`, `findPath` are `begin_step`,
## `pick_for`, `pick_index`, `find_path`; the private `rngState`, `timers`, `path`, `pathTarget`, `repathT`, `stuckT`,
## `stuckFrom`, `jitterT`, `jitter`, `seenAngle`, `angleChangedAt`, `clock`, `dt`, `seenPrompts`, `wantRun`, `stick`
## are `_rng_state`, `_timers`, `_path`, `_path_target`, `_repath_t`, `_stuck_t`, `_stuck_from`, `_jitter_t`,
## `_jitter`, `_seen_angle`, `_angle_changed_at`, `_clock`, `_dt`, `_seen_prompts`, `_want_run`, `_stick`.)
class_name Autopilot
extends RefCounted


## How the autopilot plays (the TS interface PilotPolicy).
class PilotPolicy extends RefCounted:
	## Which option to pick in a choice: first or last available, or random ('first' | 'last' | 'random').
	var choice: String = "first"
	## 0 = clumsy, 1 = perfect.
	var skill: float = 0.7
	## 7.8: call the oath in a lull (knight) or stand silent while Niketas calls it (alpha). ('knight' | 'alpha')
	var ending: String = "knight"
	## The TS `seed?`: a number, or null when absent.
	var seed_value: Variant = null

	func _init(p_choice: String = "first", p_skill: float = 0.7, p_ending: String = "knight",
			p_seed: Variant = null) -> void:
		choice = p_choice
		skill = p_skill
		ending = p_ending
		seed_value = p_seed


static var DEFAULT_POLICY: PilotPolicy = PilotPolicy.new("first", 0.7, "knight")


## Where and how to steer (the TS interface NavOptions; each member left as made is the TS's undefined).
class NavOptions extends RefCounted:
	var run: bool = false
	## Extra cost of entering a tile (INF = never): (i: int, j: int) -> float; empty for none.
	var danger: Callable = Callable()
	## Stop within this distance of the target.
	var arrive: float = 0.35
	## Current control rotation (scrambled controls), radians.
	var scramble: float = 0.0
	## Wait instead of stepping into a dangerous tile when standing on a safe one.
	var cautious: bool = false

	func _init(p_run: bool = false, p_danger: Callable = Callable(), p_arrive: float = 0.35, p_scramble: float = 0.0,
			p_cautious: bool = false) -> void:
		run = p_run
		danger = p_danger
		arrive = p_arrive
		scramble = p_scramble
		cautious = p_cautious


## [di, dj, cost] of the eight neighbours.
const DIRS: Array = [
	[1, 0, 1],
	[-1, 0, 1],
	[0, 1, 1],
	[0, -1, 1],
	[1, 1, 1.414],
	[1, -1, 1.414],
	[-1, 1, 1.414],
	[-1, -1, 1.414],
]

var _rng_state: int
var _timers: Dictionary[String, float] = {}
var _path: Array[int] = []
var _path_target: String = ""
var _repath_t: float = 0.0
var _stuck_t: float = 0.0
var _stuck_from: SvProjection.Vec2 = SvProjection.Vec2.new(0, 0)
var _jitter_t: float = 0.0
var _jitter: SvProjection.Vec2 = SvProjection.Vec2.new(0, 0)
var _seen_angle: float = 0.0
var _angle_changed_at: float = 0.0
var _clock: float = 0.0
## Length of the current logic step (set by begin_step).
var _dt: float = 1.0 / 60.0
## (readonly)
var policy: PilotPolicy


func _init(p_policy: PilotPolicy = null) -> void:
	policy = p_policy if p_policy != null else DEFAULT_POLICY
	# Spread small seeds (1, 2, 3...) over the whole state space, then warm up.
	var s: float = float(policy.seed_value) if policy.seed_value != null else 12345.0
	_rng_state = JsMath.u32(JsMath.imul(s + 0x9e3779b9, 2654435761) ^ 0x5bd1e995)
	if _rng_state == 0:
		_rng_state = 1
	for k: int in 8:
		random()


## Deterministic pseudo-random in [0, 1).
func random() -> float:
	var x: int = JsMath.i32(_rng_state)
	x = x ^ JsMath.shl(x, 13)
	x = x ^ JsMath.ushr(x, 17)
	x = x ^ JsMath.shl(x, 5)
	_rng_state = JsMath.u32(x)
	return _rng_state / 4294967296.0


## Gaussian noise (Box-Muller).
func gauss(sigma: float) -> float:
	var u: float = JsMath.max(1e-9, random())
	var v: float = random()
	return JsMath.sqrt(-2 * JsMath.log(u)) * JsMath.cos(2 * PI * v) * sigma


## Called by StoryScene before the current step updates.
func begin_step(dt: float, ctx: StoryScene) -> void:
	_clock += dt
	_dt = dt
	for k: String in _timers.keys():
		_timers[k] = _timers[k] - dt
	ctx.game.input.override = SvInput.Override.new(0, 0)


func press(ctx: StoryScene, action: String) -> void:
	ctx.game.input.trigger(action)


## Presses `action` at most once every `seconds` (per key).
func every(ctx: StoryScene, key: String, seconds: float, action: String) -> bool:
	if _timers.get(key, 0.0) > 0:
		return false
	_timers[key] = seconds
	press(ctx, action)
	return true


## True once every `seconds` (per key), without pressing anything.
func tick(key: String, seconds: float) -> bool:
	if _timers.get(key, 0.0) > 0:
		return false
	_timers[key] = seconds
	return true


func tap(ctx: StoryScene, x: float, y: float) -> void:
	ctx.game.input.push_tap(x, y)


var _seen_prompts: Dictionary[String, int] = {}


## Picks an option; a prompt seen again (a loop) gets the next option this time.
func pick_for(prompt: String, n: int) -> int:
	var seen: int = _seen_prompts.get(prompt, 0)
	_seen_prompts[prompt] = seen + 1
	return (pick_index(n) + seen) % maxi(1, n)


func pick_index(n: int) -> int:
	if n <= 1:
		return 0
	if policy.choice == "first":
		return 0
	if policy.choice == "last":
		return n - 1
	return floori(random() * n)


var _want_run: bool = false


## Grid-space intent → screen-space stick vector, with magnitude (and RUN held or not).
func _stick(ctx: StoryScene, dx: float, dy: float, mag: float, scramble: float) -> void:
	var sx: float = dx - dy
	var sy: float = (dx + dy) / 2
	var l: float = JsMath.hypot(sx, sy)
	if l < 1e-6:
		return
	sx = (sx / l) * mag
	sy = (sy / l) * mag
	# Scrambled controls rotate the stick by +angle; a person needs a moment to notice.
	if scramble != _seen_angle:
		_seen_angle = scramble
		_angle_changed_at = _clock
	var react: float = 0.5 + (1 - policy.skill) * 1.2
	var known: float = scramble if _clock - _angle_changed_at >= react else 0.0
	if known != 0.0 and not is_nan(known):
		var c: float = JsMath.cos(-known)
		var s: float = JsMath.sin(-known)
		var rx: float = sx * c - sy * s
		var ry: float = sx * s + sy * c
		sx = rx
		sy = ry
	ctx.game.input.override = SvInput.Override.new(sx, sy, _want_run)


## Steers Zampanò toward `target` along a path. Returns true when there.
func navigate(ctx: StoryScene, target: SvProjection.Vec2, o: NavOptions = null) -> bool:
	if o == null:
		o = NavOptions.new()
	var world: World = ctx.world
	if world == null:
		return false
	var map: GameMap = world.map
	var p: Zampano = ctx.player
	var arrive: float = o.arrive
	if JsMath.hypot(target.x - p.gx, target.y - p.gy) <= arrive:
		return true
	var mag: float = Config.STORY.PILOT.RUN_MAG if o.run else Config.STORY.PILOT.WALK_MAG
	# Running is RUN held (it only works while Zampanò has energy).
	_want_run = o.run
	# Stuck: wiggle for a moment.
	if _jitter_t > 0:
		_jitter_t -= _dt
		_stick(ctx, _jitter.x, _jitter.y, mag, o.scramble)
		return false
	_stuck_t += _dt
	if _stuck_t > Config.STORY.PILOT.STUCK_TIME:
		var moved: float = JsMath.hypot(p.gx - _stuck_from.x, p.gy - _stuck_from.y)
		_stuck_t = 0
		_stuck_from = SvProjection.Vec2.new(p.gx, p.gy)
		if moved < Config.STORY.PILOT.STUCK_DIST:
			var a: float = random() * PI * 2
			_jitter = SvProjection.Vec2.new(JsMath.cos(a), JsMath.sin(a))
			_jitter_t = Config.STORY.PILOT.JITTER_TIME
			_path = []
	var ti: int = floori(target.x)
	var tj: int = floori(target.y)
	var key: String = "%d,%d" % [ti, tj]
	_repath_t -= _dt
	if key != _path_target or _repath_t <= 0 or _path.is_empty():
		_path_target = key
		_repath_t = Config.STORY.PILOT.REPATH
		_path = find_path(ctx, floori(p.gx), floori(p.gy), ti, tj, o.danger)
	# Next waypoint: the first path tile whose center is not under us.
	var wp: SvProjection.Vec2 = target
	while not _path.is_empty():
		var k: int = _path[0]
		var i: int = k % map.width
		var j: int = int(float(k - i) / float(map.width))
		var c: SvProjection.Vec2 = SvProjection.Vec2.new(i + 0.5, j + 0.5)
		if JsMath.hypot(c.x - p.gx, c.y - p.gy) < 0.45 and _path.size() > 1:
			_path.pop_front()
			continue
		wp = target if _path.size() == 1 else c
		if o.cautious and o.danger.is_valid():
			var here: float = o.danger.call(floori(p.gx), floori(p.gy))
			var there: float = o.danger.call(i, j)
			if here < 1 and there >= 1:
				return false  # wait for the guard to look away
		break
	_stick(ctx, wp.x - p.gx, wp.y - p.gy, mag, o.scramble)
	return false


## Dijkstra over walkable tiles (8-connected, no corner cutting), cost 1 + danger.
func find_path(ctx: StoryScene, si: int, sj: int, ti: int, tj: int, danger: Callable = Callable()) -> Array[int]:
	return Autopilot.find_path_on(ctx.world.map, si, sj, ti, tj, danger)


## Godot-only: find_path's body on a map (see the header).
static func find_path_on(map: GameMap, si: int, sj: int, ti: int, tj: int, danger: Callable = Callable()) -> Array[int]:
	var width: int = map.width
	var n: int = width * map.height
	if not map.in_bounds(si, sj) or not map.in_bounds(ti, tj):
		return []
	var dist: PackedFloat64Array = PackedFloat64Array()
	dist.resize(n)
	dist.fill(INF)
	var prev: PackedInt32Array = PackedInt32Array()
	prev.resize(n)
	prev.fill(-1)
	var done: PackedByteArray = PackedByteArray()
	done.resize(n)
	var memo: PackedFloat64Array = PackedFloat64Array()
	memo.resize(n)
	memo.fill(NAN)
	var s: int = map.index(si, sj)
	var t: int = map.index(ti, tj)
	dist[s] = 0
	# Small maps (≤ 72×72): a simple O(n²)-worst array scan is fast enough, kept by a bucket list.
	var open: PackedInt32Array = PackedInt32Array([s])
	while open.size() > 0:
		var bi: int = 0
		for k: int in range(1, open.size()):
			if dist[open[k]] < dist[open[bi]]:
				bi = k
		var u: int = open[bi]
		open[bi] = open[open.size() - 1]
		open.resize(open.size() - 1)
		if done[u] != 0:
			continue
		done[u] = 1
		if u == t:
			break
		var ui: int = u % width
		var uj: int = int(float(u - ui) / float(width))
		for d: Array in DIRS:
			var di: int = d[0]
			var dj: int = d[1]
			var c: float = d[2]
			var a: int = ui + di
			var b: int = uj + dj
			if not map.is_walkable(a, b):
				continue
			if di != 0 and dj != 0 and (not map.is_walkable(ui + di, uj) or not map.is_walkable(ui, uj + dj)):
				continue
			# The TS's `cost(a, b)`: 0 with no danger, else danger(a, b) once per tile (memo).
			var extra: float = 0.0
			if danger.is_valid():
				var mk: int = map.index(a, b)
				if is_nan(memo[mk]):
					memo[mk] = danger.call(a, b)
				extra = memo[mk]
			if extra == INF and map.index(a, b) != t:
				continue
			var v: int = map.index(a, b)
			var nd: float = dist[u] + c + (0.0 if extra == INF else extra)
			if nd < dist[v]:
				dist[v] = nd
				prev[v] = u
				open.push_back(v)
	if prev[t] == -1 and s != t:
		return [t]
	var out: Array[int] = []
	var k: int = t
	while k != -1 and k != s:
		out.push_back(k)
		k = prev[k]
	out.reverse()
	return out
