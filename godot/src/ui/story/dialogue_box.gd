## Port of src/ui/story/dialogueBox.ts
## The story's dialogue box (DialogueBox) and its choices (ChoiceButton).
##
## (The TS module's two classes: `DialogueBox` the file's class, `ChoiceButton` its inner class
## `DialogueBox.ChoiceButton`. The interface ChoiceView is a Dictionary with the TS keys: `label` (a String) and
## `locked` (a String, absent when the TS leaves it undefined; the ask's `optionView` gives them so). Both TS classes
## "extend Container": Node2Ds; DialogueBox's `root` getter returns the box itself, `root.visible` is the node's
## `visible`; the Graphics are SvGraphics, the texts PixelTexts, the portrait a Sprite2D (`centered = false`, no offset:
## PIXI's Sprite made with no texture keeps the anchor 0, 0 whatever texture it is given), the choices' container a
## Node2D. The PickList is phase 02's (godot/src/ui/widgets/pick_list.gd): its `selected` and `pick`'s result are float
## indices, so `updateChoices` returns a float as the TS returns a number. The nav (ListNav) is a PickList.ListNav whose
## `step` is a lambda reading the box (a Node: no reference cycle). `portraitFor` is a Callable (key: String) -> String
## (the story scene gives a bound method). Renamed (GDScript names): `show` and `hide` are `show_line` and `hide_line`
## (CanvasItem has `show()` and `hide()`); `openTop`, `hasChoices`, `setChoices`, `updateChoices`, `portraitFor` are
## `open_top`, `has_choices`, `set_choices`, `update_choices`, `portrait_for`; ChoiceButton's `draw` is `paint`
## (CanvasItem has a `draw` signal), `boxX`, `boxY`, `boxW`, `boxH`, `textHeight` are `box_x`, `box_y`, `box_w`,
## `box_h`, `text_height`, its private `box` and `text` are `_box` and `_text`; the box's private members are
## `_`-prefixed in snake_case (`_bg`, `_portrait`, `_speaker_text`, `_text`, `_more`, `_measure`, `_box_h`, `_choices`,
## `_choice_list`, `_choice_views`, `_choice_cols`, `_box_x`, `_box_w`, `_full`, `_shown`, `_w`, `_h`, `_time`,
## `_portrait_token`, `_choice_nav`; the methods `_sideways` (a property), `_box_top`, `_redraw_box`,
## `_redraw_sideways`, `_place_choices`, `_place_sideways`, `_set_columns`, `_clear_choices`); show's closure `setFace`
## is the method `_set_face`. PIXI's `destroy` is `destroy()`: off its parent now, freed at the end of the frame
## (godot/CLAUDE.md, rule 9). The texture the portrait shows (PIXI's `portrait.texture`) is kept as `_portrait_tex` (a
## Textures.Tex, null for PIXI's Texture.EMPTY). Godot-only: `_notification` frees the off-screen `_measure` with the
## box (it is no child; the TS's collector frees it), `_set_portrait` sets the sprite's texture.)
class_name DialogueBox
extends Node2D

const C := Config.C

## The arrows the choices answer: up / down in one column (upright), all four in the grid (sideways).
const COLUMN_ARROWS: Array[String] = ["up", "down"]
const GRID_ARROWS: Array[String] = ["up", "down", "left", "right"]

## PIXI's `portrait.texture === null`: never true (a PIXI 8 Sprite given no texture takes Texture.EMPTY, never null),
## so the speaker's name always sits beside the portrait's place. Kept as the TS tests it.
const _PORTRAIT_TEXTURE_NULL: bool = false


