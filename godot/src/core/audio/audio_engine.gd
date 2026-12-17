## Port of src/core/audio/engine.ts
class_name AudioEngine
extends Node
## WebAudio output. Recorded sound effects (assets/sounds) are fetched and decoded once when audio
## is unlocked; the remaining effects are synthesized into buffers on first use. Recorded music
## (assets/music) is streamed through an <audio> element routed into the same graph, so the MUSIC
## and SOUNDS levels, mute and ducking apply to everything (GainNodes, never element.volume, which
## iOS ignores). The context starts on the first user gesture (autoplay rules) and everything is
## paused while the app is in the background.
##
## Godot (a Node: Game adds it as its child, and calls `update(dt)` from its fixed step):
## - the graph's three GainNodes are the buses of godot/default_bus_layout.tres: Master (SOUND on/off), Music and SFX
##   (both sending to Master); each gain is a GainParam whose setTargetAtTime is followed frame by frame in _process
##   (`_follow`, the exponential approach WebAudio computes on its own clock);
## - an effect is an AudioStreamPlayer of a pool on the SFX bus (the TS's AudioBufferSourceNode and its GainNode):
##   `rate` is its pitch_scale, the gain its volume_linear; the recorded effects are res://art/sounds/* loaded at
##   unlock (synchronously), with their leading silence skipped (Files.FIRST_LOUD, measured from the files as the TS
##   measures them); the synthesized ones are res://art-baked/audio/<name>.wav, rendered once from Synth by
##   godot/tools/bake_sounds.gd (the TS renders them on first use), and so are the sounds the story adds;
## - the AudioContext's clock is the logic clock (`Ctx.current_time`: seconds of fixed steps while it runs, `update`),
##   on which `play`'s 45 ms throttle and `delay`, `loop`'s delay and `clock` (the band's funk loop) count; fades
##   (a voice stopped, a loop stopped) count frame time, as WebAudio's own ramps run beside the game;
## - each recorded track is an AudioStreamPlayer on the Music bus, looping, paused in place (stream_paused) as the TS
##   pauses its <audio> element; the medieval loop is res://art-baked/audio/medieval.wav;
## - Godot has no autoplay rule: the engine unlocks when it is made (as the TS does where autoplay is allowed: the
##   Android app), unless `locked` (automation, as under the TS harness, which reports autoplay as disallowed: no
##   sound, no clock). A player plays only inside the scene tree: before the engine enters it (or in a unit test,
##   outside it), nothing sounds, as a media element refused before the first gesture; `_ready` retries the music.

const SFX_RATE: float = 22050.0
const MUSIC_RATE: float = 22050.0
## Godot: where godot/tools/bake_sounds.gd writes the synthesized sounds (SFX_RATE and MUSIC_RATE are their rate).
const BAKED: String = "res://art-baked/audio/"
# Recorded tracks are streamed (intro, Green Zone; levels 2-8 added by the story); 'medieval' is synthesized (no level
# plays it now). The TS type MusicTrack (a FileMusicTrack or 'medieval') is a String here.

## Godot: automation's lock (the runners set it before the boot, the tests run with it): the engine never unlocks, so
## `play` gives null, `clock` and `music_position` null, and no bus, player or file is touched, as the TS engine stays
## under the harness (scripts/harness.mjs reports autoplay as disallowed).
static var locked: bool = false

## Godot-only: the app went to the background (`hidden` true) or came back: the TS's document 'visibilitychange', to
## which the band's LoopPlayer listens (ui/story/band/loop_player.gd). Emitted by `_visibility` after the engine's own
## handling (the TS registers the engine's listener first), whether or not sound was ever unlocked (the document's
## event comes either way).
signal hidden_changed(hidden: bool)


class Clip:
	var buffer: AudioStream
	## Seconds of leading silence to skip.
	var offset: float

	func _init(p_buffer: AudioStream, p_offset: float) -> void:
		buffer = p_buffer
		offset = p_offset


