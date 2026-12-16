## Port of src/core/audio/beatSounds.ts
class_name BeatSounds
extends RefCounted
## The beat games' accompaniment (4.1 the parade, 4.3 the rowing): a plainchant voice and its
## drone for Veni Creator, a galley drum and a horn for the rowing, synthesized (core/audio/
## synth.gd). Their notes are systems/story/beat_score.gd; RhythmGame plays them on its own beats
## (story/minigames/rhythm.gd), on the sound-effects bus (OPTIONS > SOUNDS: the music is the game's
## beat). StoryFlow hands them to the AudioEngine (`add_sounds`), as it does the One-Dog Band's, so
## only a build with the story has them: the Green Zone test edition ships without this module.
##
## Godot: rendered once by godot/tools/bake_sounds.gd into godot/art-baked/audio/<name>.wav. The TS type BeatVoice
## (systems/story/beatScore.ts, phase 11) is a String here.

static var BEAT_SOUNDS: Dictionary = {
	## The plainchant voice on G3, moved to each note by the playback rate (beatScore's pitchRate).
	"beatChant": [
		{"at": 0.0, "def": {"wave": "triangle", "freq": Synth.note_freq("G3"), "attack": 0.04, "sustain": 1.1, "decay": 0.45, "volume": 0.34, "vibratoRate": 5.0, "vibratoDepth": 0.006}},
		{"at": 0.0, "def": {"wave": "square", "duty": 0.25, "freq": Synth.note_freq("G3"), "attack": 0.06, "sustain": 1.05, "decay": 0.45, "volume": 0.07, "lowpass": 0.25, "vibratoRate": 5.0, "vibratoDepth": 0.006}},
		{"at": 0.0, "def": {"wave": "saw", "freq": Synth.note_freq("G4"), "attack": 0.08, "sustain": 1.0, "decay": 0.4, "volume": 0.04, "lowpass": 0.2}},
	],
	## The drone, G2 and D3: it swells and is gone within 2.6 s, under four beats at either game's tempo.
	"beatDrone": [
		{"at": 0.0, "def": {"wave": "saw", "freq": Synth.note_freq("G2"), "attack": 0.08, "sustain": 0.7, "decay": 1.8, "volume": 0.12, "lowpass": 0.1}},
		{"at": 0.0, "def": {"wave": "saw", "freq": Synth.note_freq("D3"), "attack": 0.08, "sustain": 0.7, "decay": 1.8, "volume": 0.1, "lowpass": 0.1}},
		{"at": 0.0, "def": {"wave": "triangle", "freq": Synth.note_freq("G3"), "attack": 0.1, "sustain": 0.7, "decay": 1.6, "volume": 0.08}},
	],
	## The galley drum: a low thud and a little slap of skin.
	"beatDrum": [
		{"at": 0.0, "def": {"wave": "triangle", "freq": 95.0, "freqEnd": 55.0, "attack": 0.002, "sustain": 0.03, "decay": 0.25, "volume": 0.5}},
		{"at": 0.0, "def": {"wave": "noise", "freq": 700.0, "freqEnd": 160.0, "attack": 0.001, "sustain": 0.02, "decay": 0.08, "volume": 0.18, "lowpass": 0.3}},
	],
	## The horn calling the stroke, on D4.
	"beatCall": [
		{"at": 0.0, "def": {"wave": "saw", "freq": Synth.note_freq("D4"), "attack": 0.04, "sustain": 0.32, "decay": 0.22, "volume": 0.22, "lowpass": 0.35, "vibratoRate": 5.0, "vibratoDepth": 0.006, "punch": 0.3}},
		{"at": 0.0, "def": {"wave": "square", "duty": 0.35, "freq": Synth.note_freq("D3"), "attack": 0.05, "sustain": 0.3, "decay": 0.2, "volume": 0.06, "lowpass": 0.3}},
	],
}

# The TS type BeatSoundName is a key of BEAT_SOUNDS: a String here.

## The sound each voice of a score plays.
const BEAT_VOICE_SOUND: Dictionary = {
	"chant": "beatChant",
	"drone": "beatDrone",
	"drum": "beatDrum",
	"call": "beatCall",
}
