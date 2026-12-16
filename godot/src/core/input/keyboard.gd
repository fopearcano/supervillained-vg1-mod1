## Port of src/core/input/keyboard.ts
## The keyboard: the keys held down, the actions a press queues (KEY_ACTIONS), the arrows / WASD as a stick.
##
## Keys are the TS `KeyboardEvent.code` strings ("Space", "KeyJ", "ArrowUp", "ShiftLeft"...): `on_key(code, down,
## repeat)` is the TS `onKey(e, down)` with the event's fields passed (SvInput.handle_event turns Godot's
## `InputEventKey` into them through `code_of`, below). The TS `KeySink` interface (anything with `trigger(action)`)
## is duck-typed: the sink is any Object with a `trigger(action: String)` method, held through a WeakRef (SvInput owns
## its KeyboardDevice, and a strong reference back would be a cycle Godot's reference counting never frees).
class_name KeyboardDevice
extends RefCounted

const KEY_ACTIONS: Dictionary[String, Array] = {
	"Space": ["pee", "confirm"],
	"Enter": ["confirm"],
	"NumpadEnter": ["confirm"],
	"KeyJ": ["action"],
	"KeyX": ["action"],
	"KeyB": ["bark"],
	"KeyU": ["strike"],
	"KeyI": ["guard"],
	"KeyQ": ["switch"],
	"Tab": ["switch"],
	"KeyK": ["run"],
	"Escape": ["menu", "back"],
	"KeyP": ["menu"],
	"ArrowUp": ["up"],
	"KeyW": ["up"],
	"ArrowDown": ["down"],
	"KeyS": ["down"],
	"ArrowLeft": ["left"],
	"KeyA": ["left"],
	"ArrowRight": ["right"],
	"KeyD": ["right"],
}

## The keys held down (KeyboardEvent.code): the TS Set, a Dictionary whose keys are the codes (values unused).
var keys: Dictionary[String, bool] = {}

var _sink_ref: WeakRef
## The TS `sink` (private): what a key press drives, the action queue. SvInput satisfies it.
var _sink: Object:
	get:
		return _sink_ref.get_ref()

func _init(p_sink: Object) -> void:
	_sink_ref = weakref(p_sink)

## (The TS calls preventDefault for the arrows, Space and Tab: no page to scroll here.)
func on_key(code: String, down: bool, repeat: bool) -> void:
	if down:
		if not repeat:
			for a: String in KEY_ACTIONS.get(code, []):
				_sink.trigger(a)
		keys[code] = true
	else:
		keys.erase(code)

## The keyboard movement vector into `move`; false (and `move` untouched) when no direction key is down.
func vector(move: SvProjection.Vec2) -> bool:
	var kx: float = 0.0
	var ky: float = 0.0
	if keys.has("ArrowLeft") or keys.has("KeyA"):
		kx -= 1.0
	if keys.has("ArrowRight") or keys.has("KeyD"):
		kx += 1.0
	if keys.has("ArrowUp") or keys.has("KeyW"):
		ky -= 1.0
	if keys.has("ArrowDown") or keys.has("KeyS"):
		ky += 1.0
	if kx != 0.0 or ky != 0.0:
		var length: float = JsMath.hypot(kx, ky)  # `len` in the TS: a GDScript global
		var mag: float = 1.0 if keys.has("ShiftLeft") or keys.has("ShiftRight") else Config.INPUT.KEYBOARD_WALK_MAG
		move.x = (kx / length) * mag
		move.y = (ky / length) * mag
		return true
	return false

## Every key up (the window lost the focus).
func release() -> void:
	keys.clear()

# --- Godot only: the physical key to the TS code ---------------------------------------------------------------------