## A sound effect started by `play`: `stop()` silences it, or keeps it from starting if it is scheduled later.
## Godot: also a loop's node (the TS's { src, gain }): the player, its gain and when it starts on the logic clock.
class Voice:
	var _engine: AudioEngine
	var player: AudioStreamPlayer
	var gain: GainParam
	## When it starts (the logic clock), and where in the stream (seconds).
	var at: float
	var from: float
	var started: bool = false
	## Stopped, or done: its player went back to the pool.
	var done: bool = false
	## While stopping: the seconds until its player stops (-1: not stopping).
	var stop_left: float = -1.0

	func _init(p_engine: AudioEngine, p_player: AudioStreamPlayer, p_gain: GainParam, p_at: float, p_from: float) -> void:
		_engine = p_engine
		player = p_player
		gain = p_gain
		at = p_at
		from = p_from

	func stop() -> void:
		if is_instance_valid(_engine):
			_engine._stop_voice(self, 0.01, 0.05)


## The gains of the three buses: master (SOUND on/off), music and sound effects.
class BusGains:
	var master: float
	var music: float
	var sfx: float

	func _init(p_master: float, p_music: float, p_sfx: float) -> void:
		master = p_master
		music = p_music
		sfx = p_sfx


## What `music_position` gives: the track, and seconds into it.
class MusicPosition:
	var track: String
	var seconds: float

	func _init(p_track: String, p_seconds: float) -> void:
		track = p_track
		seconds = p_seconds


## Godot: the TS's AudioContext as the engine uses it: running or suspended (the app in the background), and its time
## (the logic clock: `update` moves it while it runs).
class Ctx:
	var state: String = "running"
	var current_time: float = 0.0


## Godot: a GainNode's gain (an AudioParam): its value now and setTargetAtTime's target and time constant, followed
## frame by frame (`follow`), applied to a bus (AudioServer, by index) or to a player's volume_linear.
class GainParam:
	var value: float = 1.0
	var target: float = 1.0
	var time_constant: float = 0.0
	var bus: int = -1
	var player: AudioStreamPlayer = null

	static func for_bus(bus_name: String) -> GainParam:
		var g: GainParam = GainParam.new()
		g.bus = AudioServer.get_bus_index(bus_name)
		if g.bus < 0:
			push_warning("[audio] no bus %s (godot/default_bus_layout.tres)" % bus_name)
		return g

	static func for_player(p: AudioStreamPlayer) -> GainParam:
		var g: GainParam = GainParam.new()
		g.player = p
		return g

	## `gain.value = v`: at once.
	func set_value(v: float) -> void:
		value = v
		target = v
		_apply()

	## `gain.setTargetAtTime(v, now, timeConstant)`: from now on, an exponential approach to `v`.
	func set_target_at_time(v: float, p_time_constant: float) -> void:
		target = v
		time_constant = p_time_constant

	## `dt` seconds of the approach: v(t + dt) = target + (v(t) - target) * e^(-dt / timeConstant); within 1e-6 of
	## the target it lands there.
	func follow(dt: float) -> void:
		if value == target:
			return
		if time_constant <= 0.0:
			value = target
		else:
			value = target + (value - target) * JsMath.exp(-dt / time_constant)
			if absf(value - target) < 1e-6:
				value = target
		_apply()

	func _apply() -> void:
		if bus >= 0:
			AudioServer.set_bus_volume_linear(bus, value)
		elif player != null:
			player.volume_linear = value


## What each bus should be set to: SOUND: OFF silences the master; the music is the track's base
## loudness × the MUSIC level × the ducking (pause menu, "under attack"); the effects are their
## base loudness × the SOUNDS level. Pure (tested).
static func bus_gains(settings: Settings, track: String, duck: float) -> BusGains:
	var base: float = Config.AUDIO.MUSIC_VOLUME if track == "medieval" else Config.AUDIO.MUSIC_FILE_VOLUME
	return BusGains.new(
		0.0 if settings.muted else 1.0,
		base * settings.music * duck,
		Config.AUDIO.SFX_VOLUME * settings.sounds,
	)


