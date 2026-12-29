extends TestCase
## Port of tests/systems.test.ts: every it() of describe('hunger'), describe('digestion'), describe('bladder'),
## describe('scoring and stars'), describe('treat group shapes'), describe('treat placement') and describe('Energy') as
## a test_* method in its order (Needs.Hunger, Needs.Digestion, Needs.Bladder, Needs.Energy and Needs.is_hungry,
## godot/src/systems/player/needs.gd; Scoring, godot/src/systems/green_zone/scoring.gd; Placement,
## godot/src/systems/green_zone/placement.gd). `toBe` of a number is check_bits; `toBeCloseTo(x, n)` is check_abs within
## 10^-n / 2 (the default n is 2). A TS `null` event is "" here. The two `while` loops that wait for a meter carry a
## cap the TS does not (a broken port would hang the runner instead of failing).
## The treat placement's park goes through Math.cos, sin, tan and asin: where the TS compares a placed point with
## `toEqual` against the golden file (tests/fixtures/greenZoneTreats.json, fixture placement/before) the coordinates are
## compared with check_near. The describe's map and park are made once for the file (`_placement`), the parks of seeds 1
## to 40 once each (`_park`: the seeds sweep and its fixture share them).
## Then the fixtures of scripts/godot/dump/placement.dump.ts (the TS's placement and scoring in the harness's Chromium):
## the LEVEL_1 park and its groups, the parks of seeds 1 to 40 and LEVEL_1.seed + 1, parks laid from other routes,
## every group shape (n = 1 to 13, 11 angles, mirror off and on), groupTurns and clearTurns, randomSpotNear with a
## seeded Rng and its accept callbacks, and the scoring functions over tables (check_bits: they make no trigonometry).
## The same meters are also replayed against the TS over seeded call sequences in test_needs.gd (fixture player/needs).

## The cap of the `while` loops (the TS loops run about 420 and 180 steps).
const LOOP_CAP: int = 100000

# --- hunger -----------------------------------------------------------------------------------------------------------

func test_hunger_drains_faster_when_running() -> void:
	var idle: Needs.Hunger = Needs.Hunger.new()
	var run: Needs.Hunger = Needs.Hunger.new()
	idle.update(10, "idle")
	run.update(10, "run")
	check(run.value < idle.value, "running drains more")
	check_abs(Config.HUNGER.START - idle.value, Config.HUNGER.DRAIN_IDLE * 10, 5e-7)

func test_hunger_reports_starvation_once() -> void:
	var h: Needs.Hunger = Needs.Hunger.new()
	h.value = 0.5
	check_eq(h.update(1, "walk"), true)
	check_eq(h.update(1, "walk"), false)

func test_hunger_feeding_is_clamped_to_the_max() -> void:
	var h: Needs.Hunger = Needs.Hunger.new()
	h.value = Config.HUNGER.MAX - 1
	h.feed(Config.TREAT.HUNGER)
	check_bits(h.value, Config.HUNGER.MAX)

## Seconds (at 60 steps a second, as the game runs) until he is hungry and until he starves: [hungry, starved].
func _timeline(activity: String) -> Array[float]:
	var h: Needs.Hunger = Needs.Hunger.new()
	var dt: float = 1.0 / 60.0
	var hungry: float = -1.0
	var starved: float = -1.0
	var k: int = 1
	while k <= 400 * 60 and starved < 0:
		if h.update(dt, activity):
			starved = k * dt
		if hungry < 0 and h.hungry:
			hungry = k * dt
		k += 1
	return [hungry, starved]

func test_hunger_at_a_walk_from_full_hungry_after_20_s_starving_after_40_s_the_owners_timeline() -> void:
	check_bits(Needs.Hunger.new().value, Config.HUNGER.MAX)
	check_eq([Config.HUNGER.SATED_TIME, Config.HUNGER.HUNGRY_TIME], [20.0, 20.0])
	var t: Array[float] = _timeline("walk")
	check_abs(t[0], 20, 0.05, "hungry")
	check_abs(t[1], 40, 0.05, "starved")
	# The threshold behind it: hungry at half the bar.
	check_abs(Config.HUNGER.LOW_WARNING, 50, 5e-10)

func test_hunger_running_drains_as_walking_does_the_owners_seconds_hold_at_a_full_push_standing_lasts_longer() -> void:
	check_bits(Config.HUNGER.DRAIN_RUN, Config.HUNGER.DRAIN_WALK)
	check_abs(Config.HUNGER.DRAIN_IDLE / Config.HUNGER.DRAIN_WALK, 1.6 / 3.6, 5e-10)
	var run: Array[float] = _timeline("run")
	check_abs(run[0], 20, 0.05, "hungry")
	check_abs(run[1], 40, 0.05, "starved")
	# Standing he lasts 90 s.
	check_abs(_timeline("idle")[1], 90, 0.5, "standing")

func test_hunger_a_life_lost_refills_the_bar_halfway_hungry_again() -> void:
	check_bits(Config.HUNGER.REFILL_ON_LIFE_LOST, Config.HUNGER.MAX / 2)
	check_eq(Needs.is_hungry(Config.HUNGER.REFILL_ON_LIFE_LOST), true)

# --- digestion --------------------------------------------------------------------------------------------------------

func test_digestion_warns_when_full_then_makes_a_poop_due_after_the_warning() -> void:
	var d: Needs.Digestion = Needs.Digestion.new()
	var treats_to_fill: int = ceili(Config.DIGESTION.MAX / Config.TREAT.DIGESTION)
	var ev: String = ""
	for k: int in treats_to_fill:
		ev = d.add(Config.TREAT.DIGESTION)
	check_eq(ev, "warning")
	check_eq(d.update(Config.DIGESTION.WARNING_TIME - 0.1), "")
	check_eq(d.update(0.2), "poop")
	check_eq(d.due, true)
	d.done()
	check_eq(d.due, false)
	check(d.meter < Config.DIGESTION.MAX, "under the max after the poop")

func test_digestion_the_warning_waits_while_the_step_passes_no_time_he_cannot_move() -> void:
	var d: Needs.Digestion = Needs.Digestion.new()
	check_eq(d.add(Config.DIGESTION.MAX), "warning")
	d.update(1)
	var left: float = d.warning_left
	var events: int = 0
	for k: int in 600:
		if d.update(0) != "":
			events += 1
	check_eq(events, 0, "no event while no time passes")
	check_bits(d.warning_left, left)
	check_eq(d.warning, true)
	check_eq(d.due, false)

func test_digestion_carries_overflow_into_a_second_warning() -> void:
	var d: Needs.Digestion = Needs.Digestion.new()
	d.add(Config.DIGESTION.MAX)
	d.add(Config.DIGESTION.MAX)
	d.update(Config.DIGESTION.WARNING_TIME + 0.01)
	check_eq(d.done(), "warning")

# --- bladder ----------------------------------------------------------------------------------------------------------

func test_bladder_holds_5_pees_and_starts_full() -> void:
	var b: Needs.Bladder = Needs.Bladder.new()
	check_bits(b.max_charges, 5)
	check_bits(b.charges, 5)

