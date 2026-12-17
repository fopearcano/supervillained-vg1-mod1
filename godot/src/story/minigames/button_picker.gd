## Port of src/story/minigames/buttonPicker.ts
## Taps and keys over a list of text buttons: the word games' (story/minigames/words.gd, which
## re-exports these) and the TRY AGAIN / GO ON of a lost beat game (retry_choice.gd). In a file of
## its own so the mini-game frame can use it without importing the word games, which extend it.
##
## Godot: the module's `KeyCursor` and the interface `Picked` are inner classes (`ButtonPicker.KeyCursor`,
## `ButtonPicker.Picked`: id, back); the class ButtonPicker is the module's class (RefCounted). ArrowStep is a Callable
## (k: float, n: float, dir: String) -> float, as `PickList.column_step`; ArrowDir a String ("up", "down", "left",
## "right"). KeyCursor's index is an int (a step's float result cast at its use); `move`'s `step` defaults to an empty
## Callable, which stands for the TS's default `columnStep` (a static method passed as a value is unreliable in Godot).
## PickOptions is a Dictionary {first?, guard?, steps?} (`steps` a Callable id -> bool), absent keys the TS's undefined,
## read with JS truthiness. A Button is `ButtonList.ListButton` (PickList.tap_hit reads its `box_x`, `box_y`, `box_w`,
## `box_h`, the TS's mapped `{ boxX, boxY, boxW, boxH }`). The module's `ARROWS` is `_ARROWS`.
class_name ButtonPicker
extends RefCounted


## The keyboard highlight over a list of buttons (pure: tests/wordGames.test.ts). Hidden until a
## direction key is used, so touch players never see it: the first key only shows it, the next
## ones move it as the layout says (ArrowStep), wrapping around.
class KeyCursor:
	extends RefCounted
	## A direction key was used: the highlight is drawn.
	var shown: bool = false
	var _index: int = 0

	## The highlighted button among `count` (the list may have shrunk since), or -1 while hidden.
	func current(count: int) -> int:
		return mini(_index, count - 1) if shown and count > 0 else -1

	## An arrow over `count` buttons: shows the highlight where it is, or, already shown, moves it. (`step` empty: the
	## TS's default, PickList.column_step.)
	func move(dir: String, count: int, step: Callable = Callable()) -> void:
		if count <= 0:
			return
		var i: int = mini(_index, count - 1)
		if shown:
			var to: float = step.call(float(i), float(count), dir) if step.is_valid() \
				else PickList.column_step(float(i), float(count), dir)
			_index = int(to)
		else:
			_index = i
		shown = true

	## A tap picked button `i` (or a confirm key lit it): the highlight follows it (and stays hidden if it was).
	func select(i: int) -> void:
		_index = i

	## The list now has `count` buttons: an index past its end is pulled back for good, so the
	## highlight does not jump by itself onto a button added later (the rumour's pieces arrive one
	## by one).
	func clamp(count: int) -> void:
		if count > 0:
			_index = mini(_index, count - 1)

	## Shows the highlight where it is, without moving it.
	func show(count: int) -> void:
		if count <= 0:
			return
		self.clamp(count)
		shown = true


const _ARROWS: Array[String] = ["up", "left", "down", "right"]


## A button picked: its id, and `back` when a word was stepped backwards (< on it, or a tap on its left third).
class Picked:
	extends RefCounted
	var id: String
	var back: bool

	func _init(p_id: String = "", p_back: bool = false) -> void:
		id = p_id
		back = p_back


## Taps and keys over the word games' buttons, listed in reading order. A tap picks the button it
## lands on by the menus' rule (tap_hit: INPUT.TAP_MARGIN around each, the nearer of two); the
## arrows move the highlight as `arrows` says (column_step, or grid_step for a grid) and Space /
## Enter / J / X pick the highlighted button. With no highlight shown, that first confirm key only
## shows it (on `first` if given), so a key never picks a button the player has not seen lit.
var cursor: KeyCursor = KeyCursor.new()
## How the arrows move the highlight (set by the game for its layout): an ArrowStep.
var arrows: Callable = func(k: float, n: float, dir: String) -> float: return PickList.column_step(k, n, dir)


## The button picked by this step's taps and keys, or null. `o`: PickOptions {first?, guard?, steps?}.
func pick(input: SvInput, buttons: Array[ButtonList.ListButton], o: Dictionary = {}) -> Picked:
	var picked: Picked = null
	var guard: bool = ButtonPicker._truthy(o.get("guard"))
	var steps: Callable = o.get("steps") if o.get("steps") is Callable else Callable()
	for tap: InputTypes.Tap in input.consume_taps():
		if guard or picked != null:
			continue
		var k: int = PickList.tap_hit(buttons, tap)
		if k < 0:
			continue
		var b: ButtonList.ListButton = buttons[k]
		cursor.select(k)
		picked = Picked.new(b.id, (steps.is_valid() and ButtonPicker._truthy(steps.call(b.id))) and tap.x < b.x + b.w / 3)
	cursor.clamp(buttons.size())
	for dir: String in _ARROWS:
		if not input.consume(dir):
			continue
		var lit: int = cursor.current(buttons.size())
		var id: Variant = buttons[lit].id if lit >= 0 else null
		if id != null and (dir == "left" or dir == "right") and steps.is_valid() and ButtonPicker._truthy(steps.call(id)):
			if picked == null:
				picked = Picked.new(id, dir == "left")
		else:
			cursor.move(dir, buttons.size(), arrows)
	if input.consume_continue() and not guard:
		var lit: int = cursor.current(buttons.size())
		if lit >= 0:
			if picked == null:
				picked = Picked.new(buttons[lit].id, false)
		else:
			# Nothing lit: the first press shows the highlight (on the default button if there is one).
			var k: int = -1
			if o.has("first"):
				var first: Variant = o["first"]
				for i: int in buttons.size():
					if first is String and buttons[i].id == first:
						k = i
						break
			if k >= 0:
				cursor.select(k)
			cursor.show(buttons.size())
	return picked


## JS truthiness of an option's value (undefined and null false; a bool as it is).
static func _truthy(v: Variant) -> bool:
	if v == null:
		return false
	if v is bool:
		return v
	if v is float or v is int:
		return float(v) != 0.0 and not is_nan(float(v))
	if v is String:
		return v != ""
	return true