var _ctx: Ctx = null
var _master: GainParam = null
var _sfx: GainParam = null
var _music: GainParam = null
## SynthSoundName -> AudioStream.
var _synth: Dictionary = {}
## Sounds the story adds (the One-Dog Band) and their rendered buffers.
var _added: Dictionary = {}
var _added_buffers: Dictionary = {}
## FileSoundName -> Clip.
var _files: Dictionary = {}
var _last_played: Dictionary = {}
## SoundName -> "pending" or its Voice (the TS's { src, gain } | 'pending').
var _loops: Dictionary = {}
## FileMusicTrack -> AudioStreamPlayer (the TS's HTMLAudioElement).
var _elements: Dictionary = {}
## Where each recorded track is: the title's and the walk's, plus what add_music adds (the story's).
var _music_files: Dictionary = Files.MUSIC_FILES.duplicate()
var _medieval: AudioStream = null
var _track: String = "intro"
var _music_source: AudioStreamPlayer = null
var _playing_element: AudioStreamPlayer = null
var _want_music: bool = false
var _duck: float = 1.0
var _settings: Settings
## Godot: the effects' players (the TS makes a node per sound and drops it), each held by its Voice while it is
## scheduled or sounds (player -> Voice), and the voices waiting for their time on the logic clock.
var _pool: Array[AudioStreamPlayer] = []
var _holder: Dictionary = {}
var _scheduled: Array[Voice] = []
## Godot: the players paused while the app is in the background (the TS suspends the context).
var _suspended: Array[AudioStreamPlayer] = []


func _init(settings: Settings) -> void:
	_settings = settings
	name = "AudioEngine"
	# (The TS unlocks on the first pointerdown or keydown and follows the page's visibility: Godot needs no gesture,
	# and the app's background and foreground come as notifications: _notification.)
	# Where sound may start without a tap (the Android app: Capacitor's WebView drops the gesture
	# requirement), start now so the intro music plays as soon as the title appears.
	if AudioEngine.autoplay_allowed():
		unlock()


## The TS's `ready` getter (Node has a `ready` signal).
func is_ready() -> bool:
	return _ctx != null and _ctx.state == "running"


func unlock() -> void:
	# Godot: automation's lock (above).
	if locked:
		return
	if _ctx == null:
		_ctx = Ctx.new()
		_master = GainParam.for_bus("Master")
		_sfx = GainParam.for_bus("SFX")
		_music = GainParam.for_bus("Music")
		# Levels changed before the first tap apply from the first sound.
		var g: BusGains = _gains()
		_master.set_value(g.master)
		_sfx.set_value(g.sfx)
		_music.set_value(g.music)
		# (The SFX and Music buses send to Master: default_bus_layout.tres.)
		_load_files()
	if _ctx.state != "running":
		_resume()
	# Media elements may only start from a gesture: retry the wanted track now.
	_ensure_music_playing()


## Fetches and decodes every recorded sound effect (small files). Godot: loaded at once (synchronous).
func _load_files() -> void:
	for sound_name: String in Files.SOUND_FILES:
		var buffer: AudioStream = AudioEngine._load_stream(Files.SOUND_FILES[sound_name])
		if buffer == null:
			push_warning("[audio] could not load %s" % sound_name)
			continue
		_files[sound_name] = Clip.new(buffer, AudioEngine.leading_silence(int(Files.FIRST_LOUD.get(sound_name, -1)), Files.TRIM_RATE))
	# A loop asked for before its file was ready starts now.
	for loop_name: String in _loops.keys():
		if _loops[loop_name] is String:
			_start_loop(loop_name)


## SOUND on/off, MUSIC and SOUNDS (Game.update_settings): every bus fades to its new gain.
func apply_settings(s: Settings) -> void:
	_settings = s
	if _ctx == null or _master == null or _sfx == null or _music == null:
		return
	var g: BusGains = _gains()
	_master.set_target_at_time(g.master, 0.02)
	_sfx.set_target_at_time(g.sfx, 0.02)
	_music.set_target_at_time(g.music, 0.02)


## The buses' gains now (settings, track, ducking).
func _gains() -> BusGains:
	return AudioEngine.bus_gains(_settings, _track, _duck)


## Adds sounds to the game's (StoryFlow: the One-Dog Band's, core/audio/band_sounds.gd; the beat games',
## beat_sounds.gd). `defs`: {AddedSoundName: AddedSound}.
func add_sounds(defs: Dictionary) -> void:
	for sound_name: String in defs:
		_added[sound_name] = defs[sound_name]


## The audio clock (seconds) while sound can play, for notes scheduled ahead (the band's funk
## loop); null before the first tap or while the app is in the background. Godot: the logic clock.
var clock: Variant:
	get:
		return _ctx.current_time if _ctx != null and _ctx.state == "running" else null


