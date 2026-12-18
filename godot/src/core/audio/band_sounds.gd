## Port of src/core/audio/bandSounds.ts
class_name BandSounds
extends RefCounted
## The One-Dog Band's sounds (docs/STORY.md, "The One-Dog Band"): the six instruments and the
## Professor's radiator. Original, short and rhythmically distinct, so each can be heard in the
## funk loop. StoryFlow hands them to the AudioEngine (`add_sounds`), so only a build with the story
## has them: the Green Zone test edition, which has no story, ships without this module.
##
## The bucket is Zampanò's own bark (godot/art/sounds/dog-bark.mp3, its first woof) made hollow and
## low once the file is decoded (`bucket_bark`); the others are synthesized (core/audio/synth.gd).
##
## Godot: everything here is rendered once by godot/tools/bake_sounds.gd into godot/art-baked/audio/<name>.wav: the
## synthesized ones with Synth, the bucket with `bucket_bark` over the bark decoded by ffmpeg (as the TS does over the
## browser's decode), and its stand-in as <name>_fallback.wav. The TS type BandId (systems/campaign/band.ts, phase 07)
## is a String here.
##
## A sound made from a recorded one once it is decoded (the TS interface DerivedSound): a Dictionary
## {from: a FileSoundName, make: Callable(data: PackedFloat32Array, rate: float) -> PackedFloat32Array,
## fallback: a Sound}; `fallback` plays until then. The TS type AddedSound is a Sound or a DerivedSound.


## Peak level of `data` over [from, from + n).
static func _peak_over(data: PackedFloat32Array, from: int, n: int) -> float:
	var p: float = 0.0
	var end: int = mini(data.size(), from + n)
	var k: int = from
	while k < end:
		p = maxf(p, absf(data[k]))
		k += 1
	return p


## The first woof of a recording of barks: from where it starts (a window back, for the attack)
## to the first quiet gap after it (40 ms under a tenth of its loudness). Pure.
static func first_woof(data: PackedFloat32Array, rate: float) -> PackedFloat32Array:
	var win: int = int(JsMath.max(1.0, JsMath.round(rate * 0.01)))
	var loud: float = _peak_over(data, 0, data.size())
	if loud <= 0.0:
		return data.slice(0, 0)
	var start: int = 0
	while start < data.size() and _peak_over(data, start, win) < loud * 0.12:
		start += win
	start = maxi(0, start - win)
	var end: int = start + win
	var quiet: int = 0
	while end < data.size() and quiet < 4:
		quiet = quiet + 1 if _peak_over(data, end, win) < loud * 0.1 else 0
		end += win
	return data.slice(start, mini(data.size(), end))


## His bark inside the bucket, a hollow, low BWOOF (pure): the first woof read slower (lower), two
## short combs for the bucket's metal walls, muffled, with a slap off its bottom; peak 0.9.
static func bucket_bark(data: PackedFloat32Array, rate: float) -> PackedFloat32Array:
	var woof: PackedFloat32Array = first_woof(data, rate)
	var pitch: float = 0.74
	var n: int = floori(float(woof.size()) / pitch)
	var x: PackedFloat32Array = PackedFloat32Array()
	x.resize(n + int(JsMath.round(rate * 0.22)))
	for k: int in n:
		var pos: float = float(k) * pitch
		var i: int = floori(pos)
		var f: float = pos - float(i)
		# (`woof[i + 1] ?? 0`: past the end reads undefined in the TS, so 0.)
		x[k] = woof[i] * (1.0 - f) + (woof[i + 1] if i + 1 < woof.size() else 0.0) * f
	var d1: int = int(JsMath.max(1.0, JsMath.round(rate * 0.0023)))
	var d2: int = int(JsMath.max(1.0, JsMath.round(rate * 0.0037)))
	var slap: int = int(JsMath.max(1.0, JsMath.round(rate * 0.055)))
	var c1: PackedFloat32Array = PackedFloat32Array()
	c1.resize(x.size())
	var c2: PackedFloat32Array = PackedFloat32Array()
	c2.resize(x.size())
	var y: PackedFloat32Array = PackedFloat32Array()
	y.resize(x.size())
	var lp: float = 0.0
	var peak: float = 0.0
	for k: int in x.size():
		c1[k] = x[k] + 0.55 * (c1[k - d1] if k >= d1 else 0.0)
		c2[k] = x[k] + 0.45 * (c2[k - d2] if k >= d2 else 0.0)
		lp += ((c1[k] + c2[k]) * 0.5 - lp) * 0.32
		y[k] = lp + 0.28 * (y[k - slap] if k >= slap else 0.0)
		peak = maxf(peak, absf(y[k]))
	var gain: float = 0.9 / peak if peak > 0.0 else 0.0
	var fade: float = JsMath.round(rate * 0.02)
	for k: int in y.size():
		y[k] = y[k] * gain * JsMath.min(1.0, float(y.size() - k) / fade)
	return y


