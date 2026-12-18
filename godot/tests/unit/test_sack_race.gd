extends TestCase
## Port of tests/sackRace.test.ts: the sacks' rules (godot/src/systems/story/sack_race.gd, SackRaceRules), each it() a
## test_* method, the describes "the runs", "stopped, carried, declared", "the end" and "the autopilot" in order.
## `toBeCloseTo(x, 1)` is |got - x| < 0.05 (`_close`).
## Then the fixture checks (scripts/godot/dump/sack_rules.dump.ts, area sack_rules), every number exactly (+ - * /,
## Math.hypot (V8's algorithm, exact in Godot too), Math.max, comparisons): `config` (STORY.SACKS in its key order, 7.9's
## pile from Godot's own map data), `choose` (choosePath over 7.9's doors, the test's, ties, minStart on a door's distance
## exactly), `runs` and `made` (races stepped as the glue steps them by the dump's stand-in, played here the same way:
## every row's state, events, sacks and pilotAim exactly), `done`, `pilot` (pilotAim over states made by hand, `ahead`'s
## calls) and `throws` (the TS's TypeError when no door is chosen).

const DT: float = 1.0 / 60.0


static func _cfg() -> Dictionary:
	return SackRaceRules.tuned()


static func _v(x: float, y: float) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(x, y)


static func _starts() -> Array:
	return [_v(0, 0), _v(20, 0), _v(40, 0)]


static func _posts() -> Array:
	return [_v(0, 30)]


static func _far() -> SvProjection.Vec2:
	return _v(100, 100)


## Steps the race with him standing at `me` until `pred` holds (at most a minute).
static func _until(s: SackRaceRules.SackRaceState, me: SvProjection.Vec2, pred: Callable) -> void:
	var k: int = 0
	while k < 3600 and not pred.call():
		SackRaceRules.step_sack_race(s, me, _starts(), _posts(), DT, _cfg())
		k += 1


static func _step(s: SackRaceRules.SackRaceState, me: SvProjection.Vec2) -> Array[Dictionary]:
	return SackRaceRules.step_sack_race(s, me, _starts(), _posts(), DT, _cfg())


## The events' kinds (the TS's `.map((e) => e.kind)`).
static func _kinds(ev: Array[Dictionary]) -> Array:
	var out: Array = []
	for e: Dictionary in ev:
		out.append(e["kind"])
	return out


## toBeCloseTo(want, 1): |got - want| < 10^-1 / 2.
func _close(got: float, want: float, msg: String = "") -> void:
	if not (absf(got - want) < 0.05):
		check(false, "%s: %s, want %s (toBeCloseTo 1)" % [msg, String.num(got, 17), String.num(want, 17)])


## A number for a message (any double: JsNumber.to_str has no exponent form).
static func _n(x: float) -> String:
	return String.num_scientific(x)


# --- describe('the sacks: the runs') -------------------------------------------------------------------------------

func test_the_first_starts_after_first_s_the_next_every_s_later_never_more_than_at_once_at_a_time() -> void:
	var cfg: Dictionary = _cfg()
	var s: SackRaceRules.SackRaceState = SackRaceRules.new_sack_race(cfg)
	_until(s, _far(), func() -> bool: return s.started == 1.0)
	_close(s.t, cfg["FIRST"], "the first")
	_until(s, _far(), func() -> bool: return s.started == 2.0)
	_close(s.t, float(cfg["FIRST"]) + float(cfg["EVERY"]), "the second")
	# Both still running: the third waits for a slot.
	for _i: int in ceili(float(cfg["EVERY"]) * 2.0 / DT):
		_step(s, _far())
	check_bits(SackRaceRules.running_count(s), cfg["AT_ONCE"], "running")
	check_bits(s.started, cfg["AT_ONCE"], "started")
	SackRaceRules.escaped(s, s.sacks[0])
	_step(s, _far())
	check_bits(s.started, 3.0, "started after an escape")


