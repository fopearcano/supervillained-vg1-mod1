## Port of src/systems/story/funkLoop.ts
## The One-Dog Band's funk loop (pure, tested): two bars of sixteenth notes played by the six
## instruments, the Professor's radiator keeping time on every beat. Each part has its own places
## in the bar, so each is heard. Dropping a part out or bringing it back waits for the next beat.
## The Book (ui/story/band/) schedules what `due` returns on the audio clock.
##
## Godot: the TS type LoopPart (a BandId or 'radiator') is a String; the interfaces LoopNote and DueNote are the inner
## classes `LoopNote` (`rate`, `volume` null where the TS leaves them out) and `DueNote` (a LoopNote with `time` and
## `index`); the private Sets `on`, `asked` are Dictionaries (insertion order, as a Set's); `stepSeconds`, `byStep`,
## `fromBpm`, `applyAsked`, `isOn`, `isAsked`, `beatAt` are `step_seconds`, `_by_step`, `from_bpm`, `_apply_asked`,
## `is_on`, `is_asked`, `beat_at`; `next` is `_next`. The sixteenths (`steps`, a note's `step`, `index`, `next`) are
## counts: ints (STORY.BAND.STEPS is read as `int(...)` by the caller).
class_name FunkLoop
extends RefCounted

## A note of the pattern (the TS interface LoopNote).
class LoopNote:
	extends RefCounted
	var part: String
	## The sixteenth in the two bars (0-31).
	var step: int
	## Playback rate (pitch); 1 when not given (null: the TS's absent).
	var rate: Variant
	var volume: Variant

	func _init(p_part: String, p_step: int, p_rate: Variant = null, p_volume: Variant = null) -> void:
		part = p_part
		step = p_step
		rate = p_rate
		volume = p_volume


## A note to play: the pattern's note at its time (seconds from the loop's start). (The TS's `{ ...n, time, index }`.)
class DueNote:
	extends LoopNote
	var time: float
	## Its sixteenth from the start, counting every bar (step is this in the two bars).
	var index: int

	func _init(n: LoopNote, p_time: float, p_index: int) -> void:
		super(n.part, n.step, n.rate, n.volume)
		time = p_time
		index = p_index


## The parts, as the Book lists them: the drummer first.
static var LOOP_PARTS: Array[String] = FunkLoop._loop_parts()


static func _loop_parts() -> Array[String]:
	var out: Array[String] = ["radiator"]
	out.append_array(CampaignBand.BAND_IDS)
	return out


## The groove (two bars, sixteenths, 4 to a beat). The radiator knocks every beat, a shade lower and
## softer on the off ones and once more, quietly, before the top (it is a little uneven); the bucket
## is the kick, the pot the backbeat, the rings the offbeat shaker, the chalk scratches after the one,
## the pulley squeaks into the second bar, and the trumpet answers the bucket's last BWOOF.
static var FUNK_PATTERN: Array[LoopNote] = FunkLoop._funk_pattern()


static func _funk_pattern() -> Array[LoopNote]:
	var out: Array[LoopNote] = []
	for step: int in [0, 8, 16, 24]:
		out.append(LoopNote.new("radiator", step))
	for step: int in [4, 12, 20, 28]:
		out.append(LoopNote.new("radiator", step, 0.95, 0.8))
	out.append(LoopNote.new("radiator", 31, 1.05, 0.4))
	for step: int in [0, 10, 16, 24]:
		out.append(LoopNote.new("echo-bucket", step))
	for step: int in [4, 12, 20, 28]:
		out.append(LoopNote.new("campaign-pot", step, null, 0.8))
	for step: int in [6, 14, 22, 30]:
		out.append(LoopNote.new("mail-rings", step, null, 0.9))
	for step: int in [2, 18]:
		out.append(LoopNote.new("last-chalk", step))
	out.append(LoopNote.new("squeak-pulley", 15, null, 0.8))
	out.append(LoopNote.new("silver-trumpet", 27))
	return out


## Sixteenths in a beat.
const STEPS_PER_BEAT: int = 4

var _on: Dictionary = {}
var _asked: Dictionary = {}
## The next sixteenth (from the start) not yet handed out by `due`.
var _next: int = 0
## The pattern's notes by their sixteenth (Arrays of LoopNotes).
var _by_step: Array = []
## One sixteenth, in seconds.
var step_seconds: float
## Sixteenths in the loop (two bars: 32).
var steps: int


## `pattern` null: FUNK_PATTERN (the TS's default parameter).
func _init(p_step_seconds: float, p_steps: int, pattern: Variant = null) -> void:
	for p: String in LOOP_PARTS:
		_on[p] = true
	step_seconds = p_step_seconds
	steps = p_steps
	var notes: Array = FUNK_PATTERN if pattern == null else pattern
	_by_step = []
	for _k: int in steps:
		_by_step.append([])
	for n: LoopNote in notes:
		(_by_step[n.step % steps] as Array).push_back(n)


## From BPM: a beat is four sixteenths.
static func from_bpm(bpm: float, p_steps: int, pattern: Variant = null) -> FunkLoop:
	return FunkLoop.new(60 / bpm / STEPS_PER_BEAT, p_steps, pattern)


## The loop's length (s).
var length: float:
	get:
		return step_seconds * steps


## The notes from where the last call stopped up to (not including) `until` (seconds from the
## start), in time order. A toggle asked for applies at the first beat handed out after it.
func due(until: float) -> Array[DueNote]:
	var out: Array[DueNote] = []
	while _next * step_seconds < until:
		var index: int = _next
		_next += 1
		var step: int = index % steps
		if step % STEPS_PER_BEAT == 0:
			_apply_asked()
		for n: LoopNote in (_by_step[step] as Array):
			if _on.has(n.part):
				out.push_back(DueNote.new(n, index * step_seconds, index))
	return out


func _apply_asked() -> void:
	for p: String in _asked:
		if _on.has(p):
			_on.erase(p)
		else:
			_on[p] = true
	_asked.clear()


## Drops a part out, or brings it back, on the next beat; asked twice before it, nothing changes.
func toggle(part: String) -> void:
	if _asked.has(part):
		_asked.erase(part)
	else:
		_asked[part] = true


## Playing now (as scheduled).
func is_on(part: String) -> bool:
	return _on.has(part)


## Waiting for the next beat to change.
func is_asked(part: String) -> bool:
	return _asked.has(part)


## The beat (counting from 0) at `t` seconds from the start.
func beat_at(t: float) -> float:
	return floorf(t / (step_seconds * STEPS_PER_BEAT))
