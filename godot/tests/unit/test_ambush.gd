## Port of tests/ambush.test.ts
extends TestCase
## AmbushDirector (godot/src/systems/green_zone/ambush_logic.gd) and AmbushEntry (ambush_entry.gd): every it() of
## "the band's ambush in the Green Zone (sequence)", "he barks back: the fright runs shorter (the owner)" and "level 1:
## where the band comes in from, and its lines" as a test_* method (the it.each over two views as two methods), then
## the fixtures of scripts/godot/dump/ambush.dump.ts, computed by the TS in the harness's Chromium:
## - `ambush/director`, `director_edges`, `director_random`: the director replayed step by step from the stored inputs
##   (progress, dt, arrived, bark-backs), every signal, the phase and every field after each step compared exactly
##   (only + - * /, the comparisons, Math.max/min and Rng make them); `director_edges` also meets every threshold
##   exactly (`exact`, `exact_cut`), so a `>` written for a `>=` fails;
## - `ambush/stands`: standsAt over LEVEL_1 and two tiles round it at six offsets and radii, exactly;
## - `ambush/runs`: clearRun over 2,500 runs, exactly;
## - `ambush/entries`: offscreenEntry from the 352 trigger spots (ENTRY_DIRS: the TS test's two views for all, the
##   sideways and odd views for some), 12 random points (eight directions, one view each) and seven spots where the
##   ties `d <= insideD` and `d >= ENTRY_MIN_PX` decide: null and offscreen exactly, x and y near (atan2, cos and sin
##   make them).

const DT: float = 1.0 / 60.0
## toBeCloseTo(x, 1), (x, 5), (x, 9): |got - x| < 10^-n / 2.
const CLOSE_1: float = 0.05
const CLOSE_5: float = 5e-6
const CLOSE_9: float = 5e-10

## A signal and the time it came at (the TS's `AmbushSignal & { t }`).
class Timed extends RefCounted:
	var kind: String
	var line: int
	var loud: float
	var t: float

	func _init(s: AmbushDirector.AmbushSignal, p_t: float) -> void:
		kind = s.kind
		line = s.line
		loud = s.loud
		t = p_t

func _timing() -> AmbushDirector.AmbushTiming:
	return AmbushDirector.AmbushTiming.new(0.25, 0.5, 0.62, 2)

static func _close(got: float, want: float, eps: float) -> bool:
	return absf(got - want) < eps

## Runs the director for `seconds` at a progress given by `p(t)`; returns every signal with its time.
func _run(d: AmbushDirector, seconds: float, p: Callable, arrived: Callable = func() -> bool: return false) -> Array[Timed]:
	var out: Array[Timed] = []
	var t: float = 0.0
	while t < seconds:
		var progress: float = p.call(t)
		var reached: bool = arrived.call()
		for s: AmbushDirector.AmbushSignal in d.update(DT, progress, reached):
			out.push_back(Timed.new(s, t))
		t += DT
	return out

static func _kinds(signals: Array[Timed]) -> Array[String]:
	var out: Array[String] = []
	for s: Timed in signals:
		out.push_back(s.kind)
	return out

# --- "the band's ambush in the Green Zone (sequence)" ---------------------------------------------------------------

