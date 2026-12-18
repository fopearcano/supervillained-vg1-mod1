extends TestCase
## Port of tests/actionGames.test.ts. This file holds its describes "the siege ladders (systems/story/ladders.ts)", "the
## ladders board (ui/minigames/sideways.ts)", "the tug (systems/story/tug.ts): lost by design" and "the boat
## (systems/story/boat.ts)" (Ladders, Tug, Boat: godot/src/systems/story/{ladders,tug,boat}.gd; the board's layout:
## godot/src/ui/minigames/sideways.gd), each it() a test_* method; the action games package adds the describes "what the
## action boards say fits them" and "the action games in their scenes" (ActionGames: godot/src/story/minigames/
## action.gd; the hints: ui/minigames/action_hints.gd): the scenes' games found in their chapters' scripts as the TS
## finds them (`_minis_of`, its minisOf through Chapters.find_sub_level): 4.2 since phase 11's wave 3, 5.2 since
## phase 12 (ch5.gd), 7.1's row and 7.7's foot since phase 13 (ch7.gd: `minisOf('7.7').find((g) => g instanceof
## TugGame)`, the tug before the bridge); SCENE_GAMES keeps each scene's options as the table's keys, checked against
## the TS's chapters (fixture action_games/scenes, with the rough lines and the notices) and against the port's
## chapter (each scene's mini() step and its game's options).
## Where the TS hands the rules Math.random and no stone can come (noStones), a Rng's draws stand in (never drawn).
## Then the fixture checks (scripts/godot/dump/minigame_rules.dump.ts, area minigame_rules): `boat/runs`, `ladders/runs`
## (the stones' Rng draws in order, two a stone) and `tug/runs`, each a step-by-step trace with the TS's inputs, every
## field exactly (only + - * /, the comparisons, floor, min and max make them), and the configs per difficulty in the
## TS's key order; with made-up dyadic configs stepped by 1/64 s (the boat's and the ladders' bounds met exactly, the
## ladders from states set up by hand).

const DT: float = 1.0 / 60.0
## The upright views the ladders were measured at: from the narrowest the layouts are made for to a tall phone's 2x.
const LADDERS_UPRIGHT: Array = [[180, 291], [187, 302], [192, 310], [216, 400], [200, 430], [216, 480], [270, 643]]
## The tug's rows the fixture holds (the dump's ROWS_MAX: the first second of each run).
const ROWS_MAX: int = 60
## The views sideways (as tests/minigamesSideways.test.ts).
const SIDEWAYS: Array = [[430, 200], [480, 216], [523, 235], [341, 211], [320, 198]]


# --- the ladders -------------------------------------------------------------------------------------------------------

static func _no_stones(cfg: Dictionary) -> Dictionary:
	return cfg.merged({"FIRST_SPAWN": 1e9, "SPAWN": 1e9, "SPAWN_TOP": 1e9}, true)


static func _ladders(cfg: Dictionary = Ladders.tuned(), rungs: float = 16) -> Ladders.LaddersState:
	return Ladders.new_ladders(rungs, cfg)


static func _still() -> Ladders.LaddersInput:
	return Ladders.LaddersInput.new(false, 0.0)


static func _climbing() -> Ladders.LaddersInput:
	return Ladders.LaddersInput.new(true, 0.0)


## Logic steps (at 60 Hz) between two rungs at the fastest: CLIMB_GAP rounded up to whole steps.
static func _gap_steps() -> int:
	return int(ceilf(Config.STORY.LADDERS.CLIMB_GAP / DT - 1e-9))


## The TS's Math.random where no stone comes (never drawn there).
var _rng: Rng = Rng.new(99)


func _random() -> Callable:
	return _rng.next


func test_climbs_one_whole_rung_a_press_at_most_one_every_climb_gap_and_is_won_at_the_top() -> void:
	var cfg: Dictionary = _no_stones(Ladders.tuned())
	var s: Ladders.LaddersState = _ladders(cfg)
	var t: float = 0.0
	while not Ladders.ladders_won(s) and t < 10.0:
		Ladders.step_ladders(s, _climbing(), DT, _random(), cfg)
		t += DT
		check(floorf(s.rung) == s.rung, "a whole rung")
	check_eq(s.rung, 16.0)
	# Pressed every step, a rung each CLIMB_GAP rounded up to whole steps (12: five rungs a second).
	check_eq(_gap_steps(), 12)
	# toBeCloseTo(x, 6): within 5e-7.
	check_abs(t, (15 * _gap_steps() + 1) * DT, 5e-7)


## Steps `n` times, pressing on the steps (counted from 1) `presses` names; the rung after each step.
func _run(s: Ladders.LaddersState, n: int, presses: Callable, cfg: Dictionary) -> Array:
	var rungs: Array = []
	for k: int in range(1, n + 1):
		Ladders.step_ladders(s, _climbing() if presses.call(k) else _still(), DT, _random(), cfg)
		rungs.append(s.rung)
	return rungs


func _rungs_at(every: int, cfg: Dictionary) -> float:
	var s: Ladders.LaddersState = _ladders(cfg, 999)
	_run(s, 360, func(k: int) -> bool: return (k - 1) % every == 0, cfg)
	return s.rung


func test_a_press_made_too_soon_is_kept_for_when_the_gap_ends_one_at_most_and_never_one_made_during_a_hit() -> void:
	var cfg: Dictionary = _no_stones(Ladders.tuned())
	var G: int = _gap_steps()
	# Pressed on step 1 (a rung) and step 3, too soon: the second rung comes on its own, GAP_STEPS later.
	var a: Ladders.LaddersState = _ladders(cfg)
	var up: Array = _run(a, 30, func(k: int) -> bool: return k == 1 or k == 3, cfg)
	check_eq(up[0], 1.0)
	check_eq(up[G - 1], 1.0)
	check_eq(up[G], 2.0)
	check_eq(a.rung, 2.0)
	# Two presses too soon (steps 3 and 5) are kept as one.
	var b: Ladders.LaddersState = _ladders(cfg)
	_run(b, 30, func(k: int) -> bool: return k == 1 or k == 3 or k == 5, cfg)
	check_eq(b.rung, 2.0)
	# A press in the step a stone hits him, or while it reels him, is dropped.
	var c: Ladders.LaddersState = _ladders(cfg)
	c.rung = 6
	c.stones.append(Ladders.Stone.new(c.lane, c.rung + float(cfg["HIT_ABOVE"]), 0.0))
	c.climb_t = 1
	check_eq(Ladders.step_ladders(c, _climbing(), DT, _random(), cfg), ["hit"] as Array[String])
	check_eq(c.queued, false)
	_run(c, 10, func(_k: int) -> bool: return true, cfg)
	_run(c, 120, func(_k: int) -> bool: return false, cfg)
	check_eq(c.rung, 6.0 - float(cfg["SLIDE_RUNGS"]))
	# A thumb faster than the pace climbs at the pace, never slower (a press inside the gap used to
	# be lost: at about 9 a second it climbed slower than at 7).
	var pace: float = _rungs_at(G, cfg)
	check_eq(pace, 30.0)
	for every: int in range(1, G + 1):
		check(absf(_rungs_at(every, cfg) - pace) <= 1.0, "every %d steps" % every)
	check(_rungs_at(G + 2, cfg) < pace - 1.0, "slower past the gap")


