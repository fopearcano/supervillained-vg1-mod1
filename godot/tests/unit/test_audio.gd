extends TestCase
## Port of tests/audio.test.ts (AudioEngine, Files, StoryMusic, Patches: godot/src/core/audio/), each it() whose code
## exists as a test_* method; the chapters' music case (CHAPTERS' `music`) over the levels ported (1 to 3 since phase
## 10, 1 to 4 since 11, 1 to 6 since 12; all eight with phase 14).
## The TS's "silent engine" (node: no AudioContext) is an engine made while AudioEngine.locked (the runner's default:
## run_tests.gd); its "fake engine" (a stand-in context, locked until `unlock()`) is one made locked, then unlocked
## (`_unlocked`): outside the scene tree, so nothing sounds, and the bus gains are the GainParams' targets (the TS's
## FakeParam lands at once; here `_follow` approaches them frame by frame: checked too). The TS spies on setTrack,
## setDuck and startMusic; here a subclass records the calls.
## Godot-only, with the fixtures of scripts/godot/dump/audio.dump.ts: `audio/bus_gains` (bus_gains over its inputs,
## exactly), `audio/trims` (Files.FIRST_LOUD and leading_silence against the TS's leadingSilence on Chromium's decode),
## `audio/bucket_decoded` (the baked bandBucket.wav against the TS's bucket on Chromium's decode); the locked mode;
## play's 45 ms throttle, `delay` and stop on the logic clock (`update`); the clock while the app is in the background;
## loops; the added sounds; every synthesized sound baked (godot/tools/bake_sounds.gd) at the length Synth renders.


class SpyEngine extends AudioEngine:
	var calls: Array[String] = []

	func _init(s: Settings) -> void:
		super(s)

	func set_track(track: String) -> void:
		calls.append("set_track " + track)
		super.set_track(track)

	func set_duck(amount: float) -> void:
		calls.append("set_duck " + JsNumber.to_str(amount))
		super.set_duck(amount)

	func start_music() -> void:
		calls.append("start_music")
		super.start_music()


static func _settings(muted: bool = false, music: float = 1.0, sounds: float = 1.0) -> Settings:
	var s: Settings = Settings.new()
	s.muted = muted
	s.music = music
	s.sounds = sounds
	return s


## The engine as node sees it: no AudioContext, so nothing sounds; only what it wants changes.
static func _silent_engine() -> AudioEngine:
	return AudioEngine.new(_settings())


## An engine over a running context (locked until `unlock()`, as before the first tap), then unlocked.
static func _unlocked(s: Settings, unlock_now: bool = true) -> AudioEngine:
	var audio: AudioEngine = AudioEngine.new(s)
	if unlock_now:
		AudioEngine.locked = false
		audio.unlock()
	return audio


## Back to the runner's state: locked, the buses at 0 dB, the engine freed.
static func _done(audio: AudioEngine) -> void:
	AudioEngine.locked = true
	audio.free()
	for bus: String in ["Master", "Music", "SFX"]:
		var i: int = AudioServer.get_bus_index(bus)
		if i >= 0:
			AudioServer.set_bus_volume_linear(i, 1.0)


## What the engine wants from the music (private state).
static func _music(audio: AudioEngine) -> Array:
	return [audio.current_track(), audio.duck_amount(), audio.wants_music()]


static func _buses(g: AudioEngine.BusGains) -> Array:
	return [g.master, g.music, g.sfx]


## The TS's `toEqual` of two bus objects: each gain exactly (Object.is: -0 is not 0).
func _check_buses(got: AudioEngine.BusGains, want: Array, msg: String) -> void:
	if got == null:
		check(false, "%s: no buses" % msg)
		return
	check_bits(got.master, want[0], msg + ": master")
	check_bits(got.music, want[1], msg + ": music")
	check_bits(got.sfx, want[2], msg + ": sfx")


# --- recorded audio -------------------------------------------------------------------------------------------------