func test_is_silent_until_a_quarter_of_the_way_then_the_voices_come_more_and_more_often() -> void:
	var d: AmbushDirector = AmbushDirector.new(_timing(), Rng.new(7))
	# He walks from 0 to just short of the middle in 60 s.
	var signals: Array[Timed] = _run(d, 60, func(t: float) -> float: return (t / 60) * 0.499)
	var voices: Array[Timed] = []
	for s: Timed in signals:
		if s.kind == "voice":
			voices.push_back(s)
	# (Not in the TS test: enough voices for three gaps at each end; the TS would read undefined.)
	check(voices.size() >= 4, "voices: %d" % voices.size())
	if voices.size() < 4:
		return
	check(voices[0].t > 60 * (0.25 / 0.499) - 1, "first voice at %s" % voices[0].t)
	var all_in: bool = true
	for v: Timed in voices:
		all_in = all_in and v.kind == "voice" and v.loud >= 0 and v.loud <= 1
	check_eq(all_in, true, "loud in [0, 1]")
	var gaps: Array[float] = []
	for k: int in range(1, voices.size()):
		gaps.push_back(voices[k].t - voices[k - 1].t)
	var early: float = (0.0 + gaps[0] + gaps[1] + gaps[2]) / 3
	var n: int = gaps.size()
	var late: float = (0.0 + gaps[n - 3] + gaps[n - 2] + gaps[n - 1]) / 3
	check(late < early / 2, "late %s < early %s / 2" % [late, early])
	check(late < Config.AMBUSH.VOICE_EVERY[1] * (1 + Config.AMBUSH.VOICE_JITTER) + 0.2, "late %s" % late)
	# The two lines take turns, louder and louder.
	var lines: Array[int] = []
	for v: Timed in voices.slice(0, 4):
		lines.push_back(v.line if v.kind == "voice" else -1)
	check_eq(lines, [0, 1, 0, 1] as Array[int])
	var loud: Array[float] = []
	for v: Timed in voices:
		loud.push_back(v.loud if v.kind == "voice" else 0.0)
	check(loud[loud.size() - 1] > loud[0] + 0.8, "loud %s > %s + 0.8" % [loud[loud.size() - 1], loud[0]])
	check_eq(d.phase, "voices")

func test_a_step_back_does_not_quieten_them_the_closest_he_has_been_counts() -> void:
	var d: AmbushDirector = AmbushDirector.new(_timing(), Rng.new(1))
	_run(d, 1, func(_t: float) -> float: return 0.45)
	var before: float = d.closeness
	_run(d, 1, func(_t: float) -> float: return 0.3)
	check_bits(d.closeness, before)
	check(_close(before, 0.8, CLOSE_5), "closeness %s close to 0.8" % before)

func test_at_the_middle_now_and_the_rush_in_the_same_moment_then_the_fright_the_run_off() -> void:
	var d: AmbushDirector = AmbushDirector.new(_timing(), Rng.new(3))
	_run(d, 5, func(_t: float) -> float: return 0.4)
	var s: Array[Timed] = _run(d, 10, func(_t: float) -> float: return 0.5)
	var kinds: Array[String] = []
	for x: Timed in s:
		if x.kind != "voice":
			kinds.push_back(x.kind)
	check_eq(kinds, ["now", "jump", "scare", "leave", "done"] as Array[String])
	if kinds.size() != 5:
		return
	var at: Callable = func(k: String) -> float:
		for x: Timed in s:
			if x.kind == k:
				return x.t
		return NAN
	# Nothing between the shout and their running in.
	check_bits(at.call("jump"), at.call("now"))
	var t_jump: float = at.call("jump")
	var t_scare: float = at.call("scare")
	var t_leave: float = at.call("leave")
	var t_done: float = at.call("done")
	var t_now: float = at.call("now")
	check(_close(t_scare - t_jump, Config.AMBUSH.JUMP_MAX, CLOSE_1), "jump %s" % (t_scare - t_jump))
	check(_close(t_leave - t_scare, Config.AMBUSH.SCARE_TIME, CLOSE_1), "scare %s" % (t_leave - t_scare))
	check(_close(t_done - t_leave, Config.AMBUSH.LEAVE_TIME, CLOSE_1), "leave %s" % (t_done - t_leave))
	# No voices once they have shouted.
	var late: int = 0
	for x: Timed in s:
		if x.kind == "voice" and x.t > t_now:
			late += 1
	check_eq(late, 0, "voices after NOW!")