## Godot's `physical_keycode` (the key's place on a US QWERTY keyboard, as `KeyboardEvent.code` names it) to the W3C
## code string, for the keys the letters, digits, F-keys and the numeric keypad's digits leave out (`code_of`). The
## modifiers, whose code depends on the side, are in `_SIDED`.
const _CODES: Dictionary[int, String] = {
	KEY_SPACE: "Space",
	KEY_ENTER: "Enter",
	KEY_KP_ENTER: "NumpadEnter",
	KEY_TAB: "Tab",
	KEY_ESCAPE: "Escape",
	KEY_BACKSPACE: "Backspace",
	KEY_DELETE: "Delete",
	KEY_INSERT: "Insert",
	KEY_HOME: "Home",
	KEY_END: "End",
	KEY_PAGEUP: "PageUp",
	KEY_PAGEDOWN: "PageDown",
	KEY_UP: "ArrowUp",
	KEY_DOWN: "ArrowDown",
	KEY_LEFT: "ArrowLeft",
	KEY_RIGHT: "ArrowRight",
	KEY_CAPSLOCK: "CapsLock",
	KEY_NUMLOCK: "NumLock",
	KEY_SCROLLLOCK: "ScrollLock",
	KEY_PRINT: "PrintScreen",
	KEY_PAUSE: "Pause",
	KEY_MENU: "ContextMenu",
	KEY_MINUS: "Minus",
	KEY_EQUAL: "Equal",
	KEY_BRACKETLEFT: "BracketLeft",
	KEY_BRACKETRIGHT: "BracketRight",
	KEY_BACKSLASH: "Backslash",
	KEY_SEMICOLON: "Semicolon",
	KEY_APOSTROPHE: "Quote",
	KEY_QUOTELEFT: "Backquote",
	KEY_COMMA: "Comma",
	KEY_PERIOD: "Period",
	KEY_SLASH: "Slash",
	KEY_KP_MULTIPLY: "NumpadMultiply",
	KEY_KP_DIVIDE: "NumpadDivide",
	KEY_KP_SUBTRACT: "NumpadSubtract",
	KEY_KP_ADD: "NumpadAdd",
	KEY_KP_PERIOD: "NumpadDecimal",
	KEY_BACK: "BrowserBack",
	KEY_FORWARD: "BrowserForward",
	KEY_VOLUMEDOWN: "AudioVolumeDown",
	KEY_VOLUMEUP: "AudioVolumeUp",
	KEY_VOLUMEMUTE: "AudioVolumeMute",
}

## The modifiers: [left code, right code]. A key whose side Godot does not know (KEY_LOCATION_UNSPECIFIED) is the
## left one.
const _SIDED: Dictionary[int, Array] = {
	KEY_SHIFT: ["ShiftLeft", "ShiftRight"],
	KEY_CTRL: ["ControlLeft", "ControlRight"],
	KEY_ALT: ["AltLeft", "AltRight"],
	KEY_META: ["MetaLeft", "MetaRight"],
}

## The TS `KeyboardEvent.code` of a Godot key: `physical_keycode` (and, for Shift, Ctrl, Alt and Meta, `location`).
## "" for a key with no code here (Chromium's code for a key it cannot identify is "" too).
static func code_of(physical_keycode: int, location: int) -> String:
	if physical_keycode >= KEY_A and physical_keycode <= KEY_Z:
		return "Key" + String.chr(physical_keycode)
	if physical_keycode >= KEY_0 and physical_keycode <= KEY_9:
		return "Digit" + String.chr(physical_keycode)
	if physical_keycode >= KEY_KP_0 and physical_keycode <= KEY_KP_9:
		return "Numpad%d" % (physical_keycode - KEY_KP_0)
	if physical_keycode >= KEY_F1 and physical_keycode <= KEY_F24:
		return "F%d" % (physical_keycode - KEY_F1 + 1)
	if _SIDED.has(physical_keycode):
		var pair: Array = _SIDED[physical_keycode]
		return pair[1] if location == KEY_LOCATION_RIGHT else pair[0]
	return _CODES.get(physical_keycode, "")
