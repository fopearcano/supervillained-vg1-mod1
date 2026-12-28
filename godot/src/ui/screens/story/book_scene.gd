## Port of src/ui/screens/story/bookScene.ts
## The Wonders Book: meters, values, marvels, things brought home, the knight's lessons and kit, the
## treats, remembered lines, and last the One-Dog Band's page (ui/story/band/band_page.gd: its own taps and keys; BAND >
## jumps to it).
##
## `state` is the campaign Dictionary (phase 07: camelCase keys, numbers floats, lists untyped Arrays); `on_close` a
## Callable. The TS interface `BookRow` is the inner class `BookRow` (`icon` "" when the TS leaves it out); `texts` (the
## TS Map) a Dictionary keyed by the rows, in insertion order. `${n}` of a meter or a count is `_number_text`
## (CampaignRules' rule: JsJson.number_text, NaN and the infinities by name). Renamed (GDScript names): the private
## `build`, `paginate`, `textFor`, `rowHeight`, `clearTexts`, `show`, `showRows`, `turn` are `_build`, `_paginate`,
## `_text_for`, `_row_height`, `_clear_texts`, `_show`, `_show_rows`, `_turn`; the getters `spreads`, `onBand`,
## `columnWidth` are the read-only properties `spreads`, `on_band`, `column_width`; `pageRoot`, `bandTab`, `lastSpreads`,
## `onClose` are `page_root`, `band_tab`, `last_spreads`, `on_close`; the private fields `bg`, `title`, `foot`, `band`,
## `rows`, `pages`, `texts`, `page`, `w`, `h`, `time`, `wide`, `game`, `state` are readable (tests read them). PIXI's
## `position.set` of the BAND > tab is its `place` (band_page.gd keeps the doubles `contains` reads).
## Godot-only: a PixelText the TS lets the collector take (built to measure a row and never shown, or still in `texts`
## when the scene is dropped without `exit`) is freed with the scene (`NOTIFICATION_PREDELETE`); the icons PIXI's
## `removeChildren()` drops in `_clear_texts` are queued for freeing.
class_name BookScene
extends SvScene


## One row of the Book (the TS interface BookRow).
class BookRow:
	extends RefCounted
	var text: String
	var head: bool
	## A SpriteKey, "" for none (the TS's undefined).
	var icon: String

	func _init(p_text: String, p_head: bool = false, p_icon: String = "") -> void:
		text = p_text
		head = p_head
		icon = p_icon


var bg: SvGraphics = SvGraphics.new()
var title: PixelText = PixelText.new("WONDERS BOOK", {"color": Retro.C.yellow, "scale": 2.0, "outline": "#3a2410",
	"glow": "self", "glow_alpha": 0.25}).set_origin(0.5, 0)
var page_root: Node2D = Node2D.new()
var foot: PixelText = PixelText.new("", {"color": "#6a4a20"}).set_origin(0.5, 0)
## The band's page, the last one (a spread of its own sideways).
var band: BandPage
## When the page last turned (`time`).
var _turned_at: float = -INF
## Straight to the band's page, from any other.
var band_tab: BandPage.PaperButton = BandPage.PaperButton.new("BAND >")
var rows: Array[BookRow] = []
## The pages, each an Array[BookRow].
var pages: Array = []
## One text per row, built once per layout and reused for paging and drawing.
var texts: Dictionary = {}
var page: int = 0
var w: float = 216
var h: float = 400
var time: float = 0.0
## Held sideways: an open book, two pages side by side (each a column of rows, `pages` holding the
## columns and `page` the spread shown).
var wide: bool = false
## The page count at the last layout (turning the phone on the band's page keeps it there).
var last_spreads: int = 0
var game: Game
var state: Dictionary
var on_close: Callable


func _init(p_game: Game, p_state: Dictionary, p_on_close: Callable) -> void:
	root = Node2D.new()
	pauses_below = true
	kind = "BookScene"
	game = p_game
	state = p_state
	on_close = p_on_close
	band = BandPage.new(p_game, p_state["band"])
	root.add_child(bg)
	root.add_child(title)
	root.add_child(page_root)
	root.add_child(foot)
	root.add_child(band)
	root.add_child(band_tab)


