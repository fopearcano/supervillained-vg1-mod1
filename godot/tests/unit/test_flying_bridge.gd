extends TestCase
## Port of tests/flyingBridge.test.ts: the flying bridge's rules (godot/src/systems/story/flying_bridge.gd,
## FlyingBridge), each it() a test_* method, the describes "the sea", "the drop", "held" and "mashing the drop" in order
## (the measured masher against the honest hand whole: 200 starts a player, the same seeds). `toBeCloseTo(x, n)` is
## |got - x| < 10^-n / 2 (`_close`); a TS `{ ...s }` of a state is `_copy`, `toEqual` of two states `_fields`.
## Then the fixture checks (scripts/godot/dump/bridge_rules.dump.ts, area bridge_rules): `config` (bridgeConfig at the
## three difficulties and made-up windows, the entries in the TS's key order), `tip` (tipAt over a grid of times and odd
## ones, three seas: x and lift check_near, they went through sin; atTower and the nearest opening exactly), `nearest`,
## `drop` (dropAt over the grid at each difficulty and axe-man, and crafted flat seas on their bounds), `recoil`,
## `tallies` (exactly), `runs` (stepBridge at 1/60 s from seeded Rng streams and the TS's input schedules at the three
## difficulties: a trace, the discrete fields exactly, the continuous ones within 1e-6, the draws exactly, rows at the
## same steps) and `made` (made-up dyadic configs on a flat sea stepped by 1/64 s, every bound met exactly: every step,
## every field exactly).

const DT: float = 1.0 / 60.0
## The trace's tolerance for continuous fields (README, section 6).
const EPS: float = 1e-6
## The runs' state row every this many steps (the dump's EVERY).
const EVERY: int = 60
## A run's row: [step, events, phase, t, lock, axe, axeT, bit, needle, tearT, crossT, crossed, gust, gustLeft, gustT,
## misses, tears, streak, freeAt, cause, won, mistakes]: the continuous fields' indices (the rest are discrete).
const CONTINUOUS: Array[int] = [3, 4, 6, 8, 9, 10, 12, 13, 14, 18]


static func _cfg() -> Dictionary:
	return FlyingBridge.tuned()


static func _still() -> FlyingBridge.BridgeInput:
	return FlyingBridge.BridgeInput.new(false, 0.0)


static func _input(drop: bool, haul: float) -> FlyingBridge.BridgeInput:
	return FlyingBridge.BridgeInput.new(drop, haul)


## `() => x`.
static func _always(x: float) -> Callable:
	return func() -> float: return x


## toBeCloseTo(want, n): |got - want| < 10^-n / 2 (`eps` that bound).
func _close(got: float, want: float, eps: float, msg: String = "") -> void:
	if not (absf(got - want) < eps):
		check(false, "%s: %s, want %s (within %s)" % [msg, String.num(got, 17), String.num(want, 17), str(eps)])


## The first sea time from `from` where `pred` holds (stepping a 60th); NaN (and a failure: the TS throws) when none.
func _find_time(pred: Callable, from: float = 0.0) -> float:
	var t: float = from
	while t < from + 120.0:
		if pred.call(t):
			return t
		t += DT
	check(false, "never")
	return NAN


## The TS's `{ ...s }`.
static func _copy(s: FlyingBridge.BridgeState) -> FlyingBridge.BridgeState:
	var c: FlyingBridge.BridgeState = FlyingBridge.BridgeState.new()
	c.phase = s.phase
	c.t = s.t
	c.lock = s.lock
	c.axe = s.axe
	c.axe_t = s.axe_t
	c.bit = s.bit
	c.needle = s.needle
	c.tear_t = s.tear_t
	c.cross_t = s.cross_t
	c.crossed = s.crossed
	c.gust = s.gust
	c.gust_left = s.gust_left
	c.gust_t = s.gust_t
	c.misses = s.misses
	c.tears = s.tears
	c.streak = s.streak
	c.free_at = s.free_at
	c.cause = s.cause
	return c


## Every field, in the TS literal's order (a state's toEqual).
static func _fields(s: FlyingBridge.BridgeState) -> Array:
	return [s.phase, s.t, s.lock, s.axe, s.axe_t, s.bit, s.needle, s.tear_t, s.cross_t, s.crossed, s.gust, s.gust_left,
		s.gust_t, s.misses, s.tears, s.streak, s.free_at, s.cause]


# --- describe('the flying bridge: the sea') --------------------------------------------------------------------------

func test_starts_low_in_the_middle_swings_across_the_face_and_reaches_the_tower_on_the_crest() -> void:
	var cfg: Dictionary = _cfg()
	var t0: FlyingBridge.Tip = FlyingBridge.tip_at(0, cfg)
	_close(t0.x, 0.0, 0.005, "x")
	_close(t0.lift, 0.0, 0.005, "lift")
	check_eq(t0.at_tower, false)
	var crest: float = PI / float(cfg["SWELL_RATE"])
	_close(FlyingBridge.tip_at(crest, cfg).lift, 1.0, 0.005, "crest")
	check_eq(FlyingBridge.tip_at(crest, cfg).at_tower, true)
	var hi: float = -INF
	var lo: float = INF
	for k: int in 600:
		var x: float = FlyingBridge.tip_at(k * DT, cfg).x
		hi = maxf(hi, x)
		lo = minf(lo, x)
	_close(hi, float(cfg["SWING"]), 0.05, "max")
	_close(lo, -float(cfg["SWING"]), 0.05, "min")


