## Port of src/ui/screens/story/storyMenuScene.ts
## Level select: eight levels, progress, shards, the book.
##
## The TS `actions` object is a Dictionary of Callables with snake_case keys: `play` (ch: ChapterDef), `cont`, `book`,
## `back`, `unlocked` (ch: ChapterDef) -> bool. `state` is the campaign Dictionary (phase 07: camelCase keys, numbers
## floats). The module's `sidewaysMeters` is the static `sideways_meters` (rows are [name, value] Arrays; it gives a
## String or an Array of span Dictionaries `{"text", "color"?}` as PixelText takes them); `${n}` of a meter is
## `_number_text` (CampaignRules' rule: JsJson.number_text, NaN and the infinities by name). Renamed (GDScript names):
## the private `time`, `onBack`, `metersText`, `meterRows`, `sideways`, `layoutSideways` are `_time`, `_on_back`,
## `_meters_text`, `_meter_rows`, `_sideways`, `_layout_sideways`; `bg`, `title`, `sub`, `menu`, `meters`, `game`
## (private in the TS) are readable (tests and automation read them). The rows' closures hold the Game, the actions
## and their chapter, never the scene (no reference cycle).
class_name StoryMenuScene
extends SvScene

## The game's name under LEVELS, and on two lines in a narrow column (sideways on a 4:3 tablet).
const SUB: String = "SUPERVILLAINED: CRUSADER"
const SUB_TWO_LINES: String = "SUPERVILLAINED\nCRUSADER"


## `${n}` of a number (meters are whole; any number keeps the TS's text).
static func _number_text(x: float) -> String:
	if is_nan(x) or is_inf(x):
		return JsNumber.to_str(x)
	return JsJson.number_text(x)


## The meters in the left column held sideways, `max_chars` glyphs wide: one a line ("GRACE 75");
## when one of them does not fit (SUPERVILLAINED 30 on a 4:3 tablet), each name over its value, the
## values in yellow, so a value never sits alone under the wrong name. Pure (tested).
static func sideways_meters(rows: Array, max_chars: float) -> Variant:
	# rows.every(... .length <= maxChars): written `not (... <= max_chars)`, so a NaN width fails it as in the TS.
	var every: bool = true
	for r: Array in rows:
		if not (("%s %s" % [r[0], StoryMenuScene._number_text(r[1])]).length() <= max_chars):
			every = false
			break
	if every:
		var lines: PackedStringArray = PackedStringArray()
		for r: Array in rows:
			lines.append("%s %s" % [r[0], StoryMenuScene._number_text(r[1])])
		return "\n".join(lines)
	var spans: Array = []
	for k: int in rows.size():
		var r: Array = rows[k]
		spans.append({"text": "%s%s\n" % ["\n" if k > 0 else "", r[0]]})
		spans.append({"text": StoryMenuScene._number_text(r[1]), "color": Retro.C.yellow})
	return spans


var bg: SvGraphics = SvGraphics.new()
var title: PixelText = PixelText.new("LEVELS", {"color": Retro.C.yellow, "outline": "#120818", "glow": "self",
	"glow_alpha": 0.3}).set_origin(0.5, 0)
var sub: PixelText = PixelText.new(SUB, {"color": "#9aa4c0", "shadow": "#000000"}).set_origin(0.5, 0)
var menu: Menu
var meters: PixelText = PixelText.new("", {"color": Retro.C.white, "shadow": "#000000", "align": "center",
	"line_gap": 3.0}).set_origin(0.5, 0)
var _time: float = 0.0
var _on_back: Callable
## The meters upright (three lines, the narrowest width) and sideways (sideways_meters, in the left column).
var _meters_text: String
var _meter_rows: Array
## The texts are styled for a view held sideways.
var _sideways: bool = false
var game: Game


