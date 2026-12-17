## Port of src/ui/screens/couchScene.ts
## COUCH (title page): Zampanò's "account", a floating paper card with everything the saved
## story holds: the next scene, the scenes done (per level), the ending once it is finished, the
## four meters, the Wonders Book, coins, the costume, the Green Zone best, the play time and
## when it was saved. Read-only; closes with CLOSE, a tap outside it, a continue key (Enter, Space,
## J) or back.
##
## Godot: the summary `s` is Progression's Dictionary (the TS ProgressSummary's keys); `best` the saved record as
## Records.best_for gives it (a Variant: a Dictionary {score, stars, time}, or null), read with JS's truthiness and
## ToNumber (`_best_number`: a missing field is undefined, NaN). `String(x)` and `${x}` of the summary's values are
## `_str` (JS's text: JsJson.number_text, NaN and the infinities by name; the port's null as undefined, or as null for
## the coins). `cardRect` and `closeRect` are `Depth.Rect`s. `Date.now()` of `formatSavedAt(s.savedAt)` is
## CampaignSave.date_now() (the campaign's injectable clock, the harness's fixed time under the runners, else the
## system's: the TS page has one Date.now() for the save and the card); the local time zone is Format's (the system's;
## the harness's Chromium runs in UTC, Format.time_zone_bias 0 in the tests).
## The TS layouts' closures over `let y` (`add`, `right`, `rule`, `pair`, `row`; sideways `put`, `putRight`, `rule`,
## `row`, `pair`) are methods over the members `_y`, `_pad`, `_inner` (and sideways `_col_w`, `_x0`, `_half`,
## `_roomy`, `_pitch`): `_add`, `_right`, `_rule`, `_pair`, `_row`; `_put`, `_put_right`, `_side_rule`, `_side_row`,
## `_side_pair`; `text` is `_text`. Renamed (GDScript names): the private `layout`, `layoutSideways`, `close`, `w`,
## `h`, `time`, `closed`, `game`, `onClose` are `_layout`, `_layout_sideways`, `_close`, `_w`, `_h`, `_time`,
## `_closed`, `_game`, `_on_close`; `closeButton`, `cardRect`, `closeRect` are `close_button`, `card_rect`,
## `close_rect`; the private `dim`, `card`, `body`, `gfx`, `s`, `best` are readable (tests read them). The loops'
## block-scoped `bx` (a meter's bar) and sideways `[bx, by, bw, bh]` are `bar_x` and `mx`, `my`, `mw`, `mh`.
## PIXI's `destroy({ children: true })` of the body's old children is `remove_child` plus `queue_free()`; the graphics
## and CLOSE, kept across layouts, are freed with the scene when no layout put them back (`NOTIFICATION_PREDELETE`).
class_name CouchScene
extends SvScene

const K := Config.COUCH

const ORANGE_INK: String = "#b85a00"
const METERS: Array[Dictionary] = [
	{"key": "sentiment", "label": "SENTIMENT", "color": 0x3a9ee0},
	{"key": "supervillained", "label": "SUPERVILLAINED", "color": 0xe02030},
	{"key": "grace", "label": "GRACE", "color": 0xe0a800},
	{"key": "standing", "label": "STANDING", "color": 0x2e9e4a},
]
const DONE: float = 0x2e9e4a
const PART: float = 0xff9a1f
## Sideways: a column this wide holds a meter's label, bar and value on one row, and two counts a row.
const SIDEWAYS_ROOMY_COLUMN: float = 176

var dim: SvGraphics = SvGraphics.new()
var card: SvGraphics = SvGraphics.new()
var body: Node2D = Node2D.new()
var gfx: SvGraphics = SvGraphics.new()
var close_button: PaperCard.CardButton = PaperCard.CardButton.new("CLOSE", ORANGE_INK)
var s: Dictionary
var best: Variant
var _w: float = 216
var _h: float = 400
var _time: float = 0
var card_rect: Depth.Rect = Depth.Rect.new(0, 0, 0, 0)
var close_rect: Depth.Rect = Depth.Rect.new(0, 0, 0, 0)
var _game: Game
var _on_close: Callable
var _closed: bool = false

# The layouts' running state (the TS closures' `let y` and the constants they read).
var _y: float = 0
var _pad: float = 0
var _inner: float = 0
var _col_w: float = 0
var _x0: float = 0
var _half: float = 0
var _roomy: bool = false
var _pitch: float = 0