## An added sound's buffer: rendered once; one made from a recorded sound once that is decoded.
## Godot: the WAV bake_sounds.gd rendered from it (a DerivedSound's from the decoded file, at the rate of that decode;
## its stand-in as <name>_fallback.wav).
func _added_buffer(sound_name: String) -> AudioStream:
	var ctx: Ctx = _ctx
	var def: Variant = _added.get(sound_name)
	if ctx == null or def == null:
		return null
	var buf: AudioStream = _added_buffers.get(sound_name)
	if buf != null:
		return buf
	var final: bool = true
	# (Type-only knowledge of the story's sound modules: the Green Zone test edition never loads them. A DerivedSound
	# is the Dictionary with `from`.)
	if def is Dictionary and (def as Dictionary).has("from"):
		var clip: Clip = _files.get((def as Dictionary)["from"])
		if clip != null:
			buf = _baked(sound_name)
		else:
			# Not decoded yet: the stand-in this once, the real one when it is.
			buf = _baked(sound_name + "_fallback")
			final = false
	else:
		buf = _baked(sound_name)
	if final and buf != null:
		_added_buffers[sound_name] = buf
	return buf


func _buffer(sound_name: String) -> Clip:
	if _added.has(sound_name):
		var buffer: AudioStream = _added_buffer(sound_name)
		return Clip.new(buffer, 0.0) if buffer != null else null
	if Files.SOUND_FILES.has(sound_name):
		return _files.get(sound_name)
	var buf: AudioStream = _synth.get(sound_name)
	if buf == null and _ctx != null:
		# The TS renders SOUNDS[name] here; a name that is none throws.
		if not Patches.SOUNDS.has(sound_name):
			push_error("[audio] no sound %s" % sound_name)
			return null
		buf = _baked(sound_name)
		if buf != null:
			_synth[sound_name] = buf
	return Clip.new(buf, 0.0) if buf != null else null


## Plays a sound effect. `delay` in seconds; `volume` multiplies the file's own trim.
## `always`: a cue that must be heard even right after the same sound (not throttled).
## `opts`: {volume?, rate?, delay?, always?}.
func play(sound_name: String, opts: Dictionary = {}) -> Voice:
	var ctx: Ctx = _ctx
	# Muted or SOUNDS: OFF would play it at gain 0: skip the nodes altogether.
	if ctx == null or _sfx == null or _settings.muted or _settings.sounds <= 0.0 or ctx.state != "running":
		return null
	var now: float = ctx.current_time
	if not AudioEngine._truthy(opts.get("always")) and now - float(_last_played.get(sound_name, -1.0)) < 0.045:
		return null
	_last_played[sound_name] = now
	var clip: Clip = _buffer(sound_name)
	if clip == null:
		return null
	var src: AudioStreamPlayer = _take_player()
	src.stream = clip.buffer
	src.pitch_scale = AudioEngine._opt(opts, "rate", 1.0)
	var g: GainParam = GainParam.for_player(src)
	g.set_value(AudioEngine._opt(opts, "volume", 1.0) * float(Config.AUDIO.FILE_GAIN.get(sound_name, 1.0)))
	var voice: Voice = Voice.new(self, src, g, now + AudioEngine._opt(opts, "delay", 0.0), clip.offset)
	_schedule(voice)
	return voice


## Starts (or keeps) a looping recorded sound, e.g. the siren while under attack. `opts`: {volume?, delay?}.
func loop(sound_name: String, opts: Dictionary = {}) -> void:
	if _loops.has(sound_name):
		return
	_loops[sound_name] = "pending"
	_loop_opts[sound_name] = opts
	if _ctx != null and _files.has(sound_name):
		_start_loop(sound_name)


var _loop_opts: Dictionary = {}


func _start_loop(sound_name: String) -> void:
	var ctx: Ctx = _ctx
	var clip: Clip = _files.get(sound_name)
	if ctx == null or _sfx == null or clip == null or not (_loops.get(sound_name) is String):
		return
	var opts: Dictionary = _loop_opts.get(sound_name, {})
	var src: AudioStreamPlayer = _take_player()
	# src.loop = true; loopStart = the clip's offset; loopEnd = its duration.
	src.stream = AudioEngine._looping(clip.buffer, clip.offset)
	src.pitch_scale = 1.0
	var gain: GainParam = GainParam.for_player(src)
	gain.set_value(AudioEngine._opt(opts, "volume", 1.0) * float(Config.AUDIO.FILE_GAIN.get(sound_name, 1.0)))
	var voice: Voice = Voice.new(self, src, gain, ctx.current_time + AudioEngine._opt(opts, "delay", 0.0), clip.offset)
	_loops[sound_name] = voice
	_schedule(voice)