func test_changes_ladder_within_the_three_whatever_the_presses() -> void:
	var s: Ladders.LaddersState = _ladders(_no_stones(Ladders.tuned()))
	Ladders.step_ladders(s, Ladders.LaddersInput.new(false, -1.0), DT, _random(), Ladders.tuned())
	check_eq(s.lane, 0.0)
	Ladders.step_ladders(s, Ladders.LaddersInput.new(false, -3.0), DT, _random(), Ladders.tuned())
	check_eq(s.lane, 0.0)
	Ladders.step_ladders(s, Ladders.LaddersInput.new(false, 5.0), DT, _random(), Ladders.tuned())
	check_eq(s.lane, Ladders.LADDER_LANES - 1.0)


## Climbs to `rung`, then holds still with a stone starting FALL_FROM over him on his ladder: the steps until it hits.
func _hit_by(s: Ladders.LaddersState, cfg: Dictionary, rung: float) -> int:
	while s.rung < rung:
		Ladders.step_ladders(s, _climbing(), DT, _random(), cfg)
	s.stones.append(Ladders.Stone.new(s.lane, s.rung + float(cfg["FALL_FROM"]), cfg["WARN"]))
	for k: int in range(1, 600):
		if Ladders.step_ladders(s, _still(), DT, _random(), cfg).has("hit"):
			return k
	return -1


func test_a_stone_falls_in_rungs_its_fall_takes_as_long_low_or_high_on_the_wall_and_slides_him_down_whole_rungs() -> void:
	var cfg: Dictionary = _no_stones(Ladders.tuned())
	var a: Ladders.LaddersState = _ladders(cfg, 99)
	var at: Array[int] = []
	for rung: float in [0.0, 9.0, 60.0]:
		at.append(_hit_by(a, cfg, 9) if rung == 9.0 else _hit_by(_ladders(cfg, 99), cfg, rung))
	check(at[1] > 0, "hit")
	check_eq(at[0], at[1])
	check_eq(at[2], at[1])
	# toBeCloseTo(x, 0): within 0.5.
	check_abs((at[1] * DT - float(cfg["WARN"])) * float(cfg["STONE_SPEED"]),
		float(cfg["FALL_FROM"]) - float(cfg["HIT_ABOVE"]) - float(cfg["HIT_REACH"]), 0.5)
	check_eq(a.hits, 1.0)
	# Down SLIDE_RUNGS whole rungs, drawn sliding from where he was.
	check_eq(a.rung, 9.0 - float(cfg["SLIDE_RUNGS"]))
	check(Ladders.ladders_height(a, cfg) > a.rung, "sliding")
	check(Ladders.ladders_height(a, cfg) <= 9.0, "from where he was")
	# No climbing while he slides and reels; then he stands on a whole rung and climbs again.
	for k: int in int(ceilf(float(cfg["HIT_TIME"]) / DT)) - 2:
		Ladders.step_ladders(a, _climbing(), DT, _random(), cfg)
	check_eq(a.rung, 9.0 - float(cfg["SLIDE_RUNGS"]))
	check_bits(Ladders.ladders_height(a, cfg), a.rung)
	for k: int in 4:
		Ladders.step_ladders(a, _climbing(), DT, _random(), cfg)
	check_eq(a.rung, 10.0 - float(cfg["SLIDE_RUNGS"]))


func test_a_stone_starts_fall_from_rungs_over_him_on_every_rung_the_rules_read_nothing_of_the_board() -> void:
	var cfg: Dictionary = Ladders.tuned().merged({"FIRST_SPAWN": DT / 2.0}, true)
	for rung: float in [0.0, 7.0, 50.0]:
		var s: Ladders.LaddersState = _ladders(cfg, 99)
		s.rung = rung
		Ladders.step_ladders(s, _still(), DT, func() -> float: return 0.5, cfg)
		check_eq(s.stones.size(), 1, "%s" % rung)
		if s.stones.size() == 1:
			check_bits(s.stones[0].r, rung + float(cfg["FALL_FROM"]), "%s" % rung)
			check_eq(s.stones[0].lane, 1.0)


func test_he_never_climbs_through_a_stone_a_rung_up_is_more_than_its_reach_so_the_whole_way_of_the_step_counts() -> void:
	var cfg: Dictionary = _no_stones(Ladders.tuned())
	var fall: float = float(cfg["STONE_SPEED"]) * DT
	# Just over its reach before the step, wherever in the step's fall (plus his rung) it lands.
	for k: int in 21:
		var s: Ladders.LaddersState = _ladders(cfg)
		s.rung = 5
		var over: float = float(cfg["HIT_REACH"]) + 1e-6 + (float(k) / 20.0) * (fall + 1.0)
		s.stones.append(Ladders.Stone.new(s.lane, s.rung + float(cfg["HIT_ABOVE"]) + over, 0.0))
		var ev: Array[String] = Ladders.step_ladders(s, _climbing(), DT, _random(), cfg)
		var hits: bool = over - fall - 1.0 < float(cfg["HIT_REACH"])
		check_eq(ev.has("hit"), hits, "%s" % over)


## The stones that come in 30 s while he holds still on `rung` (out of the way of lane 1, where they all fall).
func _spawns(rung: float) -> float:
	var cfg: Dictionary = Ladders.tuned()
	var t: Ladders.LaddersState = _ladders(cfg, 99)
	t.rung = rung
	t.lane = 0
	var draws: Array[int] = [0]
	var rnd: Callable = func() -> float:
		draws[0] += 1
		return 0.5
	for k: int in 30 * 60:
		Ladders.step_ladders(t, _still(), DT, rnd, cfg)
	check_eq(t.rung, rung)
	# Two draws a stone: its gap, then its ladder.
	return draws[0] / 2.0


func test_stones_come_faster_higher_up_spawn_at_the_foot_to_spawn_top_at_the_top() -> void:
	var cfg: Dictionary = Ladders.tuned()
	var s: Ladders.LaddersState = _ladders(cfg, 99)
	check_bits(Ladders.ladders_spawn_gap(s, cfg), cfg["SPAWN"])
	s.rung = 33
	# toBeCloseTo(x, 9): within 5e-10.
	check_abs(Ladders.ladders_spawn_gap(s, cfg), float(cfg["SPAWN"]) + (float(cfg["SPAWN_TOP"]) - float(cfg["SPAWN"])) / 3.0, 5e-10)
	s.rung = 99
	check_abs(Ladders.ladders_spawn_gap(s, cfg), cfg["SPAWN_TOP"], 5e-10)
	check(float(cfg["SPAWN_TOP"]) < float(cfg["SPAWN"]), "SPAWN_TOP < SPAWN")
	check(_spawns(98) > 1.8 * _spawns(0), "nearly twice the stones at the top")


func test_counts_the_stones_taken_one_a_hit_the_measure_laddersgame_tally_reports() -> void:
	var cfg: Dictionary = _no_stones(Ladders.tuned())
	var s: Ladders.LaddersState = _ladders(cfg, 99)
	s.rung = 20
	check_eq(s.hits, 0.0)
	for n: float in [1.0, 2.0]:
		s.stones.append(Ladders.Stone.new(s.lane, s.rung + float(cfg["HIT_ABOVE"]), 0.0))
		check_eq(Ladders.step_ladders(s, _still(), DT, _random(), cfg), ["hit"] as Array[String])
		check_eq(s.hits, n)
		for k: int in int(ceilf(float(cfg["HIT_TIME"]) / DT)) + 1:
			Ladders.step_ladders(s, _still(), DT, _random(), cfg)
	check_eq(s.rung, 20.0 - 2.0 * float(cfg["SLIDE_RUNGS"]))