func _init(p_game: Game, p_on_close: Callable) -> void:
	_game = p_game
	_on_close = p_on_close
	kind = "CouchScene"
	root = Node2D.new()
	## The title keeps animating behind the card (it ignores input while covered).
	pauses_below = false
	s = Progression.progress_summary(CampaignSave.load_campaign(), Chapters.CHAPTERS)
	best = Records.best_for(str(Levels.LEVELS[0]["id"]))
	root.add_child(dim)
	root.add_child(card)
	root.add_child(body)


func resize(width: float, height: float) -> void:
	_w = width
	_h = height
	dim.clear().rect(0, 0, width, height).fill(0x000000, K.DIM)
	_layout()


## Builds the card's contents for this width (cheap: a few dozen small texts).
func _layout() -> void:
	if Display.is_landscape(_w, _h):
		_layout_sideways()
		return
	var w: float = _w
	var h: float = _h
	_clear_body()
	var g: SvGraphics = gfx.clear()
	body.add_child(g)
	var cw: float = JsMath.min(w - 12, K.CARD_WIDTH)
	var pad: float = 10
	var inner: float = cw - pad * 2
	_pad = pad
	_inner = inner
	_y = 0

	var heading: PaperCard.BoldText = PaperCard.BoldText.new("COUCH", ORANGE_INK, 2)
	_add(heading, JsMath.round((inner - PaperCard.text_w(heading)) / 2), 5)
	var sub: PixelText = _text("ZAMPANO'S SAVED STORY" if s["started"] else "NO STORY SAVED YET", PaperCard.FADED)
	_add(sub, JsMath.round((inner - sub.text_width) / 2), 2)
	_rule(4, 6)

	# The story: where Continue goes, or the ending.
	if _truthy(s["next"]):
		var next: Dictionary = s["next"]
		_add(PaperCard.BoldText.new("NEXT" if s["started"] else "FIRST", PaperCard.INK), 0, 3)
		_add(_text("LEVEL %s: %s %s" % [_str(next["level"]), _str(next["id"]), str(next["title"]).to_upper()],
			PaperCard.INK, inner - 8), 8, 6)
	else:
		_add(PaperCard.BoldText.new("THE STORY IS FINISHED", PaperCard.INK), 0, 3)
		_add(_text("ENDING: %s" % ("THE KNIGHT" if s["ending"] == "knight" else "THE WITNESS"), PaperCard.INK), 8, 6)
	var pct: float = JsMath.round((float(s["done"]) * 100) / float(s["total"])) if _truthy(s["total"]) else 0.0
	_add(PaperCard.BoldText.new("SCENES", PaperCard.INK), 0, -8)
	_right("%s / %s  %s%%" % [_str(s["done"]), _str(s["total"]), _str(pct)])
	_y += 12
	# One cell per level, filled with its share of scenes done.
	var levels: Array = s["levels"]
	var gap: float = 2
	var cell_w: float = floorf((inner - gap * (levels.size() - 1)) / levels.size())
	var cell_h: float = 14
	var row_x: float = pad + floorf((inner - (cell_w * levels.size() + gap * (levels.size() - 1))) / 2)
	for k: int in levels.size():
		var l: Dictionary = levels[k]
		var x: float = row_x + k * (cell_w + gap)
		var f: float = float(l["done"]) / float(l["total"]) if _truthy(l["total"]) else 0.0
		if f > 0:
			var fh: float = JsMath.max(1, JsMath.round((cell_h - 2) * f))
			g.rect(x + 1, _y + cell_h - 1 - fh, cell_w - 2, fh).fill(DONE if f >= 1 else PART, 0.85 if f >= 1 else 0.7)
		Retro.frame_rect(g, x, _y, cell_w, cell_h, ColorUtil.hex(PaperCard.INK), 0.8)
		var n: PixelText = _text(_str(l["number"]), "#ffffff" if f >= 1 else PaperCard.INK)
		n.position = Vector2(x + JsMath.round((cell_w - n.text_width) / 2), _y + 4)
		body.add_child(n)
	_y += cell_h
	_rule(7, 6)

	# The meters: the label, a bar between it and the value (narrower on narrow screens).
	var label_w: float = _longest_label() * 8 + 4
	var value_w: float = 30
	var bar_w: float = JsMath.max(16, JsMath.min(K.BAR_WIDTH, inner - label_w - value_w))
	for m: Dictionary in METERS:
		var v: float = JsMath.round(_meter(m["key"]))
		var label: PixelText = _text(m["label"])
		label.position = Vector2(pad, _y)
		body.add_child(label)
		var bar_x: float = pad + inner - value_w - bar_w
		g.rect(bar_x, _y + 1, bar_w, 6).fill(ColorUtil.hex(PaperCard.INK), 0.15)
		g.rect(bar_x, _y + 1, JsMath.round((bar_w * JsMath.max(0, JsMath.min(100, v))) / 100), 6).fill(float(m["color"]))
		Retro.frame_rect(g, bar_x, _y + 1, bar_w, 6, ColorUtil.hex(PaperCard.INK), 0.5)
		_right(_num_text(v))
		_y += 11
	_rule(2, 6)

	# The book and the rest, two columns.
	_half = floorf(inner / 2) + 4
	_pair(["VALUES", _str(s["values"])], ["MARVELS", _str(s["marvels"])])
	_pair(["THINGS", _str(s["items"])], ["LESSONS", _str(s["shards"])])
	_pair(["COINS", _str(s["coins"], "null")], [])
	_row("COSTUME", "ARMOUR" if s["costume"] == "knight" else "MAIL" if s["costume"] == "mail" else "NONE")
	_y += 2
	_add(PaperCard.BoldText.new("GREEN ZONE BEST", PaperCard.INK), 0, 4)
	if _truthy(best):
		_pair(["SCORE", Scoring.format_score(_best_number("score"))],
			["STARS", _num_text(JsMath.round(_best_number("stars")))])
		_pair(["TIME", Scoring.format_time(_best_number("time"))], [])
	else:
		_add(_text("NOT WALKED YET", PaperCard.FADED), 8, 2)
	_rule(3, 6)

	_row("PLAY TIME", Format.format_play_time(float(s["playTime"])))
	_row("SAVED", Format.format_saved_at(s["savedAt"], CampaignSave.date_now()))
	_y += 3

	# CLOSE.
	var bx: float = JsMath.round((cw - close_button.caption_width - 16) / 2)
	var size: Dictionary = close_button.place(bx, _y, Retro.C.orange, ORANGE_INK)
	var bw: float = size["w"]
	var bh: float = size["h"]
	body.add_child(close_button)
	_y += bh

	var card_h: float = _y + pad * 2
	var cx: float = JsMath.round((w - cw) / 2)
	var cy: float = JsMath.max(4, JsMath.round((h - card_h) / 2))
	card_rect = Depth.Rect.new(cx, cy, cw, card_h)
	close_rect = Depth.Rect.new(cx + bx, cy + pad + _y - bh, bw, bh)
	body.position = Vector2(cx, cy + pad)
	PaperCard.draw_paper_card(card, cx, cy, cw, card_h, Retro.C.orange, ORANGE_INK)