func test_the_fright_starts_as_soon_as_they_reach_him_before_the_longest_jump() -> void:
	var d: AmbushDirector = AmbushDirector.new(_timing(), Rng.new(3))
	var jump_at: float = -1
	var scare_at: float = -1
	var t: float = 0.0
	while t < 3 and scare_at < 0:
		# They reach him 0.3 s into the jump.
		var reached: bool = d.phase == "jump" and d.phase_time > 0.3
		for s: AmbushDirector.AmbushSignal in d.update(DT, 0.5, reached):
			if s.kind == "jump":
				jump_at = t
			if s.kind == "scare":
				scare_at = t
		t += DT
	# At the middle at once: NOW! and the rush on the first step.
	check(jump_at >= 0, "jump at %s" % jump_at)
	check(scare_at - jump_at > 0.29, "fright after %s" % (scare_at - jump_at))
	check(scare_at - jump_at < 0.4, "fright after %s" % (scare_at - jump_at))
	check(scare_at - jump_at < Config.AMBUSH.JUMP_MAX, "fright after %s" % (scare_at - jump_at))

func test_holds_bagnaskiz_s_usual_attack_while_they_wait_and_for_a_grace_period_after_they_leave() -> void:
	var d: AmbushDirector = AmbushDirector.new(_timing(), Rng.new(5))
	check_eq(d.holds_attack, true)
	_run(d, 10, func(_t: float) -> float: return 0.5)
	check_eq(d.phase, "done")
	check_eq(d.holds_attack, true)
	_run(d, Config.AMBUSH.ATTACK_GRACE + 0.1, func(_t: float) -> float: return 0.6)
	check_eq(d.holds_attack, false)

func test_is_skipped_and_holds_nothing_when_he_gets_past_it_without_triggering_it_e_g_a_teleport() -> void:
	var d: AmbushDirector = AmbushDirector.new(_timing(), Rng.new(5))
	var s: Array[Timed] = _run(d, 1, func(_t: float) -> float: return 0.9)
	check_eq(_kinds(s), ["skipped"] as Array[String])
	check_eq(d.phase, "done")
	check_eq(d.was_skipped, true)
	check_eq(d.holds_attack, false)

func test_a_jump_straight_into_the_window_no_walk_through_the_quarter_still_springs_it_without_voices() -> void:
	var d: AmbushDirector = AmbushDirector.new(_timing(), Rng.new(5))
	var s: Array[Timed] = _run(d, 0.1, func(_t: float) -> float: return 0.55)
	check_eq(_kinds(s), ["now", "jump"] as Array[String])

# --- "he barks back: the fright runs shorter (the owner)" -----------------------------------------------------------

## A director walked to NOW!: the rush under way (no band arrived), on the first step of "jump".
func _to_the_rush(seed_value: float = 3.0) -> AmbushDirector:
	var d: AmbushDirector = AmbushDirector.new(_timing(), Rng.new(seed_value))
	_run(d, 2, func(_t: float) -> float: return 0.4)
	d.update(DT, 0.5, false)
	check_eq(d.phase, "jump")
	return d

## Steps a director (progress at the middle) until `phase`; the seconds it took (the TS's `until`).
func _until(d: AmbushDirector, phase: String, arrived: bool = false) -> float:
	var t: float = 0.0
	while d.phase != phase and t < 30:
		d.update(DT, 0.5, arrived)
		t += DT
	return t

func test_with_no_bark_back_the_fright_is_scare_time_as_it_always_was() -> void:
	var d: AmbushDirector = _to_the_rush()
	_until(d, "scare")
	check_bits(d.cut_by, 0)
	check_bits(d.scare_length, Config.AMBUSH.SCARE_TIME)
	var took: float = _until(d, "leave")
	check(_close(took, Config.AMBUSH.SCARE_TIME, CLOSE_1), "fright %s" % took)

