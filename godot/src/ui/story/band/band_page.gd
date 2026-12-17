## Port of src/ui/story/band/bandPage.ts
## The One-Dog Band's page in the Wonders Book: a pad for each instrument found (locked ones say
## only which level they wait in) and the radiator, the band's drummer; once all six are found and
## the radiator struck, PLAY / STOP the funk loop, and a tap on a pad drops that part out or brings
## it back on the beat. A tap on a pad plays it once, and does nothing else: it never turns the page
## or closes the Book. Arrows move between pads and buttons, Space / Enter press, < BACK and CLOSE
## on the page (Escape and Android Back close the Book, as everywhere).
##
## Godot (a Node2D, the TS Container; book_scene.gd holds it): `band` is the campaign's band Dictionary ({found,
## radiator}); the TS type BandPageAction is "prev" / "close" / null (a Variant). Names: PaperButton's `draw()` is
## `paint()` (CanvasItem has a `draw` signal), its private `fit`, `drawn` are `_fit`, `_drawn`, its `box` and `word`
## (private in the TS) are readable (tests read them); PIXI's `position.set(x, y)` of a PaperButton or a BandPad is
## `place(x, y)`, which keeps the doubles `pos_x`, `pos_y` (the TS's `this.x`, `this.y`, read back by `contains` and the
## focus); `prevButton`, `closeButton` are `prev_button`, `close_button`, the heading `heading` (book_scene.gd and its
## tests read them); the other privates are `_`-prefixed (`_pads`, `_drummer`, `_play`, `_status`, `_caption`,
## `_player`, `_finale`, `_focus`, `_caption_width`, `_status_width`, `_shown_caption`, `_shown_status`, `_was_playing`,
## `_wide`, `_game`, `_band`; `padText`, `refreshCaption`, `refreshStatus`, `showFocus`, `setFocus`, `press`,
## `strike`, `padOf` are `_pad_text`... `_pad_of`); the getter `focusables` is a read-only property; the module's
## `sentence` is `_sentence`. `nextFocus(items, ...)` reads the items' x, y, w, h: `_rects(items)` gives them as
## `BandFocus.FocusRect`s. A `${n}` of a level number is `JsJson.number_text`.
class_name BandPage
extends Node2D


## A button on the paper: a box, a word, hit-tested by the page.
class PaperButton:
	extends Node2D

	var w: float = 40
	var h: float = 14
	var box: SvGraphics = SvGraphics.new()
	var word: PixelText
	var focused: bool = false
	var _drawn: String = ""
	## The TS's `this.x`, `this.y` (PIXI's position, doubles): set by `place`.
	var pos_x: float = 0.0
	var pos_y: float = 0.0

	func _init(text: String) -> void:
		word = PixelText.new(text, {"color": BandPad.PAPER["head"]}).set_origin(0.5)
		add_child(box)
		add_child(word)
		_fit()

	## PIXI's `position.set(x, y)`.
	func place(x: float, y: float) -> void:
		pos_x = x
		pos_y = y
		position = Vector2(x, y)

	func set_word(text: String) -> void:
		word.set_text(text)
		_fit()

	func _fit() -> void:
		w = JsMath.round(word.text_width) + 10
		h = 14
		word.position = Vector2(JsMath.round(w / 2), 7)
		_drawn = ""
		paint()

	func contains(x: float, y: float) -> bool:
		return visible and x >= pos_x - 3 and x < pos_x + w + 3 and y >= pos_y - 4 and y < pos_y + h + 4

	func paint() -> void:
		var key: String = "%s|%s" % [JsJson.number_text(w), "true" if focused else "false"]
		if key == _drawn:
			return
		_drawn = key
		var g: SvGraphics = box.clear()
		g.rect(0, 0, w, h).fill(float(BandPad.PAPER["pad"]))
		var c: float = float(BandPad.PAPER["focus"]) if focused else float(BandPad.PAPER["edge"])
		var k: float = 2 if focused else 1
		g.rect(0, 0, w, k).fill(c).rect(0, h - k, w, k).fill(c).rect(0, 0, k, h).fill(c).rect(w - k, 0, k, h).fill(c)