## The upright layout's `add`: at (pad + x, y), then y past its text and `gap`.
func _add(o: Node2D, x: float, gap: float) -> Node2D:
	o.position = Vector2(_pad + x, _y)
	body.add_child(o)
	_y += JsMath.round(PaperCard.text_h(o)) + gap
	return o


func _text(t: String, color: String = PaperCard.INK, max_width: float = 0) -> PixelText:
	return PixelText.new(t, {"color": color, "max_width": max_width, "line_gap": 3.0})


## The upright layout's `right`: right-aligned on the card's inner edge, at y.
func _right(t: String, color: String = PaperCard.INK) -> void:
	var p: PixelText = _text(t, color)
	p.position = Vector2(_pad + _inner - JsMath.round(p.text_width), _y)
	body.add_child(p)


func _rule(gap_before: float, gap_after: float) -> void:
	_y += gap_before
	gfx.rect(_pad, _y, _inner, 1).fill(ColorUtil.hex(PaperCard.INK), 0.6)
	_y += 1 + gap_after


## The upright layout's `pair`: [label, value] twice on a row; `b` empty for the TS's null.
func _pair(a: Array[String], b: Array[String]) -> void:
	var l1: PixelText = _text(a[0], PaperCard.FADED)
	l1.position = Vector2(_pad, _y)
	var v1: PixelText = _text(a[1])
	v1.position = Vector2(_pad + _half - 8 - JsMath.round(v1.text_width), _y)
	body.add_child(l1)
	body.add_child(v1)
	if not b.is_empty():
		var l2: PixelText = _text(b[0], PaperCard.FADED)
		l2.position = Vector2(_pad + _half, _y)
		body.add_child(l2)
		_right(b[1])
	_y += 11


func _row(label: String, value: String) -> void:
	_add(_text(label, PaperCard.FADED), 0, -8)
	_right(value)
	_y += 11


