## Port of src/ui/story/band/loopPlayer.ts
## Plays the One-Dog Band's funk loop (systems/story/funk_loop.gd) through the AudioEngine: notes
## scheduled a little ahead on the audio clock (or, before sound can play, kept on the frame's
## time, so the drawings still move in time with the sound off). One loop at a time: starting one
## stops any other. It stops, notes already scheduled included, when told to (leaving the Book)
## or when the app goes to the background; coming back finds it stopped, never playing twice.
##
## Godot: the TS's `document` 'visibilitychange' listener is the engine's Godot-only signal `hidden_changed(hidden)`
## (AudioEngine emits it from `_visibility`: only the app going to the background, as the page's visibility; a window's
## focus loss does not), connected to the bound method `_on_visibility` in `start` and disconnected in `stop` (a DOM
## listener added twice is one, removed when absent is nothing: both guarded). The private `loop`, `t`, `origin`,
## `voices`, `ahead`, `audio` are `_loop`, `_t`, `_origin` (a float, or null: the frame's time), `_voices` (inner
## `Sounding`: the TS's `{ voice, time }`), `_ahead`, `_audio`; the getters `playing`, `beat` are read-only properties
## (`beat` an inner `Beat`: n, phase); `isOn`, `isAsked` are `is_on`, `is_asked`.
class_name LoopPlayer
extends RefCounted


## A voice handed to the audio and the time of its note (the TS's `{ voice, time }`).
class Sounding:
	extends RefCounted
	var voice: AudioEngine.Voice
	var time: float

	func _init(p_voice: AudioEngine.Voice, p_time: float) -> void:
		voice = p_voice
		time = p_time


## The beat now and how far into it (the TS's `{ n, phase }`).
class Beat:
	extends RefCounted
	var n: float
	var phase: float

	func _init(p_n: float, p_phase: float) -> void:
		n = p_n
		phase = p_phase


static var current: LoopPlayer = null
var _loop: FunkLoop = null
## Seconds since the loop's first note (negative before it).
var _t: float = 0.0
## The audio clock at the first note, or null: the loop keeps the frame's time.
var _origin: Variant = null
var _voices: Array[Sounding] = []
## Notes handed to the audio, not yet reached (the pads strike when they are).
var _ahead: Array[FunkLoop.DueNote] = []
var _audio: AudioEngine


## The TS's `onVisibility` (`if (document.hidden) this.stop()`): the engine's `hidden_changed`.
func _on_visibility(hidden: bool) -> void:
	if hidden:
		stop()


func _init(audio: AudioEngine) -> void:
	_audio = audio


var playing: bool:
	get:
		return _loop != null


## The beat now (for the drummer's pulse), and how far into it (0-1).
var beat: Beat:
	get:
		if _loop == null or _t < 0:
			return Beat.new(-1, 0)
		var length: float = _loop.step_seconds * 4
		return Beat.new(floorf(_t / length), JsMath.rem(_t, length) / length)


func start() -> void:
	if LoopPlayer.current != null:
		LoopPlayer.current.stop()
	LoopPlayer.current = self
	_loop = FunkLoop.from_bpm(Config.STORY.BAND.BPM, int(Config.STORY.BAND.STEPS))
	var clock: Variant = _audio.clock
	_origin = null if clock == null else float(clock) + Config.STORY.BAND.LEAD
	_t = -Config.STORY.BAND.LEAD
	_voices = []
	_ahead = []
	if not _audio.hidden_changed.is_connected(_on_visibility):
		_audio.hidden_changed.connect(_on_visibility)


## Stops: every note still sounding or scheduled is silenced.
func stop() -> void:
	for v: Sounding in _voices:
		v.voice.stop()
	_voices = []
	_ahead = []
	_loop = null
	if _audio.hidden_changed.is_connected(_on_visibility):
		_audio.hidden_changed.disconnect(_on_visibility)
	if LoopPlayer.current == self:
		LoopPlayer.current = null


func toggle(part: String) -> void:
	if _loop != null:
		_loop.toggle(part)


func is_on(part: String) -> bool:
	return _loop.is_on(part) if _loop != null else false


func is_asked(part: String) -> bool:
	return _loop.is_asked(part) if _loop != null else false


## Schedules what is coming and returns the notes reached since the last call (to strike the pads).
func update(dt: float) -> Array[FunkLoop.DueNote]:
	var loop: FunkLoop = _loop
	if loop == null:
		return []
	if _origin != null:
		var clock: Variant = _audio.clock
		# The audio stopped under it (backgrounded): stop with it.
		if clock == null:
			stop()
			return []
		_t = float(clock) - float(_origin)
	else:
		_t += dt
	for n: FunkLoop.DueNote in loop.due(_t + Config.STORY.BAND.LOOKAHEAD):
		# A note already well behind (the frames stalled) is let go, not played late with the rest.
		if n.time < _t - Config.STORY.BAND.LOOKAHEAD:
			continue
		var voice: AudioEngine.Voice = _audio.play(BandSounds.BAND_SOUND[n.part], {"delay": JsMath.max(0.0, n.time - _t),
			"always": true, "rate": n.rate if n.rate != null else 1.0, "volume": n.volume if n.volume != null else 1.0})
		if voice != null:
			_voices.push_back(Sounding.new(voice, n.time))
		_ahead.push_back(n)
	# A note is let go once it has had a second to sound (the longest is under that).
	var kept: Array[Sounding] = []
	for v: Sounding in _voices:
		if v.time > _t - 1:
			kept.push_back(v)
	_voices = kept
	var reached: Array[FunkLoop.DueNote] = []
	var still: Array[FunkLoop.DueNote] = []
	for n: FunkLoop.DueNote in _ahead:
		if n.time <= _t:
			reached.push_back(n)
	for n: FunkLoop.DueNote in _ahead:
		if n.time > _t:
			still.push_back(n)
	_ahead = still
	return reached
