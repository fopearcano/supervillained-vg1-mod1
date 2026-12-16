## Port of src/ui/widgets/pickList.ts
## A list of buttons picked with keys or taps (what a Menu and the dialogue's choice list share), the tap hit test and
## the single column's arrows.
##
## The TS interfaces `ButtonBox` and `ListButton` are duck-typed: a button is any object with the members `box_x`,
## `box_y`, `box_w`, `box_h` (the TS `boxX`, `boxY`, `boxW`, `boxH`: its rectangle on the screen, in logical px) and,
## for a ListButton, `paint(sel, blink)` (the TS `draw`: CanvasItem has a `draw` signal, so every button's `draw` is
## `paint`). `ListNav` is the inner class `PickList.ListNav` (`dirs`, `step`: a Callable (k: float, n: float, dir:
## String) -> float). An `ArrowDir` is a String ("up", "down", "left", "right"). A `Tap` is an `InputTypes.Tap`.
##
## Renamed (GDScript names): `tapHit`, `columnStep` are `tap_hit`, `column_step`; tapHit's `margin` (`{ X, Y }`) is the
## two parameters `margin_x`, `margin_y`; the list's own `draw(time)` is `paint_all(time)` (a button's draw is `paint`,
## and CanvasItem has `draw`). Indices are floats here, as the TS numbers they are: `selected`, `pick`'s result and the
## steps' (an arrow over a list of no buttons makes the selection NaN, `(k + 1) % 0`, as in the TS; an int could not
## hold that, and Godot's int(NaN) differs between x86 and ARM). The owner turns a picked index into an int at its use.
class_name PickList
extends RefCounted

## How the arrows move through a list: the arrows it answers (the others stay for the screen) and where each one takes
## the selection, `k` of `n` (`step`: (k: float, n: float, dir: String) -> float).
class ListNav:
	extends RefCounted
	var dirs: Array[String]
	var step: Callable

	func _init(p_dirs: Array[String], p_step: Callable) -> void:
		dirs = p_dirs
		step = p_step


## The button a tap lands on, or -1: the one whose box, widened by `margin` on each side, holds the
## tap. Where two widened boxes hold it (buttons closer than twice the margin, as a menu squeezed
## onto a short screen or the dialogue's choices are), the button nearer to it; on a tie, the first.
## Pure (tested).
static func tap_hit(buttons: Array, tap: InputTypes.Tap, margin_x: float = Config.INPUT.TAP_MARGIN.X,
		margin_y: float = Config.INPUT.TAP_MARGIN.Y) -> int:
	var hit: int = -1
	var best: float = INF
	for k: int in buttons.size():
		var b: Variant = buttons[k]
		var box_x: float = b.box_x
		var box_y: float = b.box_y
		var box_w: float = b.box_w
		var box_h: float = b.box_h
		# Math.max(a, 0, b): JsMath.max twice (JS's max is associative: NaN wins, +0 over -0).
		var dx: float = JsMath.max(JsMath.max(box_x - tap.x, 0.0), tap.x - (box_x + box_w))
		var dy: float = JsMath.max(JsMath.max(box_y - tap.y, 0.0), tap.y - (box_y + box_h))
		if dx > margin_x or dy > margin_y:
			continue
		var d: float = JsMath.hypot(dx, dy)
		if d < best:
			hit = k
			best = d
	return hit


## The buttons (the owner's: it lays them out and may replace them). Duck-typed ListButtons.
var buttons: Array
var selected: float = 0.0
## Keyboard navigation is active (shows the selection marker).
var keyboard: bool = false


func _init(p_buttons: Array = []) -> void:
	buttons = p_buttons


## Reads this frame's arrows, continue keys and taps: the index picked (a locked one too: the
## owner says why it does not work), else -1. A pick by a continue key leaves the buttons as they
## were drawn; a tap redraws them with the tapped one selected; no pick redraws them. `time`
## drives the selection's blink.
func pick(input: SvInput, nav: ListNav, time: float) -> float:
	var n: float = buttons.size()
	for dir: String in nav.dirs:
		if not input.consume(dir):
			continue
		keyboard = true
		selected = nav.step.call(selected, n, dir)
	if input.consume_continue():
		return selected
	for tap: InputTypes.Tap in input.consume_taps():
		var hit: int = PickList.tap_hit(buttons, tap)
		if hit >= 0:
			selected = hit
			paint_all(time)
			return hit
	paint_all(time)
	return -1


## Paints every button; the selected one marked while the keyboard is in use, its frame blinking four times a second.
func paint_all(time: float) -> void:
	var blink: bool = JsMath.rem(floorf(time * 4), 2.0) == 0
	for k: int in buttons.size():
		buttons[k].paint(keyboard and float(k) == selected, blink)


## Up and down through `n` buttons, wrapping round (a single column).
static func column_step(k: float, n: float, dir: String) -> float:
	if dir == "up":
		return JsMath.rem(k + n - 1, n)
	if dir == "down":
		return JsMath.rem(k + 1, n)
	return k