## Sideways: the card twice as wide, COUCH and its subtitle on one row, then two columns: the
## story (next scene, scenes per level, the meters) on the left, the counts, the Green Zone best,
## the play time and CLOSE on the right. In a narrow view (a tablet) the columns are narrower:
## every count on its own row, the meters' bars under their names.
func _layout_sideways() -> void:
	var w: float = _w
	var h: float = _h
	_clear_body()
	var g: SvGraphics = gfx.clear()
	body.add_child(g)
	var cw: float = JsMath.min(w - 12, K.CARD_WIDTH * 2 + 12)
	var pad: float = 10
	var gutter: float = 14
	var col_w: float = floorf((cw - pad * 2 - gutter) / 2)
	var roomy: bool = col_w >= SIDEWAYS_ROOMY_COLUMN
	if not roomy:
		cw = JsMath.min(w - 8, K.CARD_WIDTH * 2 + 12)
		pad = 6
		gutter = 12
		col_w = floorf((cw - pad * 2 - gutter) / 2)
	var inner: float = cw - pad * 2
	var pitch: float = 11 if roomy else 10
	_pad = pad
	_inner = inner
	_col_w = col_w
	_roomy = roomy
	_pitch = pitch

	# COUCH and its subtitle on one row, a rule under them across the card.
	var heading: Node2D = _put(PaperCard.BoldText.new("COUCH", ORANGE_INK, 2), 0, 0)
	var sub: PixelText = _text("ZAMPANO'S SAVED STORY" if s["started"] else "NO STORY SAVED YET", PaperCard.FADED)
	_put(sub, inner - JsMath.round(sub.text_width), JsMath.round(PaperCard.text_h(heading)) - 8)
	var top: float = JsMath.round(PaperCard.text_h(heading)) + 4
	_side_rule(0, top, inner)
	top += 7

	# The left column: the story.
	_y = top
	if _truthy(s["next"]):
		var next: Dictionary = s["next"]
		_y += JsMath.round(PaperCard.text_h(_put(PaperCard.BoldText.new("NEXT" if s["started"] else "FIRST",
			PaperCard.INK), 0, _y))) + 3
		_y += JsMath.round((_put(_text("LEVEL %s: %s %s" % [_str(next["level"]), _str(next["id"]),
			str(next["title"]).to_upper()], PaperCard.INK, col_w - 8), 8, _y) as PixelText).text_height) + 6
	else:
		_y += JsMath.round(PaperCard.text_h(_put(PaperCard.BoldText.new("THE STORY IS FINISHED", PaperCard.INK, 1,
			col_w), 0, _y))) + 3
		_y += JsMath.round((_put(_text("ENDING: %s" % ("THE KNIGHT" if s["ending"] == "knight" else "THE WITNESS"),
			PaperCard.INK, col_w - 8), 8, _y) as PixelText).text_height) + 6
	var pct: float = JsMath.round((float(s["done"]) * 100) / float(s["total"])) if _truthy(s["total"]) else 0.0
	_put(PaperCard.BoldText.new("SCENES", PaperCard.INK), 0, _y)
	_put_right("%s / %s  %s%%" % [_str(s["done"]), _str(s["total"]), _str(pct)], col_w, _y)
	_y += 12
	var levels: Array = s["levels"]
	var gap: float = 2
	var cell_w: float = floorf((col_w - gap * (levels.size() - 1)) / levels.size())
	var cell_h: float = 14
	var row_x: float = pad + floorf((col_w - (cell_w * levels.size() + gap * (levels.size() - 1))) / 2)
	for k: int in levels.size():
		var l: Dictionary = levels[k]
		var x: float = row_x + k * (cell_w + gap)
		var f: float = float(l["done"]) / float(l["total"]) if _truthy(l["total"]) else 0.0
		if f > 0:
			var fh: float = JsMath.max(1, JsMath.round((cell_h - 2) * f))
			g.rect(x + 1, _y + cell_h - 1 - fh, cell_w - 2, fh).fill(DONE if f >= 1 else PART, 0.85 if f >= 1 else 0.7)
		Retro.frame_rect(g, x, _y, cell_w, cell_h, ColorUtil.hex(PaperCard.INK), 0.8)
		var n: PixelText = _text(_str(l["number"]), "#ffffff" if f >= 1 else PaperCard.INK)
		n.position = Vector2(x + JsMath.round((cell_w - n.text_width) / 2), _y + 4)
		body.add_child(n)
	_y += cell_h + 7
	_side_rule(0, _y, col_w)
	_y += 7
	# The meters: label, bar, value on a row; in a narrow column the bar under them.
	var label_w: float = _longest_label() * 8 + 4
	var value_w: float = 30
	var bar_w: float = JsMath.min(K.BAR_WIDTH, col_w - label_w - value_w)
	for m: Dictionary in METERS:
		var v: float = JsMath.round(_meter(m["key"]))
		_put(_text(m["label"]), 0, _y)
		_put_right(_num_text(v), col_w, _y)
		var mx: float = pad + col_w - value_w - bar_w if roomy else pad
		var my: float = _y + 1 if roomy else _y + 9
		var mw: float = bar_w if roomy else col_w
		var mh: float = 6 if roomy else 3
		g.rect(mx, my, mw, mh).fill(ColorUtil.hex(PaperCard.INK), 0.15)
		g.rect(mx, my, JsMath.round((mw * JsMath.max(0, JsMath.min(100, v))) / 100), mh).fill(float(m["color"]))
		if roomy:
			Retro.frame_rect(g, mx, my, mw, mh, ColorUtil.hex(PaperCard.INK), 0.5)
		_y += 11 if roomy else 14
	var left_bottom: float = _y - (3 if roomy else 2)

	# The right column: the book and the rest, two counts a row when they fit.
	_x0 = col_w + gutter
	var x0: float = _x0
	_y = top
	_half = floorf(col_w / 2) + 4
	_side_pair(["VALUES", _str(s["values"])], ["MARVELS", _str(s["marvels"])])
	_side_pair(["THINGS", _str(s["items"])], ["LESSONS", _str(s["shards"])])
	_side_pair(["COINS", _str(s["coins"], "null")], [])
	_side_row("COSTUME", "ARMOUR" if s["costume"] == "knight" else "MAIL" if s["costume"] == "mail" else "NONE")
	_y += 2
	_y += JsMath.round(PaperCard.text_h(_put(PaperCard.BoldText.new("GREEN ZONE BEST", PaperCard.INK), x0, _y))) + 4
	if _truthy(best):
		_side_pair(["SCORE", Scoring.format_score(_best_number("score"))],
			["STARS", _num_text(JsMath.round(_best_number("stars")))])
		_side_pair(["TIME", Scoring.format_time(_best_number("time"))], [])
	else:
		_put(_text("NOT WALKED YET", PaperCard.FADED), x0 + 8, _y)
		_y += pitch
	_y += 2
	_side_rule(x0, _y, col_w)
	_y += 6
	_side_row("PLAY TIME", Format.format_play_time(float(s["playTime"])))
	_side_row("SAVED", Format.format_saved_at(s["savedAt"], CampaignSave.date_now()))

	# CLOSE at the foot of the right column, level with the end of the left one if that is lower.
	var bw: float = JsMath.round(close_button.caption_width) + 16
	var bx: float = pad + x0 + JsMath.round((col_w - bw) / 2)
	var by: float = JsMath.max(_y + 2, left_bottom - 15)
	var bh: float = close_button.place(bx, by, Retro.C.orange, ORANGE_INK)["h"]
	body.add_child(close_button)

	var card_h: float = JsMath.max(left_bottom, by + bh) + pad * 2
	var cx: float = JsMath.round((w - cw) / 2)
	var cy: float = JsMath.max(4, JsMath.round((h - card_h) / 2))
	card_rect = Depth.Rect.new(cx, cy, cw, card_h)
	close_rect = Depth.Rect.new(cx + bx, cy + pad + by, bw, bh)
	body.position = Vector2(cx, cy + pad)
	PaperCard.draw_paper_card(card, cx, cy, cw, card_h, Retro.C.orange, ORANGE_INK)