func stop_loop(sound_name: String) -> void:
	var l: Variant = _loops.get(sound_name)
	_loops.erase(sound_name)
	if l == null or l is String or _ctx == null:
		return
	_stop_voice(l, 0.08, 0.4)


func stop_all_loops() -> void:
	for sound_name: String in _loops.keys():
		stop_loop(sound_name)


func start_music() -> void:
	_want_music = true
	_ensure_music_playing()


func stop_music() -> void:
	_want_music = false
	_stop_current()


func _stop_current() -> void:
	if _music_source != null:
		# (The TS's source is stopped and dropped; its player is freed: a new one plays the loop from the top. Godot:
		# one paused in the background is forgotten first, so that _resume never meets a freed player.)
		_music_source.stop()
		_suspended.erase(_music_source)
		_music_source.free()
	_music_source = null
	if _playing_element != null:
		AudioEngine._pause_element(_playing_element)
		_playing_element = null


## Lowers the music (e.g. 0.4 during "under attack" or the pause menu).
func set_duck(amount: float) -> void:
	if absf(amount - _duck) < 0.01:
		return
	_duck = amount
	if _music != null and _ctx != null:
		_music.set_target_at_time(_gains().music, 0.15)


## Switches the music: 'intro' (reading screens), a level's own track, 'medieval' (synthesized; no level plays it now).
func set_track(track: String) -> void:
	if track == _track:
		return
	var was_playing: bool = _music_source != null or _playing_element != null
	_stop_current()
	_track = track
	if _music != null and _ctx != null:
		_music.set_target_at_time(_gains().music, 0.05)
	if was_playing or _want_music:
		_ensure_music_playing()


## Where the music file now playing is heard (seconds into it, less the output latency), for
## visuals kept on its beat (the title's disco lights); null when no file plays (before the first
## tap, stopped, or the synthesized track).
func music_position() -> MusicPosition:
	var el: AudioStreamPlayer = _playing_element
	# (el.paused, or readyState < 2: nothing heard yet.)
	if el == null or el.stream_paused or not el.playing:
		return null
	# Godot: the position of the last mix plus the time since, less the output's latency (the TS's baseLatency +
	# outputLatency).
	var latency: float = AudioServer.get_output_latency()
	return MusicPosition.new(_track, el.get_playback_position() + AudioServer.get_time_since_last_mix() - latency)


## Adds recorded tracks to the title's and the walk's (StoryFlow: the story's, core/audio/story_music.gd).
func add_music(music_files: Dictionary) -> void:
	for track: String in music_files:
		_music_files[track] = music_files[track]


## The music for a new screen: switches to `track` (the same track keeps playing where it is),
## lifts any ducking and starts the music if it was stopped. Pause menus and the siren duck with
## set_duck alone.
func play_track(track: String) -> void:
	set_track(track)
	set_duck(1.0)
	start_music()


func _ensure_music_playing() -> void:
	var ctx: Ctx = _ctx
	if ctx == null or _music == null or not _want_music or _music_source != null or _playing_element != null:
		return
	if _track == "medieval":
		if _medieval == null:
			var baked: AudioStream = _baked("medieval")
			if baked == null:
				return
			_medieval = AudioEngine._looping(baked, 0.0)
		var src: AudioStreamPlayer = AudioStreamPlayer.new()
		src.stream = _medieval
		src.bus = "Music"
		add_child(src)
		if src.is_inside_tree():
			src.play()
		_music_source = src
		return
	var el: AudioStreamPlayer = _elements.get(_track)
	if el == null:
		# A track nobody added (a story track in the Green Zone test edition, which never plays one): silence.
		var url: Variant = _music_files.get(_track)
		if url == null or url == "":
			return
		var stream: AudioStream = AudioEngine._load_stream(url)
		if stream == null:
			push_warning("[audio] could not load the music %s" % _track)
			return
		el = AudioStreamPlayer.new()
		# el.loop = true; el.preload = 'auto' (Godot: the stream is loaded whole).
		el.stream = AudioEngine._looping(stream, 0.0)
		el.bus = "Music"
		# Per-track loudness trim (the level tracks are mastered louder than the Green Zone's).
		el.volume_linear = float(Config.AUDIO.MUSIC_FILE_GAIN.get(_track, 1.0))
		add_child(el)
		_elements[_track] = el
	# Each track picks up where it was paused: switching between the intro (reading screens) and
	# the level's music does not restart either from the top.
	_playing_element = el
	var playing: AudioStreamPlayer = el
	if not AudioEngine._play_element(el):
		# Not allowed yet (no gesture): the next unlock() retries. Godot: not in the scene tree yet: _ready retries.
		if _playing_element == playing:
			_playing_element = null