func test_from_the_door_nearest_him_not_too_near_never_the_same_path_twice_in_a_row() -> void:
	var min_start: float = _cfg()["MIN_START"]
	check_bits(SackRaceRules.choose_path(_starts(), _v(18, 0), -1, min_start), 0.0)
	check_bits(SackRaceRules.choose_path(_starts(), _v(30, 0), -1, min_start), 1.0)
	check_bits(SackRaceRules.choose_path(_starts(), _v(30, 0), 1, min_start), 2.0)
	# Every door too near: the farthest.
	check_bits(SackRaceRules.choose_path(_starts(), _v(20, 0), -1, 50), 0.0)


func test_a_runner_sprints_once_when_he_comes_near() -> void:
	var cfg: Dictionary = _cfg()
	var s: SackRaceRules.SackRaceState = SackRaceRules.new_sack_race(cfg)
	_until(s, _far(), func() -> bool: return s.started == 1.0)
	var k: SackRaceRules.Sack = s.sacks[0]
	check_bits(SackRaceRules.runner_speed(k, cfg), cfg["SPEED"])
	var me: SvProjection.Vec2 = _v(k.x + float(cfg["SPRINT_NEAR"]) - 0.1, k.y)
	check(_kinds(_step(s, me)).has("sprint"), "a sprint")
	check_bits(SackRaceRules.runner_speed(k, cfg), cfg["SPRINT"])
	for _i: int in ceili(float(cfg["SPRINT_TIME"]) / DT) + 1:
		_step(s, me)
	check_bits(SackRaceRules.runner_speed(k, cfg), cfg["SPEED"])
	check_eq(k.sprinted, true)
	check(float(cfg["SPRINT"]) < 7.5, "SPRINT < 7.5")


# --- describe('the sacks: stopped, carried, declared') -------------------------------------------------------------

static func _running() -> SackRaceRules.SackRaceState:
	var s: SackRaceRules.SackRaceState = SackRaceRules.new_sack_race(_cfg())
	_until(s, _far(), func() -> bool: return s.started == 1.0)
	return s


func test_a_touch_stops_a_runner_and_he_has_the_sack() -> void:
	var s: SackRaceRules.SackRaceState = _running()
	var k: SackRaceRules.Sack = s.sacks[0]
	var ev: Array = _kinds(_step(s, _v(k.x + 0.3, k.y)))
	check(ev.has("stopped"), "stopped: %s" % str(ev))
	check(ev.has("picked"), "picked: %s" % str(ev))
	check(SackRaceRules.carried_sack(s) == k, "he has it")


func test_a_bark_stops_every_runner_in_its_reach_a_swing_only_close_by() -> void:
	var cfg: Dictionary = _cfg()
	var s: SackRaceRules.SackRaceState = _running()
	var k: SackRaceRules.Sack = s.sacks[0]
	check_eq(SackRaceRules.blow_at(s, _v(k.x + float(cfg["BARK_RANGE"]) + 0.1, k.y), "bark", cfg).size(), 0, "bark")
	check_eq(SackRaceRules.blow_at(s, _v(k.x + float(cfg["SWORD_RANGE"]) + 0.1, k.y), "sword", cfg).size(), 0, "sword")
	check_eq(_kinds(SackRaceRules.blow_at(s, _v(k.x + float(cfg["BARK_RANGE"]) - 0.1, k.y), "bark", cfg)), ["stopped"])
	check_eq(k.where, "lying")


func test_picked_up_within_pickup_declared_within_deliver_of_a_post_one_at_a_time() -> void:
	var cfg: Dictionary = _cfg()
	var s: SackRaceRules.SackRaceState = _running()
	var k: SackRaceRules.Sack = s.sacks[0]
	SackRaceRules.blow_at(s, _v(k.x + 1, k.y), "bark", cfg)
	_step(s, _v(k.x + float(cfg["PICKUP"]) + 0.2, k.y))
	check_eq(k.where, "lying")
	_step(s, _v(k.x + float(cfg["PICKUP"]) - 0.1, k.y))
	check_eq(k.where, "carried")
	var post: SvProjection.Vec2 = _posts()[0]
	var ev: Array[Dictionary] = _step(s, _v(post.x + float(cfg["DELIVER"]) - 0.1, post.y))
	# toContainEqual({ kind: 'declared', sack: k, post: 0 }): that event, those keys in that order.
	var found: bool = false
	for e: Dictionary in ev:
		if e.keys() == ["kind", "sack", "post"] and e["kind"] == "declared" and e["sack"] == k and e["post"] is float \
				and e["post"] == 0.0:
			found = true
	check(found, "declared at post 0: %s" % str(ev))
	check_bits(s.declared, 1.0)
	check(SackRaceRules.carried_sack(s) == null, "none carried")


