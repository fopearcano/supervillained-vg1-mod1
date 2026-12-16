## Port of src/core/audio/patches.ts
class_name Patches
extends RefCounted
## Synthesized sound effects (sfxr-style chiptune) for everything that has no recorded file:
## interface clicks, transitions, stars, jingles. Recorded sounds are in core/audio/files.gd.
##
## Godot: the definitions are data for godot/tools/bake_sounds.gd, which renders each one with Synth into
## godot/art-baked/audio/<name>.wav; AudioEngine plays those (Synth's notes on the data's shape). A static var, not a
## const: the notes are computed (Synth.note_freq).

static var SOUNDS: Dictionary = {
	"fetch": {"wave": "square", "duty": 0.5, "freq": 300.0, "freqEnd": 900.0, "attack": 0.01, "sustain": 0.2, "decay": 0.15, "volume": 0.25, "vibratoRate": 12.0, "vibratoDepth": 0.1},
	"warning": [
		{"at": 0.0, "def": {"wave": "square", "duty": 0.5, "freq": Synth.note_freq("A4"), "attack": 0.005, "sustain": 0.07, "decay": 0.03, "volume": 0.22}},
		{"at": 0.14, "def": {"wave": "square", "duty": 0.5, "freq": Synth.note_freq("A4"), "attack": 0.005, "sustain": 0.07, "decay": 0.03, "volume": 0.22}},
	],
	"empty": {"wave": "square", "duty": 0.5, "freq": 200.0, "freqEnd": 120.0, "attack": 0.005, "sustain": 0.08, "decay": 0.08, "volume": 0.25},
	"hurt": [
		{"at": 0.0, "def": {"wave": "square", "duty": 0.5, "freq": 400.0, "freqEnd": 90.0, "attack": 0.002, "sustain": 0.1, "decay": 0.2, "volume": 0.35, "crush": 4.0}},
		{"at": 0.0, "def": {"wave": "noise", "freq": 900.0, "freqEnd": 200.0, "attack": 0.002, "sustain": 0.08, "decay": 0.15, "volume": 0.25}},
	],
	"hit": [
		{"at": 0.0, "def": {"wave": "noise", "freq": 2400.0, "freqEnd": 300.0, "attack": 0.002, "sustain": 0.05, "decay": 0.12, "volume": 0.35}},
		{"at": 0.0, "def": {"wave": "square", "duty": 0.5, "freq": 900.0, "freqEnd": 200.0, "attack": 0.002, "sustain": 0.04, "decay": 0.08, "volume": 0.3}},
	],
	## The sword's swing (story fights).
	"swish": {"wave": "noise", "freq": 2200.0, "freqEnd": 500.0, "attack": 0.01, "sustain": 0.05, "decay": 0.09, "volume": 0.22},
	## A blow on the raised shield.
	"clang": [
		{"at": 0.0, "def": {"wave": "square", "duty": 0.125, "freq": 1480.0, "freqEnd": 1380.0, "attack": 0.001, "sustain": 0.03, "decay": 0.28, "volume": 0.22}},
		{"at": 0.0, "def": {"wave": "triangle", "freq": 2230.0, "attack": 0.001, "sustain": 0.02, "decay": 0.35, "volume": 0.2, "vibratoRate": 30.0, "vibratoDepth": 0.01}},
		{"at": 0.0, "def": {"wave": "noise", "freq": 4000.0, "freqEnd": 1500.0, "attack": 0.001, "sustain": 0.02, "decay": 0.05, "volume": 0.25}},
	],
	"flee": {"wave": "square", "duty": 0.25, "freq": 300.0, "freqEnd": 1600.0, "attack": 0.01, "sustain": 0.25, "decay": 0.2, "volume": 0.25, "vibratoRate": 20.0, "vibratoDepth": 0.06},
	"saved": [
		{"at": 0.0, "def": {"wave": "square", "duty": 0.25, "freq": Synth.note_freq("G5"), "attack": 0.005, "sustain": 0.08, "decay": 0.04, "volume": 0.28}},
		{"at": 0.1, "def": {"wave": "square", "duty": 0.25, "freq": Synth.note_freq("C6"), "attack": 0.005, "sustain": 0.08, "decay": 0.04, "volume": 0.28}},
		{"at": 0.2, "def": {"wave": "square", "duty": 0.25, "freq": Synth.note_freq("E6"), "attack": 0.005, "sustain": 0.2, "decay": 0.2, "volume": 0.28}},
	],
	"star": {"wave": "square", "duty": 0.25, "freq": Synth.note_freq("E6"), "attack": 0.002, "sustain": 0.06, "decay": 0.25, "volume": 0.28, "arp": [[0.06, 1.5]]},
	"jingle": _jingle(),
	"gameover": _gameover(),
	"click": {"wave": "square", "duty": 0.5, "freq": 1200.0, "attack": 0.001, "sustain": 0.015, "decay": 0.02, "volume": 0.2},
	"glitch": {"wave": "noise", "freq": 3000.0, "freqEnd": 200.0, "attack": 0.001, "sustain": 0.08, "decay": 0.12, "volume": 0.25, "crush": 6.0},
	## The band's NOW!: a big comic-book hit (a low thump, a noise blast, a falling growl).
	"boom": [
		{"at": 0.0, "def": {"wave": "triangle", "freq": 150.0, "freqEnd": 38.0, "attack": 0.001, "sustain": 0.14, "decay": 0.38, "volume": 0.55}},
		{"at": 0.0, "def": {"wave": "noise", "freq": 1600.0, "freqEnd": 110.0, "attack": 0.001, "sustain": 0.1, "decay": 0.32, "volume": 0.36, "crush": 3.0}},
		{"at": 0.01, "def": {"wave": "square", "duty": 0.5, "freq": 480.0, "freqEnd": 80.0, "attack": 0.002, "sustain": 0.09, "decay": 0.26, "volume": 0.3, "crush": 4.0}},
	],
}


## The jingle: seven notes up and back, on a low C (the TS spreads a map over the notes, then adds the bass).
static func _jingle() -> Array:
	var parts: Array = []
	var notes: PackedStringArray = ["C5", "E5", "G5", "C6", "G5", "C6", "E6"]
	for i: int in notes.size():
		parts.append({
			"at": float(i) * 0.11,
			"def": {"wave": "square", "duty": 0.25, "freq": Synth.note_freq(notes[i]), "attack": 0.005, "sustain": 0.3 if i == 6 else 0.07, "decay": 0.35 if i == 6 else 0.03, "volume": 0.27},
		})
	parts.append({"at": 0.0, "def": {"wave": "triangle", "freq": Synth.note_freq("C3"), "attack": 0.005, "sustain": 0.6, "decay": 0.4, "volume": 0.35}})
	return parts


static func _gameover() -> Array:
	var parts: Array = []
	var notes: PackedStringArray = ["G4", "F#4", "F4", "E4"]
	for i: int in notes.size():
		parts.append({
			"at": float(i) * 0.32,
			"def": {"wave": "square", "duty": 0.5, "freq": Synth.note_freq(notes[i]), "attack": 0.01, "sustain": 0.5 if i == 3 else 0.22, "decay": 0.12, "volume": 0.28, "vibratoRate": 6.0 if i == 3 else 0.0, "vibratoDepth": 0.03},
		})
	return parts

# The TS's types SynthSoundName (a key of SOUNDS), AddedSoundName (BandSounds' and BeatSounds' names: the sounds the
# story adds, AudioEngine.add_sounds) and SoundName (every sound the game can play: synthesized or recorded, and those
# the story adds) are Strings here.