func test_points_every_sound_and_music_track_at_a_file_in_assets() -> void:
	var root: String = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	for sound_name: String in Files.SOUND_FILES:
		var url: String = Files.SOUND_FILES[sound_name]
		check(url.begins_with("res://art/sounds/"), "%s: under res://art/sounds/" % sound_name)
		check(FileAccess.file_exists(root.path_join("assets/sounds").path_join(url.get_file())), "%s: assets/sounds/%s" % [sound_name, url.get_file()])
	var music: Dictionary = Files.MUSIC_FILES.duplicate()
	music.merge(StoryMusic.STORY_MUSIC_FILES)
	for track: String in music:
		var url: String = music[track]
		check(url.begins_with("res://art/music/"), "%s: under res://art/music/" % track)
		check(FileAccess.file_exists(root.path_join("assets/music").path_join(url.get_file())), "%s: assets/music/%s" % [track, url.get_file()])


func test_keeps_the_title_and_walk_tracks_apart_from_the_story_tracks() -> void:
	# (The Green Zone edition ships only the first.)
	var keys: Array = Files.MUSIC_FILES.keys()
	keys.sort()
	check_eq(keys, ["greenzone", "intro"])
	for track: String in StoryMusic.STORY_MUSIC_FILES:
		check(not Files.MUSIC_FILES.has(track), track)


func test_gives_every_level_from_2_to_8_its_own_recorded_track() -> void:
	var levels: Array = ["level2", "level3", "level4", "level5", "level6", "level7", "level8"]
	check_eq(StoryMusic.STORY_MUSIC_FILES.keys(), levels)
	# And level 1 the Green Zone's: CHAPTERS.map((ch) => ch.music) is ['greenzone', ...levels], over the levels ported
	# (1 to 6 since phase 12; the rest with their phases, 13 and 14).
	var music: Array = []
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		music.append(ch.music)
	check(music.size() >= 6, "levels 1 to 6 ported (%d)" % music.size())
	check_eq(music, (["greenzone"] + levels).slice(0, music.size()), "the chapters' music")


func test_trims_only_recorded_tracks_that_exist() -> void:
	var tracks: Dictionary = Files.MUSIC_FILES.duplicate()
	tracks.merge(StoryMusic.STORY_MUSIC_FILES)
	for track: String in Config.AUDIO.MUSIC_FILE_GAIN:
		check(tracks.has(track), track)
		check(float(Config.AUDIO.MUSIC_FILE_GAIN[track]) > 0.0, track)


func test_never_has_a_recorded_and_a_synthesized_sound_with_the_same_name() -> void:
	for sound_name: String in Files.SOUND_FILES:
		check(not Patches.SOUNDS.has(sound_name), sound_name)


# --- playTrack (the music for a new screen) ---------------------------------------------------------------------------

func test_play_track_is_set_track_set_duck_and_start_music_in_that_order() -> void:
	var audio: SpyEngine = SpyEngine.new(_settings())
	audio.play_track("greenzone")
	check_eq(audio.calls, ["set_track greenzone", "set_duck 1", "start_music"] as Array[String])
	_done(audio)


func test_play_track_switches_the_track_and_lifts_the_pause_menus_ducking() -> void:
	var audio: AudioEngine = _silent_engine()
	audio.set_duck(0.4)
	audio.play_track("level2")
	check_eq(_music(audio), ["level2", 1.0, true])
	_done(audio)


func test_play_track_on_the_track_it_is_already_on_still_lifts_the_ducking() -> void:
	# (Node has no playback to observe.)
	var audio: AudioEngine = _silent_engine()
	audio.play_track("intro")
	audio.set_duck(0.4)
	audio.play_track("intro")
	check_eq(_music(audio), ["intro", 1.0, true])
	_done(audio)


# --- busGains (SOUND on/off, the MUSIC and SOUNDS levels, ducking) ----------------------------------------------------

func test_sound_off_silences_the_master_and_on_leaves_the_levels_to_the_two_buses() -> void:
	# (toBe: Object.is, exactly.)
	check_bits(AudioEngine.bus_gains(_settings(true), "intro", 1.0).master, 0.0)
	check_bits(AudioEngine.bus_gains(_settings(), "intro", 1.0).master, 1.0)
	check_bits(AudioEngine.bus_gains(_settings(false, 0.25, 0.5), "intro", 1.0).master, 1.0)