func test_knocked_down_the_sack_lies_where_he_fell_and_stays_there_a_moment() -> void:
	var cfg: Dictionary = _cfg()
	var s: SackRaceRules.SackRaceState = _running()
	var k: SackRaceRules.Sack = s.sacks[0]
	_step(s, _v(k.x, k.y))
	check(SackRaceRules.carried_sack(s) == k, "carried")
	var at: SvProjection.Vec2 = _v(12, 14)
	check_eq(_kinds(SackRaceRules.fall(s, at, cfg)), ["fell"])
	check_eq(k.where, "lying")
	check_bits(k.x, 12.0)
	check_bits(k.y, 14.0)
	_step(s, at)
	check_eq(k.where, "lying")
	for _i: int in ceili(float(cfg["REPICK"]) / DT) + 1:
		_step(s, at)
	check_eq(k.where, "carried")


func test_a_runner_at_the_quay_gets_away_with_it_only_a_runner_can() -> void:
	var s: SackRaceRules.SackRaceState = _running()
	var k: SackRaceRules.Sack = s.sacks[0]
	check_eq(_kinds(SackRaceRules.escaped(s, k)), ["lost"])
	check_bits(s.lost, 1.0)
	check_eq(SackRaceRules.escaped(s, k).size(), 0, "again")
	check_bits(s.lost, 1.0)


# --- describe('the sacks: the end') --------------------------------------------------------------------------------

func test_is_over_once_every_run_has_started_and_every_sack_is_declared_or_got_away() -> void:
	var cfg: Dictionary = _cfg()
	var s: SackRaceRules.SackRaceState = SackRaceRules.new_sack_race(cfg)
	check_eq(SackRaceRules.sack_race_done(s, cfg), false)
	var runs: int = int(cfg["RUNS"])
	for n: int in runs:
		_until(s, _far(), func() -> bool: return s.started > n)
		var k: SackRaceRules.Sack = s.sacks[n]
		if n % 2 != 0:
			SackRaceRules.escaped(s, k)
		else:
			_step(s, _v(k.x, k.y))
			var post: SvProjection.Vec2 = _posts()[0]
			_step(s, post)
		if n < runs - 1:
			check_eq(SackRaceRules.sack_race_done(s, cfg), false, "after run %d" % n)
	check_eq(SackRaceRules.sack_race_done(s, cfg), true)
	check_bits(s.declared + s.lost, cfg["RUNS"])
	check_eq(SackRaceRules.oath_kept(s, cfg), s.declared >= float(cfg["GOOD"]))


func test_a_sack_lying_in_the_street_keeps_it_going() -> void:
	var cfg: Dictionary = _cfg()
	var s: SackRaceRules.SackRaceState = SackRaceRules.new_sack_race(cfg)
	for n: int in int(cfg["RUNS"]):
		_until(s, _far(), func() -> bool: return s.started > n)
		SackRaceRules.escaped(s, s.sacks[n])
	check_eq(SackRaceRules.sack_race_done(s, cfg), true)
	s.sacks[0].where = "lying"
	check_eq(SackRaceRules.sack_race_done(s, cfg), false)


func test_the_quota_can_be_met_good_of_runs() -> void:
	var cfg: Dictionary = _cfg()
	check(float(cfg["GOOD"]) <= float(cfg["RUNS"]), "GOOD <= RUNS")
	check(float(cfg["GOOD"]) > float(cfg["RUNS"]) / 2.0, "GOOD > RUNS / 2")


