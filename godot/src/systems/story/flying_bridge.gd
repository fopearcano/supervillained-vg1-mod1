## Port of src/systems/story/flyingBridge.ts
## 7.7, Monday 12 April 1204: the flying bridge of the Bishop of Soissons' ship (Clari 74), pure.
## "There were not in all the fleet above four or five ships that could reach the towers", and this
## one "fell foul of one of these towers ... even as the sea, which is never quiet, bare it on". The
## sea swings the bridge's end across the tower's face and lifts it with the swell: Zampanò, at the
## ropes, drops it on the tower when the end is high against an opening the axe-man does not hold
## (Mourtzouphlos sends him "wheresoever he saw that the need was the greatest": to the opening the
## end is nearest). Then he holds her there against the roll while Andrew of Dureboise lays hold
## "with feet and hands", "the other knight came in after the first, and after him came in folk a
## plenty"; and they lash her to the tower. Torn loose, he drops it again; who is over stays over.
## A drop that misses waits RECOIL (AXE_RECOIL on the axe-man) before the next; misses in a row
## (each less than MASH_GAP after the last wait ran out) wait MASH_STEP longer each, MASH_MAX more
## at most: mashing the drop costs time, a calm hand does not. Its misses and tears are its
## mistakes (bridge_mistakes: the rewards' measure).
## The game glue and the view: story/minigames/bridge.gd, ui/minigames/bridge_view.gd.
##
## Godot: the TS interface BridgeConfig is a Dictionary with the TS's keys, as STORY.BRIDGE has them (OPENINGS, an
## untyped Array of floats, SWING_RATE, SWING, SWELL_RATE, CREST, BITE_X, RECOIL, AXE_RECOIL, MASH_STEP, MASH_MAX,
## MASH_GAP, CLEAN, AXE_EVERY, AXE_FIRST, ROLL, ROLL_RATE, GUST_EVERY, GUST_TIME, GUST_KICK, FIRST_GUST, GUST_JITTER,
## NUDGE, NEEDLE_MAX, BAND, TEAR, TEAR_TIME, CROSS_EACH, CROSSERS, SHOUT_TIME, HAUL_LEAN): `tuned()` (Godot-only) gives
## Config.STORY.BRIDGE's; the interfaces BridgeState, Tip and BridgeInput are the inner classes `BridgeState` (its
## fields in snake_case: `axeT`, `tearT`, `crossT`, `gustLeft`, `gustT`, `freeAt` are `axe_t`, `tear_t`, `cross_t`,
## `gust_left`, `gust_t`, `free_at`), `Tip` (`atTower` is `at_tower`) and `BridgeInput`; BridgePhase ("drop", "hold"),
## BridgeCause ("", "air", "stone", "axe", "tore"), DropResult and BridgeEvent are Strings with the TS text. `rnd: () =>
## number` is a Callable taking nothing and giving a float (called twice a gust, in the TS order: its gap, then its
## side). Every number is a float (the openings' indices and the counts too). An opening read past the list (an empty
## OPENINGS: the TS's `undefined`) is NaN in the arithmetic, as JS makes it.
class_name FlyingBridge
extends RefCounted


## The numbers STORY.BRIDGE holds, as a fresh Dictionary with String keys in its order, OPENINGS a fresh untyped Array
## (Godot-only: the TS passes STORY.BRIDGE itself).
static func tuned() -> Dictionary:
	var out: Dictionary = {}
	var map: Dictionary = (Config.STORY.BRIDGE as GDScript).get_script_constant_map()
	for k: Variant in map:
		var v: Variant = map[k]
		if v is Array:
			var list: Array = []
			for x: Variant in v:
				list.append(float(x))
			out[String(k)] = list
		else:
			out[String(k)] = v
	return out


## The tuned numbers with a difficulty's window: wider openings and a wider band (squire), narrower
## (crusader). The waits after a miss (RECOIL, the MASH_* rule) are the same at every level.
static func bridge_config(base: Dictionary, window: float) -> Dictionary:
	return base.merged({"BITE_X": float(base["BITE_X"]) * window, "BAND": float(base["BAND"]) * window}, true)


# BridgePhase: 'drop' | 'hold' (Strings).

# What the wait before the next drop is for: a drop short of the tower, on the stone, on the axe-man, or a tear ('':
# none). BridgeCause: '' | 'air' | 'stone' | 'axe' | 'tore' (Strings).

