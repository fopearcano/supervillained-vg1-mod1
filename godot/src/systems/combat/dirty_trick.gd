## Port of src/systems/combat/dirtyTrick.ts
## Watson's dirty trick, pure (tests/dirtyTrick.test.ts): a foe marked `trick` in a story fight
## (story/walk/combat.ts; the dream errands 4.3 and 6.3) does not only close in and swing. A few
## tiles off, he breaks off ("BACK IN A MINUTE, MAN."), trots to a spot beside a store near him on
## Zampanò's side and squats: his "OOPS, MAN." with the bowl (1.3) and the bucket (4.2), as a fight
## move. A bark or a blow before the squat is over, a shove off the spot or that store taken first
## stops it; otherwise one pile is left there. Stepped in, a pile pushes him back out with a flinch
## (never a heart). Numbers in COMBAT.TRICK (config/combat.ts). Grid numbers only, no randomness.
##
## (The TS module's functions are the static functions of `DirtyTrick`; its `Point` is an `SvProjection.Vec2` (every
## point it sets or returns is a new one, as the TS's fresh objects), its interfaces the inner classes `Trick`,
## `TrickInput` and `Pile`, and trickSpot's `{ spot, target }` the inner class `TrickSpot`; a TrickPhase and a
## TrickEvent are Strings with the TS text; TrickInput's `spot` is a Callable taking nothing and returning a TrickSpot
## or null; othersBusy's `self` is `me` (a GDScript keyword) and its foes an Array that may hold nulls.)
class_name DirtyTrick
extends RefCounted

## COMBAT.TRICK (the TS functions' `const T`).
const T := Config.COMBAT.TRICK

## A foe's dirty trick (the TS interface Trick).
class Trick extends RefCounted:
	## A TrickPhase: "ready", "go" or "squat".
	var phase: String = "ready"
	## Seconds left: before the next trick may start (ready), of the trot (go), of the squat.
	var t: float = 0.0
	## Where he squats, and the store it is beside (set when a trick starts).
	var spot: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
	var target: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
	## Where his feet were as the squat began: the trot ends up to 0.15 tiles short of the spot (the
	## goto's tolerance), so a shove (SPOT_SLACK) is measured from here, not from the spot.
	var at: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
	## Piles he may still leave (until a knockdown re-arms him).
	var left: float = 0.0

## trickSpot's result: where he squats, and the store it is beside.
class TrickSpot extends RefCounted:
	var spot: SvProjection.Vec2
	var target: SvProjection.Vec2

	func _init(p_spot: SvProjection.Vec2, p_target: SvProjection.Vec2) -> void:
		spot = p_spot
		target = p_target

static func new_trick() -> Trick:
	var k: Trick = Trick.new()
	k.phase = "ready"
	k.t = T.FIRST
	k.spot = SvProjection.Vec2.new(0.0, 0.0)
	k.target = SvProjection.Vec2.new(0.0, 0.0)
	k.at = SvProjection.Vec2.new(0.0, 0.0)
	k.left = T.PILES
	return k

## Where he squats: beside a store within REACH of his feet (`from`) and at least TARGET_MIN from
## Zampanò (`p`), the nearest Zampanò first; BESIDE tiles from it on Zampanò's side, the bearings
## TURNS tried in turn. A spot is kept only on dry open ground with ROOM round it (never on a
## gangplank or in a narrow way), BESIDE or more from every store, PILE_GAP or more from every
## pile, between CLEAR and SEEN from Zampanò (on screen), and on a straight way from his feet.
## Null: nowhere.
static func trick_spot(map: GameMap, from: SvProjection.Vec2, p: SvProjection.Vec2, stores: Array[SvProjection.Vec2],
		piles: Array[SvProjection.Vec2]) -> TrickSpot:
	# (The filter's and the sort's callbacks as values: a lambda going on to the next line inside call arguments does
	# not parse.)
	var kept: Callable = func(s: SvProjection.Vec2) -> bool: return JsMath.hypot(s.x - from.x, s.y - from.y) <= T.REACH \
			and JsMath.hypot(s.x - p.x, s.y - p.y) >= T.TARGET_MIN
	var nearer: Callable = func(a: SvProjection.Vec2, b: SvProjection.Vec2) -> float: \
			return JsMath.hypot(a.x - p.x, a.y - p.y) - JsMath.hypot(b.x - p.x, b.y - p.y)
	var near: Array = StableSort.sort(stores.filter(kept), nearer)
	for target: SvProjection.Vec2 in near:
		var base: float = JsMath.atan2(p.y - target.y, p.x - target.x)
		for turn: float in T.TURNS:
			var a: float = base + turn
			var spot: SvProjection.Vec2 = SvProjection.Vec2.new(target.x + JsMath.cos(a) * T.BESIDE,
				target.y + JsMath.sin(a) * T.BESIDE)
			if not CutOff.clear_at(map, spot.x, spot.y, T.ROOM):
				continue
			if stores.any(func(s: SvProjection.Vec2) -> bool: return JsMath.hypot(s.x - spot.x, s.y - spot.y) < T.BESIDE - 1e-6):
				continue
			if piles.any(func(q: SvProjection.Vec2) -> bool: return JsMath.hypot(q.x - spot.x, q.y - spot.y) < T.PILE_GAP):
				continue
			var dp: float = JsMath.hypot(spot.x - p.x, spot.y - p.y)
			if dp < T.CLEAR or dp > T.SEEN:
				continue
			if not CutOff.clear_way(map, from, spot):
				continue
			return TrickSpot.new(spot, SvProjection.Vec2.new(target.x, target.y))
	return null