## The sideways layout's `put`: at (pad + x, y).
func _put(o: Node2D, x: float, y: float) -> Node2D:
	o.position = Vector2(_pad + x, y)
	body.add_child(o)
	return o


## Right-aligned at `right` (px from the body's left padding).
func _put_right(t: String, right: float, y: float, color: String = PaperCard.INK) -> Node2D:
	var p: PixelText = _text(t, color)
	return _put(p, right - JsMath.round(p.text_width), y)


func _side_rule(x: float, y: float, width: float) -> void:
	gfx.rect(_pad + x, y, width, 1).fill(ColorUtil.hex(PaperCard.INK), 0.6)


func _side_row(label: String, value: String) -> void:
	_put(_text(label, PaperCard.FADED), _x0, _y)
	_put_right(value, _x0 + _col_w, _y)
	_y += _pitch


## The sideways layout's `pair`; `b` empty for the TS's null.
func _side_pair(a: Array[String], b: Array[String]) -> void:
	if not _roomy:
		_side_row(a[0], a[1])
		if not b.is_empty():
			_side_row(b[0], b[1])
		return
	_put(_text(a[0], PaperCard.FADED), _x0, _y)
	_put_right(a[1], _x0 + _half - 8, _y)
	if not b.is_empty():
		_put(_text(b[0], PaperCard.FADED), _x0 + _half, _y)
		_put_right(b[1], _x0 + _col_w, _y)
	_y += _pitch


