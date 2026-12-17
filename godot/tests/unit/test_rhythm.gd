extends TestCase
## Port of tests/rhythm.test.ts. This file holds its describe "the beat games: the rules (systems/story/rhythm.ts)" whole
## (RhythmRules: godot/src/systems/story/rhythm.gd), each it() a test_* method, with the TS test's helpers (until,
## pressAt, play, playFast, steadyPresses, unevenPresses, kinds); the rhythm game package adds the other describes (the
## upright layout's it()s, the game, the figure). The TS's levels are PARADE_RHYTHM and ROWING_RHYTHM, whose beats, bpm
## and need are STORY.PARADE's and STORY.ROWING's: here those numbers (`_levels()`), which the fixture `rhythm/config`
## proves equal to the TS options'.
## Then the fixture checks (scripts/godot/dump/minigame_rules.dump.ts, area minigame_rules): `rhythm/config` (the configs,
## beatInterval, beatAt), `rhythm/scripts` (press scripts played by `play` and the TS test's press sequences on one
## state, and the rules' bounds met exactly, on the real configs and two made-up dyadic ones: each step's events and the
## states, exactly: only + - * / and floor/round/abs make them), `rhythm/fast` (the
## hits of "playFast gives the hits..."), `rhythm/steady_<level>` and `rhythm/mash` (the property tests' every game: their
## hits, compared here game by game).
##
## The steady-rate sweep: the TS plays every rate in 1 ms steps from 60 starts (about 500,000 games at the two levels and
## three difficulties: a minute here); here every STEADY_RATE_STRIDE-th rate from every STEADY_PHASE_STRIDE-th start (each
## rate one start further on than the one before, so every start is played), each game's hits equal to the TS's and under
## NEED; the fixture holds every game's hits, and the bound is checked on all of them (the TS's results). The mashes and
## the rest: every game, as the TS.

const DT: float = 1.0 / 60.0
## The steady sweep's sample (see above).
const STEADY_RATE_STRIDE: int = 1
const STEADY_PHASE_STRIDE: int = 30
## The slowest steady rate, as a share of the beat, that the sweep below finds no win under at each difficulty
## (DECISIONS.md, the beat games: the first wins come at about 0.82, 0.82 and 0.96 of the beat, a hand pressing about
## once a beat, which is playing; SQUIRE's at 0.74 before its tempo and window changed on 2026-12-13).
const STEADY_BOUND: Dictionary = {"squire": 0.8, "knight": 0.8, "crusader": 0.93}


# --- the TS test's helpers --------------------------------------------------------------------------------------------

## The TS's PARADE_RHYTHM and ROWING_RHYTHM as RhythmLevels (their beats, bpm, need).
static func _parade() -> Dictionary:
	return {"beats": Config.STORY.PARADE.BEATS, "bpm": Config.STORY.PARADE.BPM, "need": Config.STORY.PARADE.NEED}


static func _rowing() -> Dictionary:
	return {"beats": Config.STORY.ROWING.BEATS, "bpm": Config.STORY.ROWING.BPM, "need": Config.STORY.ROWING.NEED}


## [name, level] as the TS's LEVELS.
static func _levels() -> Array:
	return [["the parade (4.1)", _parade()], ["the rowing (4.3)", _rowing()]]


static func _max_factor() -> float:
	var m: float = -INF
	for d: String in Config.DIFFICULTIES:
		m = JsMath.max(m, float(Config.DIFFICULTY.LEVELS[d]["RHYTHM_WINDOW"]))
	return m


static func _cfg_for(o: Dictionary, d: String = "knight") -> RhythmRules.RhythmConfig:
	var D: Dictionary = Config.DIFFICULTY.LEVELS[d]
	return RhythmRules.rhythm_config(o, RhythmRules.tuned(), D["RHYTHM_WINDOW"], D["RHYTHM_TEMPO"])


## Steps without a press until the next step would pass `t`.
static func _until(s: RhythmRules.RhythmState, cfg: RhythmRules.RhythmConfig, t: float) -> Array[RhythmRules.RhythmEvent]:
	var out: Array[RhythmRules.RhythmEvent] = []
	while not s.ended and s.time + DT < t - 1e-9:
		out.append_array(RhythmRules.step_rhythm(s, cfg, false, DT))
	return out


## Steps to time `t` exactly and presses there.
static func _press_at(s: RhythmRules.RhythmState, cfg: RhythmRules.RhythmConfig, t: float) -> Array[RhythmRules.RhythmEvent]:
	var out: Array[RhythmRules.RhythmEvent] = _until(s, cfg, t)
	out.append_array(RhythmRules.step_rhythm(s, cfg, true, t - s.time))
	return out


class Played:
	extends RefCounted
	var s: RhythmRules.RhythmState
	var events: Array[RhythmRules.RhythmEvent] = []


## Plays a whole game, pressing at each of `times` (s from beat 0), at 60 steps a second.
static func _play(cfg: RhythmRules.RhythmConfig, times: Array[float]) -> Played:
	var p: Played = Played.new()
	var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
	p.s = s
	var next: int = 0
	while not s.ended:
		var pressed: bool = false
		while next < times.size() and times[next] <= s.time + DT:
			pressed = true
			next += 1
		p.events.append_array(RhythmRules.step_rhythm(s, cfg, pressed, DT))
	return p


## The beats of the events of `kind`.
static func _kinds(ev: Array[RhythmRules.RhythmEvent], kind: String) -> Array:
	var out: Array = []
	for e: RhythmRules.RhythmEvent in ev:
		if e.kind == kind:
			out.append(e.beat)
	return out


## The events other than clicks, as [kind, beat] (the TS's `ev.filter((e) => e.kind !== 'click')`).
static func _not_clicks(ev: Array[RhythmRules.RhythmEvent]) -> Array:
	var out: Array = []
	for e: RhythmRules.RhythmEvent in ev:
		if e.kind != "click":
			out.append([e.kind, e.beat])
	return out


## `play`'s hits, stepping from one press's frame to the next (the rules read only the time gone
## by, so a long step judges what the steps between would have): quick enough to sweep every rate.
static func _play_fast(cfg: RhythmRules.RhythmConfig, times: Array[float]) -> float:
	var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
	var frame: float = 0.0
	for t: float in times:
		var f: float = maxf(1.0, ceilf((t + cfg.start_delay) / DT - 1e-9))
		if f <= frame:
			continue
		RhythmRules.step_rhythm(s, cfg, true, (f - frame) * DT)
		frame = f
		if s.ended:
			return s.hits
	RhythmRules.step_rhythm(s, cfg, false, 60.0)
	return s.hits


## Presses every `rate` s, the first `phase` s into the game, to its end.
static func _steady_presses(cfg: RhythmRules.RhythmConfig, rate: float, phase: float) -> Array[float]:
	var times: Array[float] = []
	var t: float = -cfg.start_delay + phase
	var end: float = RhythmRules.beat_at(cfg, cfg.beats) + 1.0
	while t < end:
		times.append(t)
		t += rate
	return times


## Presses with gaps drawn from `lo` to `hi` s, from a random start, to the game's end.
static func _uneven_presses(cfg: RhythmRules.RhythmConfig, lo: float, hi: float, rng: Rng) -> Array[float]:
	var times: Array[float] = []
	var t: float = -cfg.start_delay + rng.next() * hi
	var end: float = RhythmRules.beat_at(cfg, cfg.beats) + 1.0
	while t < end:
		times.append(t)
		t += lo + rng.next() * (hi - lo)
	return times


## A fresh state with the given hits (the TS's `{ ...s, hits }`: rhythmWon reads only the hits).
static func _with_hits(s: RhythmRules.RhythmState, hits: float) -> RhythmRules.RhythmState:
	var c: RhythmRules.RhythmState = RhythmRules.RhythmState.new()
	c.time = s.time
	c.hits = hits
	c.marks = s.marks
	c.hit_at = s.hit_at
	c.first_at = s.first_at
	c.clicked = s.clicked
	c.ended = s.ended
	return c


# --- describe('the beat games: the rules (systems/story/rhythm.ts)') ---------------------------------------------------

func test_strikes_a_beat_pressed_within_its_window_the_same_either_side_of_it() -> void:
	var cfg: RhythmRules.RhythmConfig = _cfg_for(_parade())
	for off: float in [-0.99, -0.5, 0.0, 0.5, 0.99]:
		var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
		var ev: Array[RhythmRules.RhythmEvent] = _press_at(s, cfg, RhythmRules.beat_at(cfg, 3) + off * cfg.window)
		check_eq(_kinds(ev, "hit"), [3.0], "off %s" % off)
		check_eq(s.marks[3], "hit")
		check_eq(Array(s.hit_at), [s.time])


func test_a_press_before_the_window_loses_the_beat_it_is_nearest_and_that_beat_only_a_correction_in_its_window_is_free() -> void:
	var cfg: RhythmRules.RhythmConfig = _cfg_for(_parade())
	var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
	var ev: Array[RhythmRules.RhythmEvent] = _press_at(s, cfg, RhythmRules.beat_at(cfg, 3) - cfg.window * 1.01)
	check_eq(_kinds(ev, "early"), [3.0])
	check_eq(s.marks[3], "miss")
	check_eq(s.hits, 0.0)
	# On the beat now (a correction): that beat is lost already, and the press costs nothing more.
	ev = _press_at(s, cfg, RhythmRules.beat_at(cfg, 3))
	check_eq(_not_clicks(ev), [])
	# The next beat is untouched.
	check_eq(s.marks[4], null)
	ev = _press_at(s, cfg, RhythmRules.beat_at(cfg, 4))
	check_eq(_kinds(ev, "hit"), [4.0])
	# Early, then past the window: not a correction but one press too many, so the next beat goes.
	var t: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
	_press_at(t, cfg, RhythmRules.beat_at(cfg, 3) - cfg.window * 1.01)
	ev = _press_at(t, cfg, RhythmRules.beat_at(cfg, 3) + cfg.window * 1.2)
	check_eq(_kinds(ev, "extra"), [4.0])
	check_eq(t.marks[4], "miss")


func test_a_press_after_a_beat_already_gone_by_is_too_late_and_costs_nothing_a_second_one_there_is_one_too_many() -> void:
	var cfg: RhythmRules.RhythmConfig = _cfg_for(_parade())
	var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
	var ev: Array[RhythmRules.RhythmEvent] = _press_at(s, cfg, RhythmRules.beat_at(cfg, 2) + 0.3)
	check_eq(_kinds(ev, "miss"), [0.0, 1.0, 2.0])
	check_eq(_kinds(ev, "late"), [2.0])
	check_eq(_kinds(ev, "early"), [])
	check_eq(s.marks[3], null)
	check_eq(_kinds(_press_at(s, cfg, RhythmRules.beat_at(cfg, 3)), "hit"), [3.0])
	# A late player pays once a beat: every press 0.25 s late, nothing but TOO LATE.
	var times: Array[float] = []
	var all: Array = []
	for k: int in int(cfg.beats):
		times.append(RhythmRules.beat_at(cfg, k) + 0.25)
		all.append(float(k))
	var late: Played = _play(cfg, times)
	check_eq(late.s.hits, 0.0)
	check_eq(_kinds(late.events, "late"), all)
	check_eq(_kinds(late.events, "extra"), [])
	# The same press twice, past the bounce: the second loses the next beat.
	var t: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
	_press_at(t, cfg, RhythmRules.beat_at(cfg, 2) + 0.25)
	check_eq(_kinds(_press_at(t, cfg, RhythmRules.beat_at(cfg, 2) + 0.25 + Config.STORY.RHYTHM.BOUNCE + 0.02), "extra"), [3.0])