func test_each_bark_back_in_the_fright_brings_their_leaving_forward_by_bark_back_cut() -> void:
	var d: AmbushDirector = _to_the_rush()
	_until(d, "scare")
	_run(d, 0.2, func(_t: float) -> float: return 0.5)
	d.bark_back(Config.AMBUSH.BARK_BACK_CUT)
	_run(d, 0.5, func(_t: float) -> float: return 0.5)
	d.bark_back(Config.AMBUSH.BARK_BACK_CUT)
	check(_close(d.cut_by, 2 * Config.AMBUSH.BARK_BACK_CUT, CLOSE_9), "cut %s" % d.cut_by)
	check(_close(d.scare_length, Config.AMBUSH.SCARE_TIME - 2 * Config.AMBUSH.BARK_BACK_CUT, CLOSE_9), "length %s" % d.scare_length)
	var took: float = 0.7 + _until(d, "leave")
	check(_close(took, Config.AMBUSH.SCARE_TIME - 2 * Config.AMBUSH.BARK_BACK_CUT, CLOSE_1), "fright %s" % took)

func test_one_taken_in_the_rush_counts_in_the_fright() -> void:
	var d: AmbushDirector = _to_the_rush()
	d.bark_back(Config.AMBUSH.BARK_BACK_CUT)
	_until(d, "scare")
	check(_close(d.scare_length, Config.AMBUSH.SCARE_TIME - Config.AMBUSH.BARK_BACK_CUT, CLOSE_9), "length %s" % d.scare_length)
	var took: float = _until(d, "leave")
	check(_close(took, Config.AMBUSH.SCARE_TIME - Config.AMBUSH.BARK_BACK_CUT, CLOSE_1), "fright %s" % took)

func test_never_shorter_than_scare_min_a_cut_past_what_is_left_ends_it_at_once() -> void:
	var d: AmbushDirector = _to_the_rush()
	_until(d, "scare")
	for _k: int in 10:
		d.bark_back(Config.AMBUSH.BARK_BACK_CUT)
	check_bits(d.scare_length, Config.AMBUSH.SCARE_MIN)
	var took: float = _until(d, "leave")
	check(_close(took, Config.AMBUSH.SCARE_MIN, CLOSE_1), "fright %s" % took)
	# Half way through a fright, a cut past the time left: they leave on the next step.
	var e: AmbushDirector = _to_the_rush(5)
	_until(e, "scare")
	_run(e, 1.5, func(_t: float) -> float: return 0.5)
	e.bark_back(Config.AMBUSH.SCARE_TIME)
	var kinds: Array[String] = []
	for s: AmbushDirector.AmbushSignal in e.update(DT, 0.5, false):
		kinds.push_back(s.kind)
	check_eq(kinds, ["leave"] as Array[String])

func test_a_bark_before_the_rush_or_once_they_leave_cuts_nothing() -> void:
	var d: AmbushDirector = AmbushDirector.new(_timing(), Rng.new(4))
	_run(d, 2, func(_t: float) -> float: return 0.4)
	check_eq(d.phase, "voices")
	d.bark_back(Config.AMBUSH.BARK_BACK_CUT)
	check_bits(d.cut_by, 0)
	d.update(DT, 0.5, false)
	_until(d, "leave", true)
	d.bark_back(Config.AMBUSH.BARK_BACK_CUT)
	check_bits(d.cut_by, 0)
	_until(d, "done")
	d.bark_back(Config.AMBUSH.BARK_BACK_CUT)
	check_bits(d.cut_by, 0)

func test_the_numbers_leave_room_for_it_a_few_barks_free_him_from_most_of_the_second_round_of_piles() -> void:
	check(Config.AMBUSH.SCARE_MIN > 0, "SCARE_MIN > 0")
	check(Config.AMBUSH.SCARE_MIN < Config.AMBUSH.SCARE_TIME, "SCARE_MIN < SCARE_TIME")
	check(Config.AMBUSH.BARK_BACK_CUT > 0, "BARK_BACK_CUT > 0")
	# The circle at its widest is still in reach of a bark-back.
	check(Config.AMBUSH.BARK_BACK_RANGE > Config.AMBUSH.RING_WIDEN_TO, "BARK_BACK_RANGE > RING_WIDEN_TO")

# --- "level 1: where the band comes in from, and its lines" ----------------------------------------------------------

