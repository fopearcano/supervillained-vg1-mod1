## Port of src/core/scene/transition.ts
class_name ScreenTransition
extends RefCounted
## Full-screen glitch transition (RGB split + slices + flash). The callback runs at the midpoint,
## hidden by the strongest glitch frame. The filter is attached to the stage only while running.
##
## Godot: the stage is the node Game hands over, the TextureRect that shows the logical view at its integer scale
## (Game.present); the filter is its `material` while running (the TS `stage.filters = [filter]`), null after (the
## TS `[]`). The shader works in logical pixels (godot/shaders/glitch.gdshader), so its rows stay logical rows at any
## scale. A midpoint is a Callable; an empty one stands for the TS null.

var _filter: GlitchFilter = GlitchFilter.new()
var _t: float = 0.0
var _dur: float = 0.0
var _mid: Callable = Callable()
var _running: bool = false
var _flash_amount: float = 0.6
var _stage: CanvasItem


func _init(stage: CanvasItem) -> void:
	_stage = stage


var busy: bool:
	get:
		return _running


## Running, with its midpoint (usually a change of scene) still to come.
var swapping: bool:
	get:
		return _running and not _mid.is_null()


## The TS sets the stage's filterArea to (0, 0, w, h): the filter's input is the logical view, w x h logical pixels.
func resize(w: float, h: float) -> void:
	_filter.set_input_size(w, h)


## Plays a glitch burst; `mid` runs halfway through (e.g. swap scenes). A transition started
## while another one's midpoint is still pending runs that midpoint first. It is taken off
## before it runs: midpoints often start a transition themselves (toTitle does), and must not
## find themselves still pending (that recursed without end and crashed the game).
func play(mid: Callable = Callable(), duration: float = Config.FX.TRANSITION_TIME, flash: float = 0.6) -> void:
	# Whatever that midpoint schedules in turn runs too, in order.
	var pending: Callable = _mid if _running else Callable()
	while not pending.is_null():
		_mid = Callable()
		pending.call()
		pending = _mid
	_mid = mid
	_t = 0.0
	_dur = duration
	_flash_amount = flash
	_running = true
	_stage.material = _filter.material


func update(dt: float) -> void:
	if not _running:
		return
	_t += dt
	var u: float = JsMath.min(1.0, _t / _dur)
	var peak: float = 1.0 - absf(u * 2.0 - 1.0)
	_filter.time = _t
	_filter.glitch = peak
	_filter.rgb = 1.0 + peak * 3.0
	_filter.scanlines = 0.6 * peak
	_filter.flash = JsMath.max(0.0, peak - 0.6) * 2.5 * _flash_amount
	if u >= 0.5 and not _mid.is_null():
		var fn: Callable = _mid
		_mid = Callable()
		fn.call()
	if u >= 1.0:
		_running = false
		_stage.material = null


## The glitch filter (tests and automation read its uniforms; the TS keeps it private).
var filter: GlitchFilter:
	get:
		return _filter