func test_bladder_uses_charges_and_regenerates_over_time() -> void:
	var b: Needs.Bladder = Needs.Bladder.new()
	for k: int in int(Config.BLADDER.START_CHARGES):
		check_eq(b.use(), true, "use %d" % k)
	check_eq(b.use(), false)
	b.update(Config.BLADDER.REGEN_TIME * 0.5)
	check_abs(b.regen_fraction, 0.5, 5e-7)
	b.update(Config.BLADDER.REGEN_TIME * 0.5 + 0.001)
	check_bits(b.charges, 1)

func test_bladder_drinking_refills_instantly_with_a_cooldown() -> void:
	var b: Needs.Bladder = Needs.Bladder.new()
	var n: int = 0
	while b.use() and n < LOOP_CAP:
		n += 1
	check_eq(b.drink(), true)
	check_bits(b.charges, b.max_charges)
	b.use()
	check_eq(b.drink(), false)
	b.update(Config.BLADDER.DRINK_COOLDOWN + 0.01)
	check_eq(b.drink(), true)

# --- scoring and stars ------------------------------------------------------------------------------------------------

func test_scoring_and_stars_maps_health_to_half_stars() -> void:
	check_bits(Scoring.stars_from_health(1), 5)
	check_bits(Scoring.stars_from_health(Config.ZONE.HEALTH_FULL_STARS), 5)
	check_bits(Scoring.stars_from_health(Config.ZONE.HEALTH_ZERO_STARS), 0)
	check_bits(Scoring.stars_from_health(0.2), 0)
	var mid: float = (Config.ZONE.HEALTH_ZERO_STARS + Config.ZONE.HEALTH_FULL_STARS) / 2
	check_bits(Scoring.stars_from_health(mid), 2.5)
	var h: float = 0.7
	while h <= 1:
		check_bits(JsMath.rem(Scoring.stars_from_health(h) * 2, 1), 0, "h %s" % h)
		h += 0.01

func test_scoring_and_stars_penalizes_pees_lt_poops_at_the_end_of_the_level() -> void:
	check_bits(Scoring.final_health(0.95, 3, 3), 0.95)
	check_bits(Scoring.final_health(0.95, 5, 3), 0.95)
	check_abs(Scoring.final_health(0.95, 1, 3), 0.95 - 2 * Config.ZONE.PEE_DEFICIT_PENALTY, 5e-10)

func test_scoring_and_stars_computes_bonuses() -> void:
	check_bits(Scoring.time_bonus(100, 150), 50 * Config.SCORE.TIME_BONUS_PER_SECOND)
	check_bits(Scoring.time_bonus(200, 150), 0)
	check_bits(Scoring.star_bonus(3.5), JsMath.round(3.5 * Config.SCORE.STAR_BONUS))

func test_scoring_and_stars_formats_like_the_video_hud() -> void:
	check_eq(Scoring.format_time(34), "00:34")
	check_eq(Scoring.format_time(87.9), "01:27")
	check_eq(Scoring.format_score(42), "0042")
	check_eq(Scoring.format_score(5134), "5134")

# --- helpers of the treat tests (tests/systems.test.ts's `onRoad`, `chains`, `screenGapPx`) ---------------------------

## Where (x, y) is relative to Level 1's road: distance to it, how far along it the nearest point
## is (0 = start, 1 = exit), and its side (-1: the west of the screen, x < y; 1: the east).
## `{ dist, along, side }` as [dist, along, side].
func _on_road(x: float, y: float) -> PackedFloat64Array:
	var road: Array[SvProjection.Vec2] = []
	for p: SvProjection.Vec2 in Levels.GREEN_ZONE_ROAD:
		road.append(SvProjection.Vec2.new(p.x + 0.5, p.y + 0.5))
	var length: float = 0.0
	for k: int in range(1, road.size()):
		length += JsMath.hypot(road[k].x - road[k - 1].x, road[k].y - road[k - 1].y)
	var best: PackedFloat64Array = PackedFloat64Array([INF, 0.0, 0.0])
	var walked: float = 0.0
	for k: int in range(1, road.size()):
		var a: SvProjection.Vec2 = road[k - 1]
		var b: SvProjection.Vec2 = road[k]
		var vx: float = b.x - a.x
		var vy: float = b.y - a.y
		var seg: float = JsMath.hypot(vx, vy)
		var t: float = JsMath.max(0, JsMath.min(1, ((x - a.x) * vx + (y - a.y) * vy) / (seg * seg)))
		var dist: float = JsMath.hypot(a.x + vx * t - x, a.y + vy * t - y)
		if dist < best[0]:
			best = PackedFloat64Array([dist, (walked + t * seg) / length, JsMath.sign(vx * (y - a.y) - vy * (x - a.x))])
		walked += seg
	return best

## Sizes of the chains of treats each within `link` tiles of the next (connected components).
func _chains(points: Array[SvProjection.Vec2], link: float) -> Array[int]:
	var seen: Array[bool] = []
	seen.resize(points.size())
	seen.fill(false)
	var sizes: Array[int] = []
	for a: int in points.size():
		if seen[a]:
			continue
		seen[a] = true
		var stack: Array[int] = [a]
		var size: int = 0
		while stack.size() > 0:
			var k: int = stack.pop_back()
			size += 1
			for b: int in points.size():
				if seen[b] or JsMath.hypot(points[k].x - points[b].x, points[k].y - points[b].y) > link:
					continue
				seen[b] = true
				stack.append(b)
		sizes.append(size)
	return sizes

## The shortest distance on screen (px) between two of these points (grid space).
func _screen_gap_px(points: Array[SvProjection.Vec2]) -> float:
	var best: float = INF
	for a: int in points.size():
		for b: int in range(a + 1, points.size()):
			var d: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(points[b].x - points[a].x, points[b].y - points[a].y)
			best = JsMath.min(best, JsMath.hypot(d.x, d.y))
	return best

## describe('treat group shapes')'s `nearest`: the distance from pts[k] to its nearest other point.
func _nearest(pts: Array[SvProjection.Vec2], k: int) -> float:
	var best: float = INF
	for m: int in pts.size():
		if m != k:
			best = JsMath.min(best, JsMath.hypot(pts[m].x - pts[k].x, pts[m].y - pts[k].y))
	return best

## The sizes of TREAT.GROUPS' shape `shape`, as ints.
static func _sizes_of(shape: String) -> Array[int]:
	var out: Array[int] = []
	for g: Dictionary in Config.TREAT.GROUPS:
		if g["shape"] == shape:
			for n: float in g["sizes"]:
				out.append(int(n))
	return out

## The turns' k, sorted as `.map((t) => t.k).sort()` sorts them (JS's default sort compares the texts: the same order
## for single digits).
static func _ks_sorted(turns: Array[Placement.Turn]) -> Array:
	var out: Array = []
	for t: Placement.Turn in turns:
		out.append(t.k)
	out.sort()
	return out

## Turns as [[k, mirror], ...], for toEqual.
static func _turn_pairs(turns: Array[Placement.Turn]) -> Array:
	var out: Array = []
	for t: Placement.Turn in turns:
		out.append([t.k, t.mirror])
	return out