## `for (const c of this.body.removeChildren()) if (c !== this.gfx && c !== this.closeButton) c.destroy(...)`.
func _clear_body() -> void:
	for c: Node in body.get_children():
		body.remove_child(c)
		if c != gfx and c != close_button:
			c.queue_free()


## `Math.max(...METERS.map((m) => m.label.length))`.
static func _longest_label() -> float:
	var longest: float = -INF
	for m: Dictionary in METERS:
		longest = JsMath.max(longest, float((m["label"] as String).length()))
	return longest


## `s.meters[key]` as Math.round reads it (ToNumber; a missing key is undefined, NaN).
func _meter(key: String) -> float:
	var meters: Variant = s["meters"]
	if not (meters is Dictionary) or not (meters as Dictionary).has(key):
		return NAN
	return JsJson.to_number((meters as Dictionary)[key])


## `this.best.<key>` as formatScore, Math.round and formatTime read it (ToNumber; undefined, NaN, when `best` is no
## object or has no such field).
func _best_number(key: String) -> float:
	if not (best is Dictionary) or not (best as Dictionary).has(key):
		return NAN
	return JsJson.to_number((best as Dictionary)[key])


## `${x}` of a number: JsJson.number_text, NaN and the infinities by name.
static func _num_text(x: float) -> String:
	if is_nan(x) or is_inf(x):
		return JsNumber.to_str(x)
	return JsJson.number_text(x)


## JS's `String(v)` of a value the summary holds (a number, a string, or what a damaged save gives). The port's null
## stands for both of JS's: `nil_text` says which the value can be (undefined for a book count, `_length`'s; null for
## the coins, a saved value the load keeps as it is).
static func _str(v: Variant, nil_text: String = "undefined") -> String:
	match typeof(v):
		TYPE_NIL:
			return nil_text
		TYPE_BOOL:
			return "true" if v else "false"
		TYPE_FLOAT, TYPE_INT:
			return _num_text(float(v))
		TYPE_STRING, TYPE_STRING_NAME:
			return str(v)
		TYPE_ARRAY:
			var parts: PackedStringArray = []
			for x: Variant in v:
				parts.append("" if x == null else _str(x))
			return ",".join(parts)
	return "[object Object]"


## JS truthiness of a value (an object or an array is truthy; null, false, 0, NaN and "" are not).
static func _truthy(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL:
			return false
		TYPE_BOOL:
			return v
		TYPE_FLOAT, TYPE_INT:
			return float(v) != 0.0 and not is_nan(float(v))
		TYPE_STRING, TYPE_STRING_NAME:
			return not str(v).is_empty()
	return true


## Android Back: closes the card, as Escape does.
func back() -> void:
	_close()


func update(dt: float) -> void:
	_time += dt
	var input: SvInput = _game.input
	if input.consume("back"):
		_close()
		return
	if _time < 0.25:
		return
	if input.consume_continue():
		_close()
		return
	var r: Depth.Rect = card_rect
	var c: Depth.Rect = close_rect
	for t: InputTypes.Tap in input.consume_taps():
		var outside: bool = t.x < r.x or t.x > r.x + r.w or t.y < r.y or t.y > r.y + r.h
		var on_close: bool = t.x >= c.x - 6 and t.x <= c.x + c.w + 6 and t.y >= c.y - 5 and t.y <= c.y + c.h + 5
		if outside or on_close:
			_close()
			return


func _close() -> void:
	if _closed:
		return
	_closed = true
	_game.audio.play("click")
	_on_close.call()


## Godot-only: the graphics and CLOSE live outside the body between layouts (and before the first): freed with the
## scene when no layout put them back (the TS's collector takes them).
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for n: Variant in [gfx, close_button]:
		if is_instance_valid(n):
			var node: Node = n
			if node.get_parent() == null and not node.is_queued_for_deletion():
				node.free()
