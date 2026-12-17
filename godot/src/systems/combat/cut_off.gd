## Port of src/systems/combat/cutOff.ts
## Jack's cut-off, pure (tests/cutOff.test.ts): a foe marked `cutOff` in a story fight
## (story/walk/combat.ts) does not only close in and swing. Between CUT_OFF.MIN and MAX tiles
## from Zampanò he stops, a lane fills on the ground from his feet across the place where they
## would meet if Zampanò kept going, and he dashes down it: Jack blocking the gate (1.2), "NOT THIS WAY, SIGNOR!" (1.3), in arms.
## Out of the lane he misses and stands winded (an opening); in it, one blow per run unless the
## shield faces him (the run breaks on it). A bark or a blow during the run-up stops it.
## Numbers in COMBAT.CUT_OFF (config/combat.ts).
##
## (The TS module's functions are the static functions of `CutOff`; its `Point` is an `SvProjection.Vec2` (every point
## a function returns is a new one, as the TS's fresh objects), its interfaces the inner classes `Lane`, `Rush`,
## `RushInput` and `LaneDir` (laneDir's `{ x, y, length }`); a RushPhase and a RushEvent are Strings with the TS text;
## RushInput's `lane` is a Callable taking nothing and returning a Lane or null.)
class_name CutOff
extends RefCounted

## COMBAT.CUT_OFF (the TS functions' `const C`).
const C := Config.COMBAT.CUT_OFF

## The straight run: from where he stood to where it ends.
class Lane extends RefCounted:
	var from: SvProjection.Vec2
	var to: SvProjection.Vec2

	func _init(p_from: SvProjection.Vec2, p_to: SvProjection.Vec2) -> void:
		from = p_from
		to = p_to

## A foe's cut-off (the TS interface Rush).
class Rush extends RefCounted:
	## A RushPhase: "ready", "windup", "run" or "winded".
	var phase: String = "ready"
	## Seconds left: before the next run-up may start (ready), of the run-up, of the run, of being winded.
	var t: float = 0.0
	## The lane of the run-up and the run (set when a run-up starts).
	var lane: Lane = null
	## This run has reached him (one blow, or one block, per run).
	var landed: bool = false
	## Seconds this run has gone.
	var ran: float = 0.0

## What stepRush reads of the scene (the TS interface RushInput).
class RushInput extends RefCounted:
	var dt: float = 0.0
	## Tiles from Zampanò.
	var dist: float = 0.0
	## He is fighting (Zampanò within his chase radius and leash), not going home.
	var engaged: bool = false
	## The lane he would take now; asked only when a run-up may start (a Callable returning a Lane or null).
	var lane: Callable = Callable()
	## Tiles he moved in his last step (a run that makes no way has hit something).
	var moved: float = 0.0
	## He reached the lane's end.
	var arrived: bool = false

## laneDir's result: the lane's unit direction and its length.
class LaneDir extends RefCounted:
	var x: float
	var y: float
	var length: float

	func _init(p_x: float, p_y: float, p_length: float) -> void:
		x = p_x
		y = p_y
		length = p_length

static func new_rush() -> Rush:
	var r: Rush = Rush.new()
	r.phase = "ready"
	r.t = C.FIRST
	r.lane = Lane.new(SvProjection.Vec2.new(0.0, 0.0), SvProjection.Vec2.new(0.0, 0.0))
	r.landed = false
	r.ran = 0.0
	return r

## Solid dry ground, a body of radius r clear of walls, props and water (actors go in straight lines).
static func clear_at(map: GameMap, x: float, y: float, r: float) -> bool:
	var i: int = floori(x)
	var j: int = floori(y)
	return map.is_walkable(i, j) and map.ground_at(i, j) != Tiles.Ground.WATER and not map.circle_blocked(x, y, r)

## Can a body of radius BODY go straight from `a` to `b` (clear every LANE_STEP and at `b`)?
static func clear_way(map: GameMap, a: SvProjection.Vec2, b: SvProjection.Vec2) -> bool:
	var d: float = JsMath.hypot(b.x - a.x, b.y - a.y)
	var s: float = C.LANE_STEP
	while s < d:
		if not clear_at(map, a.x + ((b.x - a.x) * s) / d, a.y + ((b.y - a.y) * s) / d, C.BODY):
			return false
		s += C.LANE_STEP
	return clear_at(map, b.x, b.y, C.BODY)