## Whether two point lists are toEqual (the same length, every coordinate the same bits).
static func _same_points(a: Array[SvProjection.Vec2], b: Array[SvProjection.Vec2]) -> bool:
	if a.size() != b.size():
		return false
	for k: int in a.size():
		if JsNumber.raw(a[k].x) != JsNumber.raw(b[k].x) or JsNumber.raw(a[k].y) != JsNumber.raw(b[k].y):
			return false
	return true

# --- treat group shapes -------------------------------------------------------------------------------------------------

func test_treat_group_shapes_puts_every_treat_one_spacing_from_its_nearest_neighbour_whatever_the_turn() -> void:
	for g: Dictionary in Config.TREAT.GROUPS:
		var shape: String = g["shape"]
		# An S trail has its own, longer spacing (see below).
		var spacing: float = Config.TREAT.S_SPACING if shape == "s" else Config.TREAT.GROUP_SPACING
		for n: int in _sizes_of(shape):
			for angle: float in [0.0, PI / 4, 1.1]:
				var pts: Array[SvProjection.Vec2] = Placement.group_shape(shape, n, 0.0 if shape == "diamond" else angle)
				check_eq(pts.size(), n, "%s %d" % [shape, n])
				for k: int in n:
					check_abs(_nearest(pts, k), spacing, 5e-7, "%s %d #%d" % [shape, n, k])
	var lone: Array[SvProjection.Vec2] = Placement.group_shape("lone", 1, 0)
	check_eq(lone.size(), 1)
	check_bits(lone[0].x, 0)
	check_bits(lone[0].y, 0)

func test_treat_group_shapes_draws_a_row_straight_an_arc_bent_a_circle_closed_round_its_middle() -> void:
	var row: Array[SvProjection.Vec2] = Placement.group_shape("row", 5, 0)
	var straight: bool = true
	for p: SvProjection.Vec2 in row:
		if not (absf(p.y) < 1e-9):
			straight = false
	check_eq(straight, true)
	var arc: Array[SvProjection.Vec2] = Placement.group_shape("arc", 5, 0)
	# The middle treat sits at the group's spot, the ends curve back the same way.
	check_abs(arc[2].x, 0, 5e-10)
	check(arc[0].x < -0.2, "arc[0].x %s < -0.2" % arc[0].x)
	check_abs(arc[4].x, arc[0].x, 5e-10)
	var circle: Array[SvProjection.Vec2] = Placement.group_shape("circle", 8, 0.3)
	var r: float = JsMath.hypot(circle[0].x, circle[0].y)
	for p: SvProjection.Vec2 in circle:
		check_abs(JsMath.hypot(p.x, p.y), r, 5e-10)

func test_treat_group_shapes_draws_an_s_a_trail_of_n_treats_one_spacing_apart_centred_bending_one_way_then_the_other() -> void:
	var s_sizes: Array[int] = _sizes_of("s")
	var ns: Array[int] = s_sizes.duplicate()
	ns.append_array([5, 6, 7, 8, 10, 13])
	for n: int in ns:
		for am: Array in [[0.0, false], [PI / 4, false], [(5 * PI) / 4, true], [1.1, true]]:
			var angle: float = am[0]
			var mirror: bool = am[1]
			var pts: Array[SvProjection.Vec2] = Placement.group_shape("s", n, angle, mirror)
			var at: String = "S %d at %s%s" % [n, JsMath.to_fixed(angle, 2), " mirrored" if mirror else ""]
			check_eq(pts.size(), n, at)
			# Along the trail, each treat exactly one spacing from the next; any other at least half
			# as far again: evenly spread along the curve, never a short cut across it.
			for a: int in n:
				for b: int in range(a + 1, n):
					var d: float = JsMath.hypot(pts[b].x - pts[a].x, pts[b].y - pts[a].y)
					if b == a + 1:
						check_abs(d, Config.TREAT.S_SPACING, 5e-7, "%s #%d" % [at, a])
					else:
						check(d > 1.5 * Config.TREAT.S_SPACING, "%s #%d-#%d: %s" % [at, a, b, d])
			# Centred: every treat has its twin through (0, 0).
			for k: int in n:
				check_abs(pts[k].x + pts[n - 1 - k].x, 0, 5e-10, at)
				check_abs(pts[k].y + pts[n - 1 - k].y, 0, 5e-10, at)
			# An S, not a C: from step to step it turns one way along the first half and the other
			# way along the second (the middle step of an odd S goes straight on).
			var steps: Array[SvProjection.Vec2] = []
			for k: int in range(1, n):
				steps.append(SvProjection.Vec2.new(pts[k].x - pts[k - 1].x, pts[k].y - pts[k - 1].y))
			var turns: Array[float] = []
			for k: int in range(1, steps.size()):
				var t: float = steps[k - 1].x * steps[k].y - steps[k - 1].y * steps[k].x
				if absf(t) > 1e-9:
					turns.append(t)
			var flips: int = 0
			for k: int in range(1, turns.size()):
				if JsMath.sign(turns[k]) != JsMath.sign(turns[k - 1]):
					flips += 1
			check_eq(flips, 1, at)
	# A trail you can see bend: at the sizes it is laid in, it strays a spacing or more off the
	# line through its two ends (Measured: 1.27 tiles for 9, 1.47 for 11).
	for n: int in s_sizes:
		var pts: Array[SvProjection.Vec2] = Placement.group_shape("s", n, 0)
		check_abs(pts[0].y, 0, 5e-10)
		var most: float = -INF
		for p: SvProjection.Vec2 in pts:
			most = JsMath.max(most, absf(p.y))
		check(most >= Config.TREAT.S_SPACING, "S %d: %s" % [n, most])