func test_one_press_a_beat_a_second_press_for_a_beat_struck_loses_the_next_beat_in_its_window_or_after_it_unless_it_is_a_bounce() -> void:
	var cfg: RhythmRules.RhythmConfig = _cfg_for(_parade())
	var B: float = Config.STORY.RHYTHM.BOUNCE
	var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
	_press_at(s, cfg, RhythmRules.beat_at(cfg, 1))
	# A bounce (the same finger or key down again within BOUNCE s): unseen and free.
	check_eq(_not_clicks(_press_at(s, cfg, RhythmRules.beat_at(cfg, 1) + B - 0.02)), [])
	check_eq(s.marks[2], null)
	# Past the bounce, still in beat 1's window: one press too many, beat 2 is lost.
	var ev: Array[RhythmRules.RhythmEvent] = _press_at(s, cfg, RhythmRules.beat_at(cfg, 1) + B + 0.02)
	check(B + 0.02 < cfg.window, "B + 0.02 < the window")
	check_eq(_kinds(ev, "extra"), [2.0])
	check_eq(_kinds(ev, "late"), [])
	check_eq(s.hits, 1.0)
	check_eq(s.marks[2], "miss")
	# Another, past the window: beat 2 is judged already, so it is only late, and beat 3 is untouched.
	check_eq(_kinds(_press_at(s, cfg, RhythmRules.beat_at(cfg, 1) + 0.35), "late"), [1.0])
	check_eq(s.marks[3], null)
	# Beat 2's own press costs nothing more (a late player of a beat lost pays once), and beat 3 strikes.
	check_eq(_not_clicks(_press_at(s, cfg, RhythmRules.beat_at(cfg, 2))), [])
	check_eq(_kinds(_press_at(s, cfg, RhythmRules.beat_at(cfg, 3)), "hit"), [3.0])
	# Two presses straddling a beat, both inside SQUIRE's window and more than a bounce apart: the
	# first strikes it, the second loses the next.
	var sq: RhythmRules.RhythmConfig = _cfg_for(_parade(), "squire")
	check(0.11 < sq.window, "0.11 < SQUIRE's window")
	check(0.22 > sq.bounce, "0.22 > the bounce")
	var q: RhythmRules.RhythmState = RhythmRules.new_rhythm(sq)
	check_eq(_kinds(_press_at(q, sq, RhythmRules.beat_at(sq, 4) - 0.11), "hit"), [4.0])
	check_eq(_kinds(_press_at(q, sq, RhythmRules.beat_at(sq, 4) + 0.11), "extra"), [5.0])
	# After the last beat struck there is no next beat: nothing in its window, TOO LATE after it.
	var t: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
	var last: float = cfg.beats - 1.0
	_press_at(t, cfg, RhythmRules.beat_at(cfg, last))
	check_eq(_not_clicks(_press_at(t, cfg, RhythmRules.beat_at(cfg, last) + B + 0.02)), [])
	check_eq(_kinds(_press_at(t, cfg, RhythmRules.beat_at(cfg, last) + 0.3), "late"), [last])
	check_eq(t.marks[int(last)], "hit")


func test_a_press_exactly_half_way_between_two_beats_belongs_to_the_earlier_however_the_steps_summed_the_time() -> void:
	var cfg: RhythmRules.RhythmConfig = _cfg_for(_parade())
	# The parade's half beat is 25 frames: a press can land on it exactly. (toBeCloseTo(0, 9): within 5e-10.)
	check_abs(JsMath.rem(RhythmRules.beat_interval(cfg) / 2.0 / DT, 1.0), 0.0, 5e-10, "25 frames")
	for late: bool in [false, true]:
		# Beat 2 struck (or gone by), then a press on the frame half way to beat 3, by steps of one frame.
		var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
		if not late:
			_press_at(s, cfg, RhythmRules.beat_at(cfg, 2))
		var mid: float = RhythmRules.beat_at(cfg, 2) + RhythmRules.beat_interval(cfg) / 2.0
		var ev: Array[RhythmRules.RhythmEvent] = _press_at(s, cfg, mid)
		check(absf(s.time - mid) < 1e-9, "on the half beat")
		# Struck: one too many for beat 2 (it costs beat 3); gone by: late for beat 2, free.
		check_eq(_kinds(ev, "late" if late else "extra"), [2.0] if late else [3.0], "late %s" % late)
		check_eq(_kinds(ev, "early"), [])


func test_a_press_in_the_count_in_or_after_the_last_beat_says_and_costs_nothing() -> void:
	var cfg: RhythmRules.RhythmConfig = _cfg_for(_parade())
	var T: float = RhythmRules.beat_interval(cfg)
	var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
	check_eq(_not_clicks(_press_at(s, cfg, -T)), [])
	check(s.marks.all(func(m: Variant) -> bool: return m == null), "no mark")
	s = RhythmRules.new_rhythm(cfg)
	var last: float = cfg.beats - 1.0
	# Still nearest the last beat: TOO LATE; past its half, nearest no beat: nothing.
	check_eq(_kinds(_press_at(s, cfg, RhythmRules.beat_at(cfg, last) + 0.3), "late"), [last])
	check_eq(_press_at(s, cfg, RhythmRules.beat_at(cfg, last) + T / 2.0 + 0.02).size(), 0)


func test_judges_every_beat_exactly_once_however_it_is_pressed() -> void:
	var cfg: RhythmRules.RhythmConfig = _cfg_for(_parade())
	var rng: Rng = Rng.new(7)
	var all: Array = []
	for k: int in int(cfg.beats):
		all.append(float(k))
	for run: int in 20:
		var times: Array[float] = []
		var t: float = -2.0
		while t < RhythmRules.beat_at(cfg, cfg.beats):
			times.append(t)
			t += 0.05 + rng.next() * 0.6
		var p: Played = _play(cfg, times)
		var judged: Array = []
		for e: RhythmRules.RhythmEvent in p.events:
			if e.kind == "hit" or e.kind == "miss" or e.kind == "early" or e.kind == "extra":
				judged.append(e.beat)
		StableSort.sort(judged, func(a: float, b: float) -> float: return a - b)
		check_eq(judged, all, "run %d" % run)
		check(p.s.marks.all(func(m: Variant) -> bool: return m != null), "run %d: every beat marked" % run)
		check_eq(p.s.hits, float(_kinds(p.events, "hit").size()))
		check_eq(p.s.hit_at.size(), int(p.s.hits))


func test_counts_in_with_two_clicks_on_the_beats_before_beat_0_after_the_first_cue_has_come_in_then_clicks_every_beat() -> void:
	var cfg: RhythmRules.RhythmConfig = _cfg_for(_parade())
	var COUNT_IN: float = Config.STORY.RHYTHM.COUNT_IN
	var p: Played = _play(cfg, [] as Array[float])
	var want: Array = []
	for k: int in int(COUNT_IN + cfg.beats):
		want.append(float(k) - COUNT_IN)
	check_eq(_kinds(p.events, "click"), want)
	var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
	check_bits(s.time, -Config.STORY.RHYTHM.START_DELAY)
	var ev: Array[RhythmRules.RhythmEvent] = _until(s, cfg, RhythmRules.beat_at(cfg, -COUNT_IN) + 2.0 * DT)
	check_eq(_kinds(ev, "click"), [-COUNT_IN])


func test_ends_end_hold_s_after_the_last_beat_won_with_need_beats_struck() -> void:
	var cfg: RhythmRules.RhythmConfig = _cfg_for(_parade())
	var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
	var end: float = RhythmRules.beat_at(cfg, cfg.beats - 1.0) + Config.STORY.RHYTHM.END_HOLD
	_until(s, cfg, end)
	check_eq(s.ended, false)
	RhythmRules.step_rhythm(s, cfg, false, DT)
	check_eq(s.ended, true)
	check(s.time > end, "past the end")
	check_eq(RhythmRules.step_rhythm(s, cfg, true, DT).size(), 0)
	check_eq(RhythmRules.rhythm_won(s, cfg), false)
	check_eq(RhythmRules.rhythm_won(_with_hits(s, cfg.need), cfg), true)


func test_options_difficulty_scales_the_window_and_the_tempo_a_press_0_2_s_early_strikes_at_squire_only() -> void:
	for d: String in Config.DIFFICULTIES:
		var D: Dictionary = Config.DIFFICULTY.LEVELS[d]
		var c: RhythmRules.RhythmConfig = _cfg_for(_parade(), d)
		check_bits(c.window, Config.STORY.RHYTHM.WINDOW * float(D["RHYTHM_WINDOW"]), d)
		check_bits(c.bpm, Config.STORY.PARADE.BPM * float(D["RHYTHM_TEMPO"]), d)
		# Without a tempo factor, the level's own.
		check_bits(RhythmRules.rhythm_config(_parade(), RhythmRules.tuned(), 1.0).bpm, Config.STORY.PARADE.BPM)
		var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(c)
		var ev: Array[RhythmRules.RhythmEvent] = _press_at(s, c, RhythmRules.beat_at(c, 2) - 0.2)
		check_eq(_kinds(ev, "hit" if d == "squire" else "early"), [2.0], d)


func test_keeps_every_difficulty_s_window_under_a_quarter_beat_of_either_game_and_the_timing_in_step_with_the_tracks_and_the_count_in() -> void:
	# Two presses straddling a beat can never both be inside its window, nor a tapper at a rhythm
	# of his own strike beats with presses a quarter beat off (DECISIONS.md, the beat games' SQUIRE).
	var slowest: float = INF
	var slowest_level: float = INF
	for pair: Array in _levels():
		var o: Dictionary = pair[1]
		slowest_level = JsMath.min(slowest_level, float(o["bpm"]))
		for d: String in Config.DIFFICULTIES:
			var c: RhythmRules.RhythmConfig = _cfg_for(o, d)
			check(c.window < RhythmRules.beat_interval(c) / 4.0, "%s %s" % [pair[0], d])
			slowest = JsMath.min(slowest, c.bpm)
	check_bits(slowest, slowest_level * float(Config.DIFFICULTY.LEVELS["squire"]["RHYTHM_TEMPO"]))
	# The first cue enters at the far end of the longest track; both count-in clicks sound, at the slowest tempo too.
	check(Config.STORY.RHYTHM.START_DELAY >= Config.STORY.RHYTHM.TRACK / Config.STORY.RHYTHM.CUE_SPEED, "START_DELAY")
	check(Config.STORY.RHYTHM.START_DELAY > (Config.STORY.RHYTHM.COUNT_IN * 60.0) / slowest, "the count-in")
	# The last beat is judged before the end.
	check(Config.STORY.RHYTHM.END_HOLD > Config.STORY.RHYTHM.WINDOW * _max_factor(), "END_HOLD")


func test_playfast_gives_the_hits_of_a_game_played_at_60_steps_a_second() -> void:
	var f: Dictionary = Fixtures.load("minigame_rules/rhythm/fast")
	var rng: Rng = Rng.new(4)
	for pair: Array in _levels():
		var o: Dictionary = pair[1]
		var key: String = "parade" if o["bpm"] == Config.STORY.PARADE.BPM else "rowing"
		for d: String in Config.DIFFICULTIES:
			var c: RhythmRules.RhythmConfig = _cfg_for(o, d)
			var want: String = f[key][d]
			for run: int in 40:
				var times: Array[float] = _uneven_presses(c, 0.1, 0.9, rng)
				var fast: float = _play_fast(c, times)
				check_eq(fast, _play(c, times).s.hits, "%s %d" % [d, run])
				# (The TS's hits, fixture rhythm/fast.)
				check_eq(fast, float(want[run].hex_to_int()), "%s %s %d: the TS's" % [key, d, run])


## The steady-rate sweep of one level (the TS's it() for that level): every STEADY_RATE_STRIDE-th rate from every
## STEADY_PHASE_STRIDE-th start, each game's hits the TS's (fixture rhythm/steady_<key>) and under NEED; one press a
## beat on time wins.
func _steady(o: Dictionary, key: String) -> void:
	var f: Dictionary = Fixtures.load("minigame_rules/rhythm/steady_" + key)
	var games: int = 0
	var t0: int = Time.get_ticks_msec()
	for d: String in Config.DIFFICULTIES:
		var c: RhythmRules.RhythmConfig = _cfg_for(o, d)
		var T: float = RhythmRules.beat_interval(c)
		var top: int = floori(float(STEADY_BOUND[d]) * T * 1000.0)
		# Every rate from 0.15 s up, and from 1.2 to 2 beats (a press every beat and a bit, every
		# other beat), in 1 ms steps, each from 60 starts across its gap.
		var rates: Array[float] = []
		for ms: int in range(150, top + 1):
			rates.append(ms)
		var from: int = ceili(1.2 * T * 1000.0)
		for ms: int in range(from, floori(2.0 * T * 1000.0) + 1):
			rates.append(ms)
		var fd: Dictionary = f[d]
		check_eq(top, int(fd["top"]), "%s: top" % d)
		check_eq(rates.size(), (fd["rates"] as Array).size(), "%s: the rates" % d)
		var hits: Array = fd["hits"]
		# The TS's own games, every one: none wins (the property as the TS found it).
		for k: int in hits.size():
			var row: String = hits[k]
			for ph: int in row.length():
				if row[ph].hex_to_int() >= int(c.need):
					check(false, "%s, every %s s, phase %d: the TS's game wins" % [d, JsNumber.to_str(float(rates[k]) / 1000.0), ph])
		var k: int = 0
		var sampled: int = 0
		while k < rates.size():
			check_eq(rates[k], float(fd["rates"][k]), "%s: rate %d" % [d, k])
			var rate: float = rates[k] / 1000.0
			var row: String = hits[k]
			# (Each sampled rate starts one phase further on: every phase is played at some rate.)
			var ph: int = sampled % STEADY_PHASE_STRIDE
			sampled += 1
			while ph < 60:
				var got: float = _play_fast(c, _steady_presses(c, rate, (float(ph) / 60.0) * rate))
				games += 1
				if got >= c.need:
					check(got < c.need, "%s, every %s s, phase %d: %s hits" % [d, JsNumber.to_str(rate), ph, JsNumber.to_str(got)])
				var want: int = row[ph].hex_to_int()
				if int(got) != want:
					check_eq(got, float(want), "%s, every %s s, phase %d: the TS's hits" % [d, JsNumber.to_str(rate), ph])
				ph += STEADY_PHASE_STRIDE
			k += STEADY_RATE_STRIDE
		var times: Array[float] = []
		for b: int in int(c.beats):
			times.append(RhythmRules.beat_at(c, b))
		var p: Played = _play(c, times)
		check_eq(p.s.hits, c.beats)
		check_eq(p.s.hits, float(fd["onTime"]))
		check_eq(RhythmRules.rhythm_won(p.s, c), true)
	print("    steady %s: %d games in %d ms" % [key, games, Time.get_ticks_msec() - t0])