func test_every_opening_is_reached_on_a_crest_within_a_few_swells() -> void:
	var cfg: Dictionary = _cfg()
	for o: float in cfg["OPENINGS"]:
		var reached: Callable = func(tt: float) -> bool:
			var tip: FlyingBridge.Tip = FlyingBridge.tip_at(tt, cfg)
			return tip.at_tower and absf(tip.x - o) < float(cfg["BITE_X"])
		var t: float = _find_time(reached)
		check(t < 20.0, "%s: %s" % [o, t])


func test_finds_the_nearest_opening() -> void:
	var openings: Array = _cfg()["OPENINGS"]
	check_eq(FlyingBridge.nearest_opening(-0.9, openings), 0.0)
	check_eq(FlyingBridge.nearest_opening(0.1, openings), 1.0)
	check_eq(FlyingBridge.nearest_opening(0.5, openings), 2.0)


# --- describe('the flying bridge: the drop') -------------------------------------------------------------------------

## A new state whose sea time is the first where `pred` (on a copy of it at that time) holds.
func _at(pred: Callable) -> FlyingBridge.BridgeState:
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(_cfg())
	var holds: Callable = func(t: float) -> bool:
		var c: FlyingBridge.BridgeState = _copy(s)
		c.t = t
		return pred.call(c)
	s.t = _find_time(holds)
	return s


## The first time a step from `from` lands the end high and within half BITE_X of the left opening.
func _left_bite_time(cfg: Dictionary, from: float = 0.0) -> float:
	var due: Callable = func(t: float) -> bool:
		var tip: FlyingBridge.Tip = FlyingBridge.tip_at(t + DT, cfg)
		return tip.at_tower and absf(tip.x - float(cfg["OPENINGS"][0])) < float(cfg["BITE_X"]) * 0.5
	return _find_time(due, from)


func test_falls_short_in_the_trough() -> void:
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(_cfg())
	check_eq(FlyingBridge.drop_at(s, _cfg()), "air")


func test_bites_a_free_opening_on_the_crest_scrapes_the_stone_between_them_meets_the_axe_man_in_his() -> void:
	var cfg: Dictionary = _cfg()
	var openings: Array = cfg["OPENINGS"]
	var on_left: Callable = func(s: FlyingBridge.BridgeState) -> bool:
		var tip: FlyingBridge.Tip = FlyingBridge.tip_at(s.t, cfg)
		return tip.at_tower and absf(tip.x - float(openings[0])) < float(cfg["BITE_X"]) * 0.5
	var free: FlyingBridge.BridgeState = _at(on_left)
	free.axe = 2
	check_eq(FlyingBridge.drop_at(free, cfg), "bite")
	free.axe = 0
	check_eq(FlyingBridge.drop_at(free, cfg), "axe")
	var between: Callable = func(s: FlyingBridge.BridgeState) -> bool:
		var tip: FlyingBridge.Tip = FlyingBridge.tip_at(s.t, cfg)
		return tip.at_tower and absf(tip.x - (float(openings[0]) + float(openings[1])) / 2.0) < 0.03
	var stone: FlyingBridge.BridgeState = _at(between)
	check_eq(FlyingBridge.drop_at(stone, cfg), "stone")


func test_a_miss_locks_the_next_drop_for_a_moment_the_axe_man_longer() -> void:
	var cfg: Dictionary = _cfg()
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
	check(FlyingBridge.step_bridge(s, _input(true, 0.0), DT, _always(0.5), cfg).has("air"), "air")
	_close(s.lock, float(cfg["RECOIL"]), 0.005, "lock")
	check_eq(FlyingBridge.step_bridge(s, _input(true, 0.0), DT, _always(0.5), cfg), [] as Array[String])
	check(float(cfg["AXE_RECOIL"]) > float(cfg["RECOIL"]), "AXE_RECOIL > RECOIL")


func test_a_drop_on_the_axe_man_is_pushed_off_and_locks_the_next_drop_for_axe_recoil() -> void:
	var cfg: Dictionary = _cfg()
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
	s.axe = 0
	s.axe_t = 99
	s.t = _left_bite_time(cfg)
	check_eq(FlyingBridge.step_bridge(s, _input(true, 0.0), DT, _always(0.5), cfg), ["axe"] as Array[String])
	check_eq(s.phase, "drop")
	_close(s.lock, float(cfg["AXE_RECOIL"]), 0.005, "lock")


func test_the_axe_man_is_sent_to_the_opening_the_end_is_nearest() -> void:
	var cfg: Dictionary = _cfg()
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
	s.t = _find_time(func(t: float) -> bool: return FlyingBridge.tip_at(t + float(cfg["AXE_FIRST"]), cfg).x < -0.5)
	var before: float = s.axe
	var moved: bool = false
	for k: int in int(ceilf(float(cfg["AXE_FIRST"]) / DT)) + 1:
		if FlyingBridge.step_bridge(s, _still(), DT, _always(0.5), cfg).has("axe-moved"):
			moved = true
	check_eq(before, 1.0)
	check_eq(moved, true)
	check_eq(s.axe, 0.0)