# --- describe('the sacks: the autopilot') --------------------------------------------------------------------------

static func _ahead() -> Callable:
	return func(k: SackRaceRules.Sack) -> SvProjection.Vec2: return _v(k.x + 1, k.y)


static func _sack(run: float, path: float, where: String, x: float, y: float) -> SackRaceRules.Sack:
	return SackRaceRules.Sack.new(run, path, where, x, y, 0, false)


func test_carrying_to_the_nearest_post_walking() -> void:
	var cfg: Dictionary = _cfg()
	var s: SackRaceRules.SackRaceState = SackRaceRules.new_sack_race(cfg)
	s.sacks.append(_sack(0, 0, "carried", 5, 5))
	var aim: SackRaceRules.SackAim = SackRaceRules.pilot_aim(s, _v(5, 5), _posts(), _ahead(), 99, cfg)
	check(aim != null, "an aim")
	if aim != null:
		check_bits(aim.target.x, 0.0)
		check_bits(aim.target.y, 30.0)
		check_eq(aim.act, false)
		check_eq(aim.run, false)


func test_a_sack_lying_to_it_a_runner_in_range_ahead_of_him_barking_when_in_reach_out_of_range_nothing() -> void:
	var cfg: Dictionary = _cfg()
	var s: SackRaceRules.SackRaceState = SackRaceRules.new_sack_race(cfg)
	s.sacks.append(_sack(0, 0, "running", 10, 0))
	check(SackRaceRules.pilot_aim(s, _v(30, 0), _posts(), _ahead(), 10, cfg) == null, "out of range")
	var aim: SackRaceRules.SackAim = SackRaceRules.pilot_aim(s, _v(15, 0), _posts(), _ahead(), 10, cfg)
	check(aim != null, "in range")
	if aim != null:
		check_bits(aim.target.x, 11.0)
		check_bits(aim.target.y, 0.0)
		check_eq(aim.act, false)
		check_eq(aim.run, true)
	var near: SackRaceRules.SackAim = SackRaceRules.pilot_aim(s, _v(12, 0), _posts(), _ahead(), 10, cfg)
	check(near != null and near.act, "barking in reach")
	s.sacks.append(_sack(1, 1, "lying", 20, 0))
	var lying: SackRaceRules.SackAim = SackRaceRules.pilot_aim(s, _v(15, 0), _posts(), _ahead(), 10, cfg)
	check(lying != null, "to the sack lying")
	if lying != null:
		check_bits(lying.target.x, 20.0)
		check_bits(lying.target.y, 0.0)


# --- the fixtures (sack_rules) -------------------------------------------------------------------------------------

## A fixture's [x, y] as an SvProjection.Vec2.
static func _pt(a: Array) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(a[0], a[1])


static func _pts(list: Array) -> Array:
	var out: Array = []
	for a: Array in list:
		out.append(_pt(a))
	return out


## A config from the dump's entries.
static func _from_entries(entries: Array) -> Dictionary:
	var out: Dictionary = {}
	for e: Array in entries:
		out[e[0]] = e[1]
	return out


## A config as [[key, value], ...] in its key order.
static func _entries(cfg: Dictionary) -> Array:
	var out: Array = []
	for k: Variant in cfg:
		out.append([String(k), cfg[k]])
	return out


## Where `got` first differs from `want`: numbers by their bits (any NaN for any NaN), the rest by value ("" when equal).
static func _diff(got: Variant, want: Variant, path: String) -> String:
	var gt: int = typeof(got)
	var wt: int = typeof(want)
	if (gt == TYPE_FLOAT or gt == TYPE_INT) and (wt == TYPE_FLOAT or wt == TYPE_INT):
		var a: float = float(got)
		var b: float = float(want)
		if (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b):
			return ""
		return "%s: %s, want %s" % [path, _n(a), _n(b)]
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


