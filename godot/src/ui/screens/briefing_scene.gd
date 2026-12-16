## Port of src/ui/screens/briefingScene.ts
## The rules, as in the video: big uppercase justified text with colored sentences.
##
## Renamed (GDScript names): `touchHint` is the static `BriefingScene.touch_hint` (its RunMode a String: "stick",
## "hold", "toggle"); the module's `BRIEFING`, `PANEL_PAD` are the constants of those names (BRIEFING's spans are
## PixelText's span Dictionaries); the private `onGo`, `touch`, `layoutSideways` are `_on_go`, `_touch`,
## `_layout_sideways`; `text`, `prompt`, `hint`, `panel` (private in the TS) are readable (tests and screenshots read
## them). PIXI's `text.y`, `prompt.y`, `hint.y` (read back in the layout) are the doubles set, kept in locals: a node's
## position is float32 (godot/CLAUDE.md, "Tests").
class_name BriefingScene
extends Overlay

const BRIEFING: Array[Dictionary] = [
	{"text": "MAKE A WALK.\n", "color": Config.C.orange},
	{"text": "COLLECT ENOUGH TREATS TO COMPENSATE THE HUNGER.\n", "color": Config.C.green},
	{
		"text": "PEE ENOUGH TO COMPENSATE THE POOPS AS TOO MANY POOPS CAN ENDANGER THE ENVIRONMENT OF THE ZONE YOU ARE PLAYING IN.\n",
		"color": Config.C.red,
	},
	{"text": "CATS MEAN MONEY.\n", "color": Config.C.cyan},
	{"text": "DON'T GET DISTRACTED BY THE BALLS.", "color": Config.C.yellow},
]


## The briefing's touch hint: the joystick's side, the buttons there are and how RUN works, as the
## CONTROLS say (only what works: no RUN button with PUSH STICK). Lines of 23 letters at most.
## Pure (tested).
static func touch_hint(left_handed: bool, run: String) -> String:
	var side: String = "RIGHT" if left_handed else "LEFT"
	if run == "stick":
		return "%s: DRAG TO MOVE\nDRAG FAR TO RUN\nBUTTONS: PEE, BARK" % side
	return "%s: DRAG TO MOVE\nBUTTONS: PEE, BARK, RUN\n%s" % [side, "TAP RUN: ON / OFF" if run == "toggle" else "HOLD RUN TO RUN"]


## Sideways: the room between the panel's edge and the text (its border included), px.
const PANEL_PAD: float = 8

var text: PixelText = PixelText.new(BRIEFING, {"align": "justify", "justify_last": true, "outline": "#120818",
	"glow": "self", "glow_alpha": 0.25, "line_gap": 3})
var prompt: PixelText
var hint: PixelText
## The hint is the touch one (its lines are wrapped to the screen's width).
var _touch: bool
## Sideways only: a dark panel over the walk's HUD, which would crowd the short screen.
var panel: SvGraphics = SvGraphics.new()
var _on_go: Callable


func _init(p_game: Game, on_go: Callable) -> void:
	super(p_game, 0.42)
	kind = "BriefingScene"
	_on_go = on_go
	# Like every other hint: touch once a finger has touched the screen (on a phone the title's
	# buttons and the level card were tapped to get here).
	var touch: bool = p_game.input.using_touch
	_touch = touch
	prompt = Overlay.big("TAP TO START" if touch else "PRESS SPACE", Retro.C.white, 1, {"outline": "#000000"})
	# Touch: the joystick's side (the left-hand layout mirrors it), the buttons, and how RUN works
	# (CONTROLS: no RUN button with PUSH STICK); each line (23 letters at most) fits the narrowest
	# screen (DISPLAY.MIN_WIDTH) whole.
	hint = PixelText.new(
		BriefingScene.touch_hint(p_game.input.left_handed, p_game.input.run_mode) if touch \
			else "WASD MOVE  SHIFT RUN\nSPACE PEE  J BARK  ESC MENU",
		{"color": "#c8d0ff", "shadow": "#000000", "align": "center", "line_gap": 3, "max_width": 190},
	).set_origin(0.5, 0)
	root.add_child(panel)
	root.add_child(text)
	root.add_child(prompt)
	root.add_child(hint)


func layout() -> void:
	# Sideways the screen is short and wide: the rules on a panel over the HUD, in a column
	# narrow enough for the lines to stay readable.
	var wide: bool = Display.is_landscape(w, h)
	panel.clear()
	# Over the whole view, the HUD's band included (its edge does not cut the HUD's texts).
	if wide:
		Retro.retro_box(panel, GreenZoneHudLayout.COVER_INSET, GreenZoneHudLayout.COVER_INSET,
			w - GreenZoneHudLayout.COVER_INSET * 2, h - GreenZoneHudLayout.COVER_INSET * 2, Retro.C.red, Retro.C.yellow,
			0.82)
	var top: float = 14.0 if wide else 58.0
	var bottom: float = h - 22 if wide else h - 64
	var max_w: float = JsMath.min(w - 24, 320) if wide else w - 16
	# Prefer the big 2x text like the video; fall back to 1x when it doesn't fit.
	text.set_style({"scale": 2, "max_width": max_w, "line_gap": 2})
	if text.text_height > bottom - top - 26:
		text.set_style({"scale": 1, "max_width": max_w, "line_gap": 5})
	text.set_origin(0.5, 0)
	# The touch hint's short lines may use all of the screen but 4 px a side (set_style keeps the
	# other fields; once per layout).
	if _touch:
		hint.set_style({"max_width": w - 8})
	if wide:
		_layout_sideways(w, h)
		return
	var text_y: float = JsMath.round(top + JsMath.max(0, (bottom - top - 26 - text.text_height) / 2))
	text.position = Vector2(JsMath.round(w / 2), text_y)
	var prompt_y: float = JsMath.round(text_y + text.text_height + 14)
	prompt.position = Vector2(JsMath.round(w / 2), prompt_y)
	var hint_y: float = JsMath.round(prompt_y + 10)
	hint.position = Vector2(JsMath.round(w / 2), hint_y)
	hint.visible = hint_y + hint.text_height < bottom + 20


## Sideways: the rules, the prompt and the hint as one block in the middle of the panel, all of
## it inside its border (PANEL_PAD px clear); the hint is left out when the block is too tall.
func _layout_sideways(width: float, height: float) -> void:
	var in_top: float = GreenZoneHudLayout.COVER_INSET + PANEL_PAD
	var in_h: float = height - in_top * 2
	# The prompt's centre 14 px under the rules, the hint 10 px under it (as upright).
	var with_hint: float = text.text_height + 24 + hint.text_height
	hint.visible = with_hint <= in_h
	var block: float = with_hint if hint.visible else text.text_height + 19
	var text_y: float = JsMath.round(in_top + JsMath.max(0, (in_h - block) / 2))
	text.position = Vector2(JsMath.round(width / 2), text_y)
	var prompt_y: float = JsMath.round(text_y + text.text_height + 14)
	prompt.position = Vector2(JsMath.round(width / 2), prompt_y)
	hint.position = Vector2(JsMath.round(width / 2), JsMath.round(prompt_y + 10))


func update(dt: float) -> void:
	super.update(dt)
	prompt.visible = JsMath.rem(floorf(time * 2.5), 2) == 0
	var input: SvInput = game.input
	var taps: Array[InputTypes.Tap] = input.consume_taps()
	if time > 0.5 and (taps.size() > 0 or input.consume_continue()):
		_on_go.call()
