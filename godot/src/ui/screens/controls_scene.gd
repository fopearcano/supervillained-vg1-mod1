## Port of src/ui/screens/controlsScene.ts
## OPTIONS > CONTROLS (also in both pause menus, the story's and the Green Zone walk's): what the
## right-hand gestures do, how he runs (a full push of the joystick, RUN held, or RUN switched), the
## action button's switcher, and the buttons for the right or the left hand. In the scope "walk"
## (the test edition) the gestures offer only what the walk does (WALK_GESTURE_BINDINGS: a SWORD or
## SHIELD binding reads OFF there) and there is no switcher row.
## Changes apply at once (Game.update_settings → SvInput.apply_controls) and are saved.
##
## A `ControlsScope` is a String, "story" or "walk"; a GestureBinding and a RunMode the settings' strings. Renamed
## (GDScript names): `controlsHelp`, `BINDING_LABEL`, `RUN_LABEL`, `GESTURES_HELP`, `KEY_LINES` are `controls_help`
## (static) and the constants of those names; the private `onBack`, `scope` are `_on_back`, `_scope`; `heading`, `help`,
## `menu` (private in the TS) are readable. The gestures' keys are the ControlSettings fields (`swipe_up`,
## `swipe_down`, `double_tap`: the TS `swipeUp`, `swipeDown`, `doubleTap`), read and written by name.
class_name ControlsScene
extends Overlay

const BINDING_LABEL: Dictionary[String, String] = {
	"off": "OFF",
	"action": "ACTION BUTTON",
	"bark": "BARK",
	"sword": "SWORD",
	"shield": "SHIELD",
	"switch": "SWITCH",
	"run": "RUN ON/OFF",
}

## CONTROLS > RUN: a full push of the joystick runs, the RUN button held, or RUN tapped on and off.
const RUN_LABEL: Dictionary[String, String] = {
	"stick": "PUSH STICK",
	"hold": "HOLD",
	"toggle": "TAP ON/OFF",
}

## The help under (sideways: beside) the rows: what the gestures are, then the keys, two a line.
const GESTURES_HELP: Dictionary[String, String] = {
	"story": "GESTURES: ON THE BUTTON SIDE, ABOVE THE BUTTONS. SWORD AND SHIELD ONCE HE IS A KNIGHT.",
	"walk": "GESTURES: ON THE BUTTON SIDE, ABOVE THE BUTTONS.",
}
const KEY_LINES: Dictionary = {
	"story": [
		["J ACTION", "B BARK"],
		["U SWORD", "I SHIELD (HOLD)"],
		["Q SWITCH", "K RUN"],
	],
	"walk": [
		["J ACTION", "B BARK"],
		["SPACE PEE", "K RUN"],
	],
}


## The help's text, `max_chars` glyphs a line (0: no limit): the keys two a line, as upright; when a
## line of two does not fit (the narrow column of a 4:3 tablet held sideways), one key a line under
## KEYS:, so a key never ends a line apart from what it does. Pure (tests/pauseMenus.test.ts).
static func controls_help(scope: String, max_chars: float = 0) -> String:
	var lines: Array = KEY_LINES[scope]
	# The text wraps with single spaces between its words (PixelText).
	var fits: bool = true
	for k: int in lines.size():
		var pair: PackedStringArray = PackedStringArray(lines[k] as Array)
		if not (("KEYS: " if k == 0 else "") + " ".join(pair)).length() <= max_chars:
			fits = false
			break
	var keys: String
	if max_chars <= 0 or fits:
		var joined: PackedStringArray = PackedStringArray()
		for pair: Variant in lines:
			joined.append("   ".join(PackedStringArray(pair as Array)))
		keys = "KEYS: %s" % "\n".join(joined)
	else:
		var flat: PackedStringArray = PackedStringArray()
		for pair: Variant in lines:
			flat.append_array(PackedStringArray(pair as Array))
		keys = "KEYS:\n%s" % "\n".join(flat)
	return "%s\n\n%s" % [GESTURES_HELP[scope], keys]


var heading: PixelText = Overlay.big("CONTROLS", Retro.C.yellow, 2)
var help: PixelText
var menu: Menu
var _on_back: Callable
var _scope: String