func test_the_tuned_numbers_are_the_ts_in_its_key_order_and_7_9_s_pile_is_godot_s_marker() -> void:
	var f: Dictionary = Fixtures.load("sack_rules/config")
	check_eq(_diff(_entries(_cfg()), f["tuned"], "tuned"), "")
	# tuned() is fresh: changing what it gave changes nothing of the next.
	var a: Dictionary = _cfg()
	a["RUNS"] = 0.0
	check_eq(_diff(_entries(_cfg()), f["tuned"], "tuned again"), "")
	# The pile (the first post) is marker 0 of the burned quarter, as the glue reads it (`ctx.marker('0')`).
	var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS["burnedQuarter"]
	var level: Level.LevelData = Level.parse_ascii_map(def.rows, def.base, false)
	var m: Level.TilePoint = level.markers["0"]
	check_bits(m.i + 0.5, f["posts"][0][0], "pile x")
	check_bits(m.j + 0.5, f["posts"][0][1], "pile y")
	check_eq((f["doors"] as Array).size(), 8, "doors")
	for k: int in 8:
		check_eq(_diff(f["doors"][k], f["paths"][k][0], "door %d" % k), "")


func test_choose_path_is_the_ts_over_the_doors_every_last_ties_and_min_start_on_a_distance() -> void:
	var f: Dictionary = Fixtures.load("sack_rules/choose")
	var lists: Array = []
	for l: Array in f["lists"]:
		lists.append(_pts(l))
	var rows: Array = f["rows"]
	# The real doors' grid (7 x 7 x 10 lasts x 2), minStart on a distance (5 x 8 x 2 x 2), the test's doors (25 x 5 x
	# 5), one, two and no door (3 x 3 x 3 x 3), the ties (5 x 5 x 4), NaN (2 x 2).
	check_eq(rows.size(), 980 + 160 + 625 + 81 + 100 + 4, "rows")
	var bad: int = 0
	var answers: Dictionary = {}
	for row: Array in rows:
		var got: float = SackRaceRules.choose_path(lists[int(row[0])], _v(row[1], row[2]), row[3], row[4])
		answers[got] = true
		if JsNumber.raw(got) != JsNumber.raw(row[5]):
			bad += 1
			if bad <= 5:
				check(false, "list %d me %s %s last %s minStart %s: %s, want %s" % [row[0], _n(row[1]), _n(row[2]),
					row[3], _n(row[4]), got, row[5]])
	check_eq(bad, 0, "rows that differ")
	for want: float in [-1.0, 0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0]:
		check(answers.has(want), "an answer %s" % want)


## A race played as the dump's stand-in plays it (scripts/godot/dump/sack_rules.dump.ts, `play`).
class Race:
	var s: SackRaceRules.SackRaceState
	var me: SvProjection.Vec2 = SvProjection.Vec2.new(0, 0)
	var legs: Array[int] = []
	var moving: bool = false
	## "" (none), "to" (tx, ty, tv) or "chase" (ti, tv).
	var target: String = ""
	var tx: float = 0.0
	var ty: float = 0.0
	var tv: float = 0.0
	var ti: int = 0


## Toward (x, y) at `step` a call: the point itself when it is that near (the dump's `toward`).
static func _toward(p: SvProjection.Vec2, x: float, y: float, step: float) -> void:
	var dx: float = x - p.x
	var dy: float = y - p.y
	var l: float = JsMath.hypot(dx, dy)
	if l <= step:
		p.x = x
		p.y = y
	else:
		p.x += (dx / l) * step
		p.y += (dy / l) * step


## Events as the dump writes them: [kind, sack index] plus `by` (stopped) or `post` (declared); a Dictionary whose keys
## are not the TS literal's (in its order) is written as "bad keys" (the row then differs).
static func _enc_events(s: SackRaceRules.SackRaceState, ev: Array[Dictionary]) -> Array:
	var out: Array = []
	for e: Dictionary in ev:
		var kind: String = e["kind"]
		var keys: Array = ["kind", "sack"]
		if kind == "stopped":
			keys.append("by")
		elif kind == "declared":
			keys.append("post")
		if e.keys() != keys:
			out.append(["bad keys", str(e.keys())])
			continue
		var row: Array = [kind, float(s.sacks.find(e["sack"]))]
		if kind == "stopped":
			row.append(e["by"])
		elif kind == "declared":
			row.append(e["post"])
		out.append(row)
	return out