## `${n}` of a number (meters and counts are whole; any number keeps the TS's text).
static func _number_text(x: float) -> String:
	if is_nan(x) or is_inf(x):
		return JsNumber.to_str(x)
	return JsJson.number_text(x)


## The build's `section`: a heading, each entry (or `empty`), and a gap. `fmt` empty is the TS's default,
## `(v) => v.toUpperCase()` (JS's toUpperCase is Godot's to_upper for the Book's entries, the game's ASCII text).
static func _section(out: Array[BookRow], head: String, list: Array, icon: String, empty: String = "NONE YET",
		fmt: Callable = Callable()) -> void:
	out.push_back(BookRow.new(head, true))
	if not list.size():
		out.push_back(BookRow.new(empty))
	for v: Variant in list:
		var text: String = str(v).to_upper() if fmt.is_null() else fmt.call(str(v))
		out.push_back(BookRow.new(text, false, icon))
	out.push_back(BookRow.new(""))


func _build() -> void:
	var s: Dictionary = state
	var meters: Dictionary = s["meters"]
	var book: Dictionary = s["book"]
	var kit: Dictionary = s["kit"]
	var belly: Dictionary = s["belly"]
	var out: Array[BookRow] = []
	out.push_back(BookRow.new("THE METERS", true))
	out.push_back(BookRow.new("SENTIMENT %s" % BookScene._number_text(meters["sentiment"]), false, "tear"))
	var sv: float = meters["supervillained"]
	out.push_back(BookRow.new("SUPERVILLAINED %s%s" % [BookScene._number_text(sv), " (FULL)" if sv >= 100 else ""], false,
		"tri"))
	out.push_back(BookRow.new("GRACE %s" % BookScene._number_text(meters["grace"]), false, "cross"))
	out.push_back(BookRow.new("STANDING %s" % BookScene._number_text(meters["standing"]), false, "coin"))
	out.push_back(BookRow.new(""))
	BookScene._section(out, "AT HOME (BROUGHT BACK)", book["items"], "relic", "NOTHING YET")
	BookScene._section(out, "MARVELS SEEN", book["marvels"], "sparkle")
	BookScene._section(out, "VALUES LEARNED", book["values"], "cross")
	BookScene._section(out, "THE KNIGHT'S LESSONS", book["shards"], "shard")
	# The knight's kit (systems/campaign/kit.gd): each piece found, drawn, with its line.
	var found: Array = kit["found"]
	out.push_back(BookRow.new("THE KNIGHT'S KIT %d/%d" % [found.size(), Kit.KIT_PIECES.size()], true))
	if not found.size():
		out.push_back(BookRow.new("NONE YET. A DOG FINDS THINGS BY THE NOSE, OFF THE PATH"))
	for k: Kit.KitPiece in Kit.KIT_PIECES:
		if found.has(k.id):
			out.push_back(BookRow.new("%s. %s" % [k.name, k.line], false, k.sprite))
	out.push_back(BookRow.new(""))
	# What the treats came to (systems/campaign/belly.gd).
	out.push_back(BookRow.new("TREATS", true))
	out.push_back(BookRow.new("EATEN %s" % BookScene._number_text(belly["treats"]), false, "treat"))
	out.push_back(BookRow.new("POOPS %s" % BookScene._number_text(belly["poops"]), false, "poop"))
	out.push_back(BookRow.new("BULLIES BARKED OFF THEM %s" % BookScene._number_text(belly["shooed"]), false, "barkIcon"))
	out.push_back(BookRow.new(""))
	var quoted: Callable = func(v: String) -> String: return "\"%s\"" % v.to_upper()
	BookScene._section(out, "REMEMBERED (IT MADE NO SENSE)", book["remembered"], "thought", "NOTHING YET", quoted)
	rows = out


## Pages turned by a tap: the pages, or sideways the spreads of two; and the band's page.
var spreads: int:
	get:
		return (ceili(pages.size() / 2.0) if wide else pages.size()) + 1