func test_treat_group_shapes_never_lays_a_group_where_its_bones_would_stack_on_screen() -> void:
	# Each step to the next treat on screen (px): its length, and how far it goes sideways ([length, across]).
	var steps: Callable = func(pts: Array[SvProjection.Vec2]) -> Array[PackedFloat64Array]:
		var out: Array[PackedFloat64Array] = []
		for k: int in range(1, pts.size()):
			var a: SvProjection.Vec2 = SvProjection.grid_to_screen(pts[k - 1].x, pts[k - 1].y)
			var b: SvProjection.Vec2 = SvProjection.grid_to_screen(pts[k].x, pts[k].y)
			out.append(PackedFloat64Array([JsMath.hypot(b.x - a.x, b.y - a.y), absf(b.x - a.x)]))
		return out
	var shortest: Callable = func(pts: Array[SvProjection.Vec2]) -> float:
		var best: float = INF
		var st: Array[PackedFloat64Array] = steps.call(pts)
		for s: PackedFloat64Array in st:
			best = JsMath.min(best, s[0])
		return best
	var treat: Manifest.SpriteDef = Manifest.SPRITES["treat"]
	var bone: float = treat.w
	# The rows' shortest step on screen, at the turns they take: along a grid axis, 0.9 x 17.9 =
	# 16.1 px. Up the screen (turns 1 and 5) it would be 10.2 px straight up, the bones on top
	# of each other.
	var turns: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7]
	var row_turns: Array[int] = []
	for t: Placement.Turn in Placement.group_turns("row", 0):
		row_turns.append(t.k)
	var row_min: float = INF
	for k: int in row_turns:
		row_min = JsMath.min(row_min, shortest.call(Placement.group_shape("row", 2, (k * PI) / 4)))
	check_abs(row_min, Config.TREAT.GROUP_SPACING * JsMath.hypot(Config.ISO.TILE_W / 2, Config.ISO.TILE_H / 2), 5e-10)
	var missing: Array = []
	for k: int in turns:
		if not row_turns.has(k):
			missing.append(k)
	check_eq(missing, [1, 5])
	for k: int in [1, 5]:
		var st: Array[PackedFloat64Array] = steps.call(Placement.group_shape("row", 2, (k * PI) / 4))
		check(st[0][1] < bone, "turn %d across %s" % [k, st[0][1]])
	# Two bones (13 x 8 px) stay clear of each other if they are a bone's width apart across the
	# screen, or its height and the bob (one may be up when the other is down) apart up it.
	var clear: Callable = func(p: SvProjection.Vec2, q: SvProjection.Vec2) -> bool:
		var a: SvProjection.Vec2 = SvProjection.grid_to_screen(p.x, p.y)
		var b: SvProjection.Vec2 = SvProjection.grid_to_screen(q.x, q.y)
		return absf(b.x - a.x) >= treat.w or absf(b.y - a.y) >= treat.h + Config.TREAT.BOB
	# At S_SPACING a step in any direction keeps two bones clear (straight up the screen 13.6 px);
	# at the rows' spacing, not.
	var o: SvProjection.Vec2 = SvProjection.Vec2.new(0, 0)
	var every_group: bool = true
	for dd: int in 3600:
		var a: float = (dd / 3600.0) * 2 * PI
		var s_step: SvProjection.Vec2 = SvProjection.Vec2.new(Config.TREAT.S_SPACING * JsMath.cos(a),
			Config.TREAT.S_SPACING * JsMath.sin(a))
		check_eq(clear.call(o, s_step), true, "%s" % a)
		var g_step: SvProjection.Vec2 = SvProjection.Vec2.new(Config.TREAT.GROUP_SPACING * JsMath.cos(a),
			Config.TREAT.GROUP_SPACING * JsMath.sin(a))
		if not clear.call(o, g_step):
			every_group = false
	check_eq(every_group, false)
	# An S only stands upright on screen (turns 1 and 5: the same S turned half round, so 5 lays
	# its mirror image), whatever turn is drawn: its two ends one above the other, taller than wide
	# but more than half as wide as tall (the letter's proportions; measured 57 x 90 px for 9 and
	# 66 x 112 for 11), and every bone clear of every other.
	for k0: int in turns:
		check_eq(_ks_sorted(Placement.group_turns("s", k0)), [1, 5], "from %d" % k0)
	var ns: Array[int] = _sizes_of("s")
	ns.append_array([5, 7, 13])
	for n: int in ns:
		for t: Placement.Turn in Placement.group_turns("s", 0):
			check_eq(t.mirror, t.k == 5, "turn %d" % t.k)
			var pts: Array[SvProjection.Vec2] = Placement.group_shape("s", n, (t.k * PI) / 4, t.mirror)
			var at: String = "S %d turn %d" % [n, t.k]
			var scr: Array[SvProjection.Vec2] = []
			for p: SvProjection.Vec2 in pts:
				scr.append(SvProjection.grid_to_screen(p.x, p.y))
			check_abs(scr[0].x, scr[n - 1].x, 5e-10, at)
			var min_x: float = INF
			var max_x: float = -INF
			var min_y: float = INF
			var max_y: float = -INF
			for p: SvProjection.Vec2 in scr:
				min_x = JsMath.min(min_x, p.x)
				max_x = JsMath.max(max_x, p.x)
				min_y = JsMath.min(min_y, p.y)
				max_y = JsMath.max(max_y, p.y)
			var wide: float = max_x - min_x
			var high: float = max_y - min_y
			check(wide < high, "%s: %s < %s" % [at, wide, high])
			if n >= 9:
				check(wide > high / 2, "%s: %s > %s / 2" % [at, wide, high])
			for a: int in n:
				for b: int in range(a + 1, n):
					check_eq(clear.call(pts[a], pts[b]), true, "%s #%d-#%d" % [at, a, b])
		# Turns 1 and 5 give the S both ways round: one is the other reflected across its axis.
		var one: Array[SvProjection.Vec2] = Placement.group_shape("s", n, PI / 4)
		var five: Array[SvProjection.Vec2] = Placement.group_shape("s", n, (5 * PI) / 4, true)
		var u: SvProjection.Vec2 = SvProjection.Vec2.new(JsMath.SQRT2 / 2, JsMath.SQRT2 / 2)  # Math.SQRT1_2 (exact)
		var farthest: float = -INF
		for p: SvProjection.Vec2 in one:
			var dp: float = p.x * u.x + p.y * u.y
			var rx: float = 2 * dp * u.x - p.x
			var ry: float = 2 * dp * u.y - p.y
			var to_reflected: float = INF
			var to_p: float = INF
			for q: SvProjection.Vec2 in five:
				to_reflected = JsMath.min(to_reflected, JsMath.hypot(q.x - rx, q.y - ry))
				to_p = JsMath.min(to_p, JsMath.hypot(q.x - p.x, q.y - p.y))
			check(to_reflected < 1e-9, "S %d: reflected %s" % [n, to_reflected])
			farthest = JsMath.max(farthest, to_p)
		check(farthest > 0.5, "S %d: %s" % [n, farthest])

