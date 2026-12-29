## Port of src/ui/story/storyHud.ts
## Story HUD: sub-level id + title, current objective, the three meters
## (Sentiment, Supervillained, Grace), an optional mode meter (nerve, thirst, listen) and MENU.
## Sideways (a view wider than tall) the mode meter comes up right under the objective (centred,
## clear of the meters on the right), so the HUD keeps to the top of the short view, and every
## block sits on a dark translucent plate (story_hud_layout.gd): the stage runs up to the top edge
## there, and yellow text on 7.1's sand, or the meters over a wall, would not read.
##
## (The TS "extends Container" is a Node2D; its `root` getter returns the HUD itself. The texts are PixelTexts, the
## plates, meters, MENU's lines and the mode bar SvGraphics, the icons Sprite2Ds (PIXI's `new Sprite(texture)`:
## `Entity.texture_sprite`). The mode `{ label, value, color } | null` is the inner class `StoryHud.Mode` or null; the
## state is the campaign state Dictionary (design note, section 1). The module's `METERS_BOTTOM` and `COL` are
## `_METERS_BOTTOM` and `_COL`. Renamed (GDScript names): `setTitle`, `setObjective`, `setMode`, `setMenuEnabled`,
## `textBandBottom` are `set_title`, `set_objective`, `set_mode`, `set_menu_enabled`, `text_band_bottom`; the private
## `input` is `_sv_input` (Node has `_input`), `plates`, `platesKey`, `title`, `objective`, `meters`, `icons`, `menu`,
## `menuLabel`, `modeLabel`, `modeBar`, `w`, `sideways`, `mode`, `clock`, `drawPlates`, `objectiveShown`, `textBottom`,
## `sidewaysModeTop`, `menuEnabled` are `_plates`, `_plates_key`, `_title`, `_objective`, `_meters`, `_icons`, `_menu`,
## `_menu_label`, `_mode_label`, `_mode_bar`, `_w`, `_sideways`, `_mode`, `_clock`, `_draw_plates`, `_objective_shown`,
## `_text_bottom`, `_sideways_mode_top`, `_menu_enabled`. PIXI's `title.x`, `title.y`, `objective.x`, `objective.y`
## (read back) are the doubles set, `_title_x`, `_title_y`, `_objective_x`, `_objective_y` (a node's position is
## float32); the plates' key writes the numbers with JsNumber.to_str (the TS template's text).)
class_name StoryHud
extends Node2D

## The mode meter: what it is (nerve, thirst, health...), its value 0..1 and its colour (0xRRGGBB).
class Mode extends RefCounted:
	var label: String
	var value: float
	var color: float

	func _init(p_label: String = "", p_value: float = 0.0, p_color: float = 0.0) -> void:
		label = p_label
		value = p_value
		color = p_color


## The meters' column's lower edge sideways (story_hud_layout.gd).
const _METERS_BOTTOM: float = StoryHudLayout.SIDEWAYS_HUD.METERS_BOTTOM
## The right-hand column: MENU and the meters (story_hud_layout.gd, where its sideways plates are cut).
const _COL := StoryHudLayout.HUD_COLUMN

## It is its own root (callers read `.root`).
var root: StoryHud:
	get:
		return self
## Sideways: the plates behind the title, the objective, MENU and the meters (empty upright).
var _plates: SvGraphics = SvGraphics.new()
## What the plates were drawn for (redrawn only when it changes: the objective is set every frame in some walks).
var _plates_key: String = ""
var _title: PixelText = PixelText.new("", {"color": Retro.C.yellow, "shadow": "#000000"})
var _objective: PixelText = PixelText.new("", {"color": Retro.C.white, "shadow": "#000000", "line_gap": 2.0})
var _meters: SvGraphics = SvGraphics.new()
var _icons: Array[Sprite2D] = []
var _menu: SvGraphics = SvGraphics.new()
var _menu_label: PixelText = PixelText.new("MENU", {"color": Retro.C.yellow, "shadow": "#000000"}).set_origin(1, 0)
var _mode_label: PixelText = PixelText.new("", {"color": Retro.C.white, "shadow": "#000000"}).set_origin(0.5, 0)
var _mode_bar: SvGraphics = SvGraphics.new()
var _w: float = 216.0
## The view is wider than tall (laid out sideways).
var _sideways: bool = false
var _mode: Mode = null
var _clock: float = 0.0
var _sv_input: SvInput
## The title's and the objective's places as set (PIXI's `x`, `y`, read back).
var _title_x: float = 0.0
var _title_y: float = 0.0
var _objective_x: float = 0.0
var _objective_y: float = 0.0