func test_a_bite_holds_the_bridge_at_that_opening_the_first_gust_comes_first_gust_of_gust_every_later() -> void:
	var cfg: Dictionary = _cfg()
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
	s.axe = 2
	s.axe_t = 99
	s.t = _left_bite_time(cfg)
	check(FlyingBridge.step_bridge(s, _input(true, 0.0), DT, _always(0.5), cfg).has("bite"), "bite")
	check_eq(s.phase, "hold")
	check_eq(s.bit, 0.0)
	_close(s.gust_t, float(cfg["GUST_EVERY"]) * float(cfg["FIRST_GUST"]), 0.005, "gustT")
	check(float(cfg["FIRST_GUST"]) < 1.0, "FIRST_GUST < 1")


# --- describe('the flying bridge: held') -----------------------------------------------------------------------------

## `{ ...newBridge(cfg), phase: 'hold', bit: 1, gustT: 99 }`.
static func _held(cfg: Dictionary = _cfg()) -> FlyingBridge.BridgeState:
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
	s.phase = "hold"
	s.bit = 1
	s.gust_t = 99
	return s


func test_the_men_go_over_while_the_needle_is_in_the_band_one_every_cross_each_s_then_she_is_lashed() -> void:
	var cfg: Dictionary = _cfg()
	var s: FlyingBridge.BridgeState = _held(cfg)
	var events: Array[String] = []
	var k: int = 0
	while k < 2000 and not FlyingBridge.bridge_won(s, cfg):
		# A perfect hand on the ropes: the needle back to the middle every step.
		s.needle = 0
		events.append_array(FlyingBridge.step_bridge(s, _still(), DT, _always(0.5), cfg))
		k += 1
	check_eq(FlyingBridge.bridge_won(s, cfg), true)
	check_eq(events.count("crossed"), int(cfg["CROSSERS"]) - 1)
	check_eq(events.back() if not events.is_empty() else null, "lashed")
	_close(s.t, float(cfg["CROSS_EACH"]) * float(cfg["CROSSERS"]), 0.5, "t")


func test_nobody_goes_over_out_of_the_band_and_past_tear_she_tears_loose_who_is_over_stays_over() -> void:
	var cfg: Dictionary = _cfg()
	var s: FlyingBridge.BridgeState = _held(cfg)
	s.crossed = 2
	s.needle = float(cfg["TEAR"]) + 0.1
	var tore: bool = false
	var k: int = 0
	while k < int(ceilf(float(cfg["TEAR_TIME"]) / DT)) + 2 and not tore:
		s.needle = float(cfg["TEAR"]) + 0.1
		tore = FlyingBridge.step_bridge(s, _still(), DT, _always(0.5), cfg).has("tore")
		if not tore:
			check_bits(s.cross_t, 0.0, "crossT")
		k += 1
	check_eq(tore, true)
	check_eq(s.phase, "drop")
	check_eq(s.crossed, 2.0)
	check(s.lock > 0.0, "lock > 0")


func test_a_haul_moves_the_needle_by_nudge_either_way() -> void:
	var cfg: Dictionary = _cfg()
	var s: FlyingBridge.BridgeState = _held(cfg)
	s.t = 0
	FlyingBridge.step_bridge(s, _input(false, -1.0), 0.0, _always(0.5), cfg)
	_close(s.needle, -float(cfg["NUDGE"]), 0.005, "left")
	FlyingBridge.step_bridge(s, _input(false, 2.0), 0.0, _always(0.5), cfg)
	_close(s.needle, float(cfg["NUDGE"]), 0.005, "right")


func test_the_needle_stops_at_needle_max_either_way_past_the_tear_marks() -> void:
	var cfg: Dictionary = _cfg()
	var s: FlyingBridge.BridgeState = _held(cfg)
	for k: int in 40:
		FlyingBridge.step_bridge(s, _input(false, 1.0), 0.0, _always(0.5), cfg)
	check_bits(s.needle, float(cfg["NEEDLE_MAX"]))
	for k: int in 80:
		FlyingBridge.step_bridge(s, _input(false, -1.0), 0.0, _always(0.5), cfg)
	check_bits(s.needle, -float(cfg["NEEDLE_MAX"]))
	check(float(cfg["NEEDLE_MAX"]) > float(cfg["TEAR"]), "NEEDLE_MAX > TEAR")


## The gap to the next gust after one drawn with `r`.
func _next_gust(r: float) -> float:
	var cfg: Dictionary = _cfg()
	var s: FlyingBridge.BridgeState = _held(cfg)
	s.gust_t = DT / 2.0
	check(FlyingBridge.step_bridge(s, _still(), DT, _always(r), cfg).has("gust"), "gust at %s" % r)
	return s.gust_t


func test_a_gust_comes_every_gust_every_gust_jitter_of_it_from_the_soonest_to_the_latest() -> void:
	var cfg: Dictionary = _cfg()
	var every: float = float(cfg["GUST_EVERY"])
	var jitter: float = float(cfg["GUST_JITTER"])
	_close(_next_gust(0.0), every * (1.0 - jitter / 2.0), 0.005, "soonest")
	_close(_next_gust(0.5), every, 0.005, "middle")
	_close(_next_gust(0.999999), every * (1.0 + jitter / 2.0), 0.005, "latest")
	# As tuned: 0.8 to 1.2 of GUST_EVERY.
	check_bits(every * (1.0 - jitter / 2.0 + jitter * 0.25), every * (0.8 + 0.4 * 0.25))