func test_the_music_is_the_track_base_times_the_music_level_times_the_ducking() -> void:
	# (And ignores SOUNDS.) toBeCloseTo: within 0.005.
	check_abs(AudioEngine.bus_gains(_settings(false, 0.5), "greenzone", 1.0).music, Config.AUDIO.MUSIC_FILE_VOLUME * 0.5, 0.005)
	check_abs(AudioEngine.bus_gains(_settings(false, 0.5), "medieval", 1.0).music, Config.AUDIO.MUSIC_VOLUME * 0.5, 0.005)
	check_abs(AudioEngine.bus_gains(_settings(false, 0.5), "greenzone", 0.4).music, Config.AUDIO.MUSIC_FILE_VOLUME * 0.5 * 0.4, 0.005)
	check_bits(AudioEngine.bus_gains(_settings(false, 0.0), "intro", 1.0).music, 0.0)
	check_abs(AudioEngine.bus_gains(_settings(false, 1.0, 0.0), "intro", 1.0).music, Config.AUDIO.MUSIC_FILE_VOLUME, 0.005)


func test_the_effects_are_their_base_times_the_sounds_level() -> void:
	# (And ignore MUSIC and the ducking.)
	check_abs(AudioEngine.bus_gains(_settings(false, 1.0, 0.7), "intro", 1.0).sfx, Config.AUDIO.SFX_VOLUME * 0.7, 0.005)
	check_bits(AudioEngine.bus_gains(_settings(false, 1.0, 0.0), "intro", 1.0).sfx, 0.0)
	check_abs(AudioEngine.bus_gains(_settings(false, 0.0), "medieval", 0.4).sfx, Config.AUDIO.SFX_VOLUME, 0.005)


# --- the engine sets its buses from the MUSIC and SOUNDS levels -------------------------------------------------------

func test_levels_changed_before_the_first_tap_apply_when_audio_unlocks() -> void:
	var s: Settings = _settings()
	var audio: AudioEngine = _unlocked(s, false)
	s.music = 0.25
	s.sounds = 0.5
	audio.apply_settings(s)
	AudioEngine.locked = false
	audio.unlock()
	_check_buses(audio.bus_values(), _buses(AudioEngine.bus_gains(s, "intro", 1.0)), "set at unlock")
	check_abs(audio.bus_values().music, Config.AUDIO.MUSIC_FILE_VOLUME * 0.25, 0.005)
	check_abs(audio.bus_values().sfx, Config.AUDIO.SFX_VOLUME * 0.5, 0.005)
	_done(audio)


func test_apply_settings_retargets_the_music_and_the_effects_not_only_the_master() -> void:
	var s: Settings = _settings()
	var audio: AudioEngine = _unlocked(s)
	s.music = 0.0
	audio.apply_settings(s)
	_check_buses(audio.bus_targets(), [1.0, 0.0, Config.AUDIO.SFX_VOLUME], "MUSIC 0")
	s.music = 0.7
	s.sounds = 0.25
	audio.apply_settings(s)
	check_abs(audio.bus_targets().music, Config.AUDIO.MUSIC_FILE_VOLUME * 0.7, 0.005)
	check_abs(audio.bus_targets().sfx, Config.AUDIO.SFX_VOLUME * 0.25, 0.005)
	s.muted = true
	audio.apply_settings(s)
	check_bits(audio.bus_targets().master, 0.0)
	# Godot: the gains approach their targets frame by frame (setTargetAtTime, a 0.02 s time constant): after one
	# frame of 1/60 s the master is at e^(-1/60/0.02) of the way back; after a second, there.
	audio._follow(1.0 / 60.0)
	check_near(audio.bus_values().master, JsMath.exp(-(1.0 / 60.0) / 0.02))
	audio._follow(1.0)
	_check_buses(audio.bus_values(), _buses(audio.bus_targets()), "after a second")
	_done(audio)