func test_the_parade_4_1_no_steady_rate_of_pressing_under_steady_bound_of_the_beat_nor_from_1_2_to_2_beats_wins_from_any_start_at_any_difficulty_one_press_a_beat_on_time_does() -> void:
	_steady(_parade(), "parade")


func test_the_rowing_4_3_no_steady_rate_of_pressing_under_steady_bound_of_the_beat_nor_from_1_2_to_2_beats_wins_from_any_start_at_any_difficulty_one_press_a_beat_on_time_does() -> void:
	_steady(_rowing(), "rowing")


## The mash test of one level (the TS's it() for that level), every game, each one's hits the TS's (fixture
## rhythm/mash).
func _mash(o: Dictionary, key: String) -> void:
	var f: Dictionary = Fixtures.load("minigame_rules/rhythm/mash")
	var t0: int = Time.get_ticks_msec()
	var gaps: Array = [[0.15, 0.4], [0.3, 0.5], [0.4, 0.55], [0.5, 0.6], [0.15, 0.6]]
	for d: String in Config.DIFFICULTIES:
		var c: RhythmRules.RhythmConfig = _cfg_for(o, d)
		var rows: Array = f["mash"][key][d]
		var r: int = 0
		# From six presses a second to under two, each gap drawn anew, from a random start, on
		# three seeds (100 seeds x 300 games found no win either: DECISIONS.md).
		for seed_value: float in [1.0, 2.0, 3.0]:
			var rng: Rng = Rng.new(seed_value)
			for gap: Array in gaps:
				var lo: float = gap[0]
				var hi: float = gap[1]
				var row: Array = rows[r]
				r += 1
				check_eq([row[0], row[1], row[2]], [seed_value, lo, hi], "%s: the row" % d)
				var want: String = row[3]
				for run: int in 200:
					var hits: float = _play_fast(c, _uneven_presses(c, lo, hi, rng))
					if hits >= c.need:
						check(hits < c.need, "%s, seed %s, gaps %s to %s s, run %d" % [d, seed_value, lo, hi, run])
					if int(hits) != want[run].hex_to_int():
						check_eq(hits, float(want[run].hex_to_int()), "%s, seed %s, gaps %s to %s s, run %d: the TS's" % [d, seed_value, lo, hi, run])
	# One press a beat, each off by up to 0.12 s either way (inside KNIGHT's window), half of
	# them with a bounce 0.02 to 0.08 s after (judged on the frames, at most BOUNCE after): every
	# beat struck.
	var rng: Rng = Rng.new(11)
	var c: RhythmRules.RhythmConfig = _cfg_for(o, "knight")
	var hand: Array = f["hand"][key]
	for run: int in 50:
		var times: Array[float] = []
		for k: int in int(c.beats):
			var t: float = RhythmRules.beat_at(c, k) + (rng.next() * 2.0 - 1.0) * 0.12
			times.append(t)
			if rng.next() < 0.5:
				times.append(t + 0.02 + rng.next() * 0.06)
		var p: Played = _play(c, times)
		check_eq(p.s.hits, c.beats, "run %d" % run)
		check_eq(_kinds(p.events, "extra"), [], "run %d" % run)
		check_eq([p.s.hits, float(_kinds(p.events, "extra").size())], hand[run], "run %d: the TS's" % run)
	print("    mash %s: %d ms" % [key, Time.get_ticks_msec() - t0])


func test_the_parade_4_1_a_mash_with_gaps_as_uneven_as_a_hand_s_never_wins_at_any_difficulty_whatever_the_seed_a_hand_s_error_and_its_bounces_still_strike_every_beat() -> void:
	_mash(_parade(), "parade")


func test_the_rowing_4_3_a_mash_with_gaps_as_uneven_as_a_hand_s_never_wins_at_any_difficulty_whatever_the_seed_a_hand_s_error_and_its_bounces_still_strike_every_beat() -> void:
	_mash(_rowing(), "rowing")


# --- Godot: the fixtures ----------------------------------------------------------------------------------------------

## A state as the dump writes it: [time, hits, marks, hitAt, firstAt, clicked, ended, rhythmWon].
static func _state(s: RhythmRules.RhythmState, cfg: RhythmRules.RhythmConfig) -> Array:
	return [s.time, s.hits, s.marks.duplicate(), Array(s.hit_at), s.first_at.duplicate(), s.clicked, s.ended,
		RhythmRules.rhythm_won(s, cfg)]


## Events as the dump writes them: [[kind, beat], ...].
static func _events(ev: Array[RhythmRules.RhythmEvent]) -> Array:
	var out: Array = []
	for e: RhythmRules.RhythmEvent in ev:
		out.append([e.kind, e.beat])
	return out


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


static func _level_of(key: String) -> Dictionary:
	return _parade() if key == "parade" else _rowing()


func test_the_configs_beat_intervals_and_beats_are_the_ts() -> void:
	var f: Dictionary = Fixtures.load("minigame_rules/rhythm/config")
	var tuning: Dictionary = RhythmRules.tuned()
	check_eq(_diff([tuning["WINDOW"], tuning["START_DELAY"], tuning["COUNT_IN"], tuning["END_HOLD"], tuning["BOUNCE"]],
		f["tuning"], "tuning"), "")
	# The TS's PARADE_RHYTHM and ROWING_RHYTHM: STORY.PARADE's and STORY.ROWING's numbers.
	for key: String in ["parade", "rowing"]:
		var o: Dictionary = _level_of(key)
		check_eq(_diff([o["beats"], o["bpm"], o["need"]], f["levels"][key], key), "")
	var at_ks: Array[float] = [-3.0, -2.0, -1.0, -0.5, 0.0, 0.5, 1.0, 2.0, 2.5, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0,
		12.0, 13.0]
	var rows: Array = f["configs"]
	check_eq(rows.size(), 2 * 8, "rows")
	for row: Array in rows:
		var o: Dictionary = _level_of(row[0])
		var c: RhythmRules.RhythmConfig = RhythmRules.rhythm_config(o, tuning, row[2]) if row[3] == null \
			else RhythmRules.rhythm_config(o, tuning, row[2], row[3])
		var at: Array = []
		for k: float in at_ks:
			at.append(RhythmRules.beat_at(c, k))
		var got: Array = [[c.beats, c.bpm, c.need, c.window, c.start_delay, c.count_in, c.end_hold, c.bounce],
			RhythmRules.beat_interval(c), at]
		check_eq(_diff(got, [row[4], row[5], row[6]], "%s %s" % [row[0], row[1]]), "")
		if row[1] != "default" and row[1] != "odd":
			var D: Dictionary = Config.DIFFICULTY.LEVELS[row[1]]
			check_eq(_diff([row[2], row[3]], [D["RHYTHM_WINDOW"], D["RHYTHM_TEMPO"]], "the factors"), "")


func test_the_press_scripts_play_as_the_ts() -> void:
	var cases: Array = Fixtures.load("minigame_rules/rhythm/scripts")
	var plays: int = 0
	var seqs: int = 0
	for c: Dictionary in cases:
		var cfg: RhythmRules.RhythmConfig
		if c["level"] == "made-up":
			# (A made-up config, its numbers written out: [beats, bpm, need, window, startDelay, countIn, endHold, bounce].)
			var n: Array = c["cfg"]
			cfg = RhythmRules.RhythmConfig.new(n[0], n[1], n[2], n[3], n[4], n[5], n[6], n[7])
		else:
			cfg = _cfg_for(_level_of(c["level"]), c["difficulty"])
		var label: String = "%s %s %s" % [c["name"], c["level"], c["difficulty"]]
		if c["kind"] == "play":
			plays += 1
			var times: Array[float] = []
			for t: float in c["times"]:
				times.append(t)
			# The TS's play, each step's events.
			var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
			var steps: Array = []
			var next: int = 0
			var n: int = 0
			while not s.ended:
				var pressed: bool = false
				while next < times.size() and times[next] <= s.time + DT:
					pressed = true
					next += 1
				var ev: Array[RhythmRules.RhythmEvent] = RhythmRules.step_rhythm(s, cfg, pressed, DT)
				n += 1
				if ev.size() > 0:
					steps.append([n, _events(ev)])
			check_eq(_diff(steps, c["events"], label + ": events"), "")
			check_eq(_diff(_state(s, cfg), c["end"], label + ": end"), "")
		else:
			seqs += 1
			var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
			var ops: Array = c["ops"]
			var out: Array = c["out"]
			for k: int in ops.size():
				var op: Array = ops[k]
				var ev: Array[RhythmRules.RhythmEvent]
				if op[0] == "press":
					ev = _press_at(s, cfg, op[1])
				elif op[0] == "until":
					ev = _until(s, cfg, op[1])
				else:
					ev = RhythmRules.step_rhythm(s, cfg, op[1], op[2])
				var d: String = _diff([_events(ev), _state(s, cfg)], out[k], "%s: op %d" % [label, k])
				check_eq(d, "")
				if d != "":
					break
	check(plays >= 100, "%d play scripts" % plays)
	check(seqs >= 70, "%d sequences" % seqs)


# ======================================================================================================================
# The rhythm game package (godot/src/story/minigames/rhythm.gd, RhythmGame): tests/rhythm.test.ts's describes "the beat
# games upright", "the beat games: the game" and "Zampanò's poses on the board", each it() a test_* method, then the
# fixture runs of area `rhythm_game` (scripts/godot/dump/rhythm_game.dump.ts).
#
# The TS test runs the game on a fake scene (pixi.js, the textures and PixelText mocked; `new Input()`, never updated;
# an audio whose `play` answers as the test says); here a real StoryScene of chapter 4 over a Game built headless (no
# stage: its world null, as the fake's; `play_as` set where the TS's `costume` names another dog), the game's input
# (never updated either: `_rg_step` is the TS's `step`), its audio swapped for `RgSoundLog` (every play written down,
# answered with null or with a voice that writes down its stop, `RgVoice`). The view is the real RhythmView, or a
# `RhythmLog` (the probe game `RhythmProbe` swaps it in) that writes down what it is handed: the frames, set_figure's
# calls; `quiet`, it draws nothing (the TS's mocks draw nothing: the autopilot's many games). The TS's `peek(g)` reads
# the game's privates `_s`, `_cfg`, `_view`.
#
# The fixture runs (README, section 6: compared as traces): the parade and the rowing as `mini()` steps (S.mini, the
# chapter's options) in a real StoryScene with a test chapter of level 4 (the sub-level's id and title as the real
# chapter's), the ship's stage or none, the beat sounds added to the engine as StoryFlow adds them, played by the run's
# events (keys, finger presses and lifts, taps on the retry buttons, the input switched, resizes, notices: the dump's
# schedule resolved to steps) or by the Autopilot, each step as the dump steps it (input.update, scene.update,
# scene.render): the discrete channels exactly (the draws, the running step's kind, the mini step's phase, tries,
# pending, banner and choice, the game's options and size, its discrete state and the voices it holds, its update's
# results, each frame handed to the view, set_figure's calls, the plays and stops with their options, the HUD's
# objective, the minis, the meters, the stage shown, the player off stage, the notices, the input), the continuous ones
# within 1e-6 (the plays' rates, the game's hitAt, firstAt and feedbackUntil, the autopilot's plan; and from the .bin,
# each step's game time, hold, choice time and metrics.miniTime), then once more after `runner.stop()`, the hooks fired
# and the autopilot's next random number.
# ======================================================================================================================

const _RG_SCRATCH: String = "user://test-storage/rhythm/"
## The trace's tolerance for continuous fields (README, section 6).
const _RG_EPS: float = 1e-6
const _RG_CAST: Array[String] = ["zampano", "zampanoKnight", "sbrimbrulon", "sbrimbrulonKnight"]
## The discrete record's channels (the dump's CHANNELS), and those compared within _RG_EPS (NEAR).
const _RG_CHANNELS: Array[String] = ["draws", "kind", "step", "game", "s", "result", "paints", "figure", "audio", "hud",
	"minis", "meters", "stage", "offStage", "notices", "input"]
const _RG_NEAR: Array[String] = ["rates", "times", "plan"]
## The upright views (the TS's UPRIGHT): two under DISPLAY.MIN_WIDTH, at MAX_ASPECT (180 x 291 and 187 x 302: narrower
## than any screen of 192 x 310 device px gives now, computeViewport's floor; kept as the narrowest the boards are
## known to fit, the parade's miss line included), the smallest phone otherwise (MIN_WIDTH, MAX_ASPECT) up to the
## default capture, a tall one, the harness's (200 x 430), and the widest (270: a window under the 2x gap,
## core/app/display.gd), short and tall.
const _RG_UPRIGHT: Array = [[180, 291], [187, 302], [192, 310], [200, 323], [211, 341], [216, 348], [216, 400], [216, 514],
	[200, 430], [270, 437], [270, 643]]

var _rg_bank_was: String = ""