func test_once_lashed_a_step_changes_nothing_and_tells_nothing() -> void:
	var cfg: Dictionary = _cfg()
	var s: FlyingBridge.BridgeState = _held(cfg)
	s.crossed = float(cfg["CROSSERS"])
	s.needle = 0.5
	var before: FlyingBridge.BridgeState = _copy(s)
	check_eq(FlyingBridge.step_bridge(s, _input(true, 3.0), DT, _always(0.5), cfg), [] as Array[String])
	check_eq(_fields(s), _fields(before))


func test_left_alone_the_roll_and_a_gust_carry_her_out_of_the_band() -> void:
	var cfg: Dictionary = _cfg()
	var s: FlyingBridge.BridgeState = _held(cfg)
	s.gust_t = 1
	var out: bool = false
	for k: int in 600:
		FlyingBridge.step_bridge(s, _still(), DT, _always(0.9), cfg)
		if absf(s.needle) > float(cfg["BAND"]):
			out = true
	check_eq(out, true)


static func _at_level(d: String) -> Dictionary:
	return FlyingBridge.bridge_config(_cfg(), float(Config.DIFFICULTY.LEVELS[d]["BRIDGE_WINDOW"]))


func test_the_difficulty_widens_or_narrows_the_openings_and_the_band_only() -> void:
	var cfg: Dictionary = _cfg()
	var squire: Dictionary = _at_level("squire")
	var knight: Dictionary = _at_level("knight")
	var crusader: Dictionary = _at_level("crusader")
	check_eq(knight, cfg.duplicate(true))
	check(float(squire["BITE_X"]) > float(cfg["BITE_X"]), "squire BITE_X")
	check(float(squire["BAND"]) > float(cfg["BAND"]), "squire BAND")
	check(float(crusader["BITE_X"]) < float(cfg["BITE_X"]), "crusader BITE_X")
	check(float(crusader["BAND"]) < float(cfg["BAND"]), "crusader BAND")
	check_bits(crusader["CROSS_EACH"], cfg["CROSS_EACH"])
	check_bits(crusader["TEAR"], cfg["TEAR"])
	# The waits after a miss, mashed or not, are the same at every level.
	var waits: Array[String] = ["RECOIL", "AXE_RECOIL", "MASH_STEP", "MASH_MAX", "MASH_GAP"]
	for c: Dictionary in [squire, knight, crusader]:
		for key: String in waits:
			check_bits(c[key], cfg[key], key)
	# The openings never touch: a bite is never ambiguous.
	check(float(squire["BITE_X"]) * 2.0 < float(cfg["OPENINGS"][1]) - float(cfg["OPENINGS"][0]), "openings apart")
	# The squire's band stays inside the tear marks: the men go over well before she tears.
	check(float(squire["BAND"]) < float(cfg["TEAR"]), "squire's band inside the tear marks")


func test_at_crusader_every_opening_is_still_reached_on_a_crest_within_a_few_swells_and_a_hand_on_the_ropes_holds_her() -> void:
	var crusader: Dictionary = _at_level("crusader")
	for o: float in crusader["OPENINGS"]:
		var reached: Callable = func(tt: float) -> bool:
			var tip: FlyingBridge.Tip = FlyingBridge.tip_at(tt, crusader)
			return tip.at_tower and absf(tip.x - o) < float(crusader["BITE_X"]) * 0.5
		var t: float = _find_time(reached)
		check(t < 20.0, "%s: %s" % [o, t])
	# One haul every 0.2 s against the needle (slower than the autopilot's) keeps her in the band.
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(crusader)
	s.phase = "hold"
	s.bit = 1
	var since: float = 0.0
	var tore: int = 0
	var k: int = 0
	while k < 6000 and not FlyingBridge.bridge_won(s, crusader):
		since += DT
		var haul: float = 0.0
		if since >= 0.2 and absf(s.needle) > float(crusader["BAND"]) * 0.4:
			haul = -1.0 if s.needle > 0.0 else 1.0
			since = 0.0
		if FlyingBridge.step_bridge(s, _input(false, haul), DT, _always(0.7), crusader).has("tore"):
			tore += 1
		k += 1
	check_eq(tore, 0, "tears")
	check_eq(FlyingBridge.bridge_won(s, crusader), true)


# --- describe('the flying bridge: mashing the drop') -----------------------------------------------------------------

## Never against the tower: every drop falls short.
static func _short() -> Dictionary:
	return _cfg().merged({"CREST": 2.0}, true)


## Always against the axe-man's one opening.
static func _axes() -> Dictionary:
	return _cfg().merged({"CREST": 0.0, "OPENINGS": [0.0], "BITE_X": 2.0, "AXE_FIRST": 999.0, "AXE_EVERY": 999.0}, true)


## Drops on every step from the start: [the state, the wait after each of the first `n` misses].
static func _mashed(cfg: Dictionary, n: int) -> Array:
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
	var locks: Array[float] = []
	var k: int = 0
	while k < 6000 and locks.size() < n:
		var ev: Array[String] = FlyingBridge.step_bridge(s, _input(true, 0.0), DT, _always(0.5), cfg)
		if ev.has("air") or ev.has("stone") or ev.has("axe"):
			locks.append(s.lock)
		k += 1
	return [s, locks]


## Steps without a drop until the wait is over.
func _wait_out(s: FlyingBridge.BridgeState, cfg: Dictionary) -> void:
	var k: int = 0
	while k < 600 and s.lock > 0.0:
		FlyingBridge.step_bridge(s, _still(), DT, _always(0.5), cfg)
		k += 1
	check_bits(s.lock, 0.0, "the wait out")