func test_ducking_and_a_new_track_keep_the_music_level() -> void:
	var s: Settings = _settings(false, 0.5)
	var audio: AudioEngine = _unlocked(s)
	audio.set_duck(0.4)
	check_abs(audio.bus_targets().music, Config.AUDIO.MUSIC_FILE_VOLUME * 0.5 * 0.4, 0.005)
	audio.set_track("medieval")
	check_abs(audio.bus_targets().music, Config.AUDIO.MUSIC_VOLUME * 0.5 * 0.4, 0.005)
	audio.set_duck(1.0)
	check_abs(audio.bus_targets().music, Config.AUDIO.MUSIC_VOLUME * 0.5, 0.005)
	_done(audio)


# --- Godot: the fixtures ----------------------------------------------------------------------------------------------

func test_bus_gains_matches_the_ts() -> void:
	var cases: Array = Fixtures.load("audio/bus_gains")
	check(cases.size() > 0, "cases")
	for c: Array in cases:
		var g: AudioEngine.BusGains = AudioEngine.bus_gains(_settings(c[0], c[1], c[2]), c[3], c[4])
		var what: String = str(c.slice(0, 5))
		check_bits(g.master, c[5], what)
		check_bits(g.music, c[6], what)
		check_bits(g.sfx, c[7], what)


func test_the_trims_are_the_ts_measures() -> void:
	var names: Array = []
	for c: Array in Fixtures.load("audio/trims"):
		var sound_name: String = c[0]
		names.append(sound_name)
		check_eq(int(Files.FIRST_LOUD.get(sound_name, -2)), int(c[1]), "%s: the first loud sample" % sound_name)
		check_bits(AudioEngine.leading_silence(int(Files.FIRST_LOUD.get(sound_name, -1)), Files.TRIM_RATE), c[2], sound_name)
	check_eq(names, Files.SOUND_FILES.keys(), "every recorded sound measured")
	check_eq(Files.FIRST_LOUD.keys(), Files.SOUND_FILES.keys(), "one index per recorded sound")


func test_the_baked_bucket_is_the_ts_bucket() -> void:
	# The TS's bucket on Chromium's decode of the bark (48,000 Hz) and the bake's on ffmpeg's: the two decoders'
	# resamplers differ a little (measured: 20 steps of 32,767 at most, about 1 step RMS). A wrong port (another pitch,
	# comb, slap or gain) differs by far more.
	var layout: Dictionary = Fixtures.load("audio/bucket_decoded")
	var want: PackedFloat32Array = FileAccess.get_file_as_bytes(Fixtures.ROOT + "audio/bucket_decoded.bin").to_float32_array()
	var wav: PackedByteArray = FileAccess.get_file_as_bytes(AudioEngine.BAKED + "bandBucket.wav")
	check_eq(wav.decode_u32(24), int(layout["rate"]), "rate")
	var n: int = (wav.size() - 44) >> 1
	check_eq(n, int(layout["length"]), "length")
	var worst: float = 0.0
	var sum: float = 0.0
	for k: int in mini(n, want.size()):
		var diff: float = absf(float(wav.decode_s16(44 + k * 2)) / 32767.0 - want[k])
		worst = maxf(worst, diff)
		sum += diff * diff
	var rms: float = JsMath.sqrt(sum / float(maxi(1, n)))
	check(worst < 0.002, "largest difference %s < 0.002" % String.num(worst, 6))
	check(rms < 0.0002, "RMS difference %s < 0.0002" % String.num(rms, 7))