## One option of the dialogue's choice list: [box, text]. It stays at 0, 0; its rectangle
## (box_x, box_y, box_w, box_h) is in the dialogue's coordinates. The text is made with the button
## (its height sizes the row); the box when the row is placed, as the list makes them: every
## text first, then the boxes. The list picks it with keys and taps as a menu picks its rows
## (PickList, ui/widgets/pick_list.gd: the same tap margin).
class ChoiceButton:
	extends Node2D
	var _box: SvGraphics = null
	var _text: PixelText
	var locked: bool
	var box_x: float = 0.0
	var box_y: float = 0.0
	var box_w: float = 0.0
	var box_h: float = 0.0

	func _init(o: Dictionary, bw: float) -> void:
		var lock: Variant = o.get("locked")
		var is_locked: bool = lock != null and str(lock) != ""
		var label: String = "%s  [%s]" % [str(o["label"]), str(lock)] if is_locked else str(o["label"])
		_text = PixelText.new(label, {"color": "#7a7a8a" if is_locked else C.cyan, "shadow": "#000000",
			"max_width": bw - 12, "line_gap": 2.0}).set_origin(0.0, 0.0)
		locked = is_locked

	## The (wrapped) label's height.
	var text_height: float:
		get:
			return _text.text_height

	## Makes the box at (x, y, w, h), centres the text on it and adds [box, text].
	func place(x: float, y: float, w: float, h: float) -> void:
		var g: SvGraphics = SvGraphics.new()
		var t: PixelText = _text
		t.position = Vector2(x + 6, y + JsMath.round((h - t.text_height) / 2))
		_box = g
		box_x = x
		box_y = y
		box_w = w
		box_h = h
		add_child(g)
		add_child(t)

	## Repaints the box: `sel` is the keyboard selection, `blink` its frame's blink.
	func paint(sel: bool, blink: bool) -> void:
		Retro.paint_button(_box, box_x, box_y, box_w, box_h, sel, blink, {"alpha": 0.7, "locked": locked})

	## Destroys the box, then the text, with the options they had as the dialogue's children; then the button.
	func destroy() -> void:
		ChoiceButton._destroy_node(_box)
		ChoiceButton._destroy_node(_text)
		ChoiceButton._destroy_node(self)

	## PIXI's destroy(): off its parent now, freed (with its children) at the end of the frame.
	static func _destroy_node(n: Node) -> void:
		var p: Node = n.get_parent()
		if p != null:
			p.remove_child(n)
		n.queue_free()


## Bottom dialogue box ("dream dialogue": short lines, in the imperfect) with a portrait,
## a typewriter effect and an optional choice list above it. Sideways (a view wider than tall) the
## box is centred and at most SIDEWAYS_DIALOGUE.MAX_W wide, lower and shorter, and its choices go
## two by two above it (story_layout.gd); upright it spans the view as it always did.

## It is its own root (callers read `.root`).
var root: DialogueBox:
	get:
		return self
var _bg: SvGraphics = SvGraphics.new()
var _portrait: Sprite2D = Sprite2D.new()
## The texture the portrait shows (PIXI's `portrait.texture`; null: Texture.EMPTY).
var _portrait_tex: Textures.Tex = null
var _speaker_text: PixelText = PixelText.new("", {"shadow": "#000000"})
var _text: PixelText = PixelText.new("", {"color": C.white, "shadow": "#000000", "line_gap": 3.0})
var _more: PixelText = PixelText.new(">", {"color": C.yellow, "shadow": "#000000"})
## Off-screen copy of the text style: measures a whole line before it is typed.
var _measure: PixelText = PixelText.new("", {"color": C.white, "shadow": "#000000", "line_gap": 3.0})
## Box height: at least the classic four lines, taller (upwards) for a longer line.
var _box_h: float = Config.STORY.DIALOGUE_BOX.MIN_H
var _choices: Node2D = Node2D.new()
## The choices' buttons, their selection, keys and taps.
var _choice_list: PickList = PickList.new()
## The choices shown (kept so a turn of the screen can lay them out again).
var _choice_views: Array = []
## Columns of the choice list: 1 upright, side by side sideways (the arrows then move in a grid).
var _choice_cols: float = 1.0
## The box's left edge and width: 3 px off each side upright; sideways centred (sideways_box).
var _box_x: float = 3.0
var _box_w: float = 210.0
var _full: String = ""
var _shown: float = 0.0
var _w: float = 216.0
var _h: float = 400.0
var _time: float = 0.0
## Typewriter speed in characters per second (text-speed setting).
var cps: float = Config.STORY.TEXT_CPS["normal"]
## The sprite a speaker's portrait shows (the story scene dresses the cast for the dream): (key: String) -> String.
var portrait_for: Callable = func(key: String) -> String: return key