# --- Godot: the parts WebAudio and the page do ---------------------------------------------------------------------

## True in the native app, or in a browser that says audio may start without a user gesture. Godot: always (the web
## export resumes its own AudioContext on the first input), unless automation locked the engine.
static func autoplay_allowed() -> bool:
	return not locked


## engine.ts's leadingSilence: seconds before the first sample louder than AUDIO.TRIM_LEVEL, from that sample's index
## (`first_loud`, -1: none) in the file decoded at `rate` (Files.FIRST_LOUD, Files.TRIM_RATE).
static func leading_silence(first_loud: int, rate: float) -> float:
	if first_loud < 0:
		return 0.0
	return JsMath.max(0.0, float(first_loud) / rate - 0.01)


## Every sound this engine can play now, by name (the DEBUG menu's SOUNDS): the synthesized ones, the recorded ones,
## then those added (add_sounds).
func sound_names() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for n: String in Patches.SOUNDS:
		out.append(n)
	for n: String in Files.SOUND_FILES:
		out.append(n)
	for n: String in _added:
		out.append(n)
	return out


## Every music track it can play now (the DEBUG menu's SOUNDS): the recorded ones (add_music's too), then 'medieval'.
func track_names() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for n: String in _music_files:
		out.append(n)
	out.append("medieval")
	return out


## The track the engine is on (the TS's private `track`, read by the tests and the DEBUG menu), whether it wants the
## music, and the ducking.
func current_track() -> String:
	return _track


func wants_music() -> bool:
	return _want_music


func duck_amount() -> float:
	return _duck


## The buses' gains now and their targets (the TS tests read the GainNodes' values).
func bus_values() -> BusGains:
	if _master == null:
		return null
	return BusGains.new(_master.value, _music.value, _sfx.value)


func bus_targets() -> BusGains:
	if _master == null:
		return null
	return BusGains.new(_master.target, _music.target, _sfx.target)


## Moves the logic clock by `dt` (Game's fixed step) while the context runs, and starts the voices whose time came.
func update(dt: float) -> void:
	var ctx: Ctx = _ctx
	if ctx == null or ctx.state != "running":
		return
	ctx.current_time += dt
	if _scheduled.is_empty():
		return
	var due: Array[Voice] = []
	for v: Voice in _scheduled:
		if v.at <= ctx.current_time:
			due.append(v)
	for v: Voice in due:
		_scheduled.erase(v)
		_start(v)


func _ready() -> void:
	# The music asked for before the engine was in the tree starts now (the TS: the next unlock retries). The medieval
	# loop's source was made then and kept (the TS's source starts at once, whatever the gestures): it starts here.
	if _music_source != null and not _music_source.playing and _ctx != null and _ctx.state == "running":
		_music_source.play()
	_ensure_music_playing()


func _process(delta: float) -> void:
	_follow(delta)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_visibility(true)
		NOTIFICATION_APPLICATION_RESUMED:
			_visibility(false)


## The TS's document 'visibilitychange' listener.
func _visibility(hidden: bool) -> void:
	if _ctx == null:
		hidden_changed.emit(hidden)
		return
	if hidden:
		if _playing_element != null:
			AudioEngine._pause_element(_playing_element)
		_suspend()
	else:
		_resume()
		if _playing_element != null and _want_music:
			AudioEngine._play_element(_playing_element)
	hidden_changed.emit(hidden)


## ctx.suspend(): the clock stops and so does every sound, where it is. (Twice in a row is once, as for the TS's
## context: the players paused the first time stay listed for _resume.)
func _suspend() -> void:
	_ctx.state = "suspended"
	for child: Node in get_children():
		var p: AudioStreamPlayer = child as AudioStreamPlayer
		if p != null and p.has_stream_playback() and not p.stream_paused:
			p.stream_paused = true
			_suspended.append(p)


