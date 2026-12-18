## New, no TS twin (phase 11, step C): the beat games' press-to-sound measure, a development tool
## (`--runner=latency [--presses=N]`, under Xvfb or headless: `godot --headless --path godot -- --runner=latency`). The game's own real-time loop runs
## again (Runner stops it) at 60 frames a second, as a phone's display paces it; a probe scene does what RhythmGame.update
## does with a finger (SvInput.consume_presses at the logic step, then AudioEngine.play of the beat's sound in the same
## step) on an unlocked engine standing in for the game's locked one; a thread puts a touch down on the canvas at random
## wall-clock times (InputEventScreenTouch through Input.parse_input_event, as the OS hands one to the engine), one at a
## time. Each press is timed from the moment it is handed to the engine to (1) the logic step that consumes it and (2)
## the play() call, plus (3) the time to the audio server's next mix at that moment (when the player starts mixing) and
## (4) the output latency the driver reports. The judging of the beat games stays on the game clock (the step), as the
## TS's: this measures what a player hears, not what is judged. Prints one line per measure and the summary.
class_name LatencyRunner
extends Runner

## Presses measured when `--presses` is not given.
const DEFAULT_PRESSES: int = 200

var _mutex: Mutex = Mutex.new()
## Wall-clock time (us) each press was handed to the engine, by index; -1 until then.
var _sent: PackedInt64Array = PackedInt64Array()
## How many presses the probe scene consumed so far (the thread waits for each before the next).
var _consumed: int = 0
var _stop: bool = false


## The probe: every logic step, the presses consumed as RhythmGame consumes them, each answered by a sound at once.
class Probe extends SvScene:
	var _runner: WeakRef
	var _game: Game
	## [step usec, play usec, time to next mix (s), output latency (s)] per press.
	var rows: Array = []

	func _init(p_runner: LatencyRunner, p_game: Game) -> void:
		_runner = weakref(p_runner)
		_game = p_game
		kind = "LatencyProbe"
		root = Node2D.new()

	func update(_dt: float) -> void:
		var taps: Array[InputTypes.Tap] = _game.input.consume_presses()
		if taps.is_empty():
			return
		var at_step: int = Time.get_ticks_usec()
		_game.audio.play("treat")
		var at_play: int = Time.get_ticks_usec()
		rows.append([at_step, at_play, AudioServer.get_time_to_next_mix(), AudioServer.get_output_latency()])
		var r: LatencyRunner = _runner.get_ref() as LatencyRunner
		if r != null:
			r.consumed(taps.size())


func consumed(n: int) -> void:
	_mutex.lock()
	_consumed += n
	_mutex.unlock()


func run() -> bool:
	var presses: int = DEFAULT_PRESSES
	var n_text: Variant = JsUrl.search_param(JsLocation.search(), "presses")
	if n_text is String and n_text != "":
		presses = int(n_text)
	_sent.resize(presses)
	_sent.fill(-1)
	# An unlocked engine standing in for the game's locked one (as the smoke's sounds group), the sounds at full level.
	game.update_settings(func(p: Settings) -> void:
		p.muted = false
		p.sounds = 1.0)
	var locked_engine: AudioEngine = game.audio
	var was_locked: bool = AudioEngine.locked
	AudioEngine.locked = false
	var engine: AudioEngine = AudioEngine.new(game.settings)
	AudioEngine.locked = was_locked
	game.add_child(engine)
	game.audio = engine
	var probe: Probe = Probe.new(self, game)
	game.scenes.push(probe)
	# The real-time loop at a phone's 60 frames a second.
	Engine.max_fps = 60
	game.loop.start()
	var tree: SceneTree = Runner.tree_of()
	for k: int in 30:
		await tree.process_frame
	var thread: Thread = Thread.new()
	thread.start(_send.bind(presses))
	var waited: int = 0
	while _consumed_count() < presses and waited < presses * 120 + 600:
		await tree.process_frame
		waited += 1
	_mutex.lock()
	_stop = true
	_mutex.unlock()
	thread.wait_to_finish()
	game.loop.stop()
	Engine.max_fps = 0
	game.audio = locked_engine
	game.remove_child(engine)
	engine.queue_free()
	return _report(probe.rows, presses)


func _consumed_count() -> int:
	_mutex.lock()
	var n: int = _consumed
	_mutex.unlock()
	return n


## The thread: a touch down (and up) at the canvas's middle, at a random wall-clock time 120 to 220 ms after the last
## one was consumed, so it falls anywhere within a frame.
func _send(presses: int) -> void:
	var size: Vector2i = Game.window_size()
	var at: Vector2 = Vector2(size.x / 2.0, size.y / 2.0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new() # lint-ok: a measuring tool's own timing, no game draw
	rng.seed = 11 # lint-ok: the tool's own timing
	for k: int in presses:
		OS.delay_usec(120000 + rng.randi_range(0, 100000)) # lint-ok: the tool's own timing
		var down: InputEventScreenTouch = InputEventScreenTouch.new()
		down.index = 0
		down.position = at
		down.pressed = true
		_mutex.lock()
		_sent[k] = Time.get_ticks_usec()
		_mutex.unlock()
		Input.parse_input_event(down)
		var up: InputEventScreenTouch = InputEventScreenTouch.new()
		up.index = 0
		up.position = at
		up.pressed = false
		OS.delay_usec(30000)
		Input.parse_input_event(up)
		# Wait for the probe to consume it before the next.
		while true:
			_mutex.lock()
			var done: bool = _consumed > k or _stop
			_mutex.unlock()
			if done:
				break
			OS.delay_usec(1000)
		_mutex.lock()
		var stop: bool = _stop
		_mutex.unlock()
		if stop:
			return


func _report(rows: Array, presses: int) -> bool:
	if rows.size() < presses:
		return fail("latency: %d of %d presses consumed" % [rows.size(), presses])
	var to_step: PackedFloat64Array = PackedFloat64Array()
	var to_play: PackedFloat64Array = PackedFloat64Array()
	var to_mix: PackedFloat64Array = PackedFloat64Array()
	var output: float = 0.0
	for k: int in presses:
		var row: Array = rows[k]
		var sent: int = _sent[k]
		to_step.append((int(row[0]) - sent) / 1000.0)
		to_play.append((int(row[1]) - sent) / 1000.0)
		to_mix.append(float(row[2]) * 1000.0)
		output = float(row[3]) * 1000.0
	print("latency: driver %s, mix rate %d Hz, output latency %.1f ms (project setting %d ms), %d presses" % [
		AudioServer.get_driver_name() if AudioServer.has_method("get_driver_name") else "?",
		AudioServer.get_mix_rate(), output, int(ProjectSettings.get_setting("audio/driver/output_latency", 15)), presses])
	_print_stats("press -> logic step", to_step)
	_print_stats("press -> play()", to_play)
	_print_stats("play() -> next mix", to_mix)
	var total: PackedFloat64Array = PackedFloat64Array()
	for k: int in presses:
		total.append(to_play[k] + to_mix[k] + output)
	_print_stats("press -> sound out (play + next mix + output latency)", total)
	return true


static func _print_stats(label: String, v: PackedFloat64Array) -> void:
	var s: PackedFloat64Array = v.duplicate()
	s.sort() # lint-ok: a measuring tool's own numbers, no TS twin
	var sum: float = 0.0
	for x: float in s:
		sum += x
	print("latency: %s: min %.2f, mean %.2f, median %.2f, 95th %.2f, max %.2f ms" % [label, s[0], sum / s.size(),
		s[int(s.size() * 0.5)], s[int(s.size() * 0.95)], s[s.size() - 1]])
