extends TestCase
## Port of tests/synth.test.ts (Synth, Patches, MedievalMusic: godot/src/core/audio/), each it() as a test_* method,
## plus the fixtures of scripts/godot/dump/audio.dump.ts (the TS's own renders in Chromium):
## - `audio/note_freq`: note_freq over every name it takes (within check_near: a pow) and the junk it refuses (an error
##   logged, NaN: the TS throws `bad note <name>`);
## - `audio/durations`: sound_duration (exactly) and the length render_sound gives, for every synthesized sound;
## - `audio/sounds`, `audio/beat_sounds`, `audio/band_sounds`: every synthesized sound rendered at 22,050 Hz, compared
##   sample by sample within 1e-6 (float32 renders; the platform's pow, sin and tanh may differ by an ulp);
## - `audio/medieval`: render_medieval_music(8000) within 1e-6;
## - `audio/bucket_bark`: BandSounds.first_woof and bucket_bark over made-up barks (arithmetic only: exactly).

const RATE: float = 22050.0

## The mismatches of a fixture table, counted: the first is reported, not one failure per sample.
var _misses: int = 0
var _first_miss: String = ""


func _miss(what: String) -> void:
	if _misses == 0:
		_first_miss = what
	_misses += 1


func _report(table: String) -> void:
	if _misses > 0:
		failures.append("%s: %s: %d mismatches, the first: %s" % [current, table, _misses, _first_miss])
	_misses = 0
	_first_miss = ""


## A float32 fixture (<area>/<name>.bin, written by audio.dump.ts's binary32).
static func _f32(name: String) -> PackedFloat32Array:
	var path: String = Fixtures.ROOT + name + ".bin"
	if not FileAccess.file_exists(path):
		push_error("no %s (a committed golden: restore it from git)" % path)
		return PackedFloat32Array()
	return FileAccess.get_file_as_bytes(path).to_float32_array()


## Compares `got` with `want[from, from + n)` within 1e-6; returns the largest difference.
func _compare(name: String, got: PackedFloat32Array, want: PackedFloat32Array, from: int, n: int) -> float:
	if got.size() != n:
		_miss("%s: %d samples, the TS %d" % [name, got.size(), n])
		return INF
	var worst: float = 0.0
	for k: int in n:
		var diff: float = absf(got[k] - want[from + k])
		if not (diff <= 1e-6):
			_miss("%s[%d]: %s, the TS %s" % [name, k, String.num(got[k], 9), String.num(want[from + k], 9)])
		worst = maxf(worst, diff)
	return worst


## The sounds a render fixture holds: {name: Sound}.
func _check_renders(fixture: String, sounds: Dictionary) -> void:
	var layout: Dictionary = Fixtures.load("audio/" + fixture)
	var want: PackedFloat32Array = _f32("audio/" + fixture)
	check_eq(float(layout["rate"]), RATE, "rate")
	var names: Array = []
	var worst: float = 0.0
	for entry: Array in layout["sounds"]:
		var name: String = entry[0]
		names.append(name)
		if not sounds.has(name):
			_miss("%s: no such sound in the port" % name)
			continue
		var got: PackedFloat32Array = Synth.render_sound(sounds[name], RATE)
		worst = maxf(worst, _compare(name, got, want, int(entry[1]), int(entry[2])))
	_report(fixture)
	check_eq(names, sounds.keys(), "the port has the TS's sounds, in its order")
	print("     %s: %d sounds, largest difference %s" % [fixture, names.size(), String.num_scientific(worst)])


## The band's synthesized sounds, the bucket's stand-in named as its WAV is (bake_sounds.gd).
static func _band_synth() -> Dictionary:
	var out: Dictionary = {}
	for name: String in BandSounds.BAND_SOUNDS:
		var def: Variant = BandSounds.BAND_SOUNDS[name]
		if BandSounds.is_derived(def):
			out[name + "_fallback"] = (def as Dictionary)["fallback"]
		else:
			out[name] = def
	return out


# --- tests/synth.test.ts ----------------------------------------------------------------------------------------------

func test_converts_notes_to_frequencies() -> void:
	# toBeCloseTo(x, d): |a - x| < 10^-d / 2.
	check(absf(Synth.note_freq("A4") - 440.0) < 0.5e-6, "A4")
	check(absf(Synth.note_freq("A5") - 880.0) < 0.5e-6, "A5")
	check(absf(Synth.note_freq("C4") - 261.63) < 0.05, "C4")
	check(absf(Synth.note_freq("C#4") - 277.18) < 0.05, "C#4")
	expect_errors(1, func() -> void: Synth.note_freq("H2"), "H2 throws")