class BridgeState:
	extends RefCounted
	var phase: String
	## The sea's clock (s).
	var t: float
	## Seconds before the next drop can be tried.
	var lock: float
	## The opening the axe-man holds (an index into OPENINGS).
	var axe: float
	var axe_t: float
	## The opening the bridge bit (held).
	var bit: float
	## The bridge's lean on its ropes (held): -NEEDLE_MAX..NEEDLE_MAX; out past TEAR it tears loose.
	var needle: float
	var tear_t: float
	## The man going over now: seconds he has gone (inside the band only).
	var cross_t: float
	var crossed: float
	## The gust now (signed push a second; 0: none), how long it lasts, and the time to the next.
	var gust: float
	var gust_left: float
	var gust_t: float
	## Drops that missed (short, on the stone, on the axe-man) and times she tore loose: the mistakes.
	var misses: float
	var tears: float
	## Misses in a row (each less than MASH_GAP after the last wait ran out); 0 after a bite.
	var streak: float
	## The sea time the last wait runs out (s).
	var free_at: float
	## What the wait now is for (the board shows it while `lock` runs).
	var cause: String


static func new_bridge(cfg: Dictionary) -> BridgeState:
	var s: BridgeState = BridgeState.new()
	s.phase = "drop"
	s.t = 0.0
	s.lock = 0.0
	s.axe = floorf((cfg["OPENINGS"] as Array).size() / 2.0)
	s.axe_t = float(cfg["AXE_FIRST"])
	s.bit = -1.0
	s.needle = 0.0
	s.tear_t = 0.0
	s.cross_t = 0.0
	s.crossed = 0.0
	s.gust = 0.0
	s.gust_left = 0.0
	s.gust_t = float(cfg["GUST_EVERY"])
	s.misses = 0.0
	s.tears = 0.0
	s.streak = 0.0
	s.free_at = 0.0
	s.cause = ""
	return s


class Tip:
	extends RefCounted
	## Across the tower's face, -1..1.
	var x: float
	## Up with the swell, 0 (low in the trough) .. 1 (high on the crest).
	var lift: float
	## High enough to reach the openings.
	var at_tower: bool

	func _init(p_x: float, p_lift: float, p_at_tower: bool) -> void:
		x = p_x
		lift = p_lift
		at_tower = p_at_tower


## Where the bridge's end is at sea time `t` (it starts low, in the middle).
static func tip_at(t: float, cfg: Dictionary) -> Tip:
	var x: float = JsMath.sin(float(cfg["SWING_RATE"]) * t) * float(cfg["SWING"])
	var lift: float = (1.0 + JsMath.sin(float(cfg["SWELL_RATE"]) * t - PI / 2.0)) / 2.0
	return Tip.new(x, lift, lift >= float(cfg["CREST"]))


## The opening `k` of `openings`, NaN past the list (the TS's `openings[k]!` is undefined there: NaN in the arithmetic).
static func _opening(openings: Array, k: int) -> float:
	return float(openings[k]) if k >= 0 and k < openings.size() else NAN


## The opening nearest `x`.
static func nearest_opening(x: float, openings: Array) -> float:
	var best: int = 0
	for k: int in range(1, openings.size()):
		if absf(float(openings[k]) - x) < absf(float(openings[best]) - x):
			best = k
	return float(best)


# DropResult: 'bite' | 'air' | 'stone' | 'axe' (Strings).

## What a drop now does: bites an opening, falls short (trough), hits the stone, or meets the axe-man.
static func drop_at(s: BridgeState, cfg: Dictionary) -> String:
	var tip: Tip = tip_at(s.t, cfg)
	if not tip.at_tower:
		return "air"
	var k: float = nearest_opening(tip.x, cfg["OPENINGS"])
	if absf(tip.x - _opening(cfg["OPENINGS"], int(k))) > float(cfg["BITE_X"]):
		return "stone"
	return "axe" if k == s.axe else "bite"


class BridgeInput:
	extends RefCounted
	var drop: bool
	## Hauls this step: -1 the left rope, 1 the right (several presses add up).
	var haul: float

	func _init(p_drop: bool = false, p_haul: float = 0.0) -> void:
		drop = p_drop
		haul = p_haul


## The wait after a drop that missed (`r`), the `streak`-th miss in a row: RECOIL (AXE_RECOIL on
## the axe-man), MASH_STEP more for each miss in a row before it, MASH_MAX more at most.
static func miss_recoil(r: String, streak: float, cfg: Dictionary) -> float:
	return (float(cfg["AXE_RECOIL"]) if r == "axe" else float(cfg["RECOIL"])) \
		+ JsMath.min(float(cfg["MASH_MAX"]), float(cfg["MASH_STEP"]) * JsMath.max(0.0, streak - 1.0))