## The band's page is showing (the last).
var on_band: bool:
	get:
		return page == spreads - 1


## Width of a sideways page's text (from its left margin to its right one).
var column_width: float:
	get:
		return JsMath.round(w / 2) - 24


## The page at `i` (null where the TS reads undefined: past the end, or before the start).
func _page_at(i: int) -> Variant:
	return pages[i] if i >= 0 and i < pages.size() else null


## Splits rows into pages by their real (wrapped) height.
func _paginate() -> void:
	pages = []
	var avail: float = h - 54 if wide else h - 70
	var cur: Array[BookRow] = []
	var used: float = 0.0
	for r: BookRow in rows:
		var hgt: float = _row_height(r)
		if used + hgt > avail and cur.size():
			# Never leave a heading alone at the bottom of a page.
			var carry: Array[BookRow] = []
			if cur[cur.size() - 1].head:
				carry.push_back(cur.pop_back())
			pages.push_back(cur)
			cur = carry
			used = 0.0
			for c: BookRow in carry:
				used = used + _row_height(c)
			if not r.text:
				continue
		cur.push_back(r)
		used += hgt
	if cur.size():
		pages.push_back(cur)
	page = mini(page, spreads - 1)


func _text_for(r: BookRow) -> PixelText:
	var t: PixelText = texts.get(r)
	if t == null:
		var max_width: float = column_width - (16.0 if r.icon else 0.0) if wide else w - (40.0 if r.icon else 24.0)
		t = PixelText.new(r.text, {"color": "#8a2a10" if r.head else "#3a2410", "max_width": max_width,
			"line_gap": 2.0})
		texts[r] = t
	return t


func _row_height(r: BookRow) -> float:
	if not r.text:
		return 6
	return JsMath.max(12.0 if r.icon else 0.0, _text_for(r).text_height) + 4


func exit() -> void:
	# Leaving the Book stops the band's loop, scheduled notes and all.
	band.stop()
	_clear_texts()


func _clear_texts() -> void:
	for c: Node in page_root.get_children():
		page_root.remove_child(c)
		# Godot-only: the icons PIXI's removeChildren() lets the collector take.
		if not (c is PixelText):
			c.queue_free()
	for t: PixelText in texts.values():
		t.queue_free()
	texts.clear()


func _show() -> void:
	# Texts are owned by `texts`; icons are made per page.
	for c: Node in page_root.get_children():
		page_root.remove_child(c)
		if not (c is PixelText):
			c.queue_free()
	var band_on: bool = on_band
	# Off the band's page (turned back, or a resize that moved the reader) the loop stops: it is
	# only played, and heard, while it shows.
	if not band_on:
		band.stop()
	band.visible = band_on
	band_tab.visible = not band_on
	foot.visible = not band_on
	if band_on:
		return
	if wide:
		_show_rows(_page_at(page * 2), 0, 32)
		_show_rows(_page_at(page * 2 + 1), JsMath.round(w / 2), 32)
	else:
		_show_rows(_page_at(page), 0, 40)
	foot.set_text("%d/%d  TAP: NEXT" % [page + 1, spreads])


## One page's rows, from (x0, top): the page's left edge (its text 12 px in) and its first row.
func _show_rows(page_rows: Variant, x0: float, top: float) -> void:
	var y: float = top
	var list: Array = page_rows if page_rows != null else []
	for r: BookRow in list:
		if not r.text:
			y += 6
			continue
		var t: PixelText = _text_for(r)
		var x: float = x0 + 12
		if r.icon:
			var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name(r.icon))
			var icon: Sprite2D = Sprite2D.new()
			icon.centered = false
			icon.texture = tex.texture
			# PIXI's anchor 0.5: half the texture's (orig) size.
			icon.offset = Vector2(-0.5 * tex.width(), -0.5 * tex.height())
			icon.position = Vector2(x0 + 18, y + 4)
			page_root.add_child(icon)
			x = x0 + 28
		t.position = Vector2(x, y)
		page_root.add_child(t)
		y += _row_height(r)