func test_treat_group_shapes_keeps_two_bones_of_a_group_treat_min_screen_gap_apart_on_screen_at_its_clear_turns() -> void:
	# The gap is a bone's height and its bob: no two bones straight one above the other. It is
	# more than a GROUP_SPACING step straight up the screen (10.2 px), and no more than an S
	# trail's step that way (13.6) or a row's shortest (16.1): rows and S trails keep every turn.
	var treat: Manifest.SpriteDef = Manifest.SPRITES["treat"]
	check_bits(Config.TREAT.MIN_SCREEN_GAP, treat.h + Config.TREAT.BOB)
	var up_screen: Callable = func(d: float) -> float:
		return SvProjection.grid_to_screen(d * (JsMath.SQRT2 / 2), d * (JsMath.SQRT2 / 2)).y
	check(float(up_screen.call(Config.TREAT.GROUP_SPACING)) < Config.TREAT.MIN_SCREEN_GAP, "GROUP_SPACING up the screen")
	check(float(up_screen.call(Config.TREAT.S_SPACING)) >= Config.TREAT.MIN_SCREEN_GAP, "S_SPACING up the screen")
	var turned: Callable = func(shape: String, n: int, k: int) -> Array[SvProjection.Vec2]:
		return Placement.group_shape(shape, n, (k * PI) / 4, shape == "s" and k >= 4)
	# The clear turns of each shape and size, from turn 0; groupTurns gives rows every turn but 1
	# and 5, S trails 1 and 5, diamonds 0, arcs and circles every turn.
	var sizes: Array[Array] = []
	for g: Dictionary in Config.TREAT.GROUPS:
		for n: int in _sizes_of(g["shape"]):
			sizes.append([g["shape"], n])
	sizes.append(["lone", 1])
	var now: Dictionary = {}
	for sn: Array in sizes:
		now["%s %d" % [sn[0], sn[1]]] = _ks_sorted(Placement.clear_turns(sn[0], sn[1], 0))
	var want: Dictionary = {
		"row 3": [0, 2, 3, 4, 6, 7],
		"row 4": [0, 2, 3, 4, 6, 7],
		"row 5": [0, 2, 3, 4, 6, 7],
		# A step runs nearly up the screen: an arc of 4's middle one at turns 3 and 7 (10.2 px); for
		# 5 and 6, an end step at 0, 2, 4, 6 (10.6, 10.2 px) and the middle ones at 3, 7 (10.8, 10.2).
		"arc 4": [0, 1, 2, 4, 5, 6],
		"arc 5": [1, 5],
		"arc 6": [1, 5],
		"circle 6": [0, 2, 3, 4, 6, 7],
		# Its steps lie every 26 degrees on the ground: one is always within 13 of the grid's
		# diagonal, nearly straight up the screen (10.9 px at the best turn). A 7 drawn lays a 6.
		"circle 7": [],
		"circle 8": [0, 1, 2, 3, 4, 5, 6, 7],
		# Square to the grid its middle sits 10.2 px under a corner: an eighth round, a die's five.
		"diamond 5": [1],
		"diamond 8": [0],
		"s 9": [1, 5],
		"s 11": [1, 5],
		"lone 1": [0],
	}
	check_eq(now.keys(), want.keys())
	for key: String in want:
		check_eq(now.get(key), want[key], key)
	# From any drawn turn: the turns of groupTurns in the same order, less the ones that put two
	# bones closer than the gap (the diamond of 5, never clear square to the grid, an eighth round).
	for sn: Array in sizes:
		var shape: String = sn[0]
		var n: int = sn[1]
		for k0: int in 8:
			var at: String = "%s %d from %d" % [shape, n, k0]
			var turns: Array[Placement.Turn] = Placement.clear_turns(shape, n, k0)
			for t: Placement.Turn in turns:
				check(_screen_gap_px(turned.call(shape, n, t.k)) >= Config.TREAT.MIN_SCREEN_GAP, "%s turn %d" % [at, t.k])
			var clear: Array[Placement.Turn] = []
			for t: Placement.Turn in Placement.group_turns(shape, k0):
				if _screen_gap_px(turned.call(shape, n, t.k)) >= Config.TREAT.MIN_SCREEN_GAP:
					clear.append(t)
			var expected: Array = [[1, false]] if shape == "diamond" and n == 5 else _turn_pairs(clear)
			check_eq(_turn_pairs(turns), expected, at)
			if shape == "row" or shape == "s" or (shape == "diamond" and n == 8) or shape == "lone":
				check_eq(_turn_pairs(clear), _turn_pairs(Placement.group_turns(shape, k0)), at)

# --- treat placement ----------------------------------------------------------------------------------------------------

## describe('treat placement')'s constants (map, groups, treats, reach), made on first use; and the parks of other seeds
## made once for the file (the seeds sweep and its fixture share them).
var _pl_map: GameMap
var _pl_groups: Array[Placement.TreatGroup] = []
var _pl_treats: Array[SvProjection.Vec2] = []
var _pl_reach: PackedInt32Array
var _parks: Dictionary[int, Array] = {}

func _placement() -> void:
	if _pl_map != null:
		return
	_pl_map = GameMap.new(Level.load_level(Levels.LEVEL_1))
	_pl_groups = Placement.treat_groups(_pl_map, Levels.LEVEL_1["spawns"]["treats"], float(Levels.LEVEL_1["seed"]))
	_pl_treats = Placement.place_treats(_pl_map, Levels.LEVEL_1["spawns"]["treats"], float(Levels.LEVEL_1["seed"]))
	_pl_reach = _pl_map.bfs(_pl_map.start_tile.i, _pl_map.start_tile.j)

## treatGroups(map, LEVEL_1.spawns.treats, seed) on describe's map, once per seed.
func _park(seed_value: int) -> Array[Placement.TreatGroup]:
	_placement()
	if not _parks.has(seed_value):
		_parks[seed_value] = Placement.treat_groups(_pl_map, Levels.LEVEL_1["spawns"]["treats"], seed_value)
	var out: Array[Placement.TreatGroup] = []
	out.assign(_parks[seed_value])
	return out

## The biggest group there can be: an S trail of 11 (the rings themselves are 8 at most).
static func _largest() -> int:
	var out: int = 0
	for g: Dictionary in Config.TREAT.GROUPS:
		for n: float in g["sizes"]:
			out = maxi(out, int(n))
	return out

func test_treat_placement_places_every_requested_treat_160_88_before_deterministically_from_the_seed() -> void:
	_placement()
	var count: float = Levels.LEVEL_1["spawns"]["treats"]["count"]
	check_bits(_pl_treats.size(), count)
	check(_pl_treats.size() >= 150, "at least 150")
	check(_pl_treats.size() <= 170, "at most 170")
	var flat: Array[SvProjection.Vec2] = []
	for g: Placement.TreatGroup in _pl_groups:
		flat.append_array(g.points)
	check_eq(_same_points(_pl_treats, flat), true, "the groups' points")
	var again: Array[SvProjection.Vec2] = Placement.place_treats(_pl_map, Levels.LEVEL_1["spawns"]["treats"],
		float(Levels.LEVEL_1["seed"]))
	check_eq(_same_points(again, _pl_treats), true, "the same seed, the same treats")
	var other: Array[SvProjection.Vec2] = Placement.place_treats(_pl_map, Levels.LEVEL_1["spawns"]["treats"],
		float(Levels.LEVEL_1["seed"]) + 1)
	check_eq(_same_points(other, _pl_treats), false, "another seed, other treats")

func test_treat_placement_puts_every_treat_on_dry_ground_reachable_from_the_start_off_props_clear_of_hedges() -> void:
	_placement()
	for t: SvProjection.Vec2 in _pl_treats:
		var i: int = floori(t.x)
		var j: int = floori(t.y)
		check_eq(_pl_map.is_walkable(i, j), true)
		check(_pl_map.ground_at(i, j) != Tiles.Ground.WATER, "not water")
		check(_pl_map.prop_at(i, j) == null, "no prop")
		check(_pl_reach[_pl_map.index(i, j)] >= 0, "reachable")
		# The dog's body fits where the treat is, so he can always eat it.
		check_eq(_pl_map.circle_blocked(t.x, t.y, Config.TREAT.CLEARANCE), false)

func test_treat_placement_leaves_the_start_and_the_exit_clear() -> void:
	_placement()
	for t: SvProjection.Vec2 in _pl_treats:
		check(JsMath.hypot(t.x - _pl_map.start.x, t.y - _pl_map.start.y) >= Config.TREAT.ROUTE_END_GAP, "start")
		check(JsMath.hypot(t.x - _pl_map.exit.x, t.y - _pl_map.exit.y) >= Config.TREAT.ROUTE_END_GAP, "exit")