## Every field of a state, its stones' too (the TS's JSON.stringify(s)).
static func _snapshot(s: Ladders.LaddersState) -> Array:
	var stones: Array = []
	for f: Ladders.Stone in s.stones:
		stones.append([f.lane, f.r, f.warn])
	return [s.rungs, s.lane, s.rung, s.slide, s.slide_from, s.hit_t, s.climb_t, s.queued, s.spawn_t, stones, s.hits]


static func _seeded_run(seed_value: float) -> Array:
	var r: Rng = Rng.new(seed_value)
	var s: Ladders.LaddersState = _ladders()
	for k: int in 600:
		Ladders.step_ladders(s, Ladders.LaddersInput.new(k % 9 == 0, 0.0), DT, r.next, Ladders.tuned())
	return _snapshot(s)


func test_the_same_random_numbers_bring_the_same_stones() -> void:
	check_eq(_seeded_run(7), _seeded_run(7))
	check(_seeded_run(7) != _seeded_run(8), "another seed, other stones")


func test_options_difficulty_the_first_stone_and_every_next_one_later_for_a_squire_sooner_for_a_crusader() -> void:
	var at: Dictionary = {}
	for d: String in Config.DIFFICULTIES:
		var cfg: Dictionary = Ladders.ladders_config(Ladders.tuned(), Config.DIFFICULTY.LEVELS[d]["LADDERS_SPAWN"])
		var s: Ladders.LaddersState = _ladders(cfg)
		var k: int = 0
		while s.stones.is_empty():
			Ladders.step_ladders(s, _still(), DT, func() -> float: return 0.5, cfg)
			k += 1
		at[d] = k * DT
	# toBeCloseTo(x, 1): within 0.05.
	check_abs(at["knight"], Config.STORY.LADDERS.FIRST_SPAWN, 0.05)
	check(at["squire"] > at["knight"], "later for a squire")
	check(at["crusader"] < at["knight"], "sooner for a crusader")
	var k: Dictionary = Ladders.ladders_config(Ladders.tuned(), Config.DIFFICULTY.LEVELS["knight"]["LADDERS_SPAWN"])
	check_eq(k, Ladders.tuned())
	check_bits(Ladders.ladders_config(Ladders.tuned(), 0.8)["SPAWN"], Config.STORY.LADDERS.SPAWN * 0.8)
	check_bits(Ladders.ladders_config(Ladders.tuned(), 0.8)["SPAWN_TOP"], Config.STORY.LADDERS.SPAWN_TOP * 0.8)
	# Never their speed: a stone's warning is the same at every level.
	check_bits(Ladders.ladders_config(Ladders.tuned(), 0.8)["STONE_SPEED"], Config.STORY.LADDERS.STONE_SPEED)


# --- describe('the ladders board (ui/minigames/sideways.ts)') ----------------------------------------------------------

func test_no_board_shows_more_than_ladder_room_rungs_over_him_the_same_on_every_rung_so_a_stone_warns_as_long_everywhere() -> void:
	var cfg: Dictionary = Ladders.tuned()
	check_bits(Sideways.LADDER_ROOM, float(cfg["FALL_FROM"]) - float(cfg["CLEAR"]))
	var boards: Array = []
	for wh: Array in LADDERS_UPRIGHT:
		for hud: float in [40.0, 50.0, 56.0, 76.0, 95.0]:
			boards.append(["%d x %d (HUD %d)" % [wh[0], wh[1], hud], Sideways.ladders_upright(wh[0], wh[1], hud)])
	for wh: Array in SIDEWAYS:
		boards.append(["%d x %d" % [wh[0], wh[1]], Sideways.ladders_sideways(wh[0], wh[1])])
	for pair: Array in boards:
		var at: String = pair[0]
		var L: Sideways.LaddersLayout = pair[1]
		var room: float = Sideways.ladders_view_top(L, 0.0)
		for height: int in 100:
			# A stone starts FALL_FROM over him: at least CLEAR over the band's foot.
			check(Sideways.ladders_view_top(L, height) + float(cfg["CLEAR"]) <= height + float(cfg["FALL_FROM"]) + 1e-9,
				"%s %d" % [at, height])
			# toBeCloseTo(room, 9): within 5e-10.
			check_abs(Sideways.ladders_view_top(L, height) - height, room, 5e-10, "%s %d" % [at, height])
		# Room to see a stone come (at least 4 rungs), him above the bar, and two rungs from the top
		# (97 of 99) the battlements, 40 px over the top rung, whole under the band.
		check(L.base - L.cover >= 4.0 * Sideways.LADDER_STEP, at)
		check(L.base + 4.0 < L.bar.y, at)
		check(Sideways.ladders_rung_y(L, 97.0, 99.0) - 40.0 >= L.cover, at)
	# Upright he stands at most LADDER_ROOM rungs under the band (the default view: 256, not h - 70);
	# sideways where he always stood.
	check_eq(Sideways.ladders_upright(216, 400, 50).base, 256.0)
	check_eq(Sideways.ladders_upright(192, 310, 50).base, 240.0)
	check_eq(Sideways.ladders_sideways(430, 200).base, 154.0)
	for wh: Array in SIDEWAYS:
		check_eq(Sideways.ladders_sideways(wh[0], wh[1]).base, float(wh[1]) - 46.0, "%d x %d" % [wh[0], wh[1]])


# --- describe('the tug (systems/story/tug.ts): lost by design') --------------------------------------------------------

## Seconds until it is lost, pressing `rate` times a second (60: once every step).
func _lost_after(rate: float) -> float:
	var s: Tug.TugState = Tug.new_tug()
	var owed: float = 0.0
	for k: int in range(1, 60 * 120):
		owed += rate * DT
		var pulls: float = floorf(owed)
		owed -= pulls
		Tug.step_tug(s, pulls, DT, Tug.tuned())
		if not (s.pos >= Config.STORY.TUG.MIN):
			check(false, "rate %s, step %d: pos %s under MIN" % [rate, k, s.pos])
		if Tug.tug_lost(s):
			return k * DT
	return INF


func test_is_lost_at_any_human_rate_of_pressing_later_the_faster_he_presses() -> void:
	var idle: float = _lost_after(0.0)
	var pilot: float = _lost_after(Config.STORY.PILOT.TUG_TAPS)
	var fast: float = _lost_after(14.0)
	var every_step: float = _lost_after(60.0)
	check(idle < 6.0, "idle %s" % idle)
	check(pilot > idle, "pilot %s" % pilot)
	check(fast > pilot, "fast %s" % fast)
	check(fast < 25.0, "fast %s" % fast)
	check(every_step < 60.0, "every step %s" % every_step)


func test_remembers_the_last_press_the_oar_and_the_rope_move_with_it() -> void:
	var s: Tug.TugState = Tug.new_tug()
	Tug.step_tug(s, 0.0, DT, Tug.tuned())
	check_eq(s.last_pull, -1.0)
	Tug.step_tug(s, 2.0, DT, Tug.tuned())
	check_bits(s.last_pull, s.t)


# --- describe('the boat (systems/story/boat.ts)') ----------------------------------------------------------------------

## Steps of `seconds` without a stroke.
static func _wait(s: Boat.BoatState, seconds: float, cfg: Dictionary = Boat.tuned()) -> Array[String]:
	var ev: Array[String] = []
	for k: int in int(JsMath.round(seconds / DT)):
		ev.append_array(Boat.step_boat(s, 0.0, DT, cfg))
	return ev