## The lane from `from` through `aim`, on past it by OVERSHOOT, cut short where the ground stops
## being clear for his body. Null unless it reaches CONTACT past the aim (he could not get there).
static func lane_through(map: GameMap, from: SvProjection.Vec2, aim: SvProjection.Vec2) -> Lane:
	var dx: float = aim.x - from.x
	var dy: float = aim.y - from.y
	var d: float = JsMath.hypot(dx, dy)
	if d < 1e-3:
		return null
	var ux: float = dx / d
	var uy: float = dy / d
	var full: float = d + C.OVERSHOOT
	var clear: float = 0.0
	var s: float = C.LANE_STEP
	while s <= full + 1e-9:
		if not clear_at(map, from.x + ux * s, from.y + uy * s, C.BODY):
			break
		clear = s
		s += C.LANE_STEP
	if clear < d + C.CONTACT:
		return null
	return Lane.new(SvProjection.Vec2.new(from.x, from.y), SvProjection.Vec2.new(from.x + ux * clear, from.y + uy * clear))

## Where he cuts across: through the place where Zampanò (at `p`, heading at `vel` tiles/s: his
## own way, not a knockback), going on as he goes, would be when the run reaches him: the run-up,
## then the run to that place (worked out twice, each time from the last guess), at most LEAD tiles
## ahead of him and never past the line across Jack's feet (beyond it the lane would point away
## from Zampanò). Straight at him if he stands still, if his way passes within HEAD_ON of Jack (he
## is coming for him: a charge), or if the way ahead is blocked. Null if neither lane is clear.
## The charge reads a Zampanò who comes on as one who means to stop and fight: one who walks right
## past Jack's shoulder instead gets by (the run goes where he was), a trade the game takes over
## a lane drawn behind Jack's back at every Zampanò who stops in front of him.
static func cut_off_lane(map: GameMap, from: SvProjection.Vec2, p: SvProjection.Vec2, vel: SvProjection.Vec2) -> Lane:
	var speed: float = JsMath.hypot(vel.x, vel.y)
	if speed > 1e-3:
		var ux: float = vel.x / speed
		var uy: float = vel.y / speed
		var jx: float = from.x - p.x
		var jy: float = from.y - p.y
		# Along his way to the point nearest Jack (> 0: still ahead of him), and how near that is.
		var closest: float = jx * ux + jy * uy
		var passes: float = absf(jx * uy - jy * ux)
		if not (closest > 0 and passes < C.HEAD_ON):
			# Past the line across Jack's feet the lane would turn its back on him: no farther.
			var cap: float = JsMath.min(C.LEAD, (jx * jx + jy * jy) / closest) if closest > 0 else C.LEAD
			var t: float = C.WINDUP
			var aim: SvProjection.Vec2 = p
			for _k: int in 2:
				var lead: float = JsMath.min(cap, speed * t)
				aim = SvProjection.Vec2.new(p.x + ux * lead, p.y + uy * lead)
				t = C.WINDUP + JsMath.hypot(aim.x - from.x, aim.y - from.y) / C.SPEED
			if JsMath.hypot(aim.x - from.x, aim.y - from.y) >= C.CONTACT:
				var lane: Lane = lane_through(map, from, aim)
				if lane != null:
					return lane
	return lane_through(map, from, p)

## Distance from p to the segment a-b.
static func dist_to_segment(p: SvProjection.Vec2, a: SvProjection.Vec2, b: SvProjection.Vec2) -> float:
	var dx: float = b.x - a.x
	var dy: float = b.y - a.y
	var l2: float = dx * dx + dy * dy
	var t: float = JsMath.max(0.0, JsMath.min(1.0, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l2)) if l2 > 1e-9 else 0.0
	return JsMath.hypot(p.x - (a.x + dx * t), p.y - (a.y + dy * t))

## The lane's unit direction and its length.
static func lane_dir(l: Lane) -> LaneDir:
	var dx: float = l.to.x - l.from.x
	var dy: float = l.to.y - l.from.y
	var length: float = JsMath.hypot(dx, dy)
	return LaneDir.new(dx / length, dy / length, length) if length > 1e-9 else LaneDir.new(0.0, 0.0, 0.0)

## Which side of the lane the grid point (gx, gy) is on, as a unit vector across it (the way a run
## that reaches him shoves him, and the way out of it). Exactly on the line: the lane's left.
## Grid numbers, not a point: an Entity's own x and y are its place on screen.
static func lane_side(l: Lane, gx: float, gy: float) -> SvProjection.Vec2:
	var u: LaneDir = lane_dir(l)
	var nx: float = -u.y
	var ny: float = u.x
	var s: float = (gx - l.from.x) * nx + (gy - l.from.y) * ny
	return SvProjection.Vec2.new(-nx, -ny) if s < 0 else SvProjection.Vec2.new(nx, ny)