func test_treat_placement_lays_them_in_groups_like_rings_close_inside_a_group_groups_well_apart() -> void:
	_placement()
	var largest: int = _largest()
	for g: Placement.TreatGroup in _pl_groups:
		check(g.points.size() <= largest, "a group of %d" % g.points.size())
		if g.points.size() < 2:
			continue
		# Neighbours about one tile apart inside a group (an S trail's a little more).
		for k: int in g.points.size():
			var near: float = _nearest(g.points, k)
			check(near >= 0.8, "near %s" % near)
			check(near <= (Config.TREAT.S_SPACING + 1e-9 if g.shape == "s" else 1.0), "near %s" % near)
	for a: int in _pl_groups.size():
		for b: int in range(a + 1, _pl_groups.size()):
			for p: SvProjection.Vec2 in _pl_groups[a].points:
				for q: SvProjection.Vec2 in _pl_groups[b].points:
					check(JsMath.hypot(p.x - q.x, p.y - q.y) >= Config.TREAT.GROUP_GAP, "groups %d and %d" % [a, b])
	# Every kind of group shows up, and a few treats lie alone. Measured: 34 groups, 6 alone (36
	# and 6 before the S trails).
	var kinds: Dictionary[String, bool] = {}
	for g: Placement.TreatGroup in _pl_groups:
		kinds[g.shape] = true
	for g: Dictionary in Config.TREAT.GROUPS:
		check_eq(kinds.has(g["shape"]), true, g["shape"])
	var lone: int = 0
	for g: Placement.TreatGroup in _pl_groups:
		if g.points.size() == 1:
			lone += 1
	check(lone >= 3, "alone %d >= 3" % lone)
	check(lone <= 10, "alone %d <= 10" % lone)
	check(_pl_groups.size() >= 25, "%d groups" % _pl_groups.size())

func test_treat_placement_stands_a_few_s_trails_upright_in_the_park_along_the_walk() -> void:
	# A few: 2 to 4 trails a park, a regular sight but not most of the treats. Measured: 3 of
	# the 34 groups, 31 of the 160 treats (two of 11 and one of 9, at 0.45, 0.49 and 0.83 of the
	# walk); over seeds 1 to 20, 3.65 a park (1 to 6; 3.8 before TREAT.MIN_SCREEN_GAP changed
	# the parks with a circle of 7, laid as a 6, or an arc with no room to turn where it lay).
	_placement()
	var treat: Manifest.SpriteDef = Manifest.SPRITES["treat"]
	var trails: Array[Placement.TreatGroup] = []
	for g: Placement.TreatGroup in _pl_groups:
		if g.shape == "s":
			trails.append(g)
	check(trails.size() >= 2, "%d trails" % trails.size())
	check(trails.size() <= 4, "%d trails" % trails.size())
	for g: Placement.TreatGroup in trails:
		# Laid as drawn, upright: both ends one above the other on screen, and each bone clear of
		# the next (13 x 8 px, bobbing): a bone's width across, or its height and the bob up.
		var e0: SvProjection.Vec2 = SvProjection.grid_to_screen(g.points[0].x, g.points[0].y)
		var e1: SvProjection.Vec2 = SvProjection.grid_to_screen(g.points[g.points.size() - 1].x, g.points[g.points.size() - 1].y)
		check(absf(e0.x - e1.x) < 1e-6, "ends %s and %s" % [e0.x, e1.x])
		for k: int in range(1, g.points.size()):
			var a: SvProjection.Vec2 = SvProjection.grid_to_screen(g.points[k - 1].x, g.points[k - 1].y)
			var b: SvProjection.Vec2 = SvProjection.grid_to_screen(g.points[k].x, g.points[k].y)
			check_eq(absf(b.x - a.x) >= treat.w or absf(b.y - a.y) >= treat.h + Config.TREAT.BOB, true, "bone %d" % k)

func test_treat_placement_keeps_two_bones_of_a_group_treat_min_screen_gap_apart_on_screen() -> void:
	# Measured: the closest are 11.2 px apart (a circle of 6, 5 px across and 10 up). Over seeds
	# 1 to 40 too, where 3 parks have an arc of 6 with no room to turn where it lies, and are laid
	# again at the clear turns alone.
	_placement()
	for k: int in _pl_groups.size():
		var g: Placement.TreatGroup = _pl_groups[k]
		check(_screen_gap_px(g.points) >= Config.TREAT.MIN_SCREEN_GAP, "group %d: %s %d" % [k, g.shape, g.points.size()])
	for seed_value: int in range(1, 41):
		for g: Placement.TreatGroup in _park(seed_value):
			check(_screen_gap_px(g.points) >= Config.TREAT.MIN_SCREEN_GAP, "seed %d: %s %d" % [seed_value, g.shape, g.points.size()])

## The golden file's groups (fixture placement/before: tests/fixtures/greenZoneTreats.json with its doubles as bits).
func _before() -> Array[Placement.TreatGroup]:
	var out: Array[Placement.TreatGroup] = []
	for g: Array in Fixtures.load("placement/before"):
		out.append(Placement.TreatGroup.new(g[0], _fixture_points(g[1])))
	return out

static func _fixture_points(rows: Array) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for p: Array in rows:
		out.append(SvProjection.Vec2.new(p[0], p[1]))
	return out

func _middle(g: Placement.TreatGroup) -> SvProjection.Vec2:
	var sx: float = 0.0
	var sy: float = 0.0
	for p: SvProjection.Vec2 in g.points:
		sx += p.x
	for p: SvProjection.Vec2 in g.points:
		sy += p.y
	return SvProjection.Vec2.new(sx / g.points.size(), sy / g.points.size())

## A group's points against the TS's (toEqual there): the same count, each coordinate within check_near (the shapes go
## through Math.cos and sin).
func _check_points_near(got: Array[SvProjection.Vec2], want: Array[SvProjection.Vec2], msg: String) -> void:
	check_eq(got.size(), want.size(), msg + ": points")
	if got.size() != want.size():
		return
	for k: int in got.size():
		check_near(got[k].x, want[k].x, "%s #%d x" % [msg, k])
		check_near(got[k].y, want[k].y, "%s #%d y" % [msg, k])

