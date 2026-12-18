## Port of src/core/flow/greenZone/greenZoneAudio.ts
## Maps gameplay events to sound effects.
##
## (A module with no class: `class_name GreenZoneAudio`, its functions static. `bindGameAudio` is `bind_game_audio`; the
## module's private `BAND_PITCH` and `bandRate` are `BAND_PITCH` and `_band_rate`. The events are the Green Zone's
## (systems/green_zone/events.gd: Dictionary payloads with the TS's keys); `audio.play`'s options are AudioEngine's
## Dictionary (`delay`, `rate`, `volume`, `always`), `audio.loop`'s too (`volume`, `delay`). The pitch jitter's
## Math.random draws are SvRandom's at the TS's place: an option object is built before `play` is called, so they are
## drawn whatever the engine does with it (locked, muted: nothing plays, the draw is made), as the TS draws them.)
class_name GreenZoneAudio
extends RefCounted

## The band's barks, each its own voice (until recorded voices are delivered: ASSETS.md).
const BAND_PITCH: Dictionary[String, float] = {"bagnaskiz": 1.0, "jack": 1.35, "watson": 0.82}


static func _band_rate(who: String) -> float:
	return (BAND_PITCH[who] if BAND_PITCH.has(who) else 1.0) * (0.96 + SvRandom.random() * 0.08)


## Maps gameplay events to sound effects.
static func bind_game_audio(events: Emitter, audio: AudioEngine) -> void:
	# Recorded sounds (godot/art/sounds); the rest stays synthesized.
	events.on("treat", func() -> void: audio.play("treat"))
	events.on("poop", func() -> void: audio.play("poop"))
	var on_pee: Callable = func(e: Dictionary) -> void:
		audio.play("pee")
		if e["marking"]:
			audio.play("star", {"delay": 0.12})
	events.on("pee", on_pee)
	events.on("peeEmpty", func() -> void: audio.play("empty"))
	events.on("tired", func() -> void: audio.play("empty", {"rate": 0.8}))
	events.on("poopCleaned", func() -> void: audio.play("coin", {"rate": 1.5, "volume": 0.5}))
	events.on("drink", func() -> void: audio.play("drink"))
	events.on("splash", func() -> void: audio.play("splash", {"volume": 0.7}))
	events.on("digestWarning", func() -> void: audio.play("warning"))
	events.on("lifeLost", func() -> void: audio.play("hurt"))
	events.on("bump", func() -> void: audio.play("laser"))
	events.on("bark", func() -> void: audio.play("bark", {"rate": 0.95 + SvRandom.random() * 0.1}))
	events.on("barkHit", func() -> void: audio.play("hit"))
	events.on("bagnaskizFled", func() -> void: audio.play("flee"))
	var on_cat: Callable = func() -> void:
		audio.play("meow")
		audio.play("coin", {"delay": Config.AUDIO.CASH_DELAY})
	events.on("cat", on_cat)
	events.on("ballSpawn", func() -> void: audio.play("ball"))
	events.on("fetch", func() -> void: audio.play("fetch"))
	events.on("pollutionSurge", func() -> void: audio.play("warning", {"rate": 0.82, "volume": 0.75}))
	# The ambush: the shout, the fright, the barking and poops. Their voices from off-screen before
	# the NOW! make no sound (the owner): they are hiding, waiting for him; only the words show.
	var on_now: Callable = func(e: Dictionary) -> void:
		# A big sound for the big word: a boom under Bagnaskiz's bark (a voice may have barked a step
		# before: the shout's bark must not be throttled away).
		audio.play("boom", {"always": true})
		audio.play("bark", {"rate": GreenZoneAudio._band_rate(e["who"]) * 0.92, "always": true})
		audio.play("hit", {"delay": 0.05})
	events.on("ambushNow", on_now)
	events.on("ambushJump", func() -> void: audio.play("swish"))
	events.on("ambushScare", func() -> void: audio.play("hurt"))
	events.on("ambushBark", func(e: Dictionary) -> void: audio.play("bark", {"rate": GreenZoneAudio._band_rate(e["who"]), "volume": 0.8}))
	# His bark-back lands: a yelp from the one it reached (the bark's hit, at its pitch).
	events.on("bandFlinch", func(e: Dictionary) -> void: audio.play("hit", {"rate": GreenZoneAudio._band_rate(e["who"]) * 1.2, "volume": 0.8}))
	events.on("bandPoop", func() -> void: audio.play("poop", {"volume": 0.6}))
	var on_attack_start: Callable = func() -> void:
		audio.play("alarm")
		audio.loop("siren", {"volume": Config.AUDIO.SIREN_VOLUME, "delay": Config.AUDIO.SIREN_DELAY})
		audio.set_duck(0.45)
	events.on("attackStart", on_attack_start)
	var on_attack_end: Callable = func() -> void:
		audio.stop_loop("siren")
		audio.play("saved")
		audio.set_duck(1)
	events.on("attackEnd", on_attack_end)
	var on_complete: Callable = func() -> void:
		audio.stop_loop("siren")
		audio.play("jingle")
		audio.set_duck(0.35)
	events.on("levelComplete", on_complete)
	var on_game_over: Callable = func() -> void:
		audio.stop_loop("siren")
		audio.stop_music()
		audio.play("gameover")
	events.on("gameOver", on_game_over)