# What the page asks the Book to do.
## A sound as a sentence: a full stop after it, unless it ends with its own (BAH!). (The TS's `/[.!?]$/`: its last
## character.)
static func _sentence(sound: String) -> String:
	return sound if sound.length() > 0 and ".!?".contains(sound[sound.length() - 1]) else "%s." % sound


var heading: PixelText = PixelText.new("THE ONE-DOG BAND", {"color": BandPad.PAPER["head"]}).set_origin(0.5, 0)
var _pads: Array[BandPad] = []
var _drummer: BandPad
var _play: PaperButton = PaperButton.new("PLAY")
var prev_button: PaperButton = PaperButton.new("< BACK")
var close_button: PaperButton = PaperButton.new("CLOSE")
var _status: PixelText = PixelText.new("", {"color": BandPad.PAPER["ink"], "line_gap": 2.0})
var _caption: PixelText = PixelText.new("", {"color": BandPad.PAPER["ink"], "line_gap": 2.0})
var _player: LoopPlayer
var _finale: bool
var _focus: int = 0
var _caption_width: float = 180
var _status_width: float = 80
var _shown_caption: String = ""
var _shown_status: String = ""
var _was_playing: bool = false
## Laid out sideways (the open book): room for the longer status.
var _wide: bool = false
var _game: Game
var _band: Dictionary


func _init(game: Game, band: Dictionary) -> void:
	_game = game
	_band = band
	var found: Array = band["found"]
	for inst: CampaignBand.Instrument in CampaignBand.INSTRUMENTS:
		_pads.append(BandPad.new(inst.id, found.has(inst.id), inst.short, "LEVEL %s" % JsJson.number_text(
			CampaignBand.level_of(inst.scene))))
	_drummer = BandPad.new("radiator", band["radiator"] == true, CampaignBand.RADIATOR.short, "DRUMMER?")
	_finale = CampaignBand.finale_unlocked(band)
	_play.visible = _finale
	_player = LoopPlayer.new(game.audio)
	add_child(heading)
	for p: BandPad in _pads:
		add_child(p)
	add_child(_drummer)
	add_child(_play)
	add_child(_status)
	add_child(_caption)
	add_child(prev_button)
	add_child(close_button)
	_refresh_caption()


## Everything the arrows move between, in reading order.
var focusables: Array[Node2D]:
	get:
		var out: Array[Node2D] = []
		for p: BandPad in _pads:
			out.append(p)
		out.append(_drummer)
		if _finale:
			out.append(_play)
		out.append(prev_button)
		out.append(close_button)
		return out