func test_treat_placement_turns_only_the_groups_that_stacked_two_bones_where_they_lay_the_rest_of_the_park_is_as_it_was() -> void:
	# tests/fixtures/greenZoneTreats.json: the groups as laid before TREAT.MIN_SCREEN_GAP (at
	# 081d71e). 7 of them had two bones 10.2 to 10.6 px apart nearly straight up the screen: the
	# arcs of 5 and 6 and both diamonds of 5. Each keeps its shape and size, turned round its spot
	# (its middle moves 0.3 to 1.1 tiles); every other group keeps its exact points (within check_near here: the TS's
	# toEqual, of doubles made through cos and sin).
	_placement()
	var before: Array[Placement.TreatGroup] = _before()
	var stacked: Array[int] = []
	for k: int in before.size():
		if _screen_gap_px(before[k].points) < Config.TREAT.MIN_SCREEN_GAP:
			stacked.append(k)
	check_eq(stacked, [10, 11, 14, 19, 20, 21, 22] as Array[int])
	var names: Array[String] = []
	for k: int in stacked:
		names.append("%s %d" % [before[k].shape, before[k].points.size()])
	check_eq(names, ["arc 5", "arc 6", "arc 6", "arc 5", "diamond 5", "diamond 5", "arc 6"] as Array[String])
	check_eq(_pl_groups.size(), before.size())
	for k: int in mini(_pl_groups.size(), before.size()):
		var g: Placement.TreatGroup = _pl_groups[k]
		var was: Placement.TreatGroup = before[k]
		if not stacked.has(k):
			check_eq(g.shape, was.shape, "group %d" % k)
			_check_points_near(g.points, was.points, "group %d" % k)
			continue
		check_eq([g.shape, g.points.size()], [was.shape, was.points.size()], "group %d" % k)
		check_eq(_same_points(g.points, was.points), false, "group %d" % k)
		var mg: SvProjection.Vec2 = _middle(g)
		var mw: SvProjection.Vec2 = _middle(was)
		check(JsMath.hypot(mg.x - mw.x, mg.y - mw.y) < 1.2, "group %d" % k)

func test_treat_placement_is_not_a_trail_to_follow() -> void:
	# Treats each within 1.6 tiles of the next chain no further than one group (an S trail of
	# 11 at most: the trails are short, and lead nowhere).
	_placement()
	check(_chains(_pl_treats, 1.6).max() <= _largest(), "1.6")
	# Nor at 3 tiles: the old road trail (a treat every ~2.5 tiles) chained all 48 of its treats.
	check(_chains(_pl_treats, 3).max() <= _largest(), "3")

func test_treat_placement_covers_the_whole_park_no_reachable_ground_far_from_a_treat() -> void:
	# Measured: no dry reachable tile more than 10.1 tiles from a treat, 92 % within 6 (9.7
	# before TREAT.MIN_SCREEN_GAP turned 7 groups where they lay; 9.5 and 90 % before the S
	# trails; the 88 single treats before the groups: 10.1 and 96 %, grouping them leaves wider
	# gaps between groups).
	# (Godot-only, for speed and output-neutral: a treat whose |dx| or |dy| is already at least the nearest so far is
	# skipped: JsMath.hypot is never below max(|dx|, |dy|), so the minimum is the same.)
	_placement()
	var gaps: PackedFloat64Array = PackedFloat64Array()
	for j: int in _pl_map.height:
		for i: int in _pl_map.width:
			var k: int = _pl_map.index(i, j)
			if not _pl_map.playable[k] or _pl_reach[k] < 0:
				continue
			var best: float = INF
			for p: SvProjection.Vec2 in _pl_treats:
				var dx: float = p.x - i - 0.5
				var dy: float = p.y - j - 0.5
				if absf(dx) >= best or absf(dy) >= best:
					continue
				best = JsMath.min(best, JsMath.hypot(dx, dy))
			gaps.append(best)
	var most: float = -INF
	var within: int = 0
	for g: float in gaps:
		most = JsMath.max(most, g)
		if g <= 6:
			within += 1
	check(most <= 10.5, "the widest gap %s" % most)
	check(float(within) / gaps.size() >= 0.88, "within 6: %s" % (float(within) / gaps.size()))

func test_treat_placement_scatters_them_over_the_road_the_loops_the_lawns_and_the_spine_start_to_exit() -> void:
	_placement()
	var progress: PackedFloat64Array = PackedFloat64Array()
	for t: SvProjection.Vec2 in _pl_treats:
		progress.append(_pl_map.progress_at(t.x, t.y))
	var lo: float = INF
	var hi: float = -INF
	for p: float in progress:
		lo = JsMath.min(lo, p)
		hi = JsMath.max(hi, p)
	check(lo < 0.1, "min progress %s" % lo)
	check(hi > 0.9, "max progress %s" % hi)
	for band: int in 5:
		var in_band: int = 0
		for p: float in progress:
			if p >= band / 5.0 and p < (band + 1) / 5.0:
				in_band += 1
		check(in_band >= 15, "progress band %d: %d" % [band, in_band])
	var on_the_road: int = 0
	var west: int = 0
	var east: int = 0
	for t: SvProjection.Vec2 in _pl_treats:
		var r: PackedFloat64Array = _on_road(t.x, t.y)
		if r[0] <= 2:
			on_the_road += 1
		if r[0] >= 6:
			if r[2] < 0:
				west += 1
			if r[2] > 0:
				east += 1
	check(on_the_road >= 15, "on the road %d" % on_the_road)
	check(west >= 15, "west: the spine %d" % west)
	check(east >= 15, "east: the loops %d" % east)
	var ground: Dictionary[int, bool] = {}
	for t: SvProjection.Vec2 in _pl_treats:
		ground[_pl_map.ground_at(floori(t.x), floori(t.y))] = true
	check_eq(ground.has(Tiles.Ground.PATH) and ground.has(Tiles.Ground.GRASS), true)

# --- Energy -----------------------------------------------------------------------------------------------------------

func test_energy_drains_while_running_and_empties_after_a_full_sprint() -> void:
	var e: Needs.Energy = Needs.Energy.new()
	var sprint: float = Config.ENERGY.MAX / Config.ENERGY.DRAIN_RUN
	var event: String = ""
	var t: float = 0.0
	while t < sprint + 0.1:
		# `e.update(0.05, 'run') ?? event`: null ("") keeps the last event.
		var got: String = e.update(0.05, "run")
		if got != "":
			event = got
		t += 0.05
	check_eq(event, "empty")
	check_bits(e.value, 0)
	check_eq(e.can_run, false)

func test_energy_a_sprint_from_full_lasts_7_s_and_walking_refills_it_from_empty_in_3_s_the_owners_numbers() -> void:
	check_eq([Config.ENERGY.SPRINT_TIME, Config.ENERGY.RECHARGE_TIME], [7.0, 3.0])
	var dt: float = 1.0 / 60.0
	var e: Needs.Energy = Needs.Energy.new()
	var ran: float = 0.0
	var n: int = 0
	while e.update(dt, "run") != "empty" and n < LOOP_CAP:
		ran += dt
		n += 1
	check(n < LOOP_CAP, "it empties")
	check_abs(ran + dt, 7, 0.05, "the sprint")
	var walked: float = 0.0
	n = 0
	while e.value < Config.ENERGY.MAX and n < LOOP_CAP:
		e.update(dt, "walk")
		walked += dt
		n += 1
	check(n < LOOP_CAP, "it fills")
	check_abs(walked, 3, 0.05, "the refill")
	# Standing still keeps recovering faster in the old proportion (24 to 13): full in 1.6 s.
	check_abs(Config.ENERGY.RECOVER_IDLE / Config.ENERGY.RECOVER_WALK, 24.0 / 13.0, 5e-10)
	check_abs(Config.ENERGY.MAX / Config.ENERGY.RECOVER_IDLE, 1.625, 5e-4)

func test_energy_stays_tired_until_it_recovers_to_min_to_run() -> void:
	var e: Needs.Energy = Needs.Energy.new()
	e.value = 0.5
	check_eq(e.update(1, "run"), "empty")
	var needed: float = Config.ENERGY.MIN_TO_RUN / Config.ENERGY.RECOVER_IDLE
	check_eq(e.update(needed * 0.9, "idle"), "")
	check_eq(e.can_run, false)
	check_eq(e.update(needed * 0.2, "idle"), "ready")
	check_eq(e.can_run, true)

