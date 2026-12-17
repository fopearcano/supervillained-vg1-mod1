## Port of src/systems/story/rhythm.ts
## The beat games (4.1 Veni Creator, 4.3 into the harbour of Zara), pure. A count-in of clicks,
## then a beat every 60 / BPM s: a press within the window of a beat strikes it, a beat that goes
## by unpressed is missed. One press a beat: a press belongs to the beat it is nearest, and that
## beat's first press decides it, struck in its window or lost before it (TOO EARLY). A press
## after a beat gone by unpressed is TOO LATE and costs nothing more, so a late player pays once.
## Any other press for a beat already pressed is one too many and loses the next beat (ONE PRESS
## A BEAT), save a bounce (within BOUNCE s of the beat's first press) and a correction (in the
## window of a beat lost to an early press), so tapping faster than the beat loses beats instead
## of striking them. Won with NEED beats struck, judged END_HOLD s after the last beat.
## The game glue and the view: story/minigames/rhythm.gd, ui/minigames/rhythm_view.gd.
##
## Godot: the TS interfaces RhythmConfig, RhythmState and the type RhythmEvent are the inner classes `RhythmConfig`,
## `RhythmState`, `RhythmEvent`; a RhythmLevel (the TS interface the levels' options meet: `beats`, `bpm`, `need`) is
## any Dictionary with those keys (the game's RhythmOptions) where rhythm_config reads it, and the functions that take a
## RhythmLevel in the TS (beat_interval, beat_at, rhythm_won) take the RhythmConfig every caller hands them. RhythmTuning
## is a Dictionary with STORY.RHYTHM's keys (WINDOW, START_DELAY, COUNT_IN, END_HOLD, BOUNCE): `tuned()` (Godot-only)
## gives Config.STORY.RHYTHM's. BeatMark ('hit' | 'miss') and the events' kinds are Strings with the TS text; a mark or
## a first press still to come is null. Every number is a float (the beats, counts and the beat of an event too); the
## beats are a whole count (the levels' 12): `Array.from({ length: beats })` is `_length(beats)` (ToLength), and the
## loops over the beats walk the marks, which is the TS's `k < beats` for any count (past the marks the TS reads
## undefined, which is never null: nothing happens there either).
class_name RhythmRules
extends RefCounted


## A game's own numbers (level data: STORY.PARADE, STORY.ROWING) and the numbers a game is played with (rhythm_config:
## the level, STORY.RHYTHM and OPTIONS > DIFFICULTY). (The TS interfaces RhythmLevel and RhythmConfig.)
class RhythmConfig:
	extends RefCounted
	var beats: float
	var bpm: float
	var need: float
	## Either side of a beat (s).
	var window: float
	## From the start to beat 0 (s).
	var start_delay: float
	## Clicks on the beats before beat 0.
	var count_in: float
	## The game ends this long after the last beat (s).
	var end_hold: float
	## A second press this soon after a beat's first press is the same press (a bounce, s).
	var bounce: float

	func _init(p_beats: float, p_bpm: float, p_need: float, p_window: float, p_start_delay: float, p_count_in: float,
			p_end_hold: float, p_bounce: float) -> void:
		beats = p_beats
		bpm = p_bpm
		need = p_need
		window = p_window
		start_delay = p_start_delay
		count_in = p_count_in
		end_hold = p_end_hold
		bounce = p_bounce


## The tuned numbers STORY.RHYTHM holds (the TS interface RhythmTuning), as a fresh Dictionary with String keys
## (Godot-only: the TS passes STORY.RHYTHM itself).
static func tuned() -> Dictionary:
	var out: Dictionary = {}
	var map: Dictionary = (Config.STORY.RHYTHM as GDScript).get_script_constant_map()
	for k: Variant in map:
		out[String(k)] = map[k]
	return out


## A level played with the tuned numbers: its window times a difficulty's RHYTHM_WINDOW, its tempo
## times RHYTHM_TEMPO (1 when unset: the level's own BPM).
static func rhythm_config(level: Dictionary, tuning: Dictionary, window_factor: float, tempo_factor: float = 1.0) -> RhythmConfig:
	return RhythmConfig.new(
		float(level["beats"]),
		float(level["bpm"]) * tempo_factor,
		float(level["need"]),
		float(tuning["WINDOW"]) * window_factor,
		float(tuning["START_DELAY"]),
		float(tuning["COUNT_IN"]),
		float(tuning["END_HOLD"]),
		float(tuning["BOUNCE"]),
	)


## Seconds from one beat to the next.
static func beat_interval(cfg: RhythmConfig) -> float:
	return 60.0 / cfg.bpm


## When beat `k` falls (s from beat 0; the count-in's beats are negative).
static func beat_at(cfg: RhythmConfig, k: float) -> float:
	return k * beat_interval(cfg)


# BeatMark is 'hit' | 'miss': a String.

## Ties broken alike however the time was summed (s, or beats for the midpoint): the parade's
## half beat is 25 frames and BOUNCE 6, so a press can land exactly on either, where the sum of
## the steps' float errors would otherwise decide. A press exactly half way belongs to the earlier
## beat; one exactly BOUNCE s after a beat's first press is a bounce.
const _TIE: float = 1e-6