func _init(p_game: Game, on_back: Callable, scope: String = "story") -> void:
	# Opaque: it opens over OPTIONS or the pause menu.
	super(p_game, 1)
	kind = "ControlsScene"
	_on_back = on_back
	_scope = scope
	var c: Callable = func() -> Settings.ControlSettings: return p_game.settings.controls
	# Changes the controls (saved and applied at once), with a click.
	var change: Callable = func(fn: Callable) -> void:
		p_game.update_settings(func(s: Settings) -> void: fn.call(s.controls))
		p_game.audio.play("click")
		menu.refresh_labels()
	var walk: bool = scope == "walk"
	# What a binding reads as, and the next one, in this scope.
	var shown: Callable = (func(b: String) -> String: return Settings.walk_binding(b)) if walk \
		else (func(b: String) -> String: return b)
	var next: Callable = (func(b: String) -> String: return Settings.next_walk_binding(b)) if walk \
		else (func(b: String) -> String: return Settings.next_binding(b))
	# Gesture: "swipe_up", "swipe_down" or "double_tap" (the ControlSettings field).
	var cycle: Callable = func(key: String) -> Callable:
		return func() -> void: change.call(func(k: Settings.ControlSettings) -> void: k.set(key, next.call(k.get(key))))
	var gesture: Callable = func(key: String, gesture_name: String) -> Menu.MenuItem:
		return Menu.item(
			func() -> String:
				return "%s: %s" % [gesture_name, BINDING_LABEL[shown.call((c.call() as Settings.ControlSettings).get(key))]],
			cycle.call(key),
			Retro.C.cyan,
		)
	var switcher: Menu.MenuItem = Menu.item(
		func() -> String: return "SWITCHER: ON" if (c.call() as Settings.ControlSettings).switcher else "SWITCHER: OFF",
		func() -> void: change.call(func(k: Settings.ControlSettings) -> void: k.switcher = not k.switcher),
		Retro.C.yellow,
	)
	var items: Array[Menu.MenuItem] = [
		gesture.call("swipe_up", "SWIPE UP"),
		gesture.call("swipe_down", "SWIPE DOWN"),
		gesture.call("double_tap", "DOUBLE TAP"),
		Menu.item(
			func() -> String: return "RUN: %s" % RUN_LABEL[(c.call() as Settings.ControlSettings).run],
			func() -> void: change.call(func(k: Settings.ControlSettings) -> void: k.run = Settings.next_run_mode(k.run)),
			Retro.C.green,
		),
	]
	if not walk:
		items.append(switcher)
	items.append(Menu.item(
		func() -> String:
			return "BUTTONS: LEFT HAND" if (c.call() as Settings.ControlSettings).hand == "left" else "BUTTONS: RIGHT HAND",
		func() -> void:
			change.call(func(k: Settings.ControlSettings) -> void: k.hand = "right" if k.hand == "left" else "left"),
		Retro.C.yellow,
	))
	items.append(Menu.item(
		"DEFAULTS",
		func() -> void: change.call(func(k: Settings.ControlSettings) -> void: k.assign(Settings.default_controls())),
		Retro.C.pink,
	))
	items.append(Menu.item("BACK", func() -> void: _on_back.call(), Retro.C.white))
	menu = Menu.new(items, 176, 16, 4)
	help = PixelText.new(ControlsScene.controls_help(scope), {"color": "#9aa4c0", "shadow": "#000000", "align": "center",
		"max_width": 196, "line_gap": 3}).set_origin(0.5, 0)
	root.add_child(heading)
	root.add_child(menu.root)
	root.add_child(help)


func layout() -> void:
	if Display.is_landscape(w, h):
		# Sideways: the rows in one column on the left (their gaps close up if they must), the help
		# beside them on the right.
		var top: float = 30
		var room: float = h - top - 6
		var menu_w: float = menu.width_within(room)
		var help_left: float = 8 + menu_w + 12
		var help_w: float = JsMath.min(196, w - help_left - 8)
		heading.position = Vector2(JsMath.round(w / 2), 14)
		menu.layout(8 + menu_w / 2, top, room)
		help.set_text(ControlsScene.controls_help(_scope, floorf(help_w / PixelFont.pixel_font().advance)))
		help.set_style({"max_width": help_w})
		help.position = Vector2(JsMath.round(help_left + (w - 8 - help_left) / 2),
			JsMath.round(top + JsMath.max(0, (menu.height_within(room) - help.text_height) / 2)))
		return
	# Back from sideways: the help's own text and width again.
	help.set_text(ControlsScene.controls_help(_scope))
	if float(help.style["max_width"]) != 196:
		help.set_style({"max_width": 196})
	var top: float = JsMath.round(JsMath.max(64, h * 0.2))
	heading.position = Vector2(JsMath.round(w / 2), top - 22)
	menu.layout(w / 2, top)
	help.position = Vector2(JsMath.round(w / 2), top + menu.content_height + 10)


## Android Back: BACK.
func back() -> void:
	_on_back.call()


func update(dt: float) -> void:
	super.update(dt)
	var input: SvInput = game.input
	if input.consume("menu") or input.consume("back"):
		_on_back.call()
		return
	if menu_listens(dt):
		menu.update(dt, input)