var _map: GameMap = null
## Every spot where NOW! can fire: any lane, from the middle of the walk to a little past it.
var _triggers: Array[SvProjection.Vec2] = []
## offscreen_entry from _triggers[f] in ENTRY_DIRS[k] for a w x h view, by "f,k,w,h" (the it.each and the fixture
## share the calls).
var _trigger_entries: Dictionary[String, Variant] = {}

func _the_map() -> GameMap:
	if _map == null:
		_map = GameMap.new(Level.load_level(Levels.LEVEL_1))
		var amb: Dictionary = Levels.LEVEL_1["events"]["ambush"]
		var at: float = amb["at"]
		for j: int in _map.height:
			for i: int in _map.width:
				var p: float = _map.progress_at(i + 0.5, j + 0.5)
				if p >= at and p <= at + 0.08 and AmbushEntry.stands_at(_map, i + 0.5, j + 0.5):
					_triggers.push_back(SvProjection.Vec2.new(i + 0.5, j + 0.5))
	return _map

func _trigger_entry(f: int, k: int, w: float, h: float) -> AmbushEntry.Entry:
	var key: String = "%d,%d,%s,%s" % [f, k, w, h]
	if not _trigger_entries.has(key):
		var dir: Array = Config.AMBUSH.ENTRY_DIRS[k]
		_trigger_entries[key] = AmbushEntry.offscreen_entry(_the_map(), _triggers[f], dir[0], dir[1], w / 2, h / 2)
	return _trigger_entries[key]

## it.each([[216, 400], [240, 520]]).
func _rushes_in(w: float, h: float) -> void:
	var map: GameMap = _the_map()
	check(_triggers.size() > 200, "triggers: %d" % _triggers.size())
	for k: int in Config.AMBUSH.ENTRY_DIRS.size():
		var sx: float = (Config.AMBUSH.ENTRY_DIRS[k] as Array)[0]
		var outside: int = 0
		for f: int in _triggers.size():
			var from: SvProjection.Vec2 = _triggers[f]
			var e: AmbushEntry.Entry = _trigger_entry(f, k, w, h)
			if e == null:
				continue
			var at: String = "band member %d from (%s, %s)" % [k, from.x, from.y]
			check_eq(AmbushEntry.stands_at(map, e.x, e.y), true, at)
			check_eq(AmbushEntry.clear_run(map, e, from), true, at)
			if not e.offscreen:
				continue
			var s: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(e.x - from.x, e.y - from.y)
			# Outside the view, on its side of the screen (Bagnaskiz from the left, the others from the right).
			check_eq(absf(s.x) > w / 2 or absf(s.y) > h / 2, true, at)
			check_bits(JsMath.sign(s.x), JsMath.sign(sx), at)
			outside += 1
		# Measured: 344 / 350 / 350 of 352 spots (a few hedge pockets fall back to the farthest clear
		# spot in view, or close by).
		var share: float = float(outside) / float(_triggers.size())
		check(share > 0.95, "band member %d: %s > 0.95" % [k, share])

func test_rushes_in_from_outside_a_216_x_400_view_from_the_sides_on_a_clear_straight_run() -> void:
	_rushes_in(216, 400)

func test_rushes_in_from_outside_a_240_x_520_view_from_the_sides_on_a_clear_straight_run() -> void:
	_rushes_in(240, 520)

func test_bagnaskiz_leads_he_shouts_jack_and_watson_say_the_lines() -> void:
	var amb: Dictionary = Levels.LEVEL_1["events"]["ambush"]
	var band: Array = amb["band"]
	check_eq(band[0], "bagnaskiz")
	check(band.has("jack") and band.has("watson"), "jack and watson in %s" % [band])
	var texts: Array = []
	for v: Dictionary in amb["voices"]:
		check(band.has(v["who"]), "%s in the band" % v["who"])
		texts.push_back(v["text"])
	check_eq(texts, ["HE'S COMING! HE'S COMING!", "GET READY!"])
	check_eq(amb["now"], "NOW!")
	check_bits(amb["warnFrom"], 0.25)
	check_bits(amb["at"], 0.5)