## What the views and the probe games write down (the dump's wrappers of RhythmView.draw, setFigure and
## RhythmGame.update).
class RgRec extends RefCounted:
	## Each frame handed to a view, with the state of the game drawing then: [RhythmFrame, RhythmState or null].
	var paints: Array = []
	## set_figure's [skin, pose].
	var figures: Array = []
	## What each update returned.
	var results: Array = []
	## The game drawing now (the dump's `current`: set by the factory and by each update), held weakly (the game holds
	## this record: a strong reference would be a cycle never freed).
	var current: WeakRef = null
	## The view draws nothing (the TS test's mocks): only what it is handed is written down.
	var quiet: bool = false


## A RhythmView that writes down the frames it is handed and the figures it is given.
class RhythmLog extends RhythmView:
	var rec: RgRec

	func _init(p_title: String, beats: float, cue: String, p_rec: RgRec) -> void:
		super(p_title, beats, cue)
		rec = p_rec

	func paint(f: RhythmView.RhythmFrame) -> void:
		var g: Variant = rec.current.get_ref() if rec.current != null else null
		rec.paints.append([f, (g as RhythmGame)._s if g != null else null])
		if not rec.quiet:
			super.paint(f)

	func set_figure(skin: String, pose: String) -> void:
		rec.figures.append([skin, pose])
		super.set_figure(skin, pose)


## A beat game whose view is a RhythmLog (made with what the game made its own with) and whose updates are written down.
class RhythmProbe extends RhythmGame:
	var rec: RgRec

	func _init(o: Dictionary, p_rec: RgRec) -> void:
		super(o)
		rec = p_rec
		var old: RhythmView = _view
		var log_view: RhythmLog = RhythmLog.new(str(o["title"]), float(o["beats"]), RhythmGame._or(o.get("cue"), "RAISE"), rec)
		root.remove_child(old)
		old.free()
		root.add_child(log_view)
		_view = log_view

	func update(dt: float, ctx: StoryScene) -> String:
		rec.current = weakref(self)
		var r: String = super.update(dt, ctx)
		rec.results.append(r)
		return r


## The AudioEngine with every `play` written down (the dump's: ["play", name, volume, always, id], the rates apart; the
## TS test's `listen`: {what, s, volume, rate, from, to}), answered with a voice that writes down its stop (`voices`),
## else with what the engine gives (null: the runner keeps it locked, as the harness has no AudioContext).
class RgSoundLog extends AudioEngine:
	var entries: Array = []
	var rates: Array = []
	var listen: Array = []
	var played: Array[String] = []
	var voices: bool = false
	var next_id: int = 0
	## The beat positions of the step being played (the TS test's `from`, `to`).
	var from_pos: float = 0.0
	var to_pos: float = 0.0

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		var v: Voice = super.play(sound_name, opts)
		var id: int = next_id
		next_id += 1
		entries.append(["play", sound_name, opts.get("volume"), opts.get("always"), float(id)])
		rates.append(opts.get("rate"))
		listen.append({"what": "play", "s": sound_name, "volume": opts.get("volume"), "rate": opts.get("rate"), "from": from_pos,
			"to": to_pos})
		played.append(sound_name)
		if not voices:
			return v
		return RgVoice.new(self, sound_name, id)


## A voice that writes down its stop.
class RgVoice extends AudioEngine.Voice:
	var log_to: RgSoundLog
	var sound: String
	var id: int

	func _init(p_log: RgSoundLog, p_sound: String, p_id: int) -> void:
		super(p_log, null, null, 0.0, 0.0)
		log_to = p_log
		sound = p_sound
		id = p_id

	func stop() -> void:
		log_to.entries.append(["stop", float(id)])
		log_to.listen.append({"what": "stop", "s": sound, "from": log_to.from_pos, "to": log_to.to_pos})


## Hooks writing their names into `fired`.
class RgHooks extends StoryHooks:
	var fired: Array

	func _init(p_fired: Array) -> void:
		fired = p_fired

	func on_finished(_scene: StoryScene) -> void:
		fired.append("finished")

	func on_menu(_scene: StoryScene) -> void:
		fired.append("menu")


## The textures a board shows (the banners, Zampano's sheets), built once.
func _rg_textures() -> void:
	if _rg_bank_was == "":
		_rg_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0") or not Textures.textures.has("banner_0"):
		Build.build_global_textures(_rg_bank_was)


## A Game built headless for a test, its audio an RgSoundLog with the beat sounds added (as StoryFlow adds them).
func _rg_begin(bank: String = "") -> Game:
	_rg_textures()
	_rg_wipe(_RG_SCRATCH)
	DirAccess.make_dir_recursive_absolute(_RG_SCRATCH)
	Storage.dir = _RG_SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(bank if bank != "" else _rg_bank_was)
	Build.ensure_characters(_RG_CAST)
	var game: Game = Game.new()
	var log_audio: RgSoundLog = RgSoundLog.new(game.settings)
	log_audio.set_meta("was", game.audio)
	game.audio = log_audio
	game.audio.add_sounds(BeatSounds.BEAT_SOUNDS)
	return game


