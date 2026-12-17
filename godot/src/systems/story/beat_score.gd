## Port of src/systems/story/beatScore.ts
## The beat games' accompaniment (4.1 the parade, 4.3 the rowing), pure: the notes each game plays
## over its own beats, measured in beats from beat 0 (the first beat to strike; the count-in's are
## negative), so it follows the game's tempo at every difficulty. RhythmGame plays a note in the
## step its beat position reaches it, the same step as the click of its beat (story/minigames/
## rhythm.gd); the sounds are core/audio/beat_sounds.gd. Level data, with no random numbers.
##
## Godot: the TS type BeatVoice ('chant' | 'drone' | 'drum' | 'call') is a String; the interface ScoreNote is the inner
## class `ScoreNote`; the type BeatScore (readonly ScoreNote[], a game's notes in the order they sound) is an
## `Array[BeatScore.ScoreNote]`; the private `sorted` and `chant` are `_sorted` and `_chant`.
class_name BeatScore
extends RefCounted


## A note of a score (the TS interface ScoreNote).
class ScoreNote:
	extends RefCounted
	## Its beat position: 0 is the first beat to strike, the count-in is negative.
	var at: float
	## Who plays it: the plainchant voice and its drone (4.1), the galley drum and the horn (4.3).
	var voice: String
	## Semitones from the voice's own note (the chant's G: the mode's final).
	var pitch: float
	var volume: float

	func _init(p_at: float, p_voice: String, p_pitch: float, p_volume: float) -> void:
		at = p_at
		voice = p_voice
		pitch = p_pitch
		volume = p_volume


## The notes from just after beat position `prev` up to `now` (prev < at <= now), in score order.
static func notes_due(score: Array[ScoreNote], prev: float, now: float) -> Array[ScoreNote]:
	var out: Array[ScoreNote] = []
	for n: ScoreNote in score:
		if n.at > prev and n.at <= now:
			out.push_back(n)
	return out


## The playback rate that moves a sound by `semitones`.
static func pitch_rate(semitones: float) -> float:
	return JsMath.pow(2.0, semitones / 12.0)


## Sorted by beat position (a stable sort: notes on the same beat keep their order).
static func _sorted(notes: Array[ScoreNote]) -> Array[ScoreNote]:
	StableSort.sort(notes, func(a: ScoreNote, b: ScoreNote) -> float: return a.at - b.at)
	return notes


## A sung note: full on the beat (the strong syllable), a little softer between.
static func _chant(at: float, pitch: float) -> ScoreNote:
	# (Number.isInteger(at): finite and whole.)
	return ScoreNote.new(at, "chant", pitch, 1.0 if is_finite(at) and floorf(at) == at else 0.8)


## 4.1, Veni Creator: the hymn's plainchant (mode 8, the final G; GregoBase chant 2923, the Liber
## Usualis, 1961, p. 885), lines 1, 2 and 4 of the first strophe, sung without words over a G and D
## drone every four beats. Measured to the game's twelve beats (ADAPTATION: plainchant has no
## beat): the strong syllables on the beats, the others on the half beats, a neume's notes split
## into quarters (and sixths), so the hymn ends on its final on the last beat. Pitches in
## semitones from G: F -2, A 2, B 4, C 5, D 7, E 9.
##   VE-NI CRE-A-TOR SPI-RI-TUS / MEN-TES TU-O-RUM VI-SI-TA / QUAE TU CRE-A-STI PEC-TO-RA
static var VENI_CREATOR: Array[ScoreNote] = BeatScore._veni_creator()


static func _veni_creator() -> Array[ScoreNote]:
	var notes: Array[ScoreNote] = [
		# VE-NI CRE-A-TOR SPI-RI-TUS: G A G-F G A-G C D C.
		_chant(-0.5, 0.0),
		_chant(0.0, 2.0),
		_chant(0.5, 0.0),
		_chant(0.75, -2.0),
		_chant(1.0, 0.0),
		_chant(1.5, 2.0),
		_chant(1.75, 0.0),
		_chant(2.0, 5.0),
		_chant(2.5, 7.0),
		_chant(3.0, 5.0),
		# MEN-TES TU-O-RUM VI-SI-TA: C G A C D-C D E D.
		_chant(3.5, 5.0),
		_chant(4.0, 0.0),
		_chant(4.5, 2.0),
		_chant(5.0, 5.0),
		_chant(5.5, 7.0),
		_chant(5.75, 5.0),
		_chant(6.0, 7.0),
		_chant(6.5, 9.0),
		_chant(7.0, 7.0),
		# QUAE TU CRE-A-STI PEC-TO-RA: B-C A G-F A A-B-A G F G.
		_chant(7.5, 4.0),
		_chant(7.75, 5.0),
		_chant(8.0, 2.0),
		_chant(8.5, 0.0),
		_chant(8.75, -2.0),
		_chant(9.0, 2.0),
		_chant(9.5, 2.0),
		_chant(9.0 + 2.0 / 3.0, 4.0),
		_chant(9.0 + 5.0 / 6.0, 2.0),
		_chant(10.0, 0.0),
		_chant(10.5, -2.0),
		_chant(11.0, 0.0),
	]
	# The drone, on the count-in's first click and every four beats.
	for at: float in [-2.0, 2.0, 6.0, 10.0]:
		notes.push_back(ScoreNote.new(at, "drone", 0.0, 1.0))
	return _sorted(notes)


## 4.3, into the harbour: a horn calls the stroke on the count-in (its note, then a fifth down)
## over two soft drum strokes, then the galley drum keeps every beat, heavier on the first of each
## four.
static var ROWING_CALL: Array[ScoreNote] = BeatScore._rowing_call()


static func _rowing_call() -> Array[ScoreNote]:
	var notes: Array[ScoreNote] = [
		ScoreNote.new(-2.0, "call", 0.0, 1.0),
		ScoreNote.new(-1.0, "call", -7.0, 1.0),
		ScoreNote.new(-2.0, "drum", 0.0, 0.6),
		ScoreNote.new(-1.0, "drum", 0.0, 0.6),
	]
	for k: int in 12:
		notes.push_back(ScoreNote.new(k, "drum", 0.0, 1.0 if k % 4 == 0 else 0.75))
	return _sorted(notes)