func test_misses_in_a_row_wait_mash_step_longer_each_mash_max_at_most() -> void:
	var cfg: Dictionary = _cfg()
	var air: Array = _mashed(_short(), 6)
	var air_s: FlyingBridge.BridgeState = air[0]
	var air_locks: Array[float] = air[1]
	var want: Array[float] = [0.7, 1.3, 1.9, 2.5, 3.1, 3.1]
	check_eq(air_locks.size(), 6, "air locks")
	for k: int in mini(want.size(), air_locks.size()):
		_close(air_locks[k], want[k], 5e-7, "miss %d" % (k + 1))
	check_eq(air_s.misses, 6.0)
	check_eq(air_s.cause, "air")
	check_eq(air_s.streak, 6.0)
	var axes: Array = _mashed(_axes(), 6)
	var axes_s: FlyingBridge.BridgeState = axes[0]
	var axes_locks: Array[float] = axes[1]
	check_eq(axes_s.axe, 0.0)
	var want_axe: Array[float] = [1.3, 1.9, 2.5, 3.1, 3.7, 3.7]
	check_eq(axes_locks.size(), 6, "axe locks")
	for k: int in mini(want_axe.size(), axes_locks.size()):
		_close(axes_locks[k], want_axe[k], 5e-7, "axe %d" % (k + 1))
	check_eq(axes_s.cause, "axe")
	# The rule itself, as tuned: RECOIL (AXE_RECOIL) and MASH_STEP a miss in a row, MASH_MAX more at most.
	check_bits(FlyingBridge.miss_recoil("stone", 1, cfg), cfg["RECOIL"])
	check_bits(FlyingBridge.miss_recoil("axe", 1, cfg), cfg["AXE_RECOIL"])
	_close(FlyingBridge.miss_recoil("air", 99, cfg), float(cfg["RECOIL"]) + float(cfg["MASH_MAX"]), 5e-10, "capped")


## One miss, its wait out, then a drop `gap` (to a step) after the wait ran out.
func _gap_run(gap: float) -> FlyingBridge.BridgeState:
	var cfg: Dictionary = _short()
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
	FlyingBridge.step_bridge(s, _input(true, 0.0), DT, _always(0.5), cfg)
	check_eq(s.streak, 1.0)
	_wait_out(s, cfg)
	var free_at: float = s.free_at
	# The drop lands `gap` (to a step) after the wait ran out.
	while s.t + DT - free_at < gap:
		FlyingBridge.step_bridge(s, _still(), DT, _always(0.5), cfg)
	check_eq(FlyingBridge.step_bridge(s, _input(true, 0.0), DT, _always(0.5), cfg), ["air"] as Array[String])
	return s


func test_a_calm_drop_starts_the_count_again_one_sooner_than_mash_gap_after_the_wait_is_one_more_in_a_row() -> void:
	var cfg: Dictionary = _cfg()
	var calm: FlyingBridge.BridgeState = _gap_run(float(cfg["MASH_GAP"]) + 2.0 * DT)
	_close(calm.lock, float(cfg["RECOIL"]), 5e-10, "calm lock")
	check_eq(calm.streak, 1.0)
	var quick: FlyingBridge.BridgeState = _gap_run(float(cfg["MASH_GAP"]) - 2.0 * DT)
	_close(quick.lock, float(cfg["RECOIL"]) + float(cfg["MASH_STEP"]), 5e-10, "quick lock")
	check_eq(quick.streak, 2.0)
	check_eq(quick.misses, 2.0)


func test_a_bite_ends_the_run_a_tear_is_counted_and_is_no_miss_in_a_row() -> void:
	var cfg: Dictionary = _cfg()
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
	s.axe = 2
	s.axe_t = 99
	# Two misses in a row in the trough.
	FlyingBridge.step_bridge(s, _input(true, 0.0), DT, _always(0.5), cfg)
	_wait_out(s, cfg)
	FlyingBridge.step_bridge(s, _input(true, 0.0), DT, _always(0.5), cfg)
	check_eq([s.misses, s.streak, s.cause], [2.0, 2.0, "air"])
	_wait_out(s, cfg)
	# Then a bite on the left opening.
	s.t = _left_bite_time(cfg, s.t)
	check(FlyingBridge.step_bridge(s, _input(true, 0.0), DT, _always(0.5), cfg).has("bite"), "bite")
	check_eq([s.streak, s.cause], [0.0, ""])
	# Held, she tears loose.
	s.gust_t = 99
	var tore: bool = false
	var k: int = 0
	while k < 200 and not tore:
		s.needle = float(cfg["TEAR"]) + 0.1
		tore = FlyingBridge.step_bridge(s, _still(), DT, _always(0.5), cfg).has("tore")
		k += 1
	check_eq(tore, true)
	check_eq([s.tears, s.cause], [1.0, "tore"])
	check_bits(s.lock, cfg["RECOIL"])
	check_eq(FlyingBridge.bridge_mistakes(s), 3.0)
	# The next miss, however soon, waits RECOIL: the first in a row.
	_wait_out(s, cfg)
	var low: Callable = func(t: float) -> bool: return not FlyingBridge.tip_at(t + DT, cfg).at_tower
	s.t = _find_time(low, s.t)
	s.axe_t = 99
	check_eq(FlyingBridge.step_bridge(s, _input(true, 0.0), DT, _always(0.5), cfg), ["air"] as Array[String])
	check_bits(s.lock, cfg["RECOIL"])
	check_eq(s.streak, 1.0)
	check_eq(FlyingBridge.bridge_mistakes(s), s.misses + s.tears)
	check_eq(FlyingBridge.bridge_mistakes(s), 4.0)