# --- Not in the TS test: the fixtures --------------------------------------------------------------------------------

## The director's fields after a step, in the fixture's order (from phase on).
static func _fields(d: AmbushDirector) -> Array:
	return [d.phase, d.holds_attack, d.closeness, d.cut_by, d.scare_length, d.phase_time, d.was_skipped, d._reached,
		d._voice_timer, d._voices, d._grace]

const FIELDS: Array[String] = ["phase", "holdsAttack", "closeness", "cutBy", "scareLength", "phaseTime", "wasSkipped",
	"reached", "voiceTimer", "voices", "grace"]

## Same value: a double by its bits (any NaN equals any NaN), a bool against the fixture's 0/1, an int against its
## number.
static func _same(got: Variant, want: Variant) -> bool:
	if got is bool:
		return want is float and (1.0 if got else 0.0) == want
	if got is int:
		return want is float and float(got) == want
	if got is float:
		if not want is float:
			return false
		var a: float = got
		var b: float = want
		return (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b)
	return typeof(got) == typeof(want) and got == want

## The signals of a step against the fixture's ([kind] or ["voice", line, loud]); "" when they agree.
static func _signals_differ(got: Array[AmbushDirector.AmbushSignal], want: Array) -> String:
	if got.size() != want.size():
		return "%d signals, expected %d" % [got.size(), want.size()]
	for n: int in got.size():
		var g: AmbushDirector.AmbushSignal = got[n]
		var w: Array = want[n]
		if g.kind != w[0]:
			return "signal %d: %s, expected %s" % [n, g.kind, w[0]]
		if g.kind == "voice" and (not _same(g.line, w[1]) or not _same(g.loud, w[2])):
			return "voice %d: line %d loud %s, expected %s" % [n, g.line, g.loud, w.slice(1)]
	return ""

func _replay(fixture: String) -> void:
	var cases: Variant = Fixtures.load("ambush/" + fixture)
	check(cases is Array and (cases as Array).size() > 0, fixture + " loaded")
	if not cases is Array:
		return
	for sc: Dictionary in cases:
		var t: Array = sc["timing"]
		var timing: AmbushDirector.AmbushTiming = AmbushDirector.AmbushTiming.new(t[0], t[1], t[2], int(t[3]))
		var d: AmbushDirector = AmbushDirector.new(timing, Rng.new(sc["seed"]))
		var steps: Array = sc["steps"]
		var bad: String = ""
		for k: int in steps.size():
			var row: Array = steps[k]
			if row[3] != null:
				d.bark_back(row[3])
			var got: Array[AmbushDirector.AmbushSignal] = d.update(row[0], row[1], row[2] == 1.0)
			bad = _signals_differ(got, row[4])
			var fields: Array = _fields(d)
			for n: int in fields.size():
				if bad == "" and not _same(fields[n], row[5 + n]):
					bad = "%s %s, expected %s" % [FIELDS[n], fields[n], row[5 + n]]
			if bad != "":
				bad = "%s/%s step %d: %s" % [fixture, sc["name"], k, bad]
				break
		check(bad == "", bad)

func test_fixture_director_replays_the_scripted_sequences_exactly() -> void:
	_replay("director")

func test_fixture_director_replays_the_edges_exactly() -> void:
	_replay("director_edges")

func test_fixture_director_replays_the_random_walks_exactly() -> void:
	_replay("director_random")