func _rg_end(game: Game) -> void:
	var log_audio: AudioEngine = game.audio
	game.audio = log_audio.get_meta("was")
	log_audio.free()
	game.input.override = null
	game.input.clear_pending()
	game.free()
	SvRandom.seed(1)
	Game.window_override = Vector2i.ZERO
	EnvironmentArt.preload_environment_art(_rg_bank_was)
	_rg_wipe(_RG_SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


static func _rg_wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_rg_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


## The nodes a scene's exit queues (the test runner never flushes the queue): freed here, with the scene's world.
static func _rg_free_scene(scene: StoryScene) -> void:
	_rg_free_queued(scene.world_fx)
	_rg_free_queued(scene.particles)
	_rg_free_queued(scene.popups)
	_rg_free_queued(scene.root)
	if is_instance_valid(scene.root):
		scene.root.free()


## A queued node freed now (a freed one is skipped: hence a Variant).
static func _rg_free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


## A test chapter of level `number` and its one sub-level (`id`, `title`), whose script is `script`.
static func _rg_chapter(number: int, id: String, title: String, script: Callable) -> CampaignTypes.ChapterDef:
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new(id, title, "A TEST.", "ADAPTATION", script)
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = number
	chapter.title = "Test level"
	chapter.intro = "A TEST."
	chapter.cast = "NOBODY"
	chapter.theme = "study"
	chapter.music = "medieval"
	chapter.sub_levels = [sub]
	chapter.professor = {"text": "A TEST."}
	chapter.raiders = []
	return chapter


## The TS test's `scene(difficulty, play, costume)`: a StoryScene of chapter 4 with no stage, the game's difficulty
## set, the dog played (`played`: the TS's `costume` that names his armour), the audio answering with voices or not.
func _rg_scene(game: Game, difficulty: String = "knight", voices: bool = false, played: String = "zampano") -> StoryScene:
	game.difficulty = difficulty
	(game.audio as RgSoundLog).voices = voices
	var no_script: Callable = func() -> Array: return []
	var chapter: CampaignTypes.ChapterDef = _rg_chapter(4, "T.1", "Test scene", no_script)
	var sc: StoryScene = StoryScene.new(game, CampaignRules.new_campaign(), chapter, chapter.sub_levels[0], RgHooks.new([]))
	sc.play_as = played
	sc.resize(216, 400)
	game.input.clear_pending()
	game.input.override = null
	game.input.using_touch = false
	return sc


## The TS test's `step`: the autopilot first (if any), the game's clock, its update.
static func _rg_step(g: MiniGame, ctx: StoryScene, p: Autopilot = null) -> String:
	if p != null:
		g.pilot(DT, ctx, p)
	g.time += DT
	return g.update(DT, ctx)


## Steps until the game's clock passes `t`.
static func _rg_step_to(g: MiniGame, ctx: StoryScene, t: float) -> void:
	while g.time + DT < t - 1e-9:
		_rg_step(g, ctx)


## A PixelText's words (its spans' text joined).
static func _rg_text(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


## The pixel font: 8 px a letter.
static func _text_w(s: String) -> float:
	return s.length() * 8.0


## The farthest a cue goes past the hit frame unjudged: the widest window at CUE_SPEED.
static func _max_past() -> float:
	return Config.STORY.RHYTHM.WINDOW * _max_factor() * Config.STORY.RHYTHM.CUE_SPEED


## [name, RhythmOptions] as the TS's LEVELS (the game's own options).
static func _rg_levels() -> Array:
	return [["the parade (4.1)", RhythmGame.PARADE_RHYTHM], ["the rowing (4.3)", RhythmGame.ROWING_RHYTHM]]


# --- describe('the beat games upright (ui/minigames/sideways.ts rhythmUpright)') ----------------------------------------

func _upright(w: float, h: float) -> void:
	var statuses: Array[String] = []
	var widest_score: float = -INF
	for lv: Array in _rg_levels():
		var o: Dictionary = lv[1]
		statuses.append_array(RhythmGame.rhythm_statuses(o))
		widest_score = JsMath.max(widest_score, _text_w(RhythmView.rhythm_score(o["beats"], o["beats"], o["need"])))
	var at: String = "%d x %d" % [w, h]
	var r: Sideways.RhythmLayout = Sideways.rhythm_upright(w, h)
	var box: Depth.Rect = r.box
	var in_box: Callable = func(y0: float, y1: float) -> bool: return y0 >= box.y + 2 and y1 <= box.y + box.h - 2
	check(box.x >= 0, at)
	check(box.x + box.w <= w, at)
	check(box.y + box.h <= h - 4, at)
	check_eq([r.dx, r.dy], [0.0, -1.0], at)
	# Every text is centred on the screen: the box's middle.
	check_eq(box.x + box.w / 2, w / 2, at)
	check(absf(r.hit_x - w / 2) <= 0.5, at)
	# The hit frame inside the box; the track down to it from under the title, no longer than the longest.
	check(in_box.call(r.hit_y - Sideways.RHYTHM_FRAME_HALF, r.hit_y + Sideways.RHYTHM_FRAME_HALF), at)
	check(r.track <= Config.STORY.RHYTHM.TRACK, at)
	check(r.hit_y - r.track - 4 >= r.title_y + 8 + 2, at)
	if h >= 400:
		check_eq(r.track, Config.STORY.RHYTHM.TRACK, at)
	# Under the frame and under the lowest a cue goes unjudged, top to bottom: the status, the score and the hint,
	# each inside the box and as wide as their widest text.
	check(r.status_y - 4 > r.hit_y + JsMath.max(Sideways.RHYTHM_FRAME_HALF, _max_past() + 4), at)
	check(r.score_y > r.status_y + 4 + 2, at)
	check(r.hint_y - 4 > r.score_y + 8 + 2, at)
	check(in_box.call(r.status_y - 4, r.hint_y + 4), at)
	check(r.status_w <= box.w - 8, at)
	for s: String in statuses:
		check(_text_w(s) <= r.status_w, "%s: %s" % [at, s])
	check(widest_score <= r.status_w, at)
	for s: Variant in RhythmView.RHYTHM_HINT.values():
		check(_text_w(str(s)) <= r.status_w, "%s: %s" % [at, s])
	# The banners: beside the track's rails, under the title, above the box.
	var left: Sideways.Column = r.tear_zones[0]
	var right: Sideways.Column = r.tear_zones[1]
	check(left.w >= 0, at)
	check(right.w >= 0, at)
	check(left.x >= box.x + 2, at)
	check(left.x + left.w + Sideways.RHYTHM_BANNER.W < r.hit_x - Sideways.RHYTHM_RAIL, at)
	check(right.x > r.hit_x + Sideways.RHYTHM_RAIL, at)
	check(right.x + right.w + Sideways.RHYTHM_BANNER.W <= box.x + box.w - 2, at)
	check(Sideways.RHYTHM_RAIL > Sideways.RHYTHM_CUE_HALF, at)
	check(r.tear_top >= r.title_y + 8 + 2, at)
	check(r.tear_top + r.tear_band + Sideways.RHYTHM_BANNER.H <= r.tear_floor, at)
	check(r.tear_floor < box.y, at)
	# Zampanò at the box's left: inside it, over the status, under the banners, left of the hit line, which starts
	# clear of the rails and of a cue at the hit frame.
	const F := Sideways.RHYTHM_FIGURE
	var fig: Depth.Rect = Depth.Rect.new(r.figure_x - F.LEFT, r.figure_y - F.UP, F.LEFT + F.REACH, F.UP + F.DIP)
	check(fig.x >= box.x + 2, at)
	check(fig.y >= box.y + 2, at)
	check(fig.x + fig.w <= box.x + box.w - 2, at)
	check(r.figure_y + F.DIP <= r.status_y - 4, at)
	check(fig.x + fig.w + 2 <= r.line_x0, at)
	check(r.line_x0 < r.hit_x - Sideways.RHYTHM_RAIL, at)
	check(r.line_x0 < r.hit_x - Sideways.RHYTHM_CUE_HALF - 2, at)
	check(fig.y > r.tear_floor, at)
	# The title shows with no notice over it, and one reaching past its top hides it.
	check_eq(Sideways.rhythm_title_clear(r, 0), true, at)
	check_eq(Sideways.rhythm_title_clear(r, r.title_y + 2), true, at)
	check_eq(Sideways.rhythm_title_clear(r, r.title_y + 3), false, at)


func test_keeps_every_line_inside_the_box_and_off_the_track_at_180_x_291() -> void:
	_upright(180, 291)


func test_keeps_every_line_inside_the_box_and_off_the_track_at_187_x_302() -> void:
	_upright(187, 302)


func test_keeps_every_line_inside_the_box_and_off_the_track_at_192_x_310() -> void:
	_upright(192, 310)


func test_keeps_every_line_inside_the_box_and_off_the_track_at_200_x_323() -> void:
	_upright(200, 323)


func test_keeps_every_line_inside_the_box_and_off_the_track_at_211_x_341() -> void:
	_upright(211, 341)


func test_keeps_every_line_inside_the_box_and_off_the_track_at_216_x_348() -> void:
	_upright(216, 348)


func test_keeps_every_line_inside_the_box_and_off_the_track_at_216_x_400() -> void:
	_upright(216, 400)


func test_keeps_every_line_inside_the_box_and_off_the_track_at_216_x_514() -> void:
	_upright(216, 514)


func test_keeps_every_line_inside_the_box_and_off_the_track_at_200_x_430() -> void:
	_upright(200, 430)


func test_keeps_every_line_inside_the_box_and_off_the_track_at_270_x_437() -> void:
	_upright(270, 437)


func test_keeps_every_line_inside_the_box_and_off_the_track_at_270_x_643() -> void:
	_upright(270, 643)


func test_the_upright_views_are_the_ts() -> void:
	# (One test method a view above: the TS's UPRIGHT, in order.)
	check_eq(_RG_UPRIGHT.size(), 11)


func test_fits_each_level_s_cue_word_in_the_track_and_each_ending_in_two_banner_lines() -> void:
	var banner: Manifest.SpriteDef = Manifest.SPRITES["banner"]
	check_eq([Sideways.RHYTHM_BANNER.W, Sideways.RHYTHM_BANNER.H], [float(banner.w), float(banner.h)])
	for lv: Array in _rg_levels():
		var o: Dictionary = lv[1]
		check(_text_w(RhythmGame._or(o.get("cue"), "RAISE")) <= Sideways.RHYTHM_CUE_HALF * 2, str(lv[0]))
		for line: String in [str(o["won"]), str(o["lost"])]:
			check_eq(line, line.to_upper())
			check(line.length() <= 36, line)
			# Word-wrapped as the banner does on the narrowest screen.
			var max_chars: int = floori(ResultBanner.banner_text_width(192) / 8.0)
			var rows: Array[String] = []
			for word: String in line.split(" "):
				if not rows.is_empty() and ("%s %s" % [rows.back(), word]).length() <= max_chars:
					rows[rows.size() - 1] = "%s %s" % [rows.back(), word]
				else:
					rows.append(word)
			check(rows.size() <= 2, line)


# --- describe('the beat games: the game (story/minigames/rhythm.ts)') --------------------------------------------------

func test_lost_each_offers_try_again_a_fresh_game_from_its_factory_or_go_on() -> void:
	_rg_textures()
	var a: RhythmGame = RhythmGame.parade()
	var b: RhythmGame = RhythmGame.parade()
	check_eq(a.retry, true)
	check_eq(RhythmGame.rowing().retry, true)
	# A fresh game each time: TRY AGAIN starts from the count-in.
	check(not is_same(a, b), "a fresh game")
	check(a.time < 0, "from the count-in")
	check_eq(a.kind, "RhythmGame")


func test_takes_a_finger_anywhere_on_the_screen_where_it_goes_down_and_its_lifting_no_more() -> void:
	var game: Game = _rg_begin()
	var ctx: StoryScene = _rg_scene(game)
	var input: SvInput = game.input
	var g: RhythmGame = RhythmGame.new(RhythmGame.PARADE_RHYTHM)
	g.layout(216, 400)
	g.start(ctx)
	_rg_step_to(g, ctx, 0)
	# At the very top of the screen, far from the box.
	input.push_press(108, 10)
	_rg_step(g, ctx)
	check_eq(g._s.hits, 1.0)
	# The finger lifts just before beat 1, inside its window: were a lift a press, it would strike it.
	_rg_step_to(g, ctx, RhythmRules.beat_at(g._cfg, 1) - 0.05)
	input.push_release(108, 10)
	_rg_step(g, ctx)
	check_eq(g._s.marks[1], null)
	check_eq(g._s.hits, 1.0)
	# Held sideways too.
	g.fit(430, 200)
	_rg_step_to(g, ctx, RhythmRules.beat_at(g._cfg, 1))
	input.push_press(400, 60)
	_rg_step(g, ctx)
	check_eq(g._s.hits, 2.0)
	g = null
	_rg_free_scene(ctx)
	ctx = null
	_rg_end(game)


func test_takes_space_enter_j_x_and_the_arrows_both_queues_drained_in_one_step() -> void:
	var game: Game = _rg_begin()
	var ctx: StoryScene = _rg_scene(game)
	var input: SvInput = game.input
	var g: RhythmGame = RhythmGame.new(RhythmGame.ROWING_RHYTHM)
	g.layout(216, 400)
	g.start(ctx)
	var cfg: RhythmRules.RhythmConfig = g._cfg
	var acts: Array[String] = ["confirm", "up", "right"]
	for k: int in acts.size():
		var a: String = acts[k]
		_rg_step_to(g, ctx, RhythmRules.beat_at(cfg, k))
		input.trigger(a)
		if k == 0:
			input.trigger("pee")
		_rg_step(g, ctx)
		# Nothing left queued for a later step.
		for left: String in ["confirm", "up", "right", "pee"]:
			check_eq(input.consume(left), false, "%s: %s" % [a, left])
	check_eq(g._s.hits, 3.0)
	check_eq(g._s.marks[3], null)
	g = null
	_rg_free_scene(ctx)
	ctx = null
	_rg_end(game)


## The TS's JSON.stringify of the game's state.
static func _rg_state_text(s: RhythmRules.RhythmState) -> String:
	var hit_at: Array = []
	for x: float in s.hit_at:
		hit_at.append(JsNumber.bits(x))
	return str([JsNumber.bits(s.time), s.hits, s.marks, hit_at, s.first_at, s.clicked, s.ended])


func test_words_its_hint_for_the_input_in_use_shows_the_feedback_a_while_and_draws_without_changing_anything() -> void:
	var game: Game = _rg_begin()
	var ctx: StoryScene = _rg_scene(game)
	var input: SvInput = game.input
	var g: RhythmGame = RhythmGame.new(RhythmGame.PARADE_RHYTHM)
	g.layout(216, 400)
	g.start(ctx)
	check_eq(g.objective, RhythmGame.PARADE_RHYTHM["objective"])
	check_eq(g.key_objective, "")
	check_eq(g.hush_music, true)
	check_eq(g.ending, {"won": RhythmGame.PARADE_RHYTHM["won"], "lost": RhythmGame.PARADE_RHYTHM["lost"]})
	_rg_step(g, ctx)
	check_eq(_rg_text(g._view.hint), RhythmView.RHYTHM_HINT["keys"])
	g.touch = true
	_rg_step(g, ctx)
	check_eq(_rg_text(g._view.hint), RhythmView.RHYTHM_HINT["touch"])
	# A press too early: TOO EARLY, then gone.
	_rg_step_to(g, ctx, -0.3)
	input.trigger("confirm")
	_rg_step(g, ctx)
	check_eq(_rg_text(g._view.status), "TOO EARLY")
	var before: String = _rg_state_text(g._s)
	g.redraw()
	g.redraw()
	check_eq(_rg_state_text(g._s), before)
	_rg_step_to(g, ctx, g.time + Config.STORY.RHYTHM.FEEDBACK + 2 * DT)
	check_eq(_rg_text(g._view.status), "")
	g = null
	_rg_free_scene(ctx)
	ctx = null
	_rg_end(game)


func test_draws_each_banner_top_left_inside_its_zone_under_the_title_above_the_box_upright_and_the_track_sideways_fading() -> void:
	var game: Game = _rg_begin()
	for wh: Array in [[192, 310], [216, 400], [341, 211], [320, 198], [430, 200], [523, 235]]:
		var w: float = wh[0]
		var h: float = wh[1]
		var ctx: StoryScene = _rg_scene(game)
		var input: SvInput = game.input
		var g: RhythmGame = RhythmGame.new(RhythmGame.PARADE_RHYTHM)
		g.layout(w, h)
		g.start(ctx)
		var cfg: RhythmRules.RhythmConfig = g._cfg
		var view: RhythmView = g._view
		var shown: int = 0
		var next: int = 0
		# Every beat struck on time, every frame looked at.
		while _rg_step(g, ctx) == "running":
			if float(next) < cfg.beats and g.time + DT >= RhythmRules.beat_at(cfg, next):
				input.trigger("confirm")
				next += 1
			for b: Sprite2D in view.banners:
				if not b.visible:
					continue
				shown += 1
				var L: Sideways.RhythmLayout = view.lay
				# (Placed by its top-left corner: the TS's anchor 0.)
				var left: float = b.position.x
				var top: float = b.position.y
				var where: String = "%d x %d at %s s" % [w, h, JsMath.to_fixed(g.time, 2)]
				var inside: bool = false
				for z: Sideways.Column in L.tear_zones:
					if left >= z.x and left <= z.x + z.w:
						inside = true
				check(inside, where)
				check(top >= L.tear_top, where)
				check(top + Sideways.RHYTHM_BANNER.H <= L.tear_floor, where)
				check(b.modulate.a > 0, where)
				check(b.modulate.a <= 1, where)
		check_eq(g._s.hits, cfg.beats)
		# Each banner shows about STORY.RHYTHM.BANNER.LIFE s.
		check(shown > cfg.beats * Config.STORY.RHYTHM.BANNER.LIFE * 50, "%d x %d: %d banners shown" % [w, h, shown])
		g = null
		_rg_free_scene(ctx)
	_rg_end(game)


## The TS's `results(skill, d, seeds)`: a game per seed played by the Autopilot to its end (the view drawing nothing,
## as the TS's mocks).
func _rg_results(game: Game, o: Dictionary, skill: float, d: String, seeds: int) -> Array[String]:
	var out: Array[String] = []
	for seed_value: int in range(1, seeds + 1):
		var ctx: StoryScene = _rg_scene(game, d)
		var rec: RgRec = RgRec.new()
		rec.quiet = true
		var g: RhythmProbe = RhythmProbe.new(o, rec)
		g.layout(216, 400)
		g.start(ctx)
		var p: Autopilot = Autopilot.new(Autopilot.PilotPolicy.new("first", skill, "knight", seed_value))
		var r: String = _rg_step(g, ctx, p)
		while r == "running":
			r = _rg_step(g, ctx, p)
			rec.paints.clear()
		out.append(r)
		g = null
		_rg_free_scene(ctx)
	return out


func _autopilot(o: Dictionary) -> void:
	var game: Game = _rg_begin()
	for d: String in Config.DIFFICULTIES:
		var won: Array[String] = _rg_results(game, o, 0.7, d, 10)
		check(won.all(func(r: String) -> bool: return r == "won"), "%s: %s" % [d, str(won)])
	var clumsy: Array[String] = _rg_results(game, o, 0.0, "crusader", 30)
	check(clumsy.has("lost"), "clumsy: %s" % str(clumsy))
	check(clumsy.has("won"), "clumsy: %s" % str(clumsy))
	_rg_end(game)


func test_the_parade_4_1_the_autopilot_wins_at_skill_0_7_and_at_no_skill_on_crusader_loses_now_and_then() -> void:
	_autopilot(RhythmGame.PARADE_RHYTHM)


func test_the_rowing_4_3_the_autopilot_wins_at_skill_0_7_and_at_no_skill_on_crusader_loses_now_and_then() -> void:
	_autopilot(RhythmGame.ROWING_RHYTHM)


class Listened extends RefCounted:
	var g: RhythmGame
	var log_to: Array
	var r: String


## The TS's `listen(o, d, beats)`: a whole game played at 60 steps a second, pressing on `beats`: what was played and
## stopped, step by step (beat positions). The scene and its game are the caller's to drop.
func _listen(game: Game, o: Dictionary, d: String, beats: Array[float]) -> Listened:
	var audio: RgSoundLog = game.audio
	audio.listen.clear()
	var ctx: StoryScene = _rg_scene(game, d, true)
	var input: SvInput = game.input
	var g: RhythmGame = RhythmGame.new(o)
	g.layout(216, 400)
	g.start(ctx)
	var cfg: RhythmRules.RhythmConfig = g._cfg
	var T: float = RhythmRules.beat_interval(cfg)
	var next: int = 0
	var r: String = "running"
	while r == "running":
		if next < beats.size() and g.time + DT >= RhythmRules.beat_at(cfg, beats[next]):
			input.trigger("confirm")
			next += 1
		audio.from_pos = g._s.time / T
		audio.to_pos = (g._s.time + DT) / T
		r = _rg_step(g, ctx)
	var out: Listened = Listened.new()
	out.g = g
	out.log_to = audio.listen
	out.r = r
	_rg_free_scene(ctx)
	return out


## The entries of a listened log of `what` and `sound`.
static func _heard(log_to: Array, what: String, sound: String) -> Array:
	return log_to.filter(func(e: Dictionary) -> bool: return e["what"] == what and e["s"] == sound)


func test_plays_the_parade_s_veni_creator_on_its_own_beats_each_note_in_the_step_its_beat_position_reaches_the_clicks_softer_once_the_beats_start() -> void:
	var game: Game = _rg_begin()
	for d: String in Config.DIFFICULTIES:
		var heard: Listened = _listen(game, RhythmGame.PARADE_RHYTHM, d, [])
		var log_to: Array = heard.log_to
		var chants: Array[BeatScore.ScoreNote] = []
		for n: BeatScore.ScoreNote in BeatScore.VENI_CREATOR:
			if n.voice == "chant":
				chants.append(n)
		var sung: Array = _heard(log_to, "play", "beatChant")
		var want_rates: Array = []
		var want_volumes: Array = []
		for n: BeatScore.ScoreNote in chants:
			want_rates.append(BeatScore.pitch_rate(n.pitch))
			want_volumes.append(n.volume)
		check_eq(sung.map(func(e: Dictionary) -> Variant: return e["rate"]), want_rates, d)
		check_eq(sung.map(func(e: Dictionary) -> Variant: return e["volume"]), want_volumes, d)
		# In the step where the game's clock first reaches the note's beat position (the same step as its beat's click).
		var click_steps: Array = []
		for e: Dictionary in _heard(log_to, "play", "click"):
			click_steps.append(e["from"])
		for k: int in sung.size():
			var e: Dictionary = sung[k]
			var at: float = chants[k].at
			check(at > float(e["from"]) - 1e-9, "%s note %d" % [d, k])
			check(at <= float(e["to"]) + 1e-9, "%s note %d" % [d, k])
			if is_finite(at) and floorf(at) == at:
				check(click_steps.has(e["from"]), "%s note %d with its beat's click" % [d, k])
		check_eq(_heard(log_to, "play", "beatDrone").size(), 4, d)
		var clicks: Array = _heard(log_to, "play", "click").map(func(e: Dictionary) -> Variant: return e["volume"])
		var want_clicks: Array = []
		for k: int in int(Config.STORY.RHYTHM.COUNT_IN):
			want_clicks.append(Config.STORY.RHYTHM.CLICK.COUNT_IN)
		for k: int in 12:
			want_clicks.append(Config.STORY.RHYTHM.CLICK.BEAT)
		check_eq(clicks, want_clicks, d)
		check(Config.STORY.RHYTHM.CLICK.BEAT < Config.STORY.RHYTHM.CLICK.COUNT_IN, d)
		# Legato: each chant note but the last stopped once, just before the next one starts; the drones likewise.
		for voice: String in ["beatChant", "beatDrone"]:
			var seq: Array = []
			for e: Dictionary in log_to:
				if e["s"] == voice:
					seq.append(e["what"])
			var plays: int = seq.count("play")
			var want_seq: Array = []
			for k: int in plays * 2 - 1:
				want_seq.append("play" if k % 2 == 0 else "stop")
			check_eq(seq, want_seq, "%s %s" % [d, voice])
		# Over or torn down (TRY AGAIN, RESTART, SKIP, QUIT, the end of the hold): the last of each stops.
		heard.g.end(null)
		var last_two: Array = log_to.slice(-2).map(func(e: Dictionary) -> String: return "%s %s" % [e["what"], e["s"]])
		last_two.sort()
		check_eq(last_two, ["stop beatChant", "stop beatDrone"], d)
		heard.g.end(null)
		check_eq(log_to.filter(func(e: Dictionary) -> bool: return e["what"] == "stop").size(), chants.size() + 4, d)
		heard = null
	_rg_end(game)


func test_plays_the_rowing_s_horn_on_the_count_in_a_fifth_down_on_its_second_click_and_the_drum_on_every_beat_no_chant() -> void:
	var game: Game = _rg_begin()
	var heard: Listened = _listen(game, RhythmGame.ROWING_RHYTHM, "knight", [])
	var log_to: Array = heard.log_to
	var calls: Array = _heard(log_to, "play", "beatCall")
	check_eq(calls.map(func(e: Dictionary) -> Variant: return e["rate"]), [1.0, BeatScore.pitch_rate(-7)])
	var call_ats: Array = []
	for n: BeatScore.ScoreNote in BeatScore.ROWING_CALL:
		if n.voice == "call":
			call_ats.append(n.at)
	check_eq(call_ats, [-2.0, -1.0])
	check_eq(_heard(log_to, "play", "beatDrum").size(), 14)
	check_eq(log_to.any(func(e: Dictionary) -> bool: return e["s"] == "beatChant" or e["s"] == "beatDrone"), false)
	# The drum and the horn ring out by themselves: nothing is stopped.
	check_eq(log_to.filter(func(e: Dictionary) -> bool: return e["what"] == "stop"), [])
	heard = null
	_rg_end(game)


func test_without_sound_no_audiocontext_play_gives_null_a_whole_game_runs_and_ends_exactly_as_with_it() -> void:
	var game: Game = _rg_begin()
	for lv: Array in _rg_levels():
		var o: Dictionary = lv[1]
		var beats: Array[float] = [0.0, 1.0, 2.0, 4.0, 5.0, 7.0, 8.0, 9.0, 11.0]
		var heard: Listened = _listen(game, o, "knight", beats)
		var ctx: StoryScene = _rg_scene(game, "knight")
		var input: SvInput = game.input
		var g: RhythmGame = RhythmGame.new(o)
		g.layout(216, 400)
		g.start(ctx)
		var cfg: RhythmRules.RhythmConfig = g._cfg
		var next: int = 0
		var r: String = "running"
		while r == "running":
			if next < beats.size() and g.time + DT >= RhythmRules.beat_at(cfg, beats[next]):
				input.trigger("confirm")
				next += 1
			r = _rg_step(g, ctx)
		check_eq(r, heard.r, str(lv[0]))
		check_eq(g._s.marks, heard.g._s.marks, str(lv[0]))
		check_eq(g._s.hit_at, heard.g._s.hit_at, str(lv[0]))
		var before: int = logged_errors.size()
		g.end(null)
		check_eq(logged_errors.size(), before, "end() with no voices")
		g = null
		heard = null
		_rg_free_scene(ctx)
	_rg_end(game)


func test_puts_zampano_on_the_board_in_the_costume_the_scene_gives_him_as_marching_in_the_parade_rowing_in_the_rowing_the_stage_keeps_its_own_off() -> void:
	var game: Game = _rg_begin()
	for op: Array in [[RhythmGame.PARADE_RHYTHM, "march"], [RhythmGame.ROWING_RHYTHM, "row"]]:
		var o: Dictionary = op[0]
		var pose: String = op[1]
		# Played as Sbrimbrulon: his own armour.
		var ctx: StoryScene = _rg_scene(game, "knight", false, "sbrimbrulon")
		var input: SvInput = game.input
		var rec: RgRec = RgRec.new()
		var g: RhythmProbe = RhythmProbe.new(o, rec)
		check_eq(g.hides_player, true)
		g.layout(216, 400)
		g.start(ctx)
		check_eq(rec.figures, [["sbrimbrulonKnight", pose]])
		# He is drawn every step, struck beats and all, without a hitch.
		var cfg: RhythmRules.RhythmConfig = g._cfg
		var r: String = "running"
		var next: int = 0
		while r == "running":
			if float(next) < cfg.beats and g.time + DT >= RhythmRules.beat_at(cfg, next):
				input.trigger("confirm")
				next += 1
			r = _rg_step(g, ctx)
			rec.paints.clear()
		check_eq(r, "won")
		check(g._view.figure != null and g._view.figure.skin == "sbrimbrulonKnight" and g._view.figure.pose == pose, pose)
		g = null
		_rg_free_scene(ctx)
	_rg_end(game)


## The TS's JSON.stringify of a rhythm layout.
static func _rg_layout_text(L: Sideways.RhythmLayout) -> String:
	var zones: Array = []
	for z: Sideways.Column in L.tear_zones:
		zones.append([z.x, z.w])
	return str([[L.box.x, L.box.y, L.box.w, L.box.h], L.title_y, L.hit_x, L.hit_y, L.dx, L.dy, L.track, L.status_y, L.status_w,
		L.score_y, L.hint_y, zones, L.tear_top, L.tear_band, L.tear_floor, L.figure_x, L.figure_y, L.line_x0])


func test_steps_its_title_aside_while_a_notice_is_over_it_upright_and_shows_it_again_when_the_notice_goes_nothing_else_moves() -> void:
	var game: Game = _rg_begin()
	var ctx: StoryScene = _rg_scene(game)
	var g: RhythmGame = RhythmGame.new(RhythmGame.PARADE_RHYTHM)
	g.layout(180, 291)
	g.start(ctx)
	var view: RhythmView = g._view
	var L: Sideways.RhythmLayout = view.lay
	var before: String = _rg_layout_text(L)
	g.redraw()
	check_eq(view.title.visible, true)
	g.notices_bottom = L.title_y + 3
	g.redraw()
	check_eq(view.title.visible, false)
	check_eq(_rg_layout_text(view.lay), before)
	g.notices_bottom = 0
	g.redraw()
	check_eq(view.title.visible, true)
	# Sideways the notices keep beside the meters (notices_bottom 0): the title always shows.
	g.fit(430, 200)
	g.redraw()
	check_eq(view.title.visible, true)
	g = null
	_rg_free_scene(ctx)
	ctx = null
	_rg_end(game)


# --- describe("the beat games: Zampanò's poses on the board (ui/minigames/beatFigure.ts)") -----------------------------

func test_stands_and_breathes_through_the_count_in_the_standing_poses_loop_on_the_seconds_since_the_start_never_a_negative_clock() -> void:
	check_eq(BeatFigure.pose_clock(-Config.STORY.RHYTHM.START_DELAY), 0.0)
	check(absf(BeatFigure.pose_clock(0) - Config.STORY.RHYTHM.START_DELAY) < 0.5e-9, "pose_clock(0)")
	for key: String in ["zampanoKnight", "sbrimbrulonKnight", "bagnaskizEmperor"]:
		for anim: String in ["idle", "sit"]:
			var a: Manifest.AnimDef = (Manifest.CHARACTERS[key] as Manifest.CharacterDef).anims[anim]
			var frames: Dictionary = {}
			var t: float = -Config.STORY.RHYTHM.START_DELAY
			while t < 0:
				frames[AnimationTiming.animation_frame(a, BeatFigure.pose_clock(t))] = true
				t += 0.05
			check(frames.size() > 1, "%s %s" % [key, anim])


func test_marches_half_a_walk_cycle_for_each_beat_struck_a_left_step_then_a_right_step_at_its_own_holds_then_stands() -> void:
	var walk: Manifest.AnimDef = (Manifest.CHARACTERS["zampano"] as Manifest.CharacterDef).anims["walk"]
	check_eq([0.0, 0.1, 0.18, 0.3].map(func(t: float) -> Variant: return BeatFigure.march_frame(walk, t, 1)), [0, 1, 2, 3])
	check_eq(BeatFigure.march_frame(walk, 0.37, 1), null)
	check_eq([0.0, 0.1, 0.18, 0.3].map(func(t: float) -> Variant: return BeatFigure.march_frame(walk, t, 2)), [4, 5, 6, 7])
	check_eq(BeatFigure.march_frame(walk, 0.1, 3), 1)
	check_eq(BeatFigure.march_frame(walk, 0, 0), null)
	check_eq(BeatFigure.march_frame(walk, -0.01, 1), null)
	# A sheet with no holds of its own (4 frames at 9 fps): 2 frames a step, 1/9 s each.
	check_eq(BeatFigure.march_frame(Manifest.AnimDef.new(4, 9, true), 0.12, 2), 3)
	# A step is over before the next beat at the fastest tempo.
	check_eq(BeatFigure.march_frame(walk, 60 / Config.STORY.PARADE.BPM - 0.01, 1), null)


func test_pulls_the_oar_through_a_stroke_and_holds_it_ready_after() -> void:
	check_eq(BeatFigure.oar_stroke(-0.1), 0.0)
	check_eq(BeatFigure.oar_stroke(0), 0.0)
	check_eq(BeatFigure.oar_stroke(BeatFigure.OAR_STROKE), 0.0)
	check_eq(BeatFigure.oar_stroke(BeatFigure.OAR_STROKE + 0.1), 0.0)
	check(absf(BeatFigure.oar_stroke(BeatFigure.OAR_STROKE / 2) - 1.0) < 0.5e-9, "the middle of the stroke")
	var t: float = 0.0
	while t < BeatFigure.OAR_STROKE:
		check(BeatFigure.oar_stroke(t) >= 0, "at %s" % t)
		check(BeatFigure.oar_stroke(t) <= 1, "at %s" % t)
		t += 0.01
	# A stroke is over before the next beat at the rowing's tempo.
	check(BeatFigure.OAR_STROKE < 60 / Config.STORY.ROWING.BPM, "OAR_STROKE")


func test_keeps_room_for_him_sideways_too_the_hit_frame_and_the_track_never_come_near_him() -> void:
	for wh: Array in [[430, 200], [320, 198]]:
		var r: Sideways.RhythmLayout = Sideways.rhythm_sideways(wh[0], wh[1])
		check(r.figure_x + Sideways.RHYTHM_FIGURE.REACH + 2 + Sideways.RHYTHM_PAST + Sideways.RHYTHM_CUE_HALF <= r.hit_x, str(wh))
		check(Sideways.RHYTHM_PAST >= _max_past(), str(wh))


# --- Godot: the fixture runs (area rhythm_game) -------------------------------------------------------------------------

func test_the_options_and_the_games_made_are_the_ts() -> void:
	_rg_textures()
	var fx: Dictionary = Fixtures.load("rhythm_game/options")
	_rg_deep(_rg_options_of(RhythmGame.PARADE_RHYTHM), fx["parade"], "PARADE_RHYTHM")
	_rg_deep(_rg_options_of(RhythmGame.ROWING_RHYTHM), fx["rowing"], "ROWING_RHYTHM")
	_rg_deep(_rg_options_of(_rg_bare()), fx["bare"], "BARE_RHYTHM")
	_rg_deep(_rg_options_of(_rg_blank()), fx["blank"], "BLANK_RHYTHM")
	_rg_deep([RhythmGame.rhythm_statuses(RhythmGame.PARADE_RHYTHM), RhythmGame.rhythm_statuses(RhythmGame.ROWING_RHYTHM),
		RhythmGame.rhythm_statuses(_rg_bare()), RhythmGame.rhythm_statuses(_rg_blank())], fx["statuses"], "rhythm_statuses")
	_rg_deep([RhythmGame.RHYTHM_EARLY, RhythmGame.RHYTHM_LATE, RhythmGame.RHYTHM_EXTRA], fx["lines"], "the lines")
	var made: Array = []
	for g: RhythmGame in [RhythmGame.parade(), RhythmGame.rowing(), RhythmGame.new(_rg_bare()), RhythmGame.new(_rg_blank())]:
		var cues: Array = []
		for c: PixelText in g._view.cues:
			cues.append(_rg_text(c))
		made.append({"kind": g.kind, "objective": g.objective, "keyObjective": g.key_objective, "ending": g.ending,
			"retry": g.retry, "hidesPlayer": g.hides_player, "hidesStage": g.hides_stage, "hushMusic": g.hush_music,
			"outro": g.outro, "time": g.time, "fresh": not is_same(RhythmGame.parade(), RhythmGame.parade()),
			"view": [_rg_text(g._view.title), cues]})
	_rg_deep(made, fx["made"], "the games made")
	# The score is BeatScore's own (the TS's PARADE_RHYTHM.score is VENI_CREATOR itself).
	check(is_same(RhythmGame.PARADE_RHYTHM["score"], BeatScore.VENI_CREATOR), "the parade's score")
	check(is_same(RhythmGame.ROWING_RHYTHM["score"], BeatScore.ROWING_CALL), "the rowing's score")


## RhythmOptions as the dump writes them (the score as [at, voice, pitch, volume]).
static func _rg_options_of(o: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in o:
		if k == "score":
			var notes: Array = []
			for n: BeatScore.ScoreNote in o[k]:
				notes.append([n.at, n.voice, n.pitch, n.volume])
			out[k] = notes
		else:
			out[k] = o[k]
	return out


## The dump's BARE_RHYTHM: a beat game with none of the optional options (no cue, hit, miss, score or figure: RAISE on
## the cues, ON THE BEAT! and OFF BEAT, the clicks alone, nobody on the board), with numbers of its own.
static func _rg_bare() -> Dictionary:
	return {"beats": 6.0, "bpm": 90.0, "need": 4.0, "title": "A BARE GAME", "objective": "PRESS ON THE BEAT", "won": "WON AS ONE",
		"lost": "LOST ALL THE SAME"}


## The dump's BLANK_RHYTHM (`{ ...BARE_RHYTHM, cue: '', hit: '', miss: '', score: ROWING_CALL }`): empty lines (`??`
## keeps an empty text), the rowing's music, no figure.
static func _rg_blank() -> Dictionary:
	return _rg_bare().merged({"cue": "", "hit": "", "miss": "", "score": BeatScore.ROWING_CALL}, true)


func test_the_parade_by_every_key_early_late_one_too_many_won_as_the_ts() -> void:
	_rg_run("parade_keys_knight")


func test_the_parade_by_fingers_at_squire_lost_try_again_by_taps_won_as_the_ts() -> void:
	_rg_run("parade_fingers_squire")


func test_the_parade_by_keys_at_crusader_lost_twice_try_again_then_go_on_by_the_keys_as_the_ts() -> void:
	_rg_run("parade_keys_crusader")


func test_the_rowing_by_every_key_turned_in_the_hold_as_the_ts() -> void:
	_rg_run("rowing_keys_knight")


func test_the_rowing_mashed_by_fingers_with_no_stage_go_on_by_a_tap_as_the_ts() -> void:
	_rg_run("rowing_fingers_crusader")


func test_the_rowing_by_keys_then_fingers_at_squire_as_the_ts() -> void:
	_rg_run("rowing_mixed_squire")


func test_a_game_with_none_of_its_options_set_by_keys_lost_go_on_as_the_ts() -> void:
	_rg_run("bare_keys_knight")


func test_a_game_with_empty_lines_music_and_no_figure_by_fingers_sideways_won_as_the_ts() -> void:
	_rg_run("blank_fingers_squire")


func test_the_autopilot_plays_the_parade_at_each_difficulty_as_the_ts() -> void:
	for d: String in Config.DIFFICULTIES:
		_rg_run("pilot_parade_" + d)


func test_the_autopilot_plays_the_rowing_at_each_difficulty_as_the_ts() -> void:
	for d: String in Config.DIFFICULTIES:
		_rg_run("pilot_rowing_" + d)


func test_the_clumsy_autopilot_loses_the_parade_tries_again_and_goes_on_as_the_ts() -> void:
	_rg_run("pilot_parade_clumsy")


func test_the_clumsy_autopilot_loses_the_rowing_tries_again_and_wins_as_the_ts() -> void:
	_rg_run("pilot_rowing_clumsy")


## A run's expected record: the channels as they change ([step, value] each), and what each holds now.
class RgTrace extends RefCounted:
	var channels: Dictionary
	var ptr: Dictionary = {}
	var want: Dictionary = {}

	func _init(p_channels: Dictionary) -> void:
		channels = p_channels


func _rg_run(run_name: String) -> void:
	var fx: Dictionary = Fixtures.load("rhythm_game/run_" + run_name)
	var cont: PackedFloat64Array = Fixtures.doubles("rhythm_game/run_%s_cont.bin" % run_name)
	var spec: Dictionary = fx["spec"]
	var game: Game = _rg_begin(str(fx["bank"]))
	var audio: RgSoundLog = game.audio
	audio.voices = true
	var difficulty_was: String = game.difficulty
	game.difficulty = str(spec["difficulty"])
	SvRandom.seed(int(spec["seed"]))
	var rec: RgRec = RgRec.new()
	var made: Array = []
	var steps: Array = []
	var o: Dictionary
	match str(spec["game"]):
		"parade":
			o = RhythmGame.PARADE_RHYTHM
		"rowing":
			o = RhythmGame.ROWING_RHYTHM
		"bare":
			o = _rg_bare()
		_:
			o = _rg_blank()
	var opts: Dictionary = fx["opts"]
	var factory: Callable = func() -> MiniGame:
		var g: RhythmProbe = RhythmProbe.new(o, rec)
		made.append(g)
		rec.current = weakref(g)
		return g
	var stage_key: Variant = spec["stage"]
	var script: Callable = func() -> Array:
		var m: Step = S.mini(factory, opts)
		steps.append(m)
		var out: Array = []
		if stage_key != null:
			out.append(S.stage(str(stage_key), [], {"at": "4"}))
		out.append(m)
		out.append(S.card("OVER", "THE GAME IS OVER", {"seconds": 0.5}))
		return out
	var chapter: CampaignTypes.ChapterDef = _rg_chapter(int(spec["number"]), str(spec["id"]), str(spec["title"]), script)
	var fired: Array = []
	var scene: StoryScene = StoryScene.new(game, CampaignRules.new_campaign(), chapter, chapter.sub_levels[0], RgHooks.new(fired))
	scene.play_as = str(spec["playAs"])
	scene.resize(float(spec["w"]), float(spec["h"]))
	var pilot: Autopilot = null
	if spec["pilot"] != null:
		var ps: Dictionary = spec["pilot"]
		pilot = Autopilot.new(Autopilot.PilotPolicy.new("first", float(ps["skill"]), "knight", float(ps["seed"])))
	game.input.clear_pending()
	game.input.override = null
	game.input.using_touch = bool(spec["touch"])
	scene.pilot = pilot
	scene.enter()
	check_eq(steps.size(), 1, "one mini step")
	if steps.size() != 1:
		_rg_end(game)
		return
	var step: MiniGame.MiniGameStep = steps[0]
	var events: Array = fx["events"]
	var ev_ptr: int = 0
	var n_steps: int = int(fx["steps"])
	check_eq(cont.size(), (n_steps + 2) * 4, "the continuous record's size")
	var t: RgTrace = RgTrace.new(fx["channels"])
	var diff: String = _rg_compare(t, _rg_row(scene, step, made, rec, audio), 0, cont)
	for k: int in range(1, n_steps + 1):
		if diff != "":
			break
		while ev_ptr < events.size() and int(events[ev_ptr][0]) == k:
			_rg_event(scene, events[ev_ptr])
			ev_ptr += 1
		game.input.update(DT)
		scene.update(DT)
		scene.render(1, DT)
		diff = _rg_compare(t, _rg_row(scene, step, made, rec, audio), k, cont)
	if diff == "":
		# What StoryScene.exit does first (`runner.stop()`): the step running stops, recorded as STEPS + 1.
		rec.current = null
		scene._runner.stop()
		diff = _rg_compare(t, _rg_row(scene, step, made, rec, audio), n_steps + 1, cont)
	if diff != "":
		failures.append("%s: %s: %s" % [current, run_name, diff])
	else:
		check_eq(ev_ptr, events.size(), "%s: every event applied" % run_name)
		_rg_deep(fired, fx["fired"], "%s: the hooks" % run_name)
		if fx["pilotNext"] != null:
			check_bits(pilot.random(), float(fx["pilotNext"]), "%s: the autopilot's next draw" % run_name)
	check_eq((fx["errors"] as Array).size(), 0, "the TS logged no error")
	scene.exit()
	_rg_free_scene(scene)
	scene = null
	step = null
	steps.clear()
	made.clear()
	game.difficulty = difficulty_was
	_rg_end(game)


## A recorded event applied before its step (the dump's schedule, resolved to steps and coordinates).
func _rg_event(scene: StoryScene, ev: Array) -> void:
	var input: SvInput = scene.game.input
	match str(ev[1]):
		"key":
			input.trigger(str(ev[2]))
		"press":
			input.push_press(float(ev[2]), float(ev[3]))
		"release":
			input.push_release(float(ev[2]), float(ev[3]))
		"tap":
			input.push_tap(float(ev[2]), float(ev[3]))
		"touch":
			input.using_touch = bool(ev[2])
		"resize":
			scene.resize(float(ev[2]), float(ev[3]))
		"notice":
			scene.notice(str(ev[2]))
		_:
			check(false, "an unknown event %s" % str(ev))


## Step k's record, as the dump's `record` writes it (the continuous four apart: `_rg_cont`).
func _rg_row(scene: StoryScene, step: MiniGame.MiniGameStep, made: Array, rec: RgRec, audio: RgSoundLog) -> Dictionary:
	var cur: Step = scene.current
	var g: RhythmGame = step.game as RhythmGame
	var b: ResultBanner = step.banner
	var ch: RetryChoice = step.choice
	var world: World = scene.world
	var banner_row: Variant = [b.tone, b.sub_text, _rg_text(b.line)] if b != null else null
	var choice_row: Variant = null
	if ch != null:
		var buttons: Array = []
		for q: ButtonList.ListButton in ch.buttons:
			buttons.append([q.id, q.x, q.y, q.w, q.h])
		choice_row = [ch.live, ch.view.visible, buttons]
	var game_row: Variant = null
	var s_row: Variant = null
	var times: Variant = null
	var plan: Variant = null
	if g != null:
		game_row = [g.kind, float(made.size()), g.touch, g.w, g.h, g.notices_bottom, g.retry, g.hides_player, g.hush_music,
			g.objective, g.key_objective, g.ending]
		var pressed: Array = []
		var first_at: Array = []
		for x: Variant in g._s.first_at:
			pressed.append(x != null)
			first_at.append(x)
		var voices: Array = []
		for key: Variant in g._voices:
			var v: Variant = g._voices[key]
			voices.append([key, float((v as RgVoice).id) if v != null else null])
		s_row = [g._s.hits, g._s.marks.duplicate(), g._s.clicked, g._s.ended, pressed, g._feedback_text, voices]
		times = [Array(g._s.hit_at), first_at, g._feedback_until]
		if g._plan != null:
			var ats: Array = []
			for q: RhythmGame.PlanPress in g._plan:
				ats.append(q.at)
			plan = ats
	var paints: Array = []
	for pe: Array in rec.paints:
		var f: RhythmView.RhythmFrame = pe[0]
		var s: RhythmRules.RhythmState = pe[1]
		paints.append([f.count_in, f.need, f.hits, f.marks.duplicate(), f.status, f.touch, f.notices_bottom, f.interval,
			s != null and f.time == s.time, s != null and is_same(f.hit_at, s.hit_at)])
	rec.paints.clear()
	var words: Array = []
	for n: NoticeStack.Notice in scene._notices.items:
		words.append(n.words)
	var row: Dictionary = {
		"draws": float(SvRandom.draws),
		"kind": cur.kind if cur != null else null,
		"step": [step._phase, float(step._tries), step._pending, banner_row, choice_row],
		"game": game_row,
		"s": s_row,
		"result": rec.results.duplicate() if not rec.results.is_empty() else null,
		"paints": paints,
		"figure": rec.figures.duplicate(),
		"audio": audio.entries.duplicate(),
		"hud": _rg_text(scene.hud._objective),
		"minis": (scene.metrics["minis"] as Array).duplicate(),
		"meters": (scene.state["meters"] as Dictionary).duplicate(),
		"stage": scene.stage_layer.visible,
		"offStage": world.player.off_stage if world != null else null,
		"notices": [scene.notices_bottom, words],
		"input": scene.game.input.using_touch,
		"rates": audio.rates.duplicate(),
		"times": times,
		"plan": plan,
		"cont": [g.time if g != null else NAN, step._outro_t, ch.t if ch != null else NAN, float(scene.metrics["miniTime"])],
	}
	rec.results.clear()
	rec.figures.clear()
	audio.entries.clear()
	audio.rates.clear()
	return row


## Step `k`'s record against the dump's: "" when they agree, else the first difference.
static func _rg_compare(t: RgTrace, row: Dictionary, k: int, cont: PackedFloat64Array) -> String:
	for n: String in _RG_CHANNELS + _RG_NEAR:
		# (A step with no plays keeps the rates written last: they belong to the plays.)
		if n == "rates" and (row[n] as Array).is_empty():
			continue
		var list: Array = t.channels[n]
		var at: int = int(t.ptr.get(n, 0))
		while at < list.size() and int(list[at][0]) <= k:
			t.want[n] = list[at][1]
			at += 1
		t.ptr[n] = at
		var d: String = _rg_diff(row[n], t.want.get(n), "step %d %s" % [k, n], _RG_EPS if _RG_NEAR.has(n) else 0.0)
		if d != "":
			return d
	var c: Array = row["cont"]
	for i: int in 4:
		var want: float = cont[k * 4 + i]
		var d: String = _rg_diff(c[i], want, "step %d cont[%d] (time, outroT, choice t, miniTime)" % [k, i], _RG_EPS)
		if d != "":
			return d
	return ""


func _rg_deep(got: Variant, want: Variant, msg: String) -> void:
	var d: String = _rg_diff(got, want, msg)
	if d != "":
		failures.append("%s: %s" % [current, d])


## `got` against `want` (a decoded fixture value): numbers within `eps` (exactly when 0, by their bits), the rest
## equal, arrays and dictionaries walked (keys in the same order). The first difference ("" when none).
static func _rg_diff(got: Variant, want: Variant, at: String, eps: float = 0.0) -> String:
	if want is float or want is int:
		if not (got is float or got is int):
			return "%s: expected the number %s, got %s" % [at, str(want), str(got)]
		var a: float = float(got)
		var b: float = float(want)
		var same: bool = (is_nan(a) and is_nan(b)) or (JsNumber.raw(a) == JsNumber.raw(b) if eps == 0.0 else absf(a - b) <= eps or a == b)
		return "" if same else "%s: expected %s (%s), got %s (%s)" % [at, String.num(b, 17), JsNumber.bits(b), String.num(a, 17),
			JsNumber.bits(a)]
	if want is Array:
		if not (got is Array) or (got as Array).size() != (want as Array).size():
			return "%s: expected %s, got %s" % [at, str(want), str(got)]
		for k: int in (want as Array).size():
			var d: String = _rg_diff(got[k], want[k], "%s[%d]" % [at, k], eps)
			if d != "":
				return d
		return ""
	if want is Dictionary:
		if not (got is Dictionary) or (got as Dictionary).keys() != (want as Dictionary).keys():
			return "%s: expected the keys %s, got %s" % [at, str((want as Dictionary).keys()),
				str((got as Dictionary).keys()) if got is Dictionary else str(got)]
		for key: Variant in want:
			var d: String = _rg_diff(got[key], want[key], "%s.%s" % [at, key], eps)
			if d != "":
				return d
		return ""
	if typeof(got) != typeof(want) or got != want:
		return "%s: expected %s, got %s" % [at, str(want), str(got)]
	return ""


# --- Godot-only: the edges the fixtures miss (found by the mutation checks) --------------------------------------------

## An Autopilot whose noise is given (`offsets`, in turn: 0 once they run out), the sigmas it is asked for and the
## game's clock at each press written down.
class FixedPilot extends Autopilot:
	var offsets: Array[float] = []
	var sigmas: Array[float] = []
	## The game's clock at each press, and the pilot call (1 = the first) it came in.
	var pressed_at: Array[float] = []
	var pressed_in: Array[int] = []
	var calls: int = 0
	var game: RhythmGame = null

	func _init(skill: float) -> void:
		super(Autopilot.PilotPolicy.new("first", skill, "knight", 1.0))

	func gauss(sigma: float) -> float:
		sigmas.append(sigma)
		return offsets.pop_front() if not offsets.is_empty() else 0.0

	func press(ctx: StoryScene, action: String) -> void:
		pressed_at.append(game.time)
		pressed_in.append(calls)
		super.press(ctx, action)


## A game played to its end by a FixedPilot (pilot, clock, update: the TS test's `step`).
func _fixed_play(game: Game, p: FixedPilot, plan: Variant = null) -> RhythmGame:
	var ctx: StoryScene = _rg_scene(game)
	var g: RhythmGame = RhythmGame.new(RhythmGame.PARADE_RHYTHM)
	p.game = g
	g.layout(216, 400)
	g.start(ctx)
	if plan != null:
		g._plan = plan
	var r: String = "running"
	while r == "running":
		p.calls += 1
		r = _rg_step(g, ctx, p)
	_rg_free_scene(ctx)
	return g


func test_the_autopilot_plans_one_press_a_beat_with_its_skill_s_noise_and_makes_one_a_step_in_beat_order() -> void:
	var game: Game = _rg_begin()
	var p: FixedPilot = FixedPilot.new(0.25)
	# Beats 0 and 1 both due at once (long before the game starts), beat 2 later than beat 3: in beat order, one a step.
	p.offsets = [-5.0, -5.0, 1.0, 0.0]
	var g: RhythmGame = _fixed_play(game, p)
	var sigma: float = Config.STORY.PILOT.RHYTHM_SIGMA + (1 - 0.25) * Config.STORY.PILOT.RHYTHM_SIGMA_UNSKILLED
	check_eq(p.sigmas.size(), 12, "one draw a beat, once")
	for s: float in p.sigmas:
		check_bits(s, sigma, "the sigma")
	check_eq(p.pressed_in.size(), 12, "a press a beat")
	check_eq(p.pressed_in.slice(0, 2), [1, 2], "the two due at once: one a step")
	var cfg: RhythmRules.RhythmConfig = g._cfg
	# Beat 3 (its own time) before beat 2 (1 s late): each as its clock comes.
	check(p.pressed_at[2] >= RhythmRules.beat_at(cfg, 3) and p.pressed_at[2] < RhythmRules.beat_at(cfg, 3) + DT, "beat 3 first")
	check(p.pressed_at[3] >= RhythmRules.beat_at(cfg, 2) + 1.0 and p.pressed_at[3] < RhythmRules.beat_at(cfg, 2) + 1.0 + DT,
		"then beat 2")
	g = null
	_rg_end(game)


func test_the_autopilot_presses_at_the_step_whose_clock_reaches_its_plan_exactly() -> void:
	var game: Game = _rg_begin()
	# The clock at the 11th pilot call: the state's time after ten steps, summed as the rules sum it.
	var t: float = -Config.STORY.RHYTHM.START_DELAY
	for k: int in 10:
		t += DT
	var plan: Array = [RhythmGame.PlanPress.new(t, false)]
	var p: FixedPilot = FixedPilot.new(0.7)
	var g: RhythmGame = _fixed_play(game, p, plan)
	check_eq(p.sigmas.size(), 0, "a plan made already: no draw")
	check_eq(p.pressed_in, [11], "pressed when the clock is the plan's time")
	check_bits(p.pressed_at[0], t, "at that time")
	g = null
	_rg_end(game)


func test_started_again_it_drops_the_voices_it_held() -> void:
	var game: Game = _rg_begin()
	var ctx: StoryScene = _rg_scene(game, "knight", true)
	var audio: RgSoundLog = game.audio
	var g: RhythmGame = RhythmGame.new(RhythmGame.PARADE_RHYTHM)
	g.layout(216, 400)
	g.start(ctx)
	# To beat 1: the drone and the chant held.
	_rg_step_to(g, ctx, RhythmRules.beat_at(g._cfg, 1))
	check_eq(g._voices.keys(), ["drone", "chant"], "held")
	g.start(ctx)
	# The clock back at the count-in's start with the state (start() sets both).
	check_bits(g.time, -Config.STORY.RHYTHM.START_DELAY, "the game's clock")
	check_bits(g._s.time, -Config.STORY.RHYTHM.START_DELAY, "the state's clock")
	audio.entries.clear()
	g.end(null)
	check_eq(audio.entries, [], "nothing held any more")
	check_eq(g._voices.size(), 0)
	g = null
	_rg_free_scene(ctx)
	ctx = null
	_rg_end(game)


## The TS's update() reads both queues before it steps the rules (`finger || key`): a finger and a key in one step are
## one press, and neither is left for a later step (a press left queued would come back as one too many).
func test_a_finger_and_a_key_in_one_step_are_one_press_and_neither_queue_keeps_it() -> void:
	var game: Game = _rg_begin()
	var ctx: StoryScene = _rg_scene(game)
	var input: SvInput = game.input
	var g: RhythmGame = RhythmGame.new(RhythmGame.PARADE_RHYTHM)
	g.layout(216, 400)
	g.start(ctx)
	_rg_step_to(g, ctx, 0)
	input.push_press(108, 200)
	input.trigger("confirm")
	_rg_step(g, ctx)
	check_eq(g._s.hits, 1.0)
	check_eq(input.consume_presses().size(), 0, "no finger left queued")
	check_eq(input.consume("confirm"), false, "no key left queued")
	# A finger alone in a later step: its own press (here one too many for beat 0, past its bounce).
	_rg_step_to(g, ctx, Config.STORY.RHYTHM.BOUNCE + 0.05)
	input.push_press(108, 200)
	input.trigger("up")
	_rg_step(g, ctx)
	check_eq(input.consume_presses().size(), 0, "no finger left queued")
	check_eq(g._feedback_text, RhythmGame.RHYTHM_EXTRA)
	g = null
	_rg_free_scene(ctx)
	ctx = null
	_rg_end(game)


## The TS's update() takes the music's `from` from the state's clock before the rules step it (`s.time / interval`, then
## stepRhythm): a note on beat 0 is due in the step that leaves a clock a hair under 0, even one so close that the
## step's sum rounds to DT (the clock after the step less DT would be 0, and beat 0 would never be due).
func test_the_music_is_due_by_the_clock_before_the_step_however_near_its_beat() -> void:
	var game: Game = _rg_begin()
	var ctx: StoryScene = _rg_scene(game, "knight", true)
	var audio: RgSoundLog = game.audio
	var g: RhythmGame = RhythmGame.new(RhythmGame.PARADE_RHYTHM)
	g.layout(216, 400)
	g.start(ctx)
	_rg_step_to(g, ctx, 0)
	# Under half an ulp of DT below 0: -1e-18 + DT is DT exactly.
	var hair: float = -1.0e-18
	check_bits(hair + DT, DT, "the sum rounds to DT")
	g._s.time = hair
	g.time = hair
	audio.played.clear()
	_rg_step(g, ctx)
	var at_zero: Array[String] = []
	for n: BeatScore.ScoreNote in BeatScore.VENI_CREATOR:
		if n.at == 0.0:
			at_zero.append(BeatSounds.BEAT_VOICE_SOUND[n.voice])
	check(not at_zero.is_empty(), "notes on beat 0")
	for sound: String in at_zero:
		check(audio.played.has(sound), "%s on beat 0: %s" % [sound, str(audio.played)])
	g = null
	_rg_free_scene(ctx)
	ctx = null
	_rg_end(game)
