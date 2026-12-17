## Port of src/systems/combat/toll.ts
## Bagnaskiz's toll, pure (tests/toll.test.ts): a foe marked `toll` in a story fight
## (story/walk/combat.ts; the dream errands 2.2, 3.2, 5.2, 6.1, 7.9) breaks off a few tiles from
## Zampanò ("SIGNOR VILLANO. YOU KNOW THE TOLL."), trots to a store near him and puts his paw over
## it: the 1.3 bowl's toll, as a fight move. A bark or a blow before the take is over, a shove off
## his spot or that store taken first stops it; otherwise the store is gone, not counted. He takes
## only spare stores (more than KEEP over the quota) and at most TAKES per walk, so the quota is
## always within reach. Numbers in COMBAT.TOLL (config/combat.ts). Grid numbers (and the view's
## screen px in `storesInView`), no randomness.
##
## (The TS module's functions are the static functions of `Toll`; its `Point` is an `SvProjection.Vec2` (every point it
## sets or returns is a new one, as the TS's fresh objects; storesInView keeps the caller's own, as the TS's filter),
## its interfaces the inner classes `TollState` (the TS interface Toll: the class owns that name), `TollInput` and
## `ViewRect` (a `Depth.Rect`: storesInView takes any, as Camera.view_rect gives), and tollTarget's `{ target, stand }`
## the inner class `TollTarget`; a TollPhase, a TollStore and a TollEvent are Strings with the TS text; TollInput's
## `pick` is a Callable taking nothing and returning a TollTarget or null.)
class_name Toll
extends RefCounted

## COMBAT.TOLL (the TS functions' `const T`).
const T := Config.COMBAT.TOLL

## A foe's toll (the TS interface Toll).
class TollState extends RefCounted:
	## A TollPhase: "ready", "go" or "take".
	var phase: String = "ready"
	## Seconds left: before the next toll may start (ready), of the trot (go), of the take.
	var t: float = 0.0
	## The store he goes for, and where he stands over it (set when a toll starts).
	var target: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
	var stand: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
	## Where his feet were as the take began: the trot ends up to 0.15 tiles short of the stand (the
	## goto's tolerance), so a shove (SPOT_SLACK) is measured from here, not from the stand.
	var at: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)

## tollTarget's result: the store he goes for, and where he stands over it.
class TollTarget extends RefCounted:
	var target: SvProjection.Vec2
	var stand: SvProjection.Vec2

	func _init(p_target: SvProjection.Vec2, p_stand: SvProjection.Vec2) -> void:
		target = p_target
		stand = p_stand

static func new_toll() -> TollState:
	var k: TollState = TollState.new()
	k.phase = "ready"
	k.t = T.FIRST
	k.target = SvProjection.Vec2.new(0.0, 0.0)
	k.stand = SvProjection.Vec2.new(0.0, 0.0)
	k.at = SvProjection.Vec2.new(0.0, 0.0)
	return k

## Stores over the quota still to find (`remaining` lying, `need` to find, `collected` found): 0 once it is met, or
## with no quota.
static func spare_for(remaining: float, need: float, collected: float) -> float:
	return remaining - (need - collected) if need > 0 and collected < need else 0.0

## He may take one more: more than KEEP spare stores, and fewer than TAKES taken this walk.
static func toll_allowed(spare: float, taken: float) -> bool:
	return spare > T.KEEP and taken < T.TAKES

## Screen-up in grid space (sx = (gx - gy) * 16, sy = (gx + gy) * 8): the way (-1, -1).
static var UP: float = JsMath.atan2(-1.0, -1.0)

## The store he goes for: within REACH of his feet (`from`), between TARGET_MIN and SEEN from
## Zampanò (`p`: not one he is about to take, and on screen), the nearest Zampanò first (a stable
## sort: ties keep the walk's order). He stands STAND tiles from it, behind it (the store drawn in
## front of his paws), the bearings TURNS tried in turn; the stand must be clear for his body
## (CUT_OFF.BODY) and on a straight way from his feet. Null: none. The walk passes only the stores
## in the view (`storesInView`).
static func toll_target(map: GameMap, from: SvProjection.Vec2, p: SvProjection.Vec2,
		stores: Array[SvProjection.Vec2]) -> TollTarget:
	# (The filter's and the sort's callbacks as values: a lambda going on to the next line inside call arguments does
	# not parse.)
	var kept: Callable = func(s: SvProjection.Vec2) -> bool:
		var dp: float = JsMath.hypot(s.x - p.x, s.y - p.y)
		return JsMath.hypot(s.x - from.x, s.y - from.y) <= T.REACH and dp >= T.TARGET_MIN and dp <= T.SEEN
	var nearer: Callable = func(a: SvProjection.Vec2, b: SvProjection.Vec2) -> float: \
			return JsMath.hypot(a.x - p.x, a.y - p.y) - JsMath.hypot(b.x - p.x, b.y - p.y)
	var near: Array = StableSort.sort(stores.filter(kept), nearer)
	for target: SvProjection.Vec2 in near:
		for turn: float in T.TURNS:
			var a: float = UP + turn
			var stand: SvProjection.Vec2 = SvProjection.Vec2.new(target.x + JsMath.cos(a) * T.STAND,
				target.y + JsMath.sin(a) * T.STAND)
			if not CutOff.clear_at(map, stand.x, stand.y, Config.COMBAT.CUT_OFF.BODY):
				continue
			if not CutOff.clear_way(map, from, stand):
				continue
			return TollTarget.new(SvProjection.Vec2.new(target.x, target.y), stand)
	return null