## Players before the first bite, on the rules with the mash rule and without it (MASH_STEP 0, as
## before 2026-12-13), the same seeds: a masher pressing `rate` times a second (each gap 0.65 to
## 1.35 of it) from 0 to 2.5 s in, and an honest hand who from 0.5 to 2.5 s in, once the wait is
## over, looks 0.2 s ahead and, the end then due high against a free opening (within 0.8 of
## BITE_X), presses then, off by N(0, 0.1 s) (never sooner than 0.08 s). The mean time to the bite.
## (`rate` 0: the honest hand; the TS's player 'honest'.)
func _first_bite(cfg: Dictionary, rate: float, starts: int) -> float:
	var honest: bool = rate == 0.0
	var press_in: FlyingBridge.BridgeInput = _input(true, 0.0)
	var no_press: FlyingBridge.BridgeInput = _input(false, 0.0)
	var rnd: Callable = _always(0.5)
	var openings: Array = cfg["OPENINGS"]
	var bite_x: float = float(cfg["BITE_X"])
	var sum: float = 0.0
	for k: int in starts:
		var r: Rng = Rng.new(1000 + k)
		var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
		var next: float = r.range(0.5, 2.5) if honest else r.range(0, 2.5)
		var press_at: float = -1.0
		# A blind masher's worst start waits minutes at CRUSADER (measured up to 290 s): ten at most.
		var n: int = 0
		while n < 60 * 600 and s.phase == "drop":
			var press: bool = false
			if honest:
				if press_at < 0.0 and s.t >= next and s.lock <= 0.0:
					var tip: FlyingBridge.Tip = FlyingBridge.tip_at(s.t + 0.2, cfg)
					var o: float = FlyingBridge.nearest_opening(tip.x, openings)
					if tip.at_tower and o != s.axe and absf(tip.x - float(openings[int(o)])) < 0.8 * bite_x:
						var u: float = maxf(1e-12, r.next())
						var z: float = JsMath.sqrt(-2.0 * JsMath.log(u)) * JsMath.cos(2.0 * PI * r.next())
						press_at = s.t + maxf(0.08, 0.2 + 0.1 * z)
				if press_at >= 0.0 and s.t + DT >= press_at:
					press = true
					press_at = -1.0
			elif s.t + DT >= next:
				press = true
				next += (1.0 / rate) * r.range(0.65, 1.35)
			FlyingBridge.step_bridge(s, press_in if press else no_press, DT, rnd, cfg)
			n += 1
		check_eq(s.phase, "hold", "start %d" % k)
		sum += s.t
	return sum / starts


func test_measured_a_masher_waits_much_longer_for_the_bite_an_honest_hand_no_longer() -> void:
	for d: String in Config.DIFFICULTIES:
		var now: Dictionary = _at_level(d)
		var before: Dictionary = now.merged({"MASH_STEP": 0.0}, true)
		for rate: float in [15.0, 6.0, 3.0]:
			var ratio: float = _first_bite(now, rate, 200) / _first_bite(before, rate, 200)
			check(ratio >= (1.2 if d == "squire" else 1.8), "%s, mashing %s a second: %s" % [d, rate, ratio])
		var honest: float = absf(_first_bite(now, 0.0, 200) - _first_bite(before, 0.0, 200))
		check(honest <= 0.15, "%s, honest: %s" % [d, honest])


# --- the fixtures (area bridge_rules) --------------------------------------------------------------------------------

## Where `got` and `want` first differ ("" when they agree): Arrays item by item, numbers by their bits (any NaN equals
## any NaN), the rest exactly.
static func _diff(got: Variant, want: Variant, path: String) -> String:
	var gt: int = typeof(got)
	var wt: int = typeof(want)
	if (gt == TYPE_FLOAT or gt == TYPE_INT) and (wt == TYPE_FLOAT or wt == TYPE_INT):
		var a: float = float(got)
		var b: float = float(want)
		if (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b):
			return ""
		return "%s: %s, want %s" % [path, JsNumber.to_str(a), JsNumber.to_str(b)]
	if gt == TYPE_ARRAY and wt == TYPE_ARRAY:
		var ga: Array = got
		var wa: Array = want
		if ga.size() != wa.size():
			return "%s: %d items, want %d (%s, want %s)" % [path, ga.size(), wa.size(), str(ga), str(wa)]
		for k: int in ga.size():
			var d: String = _diff(ga[k], wa[k], "%s[%d]" % [path, k])
			if d != "":
				return d
		return ""
	if gt != wt or got != want:
		return "%s: %s, want %s" % [path, str(got), str(want)]
	return ""


## A config as the dump writes it: [[key, value], ...] in its key order.
static func _entries(cfg: Dictionary) -> Array:
	var out: Array = []
	for k: Variant in cfg:
		out.append([String(k), cfg[k]])
	return out


## A config from the dump's entries.
static func _from_entries(entries: Array) -> Dictionary:
	var out: Dictionary = {}
	for e: Array in entries:
		out[e[0]] = e[1]
	return out