func test_strokes_min_gap_apart_bring_it_alongside_several_presses_in_one_step_count_once() -> void:
	var B: Dictionary = Boat.tuned()
	var s: Boat.BoatState = Boat.new_boat()
	var strokes: int = 0
	while not Boat.boat_won(s) and strokes < 100:
		check_eq(Boat.boat_ready(s, B), true)
		check_eq(Boat.step_boat(s, 3.0, DT, B), ["stroke"] as Array[String])
		strokes += 1
		_wait(s, float(B["MIN_GAP"]) + 0.02)
	check_eq(strokes, int(ceilf(1.0 / float(B["STROKE"]))))
	check_bits(s.water, 0.0)


func test_a_stroke_too_soon_puts_water_in_instead_and_the_water_drains() -> void:
	var B: Dictionary = Boat.tuned()
	var s: Boat.BoatState = Boat.new_boat()
	Boat.step_boat(s, 1.0, DT, B)
	check_eq(Boat.boat_ready(s, B), false)
	check_eq(Boat.step_boat(s, 1.0, DT, B), ["splash"] as Array[String])
	# toBeCloseTo(x, 9): within 5e-10.
	check_abs(s.progress, B["STROKE"], 5e-10)
	check_abs(s.water, float(B["SPLASH"]) - float(B["DRAIN"]) * DT, 5e-10)
	_wait(s, 1.0)
	check(s.water < float(B["SPLASH"]) - float(B["DRAIN"]) * 0.9, "drained")


func test_a_full_boat_swamps_half_the_way_lost_and_strokes_do_not_count_while_it_is_bailed_out() -> void:
	var B: Dictionary = Boat.tuned()
	var s: Boat.BoatState = Boat.new_boat()
	s.progress = 0.8
	s.last_stroke = 0
	var ev: Array[String] = []
	var guard: int = 0
	while not ev.has("swamped") and guard < 10000:
		ev.append_array(Boat.step_boat(s, 1.0, DT, B))
		guard += 1
	check_abs(s.progress, 0.8 + 0.0 - float(B["SWAMP_LOSS"]), 5e-10)
	check_bits(s.water, 0.0)
	# toBeCloseTo(1, 1): within 0.05.
	check_abs(Boat.boat_water_shown(s, B), 1.0, 0.05)
	var before: float = s.progress
	var during: Array[String] = []
	for k: int in floori(float(B["SWAMP_TIME"]) / DT) - 1:
		during.append_array(Boat.step_boat(s, 1.0, DT, B))
	check_eq(during, [] as Array[String])
	check_bits(s.progress, before)
	# Bailed out: strokes count again.
	var after: Array[String] = _wait(s, 0.1)
	check_eq(after, ["afloat"] as Array[String])
	check_eq(Boat.boat_ready(s, B), true)
	check_eq(Boat.step_boat(s, 1.0, DT, B), ["stroke"] as Array[String])


class Crossing:
	extends RefCounted
	var s: Boat.BoatState
	var swamped: int = 0


## A crossing with a stroke every `every(t)` s (at most a minute): the boat, and the 'swamped' events seen.
static func _cross(every: Callable) -> Crossing:
	var B: Dictionary = Boat.tuned()
	var c: Crossing = Crossing.new()
	c.s = Boat.new_boat()
	var last: float = -9.0
	var k: int = 0
	while not Boat.boat_won(c.s) and k < 60 * 60:
		var t: float = k * DT
		var press: bool = t - last >= float(every.call(t)) - 1e-9
		if press:
			last = t
		for e: String in Boat.step_boat(c.s, 1.0 if press else 0.0, DT, B):
			if e == "swamped":
				c.swamped += 1
		k += 1
	return c


func test_counts_the_times_it_swamps_its_tally_none_for_strokes_min_gap_apart() -> void:
	var steady: Crossing = _cross(func(_t: float) -> float: return 0.45)
	check_eq(Boat.boat_won(steady.s), true)
	check_eq(steady.s.swamps, 0.0)
	# Mashed for 1.5 s (a stroke every 0.1 s), then calmer: it swamps, once per 'swamped'.
	var mashed: Crossing = _cross(func(t: float) -> float: return 0.1 if t < 1.5 else 0.5)
	check_eq(Boat.boat_won(mashed.s), true)
	check(mashed.s.swamps >= 1.0, "it swamps")
	check_eq(mashed.s.swamps, float(mashed.swamped))


static func _splash(d: String) -> float:
	var cfg: Dictionary = Boat.boat_config(Boat.tuned(), Config.DIFFICULTY.LEVELS[d]["BOAT_SPLASH"])
	var s: Boat.BoatState = Boat.new_boat()
	Boat.step_boat(s, 1.0, DT, cfg)
	Boat.step_boat(s, 1.0, DT, cfg)
	return s.water


func test_options_difficulty_a_stroke_too_soon_puts_in_less_water_for_a_squire_more_for_a_crusader() -> void:
	check(_splash("squire") < _splash("knight"), "less for a squire")
	check(_splash("crusader") > _splash("knight"), "more for a crusader")
	check_eq(Boat.boat_config(Boat.tuned(), Config.DIFFICULTY.LEVELS["knight"]["BOAT_SPLASH"]), Boat.tuned())


# --- Godot: the fixtures ----------------------------------------------------------------------------------------------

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


## A made-up config from the dump's entries.
static func _made_up(entries: Array) -> Dictionary:
	var out: Dictionary = {}
	for e: Array in entries:
		out[e[0]] = e[1]
	return out


## A config as the dump writes it: [[key, value], ...] in its key order.
static func _entries(cfg: Dictionary) -> Array:
	var out: Array = []
	for k: Variant in cfg:
		out.append([String(k), cfg[k]])
	return out


static func _boat_row(strokes: float, s: Boat.BoatState, cfg: Dictionary, ev: Array[String]) -> Array:
	return [strokes, s.t, s.progress, s.water, s.last_stroke, s.swamped_t, s.swamps, Boat.boat_ready(s, cfg),
		Boat.boat_water_shown(s, cfg), Boat.boat_won(s), ",".join(PackedStringArray(ev))]


func test_the_boat_runs_are_the_ts_step_by_step() -> void:
	var f: Dictionary = Fixtures.load("minigame_rules/boat/runs")
	for d: String in Config.DIFFICULTIES:
		var cfg: Dictionary = Boat.boat_config(Boat.tuned(), Config.DIFFICULTY.LEVELS[d]["BOAT_SPLASH"])
		check_eq(_diff(_entries(cfg), f["configs"][d], "boatConfig " + d), "")
	var runs: Array = f["runs"]
	check_eq(runs.size(), 1 + 2 * 3 + 2, "runs")
	for run: Dictionary in runs:
		var cfg: Dictionary = _made_up(run["cfg"]) if run.has("cfg") \
			else Boat.boat_config(Boat.tuned(), Config.DIFFICULTY.LEVELS[run["difficulty"]]["BOAT_SPLASH"])
		var dt: float = run.get("dt", DT)
		var s: Boat.BoatState = Boat.new_boat()
		var rows: Array = run["rows"]
		for k: int in rows.size():
			var strokes: float = rows[k][0]
			var d: String = _diff(_boat_row(strokes, s, cfg, Boat.step_boat(s, strokes, dt, cfg)), rows[k],
				"%s %s, step %d" % [run["name"], run["difficulty"], k + 1])
			check_eq(d, "")
			if d != "":
				break