class RhythmState:
	extends RefCounted
	## Seconds from beat 0: negative before it (the first cue coming, the count-in).
	var time: float
	var hits: float
	## Each beat's mark once judged ("hit" or "miss"), null while it is still to come.
	var marks: Array
	## When each beat struck was struck (s), in order (the view raises a banner for each).
	var hit_at: Array[float] = []
	## When each beat's first press came (s), null while it has had none.
	var first_at: Array
	## The last beat clicked (the count-in's are negative).
	var clicked: float
	var ended: bool


## `Array.from({ length })`'s ToLength of a count: whole, at least 0.
static func _length(x: float) -> int:
	if not (x > 0.0):
		return 0
	return int(floorf(x))


static func new_rhythm(cfg: RhythmConfig) -> RhythmState:
	var s: RhythmState = RhythmState.new()
	s.time = -cfg.start_delay
	s.hits = 0.0
	var marks: Array = []
	marks.resize(_length(cfg.beats))
	s.marks = marks
	s.hit_at = []
	var first_at: Array = []
	first_at.resize(_length(cfg.beats))
	s.first_at = first_at
	s.clicked = -cfg.count_in - 1.0
	s.ended = false
	return s


## What a step did: `click` a beat (or a count-in beat) sounds; `hit` a beat struck; `miss` a beat
## gone by unpressed; `early` a beat's first press, before its window, which loses it; `late` a
## press after the window of a beat already judged that costs nothing (the first after a beat gone
## by unpressed, or past the last beat struck); `extra` a press one too many for its beat, which
## loses the next (`beat` is the beat lost).
class RhythmEvent:
	extends RefCounted
	## 'click' | 'hit' | 'miss' | 'early' | 'late' | 'extra'
	var kind: String
	var beat: float

	func _init(p_kind: String, p_beat: float) -> void:
		kind = p_kind
		beat = p_beat


static func _mark(s: RhythmState, k: int, m: String) -> void:
	s.marks[k] = m
	if m == "hit":
		s.hits += 1.0
		s.hit_at.push_back(s.time)


## One step of `dt` s, with a press in it or not. The beats gone by are judged before the press,
## so the press meets its beat (the nearest) as it now stands. Its first press: struck within the
## window, lost before it (TOO EARLY), TOO LATE and free after a beat gone by unpressed. A further
## press: free as a bounce or a correction, otherwise one too many, losing the next beat if that is
## still to come (TOO LATE and free past the last beat).
static func step_rhythm(s: RhythmState, cfg: RhythmConfig, pressed: bool, dt: float) -> Array[RhythmEvent]:
	var out: Array[RhythmEvent] = []
	if s.ended:
		return out
	s.time += dt
	var interval: float = beat_interval(cfg)
	# The metronome: the count-in, then every beat.
	var now: float = floorf(s.time / interval)
	if now > s.clicked and now >= -cfg.count_in and now < cfg.beats:
		s.clicked = now
		out.push_back(RhythmEvent.new("click", now))
	# The beats gone by unpressed.
	for k: int in s.marks.size():
		if s.marks[k] == null and s.time - beat_at(cfg, k) > cfg.window:
			_mark(s, k, "miss")
			out.push_back(RhythmEvent.new("miss", k))
	if pressed:
		# The press belongs to the beat it is nearest; before beat 0 (the count-in) or after the last
		# beat's half, to none.
		# (Math.round(...) || 0: not -0, a press just before beat 0; nor NaN.)
		var near: float = JsMath.round(s.time / interval - _TIE)
		if near == 0.0 or is_nan(near):
			near = 0.0
		if near >= 0.0 and near < cfg.beats:
			_press_beat(s, cfg, near, out)
	if s.time > beat_at(cfg, cfg.beats - 1.0) + cfg.end_hold:
		s.ended = true
	return out


## A press for beat `near` (step_rhythm).
static func _press_beat(s: RhythmState, cfg: RhythmConfig, near: float, out: Array[RhythmEvent]) -> void:
	var at: int = int(near)
	var off: float = s.time - beat_at(cfg, near)
	var first: Variant = s.first_at[at]
	if first == null:
		s.first_at[at] = s.time
		if s.marks[at] == null:
			var struck: bool = absf(off) <= cfg.window
			_mark(s, at, "hit" if struck else "miss")
			out.push_back(RhythmEvent.new("hit" if struck else "early", near))
		elif off > cfg.window:
			out.push_back(RhythmEvent.new("late", near))
		# (In the window of a beat already lost to one press too many: nothing more.)
		return
	# A bounce of the first press, or a correction (a press in the window of a beat its first press
	# lost by coming too early): the same press, free and silent.
	if s.time - float(first) <= cfg.bounce + _TIE:
		return
	var lost_early: bool = s.marks[at] == "miss" and float(first) - beat_at(cfg, near) < -cfg.window
	if lost_early and absf(off) <= cfg.window:
		return
	# One too many for its beat: it loses the next, if that is still to come.
	var next: float = near + 1.0
	if next < cfg.beats and s.marks[at + 1] == null:
		_mark(s, at + 1, "miss")
		out.push_back(RhythmEvent.new("extra", next))
	elif off > cfg.window:
		out.push_back(RhythmEvent.new("late", near))


## Enough beats struck.
static func rhythm_won(s: RhythmState, cfg: RhythmConfig) -> bool:
	return s.hits >= cfg.need
