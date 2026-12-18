## Port of src/core/audio/files.ts
class_name Files
extends RefCounted
## Recorded audio (assets/music, assets/sounds), named after its use in the game. Sound effects are
## decoded once into buffers; music is streamed. Everything else stays synthesized (core/audio/patches.gd).
##
## Godot: the TS imports each file's URL from the repository's assets/ through Vite; here each is its res:// path under
## godot/art/ (scripts/godot/sync_art.py copies assets/sounds/* to res://art/sounds/ and assets/music/*.mp3 to
## res://art/music/), loaded by AudioEngine with ResourceLoader.

const SOUND_FILES: Dictionary = {
	## Zampanò barks (arcade and story).
	"bark": "res://art/sounds/dog-bark.mp3",
	## A treat eaten (TREATS +1); story pickups.
	"treat": "res://art/sounds/food-collect.mp3",
	## A poop dropped (POOPS +1).
	"poop": "res://art/sounds/poos.mp3",
	## A pee (PEES +1), plain or marking.
	"pee": "res://art/sounds/pees-drop.mp3",
	## Pee charges collected by drinking at a puddle or fountain.
	"drink": "res://art/sounds/pees-collect.wav",
	## Stepping into a puddle.
	"splash": "res://art/sounds/water.mp3",
	## A cat caught...
	"meow": "res://art/sounds/cat-meow.mp3",
	## ...and the cash that follows (also coins in the story).
	"coin": "res://art/sounds/cash-after-cat.mp3",
	## A magnet ball appears.
	"ball": "res://art/sounds/ball.mp3",
	## "GREEN ZONE UNDER ATTACK".
	"alarm": "res://art/sounds/alarm-greenzone-under-attack.mp3",
	## Looping while the Green Zone is under attack; the fire in Constantinople (7.4).
	"siren": "res://art/sounds/siren.mp3",
	## Bagnaskiz's laser eyes when he knocks Zampanò.
	"laser": "res://art/sounds/laser-eyes.mp3",
}

# The TS type FileSoundName is a key of SOUND_FILES: a String here.

## Streamed music tracks: the title's and the walk's, always there. The story's own (levels 2 to 8)
## are in story_music.gd, added by StoryFlow (AudioEngine.add_music).
const MUSIC_FILES: Dictionary = {
	## Title screen, briefing, story menu.
	"intro": "res://art/music/intro-music.mp3",
	## Green Zone gameplay: the 1.0 walk and the scenes of level 1.
	"greenzone": "res://art/music/greenzone-music.mp3",
}

# The TS type FileMusicTrack is a key of MUSIC_FILES or a StoryMusicTrack: a String here.

## Godot: the recorded sounds' leading silence, measured once from the files as the TS measures it when it decodes them
## (engine.ts, leadingSilence: the first sample of channel 0 louder than AUDIO.TRIM_LEVEL), since Godot hands a script
## no decoded samples. The index of that sample with each file decoded at TRIM_RATE (the AudioContext's rate on the
## phones the game ships to; -1: no sample is that loud); AudioEngine turns it into seconds with the TS's formula.
## Measured by scripts/godot/dump/audio.dump.ts in Chromium (fixture audio/trims, which test_audio.gd compares with this
## table): a new recording means its row here, its file in godot/art/sounds/ and the fixtures that list the sounds re-recorded (DECISIONS.md, "Godot is the game").
const TRIM_RATE: float = 48000.0
const FIRST_LOUD: Dictionary = {
	"bark": 5026,
	"treat": 2418,
	"poop": 29,
	"pee": 841,
	"drink": 13915,
	"splash": 0,
	"meow": 327,
	"coin": 19534,
	"ball": 8562,
	"alarm": 28024,
	"siren": 0,
	"laser": 0,
}