func test_energy_recovers_faster_standing_than_walking_slower_when_hungry() -> void:
	var idle: Needs.Energy = Needs.Energy.new()
	var walk: Needs.Energy = Needs.Energy.new()
	var hungry: Needs.Energy = Needs.Energy.new()
	for e: Needs.Energy in [idle, walk, hungry]:
		e.value = 10
	hungry.recovery = Config.ENERGY.HUNGRY_RECOVERY
	idle.update(1, "idle")
	walk.update(1, "walk")
	hungry.update(1, "idle")
	check(idle.value > walk.value, "standing recovers faster")
	check(hungry.value < idle.value, "slower when hungry")
	check(idle.value <= Config.ENERGY.MAX, "never past the max")

# --- the fixtures of scripts/godot/dump/placement.dump.ts (Godot-only) -------------------------------------------------

## Groups against a fixture's [[shape, [[x, y], ...]], ...]: the same shapes and sizes, each coordinate within check_near.
func _check_groups(got: Array[Placement.TreatGroup], want: Array, msg: String) -> void:
	check_eq(got.size(), want.size(), msg + ": groups")
	for k: int in mini(got.size(), want.size()):
		var w: Array = want[k]
		check_eq(got[k].shape, w[0], "%s: group %d" % [msg, k])
		_check_points_near(got[k].points, _fixture_points(w[1]), "%s: group %d" % [msg, k])

func test_fixture_level1() -> void:
	_placement()
	var f: Dictionary = Fixtures.load("placement/level1")
	check_bits(float(Levels.LEVEL_1["seed"]), f["seed"])
	check_bits(float(Levels.LEVEL_1["spawns"]["treats"]["count"]), f["count"])
	_check_groups(_pl_groups, f["groups"], "level1")
	_check_points_near(_pl_treats, _fixture_points(f["treats"]), "level1 treats")

func test_fixture_seeds() -> void:
	for row: Array in Fixtures.load("placement/seeds"):
		_check_groups(_park(int(row[0])), row[1], "seed %d" % int(row[0]))

func test_fixture_routes() -> void:
	_placement()
	for row: Array in Fixtures.load("placement/routes"):
		var ends: Array[SvProjection.Vec2] = _fixture_points(row[3])
		var from: Level.TilePoint = Level.TilePoint.new(int(row[1]), int(row[2]))
		var route: Placement.TreatRoute
		if row[4] == null:
			route = Placement.TreatRoute.new(from, ends)
		elif row[5] == null:
			route = Placement.TreatRoute.new(from, ends, _fixture_points(row[4]))
		else:
			route = Placement.TreatRoute.new(from, ends, _fixture_points(row[4]), row[5])
		var got: Array[Placement.TreatGroup] = Placement.treat_groups(_pl_map, {"count": row[6]}, row[7], route)
		_check_groups(got, row[8], "route %s" % row[0])

func test_fixture_shapes() -> void:
	var cases: Array = Fixtures.load("placement/shapes")
	check_eq(cases.size(), 6 * 13 * 11 * 2)
	for row: Array in cases:
		var got: Array[SvProjection.Vec2] = Placement.group_shape(row[0], int(row[1]), row[2], row[3])
		var expected: Array[SvProjection.Vec2] = _fixture_points(row[4])
		# The old one-item circle used the rounding error in sin(PI) as a chord.
		if row[0] == "circle" and row[1] == 1:
			expected = [SvProjection.Vec2.new(0.0, 0.0)]
		_check_points_near(got, expected, "%s %d at %s%s" % [row[0], int(row[1]), row[2],
			" mirrored" if row[3] else ""])

func test_fixture_turns() -> void:
	var f: Dictionary = Fixtures.load("placement/turns")
	for row: Array in f["turns"]:
		var want: Array = []
		for t: Array in row[2]:
			want.append([int(t[0]), t[1]])
		check_eq(_turn_pairs(Placement.group_turns(row[0], row[1])), want, "groupTurns %s %s" % [row[0], row[1]])
	for row: Array in f["clear"]:
		var want: Array = []
		for t: Array in row[3]:
			want.append([int(t[0]), t[1]])
		check_eq(_turn_pairs(Placement.clear_turns(row[0], int(row[1]), row[2])), want,
			"clearTurns %s %d from %s" % [row[0], int(row[1]), row[2]])

func test_fixture_spots() -> void:
	_placement()
	var map: GameMap = _pl_map
	var accepts: Dictionary[String, Callable] = {
		"none": Callable(),
		"mod3": func(i: int, j: int) -> bool: return (i + j) % 3 != 0,
		"ahead": func(i: int, j: int) -> bool: return map.progress_at(i + 0.5, j + 0.5) >= 0.3,
		"never": func(_i: int, _j: int) -> bool: return false,
	}
	var found: int = 0
	for row: Array in Fixtures.load("placement/spots"):
		var rng: Rng = Rng.new(row[0])
		var accept: Callable = accepts[row[5]]
		var s: SvProjection.Vec2
		if accept.is_null():
			s = Placement.random_spot_near(map, row[1], row[2], row[3], row[4], rng)
		else:
			s = Placement.random_spot_near(map, row[1], row[2], row[3], row[4], rng, accept)
		var at: String = "spot seed %d (%s)" % [int(row[0]), row[5]]
		if row[6] == null:
			check(s == null, at + ": null")
		else:
			found += 1
			check(s != null, at + ": a spot")
			if s != null:
				check_bits(s.x, row[6][0], at)
				check_bits(s.y, row[6][1], at)
		check_bits(rng.next(), row[7], at + ": the draws")
	check(found > 0, "some spots found")

func test_fixture_scoring() -> void:
	var f: Dictionary = Fixtures.load("placement/scoring")
	for row: Array in f["stars"]:
		check_bits(Scoring.stars_from_health(row[0]), row[1], "stars %s" % row[0])
	for row: Array in f["final"]:
		check_bits(Scoring.final_health(row[0], row[1], row[2]), row[3], "final %s %s %s" % [row[0], row[1], row[2]])
	for row: Array in f["time_bonus"]:
		check_bits(Scoring.time_bonus(row[0], row[1]), row[2], "timeBonus %s %s" % [row[0], row[1]])
	for row: Array in f["star_bonus"]:
		check_bits(Scoring.star_bonus(row[0]), row[1], "starBonus %s" % row[0])
	for row: Array in f["format_time"]:
		check_eq(Scoring.format_time(row[0]), row[1], "formatTime %s" % row[0])
	for row: Array in f["format_score"]:
		check_eq(Scoring.format_score(row[0]), row[1], "formatScore %s" % row[0])
	for row: Array in f["new_stats"]:
		var got: Dictionary = Scoring.new_stats(row[0]).entries()
		var want: Dictionary = row[1]
		check_eq(got.keys(), want.keys(), "newStats keys")
		for key: String in want:
			check_bits(got[key], want[key], "newStats %s %s" % [row[0], key])