## Another foe of the fight (not `self`, not routed) is already making his move: a cut-off's
## run-up or run (systems/combat/cutOff.ts), a trick's trot or squat, or a toll's trot or take
## (toll.ts). One bully move at a time.
static func others_busy(foes: Array, me: CombatRules.Foe) -> bool:
	for f: CombatRules.Foe in foes:
		if f == null or f == me or f.routed:
			continue
		if f.rush != null and (f.rush.phase == "windup" or f.rush.phase == "run"):
			return true
		if f.trick != null and (f.trick.phase == "go" or f.trick.phase == "squat"):
			return true
		if f.toll != null and (f.toll.phase == "go" or f.toll.phase == "take"):
			return true
	return false

## What stepTrick reads of the scene (the TS interface TrickInput).
class TrickInput extends RefCounted:
	var dt: float = 0.0
	## Tiles from Zampanò.
	var dist: float = 0.0
	## He is fighting (Zampanò within his chase radius and leash), not going home.
	var engaged: bool = false
	## No other foe is making his move (`othersBusy` is false).
	var quiet: bool = false
	## Where his feet are.
	var at: SvProjection.Vec2 = null
	## Where he would squat now (`trickSpot`: a Callable returning a TrickSpot or null); asked only when a trick may
	## start.
	var spot: Callable = Callable()
	## The store the spot is beside still lies there (not taken, and still wanted).
	var target_there: bool = false
	## He reached the spot.
	var arrived: bool = false

## One step of the trick. In 'ready' the foe's own swing (stepFoe) runs first and ticks its
## timers; this only counts down to the next trick, never over a swing or a stagger. During the
## trot and the squat the swing waits and this ticks the foe's cooldown itself.
## A TrickEvent: 'go': a trick starts (k.spot and k.target are set; he trots there); 'squat': he is on the spot;
## 'dropped': the squat is over, a pile is left at k.spot; 'stopped': staggered (a bark, a blow)
## or shoved off the spot; 'foiled': the store was taken first; 'abort': the trot never got there; else 'none'.
static func step_trick(k: Trick, f: CombatRules.Foe, s: TrickInput) -> String:
	if f.routed:
		return "none"
	if k.phase == "ready":
		k.t = JsMath.max(0.0, k.t - s.dt)
		if k.t > 0 or k.left <= 0 or f.stun > 0 or f.windup > 0 or not s.engaged or not s.quiet or s.dist < T.MIN:
			return "none"
		var pick: TrickSpot = s.spot.call()
		if pick == null:
			k.t = T.RETRY
			return "none"
		k.phase = "go"
		k.spot = SvProjection.Vec2.new(pick.spot.x, pick.spot.y)
		k.target = SvProjection.Vec2.new(pick.target.x, pick.target.y)
		k.t = JsMath.hypot(s.at.x - pick.spot.x, s.at.y - pick.spot.y) / T.SPEED + T.SLACK
		return "go"
	f.cooldown = JsMath.max(0.0, f.cooldown - s.dt)
	var end: Callable = func(ev: String) -> String:
		k.phase = "ready"
		k.t = T.COOLDOWN
		return ev
	if f.stun > 0:
		return end.call("stopped")
	if not s.target_there:
		return end.call("foiled")
	k.t -= s.dt
	if k.phase == "go":
		if s.arrived:
			k.phase = "squat"
			k.t = T.SQUAT
			k.at = SvProjection.Vec2.new(s.at.x, s.at.y)
			return "squat"
		return end.call("abort") if k.t <= 0 else "none"
	if JsMath.hypot(s.at.x - k.at.x, s.at.y - k.at.y) > T.SPOT_SLACK:
		return end.call("stopped")
	if k.t > 0:
		return "none"
	k.left -= 1
	return end.call("dropped")

## A pile left on the ground (the TS interface Pile).
class Pile extends RefCounted:
	## Its grid point (never a PropEntity's x and y: those are its place on screen).
	var at: SvProjection.Vec2
	## His feet were within CONTACT at the last step.
	var inside: bool

	func _init(p_at: SvProjection.Vec2, p_inside: bool = false) -> void:
		at = p_at
		inside = p_inside

## One step of a pile under him (gx, gy): true on the step he walks into it under his own steam
## (`free`: not knocked about, not just hit). Standing in it, getting up in it, a pile left under
## him or a shove into it never count; walking out and back in counts again.
static func step_pile(pile: Pile, gx: float, gy: float, free: bool) -> bool:
	var inside: bool = JsMath.hypot(gx - pile.at.x, gy - pile.at.y) < T.CONTACT
	var entered: bool = inside and not pile.inside and free
	pile.inside = inside
	return entered
