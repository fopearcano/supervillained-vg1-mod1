## Port of src/core/app/loop.ts
## The fixed-step loop: `FixedStep` (pure, tested: godot/tests/unit/test_core.gd) and `GameLoop`, its driver. The TS
## drives it with requestAnimationFrame; here `Game._process(delta)` calls `GameLoop.tick(delta)` once a frame while
## the loop runs (godot/CLAUDE.md, rule 8: logic only from this fixed step).
##
## Renamed: the TS's private `running` is readable here (`running`, Game and the runners read it); the TS's result
## object `{ steps, alpha }` is the inner class `Advance`; `stepNow` is `step_now`.
class_name Loop
extends RefCounted

## What `FixedStep.advance` returns: how many logic steps to run and the interpolation alpha.
class Advance:
	extends RefCounted
	var steps: int = 0
	var alpha: float = 0.0

	func _init(p_steps: int, p_alpha: float) -> void:
		steps = p_steps
		alpha = p_alpha

## Fixed-timestep accumulator. Pure (no DOM) so it can be unit-tested.
## Returns how many logic steps to run for a frame and the interpolation alpha for rendering.
class FixedStep:
	extends RefCounted
	var _acc: float = 0.0
	var step: float
	var max_frame: float
	var max_steps: float

	func _init(p_step: float = Config.LOOP.STEP, p_max_frame: float = Config.LOOP.MAX_FRAME,
			p_max_steps: float = Config.LOOP.MAX_STEPS) -> void:
		step = p_step
		max_frame = p_max_frame
		max_steps = p_max_steps

	func advance(elapsed_seconds: float) -> Advance:
		_acc += JsMath.min(JsMath.max(elapsed_seconds, 0.0), max_frame)
		var steps: int = 0
		while _acc >= step and steps < max_steps:
			_acc -= step
			steps += 1
		# Drop the backlog if we are too far behind (prevents the spiral of death).
		if steps == max_steps and _acc >= step:
			_acc = 0.0
		return Advance.new(steps, _acc / step)

	func reset() -> void:
		_acc = 0.0

## The frame driver around FixedStep (the TS's requestAnimationFrame loop: `tick` is one frame's callback).
class GameLoop:
	extends RefCounted
	var _fixed: FixedStep = FixedStep.new()
	var _running: bool = false
	var _update: Callable
	var _render: Callable

	## Whether the loop runs (start, until stop): Game calls `tick` only then.
	var running: bool:
		get:
			return _running

	## `update(dt)` runs a logic step; `render(alpha, frame_dt)` draws a frame.
	func _init(update: Callable, render: Callable) -> void:
		_update = update
		_render = render

	func start() -> void:
		if _running:
			return
		_running = true
		_fixed.reset()

	## One frame (the TS's requestAnimationFrame callback, `elapsed` its time since the last one, in seconds: Godot's
	## `_process` delta).
	func tick(elapsed: float) -> void:
		if not _running:
			return
		var r: Advance = _fixed.advance(elapsed)
		for k: int in r.steps:
			_update.call(_fixed.step)
		_render.call(r.alpha, JsMath.min(JsMath.max(elapsed, 0.0), Config.LOOP.MAX_FRAME))

	func stop() -> void:
		_running = false

	## Runs `n` logic steps synchronously, then one render (used by automated tests/screenshots).
	## `step_now(0)` only draws: the render gets no frame time either, so the clocks that run in
	## render (the radar's sweep, the HUD's blinks, the wind in the tall grass, the water) stand
	## still and a screenshot taken with it changes nothing the next steps show.
	func step_now(n: int) -> void:
		for k: int in n:
			_update.call(_fixed.step)
		_render.call(1.0, _fixed.step if n > 0 else 0.0)