## A rectangle in world screen px (the camera's view: Camera.viewRect): a Depth.Rect, as Camera.view_rect gives
## (storesInView takes any Depth.Rect).
class ViewRect extends Depth.Rect:
	pass

## The stores whose point on screen (the flat world's: the curved world only bends the drawing) lies
## VIEW_INSET px or more inside `view`: only those may start a toll. The camera leads Zampanò as he
## walks, so a store SEEN tiles from him can be just off screen.
static func stores_in_view(stores: Array[SvProjection.Vec2], view: Depth.Rect) -> Array[SvProjection.Vec2]:
	var k: float = T.VIEW_INSET
	var inside: Callable = func(q: SvProjection.Vec2) -> bool:
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(q.x, q.y)
		return s.x >= view.x + k and s.x <= view.x + view.w - k and s.y >= view.y + k and s.y <= view.y + view.h - k
	return stores.filter(inside)

## What stepToll reads of the scene (the TS interface TollInput).
class TollInput extends RefCounted:
	var dt: float = 0.0
	## Tiles from Zampanò.
	var dist: float = 0.0
	## Zampanò within RANGE and the fight's leash.
	var engaged: bool = false
	## No other foe is making his move (`othersBusy` is false).
	var quiet: bool = false
	## His feet, and Zampanò's.
	var at: SvProjection.Vec2 = null
	var player: SvProjection.Vec2 = null
	## `tollTarget` now (a Callable returning a TollTarget or null); asked only when a toll may start.
	var pick: Callable = Callable()
	## The target's state, a TollStore: "there" (still his to take), "gone" (taken by someone) or "closed" (no longer
	## spare); read in go and take, "there" in ready.
	var store: String = "there"
	## He reached the stand.
	var arrived: bool = false

## One step. In 'ready' the foe's swing (stepFoe) runs first; this only counts down, never over a
## swing or a stagger, and RETRY applies only when no store was found. In 'go' and 'take' the swing
## waits and this ticks his cooldown. Order of checks: stagger, shove, foiled (Zampanò on the store
## wins the tie: the fight runs before the walk collects), closed, then the clock.
## A TollEvent: 'go': a toll starts (target and stand set); 'take': on the stand, paw over the store; 'taken':
## the take is over (the walk removes the store); 'stopped': staggered or shoved off; 'foiled':
## Zampanò took it first (or it is gone); 'abort': no longer spare, or the trot never got there; else 'none'.
static func step_toll(k: TollState, f: CombatRules.Foe, s: TollInput) -> String:
	if f.routed:
		return "none"
	if k.phase == "ready":
		k.t = JsMath.max(0.0, k.t - s.dt)
		if k.t > 0 or f.stun > 0 or f.windup > 0 or not s.engaged or not s.quiet or s.dist < T.MIN:
			return "none"
		var pick: TollTarget = s.pick.call()
		if pick == null:
			k.t = T.RETRY
			return "none"
		k.phase = "go"
		k.target = SvProjection.Vec2.new(pick.target.x, pick.target.y)
		k.stand = SvProjection.Vec2.new(pick.stand.x, pick.stand.y)
		k.t = JsMath.hypot(s.at.x - pick.stand.x, s.at.y - pick.stand.y) / T.SPEED + T.SLACK
		return "go"
	f.cooldown = JsMath.max(0.0, f.cooldown - s.dt)
	var end: Callable = func(ev: String, wait: float) -> String:
		k.phase = "ready"
		k.t = wait
		return ev
	if f.stun > 0:
		return end.call("stopped", T.COOLDOWN)
	if k.phase == "take" and JsMath.hypot(s.at.x - k.at.x, s.at.y - k.at.y) > T.SPOT_SLACK:
		return end.call("stopped", T.COOLDOWN)
	if s.store == "gone" or JsMath.hypot(s.player.x - k.target.x, s.player.y - k.target.y) <= Config.STORY.PICKUP_RADIUS:
		return end.call("foiled", T.COOLDOWN)
	if s.store == "closed":
		return end.call("abort", T.AGAIN)
	k.t -= s.dt
	if k.phase == "go":
		if s.arrived:
			k.phase = "take"
			k.t = T.TAKE
			k.at = SvProjection.Vec2.new(s.at.x, s.at.y)
			return "take"
		return end.call("abort", T.AGAIN) if k.t <= 0 else "none"
	return "none" if k.t > 0 else end.call("taken", T.AGAIN)