static func _ladders_row(input: Ladders.LaddersInput, s: Ladders.LaddersState, cfg: Dictionary, ev: Array[String]) -> Array:
	var stones: Array = []
	for f: Ladders.Stone in s.stones:
		stones.append([f.lane, f.r, f.warn])
	return [input.climb, input.moves, ",".join(PackedStringArray(ev)), s.lane, s.rung, s.slide, s.slide_from, s.hit_t,
		s.climb_t, s.queued, s.spawn_t, s.hits, Ladders.ladders_height(s, cfg), Ladders.ladders_spawn_gap(s, cfg),
		Ladders.ladders_won(s), stones]


func test_the_ladders_runs_are_the_ts_step_by_step_with_the_same_draws() -> void:
	var f: Dictionary = Fixtures.load("minigame_rules/ladders/runs")
	for d: String in Config.DIFFICULTIES:
		var cfg: Dictionary = Ladders.ladders_config(Ladders.tuned(), Config.DIFFICULTY.LEVELS[d]["LADDERS_SPAWN"])
		check_eq(_diff(_entries(cfg), f["configs"][d], "laddersConfig " + d), "")
	var runs: Array = f["runs"]
	check_eq(runs.size(), 4 + 9, "runs")
	var hits: int = 0
	for run: Dictionary in runs:
		var cfg: Dictionary = _made_up(run["cfg"]) if run.has("cfg") \
			else Ladders.ladders_config(Ladders.tuned(), Config.DIFFICULTY.LEVELS[run["difficulty"]]["LADDERS_SPAWN"])
		var dt: float = run.get("dt", DT)
		var s: Ladders.LaddersState = Ladders.new_ladders(run["rungs"], cfg)
		# (A made-up run's state set up by hand, as the dump's Object.assign: the TS's camelCase fields.)
		var setup: Dictionary = run.get("setup", {})
		for key: String in setup:
			match key:
				"rung": s.rung = setup[key]
				"lane": s.lane = setup[key]
				"slide": s.slide = setup[key]
				"slideFrom": s.slide_from = setup[key]
				"hitT": s.hit_t = setup[key]
				"climbT": s.climb_t = setup[key]
				"queued": s.queued = setup[key]
				"spawnT": s.spawn_t = setup[key]
				"hits": s.hits = setup[key]
				"stones":
					for st: Array in setup[key]:
						s.stones.append(Ladders.Stone.new(st[0], st[1], st[2]))
				_:
					check(false, "setup: %s" % key)
		var rng: Rng = Rng.new(run["seed"])
		var draws: Array = []
		var rnd: Callable = func() -> float:
			var x: float = rng.next()
			draws.append(x)
			return x
		var rows: Array = run["rows"]
		var label: String = "%s %s" % [run["name"], run["difficulty"]]
		for k: int in rows.size():
			var input: Ladders.LaddersInput = Ladders.LaddersInput.new(rows[k][0], rows[k][1])
			var ev: Array[String] = Ladders.step_ladders(s, input, dt, rnd, cfg)
			if ev.has("hit"):
				hits += 1
			var d: String = _diff(_ladders_row(input, s, cfg, ev), rows[k], "%s, step %d" % [label, k + 1])
			check_eq(d, "")
			if d != "":
				break
		check_eq(_diff(draws, run["draws"], label + ": the draws"), "")
	check(hits >= 4, "%d hits in the runs" % hits)


func test_the_tug_runs_are_the_ts_step_by_step() -> void:
	var runs: Array = Fixtures.load("minigame_rules/tug/runs")
	check_eq(runs.size(), 6, "runs")
	for run: Dictionary in runs:
		var rate: float = run["rate"]
		var s: Tug.TugState = Tug.new_tug()
		var owed: float = 0.0
		var lost_at: Variant = null
		var rows: Array = []
		for k: int in range(1, 60 * 120):
			owed += rate * DT
			var pulls: float = floorf(owed)
			owed -= pulls
			Tug.step_tug(s, pulls, DT, Tug.tuned())
			if rows.size() < ROWS_MAX:
				rows.append([s.t, s.pos, s.last_pull, pulls])
			if Tug.tug_lost(s):
				lost_at = float(k)
				break
		var label: String = "rate %s" % JsNumber.to_str(rate)
		check_eq(_diff(rows, run["rows"], label), "")
		check_eq(lost_at, run["lostAt"], label + ": lost at")
		check_eq(_diff([s.t, s.pos, s.last_pull], run["end"], label + ": the end"), "")


# --- the action games package: describe('what the action boards say fits them') ----------------------------------------
# (story/minigames/action.gd: ActionGames; the hints: ui/minigames/action_hints.gd; the boards' layouts: sideways.gd.)

## The views upright (the narrowest, the default, a tall phone, then the widest: a tall phone's 2x, a window under the 2x
## and 3x gaps, core/app/display.gd): the TS's UPRIGHT (SIDEWAYS, above, is its sideways views).
const UPRIGHT: Array = [[192, 310], [216, 400], [200, 430], [234, 506], [270, 437], [270, 643]]


## Lines of `text` wrapped at `max_chars` letters, as the pixel font does (PixelText's layout_lines: runs of spaces
## collapse).
static func _wrap(text: String, max_chars: int) -> Array[String]:
	var out: Array[String] = []
	for para: String in text.split("\n"):
		var line: String = ""
		for word: String in para.split(" ", false):
			if line != "" and line.length() + 1 + word.length() > max_chars:
				out.append(line)
				line = word
			else:
				line = "%s %s" % [line, word] if line != "" else word
		out.append(line)
	return out


## The letters of the 8-px font a wrap width holds.
static func _chars(px: float) -> int:
	return floori(px / 8.0)


func test_the_ladders_the_count_and_the_hint_in_two_lines_of_the_bar_upright_the_zones_named_sideways() -> void:
	# Two lines at every width a phone held upright gives (192 to 270 logical px; from 180, the
	# narrowest the layouts are made for), broken between the two instructions and never inside
	# one, the count at the head or the tail, and in the same place from 0/n to n/n (it does not jump
	# line as the count gains a digit), up to 99/99: the most rungs a climb can have.
	var bad: int = 0
	for rungs: int in [16, 99]:
		for w: int in range(180, 271):
			var max_chars: int = _chars(w - 16)
			for touch: bool in [true, false]:
				var climb: String = "TAP MIDDLE: CLIMB" if touch else "UP / SPACE: CLIMB"
				var side: String = "SIDES: LADDER" if touch else "< >: LADDER"
				var heads: Dictionary = {}
				for n: int in rungs + 1:
					var count: String = "%d/%d" % [n, rungs]
					var lines: Array[String] = _wrap(ActionHints.ladders_info(touch, n, rungs, max_chars), max_chars)
					var ok: bool = lines.size() == 2 and ((lines[0] == "%s %s" % [count, climb] and lines[1] == side)
						or (lines[0] == climb and lines[1] == "%s %s" % [side, count]))
					if not ok and bad < 10:
						bad += 1
						check(false, "%d %s %d: %s" % [w, touch, n, str(lines)])
					if not lines.is_empty():
						heads[lines[0].begins_with(count)] = true
				check_eq(heads.size(), 1, "%d %s" % [w, touch])
	# The default capture (216 px) has the count first.
	check_eq(ActionHints.ladders_info(true, 3, 16, _chars(216 - 16)), "3/16 TAP MIDDLE: CLIMB\nSIDES: LADDER")
	check(ActionHints.ladders_info(true, 3, 16, 25).contains("TAP"), "TAP")
	check(ActionHints.ladders_info(false, 3, 16, 25).contains("SPACE"), "SPACE")
	check(not ActionHints.ladders_info(false, 3, 16, 25).contains("TAP"), "no TAP")
	for wh: Array in SIDEWAYS:
		var zones: Array[Depth.Rect] = Sideways.ladders_sideways(wh[0], wh[1]).zones
		var at: String = "%d x %d" % [wh[0], wh[1]]
		for touch: bool in [true, false]:
			check(ActionHints.ladders_climb_zone(touch, 99, 99).length() * 8 <= zones[1].w - 4.0, at)
		check(ActionHints.LADDER_ZONE_NAMES[0].length() * 8 <= zones[0].w - 4.0, at)
		check(ActionHints.LADDER_ZONE_NAMES[1].length() * 8 <= zones[2].w - 4.0, at)