func _init(p_game: Game, state: Dictionary, chapters: Array[CampaignTypes.ChapterDef], actions: Dictionary) -> void:
	root = Node2D.new()
	pauses_below = true
	kind = "StoryMenuScene"
	game = p_game
	_on_back = actions["back"]
	var completed: Array = state["completed"]
	# CONTINUE once something is played; a new story starts from LEVEL 1 (the owner: no BEGIN row).
	var items: Array[Menu.MenuItem] = []
	if completed.size() > 0:
		items.append(Menu.item("CONTINUE", actions["cont"], Retro.C.green))
	var g: Game = p_game
	for ch: CampaignTypes.ChapterDef in chapters:
		var done: int = 0
		for s: CampaignTypes.SubLevelDef in ch.sub_levels:
			if completed.has(s.id):
				done += 1
		var open: bool = bool((actions["unlocked"] as Callable).call(ch))
		var shown: String = str(ch.menu_title if ch.menu_title != null else ch.title).to_upper()
		var label: String = "%d %s %d/%d" % [ch.number, shown, done, ch.sub_levels.size()] if open \
			else "%d ? ? ?" % ch.number
		var color: String = "#5a5a6a" if not open else (Retro.C.cyan if done == ch.sub_levels.size() else Retro.C.yellow)
		var played: CampaignTypes.ChapterDef = ch
		var action: Callable = func() -> void:
			if open:
				(actions["play"] as Callable).call(played)
			else:
				g.audio.play("empty")
		items.push_back(Menu.item(label, action, color))
	items.push_back(Menu.item("WONDERS BOOK", actions["book"], Retro.C.pink))
	items.push_back(Menu.item("BACK", actions["back"], Retro.C.white))
	menu = Menu.new(items, 200, 14, 3)
	var m: Dictionary = state["meters"]
	# Three lines: each fits the narrowest logical width (192 px, 24 glyphs).
	_meters_text = "SENTIMENT %s  GRACE %s\nSUPERVILLAINED %s\nCOINS %s" % [_number_text(m["sentiment"]),
		_number_text(m["grace"]), _number_text(m["supervillained"]), _number_text(state["coins"])]
	_meter_rows = [
		["SENTIMENT", float(m["sentiment"])],
		["GRACE", float(m["grace"])],
		["SUPERVILLAINED", float(m["supervillained"])],
		["COINS", float(state["coins"])],
	]
	meters.set_text(_meters_text)
	root.add_child(bg)
	root.add_child(title)
	root.add_child(sub)
	root.add_child(meters)
	root.add_child(menu.root)


func resize(w: float, h: float) -> void:
	bg.clear().rect(0, 0, w, h).fill(0x140a24)
	for k: int in 40:
		bg.rect(JsMath.rem(k * 53.0, w), JsMath.rem(k * 97.0, h), 1, 1).fill(0xffffff, 0.5)
	if Display.is_landscape(w, h):
		_layout_sideways(w, h)
		return
	if _sideways:
		_sideways = false
		title.set_style({"scale": 1.0})
		sub.set_text(SUB).set_style({"max_width": 0.0, "align": "left"})
		meters.set_style({"max_width": 0.0}).set_text(_meters_text)
	title.position = Vector2(JsMath.round(w / 2), 10)
	sub.position = Vector2(JsMath.round(w / 2), 22)
	meters.position = Vector2(JsMath.round(w / 2), 34)
	menu.layout(w / 2, 70)


## Sideways: the heading and the meters in a column on the left, the levels on the right (one
## column of buttons; in columns if the view is too short even for that).
func _layout_sideways(w: float, h: float) -> void:
	var margin: float = 8
	var room: float = h - 12
	var menu_w: float = menu.width_within(room)
	var left_w: float = w - menu_w - margin * 3
	if not _sideways:
		_sideways = true
		title.set_style({"scale": 2.0})
	# A column too narrow for a line (a 4:3 tablet): the game's name on two lines, each meter's
	# name over its value.
	var chars: float = floorf(left_w / PixelFont.pixel_font().advance)
	sub.set_text(SUB if SUB.length() <= chars else SUB_TWO_LINES).set_style({"max_width": left_w, "align": "center"})
	meters.set_text(StoryMenuScene.sideways_meters(_meter_rows, chars)).set_style({"max_width": left_w})
	var cx: float = JsMath.round(margin + left_w / 2)
	var head_h: float = title.text_height + 8 + sub.text_height + 10 + meters.text_height
	var top: float = JsMath.max(margin, JsMath.round((h - head_h) / 2))
	title.position = Vector2(cx, top)
	sub.position = Vector2(cx, top + title.text_height + 8)
	meters.position = Vector2(cx, top + title.text_height + 8 + sub.text_height + 10)
	menu.layout(w - margin - menu_w / 2, JsMath.round((h - menu.height_within(room)) / 2), room)


## Android Back: BACK to the title, as Escape does.
func back() -> void:
	_on_back.call()


func update(dt: float) -> void:
	_time += dt
	if game.input.consume("back"):
		back()
		return
	if _time > 0.3:
		menu.update(dt, game.input)