static var BAND_SOUNDS: Dictionary = {
	## ECHO BUCKET: his bark in the bucket (1.1), BWOOF.
	"bandBucket": {
		"from": "bark",
		"make": bucket_bark,
		"fallback": [
			{"at": 0.0, "def": {"wave": "saw", "freq": 210.0, "freqEnd": 80.0, "attack": 0.008, "sustain": 0.09, "decay": 0.22, "volume": 0.5, "lowpass": 0.18, "punch": 0.5}},
			{"at": 0.0, "def": {"wave": "noise", "freq": 900.0, "freqEnd": 200.0, "attack": 0.004, "sustain": 0.05, "decay": 0.12, "volume": 0.2, "lowpass": 0.3}},
			{"at": 0.01, "def": {"wave": "triangle", "freq": 520.0, "freqEnd": 505.0, "attack": 0.002, "sustain": 0.02, "decay": 0.35, "volume": 0.16, "vibratoRate": 9.0, "vibratoDepth": 0.01}},
		],
	},
	## SQUEAKING PULLEY (3.1): a rising ee-YIK, and the rope's creak.
	"bandPulley": [
		{"at": 0.0, "def": {"wave": "square", "duty": 0.3, "freq": 820.0, "freqEnd": 1050.0, "attack": 0.005, "sustain": 0.06, "decay": 0.03, "volume": 0.18, "vibratoRate": 38.0, "vibratoDepth": 0.04, "lowpass": 0.5}},
		{"at": 0.1, "def": {"wave": "square", "duty": 0.22, "freq": 1300.0, "freqEnd": 2900.0, "attack": 0.003, "sustain": 0.09, "decay": 0.05, "volume": 0.24, "punch": 0.6, "vibratoRate": 55.0, "vibratoDepth": 0.05, "lowpass": 0.6}},
		{"at": 0.1, "def": {"wave": "noise", "freq": 5000.0, "attack": 0.001, "sustain": 0.015, "decay": 0.02, "volume": 0.08}},
	],
	## SILVER TRUMPET (4.1): one short, bright BAH! (B flat, scooped up into the note).
	"bandTrumpet": [
		{"at": 0.0, "def": {"wave": "saw", "freq": Synth.note_freq("A#4") * 0.94, "freqEnd": Synth.note_freq("A#4"), "attack": 0.012, "sustain": 0.16, "decay": 0.12, "volume": 0.32, "punch": 0.7, "vibratoRate": 6.0, "vibratoDepth": 0.008, "lowpass": 0.55}},
		{"at": 0.0, "def": {"wave": "square", "duty": 0.35, "freq": Synth.note_freq("A#5") * 0.94, "freqEnd": Synth.note_freq("A#5"), "attack": 0.015, "sustain": 0.14, "decay": 0.1, "volume": 0.12, "lowpass": 0.4}},
		{"at": 0.0, "def": {"wave": "noise", "freq": 2600.0, "attack": 0.002, "sustain": 0.02, "decay": 0.03, "volume": 0.06}},
	],
	## THE LAST PIECE OF CHALK (5.5): a dry, syncopated skritch-ka.
	"bandChalk": [
		{"at": 0.0, "def": {"wave": "noise", "freq": 7000.0, "freqEnd": 4000.0, "attack": 0.003, "sustain": 0.05, "decay": 0.03, "volume": 0.22, "crush": 2.0}},
		{"at": 0.055, "def": {"wave": "noise", "freq": 9000.0, "attack": 0.002, "sustain": 0.025, "decay": 0.02, "volume": 0.18}},
		{"at": 0.17, "def": {"wave": "noise", "freq": 2400.0, "attack": 0.001, "sustain": 0.012, "decay": 0.03, "volume": 0.26}},
		{"at": 0.17, "def": {"wave": "square", "duty": 0.5, "freq": 1600.0, "freqEnd": 900.0, "attack": 0.001, "sustain": 0.01, "decay": 0.025, "volume": 0.12}},
	],
	## THE COOK'S CAMPAIGN POT (7.3): a deep KLANG where the pestle hits the dent.
	"bandPot": [
		{"at": 0.0, "def": {"wave": "triangle", "freq": 131.0, "freqEnd": 126.0, "attack": 0.001, "sustain": 0.04, "decay": 0.7, "volume": 0.42}},
		{"at": 0.0, "def": {"wave": "square", "duty": 0.125, "freq": 347.0, "freqEnd": 340.0, "attack": 0.001, "sustain": 0.02, "decay": 0.45, "volume": 0.12, "lowpass": 0.35}},
		{"at": 0.0, "def": {"wave": "triangle", "freq": 571.0, "attack": 0.001, "sustain": 0.01, "decay": 0.5, "volume": 0.14, "vibratoRate": 7.0, "vibratoDepth": 0.006}},
		{"at": 0.0, "def": {"wave": "noise", "freq": 3200.0, "freqEnd": 900.0, "attack": 0.001, "sustain": 0.015, "decay": 0.05, "volume": 0.3}},
	],
	## ALEAUME'S MAIL RINGS (7.7): a quick chik-a-chik.
	"bandRings": [
		{"at": 0.0, "def": {"wave": "noise", "freq": 11000.0, "attack": 0.001, "sustain": 0.02, "decay": 0.035, "volume": 0.24}},
		{"at": 0.002, "def": {"wave": "triangle", "freq": 3900.0, "attack": 0.001, "sustain": 0.005, "decay": 0.05, "volume": 0.07}},
		{"at": 0.085, "def": {"wave": "noise", "freq": 9000.0, "attack": 0.001, "sustain": 0.01, "decay": 0.02, "volume": 0.13}},
		{"at": 0.15, "def": {"wave": "noise", "freq": 11000.0, "attack": 0.001, "sustain": 0.02, "decay": 0.04, "volume": 0.24}},
		{"at": 0.152, "def": {"wave": "triangle", "freq": 4300.0, "attack": 0.001, "sustain": 0.005, "decay": 0.06, "volume": 0.07}},
	],
	## The Professor's radiator (8.2): a knock, and the pipe knocking back a little late.
	"bandRadiator": [
		{"at": 0.0, "def": {"wave": "triangle", "freq": 180.0, "freqEnd": 120.0, "attack": 0.001, "sustain": 0.02, "decay": 0.16, "volume": 0.45}},
		{"at": 0.0, "def": {"wave": "noise", "freq": 2000.0, "freqEnd": 600.0, "attack": 0.001, "sustain": 0.01, "decay": 0.04, "volume": 0.3}},
		{"at": 0.002, "def": {"wave": "square", "duty": 0.25, "freq": 410.0, "freqEnd": 395.0, "attack": 0.001, "sustain": 0.01, "decay": 0.09, "volume": 0.1, "lowpass": 0.4}},
		{"at": 0.11, "def": {"wave": "triangle", "freq": 150.0, "freqEnd": 110.0, "attack": 0.001, "sustain": 0.01, "decay": 0.09, "volume": 0.16}},
	],
}

# The TS type BandSoundName is a key of BAND_SOUNDS: a String here.

## Each instrument's sound, and the radiator's.
const BAND_SOUND: Dictionary = {
	"echo-bucket": "bandBucket",
	"squeak-pulley": "bandPulley",
	"silver-trumpet": "bandTrumpet",
	"last-chalk": "bandChalk",
	"campaign-pot": "bandPot",
	"mail-rings": "bandRings",
	"radiator": "bandRadiator",
}


## Whether an added sound is a DerivedSound (made from a recorded one) rather than a Sound (the TS's `'from' in def`
## on a def that is no array).
static func is_derived(def: Variant) -> bool:
	return def is Dictionary and (def as Dictionary).has("from")