func test_fixture_stands_at_over_level_1_exactly() -> void:
	var map: GameMap = _the_map()
	var cases: Variant = Fixtures.load("ambush/stands")
	check(cases is Array and (cases as Array).size() == 6, "stands loaded")
	if not cases is Array:
		return
	for c: Dictionary in cases:
		var ox: float = c["ox"]
		var oy: float = c["oy"]
		var parts: PackedStringArray = PackedStringArray()
		for j: int in range(-2, map.height + 2):
			for i: int in range(-2, map.width + 2):
				var ok: bool = AmbushEntry.stands_at(map, i + ox, j + oy) if c["r"] == null else AmbushEntry.stands_at(map, i + ox, j + oy, c["r"])
				parts.push_back("1" if ok else "0")
		var got: String = "".join(parts)
		var want: String = c["out"]
		var first: int = -1
		for n: int in mini(got.length(), want.length()):
			if got[n] != want[n]:
				first = n
				break
		check(got == want, "stands (%s, %s, r %s): first difference at %d of %d" % [ox, oy, c["r"], first, want.length()])

func test_fixture_clear_run_exactly() -> void:
	var map: GameMap = _the_map()
	var cases: Variant = Fixtures.load("ambush/runs")
	check(cases is Dictionary, "runs loaded")
	if not cases is Dictionary:
		return
	var rows: Array = cases["rows"]
	var want: String = cases["out"]
	check_eq(rows.size(), want.length())
	var wrong: Array[int] = []
	for n: int in rows.size():
		var r: Array = rows[n]
		var a: SvProjection.Vec2 = SvProjection.Vec2.new(r[0], r[1])
		var b: SvProjection.Vec2 = SvProjection.Vec2.new(r[2], r[3])
		var ok: bool = AmbushEntry.clear_run(map, a, b) if r[4] == null else AmbushEntry.clear_run(map, a, b, r[4])
		if ok != (want[n] == "1"):
			wrong.push_back(n)
	check(wrong.is_empty(), "clearRun differs at %s" % [wrong.slice(0, 10)])

func test_fixture_offscreen_entry_from_triggers_and_random_points() -> void:
	var map: GameMap = _the_map()
	var cases: Variant = Fixtures.load("ambush/entries")
	check(cases is Dictionary, "entries loaded")
	if not cases is Dictionary:
		return
	var froms: Array = cases["froms"]
	var dirs: Array = cases["dirs"]
	var views: Array = cases["views"]
	var triggers: int = int(cases["triggers"])
	var calls: Array = cases["calls"]
	# The fixture's trigger spots are this map's (the TS test's list).
	check_eq(triggers, _triggers.size(), "trigger spots")
	for f: int in mini(triggers, _triggers.size()):
		var p: Array = froms[f]
		check(_same(_triggers[f].x, p[0]) and _same(_triggers[f].y, p[1]), "trigger %d" % f)
	var wrong: Array[String] = []
	for c: Array in calls:
		var f: int = int(c[0])
		var k: int = int(c[1])
		var v: int = int(c[2])
		var p: Array = froms[f]
		var w: float = (views[v] as Array)[0]
		var h: float = (views[v] as Array)[1]
		var e: AmbushEntry.Entry
		if f < _triggers.size() and f < triggers and k < Config.AMBUSH.ENTRY_DIRS.size():
			# The it.each's calls (and the sideways ones) through the same cache.
			e = _trigger_entry(f, k, w, h)
		else:
			var from: SvProjection.Vec2 = SvProjection.Vec2.new(p[0], p[1])
			e = AmbushEntry.offscreen_entry(map, from, (dirs[k] as Array)[0], (dirs[k] as Array)[1], w / 2, h / 2)
		var want: Variant = c[3]
		var where: String = "from %d (%s, %s) dir %d view %sx%s" % [f, p[0], p[1], k, w, h]
		if want == null or e == null:
			if (want == null) != (e == null):
				wrong.push_back("%s: %s, expected %s" % [where, "null" if e == null else "[%s, %s]" % [e.x, e.y], want])
			continue
		var wa: Array = want
		if e.offscreen != (wa[2] == 1.0) or not near(e.x, wa[0]) or not near(e.y, wa[1]):
			wrong.push_back("%s: [%s, %s, %s], expected %s" % [where, e.x, e.y, e.offscreen, wa])
	check(calls.size() > 2500, "calls: %d" % calls.size())
	check(wrong.is_empty(), "%d differ: %s" % [wrong.size(), wrong.slice(0, 5)])