func test_the_boat_one_line_of_caption_on_every_view_by_input_and_each_bar_named() -> void:
	for touch: bool in [true, false]:
		for bailing: bool in [false, true]:
			for progress: float in [0.0, 0.9]:
				for wh: Array in UPRIGHT:
					check_eq(_wrap(ActionHints.boat_caption(touch, false, bailing, progress), _chars(wh[0] - 16)).size(), 1,
						"%d" % wh[0])
				for wh: Array in SIDEWAYS:
					check(ActionHints.boat_caption(touch, true, bailing, progress).length() * 8
						<= Sideways.boat_sideways(wh[0], wh[1]).panel.w - 8.0, "%d x %d" % [wh[0], wh[1]])
	check(ActionHints.boat_caption(true, false, false, 0).contains("TAP"), "TAP")
	check(ActionHints.boat_caption(false, false, false, 0).contains("SPACE"), "SPACE")
	check(ActionHints.boat_caption(false, true, false, 0).contains("SPACE"), "SPACE sideways")
	for wh: Array in UPRIGHT:
		var w: float = wh[0]
		var h: float = wh[1]
		var at: String = "%d" % w
		var U: Sideways.BoatUpright = Sideways.boat_upright(w, h)
		for b: Depth.Rect in U.bars:
			for name: String in ActionHints.BOAT_BAR_NAMES:
				check(b.x + name.length() * 8 <= w - 4.0, at)
		# The caption (one line, centred), each name over its bar, the bars, all under the sea's line and on the screen.
		check(U.caption_y - 4.0 > U.scene.sea_y + 6.0, at)
		check(U.bars[0].y - U.label_up > U.caption_y + 4.0, at)
		check(U.bars[1].y - U.label_up > U.bars[0].y + U.bars[0].h, at)
		check(U.bars[1].y + U.bars[1].h <= h, at)
		# The transport's end: 52 to 64 px of it, its door whole with hull past it; the skiff ties up at
		# its rope after a run of 56 px at the least.
		var sc: Sideways.BoatScene = U.scene
		check(sc.hull_x + Sideways.BOAT_DOOR.X + Sideways.BOAT_DOOR.W <= w - 10.0, at)
		check(w - sc.hull_x >= 52.0, at)
		check(w - sc.hull_x <= 64.0, at)
		check_eq(sc.to_x, sc.hull_x + Sideways.BOAT_ROPE_X, at)
		check(sc.to_x - sc.from_x >= 56.0, at)
	for wh: Array in SIDEWAYS:
		var side: Sideways.BoatSideways = Sideways.boat_sideways(wh[0], wh[1])
		for k: int in side.bars.size():
			check(ActionHints.BOAT_BAR_NAMES[k].length() * 8 <= side.bars[k].w, "%d x %d" % [wh[0], wh[1]])
		# Sideways the skiff stops 2 px short of the hull's end, as it always has.
		check_eq(side.scene.to_x, side.scene.hull_x - 2.0, "%d x %d" % [wh[0], wh[1]])


func test_their_notices_keep_to_one_line_beside_the_meters_held_sideways_32_letters_the_tablet() -> void:
	for t: Variant in ActionGames.LADDERS_NOTICES.values() + ActionGames.BOAT_NOTICES.values():
		check(str(t).length() <= 32, str(t))


# --- the action games package: describe('the action games in their scenes') ---------------------------------------------
# The TS finds each scene's game in its chapter's script (findSubLevel): so does `_minis_of` (4.2: ch4.gd since phase
# 11's wave 3; 5.2: ch5.gd since phase 12; 7.1 and 7.7: ch7.gd since phase 13), and
# test_the_scenes_games_are_the_ts_chapters_ checks them against the TS's chapters (the fixture action_games/scenes:
# each scene's title, level, game, options and the mini step's rewards) and against the port's chapter (its step too:
# the SCENE_GAMES rows stay as the table's keys and are checked against both). A scene whose level is not ported would
# have its game made from its SCENE_GAMES row (none since phase 13).

## The options of each scene's `mini()` step, from the TS chapters: the sub-level's title, the game, its options and
## what the step's results earn.
const SCENE_GAMES: Dictionary = {
	# src/content/campaign/chapters/ch4.ts, 4.2 (godot ch4.gd: phase 11, wave 3).
	"boat": {"id": "4.2", "title": "Horses below deck", "number": 4, "kind": "BoatGame",
		"o": {"objective": "EASE THE SKIFF ALONGSIDE THE TRANSPORT WITHOUT SWAMPING IT", "won": "ALONGSIDE!", "mate": "watson"},
		"opts": {"won": {"sentiment": 4.0}, "rough": {"sentiment": 2.0}}},
	# src/content/campaign/chapters/ch5.ts, 5.2 (godot ch5.gd: phase 12; its game is the chapter's since).
	"ladders": {"id": "5.2", "title": "A cross above the wall", "number": 5, "kind": "LaddersGame",
		"o": {"rungs": 99.0, "objective": "CLIMB THE LADDER, AVOID THE STONES", "won": "UP AND OVER!"},
		"opts": {"won": {"supervillained": 4.0}, "rough": {"supervillained": 2.0}}},
	# src/content/campaign/chapters/ch7.ts, 7.1 (godot ch7.gd: phase 13; its game is the chapter's since).
	"row": {"id": "7.1", "title": "Looking both ways", "number": 7, "kind": "TugGame",
		"o": {"objective": "ROW THE YOUNG ALEXIOS ALONG THE WALLS", "label": {"touch": "ROW! (TAP)", "keys": "ROW! (SPACE)"},
			"lost": "THE SHOUTS SEND THE BOAT BACK", "friend": "prince"},
		"opts": {"lost": {"sentiment": 3.0}}},
	# src/content/campaign/chapters/ch7.ts, 7.7 (godot ch7.gd: phase 13; its game is the chapter's tug since).
	"foot": {"id": "7.7", "title": "The hole in the wall", "number": 7, "kind": "TugGame",
		"o": {"objective": "HOLD ALEAUME BACK BY THE FOOT", "label": {"touch": "MASH TO HOLD HIM BACK!",
			"keys": "SPACE! HOLD HIM BACK!"}, "lost": "HE WRIGGLES FREE", "friend": "confusioneKnight"},
		"opts": {"lost": {"sentiment": 6.0}}},
}


## The `mini()` steps of sub-level `id`'s script (a level ported; none for another), in order.
static func _mini_steps_of(id: String) -> Array[MiniGame.MiniGameStep]:
	var out: Array[MiniGame.MiniGameStep] = []
	var found: Variant = Chapters.find_sub_level(id)
	if found == null:
		return out
	var ch: CampaignTypes.ChapterDef = (found as Dictionary)["chapter"]
	var steps: Array[Step] = ch.sub_levels[int((found as Dictionary)["index"])].script_fn.call()
	for st: Step in steps:
		if st.play != "mini" or not st is MiniGame.MiniGameStep or not (st as MiniGame.MiniGameStep)._factory.is_valid():
			continue
		out.append(st as MiniGame.MiniGameStep)
	return out


