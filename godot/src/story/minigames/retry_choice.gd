## Port of src/story/minigames/retryChoice.ts
## TRY AGAIN or GO ON, under the banner of a lost game that offers a retry (MiniGame.retry: the
## beat games; MiniGameStep runs it). For STORY.MINI.RETRY_DELAY s the banner stands alone and every
## press, tap and key is dropped; then the buttons show and take one pick by a tap (tap_hit, as a
## menu) or by the keys (ButtonPicker: with nothing lit, the first Space / Enter / J / X only lights
## TRY AGAIN; an arrow shows the highlight, then moves it). A finger already down when they show
## picks nothing when it lifts: taps count once a finger has gone down after they showed.
##
## Godot (a RefCounted, as the TS class): RetryPick is a String ("retry", "on"); `update` returns one or null. The
## module's `TOGGLE` is the static `_TOGGLE` (an ArrowStep Callable); the privates `armed`, `tapped` are `_armed`,
## `_tapped`; the getters `live` and `buttons` are properties. `destroy()` is the view's PIXI `destroy({ children: true
## })`: out of its parent now, `queue_free()`; a choice dropped without `destroy()` frees a view no parent holds
## (NOTIFICATION_PREDELETE: the TS's collector took it). `pilot`'s `p.tap(ctx, x, y)` is the Autopilot's.
class_name RetryChoice
extends RefCounted

## The two buttons' labels.
const RETRY_LABELS: Dictionary = {"retry": "TRY AGAIN", "on": "GO ON"}

## Any arrow moves the highlight to the other button.
static var _TOGGLE: Callable = func(k: float, n: float, dir: String) -> float:
	return JsMath.rem(k + (n - 1 if dir == "up" or dir == "left" else 1.0), n)

## The buttons (hidden while the banner stands alone).
var view: RetryView = RetryView.new()
## Taps and keys over the buttons (scripts/story-smoke.mjs reads its cursor).
var picker: ButtonPicker = ButtonPicker.new()
## Seconds since the game was lost.
var t: float = 0
## A finger went down since the buttons showed: its tap may pick one.
var _armed: bool = false
## The autopilot tapped its button (once).
var _tapped: bool = false


func _init() -> void:
	view.visible = false
	picker.arrows = _TOGGLE


## The buttons show and take a pick (with a hair's slack: `t` is a sum of fixed steps).
var live: bool:
	get:
		return t >= Config.STORY.MINI.RETRY_DELAY - 1e-9


## TRY AGAIN and GO ON (ids "retry" and "on"), as laid out.
var buttons: Array[ButtonList.ListButton]:
	get:
		return view.buttons


## Lays the buttons out for a screen `w` x `h`, under (or above) `banner`, the end's plate.
func layout(w: float, h: float, banner: Depth.Rect) -> void:
	view.layout(w, h, banner, RETRY_LABELS)
	view.paint(picker.cursor, t)


## One step: the button picked ("retry" or "on"), or null.
func update(dt: float, input: SvInput) -> Variant:
	t += dt
	if not live:
		input.clear_pending()
		return null
	view.visible = true
	if input.peek_presses().size() > 0:
		_armed = true
	# A lift whose finger went down before the buttons showed: dropped.
	if not _armed:
		input.consume_taps()
	var p: ButtonPicker.Picked = picker.pick(input, buttons, {"first": "retry"})
	# The presses after the taps were read (draining them drops the taps too).
	input.consume_presses()
	view.paint(picker.cursor, t)
	return p.id if p != null else null


## Autopilot: taps `want` once, STORY.PILOT.RETRY_READ s after the buttons show (no random draw).
func pilot(ctx: StoryScene, p: Autopilot, want: String) -> void:
	if _tapped or t < Config.STORY.MINI.RETRY_DELAY + Config.STORY.PILOT.RETRY_READ:
		return
	var b: ButtonList.ListButton = null
	for q: ButtonList.ListButton in buttons:
		if q.id == want:
			b = q
			break
	if b == null:
		return
	_tapped = true
	p.tap(ctx, b.x + b.w / 2, b.y + b.h / 2)


func destroy() -> void:
	if view == null or not is_instance_valid(view):
		return
	var parent: Node = view.get_parent()
	if parent != null:
		parent.remove_child(view)
	view.queue_free()


## Godot-only: a choice dropped without destroy() frees its view when no parent holds it and nothing queued it.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	if view != null and is_instance_valid(view) and view.get_parent() == null and not view.is_queued_for_deletion():
		view.free()