func _init() -> void:
	_portrait.centered = false
	root.add_child(_bg)
	root.add_child(_portrait)
	root.add_child(_speaker_text)
	root.add_child(_text)
	root.add_child(_more)
	root.add_child(_choices)
	root.visible = false
	_portrait.scale = Vector2(1, 1)


## The off-screen measure is no child of the box: freed with it (the TS's collector frees it).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_measure):
		_measure.free()


var typing: bool:
	get:
		return _shown < _full.length()


func layout(w: float, h: float) -> void:
	_w = w
	_h = h
	_redraw_box()
	# The screen turned (or resized) while the choices showed: lay them out for the new view.
	if _choice_list.buttons.size():
		_place_choices(_choice_views, _choice_list.selected, _choice_list.keyboard)


var _sideways: bool:
	get:
		return Display.is_landscape(_w, _h)


## The box's top edge while a line shows (what must stay clear above it), or null.
var open_top: Variant:
	get:
		return _box_top() if root.visible else null


func _box_top() -> float:
	if _sideways:
		return _h - StoryLayout.SIDEWAYS_DIALOGUE.BOTTOM - _box_h
	return _h - Config.STORY.DIALOGUE_BOX.BOTTOM - _box_h


func _redraw_box() -> void:
	if _sideways:
		_redraw_sideways()
		return
	_box_x = 3.0
	_box_w = _w - 6
	# B is Config.STORY.DIALOGUE_BOX.
	# The whole line must fit: the box grows upwards (its bottom edge stays where it is).
	_measure.set_style({"max_width": _w - 62}).set_text(_full)
	var name_more: float = _fit_name(_w - 56)
	_box_h = JsMath.max(Config.STORY.DIALOGUE_BOX.MIN_H, name_more + _measure.text_height + Config.STORY.DIALOGUE_BOX.PAD)
	var top: float = _box_top()
	_bg.clear()
	Retro.retro_box(_bg, 3, top, _w - 6, _box_h, C.yellow, C.red, 0.78)
	_portrait.position = Vector2(8, top + 6)
	_speaker_text.position = Vector2(8 if _PORTRAIT_TEXTURE_NULL else 52, top + 6)
	_text.position = Vector2(52, top + 18 + name_more)
	_text.set_style({"max_width": _w - 62})
	_more.position = Vector2(_w - 14, top + _box_h - 12)


## A name wider than its room (A WOMAN OF THE HOUSEHOLD on a phone held upright) goes on a second line: what its more lines add, 0 for a
## name of one line. (The TS let it run off the view.)
func _fit_name(room: float) -> float:
	var one: float = _speaker_text.set_style({"max_width": 0.0}).text_height
	return _speaker_text.set_style({"max_width": room}).text_height - one


## Sideways: centred and narrower, lower and shorter; the portrait still on the left.
func _redraw_sideways() -> void:
	# S is StoryLayout.SIDEWAYS_DIALOGUE.
	var box: StoryLayout.SidewaysBox = StoryLayout.sideways_box(_w)
	_box_x = box.x
	_box_w = box.w
	var text_w: float = box.w - 56
	_measure.set_style({"max_width": text_w}).set_text(_full)
	_box_h = StoryLayout.sideways_box_height(_measure.text_height)
	var top: float = _box_top()
	var x: float = box.x
	_bg.clear()
	Retro.retro_box(_bg, x, top, box.w, _box_h, C.yellow, C.red, 0.78)
	_portrait.position = Vector2(x + 5, top + StoryLayout.SIDEWAYS_DIALOGUE.PORTRAIT_TOP)
	_speaker_text.position = Vector2(x + 5 if _PORTRAIT_TEXTURE_NULL else x + 49, top + StoryLayout.SIDEWAYS_DIALOGUE.NAME_TOP)
	# Every name fits on one line here: not in the room the upright box gave it (_fit_name), should the phone have been turned.
	_speaker_text.set_style({"max_width": 0.0})
	_text.position = Vector2(x + 49, top + StoryLayout.SIDEWAYS_DIALOGUE.TEXT_TOP)
	_text.set_style({"max_width": text_w})
	_more.position = Vector2(x + box.w - 11, top + _box_h - 11)