func _init(p_input: SvInput) -> void:
	_sv_input = p_input
	for key: String in ["hudTear", "hudMask", "hudHalo"]:
		var s: Sprite2D = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name(key)))
		_icons.push_back(s)
	root.add_child(_plates)
	root.add_child(_title)
	root.add_child(_objective)
	root.add_child(_meters)
	for s: Sprite2D in _icons:
		root.add_child(s)
	root.add_child(_menu)
	root.add_child(_menu_label)
	root.add_child(_mode_bar)
	root.add_child(_mode_label)


func layout(w: float, h: float) -> void:
	_w = w
	_sideways = Display.is_landscape(w, h)
	_title_x = 4.0
	_title_y = 4.0
	_title.position = Vector2(_title_x, _title_y)
	_title.set_style({"max_width": w - 70.0, "line_gap": 2.0})
	_objective_x = 4.0
	_objective_y = 6.0 + _title.text_height + 4.0
	_objective.position = Vector2(_objective_x, _objective_y)
	_objective.set_style({"max_width": w - 78.0})
	for k: int in _icons.size():
		_icons[k].position = Vector2(w - _COL.ICON_X, _COL.ICON_Y + float(k) * _COL.ROW)
	_menu.clear()
	for k: int in 3:
		_menu.rect(w - _COL.MENU_ICON_X, _COL.MENU_ICON_Y + float(k) * 3.0, _COL.MENU_ICON_W, 1).fill(
			ColorUtil.hex(Retro.C.yellow))
	_menu_label.position = Vector2(w - _COL.LABEL_RIGHT, _COL.LABEL_Y)
	# Keeps its state: a resize must not turn it on under the pause menu.
	_sv_input.set_button("menu", "menu", w - 14.0, 12, 14, _menu_enabled)
	_mode_label.position = Vector2(JsMath.round(w / 2.0), 56)
	_draw_plates()


func set_title(id: String, title: String) -> void:
	_title.set_text("%s %s" % [id, title.to_upper()])
	_objective_y = 6.0 + _title.text_height + 4.0
	_objective.position.y = _objective_y
	_draw_plates()


func set_objective(text: String) -> void:
	_objective.set_text(text)
	_objective.visible = true
	_objective_shown = not text.is_empty()
	_draw_plates()


## Retire the prompt and its backing plate together. Keep the final count available
## to traces, but leave the stage clear for dialogue until another walk starts.
func hide_objective() -> void:
	_objective.visible = false
	_objective_shown = false
	_draw_plates()


## Sideways: a plate behind the title, the objective (each as wide as its text, one under the
## other), MENU and the meters. Upright: none (the HUD sits on the dark margin round the map).
func _draw_plates() -> void:
	var t: PixelText = _title
	var o: PixelText = _objective
	var key: String = ""
	if _sideways:
		var obj_key: String = ("%s|%sx%s" % [JsNumber.to_str(_objective_y), JsNumber.to_str(o.text_width),
			JsNumber.to_str(o.text_height)]) if _objective_shown else "-"
		key = "%s|%sx%s|%s|%s" % [JsNumber.to_str(_w), JsNumber.to_str(t.text_width), JsNumber.to_str(t.text_height),
			obj_key, "true" if _menu_enabled else "false"]
	if key == _plates_key:
		return
	_plates_key = key
	var g: SvGraphics = _plates
	g.clear()
	if not _sideways:
		return
	var rects: Array[Depth.Rect] = []
	var title: Depth.Rect = StoryHudLayout.text_plate(_title_x, _title_y, t.text_width, t.text_height)
	if _objective_shown:
		var obj: Depth.Rect = StoryHudLayout.text_plate(_objective_x, _objective_y, o.text_width, o.text_height)
		# The title's plate reaches down to the objective's: one block, stepped to each line's width.
		title.h = obj.y - title.y
		rects.push_back(title)
		rects.push_back(obj)
	else:
		rects.push_back(title)
	rects.append_array(StoryHudLayout.sideways_column_plates(_w, _menu_enabled))
	for r: Depth.Rect in rects:
		g.rect(r.x, r.y, r.w, r.h).fill(StoryHudLayout.SIDEWAYS_HUD.PLATE, StoryHudLayout.SIDEWAYS_HUD.PLATE_ALPHA)


var _objective_shown: bool = false


## The lowest HUD line on screen (the objective, or the mode bar under it): notices go below.
## Sideways the meters' column on the right counts too (the text is short there).
var bottom: float:
	get:
		if _sideways:
			return JsMath.max(_METERS_BOTTOM,
				_sideways_mode_top() + 16.0 if _mode != null else JsMath.round(_text_bottom()))
		var obj: float = _objective_y + _objective.text_height if _objective_shown else 0.0
		if _mode == null:
			return obj
		return JsMath.max(56.0, JsMath.round(obj + 3.0)) + 16.0