## Lays the page out in (x0, top) .. (x0 + w, bottom): upright, the pads two by three over the
## drummer's row; sideways (`wide`, the open book), the six pads on the left page and the drummer,
## PLAY and the caption on the right one.
func layout(w: float, h: float, wide: bool) -> void:
	var gap: float = 4
	_wide = wide
	if wide:
		var page: float = JsMath.round(w / 2)
		var top: float = 30
		heading.position = Vector2(JsMath.round(page / 2), top)
		var grid_top: float = top + 12
		var pad_w: float = floorf((page - 20 - gap * 2) / 3)
		var pad_h: float = JsMath.min(84.0, floorf((h - 26 - grid_top - gap) / 2))
		for i: int in _pads.size():
			var p: BandPad = _pads[i]
			p.place(12 + (i % 3) * (pad_w + gap), grid_top + floorf(i / 3.0) * (pad_h + gap))
			p.layout(pad_w, pad_h)
		var rx: float = page + 12
		var rw: float = page - 24
		_drummer.place(rx, grid_top)
		_drummer.layout(pad_w, pad_h)
		var side_x: float = rx + pad_w + 8
		_status_width = JsMath.max(40.0, rx + rw - side_x)
		_play.place(side_x, grid_top + 2)
		_status.position = Vector2(side_x, grid_top + (22.0 if _finale else 2.0))
		_caption_width = rw
		_caption.position = Vector2(rx, grid_top + pad_h + 8)
		prev_button.place(rx, h - 24)
		close_button.place(rx + rw - close_button.w, h - 24)
	else:
		var top: float = 30
		heading.position = Vector2(JsMath.round(w / 2), top)
		var grid_top: float = top + 12
		var pad_w: float = floorf((w - 16 - gap) / 2)
		# Below the pads: the drummer's row, the caption (four lines: the longest wrap to four at
		# the narrowest phones) and the buttons.
		var below: float = gap + 54 + gap + 40 + gap + 22
		var pad_h: float = JsMath.max(48.0, JsMath.min(84.0, floorf((h - grid_top - below - gap * 2) / 3)))
		for i: int in _pads.size():
			var p: BandPad = _pads[i]
			p.place(8 + (i % 2) * (pad_w + gap), grid_top + floorf(i / 2.0) * (pad_h + gap))
			p.layout(pad_w, pad_h)
		var row_y: float = grid_top + 3 * (pad_h + gap)
		_drummer.place(8, row_y)
		_drummer.layout(pad_w, 54)
		var side_x: float = 8 + pad_w + gap + 4
		_status_width = JsMath.max(40.0, w - 8 - side_x)
		_play.place(side_x, row_y + 2)
		_status.position = Vector2(side_x, row_y + (22.0 if _finale else 2.0))
		_caption_width = w - 20
		_caption.position = Vector2(10, row_y + 54 + gap + 2)
		prev_button.place(8, h - 22)
		close_button.place(w - 8 - close_button.w, h - 22)
	_status.set_style({"max_width": _status_width})
	_caption.set_style({"max_width": _caption_width})
	_shown_caption = ""
	_shown_status = ""
	_refresh_caption()
	_refresh_status()
	_show_focus()


func _pad_text(p: BandPad) -> String:
	var r: CampaignBand.Instrument = CampaignBand.RADIATOR
	if p.kind == "radiator":
		return "%s: %s %s" % [r.name, BandPage._sentence(r.sound), r.line] if p.unlocked else "THE BAND HAS NO DRUMMER YET."
	var inst: CampaignBand.Instrument = null
	for i: CampaignBand.Instrument in CampaignBand.INSTRUMENTS:
		if i.id == p.kind:
			inst = i
			break
	return "%s: %s %s" % [inst.name, BandPage._sentence(inst.sound), inst.line] if p.unlocked \
		else "NOT FOUND YET. SOMETHING IN LEVEL %s MAKES A NOISE." % JsJson.number_text(CampaignBand.level_of(inst.scene))


func _refresh_caption() -> void:
	var f: Node2D = focusables[_focus]
	var text: String
	if f is BandPad:
		text = _pad_text(f)
	elif f == _play:
		text = "STOP THE BAND." if _player.playing else "THE WHOLE BAND, THE RADIATOR KEEPING TIME."
	elif f == prev_button:
		text = "THE PAGE BEFORE."
	else:
		text = "CLOSE THE BOOK."
	if text == _shown_caption:
		return
	_shown_caption = text
	_caption.set_text(text)


func _refresh_status() -> void:
	var n: int = (_band["found"] as Array).size()
	var text: String
	# Upright the status has the drummer's height beside it: two short lines while it plays.
	if _finale:
		text = ("TAP A PART: OUT OR BACK IN, ON THE BEAT" if _wide else "TAP PARTS IN OR OUT") if _player.playing \
			else "THE FUNK LOOP"
	elif CampaignBand.band_complete(_band):
		text = "ALL SIX FOUND. NO DRUMMER YET."
	else:
		text = "FOUND %d OF %d" % [n, CampaignBand.BAND_IDS.size()]
	if text == _shown_status:
		return
	_shown_status = text
	_status.set_text(text)


func _show_focus() -> void:
	var items: Array[Node2D] = focusables
	for i: int in items.size():
		var f: Node2D = items[i]
		if f is PaperButton:
			var b: PaperButton = f
			b.focused = i == _focus
			b.paint()
		else:
			(f as BandPad).focused = i == _focus