var _portrait_token: int = 0


func show_line(speaker: String, line: String) -> void:
	var sp: Dictionary = Speakers.speaker_of(speaker)
	var portrait: Variant = sp["portrait"]
	root.visible = true
	_speaker_text.set_text(str(sp["name"])).set_style({"color": sp["color"]})
	if portrait == "professor":
		# His face, cut from his front frame (40 x 40, like the cast's portraits): his whole figure is 120 x 120.
		_set_portrait(Textures.textures.get_tex(Manifest.sprite_name("professorFace")))
		_portrait.scale = Vector2(1, 1)
	elif portrait != null and str(portrait) != "" and Manifest.CHARACTERS.has(str(portrait)):
		var who: String = portrait_for.call(str(portrait))
		# Speakers who are not on stage may not have their sprites generated yet.
		var key: String = Manifest.texture_name(who, "idle", "S", 0)
		# A man three times the dog's height shows his face (his atlas's 40 x 40 crop), not his figure.
		var face: String = "%s_portrait" % who
		_portrait_token += 1
		var token: int = _portrait_token
		_portrait.scale = Vector2(1, 1)
		_set_face(face, key)
		if not Textures.textures.has(key):
			# The TS's `void ensureCharacters([who]).then(...)`: synchronous here, so the face comes at once.
			Build.ensure_characters([who])
			if token == _portrait_token:
				_set_face(face, key)
	else:
		_set_portrait(Textures.textures.get_tex(Manifest.sprite_name("sparkle")))
		_portrait.scale = Vector2(3, 3)
	_full = line
	_shown = 0.0
	_text.set_text("")
	_clear_choices()
	_redraw_box()


## show's closure `setFace`: the face's crop, else the idle frame, else nothing (Texture.EMPTY).
func _set_face(face: String, key: String) -> void:
	_set_portrait(Textures.textures.get_tex(face) if Textures.textures.has(face)
		else Textures.textures.get_tex(key) if Textures.textures.has(key) else null)


## PIXI's `portrait.texture = tex` (null: Texture.EMPTY, nothing drawn; the anchor stays 0, 0).
func _set_portrait(tex: Textures.Tex) -> void:
	_portrait_tex = tex
	_portrait.texture = tex.texture if tex != null else null


func hide_line() -> void:
	root.visible = false
	_clear_choices()


## Reveals the whole line at once.
func finish() -> void:
	_shown = _full.length()
	_text.set_text(Names.with_old_words(_full, _full.length(), C.white))


func set_choices(options: Array) -> void:
	# options.findIndex((o) => !o.locked)
	var first: float = -1.0
	for k: int in options.size():
		var lock: Variant = (options[k] as Dictionary).get("locked")
		if lock == null or str(lock) == "":
			first = k
			break
	_place_choices(options, JsMath.max(0.0, first), false)


## Lays the choice list out for the view, with `selected` picked (by the keyboard if `keyboard`).
func _place_choices(options: Array, selected: float, keyboard: bool) -> void:
	_clear_choices()
	_choice_views = options
	_choice_list.selected = selected
	_choice_list.keyboard = keyboard
	if _sideways:
		_place_sideways(options)
		return
	_set_columns(1)
	var gap: float = 4.0
	var bw: float = _w - 16
	var x: float = 8.0
	# Rows grow with their (wrapped) label; the stack sits right above the dialogue box.
	var buttons: Array[ChoiceButton] = []
	for o: Dictionary in options:
		buttons.append(ChoiceButton.new(o, bw))
	var heights: Array[float] = []
	for b: ChoiceButton in buttons:
		heights.append(JsMath.max(16.0, b.text_height + 8))
	# heights.reduce((a, b) => a + b, 0)
	var sum: float = 0.0
	for hh: float in heights:
		sum += hh
	var total: float = sum + (options.size() - 1) * gap
	var y: float = _box_top() - total - 6
	for k: int in buttons.size():
		var b: ChoiceButton = buttons[k]
		var h: float = heights[k]
		b.place(x, y, bw, h)
		_choices.add_child(b)
		_choice_list.buttons.push_back(b)
		y += h + gap
	_choice_list.paint_all(_time)