func resize(p_w: float, p_h: float) -> void:
	# The reader's place: the first row shown, by its place in the book (a page upright, a spread of
	# two sideways, cut at other heights), so turning the phone keeps it on screen.
	var shown_page: Variant = _page_at(page * 2) if wide else _page_at(page)
	var shown: BookRow = null
	if shown_page != null and (shown_page as Array).size() > 0:
		shown = (shown_page as Array)[0]
	var anchor: int = maxi(0, rows.find(shown)) if shown != null else 0
	# Read before the pages are cut again (paginate clamps the page to the new count).
	var was_on_band: bool = last_spreads > 0 and on_band
	w = p_w
	h = p_h
	wide = Display.is_landscape(p_w, p_h)
	bg.clear().rect(0, 0, p_w, p_h).fill(0x1a0e06)
	bg.rect(4, 4, p_w - 8, p_h - 8).fill(0xf0dcb0)
	bg.rect(4, 4, p_w - 8, 2).fill(0xc8a060)
	if wide:
		# An open book: the fold between its two pages, under the title, above the foot.
		var fx: float = JsMath.round(p_w / 2)
		bg.rect(fx - 4, 28, 8, p_h - 52).fill(0xc8a060, 0.3)
		bg.rect(fx - 1, 28, 2, p_h - 52).fill(0xa07840, 0.7)
		title.position = Vector2(fx, 8)
		foot.set_origin(0.5, 0).position = Vector2(fx, p_h - 16)
		band_tab.place(p_w - 12 - band_tab.w, p_h - 22)
	else:
		title.position = Vector2(JsMath.round(p_w / 2), 10)
		# The page count on the left, the band's tab on the right.
		foot.set_origin(0, 0).position = Vector2(10, p_h - 18)
		band_tab.place(p_w - 8 - band_tab.w, p_h - 22)
	band.layout(p_w, p_h, wide)
	_clear_texts()
	_build()
	_paginate()
	# On the band's page it stays there; otherwise the reader's place is kept.
	var k: int = -1
	for i: int in pages.size():
		var hit: bool = false
		for r: BookRow in (pages[i] as Array):
			if rows.find(r) >= anchor:
				hit = true
				break
		if hit:
			k = i
			break
	page = spreads - 1 if was_on_band else (0 if k < 0 else (floori(k / 2.0) if wide else k))
	last_spreads = spreads
	_show()


## Android Back: closes the book.
func back() -> void:
	on_close.call()


func _turn(to: int) -> void:
	page = to
	_turned_at = time
	_show()
	game.audio.play("click")


func update(dt: float) -> void:
	time += dt
	var input: SvInput = game.input
	if input.consume("menu") or input.consume("back"):
		on_close.call()
		return
	if on_band:
		# The band's page reads its own taps and keys: a pad never turns the page.
		var a: Variant = band.update(dt, input)
		if a is String and a == "prev":
			_turn(page - 1)
		elif a is String and a == "close" and time - _turned_at > Config.INPUT.DOUBLE_TAP_TIME + Config.INPUT.TAP_MAX_TIME:
			# Godot-only: CLOSE stands where BAND > was: the second tap of a double tap there closes nothing.
			on_close.call()
		return
	var taps: Array[InputTypes.Tap] = input.consume_taps()
	if time > 0.3:
		for t: InputTypes.Tap in taps:
			if band_tab.contains(t.x, t.y):
				_turn(spreads - 1)
				return
	if input.consume("left") or input.consume("up"):
		if page > 0:
			_turn(page - 1)
		return
	var tap: bool = taps.size() > 0 or input.consume_continue() or input.consume("down") or input.consume("right")
	if time > 0.3 and tap:
		_turn(page + 1)


## Godot-only: the texts the collector takes in the TS (measuring ones never shown; all of them when the scene is
## dropped without `exit`) are freed with the scene; the ones on the page go with the root.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for v: Variant in texts.values():
		if is_instance_valid(v):
			var t: PixelText = v
			if t.get_parent() == null and not t.is_queued_for_deletion():
				t.free()