func test_renders_every_sound_effect_with_bounded_non_silent_samples() -> void:
	for name: String in Patches.SOUNDS:
		var sound: Variant = Patches.SOUNDS[name]
		var data: PackedFloat32Array = Synth.render_sound(sound, RATE)
		check_eq(data.size(), ceili(Synth.sound_duration(sound) * RATE) + 1, name)
		var peak: float = 0.0
		var finite: bool = true
		for v: float in data:
			finite = finite and is_finite(v)
			peak = maxf(peak, absf(v))
		check(finite, "%s: finite" % name)
		check(peak > 0.05, "%s: peak %s > 0.05" % [name, String.num(peak, 6)])
		check(peak <= 1.0, "%s: peak %s <= 1" % [name, String.num(peak, 6)])
		check(Synth.sound_duration(sound) < 2.5, "%s: shorter than 2.5 s" % name)


func test_is_deterministic() -> void:
	check_eq(Synth.render_sound(Patches.SOUNDS["jingle"], RATE), Synth.render_sound(Patches.SOUNDS["jingle"], RATE))


func test_renders_the_dream_music_loop() -> void:
	# 8 bars of 6 eighths at 104 bpm.
	var data: PackedFloat32Array = MedievalMusic.render_medieval_music(8000.0)
	check(absf(float(data.size()) / 8000.0 - (8.0 * 6.0 * 60.0) / 104.0 / 2.0) < 0.05, "length")
	var ok: bool = true
	for v: float in data:
		ok = ok and is_finite(v) and absf(v) <= 1.0
	check(ok, "every sample finite and within [-1, 1]")


# --- The TS's renders (audio.dump.ts) ---------------------------------------------------------------------------------

func test_note_freq_matches_the_ts() -> void:
	var cases: Array = Fixtures.load("audio/note_freq")
	for c: Array in cases:
		var note: String = c[0]
		if c[1] == null:
			# The TS throws `bad note <name>`: the same text logged (the runner's Logger keeps it).
			var before: int = logged_errors.size()
			var value: float = Synth.note_freq(note)
			var logged: Array[String] = logged_errors.slice(before)
			check_eq(logged.size(), 1, "%s is refused (%s)" % [note.c_escape(), String(c[2]).c_escape()])
			check(logged.size() == 1 and logged[0].contains(c[2]), "%s: the TS's message %s in %s" % [
				note.c_escape(), String(c[2]).c_escape(), str(logged).c_escape()])
			logged_errors.resize(before)
			check(is_nan(value), "%s gives NaN" % note.c_escape())
		else:
			check_near(Synth.note_freq(note), c[1], note)


func test_durations_and_lengths_match_the_ts() -> void:
	var all: Dictionary = {}
	all.merge(Patches.SOUNDS)
	all.merge(BeatSounds.BEAT_SOUNDS)
	all.merge(_band_synth())
	var names: Array = []
	for c: Array in Fixtures.load("audio/durations"):
		var name: String = c[0]
		names.append(name)
		check_bits(Synth.sound_duration(all[name]), c[1], name)
		check_eq(Synth.render_sound(all[name], RATE).size(), int(c[2]), name)
	check_eq(names, all.keys(), "every synthesized sound, in the TS's order")


func test_sound_effects_render_as_the_ts() -> void:
	_check_renders("sounds", Patches.SOUNDS)


func test_beat_sounds_render_as_the_ts() -> void:
	_check_renders("beat_sounds", BeatSounds.BEAT_SOUNDS)


func test_band_sounds_render_as_the_ts() -> void:
	_check_renders("band_sounds", _band_synth())


func test_medieval_music_renders_as_the_ts() -> void:
	var layout: Dictionary = Fixtures.load("audio/medieval")
	var want: PackedFloat32Array = _f32("audio/medieval")
	var got: PackedFloat32Array = MedievalMusic.render_medieval_music(float(layout["rate"]))
	var worst: float = _compare("medieval", got, want, 0, want.size())
	_report("medieval")
	print("     medieval: %d samples, largest difference %s" % [want.size(), String.num_scientific(worst)])


func test_bucket_bark_and_first_woof_match_the_ts() -> void:
	var layout: Dictionary = Fixtures.load("audio/bucket_bark")
	var all: PackedFloat32Array = _f32("audio/bucket_bark")
	var at: int = 0
	for c: Array in layout["cases"]:
		var rate: float = c[0]
		var n_in: int = int(c[1])
		var n_woof: int = int(c[2])
		var n_bark: int = int(c[3])
		var data: PackedFloat32Array = all.slice(at, at + n_in)
		at += n_in
		var woof: PackedFloat32Array = BandSounds.first_woof(data, rate)
		check_eq(woof, all.slice(at, at + n_woof), "first_woof at %d Hz, %d samples (exactly)" % [int(rate), n_in])
		at += n_woof
		var bark: PackedFloat32Array = BandSounds.bucket_bark(data, rate)
		check_eq(bark, all.slice(at, at + n_bark), "bucket_bark at %d Hz, %d samples (exactly)" % [int(rate), n_in])
		at += n_bark
	check_eq(at, all.size(), "the whole fixture read")