func test_the_tuned_numbers_and_bridge_config_are_the_ts_in_its_key_order() -> void:
	var f: Dictionary = Fixtures.load("bridge_rules/config")
	check_eq(_diff(_entries(_cfg()), f["tuned"], "tuned"), "")
	for d: String in Config.DIFFICULTIES:
		var w: float = float(Config.DIFFICULTY.LEVELS[d]["BRIDGE_WINDOW"])
		check_bits(w, f["configs"][d][0], d)
		check_eq(_diff(_entries(FlyingBridge.bridge_config(_cfg(), w)), f["configs"][d][1], "bridgeConfig " + d), "")
	var odd: Array = f["odd"]
	check_eq(odd.size(), 5, "odd windows")
	for o: Array in odd:
		check_eq(_diff(_entries(FlyingBridge.bridge_config(_cfg(), o[0])), o[1], "bridgeConfig %s" % o[0]), "")
	# tuned() is fresh: changing what it gave changes nothing of the next.
	var a: Dictionary = _cfg()
	(a["OPENINGS"] as Array).append(9.0)
	a["BAND"] = 0.0
	check_eq(_diff(_entries(_cfg()), f["tuned"], "tuned again"), "")


func test_tip_at_is_the_ts_over_its_grid_and_odd_times_on_three_seas() -> void:
	var seas: Array = Fixtures.load("bridge_rules/tip")
	check_eq(seas.size(), 3, "seas")
	var n: int = 0
	for sea: Dictionary in seas:
		var cfg: Dictionary = _from_entries(sea["cfg"])
		for row: Array in sea["rows"]:
			var tip: FlyingBridge.Tip = FlyingBridge.tip_at(row[0], cfg)
			var at: String = "%s t %s" % [sea["name"], JsNumber.to_str(row[0])]
			check_near(tip.x, row[1], at + " x")
			check_near(tip.lift, row[2], at + " lift")
			check_eq(tip.at_tower, row[3], at + " atTower")
			check_eq(FlyingBridge.nearest_opening(tip.x, cfg["OPENINGS"]), row[4], at + " nearest")
			n += 1
	check_eq(n, 633 + 207 + 4, "rows")


func test_nearest_opening_is_the_ts_ties_keep_the_first() -> void:
	var rows: Array = Fixtures.load("bridge_rules/nearest")
	check_eq(rows.size(), 7 * 19, "rows")
	for row: Array in rows:
		check_eq(FlyingBridge.nearest_opening(row[1], row[0]), row[2], "%s at %s" % [str(row[0]), JsNumber.to_str(row[1])])


const _LETTER: Dictionary = {"bite": "b", "air": "a", "stone": "s", "axe": "x"}


func test_drop_at_is_the_ts_over_the_grid_at_each_difficulty_and_on_its_bounds() -> void:
	var f: Dictionary = Fixtures.load("bridge_rules/drop")
	var tuned: Dictionary = (Fixtures.load("bridge_rules/tip") as Array)[0]
	var ts: Array[float] = []
	for k: int in 621:
		ts.append(tuned["rows"][k][0])
	for d: String in Config.DIFFICULTIES:
		var cfg: Dictionary = _at_level(d)
		var text: String = ""
		for t: float in ts:
			for axe: float in [0.0, 1.0, 2.0]:
				var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
				s.t = t
				s.axe = axe
				text += str(_LETTER[FlyingBridge.drop_at(s, cfg)])
		var want: String = f["grid"][d]
		check_eq(text.length(), want.length(), d)
		for k: int in mini(text.length(), want.length()):
			if text[k] != want[k]:
				check(false, "%s: t %s, axe %d: %s, want %s" % [d, JsNumber.to_str(ts[floori(k / 3.0)]), k % 3, text[k], want[k]])
				break
	var states: Array = f["states"]
	check_eq(states.size(), 12, "states")
	for row: Array in states:
		var cfg: Dictionary = _from_entries(row[0])
		var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
		s.t = row[1]
		s.axe = row[2]
		check_eq(FlyingBridge.drop_at(s, cfg), row[3], "%s t %s axe %s" % [str(cfg["OPENINGS"]), row[1], row[2]])


func test_miss_recoil_bridge_mistakes_and_bridge_won_are_the_ts() -> void:
	var f: Dictionary = Fixtures.load("bridge_rules/recoil")
	var configs: Dictionary = {}
	for name: String in f["configs"]:
		configs[name] = _from_entries(f["configs"][name])
	check_eq(_diff(_entries(configs["tuned"]), _entries(_cfg()), "the tuned config"), "")
	var rows: Array = f["rows"]
	check_eq(rows.size(), 4 * 3 * 15, "rows")
	for row: Array in rows:
		check_bits(FlyingBridge.miss_recoil(row[0], row[1], configs[row[2]]), row[3],
			"%s %s %s" % [row[0], JsNumber.to_str(row[1]), row[2]])
	var tallies: Array = Fixtures.load("bridge_rules/tallies")
	check_eq(tallies.size(), 5 * 7, "tallies")
	for row: Array in tallies:
		var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(_cfg())
		s.misses = row[0]
		s.tears = row[1]
		s.crossed = row[2]
		var cfg: Dictionary = _cfg().merged({"CROSSERS": row[3]}, true)
		check_bits(FlyingBridge.bridge_mistakes(s), row[4], str(row))
		check_eq(FlyingBridge.bridge_won(s, cfg), row[5], str(row))