## Sideways: the lower edge of the plates behind the title, the objective and the mode meter
## (MENU and the meters' column on the right aside): the notices may start right under it, beside
## the column (ui/hud/notice_stack.gd). Upright: `bottom`.
var text_band_bottom: float:
	get:
		if not _sideways:
			return bottom
		var p: float = StoryHudLayout.SIDEWAYS_HUD.PAD
		return _sideways_mode_top() + 16.0 + p if _mode != null else JsMath.round(_text_bottom()) + 1.0 + p


func set_mode(m: Mode) -> void:
	_mode = m


## The text's lower edge: the objective's, or the title's while there is none.
func _text_bottom() -> float:
	return _objective_y + _objective.text_height if _objective_shown else _title_y + _title.text_height


## Sideways: the mode meter's label right under the text (its bar 10 px lower), its plate just
## under the text's.
func _sideways_mode_top() -> float:
	return JsMath.round(_text_bottom() + 1.0 + StoryHudLayout.SIDEWAYS_HUD.PAD * 2.0)


## The MENU button (one per game: SvInput's `menu` button is shared by every HUD).
var _menu_enabled: bool = true


func set_menu_enabled(on: bool) -> void:
	_menu_enabled = on
	var b: InputTypes.VirtualButton = _sv_input.buttons.get("menu")
	if b != null:
		b.enabled = on
	_menu_label.visible = on
	_menu.visible = on
	_draw_plates()


func update(dt: float, state: Dictionary) -> void:
	_clock += dt
	var g: SvGraphics = _meters
	g.clear()
	var meters: Dictionary = state["meters"]
	var vals: Array[float] = [float(meters["sentiment"]), float(meters["supervillained"]), float(meters["grace"])]
	var cols: Array[float] = [float(0x5ac8ff), float(0xe02030), float(0xffd040)]
	for k: int in vals.size():
		var v: float = vals[k]
		var x: float = _w - _COL.BAR_X
		var y: float = _COL.BAR_Y + float(k) * _COL.ROW
		g.rect(x, y, _COL.BAR_W, _COL.BAR_H).fill(0x000000, 0.55)
		g.rect(x + 1.0, y + 1.0, JsMath.round(((_COL.BAR_W - 2.0) * v) / 100.0), _COL.BAR_H - 2.0).fill(cols[k])
		var blink: float = JsMath.rem(floorf(_clock * 4.0), 2.0)
		if v >= 100.0 and k == 1 and blink != 0.0 and not is_nan(blink):
			g.rect(x, y, _COL.BAR_W, _COL.BAR_H).stroke(1, 0xffffff)
	var m: Mode = _mode
	_mode_bar.clear()
	_mode_label.visible = m != null
	if m != null:
		var bw: float = JsMath.min(120.0, _w - 80.0)
		var x: float = JsMath.round(_w / 2.0 - bw / 2.0)
		# Below the objective, however many lines it took (upright, below the meters too).
		var top: float = (_sideways_mode_top() if _sideways
			else JsMath.max(56.0, JsMath.round(_objective_y + _objective.text_height + 3.0)))
		var by: float = top + 10.0
		_mode_label.set_text(m.label)
		_mode_label.position.y = top
		if _sideways:
			# Its plate round the label and the bar, from the text's plate down.
			var p: float = StoryHudLayout.SIDEWAYS_HUD.PAD
			var lw: float = _mode_label.text_width
			var lx: float = JsMath.round(_w / 2.0) - JsMath.round(lw / 2.0)
			var x0: float = JsMath.min(lx, x) - p
			var x1: float = JsMath.max(lx + lw + 1.0, x + bw) + p
			_mode_bar.rect(x0, top - p, x1 - x0, by + 6.0 + p - (top - p)).fill(StoryHudLayout.SIDEWAYS_HUD.PLATE,
				StoryHudLayout.SIDEWAYS_HUD.PLATE_ALPHA)
		_mode_bar.rect(x, by, bw, 6).fill(0x000000, 0.6)
		_mode_bar.rect(x + 1.0, by + 1.0,
			JsMath.max(0.0, JsMath.round((bw - 2.0) * JsMath.max(0.0, JsMath.min(1.0, m.value)))), 4).fill(m.color)
		Retro.frame_rect(_mode_bar, x, by, bw, 6, ColorUtil.hex(Retro.C.red))