## The glue's `ahead` with the stand-in's legs (the dump's `aheadOf`); notes each sack's index in `calls`.
static func _ahead_of(r: Race, paths: Array, cfg: Dictionary, calls: Array) -> Callable:
	return func(k: SackRaceRules.Sack) -> SvProjection.Vec2:
		var i: int = r.s.sacks.find(k)
		calls.append(float(i))
		var path: Array = paths[int(k.path)] if k.path >= 0 and k.path < paths.size() else []
		var leg: int = r.legs[i] if i >= 0 and i < r.legs.size() else -1
		if leg < 0 or leg >= path.size():
			return SvProjection.Vec2.new(k.x, k.y)
		var to: SvProjection.Vec2 = path[leg]
		var dd: float = JsMath.hypot(to.x - k.x, to.y - k.y)
		var lead: float = JsMath.min(dd, SackRaceRules.runner_speed(k, cfg) * float(cfg["PILOT_LEAD"]))
		if dd > 0:
			return SvProjection.Vec2.new(k.x + ((to.x - k.x) / dd) * lead, k.y + ((to.y - k.y) / dd) * lead)
		return SvProjection.Vec2.new(k.x, k.y)


## A row as the dump writes it, after the step.
static func _row(n: int, ev: Array[Dictionary], r: Race, paths: Array, posts: Array, chases: Array,
		cfg: Dictionary) -> Array:
	var s: SackRaceRules.SackRaceState = r.s
	var held: SackRaceRules.Sack = SackRaceRules.carried_sack(s)
	var sacks: Array = []
	for i: int in s.sacks.size():
		var k: SackRaceRules.Sack = s.sacks[i]
		sacks.append([k.run, k.path, k.where, k.x, k.y, k.sprint_left, k.sprinted, SackRaceRules.runner_speed(k, cfg),
			float(r.legs[i])])
	var pilot: Array = []
	for chase: float in chases:
		var calls: Array = []
		var aim: SackRaceRules.SackAim = SackRaceRules.pilot_aim(s, r.me, posts, _ahead_of(r, paths, cfg, calls), chase,
			cfg)
		pilot.append([calls, [aim.target.x, aim.target.y, aim.act, aim.run] if aim != null else null])
	return [float(n), _enc_events(s, ev), s.t, s.next, s.started, s.last, s.lock, s.declared, s.lost,
		SackRaceRules.running_count(s), float(s.sacks.find(held)) if held != null else -1.0,
		SackRaceRules.sack_race_done(s, cfg), SackRaceRules.oath_kept(s, cfg), r.me.x, r.me.y, sacks, pilot]