## A state row as the dump writes it (after the step and its events).
static func _state_row(s: FlyingBridge.BridgeState, cfg: Dictionary) -> Array:
	return [s.phase, s.t, s.lock, s.axe, s.axe_t, s.bit, s.needle, s.tear_t, s.cross_t, s.crossed, s.gust, s.gust_left,
		s.gust_t, s.misses, s.tears, s.streak, s.free_at, s.cause, FlyingBridge.bridge_won(s, cfg),
		FlyingBridge.bridge_mistakes(s)]


## A step's input from its letter: code = (haul + 3) * 2 + drop.
static func _decode(c: String) -> FlyingBridge.BridgeInput:
	var code: int = c.unicode_at(0) - 97
	return FlyingBridge.BridgeInput.new(code % 2 == 1, float((code >> 1) - 3))


## Where a run's row `got` and the dump's `want` first differ as a trace: the continuous fields within EPS, the rest
## exactly ("" when they agree).
static func _trace_diff(got: Array, want: Array, path: String) -> String:
	if got.size() != want.size():
		return "%s: %d fields, want %d" % [path, got.size(), want.size()]
	for k: int in got.size():
		if CONTINUOUS.has(k):
			var a: float = got[k]
			var b: float = want[k]
			if not ((is_nan(a) and is_nan(b)) or a == b or absf(a - b) <= EPS):
				return "%s[%d]: %s, want %s" % [path, k, JsNumber.to_str(a), JsNumber.to_str(b)]
		else:
			var d: String = _diff(got[k], want[k], "%s[%d]" % [path, k])
			if d != "":
				return d
	return ""


func test_the_runs_are_the_ts_step_by_step_with_the_same_draws_a_trace() -> void:
	var runs: Array = Fixtures.load("bridge_rules/runs")
	check_eq(runs.size(), 3 * 9, "runs")
	var won: int = 0
	var events: Dictionary = {}
	for run: Dictionary in runs:
		var label: String = "%s %s %s" % [run["name"], run["difficulty"], run["seed"]]
		var cfg: Dictionary = _at_level(run["difficulty"])
		var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
		var rng: Rng = Rng.new(run["seed"])
		var draws: Array = []
		var rnd: Callable = func() -> float:
			var x: float = rng.next()
			draws.append(x)
			return x
		var text: String = run["inputs"]
		var rows: Array = []
		var k: int = 0
		while k < text.length():
			var ev: Array[String] = FlyingBridge.step_bridge(s, _decode(text[k]), DT, rnd, cfg)
			for e: String in ev:
				events[e] = true
			if not ev.is_empty() or (k + 1) % EVERY == 0:
				rows.append([float(k + 1), ",".join(PackedStringArray(ev))] + _state_row(s, cfg))
			k += 1
		rows.append([float(k), "end"] + _state_row(s, cfg))
		if FlyingBridge.bridge_won(s, cfg):
			won += 1
		var want: Array = run["rows"]
		var bad: String = "" if rows.size() == want.size() else "%s: %d rows, want %d" % [label, rows.size(), want.size()]
		for r: int in mini(rows.size(), want.size()):
			if bad != "":
				break
			bad = _trace_diff(rows[r], want[r], "%s, row %d" % [label, r])
		check_eq(bad, "")
		check_eq(_diff(draws, run["draws"], label + ": the draws"), "")
	check(won >= 12, "%d runs won" % won)
	for e: String in ["axe-moved", "bite", "air", "stone", "axe", "gust", "crossed", "tore", "lashed"]:
		check(events.has(e), "an event %s in the runs" % e)


func test_the_made_up_runs_meet_every_bound_exactly_as_the_ts() -> void:
	var runs: Array = Fixtures.load("bridge_rules/made")
	check_eq(runs.size(), 14, "runs")
	for run: Dictionary in runs:
		var label: String = run["name"]
		var cfg: Dictionary = _from_entries(run["cfg"])
		var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
		# (The state set up by hand, as the dump's Object.assign: the TS's camelCase fields.)
		var setup: Dictionary = run["setup"]
		for key: String in setup:
			match key:
				"phase": s.phase = setup[key]
				"bit": s.bit = setup[key]
				"axeT": s.axe_t = setup[key]
				"needle": s.needle = setup[key]
				"tearT": s.tear_t = setup[key]
				"crossT": s.cross_t = setup[key]
				"crossed": s.crossed = setup[key]
				"gustT": s.gust_t = setup[key]
				"streak": s.streak = setup[key]
				_:
					check(false, "setup: %s" % key)
		var given: Array = run["draws"]
		var used: Array = [0]
		var rnd: Callable = func() -> float:
			var x: float = given[used[0]] if used[0] < given.size() else NAN
			used[0] += 1
			return x
		var text: String = run["inputs"]
		var want: Array = run["rows"]
		check_eq(text.length(), want.size(), label + ": steps")
		for k: int in mini(text.length(), want.size()):
			var ev: Array[String] = FlyingBridge.step_bridge(s, _decode(text[k]), run["dt"], rnd, cfg)
			var d: String = _diff([float(k + 1), ",".join(PackedStringArray(ev))] + _state_row(s, cfg), want[k],
				"%s, step %d" % [label, k + 1])
			check_eq(d, "")
			if d != "":
				break
		check_eq(used[0], given.size(), label + ": the draws used")