## Its mistakes, the rewards' measure (STORY.BRIDGE.CLEAN): the drops that missed and the tears.
static func bridge_mistakes(s: BridgeState) -> float:
	return s.misses + s.tears


# BridgeEvent: 'axe-moved' | 'bite' | 'air' | 'stone' | 'axe' | 'gust' | 'crossed' | 'tore' | 'lashed' (Strings).

## Lashed to the tower: everyone is over.
static func bridge_won(s: BridgeState, cfg: Dictionary) -> bool:
	return s.crossed >= float(cfg["CROSSERS"])


## One step: the sea, the axe-man, a drop, the ropes and the men going over. `rnd` in [0, 1).
static func step_bridge(s: BridgeState, input: BridgeInput, dt: float, rnd: Callable, cfg: Dictionary) -> Array[String]:
	var ev: Array[String] = []
	if bridge_won(s, cfg):
		return ev
	s.t += dt
	s.lock = JsMath.max(0.0, s.lock - dt)
	if s.phase == "drop":
		s.axe_t -= dt
		if s.axe_t <= 0.0:
			s.axe_t = float(cfg["AXE_EVERY"])
			var k: float = nearest_opening(tip_at(s.t, cfg).x, cfg["OPENINGS"])
			if k != s.axe:
				s.axe = k
				ev.push_back("axe-moved")
		if input.drop and s.lock <= 0.0:
			var r: String = drop_at(s, cfg)
			ev.push_back(r)
			if r == "bite":
				s.phase = "hold"
				s.bit = nearest_opening(tip_at(s.t, cfg).x, cfg["OPENINGS"])
				s.needle = 0.0
				s.tear_t = 0.0
				s.cross_t = 0.0
				s.gust = 0.0
				s.gust_left = 0.0
				s.gust_t = float(cfg["GUST_EVERY"]) * float(cfg["FIRST_GUST"])
				s.streak = 0.0
				s.cause = ""
			else:
				s.misses += 1.0
				# In a row: less than MASH_GAP after the last wait ran out (s.t is this step's).
				s.streak = s.streak + 1.0 if s.streak > 0.0 and s.t - s.free_at <= float(cfg["MASH_GAP"]) else 1.0
				s.lock = miss_recoil(r, s.streak, cfg)
				s.free_at = s.t + s.lock
				s.cause = r
		return ev
	# Held: the gusts, the roll, his hauls.
	if s.gust_left > 0.0:
		s.gust_left -= dt
		if s.gust_left <= 0.0:
			s.gust = 0.0
	s.gust_t -= dt
	if s.gust_t <= 0.0:
		s.gust_t = float(cfg["GUST_EVERY"]) * (1.0 - float(cfg["GUST_JITTER"]) / 2.0 + float(cfg["GUST_JITTER"]) * float(rnd.call()))
		s.gust = (-1.0 if float(rnd.call()) < 0.5 else 1.0) * float(cfg["GUST_KICK"])
		s.gust_left = float(cfg["GUST_TIME"])
		ev.push_back("gust")
	s.needle += (float(cfg["ROLL"]) * JsMath.sin(float(cfg["ROLL_RATE"]) * s.t) + s.gust) * dt + input.haul * float(cfg["NUDGE"])
	s.needle = JsMath.max(-float(cfg["NEEDLE_MAX"]), JsMath.min(float(cfg["NEEDLE_MAX"]), s.needle))
	var lean: float = absf(s.needle)
	if lean < float(cfg["BAND"]):
		s.cross_t += dt
		if s.cross_t >= float(cfg["CROSS_EACH"]):
			s.cross_t = 0.0
			s.crossed += 1.0
			ev.push_back("lashed" if s.crossed >= float(cfg["CROSSERS"]) else "crossed")
			if s.crossed >= float(cfg["CROSSERS"]):
				return ev
	s.tear_t = s.tear_t + dt if lean > float(cfg["TEAR"]) else JsMath.max(0.0, s.tear_t - dt)
	if s.tear_t >= float(cfg["TEAR_TIME"]):
		s.phase = "drop"
		s.lock = float(cfg["RECOIL"])
		s.tears += 1.0
		s.cause = "tore"
		s.free_at = s.t + s.lock
		s.cross_t = 0.0
		s.tear_t = 0.0
		s.needle = 0.0
		s.bit = -1.0
		s.axe_t = float(cfg["AXE_FIRST"])
		ev.push_back("tore")
	return ev