## Plays a run of the fixture; "" when every row is the TS's, else where it first differs.
func _play(run: Dictionary) -> String:
	var label: String = run["name"]
	var cfg: Dictionary = _from_entries(run["cfg"])
	var dt: float = run["dt"]
	var doors: Array = _pts(run["doors"])
	var paths: Array = []
	for p: Array in run["paths"]:
		paths.append(_pts(p))
	var posts: Array = _pts(run["posts"])
	var chases: Array = run["chases"]
	var every: int = int(run["every"])
	var ops: Dictionary = {}
	for op: Array in run["ops"]:
		var n: int = int(op[0])
		if not ops.has(n):
			ops[n] = []
		(ops[n] as Array).append(op.slice(1))
	var want: Array = run["rows"]
	var last_step: int = int((run["end"] as Array)[0])
	var r: Race = Race.new()
	r.s = SackRaceRules.new_sack_race(cfg)
	var w: int = 0
	var got_last: Array = []
	for n: int in range(1, last_step + 1):
		var ev: Array[Dictionary] = []
		var s: SackRaceRules.SackRaceState = r.s
		# (1) The runners.
		if r.moving:
			for i: int in s.sacks.size():
				var k: SackRaceRules.Sack = s.sacks[i]
				if k.where != "running":
					continue
				var path: Array = paths[int(k.path)]
				var to: SvProjection.Vec2 = path[r.legs[i]]
				var dx: float = to.x - k.x
				var dy: float = to.y - k.y
				var l: float = JsMath.hypot(dx, dy)
				var st: float = SackRaceRules.runner_speed(k, cfg) * dt
				if l <= st:
					k.x = to.x
					k.y = to.y
					r.legs[i] += 1
					if r.legs[i] >= path.size():
						ev.append_array(SackRaceRules.escaped(s, k))
				else:
					k.x += (dx / l) * st
					k.y += (dy / l) * st
		# (2) Him.
		if r.target == "to":
			_toward(r.me, r.tx, r.ty, r.tv * dt)
		elif r.target == "chase":
			var q: SackRaceRules.Sack = s.sacks[r.ti]
			_toward(r.me, q.x, q.y, r.tv * dt)
		# (3) The step's ops.
		var these: Array = ops.get(n, [])
		for op: Array in these:
			match String(op[0]):
				"me":
					r.me = SvProjection.Vec2.new(op[1], op[2])
				"to":
					r.target = "to"
					r.tx = op[1]
					r.ty = op[2]
					r.tv = op[3]
				"chase":
					r.target = "chase"
					r.ti = int(op[1])
					r.tv = op[2]
				"stop":
					r.target = ""
				"place":
					s.sacks[int(op[1])].x = op[2]
					s.sacks[int(op[1])].y = op[3]
				"blow":
					ev.append_array(SackRaceRules.blow_at(s, r.me, op[1], cfg))
				"fall":
					ev.append_array(SackRaceRules.fall(s, r.me, cfg))
				"escape":
					ev.append_array(SackRaceRules.escaped(s, s.sacks[int(op[1])]))
				"move":
					r.moving = float(op[1]) != 0.0
				"sprintLeft":
					s.sacks[int(op[1])].sprint_left = op[2]
				"lock":
					s.lock = op[1]
				_:
					return "%s: an op %s" % [label, str(op)]
		# (4) The step.
		var got: Array[Dictionary] = SackRaceRules.step_sack_race(s, r.me, doors, posts, dt, cfg)
		for e: Dictionary in got:
			if e["kind"] == "start":
				r.legs.append(1)
		ev.append_array(got)
		var done: bool = n == last_step
		if not ev.is_empty() or not these.is_empty() or n % every == 0 or done:
			got_last = _row(n, ev, r, paths, posts, chases, cfg)
			if w >= want.size():
				return "%s: a row at step %d past the TS's %d rows" % [label, n, want.size()]
			var d: String = _diff(got_last, want[w], "%s, step %d" % [label, n])
			if d != "":
				return d
			w += 1
	if w != want.size():
		return "%s: %d rows, want %d" % [label, w, want.size()]
	return _diff(got_last, run["end"], label + ", the end")


func test_the_runs_on_7_9_s_doors_and_the_test_s_are_the_ts_step_by_step() -> void:
	var runs: Array = Fixtures.load("sack_rules/runs")
	check_eq(runs.size(), 6, "runs")
	var events: Dictionary = {}
	for run: Dictionary in runs:
		check_eq(_play(run), "")
		for row: Array in run["rows"]:
			for e: Array in row[1]:
				events[e[0] if e.size() == 2 else "%s/%s" % [e[0], e[2] if e[2] is String else str(int(e[2]))]] = true
		var cfg: Dictionary = _from_entries(run["cfg"])
		check_eq(_diff(_entries(cfg), _entries(_cfg()), "%s: cfg" % run["name"]), "")
	for e: String in ["start", "sprint", "stopped/touch", "stopped/bark", "stopped/sword", "picked", "declared/0",
			"declared/1", "declared/2", "lost", "fell"]:
		check(events.has(e), "an event %s in the runs" % e)


func test_the_made_up_runs_meet_every_bound_exactly_as_the_ts() -> void:
	var runs: Array = Fixtures.load("sack_rules/made")
	check_eq(runs.size(), 9, "runs")
	for run: Dictionary in runs:
		check_eq(_play(run), "")