## One step of the cut-off. In 'ready' the foe's own swing (stepFoe) runs first and ticks its
## timers; this only counts down to the next run-up, never over a swing or a stagger. In the
## other phases the swing waits and this ticks the foe's timers itself.
## A RushEvent: 'windup': a run-up starts (r.lane is set); 'run': he dashes; 'missed': a run that never reached
## him (he stands winded); 'done': a run that did (he turns back to the fight); 'recovered': no
## longer winded; 'cancel': staggered (a bark, a blow, the shield) during the run-up or the run; else 'none'.
static func step_rush(r: Rush, f: CombatRules.Foe, s: RushInput) -> String:
	if f.routed:
		return "none"
	if r.phase == "ready":
		r.t = JsMath.max(0.0, r.t - s.dt)
		if r.t > 0 or f.stun > 0 or f.windup > 0 or not s.engaged:
			return "none"
		if s.dist < C.MIN or s.dist > C.MAX:
			return "none"
		var lane: Lane = s.lane.call()
		if lane == null:
			r.t = C.RETRY
			return "none"
		r.phase = "windup"
		r.t = C.WINDUP
		r.lane = lane
		r.landed = false
		r.ran = 0.0
		return "windup"
	f.cooldown = JsMath.max(0.0, f.cooldown - s.dt)
	if r.phase == "winded":
		f.stun = JsMath.max(0.0, f.stun - s.dt)
		r.t -= s.dt
		if r.t > 0:
			return "none"
		r.phase = "ready"
		r.t = C.COOLDOWN
		return "recovered"
	if f.stun > 0:
		r.phase = "ready"
		r.t = C.COOLDOWN
		return "cancel"
	r.t -= s.dt
	if r.phase == "windup":
		if r.t > 0:
			return "none"
		r.phase = "run"
		r.ran = 0.0
		r.t = lane_dir(r.lane).length / C.SPEED + C.RUN_SLACK
		return "run"
	# The run: on until the lane's end, a wall (a step that makes no way), or out of time.
	r.ran += s.dt
	var stalled: bool = r.ran > C.STALL_GRACE and s.moved < C.STALL * C.SPEED * s.dt
	if not s.arrived and not stalled and r.t > 0:
		return "none"
	if r.landed:
		r.phase = "ready"
		r.t = C.COOLDOWN
		return "done"
	r.phase = "winded"
	r.t = C.WINDED
	return "missed"

## During the run, within CONTACT of him and not behind the runner's back (`ahead`: Zampanò's
## distance in front of the runner along the lane, negative behind; more than BODY behind is out
## of the drawn lane): true once per run (the caller blocks it or takes the blow).
static func rush_contact(r: Rush, dist: float, ahead: float) -> bool:
	if r.phase != "run" or r.landed or dist > C.CONTACT or ahead < -C.BODY:
		return false
	r.landed = true
	return true

## Is the grid point (gx, gy) in the lane of a run-up or a run, where it can still reach him: within
## CONTACT + margin of the stretch from the runner (at `runner`) to the lane's end, and not more than
## BODY behind the runner's back (the stretch he has run, and the ground behind him, are no threat).
static func in_lane(r: Rush, gx: float, gy: float, runner: SvProjection.Vec2, margin: float = 0.0) -> bool:
	if r.phase != "windup" and r.phase != "run":
		return false
	var u: LaneDir = lane_dir(r.lane)
	if (gx - runner.x) * u.x + (gy - runner.y) * u.y < -C.BODY:
		return false
	return dist_to_segment(SvProjection.Vec2.new(gx, gy), runner, r.lane.to) <= C.CONTACT + margin

## Seconds before a run-up or a run reaches the grid point (gx, gy) in its lane (the rest of the
## run-up, then the way from the runner at SPEED to within CONTACT of it).
static func rush_due(r: Rush, gx: float, gy: float, runner: SvProjection.Vec2) -> float:
	var u: LaneDir = lane_dir(r.lane)
	var along: float = (gx - runner.x) * u.x + (gy - runner.y) * u.y
	return (JsMath.max(0.0, r.t) if r.phase == "windup" else 0.0) + JsMath.max(0.0, along - C.CONTACT) / C.SPEED