func test_every_synthesized_sound_is_baked_at_the_length_synth_renders() -> void:
	var all: Dictionary = {}
	all.merge(Patches.SOUNDS)
	all.merge(BeatSounds.BEAT_SOUNDS)
	for sound_name: String in BandSounds.BAND_SOUNDS:
		var def: Variant = BandSounds.BAND_SOUNDS[sound_name]
		if BandSounds.is_derived(def):
			all[sound_name + "_fallback"] = (def as Dictionary)["fallback"]
			# Made from the recording at the decode's rate (bake_sounds.gd: 48,000 Hz), imported as PCM like the others.
			var derived_path: String = AudioEngine.BAKED + sound_name + ".wav"
			var derived: AudioStreamWAV = load(derived_path) as AudioStreamWAV if ResourceLoader.exists(derived_path) else null
			check(derived != null, "%s.wav (from the recording)" % sound_name)
			if derived != null:
				check_eq(derived.format, AudioStreamWAV.FORMAT_16_BITS, sound_name)
				check(not derived.stereo, "%s: mono" % sound_name)
				check_eq(derived.mix_rate, 48000, sound_name)
		else:
			all[sound_name] = def
	for sound_name: String in all:
		var path: String = AudioEngine.BAKED + sound_name + ".wav"
		var stream: AudioStreamWAV = load(path) as AudioStreamWAV if ResourceLoader.exists(path) else null
		if stream == null:
			check(false, "%s is not baked (npm run godot:sounds)" % path)
			continue
		check_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS, sound_name)
		check(not stream.stereo, "%s: mono" % sound_name)
		check_eq(stream.mix_rate, 22050, sound_name)
		# render_sound's length: ceil(duration * rate) + 1.
		check_eq(stream.data.size() >> 1, ceili(Synth.sound_duration(all[sound_name]) * 22050.0) + 1, sound_name)
	var medieval: AudioStreamWAV = load(AudioEngine.BAKED + "medieval.wav") as AudioStreamWAV
	check_eq(medieval.mix_rate, 22050, "medieval")
	check_eq(medieval.data.size() >> 1, ceili(8.0 * 6.0 * (60.0 / 104.0 / 2.0) * 22050.0), "medieval: 8 bars")


# --- Godot: the engine's lock, clock and voices -----------------------------------------------------------------------

func test_a_locked_engine_plays_nothing_and_has_no_clock() -> void:
	var audio: AudioEngine = _silent_engine()
	check(not audio.is_ready(), "not ready")
	check_eq(audio.play("click"), null, "play")
	check_eq(audio.clock, null, "clock")
	check_eq(audio.music_position(), null, "music_position")
	check_eq(audio.bus_values(), null, "no bus touched")
	audio.unlock()
	check(not audio.is_ready(), "unlock does nothing while locked")
	audio.update(1.0)
	check_eq(audio.clock, null, "still no clock")
	audio.loop("siren")
	audio.play_track("intro")
	check_eq(audio.music_position(), null, "no music")
	_done(audio)


func test_play_throttles_a_name_for_45_ms_on_the_logic_clock() -> void:
	var audio: AudioEngine = _unlocked(_settings())
	check(audio.is_ready(), "ready")
	check_eq(audio.clock, 0.0, "the clock starts at 0")
	check(audio.play("click") != null, "the first click")
	check_eq(audio.play("click"), null, "the same click at once is dropped")
	check(audio.play("star") != null, "another sound is not")
	check(audio.play("click", {"always": true}) != null, "`always` is never throttled")
	audio.update(0.03)
	check_eq(audio.play("click"), null, "30 ms later: dropped")
	audio.update(0.02)
	check_eq(audio.clock, 0.05, "the clock moved 50 ms")
	check(audio.play("click") != null, "50 ms later: played")
	_done(audio)


func test_play_gives_nothing_when_muted_or_sounds_off() -> void:
	var s: Settings = _settings(true)
	var audio: AudioEngine = _unlocked(s)
	check_eq(audio.play("click"), null, "muted")
	s.muted = false
	s.sounds = 0.0
	check_eq(audio.play("click"), null, "SOUNDS: OFF")
	s.sounds = 0.1
	check(audio.play("click") != null, "SOUNDS on")
	_done(audio)


func test_play_starts_a_delayed_sound_on_the_logic_clock_and_stop_keeps_it_from_starting() -> void:
	var audio: AudioEngine = _unlocked(_settings())
	var v: AudioEngine.Voice = audio.play("click", {"delay": Config.AUDIO.LEVEL_CLICK_DELAY, "volume": 0.5, "rate": 1.5})
	check(v != null and not v.started, "scheduled")
	check_eq(v.player.pitch_scale, 1.5, "rate is the pitch scale")
	# (A player keeps its volume in dB as a float32, as WebAudio keeps a gain: within 1e-6.)
	check_abs(v.player.volume_linear, 0.5, 1e-6, "volume")
	for i: int in 3:
		audio.update(1.0 / 60.0)
	check(not v.started, "not yet after 3 steps (0.05 s)")
	audio.update(1.0 / 60.0)
	check(v.started, "started at the 4th step (0.067 s >= 0.06 s)")
	var later: AudioEngine.Voice = audio.play("star", {"delay": 0.5})
	later.stop()
	for i: int in 60:
		audio.update(1.0 / 60.0)
	check(not later.started and later.done, "stopped before its time: never started")
	var coin: AudioEngine.Voice = audio.play("coin")
	if coin != null:
		check_abs(coin.player.volume_linear, Config.AUDIO.FILE_GAIN["coin"], 1e-6, "the file's own trim")
		check_bits(coin.from, AudioEngine.leading_silence(int(Files.FIRST_LOUD["coin"]), Files.TRIM_RATE), "from its first loud sample")
	_done(audio)