## Sideways: the choices two by two across the box's width, right above it (choice_cells), each
## row as tall as its tallest label, so a short view keeps the stage in sight above them.
func _place_sideways(options: Array) -> void:
	# S is StoryLayout.SIDEWAYS_DIALOGUE.
	var cells: Array[StoryLayout.ChoiceCell] = StoryLayout.choice_cells(options.size(),
		StoryLayout.SIDEWAYS_DIALOGUE.CHOICE_COLUMNS, _box_x, _box_w, StoryLayout.SIDEWAYS_DIALOGUE.CHOICE_GAP)
	_set_columns(JsMath.max(1.0, JsMath.min(StoryLayout.SIDEWAYS_DIALOGUE.CHOICE_COLUMNS, options.size())))
	var buttons: Array[ChoiceButton] = []
	for k: int in options.size():
		buttons.append(ChoiceButton.new(options[k], cells[k].w))
	var rows: int = int(cells[cells.size() - 1].row) + 1 if cells.size() else 0
	var row_h: Array[float] = []
	row_h.resize(rows)
	row_h.fill(16.0)
	for k: int in buttons.size():
		var r: int = int(cells[k].row)
		row_h[r] = JsMath.max(row_h[r], buttons[k].text_height + 8)
	# rowH.reduce((a, b) => a + b, 0)
	var sum: float = 0.0
	for hh: float in row_h:
		sum += hh
	var total: float = sum + (rows - 1) * StoryLayout.SIDEWAYS_DIALOGUE.CHOICE_GAP
	var row_y: Array[float] = []
	var y: float = _box_top() - total - StoryLayout.SIDEWAYS_DIALOGUE.CHOICE_GAP
	for h: float in row_h:
		row_y.push_back(y)
		y += h + StoryLayout.SIDEWAYS_DIALOGUE.CHOICE_GAP
	for k: int in buttons.size():
		var b: ChoiceButton = buttons[k]
		var c: StoryLayout.ChoiceCell = cells[k]
		b.place(c.x, row_y[int(c.row)], c.w, row_h[int(c.row)])
		_choices.add_child(b)
		_choice_list.buttons.push_back(b)
	_choice_list.paint_all(_time)


func _set_columns(cols: float) -> void:
	_choice_cols = cols
	_choice_nav.dirs = GRID_ARROWS if cols > 1 else COLUMN_ARROWS


var has_choices: bool:
	get:
		return _choice_list.buttons.size() > 0


func _clear_choices() -> void:
	for r: ChoiceButton in _choice_list.buttons:
		r.destroy()
	_choice_list.buttons = []
	_choice_views = []
	for c: Node in _choices.get_children():
		_choices.remove_child(c)


## The arrows: up / down in one column, wrapping round (upright); all four in the grid sideways (grid_step). Set with
## the columns.
var _choice_nav: PickList.ListNav = PickList.ListNav.new(COLUMN_ARROWS, func(k: float, n: float, dir: String) -> float:
	return StoryLayout.grid_step(k, n, _choice_cols, dir) if _choice_cols > 1 else PickList.column_step(k, n, dir))


## Handles input for the choice list, as a menu does (PickList: arrows, a continue key, a tap
## on a choice or within the menus' tap margin of it). Returns the picked index (or a locked
## index, so the caller can say why it doesn't work), else -1.
func update_choices(input: SvInput) -> float:
	if _choice_list.buttons.is_empty():
		return -1.0
	return _choice_list.pick(input, _choice_nav, _time)


func update(dt: float) -> void:
	_time += dt
	if _shown < _full.length():
		_shown = JsMath.min(_full.length(), _shown + dt * cps)
		_text.set_text(Names.with_old_words(_full, floorf(_shown), C.white))
	_more.visible = not typing and _choice_list.buttons.is_empty() and JsMath.rem(floorf(_time * 3), 2.0) == 0
	if _choice_list.buttons.size():
		_choice_list.paint_all(_time)