## The TS's minisOf: the games of sub-level `id`'s `mini()` steps, each made by its step's factory (none started). (The
## TS skips a factory that throws, a game whose board needs a renderer: every Godot game is made without one.)
static func _minis_of(id: String) -> Array[MiniGame]:
	var out: Array[MiniGame] = []
	for st: MiniGame.MiniGameStep in _mini_steps_of(id):
		var g: MiniGame = st._factory.call()
		if g != null:
			out.append(g)
	return out


## Each scene's game as its factory makes it (none started), by the TS's names (boat, ladders, row, foot): a level ported,
## the first of its chapter's games of that kind (`minisOf(id).find((g) => g instanceof <kind>)`, null when none); the
## others from SCENE_GAMES.
static func _scene_games() -> Dictionary:
	var out: Dictionary = {}
	for name: String in SCENE_GAMES:
		var o: Dictionary = (SCENE_GAMES[name] as Dictionary)["o"]
		var id: String = (SCENE_GAMES[name] as Dictionary)["id"]
		if Chapters.find_sub_level(id) != null:
			out[name] = null
			for g: MiniGame in _minis_of(id):
				if g.kind == str((SCENE_GAMES[name] as Dictionary)["kind"]):
					out[name] = g
					break
			continue
		match str((SCENE_GAMES[name] as Dictionary)["kind"]):
			"BoatGame":
				out[name] = ActionGames.BoatGame.new(o)
			"LaddersGame":
				out[name] = ActionGames.LaddersGame.new(o)
			_:
				out[name] = ActionGames.TugGame.new(o)
	return out


func test_each_scene_plays_its_game_with_an_objective_of_at_most_two_lines_held_sideways_and_an_end_line_of_at_most_two() -> void:
	var games: Dictionary = _scene_games()
	for name: String in games:
		var g: MiniGame = games[name]
		check(g != null, name)
		# The sideways HUD wraps the objective at w - 78: two lines on the 341-px tablet.
		check(_wrap(g.objective, _chars(341 - 78)).size() <= 2, name)
		check(g.key_objective.length() <= g.objective.length(), name)
		check(not g.objective.contains("REHEARSAL"), name)
		var end: String = g.ending["lost"] if name == "row" or name == "foot" else g.ending["won"]
		check(end != "", name)
		check(_wrap(end, _chars(ResultBanner.banner_text_width(192))).size() <= 2, name)


func test_5_2_is_a_real_climb_as_many_rungs_as_the_count_fits_in_two_digits_the_hints_are_checked_to_99_99() -> void:
	var rungs: float = (_scene_games()["ladders"] as ActionGames.LaddersGame)._o["rungs"]
	check(rungs >= 60.0, str(rungs))
	check(rungs <= 99.0, str(rungs))


func test_the_ladders_measure_the_climb_in_stones_taken_clean_at_story_ladders_clean_or_fewer() -> void:
	var ladders: ActionGames.LaddersGame = _scene_games()["ladders"]
	var s: Ladders.LaddersState = ladders._s
	check_eq(Config.STORY.LADDERS.CLEAN, 1.0)
	var t: MiniGrade.MiniTally = ladders.tally()
	check_eq([t.mistakes, t.clean, t.line], [0.0, Config.STORY.LADDERS.CLEAN, ActionGames.ladders_rough_line(0)])
	check_eq(MiniGrade.mini_grade(ladders.tally()), "clean")
	s.hits = 1
	check_eq(MiniGrade.mini_grade(ladders.tally()), "clean")
	s.hits = 2
	check_eq(MiniGrade.mini_grade(ladders.tally()), "rough")
	check_eq(ladders.tally().line, "2 STONES TAKEN")
	# Its objective names the measure.
	check(ladders.objective.contains("AVOID THE STONES"), ladders.objective)
	# One line of the end's banner: at most 18 letters, for any count a rough climb can take.
	for n: int in range(int(Config.STORY.LADDERS.CLEAN) + 1, 100):
		check(ActionGames.ladders_rough_line(n).length() <= 18, str(n))


func test_the_tugs_are_lost_for_good_no_try_again_the_boat_measures_its_crossing_in_swamps() -> void:
	var games: Dictionary = _scene_games()
	for name: String in ["row", "foot", "boat", "ladders"]:
		check_eq((games[name] as MiniGame).retry, false, name)
	var boat: ActionGames.BoatGame = games["boat"]
	var t: MiniGrade.MiniTally = boat.tally()
	check_eq([t.mistakes, t.clean, t.line], [0.0, Config.STORY.BOAT.CLEAN, ActionGames.boat_rough_line(0)])
	check_eq(Config.STORY.BOAT.CLEAN, 0.0)
	check_eq(MiniGrade.mini_grade(boat.tally()), "clean")
	boat._s.swamps = 1
	check_eq(MiniGrade.mini_grade(boat.tally()), "rough")
	check_eq(boat.tally().line, "SWAMPED ONCE")
	# Its objective names the measure.
	check(boat.objective.contains("WITHOUT SWAMPING"), boat.objective)
	# (Godot) The tugs keep no tally: every end of theirs is a loss (the TS's undefined, MiniGame's default).
	check((games["row"] as MiniGame).tally() == null, "row")
	check((games["foot"] as MiniGame).tally() == null, "foot")


func test_the_boat_s_rough_line_says_how_often_it_swamped_on_one_line_of_the_banner_at_most_18_letters() -> void:
	check_eq(ActionGames.boat_rough_line(1), "SWAMPED ONCE")
	check_eq(ActionGames.boat_rough_line(2), "SWAMPED TWICE")
	check_eq(ActionGames.boat_rough_line(3), "SWAMPED 3 TIMES")
	for n: int in range(1, 100):
		check(ActionGames.boat_rough_line(n).length() <= 18, str(n))


## A booted game and a scene of it (chapter 4, no stage) for the games' update and pilot (the TS's minimal ctx: the
## input, the audio, the difficulty, the notices).
class SceneBench extends RefCounted:
	const SCRATCH: String = "user://test-storage/action_games/"
	var game: Game
	var scene: StoryScene

	func _init() -> void:
		# The HUD's and the touch buttons' textures (the scene makes them).
		if not Textures.textures.has("zampano_idle_S_0"):
			Build.build_global_textures(EnvironmentArt.active)
		DirAccess.make_dir_recursive_absolute(SCRATCH)
		Storage.dir = SCRATCH
		Game.window_override = Vector2i(400, 860)
		game = Game.new()
		var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("T.1", "Test scene", "A TEST.", "ADAPTATION",
			func() -> Array: return [])
		var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
		chapter.number = 4
		chapter.title = "Test level"
		chapter.intro = "A TEST."
		chapter.cast = "NOBODY"
		chapter.theme = "study"
		chapter.music = "medieval"
		chapter.sub_levels = [sub]
		chapter.professor = {"text": "A TEST."}
		chapter.raiders = []
		scene = StoryScene.new(game, CampaignRules.new_campaign(), chapter, sub, StoryHooks.new())
		scene.resize(216, 400)

	func close() -> void:
		scene = null
		game.input.override = null
		game.free()
		Game.window_override = Vector2i.ZERO
		for f: String in DirAccess.get_files_at(SCRATCH):
			DirAccess.remove_absolute(SCRATCH.path_join(f))
		DirAccess.remove_absolute(SCRATCH)
		if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
				and DirAccess.get_directories_at("user://test-storage/").is_empty():
			DirAccess.remove_absolute("user://test-storage/")
		Storage.dir = "user://storage/"