func test_the_clock_stops_in_the_background() -> void:
	var audio: AudioEngine = _unlocked(_settings())
	audio.update(0.5)
	check_eq(audio.clock, 0.5)
	audio._visibility(true)
	check_eq(audio.clock, null, "hidden: no clock")
	check_eq(audio.play("click"), null, "hidden: no sound")
	audio.update(1.0)
	audio._visibility(false)
	check_eq(audio.clock, 0.5, "shown again: where it stopped")
	_done(audio)


func test_a_loop_waits_for_its_delay_and_stops() -> void:
	var audio: AudioEngine = _unlocked(_settings())
	audio.loop("siren", {"delay": Config.AUDIO.SIREN_DELAY, "volume": Config.AUDIO.SIREN_VOLUME})
	audio.loop("siren")
	var l: Variant = audio._loops.get("siren")
	if l is AudioEngine.Voice:
		var v: AudioEngine.Voice = l
		check(not v.started, "waits for its delay")
		check_abs(v.player.volume_linear, Config.AUDIO.SIREN_VOLUME * float(Config.AUDIO.FILE_GAIN["siren"]), 1e-6, "volume x trim")
		check_eq((v.player.stream as AudioStreamMP3).loop, true, "loops")
		audio.stop_loop("siren")
		check(v.done and not v.started, "stopped before it started")
	else:
		check_eq(l, "pending", "no recorded sounds here (npm run godot:prepare): pending")
	check(not audio._loops.has("siren"), "gone")
	_done(audio)


func test_added_sounds_play_their_baked_renders() -> void:
	var audio: AudioEngine = _unlocked(_settings())
	# Not added yet: no sound of that name (the TS throws, rendering SOUNDS[name] of a name it lacks).
	expect_errors(1, func() -> void: check_eq(audio.play("bandPulley"), null, "nothing played"), "an unknown name")
	audio.add_sounds(BandSounds.BAND_SOUNDS)
	audio.add_sounds(BeatSounds.BEAT_SOUNDS)
	# (The refused play stamped the name: the throttle counts it, as the TS's lastPlayed is set before the buffer.)
	check_eq(audio.play("bandPulley"), null, "throttled")
	audio.update(0.05)
	var v: AudioEngine.Voice = audio.play("bandPulley")
	check(v != null and v.player.stream.resource_path == AudioEngine.BAKED + "bandPulley.wav", "bandPulley.wav")
	var b: AudioEngine.Voice = audio.play("bandBucket")
	var bucket: String = "bandBucket.wav" if audio._files.has("bark") else "bandBucket_fallback.wav"
	check(b != null and b.player.stream.resource_path == AudioEngine.BAKED + bucket, bucket)
	check(audio.sound_names().has("beatDrum"), "listed")
	check(audio.play("beatDrum", {"rate": 0.75}) != null, "a beat sound")
	_done(audio)


func test_the_sound_and_track_lists() -> void:
	var audio: AudioEngine = _silent_engine()
	var names: PackedStringArray = audio.sound_names()
	for n: String in Patches.SOUNDS:
		check(names.has(n), n)
	for n: String in Files.SOUND_FILES:
		check(names.has(n), n)
	check_eq(audio.track_names(), PackedStringArray(["intro", "greenzone", "medieval"]))
	audio.add_music(StoryMusic.STORY_MUSIC_FILES)
	check_eq(audio.track_names().size(), 10, "the story's tracks added")
	_done(audio)