func _set_focus(i: int) -> void:
	if i == _focus:
		return
	_focus = i
	_show_focus()
	_refresh_caption()


## A pad pressed: played once (free), or its part in or out of the loop on the next beat.
func _press(f: Node2D) -> Variant:
	if f == prev_button:
		return "prev"
	if f == close_button:
		return "close"
	if f == _play:
		if _player.playing:
			_player.stop()
		else:
			_player.start()
		_play.set_word("STOP" if _player.playing else "PLAY")
		_refresh_caption()
		return null
	var pad: BandPad = f
	if not pad.unlocked:
		return null
	if _player.playing:
		_player.toggle(pad.kind)
		return null
	_strike(pad.kind)
	return null


## One hit: the sound once (unless muted) and the drawing moves (always).
func _strike(kind: String) -> void:
	_game.audio.play(BandSounds.BAND_SOUND[kind], {"always": true})
	_pad_of(kind).hit()


func _pad_of(kind: String) -> BandPad:
	if kind == "radiator":
		return _drummer
	for p: BandPad in _pads:
		if p.kind == kind:
			return p
	return null


## The Book left (or the app backgrounded and the Book closed): the loop stops, notes and all.
func stop() -> void:
	_player.stop()


## `item.contains(x, y)` of a pad or a button.
static func _contains(f: Node2D, x: float, y: float) -> bool:
	if f is PaperButton:
		return (f as PaperButton).contains(x, y)
	return (f as BandPad).contains(x, y)


## The items as nextFocus reads them: their x, y (PIXI's position: the doubles `place` keeps), w and h.
static func _rects(items: Array[Node2D]) -> Array[BandFocus.FocusRect]:
	var out: Array[BandFocus.FocusRect] = []
	for f: Node2D in items:
		if f is PaperButton:
			var b: PaperButton = f
			out.append(BandFocus.FocusRect.new(b.pos_x, b.pos_y, b.w, b.h))
		else:
			var p: BandPad = f
			out.append(BandFocus.FocusRect.new(p.pos_x, p.pos_y, p.w, p.h))
	return out


## "prev" | "close" | null (the TS's BandPageAction).
func update(dt: float, input: SvInput) -> Variant:
	var action: Variant = null
	var items: Array[Node2D] = focusables
	# Taps: on a pad or a button, or nowhere (nothing happens: no page turned).
	for t: InputTypes.Tap in input.consume_taps():
		var i: int = -1
		for k: int in items.size():
			if BandPage._contains(items[k], t.x, t.y):
				i = k
				break
		if i < 0:
			continue
		_set_focus(i)
		var pressed: Variant = _press(items[i])
		action = pressed if pressed != null else action
	for dir: String in ["up", "down", "left", "right"]:
		if input.consume(dir):
			_set_focus(BandFocus.next_focus(BandPage._rects(items), _focus, dir))
	if input.consume_continue():
		var pressed: Variant = _press(items[_focus])
		action = pressed if pressed != null else action
	# The loop: schedule ahead, strike the pads as their notes come, show what plays.
	for n: FunkLoop.DueNote in _player.update(dt):
		_pad_of(n.part).hit()
	var playing: bool = _player.playing
	if playing != _was_playing:
		# Stopped from outside (the app went to the background): PLAY again.
		_was_playing = playing
		_play.set_word("STOP" if playing else "PLAY")
		_refresh_caption()
	var beat: LoopPlayer.Beat = _player.beat
	var all: Array[BandPad] = _pads.duplicate()
	all.append(_drummer)
	for p: BandPad in all:
		p.loop = BandPad.PadLoop.new(_player.is_on(p.kind), _player.is_asked(p.kind)) if playing and p.unlocked else null
		if p == _drummer:
			p.pulse = JsMath.max(0.0, 1 - beat.phase * 3) if playing and beat.n >= 0 else 0.0
		p.update(dt)
	_refresh_status()
	return action