func test_the_autopilot_crosses_clean_no_swamp_at_any_skill_as_it_plays_the_boat_knight() -> void:
	var bench: SceneBench = SceneBench.new()
	var ctx: StoryScene = bench.scene
	bench.game.difficulty = "knight"
	var bad: int = 0
	for skill: float in [0.0, 0.7]:
		for seed_value: int in range(1, 301):
			var g: ActionGames.BoatGame = ActionGames.BoatGame.new({"objective": "", "won": ""})
			# As start() sets it, without the board.
			g._cfg = Boat.boat_config(Boat.tuned(), float((Config.DIFFICULTY.LEVELS["knight"] as Dictionary)["BOAT_SPLASH"]))
			g._s = Boat.new_boat()
			var p: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new(Autopilot.DEFAULT_POLICY.choice, skill,
				Autopilot.DEFAULT_POLICY.ending, float(seed_value)))
			var r: String = "running"
			var k: int = 0
			while r == "running" and k < 60 * 30:
				p.begin_step(DT, ctx)
				g.pilot(DT, ctx, p)
				r = g.update(DT, ctx)
				k += 1
			if (r != "won" or g._s.swamps != 0.0) and bad < 10:
				bad += 1
				check(false, "skill %s, seed %d: %s, %s swamps" % [skill, seed_value, r, g._s.swamps])
	bench.game.input.clear_pending()
	bench.close()


func test_the_boat_upright_the_transport_s_posts_stand_under_the_hud_s_title_and_objective() -> void:
	var title: String = "4.2 %s" % str((SCENE_GAMES["boat"] as Dictionary)["title"]).to_upper()
	var boat: MiniGame = _scene_games()["boat"]
	# PixelText's height of n lines (8 px each, line_gap 2), as the HUD lays them (ui/story/story_hud.gd).
	var tall: Callable = func(n: int) -> float: return 8.0 * n + 2.0 * (n - 1)
	for wh: Array in UPRIGHT:
		var w: float = wh[0]
		var h: float = wh[1]
		var hud_bottom: float = 6.0 + float(tall.call(_wrap(title, _chars(w - 70)).size())) + 4.0 \
			+ float(tall.call(_wrap(boat.objective, _chars(w - 78)).size()))
		var posts: float = Sideways.boat_upright(w, h).scene.hull_top - 7.0
		check(posts > hud_bottom, "%d x %d" % [w, h])


func test_the_tug_s_captions_name_the_input_each_on_one_line_of_the_narrowest_view_upright() -> void:
	var games: Dictionary = _scene_games()
	for name: String in ["row", "foot"]:
		var label: Dictionary = (games[name] as ActionGames.TugGame)._o["label"]
		check(str(label["keys"]).contains("SPACE"), name)
		check(not str(label["touch"]).contains("SPACE"), name)
		for text: String in [label["touch"], label["keys"]]:
			check_eq(_wrap(text, _chars(192 - 16)).size(), 1, text)


# --- (Godot) the scenes' options and the action games' lines against the TS (fixture action_games/scenes) ------------

## Where `got` and `want` first differ ("" when they agree): numbers by their bits (any NaN equals any NaN), arrays item
## by item, dictionaries key by key in their order (the TS literal's), the rest exactly.
static func _deep_diff(got: Variant, want: Variant, path: String) -> String:
	if want is Dictionary:
		if not got is Dictionary or (got as Dictionary).keys() != (want as Dictionary).keys():
			return "%s: %s, want %s" % [path, str(got), str(want)]
		for key: Variant in want:
			var d: String = _deep_diff(got[key], want[key], "%s.%s" % [path, key])
			if d != "":
				return d
		return ""
	if want is Array and got is Array and (got as Array).size() == (want as Array).size():
		for k: int in (want as Array).size():
			var d: String = _deep_diff(got[k], want[k], "%s[%d]" % [path, k])
			if d != "":
				return d
		return ""
	return _diff(got, want, path)


func test_the_scenes_games_are_the_ts_chapters_and_their_lines_and_notices_the_ts() -> void:
	var fx: Dictionary = Fixtures.load("action_games/scenes")
	var scenes: Array = fx["scenes"]
	var games: Dictionary = _scene_games()
	var by_id: Dictionary = {}
	for name: String in SCENE_GAMES:
		by_id[(SCENE_GAMES[name] as Dictionary)["id"]] = name
	check_eq(scenes.size(), SCENE_GAMES.size(), "scenes")
	for sc: Dictionary in scenes:
		var name: String = by_id.get(sc["id"], "")
		check(name != "", "scene %s" % sc["id"])
		if name == "":
			continue
		var mine: Dictionary = SCENE_GAMES[name]
		for key: String in ["title", "number", "kind", "o", "opts"]:
			check_eq(_deep_diff(mine[key], sc[key], "%s %s" % [sc["id"], key]), "")
		var g: MiniGame = games[name]
		# A ported scene (every one since phase 13: 4.2, 5.2, 7.1 and 7.7): its chapter's sub-level, and its mini() step
		# of that game (one), the game's options and the step's rewards, are the TS's.
		var found: Variant = Chapters.find_sub_level(sc["id"])
		check(found != null, "%s: its level is ported" % sc["id"])
		if found != null:
			var ch: CampaignTypes.ChapterDef = (found as Dictionary)["chapter"]
			check_eq(ch.sub_levels[int((found as Dictionary)["index"])].title, sc["title"], "%s: its title" % sc["id"])
			check_eq(float(ch.number), float(sc["number"]), "%s: its level" % sc["id"])
			var own: Array[MiniGame.MiniGameStep] = []
			for st: MiniGame.MiniGameStep in _mini_steps_of(sc["id"]):
				if (st._factory.call() as MiniGame).kind == str(sc["kind"]):
					own.append(st)
			check_eq(own.size(), 1, "%s: one mini() step of a %s" % [sc["id"], sc["kind"]])
			if own.size() == 1:
				check_eq(_deep_diff(own[0].options, sc["opts"], "%s: the step's opts" % sc["id"]), "")
				check_eq(_deep_diff(own[0]._factory.call().get("_o"), sc["o"], "%s: the game's o" % sc["id"]), "")
			check(g != null and g.get("_o") != null, "%s: its game found" % sc["id"])
			if g != null:
				check_eq(_deep_diff(g.get("_o"), sc["o"], "%s: the scene's game's o" % sc["id"]), "")
		var t: MiniGrade.MiniTally = g.tally()
		var got: Dictionary = {"kind": g.kind, "objective": g.objective, "keyObjective": g.key_objective, "ending": g.ending,
			"retry": g.retry, "outro": g.outro, "hidesStage": g.hides_stage, "tally": [t.mistakes, t.clean, t.line] if t != null else null}
		for key: String in got:
			check_eq(_deep_diff(got[key], sc[key], "%s %s" % [sc["id"], key]), "")
	var lines: Dictionary = fx["lines"]
	for row: Array in lines["ladders"]:
		check_eq(ActionGames.ladders_rough_line(row[0]), row[1])
	for row: Array in lines["boat"]:
		check_eq(ActionGames.boat_rough_line(row[0]), row[1])
	check_eq(_deep_diff(ActionGames.LADDERS_NOTICES, lines["laddersNotices"], "LADDERS_NOTICES"), "")
	check_eq(_deep_diff(ActionGames.BOAT_NOTICES, lines["boatNotices"], "BOAT_NOTICES"), "")