func test_sack_race_done_and_oath_kept_are_the_ts_over_states() -> void:
	var rows: Array = Fixtures.load("sack_rules/done")
	check_eq(rows.size(), 3 * 6 * 12 * 4, "rows")
	var letters: Dictionary = {"r": "running", "l": "lying", "c": "carried", "d": "declared", "x": "lost"}
	var seen: Dictionary = {}
	for row: Array in rows:
		var cfg: Dictionary = _cfg().merged({"RUNS": row[3], "GOOD": row[4]}, true)
		var s: SackRaceRules.SackRaceState = SackRaceRules.new_sack_race(cfg)
		s.started = row[0]
		var wheres: String = row[1]
		for k: int in wheres.length():
			s.sacks.append(_sack(k, 0, letters[wheres[k]], 0, 0))
		s.declared = row[2]
		var at: String = "started %s %s declared %s RUNS %s GOOD %s" % [_n(row[0]), wheres, _n(row[2]), row[3], row[4]]
		check_eq(SackRaceRules.sack_race_done(s, cfg), row[5], at + " done")
		check_eq(SackRaceRules.oath_kept(s, cfg), row[6], at + " kept")
		seen["%s%s" % [row[5], row[6]]] = true
	check_eq(seen.size(), 4, "every pair of answers")


func test_pilot_aim_is_the_ts_over_states_made_by_hand() -> void:
	var cases: Array = Fixtures.load("sack_rules/pilot")
	check_eq(cases.size(), 20, "cases")
	var cfg: Dictionary = _cfg()
	for c: Dictionary in cases:
		var s: SackRaceRules.SackRaceState = SackRaceRules.new_sack_race(cfg)
		var k: int = 0
		for q: Array in c["sacks"]:
			s.sacks.append(_sack(k, k, q[0], q[1], q[2]))
			k += 1
		var aheads: Array = _pts(c["aheads"])
		var calls: Array = []
		var ahead: Callable = func(sack: SackRaceRules.Sack) -> SvProjection.Vec2:
			var i: int = s.sacks.find(sack)
			calls.append(float(i))
			return aheads[i]
		var aim: SackRaceRules.SackAim = SackRaceRules.pilot_aim(s, _pt(c["me"]), _pts(c["posts"]), ahead, c["chase"], cfg)
		var got: Variant = [aim.target.x, aim.target.y, aim.act, aim.run] if aim != null else null
		check_eq(_diff([calls, got], [c["calls"], c["aim"]], c["name"]), "")
		# The target ahead hands is the aim's own (the TS's object, not a copy).
		if aim != null and not (c["calls"] as Array).is_empty():
			check(aim.target == aheads[int(c["calls"][0])], c["name"] + ": ahead's point")


func test_no_door_chosen_throws_the_ts_type_error_after_the_clock_moved() -> void:
	var f: Dictionary = Fixtures.load("sack_rules/throws")
	var cfg: Dictionary = _cfg()
	var real: Dictionary = Fixtures.load("sack_rules/config")
	var doors: Array = _pts(real["doors"])
	var posts: Array = _pts(real["posts"])
	var s: SackRaceRules.SackRaceState = SackRaceRules.new_sack_race(cfg)
	var me: SvProjection.Vec2 = _v(NAN, 0)
	var steps: int = 0
	var before: int = logged_errors.size()
	while steps < 400 and logged_errors.size() == before:
		SackRaceRules.step_sack_race(s, me, doors, posts, DT, cfg)
		steps += 1
	check_eq(logged_errors.size() - before, 1, "one error")
	if logged_errors.size() > before:
		check(logged_errors[before].contains(f["message"]), "the TS's message: %s" % logged_errors[before])
	logged_errors.resize(before)
	check_eq(float(steps), f["steps"], "steps")
	check_bits(s.t, f["t"], "t")
	check_bits(s.next, f["next"], "next")
	check_bits(s.lock, f["lock"], "lock")
	check_bits(s.started, f["started"], "started")
	check_eq(float(s.sacks.size()), f["sacks"], "sacks")