## ctx.resume().
func _resume() -> void:
	_ctx.state = "running"
	for p: AudioStreamPlayer in _suspended:
		if is_instance_valid(p) and p.has_stream_playback():
			p.stream_paused = false
	_suspended.clear()


## The gains follow their targets over a frame of `dt` seconds; voices being stopped stop when their time is up.
func _follow(dt: float) -> void:
	if _ctx == null or _ctx.state != "running":
		return
	_master.follow(dt)
	_sfx.follow(dt)
	_music.follow(dt)
	for v: Voice in _holder.values():
		if not v.started:
			continue
		v.gain.follow(dt)
		if v.stop_left >= 0.0:
			v.stop_left -= dt
			if v.stop_left <= 0.0:
				v.player.stop()
				_release(v)


## A free player of the pool (one more when all are busy), on the SFX bus.
func _take_player() -> AudioStreamPlayer:
	for p: AudioStreamPlayer in _pool:
		if not _holder.has(p):
			return p
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = "SFX"
	player.finished.connect(_on_finished.bind(player))
	add_child(player)
	_pool.append(player)
	return player


## A voice takes its player, and starts now or at its time on the logic clock.
func _schedule(v: Voice) -> void:
	_holder[v.player] = v
	if v.at <= _ctx.current_time:
		_start(v)
	else:
		_scheduled.append(v)


func _start(v: Voice) -> void:
	v.started = true
	if v.player.is_inside_tree():
		v.player.play(v.from)
	else:
		# Outside the scene tree nothing sounds (a unit test): done at once.
		_release(v)


func _release(v: Voice) -> void:
	v.done = true
	if _holder.get(v.player) == v:
		_holder.erase(v.player)


func _on_finished(p: AudioStreamPlayer) -> void:
	var v: Voice = _holder.get(p)
	if v != null:
		_release(v)


## A voice's (or a loop's) stop: its gain to 0 with `time_constant`, its player stopped `after` seconds later; one
## still waiting for its time never starts.
func _stop_voice(v: Voice, time_constant: float, after: float) -> void:
	if v.done:
		return
	if not v.started:
		_scheduled.erase(v)
		_release(v)
		return
	v.gain.set_target_at_time(0.0, time_constant)
	v.stop_left = after


## A synthesized sound's WAV (bake_sounds.gd), or null (an error: not baked).
func _baked(sound_name: String) -> AudioStream:
	var path: String = BAKED + sound_name + ".wav"
	if not ResourceLoader.exists(path):
		push_error("[audio] %s is not baked (npm run godot:sounds)" % path)
		return null
	return load(path) as AudioStream


## A recorded file, or null when it is not there (godot/art/ is copied by npm run godot:prepare).
static func _load_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as AudioStream


## A copy of `stream` that loops from `offset` seconds to its end (the TS's loop, loopStart and loopEnd).
static func _looping(stream: AudioStream, offset: float) -> AudioStream:
	var copy: AudioStream = stream.duplicate()
	if copy is AudioStreamMP3:
		(copy as AudioStreamMP3).loop = true
		(copy as AudioStreamMP3).loop_offset = offset
	elif copy is AudioStreamWAV:
		var wav: AudioStreamWAV = copy
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = floori(offset * float(wav.mix_rate))
		# (Godot-only: the stream's frames, its length in seconds times its rate.)
		wav.loop_end = int(JsMath.round(wav.get_length() * float(wav.mix_rate)))
	elif copy is AudioStreamOggVorbis:
		(copy as AudioStreamOggVorbis).loop = true
		(copy as AudioStreamOggVorbis).loop_offset = offset
	return copy


## el.play(): a track paused in place goes on where it was; false when it may not play (outside the scene tree).
static func _play_element(el: AudioStreamPlayer) -> bool:
	if not el.is_inside_tree():
		return false
	if el.has_stream_playback() and el.stream_paused:
		el.stream_paused = false
	else:
		el.play()
	return true


## el.pause().
static func _pause_element(el: AudioStreamPlayer) -> void:
	if el.has_stream_playback():
		el.stream_paused = true


## `opts.key ?? fallback` for a number.
static func _opt(opts: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = opts.get(key)
	return fallback if v == null else float(v)


## A JS value's truthiness (an option's `always`).
static func _truthy(v: Variant) -> bool:
	if v == null:
		return false
	if v is bool:
		return v
	if v is int or v is float:
		return float(v) != 0.0 and not is_nan(float(v))
	if v is String:
		return v != ""
	return true
