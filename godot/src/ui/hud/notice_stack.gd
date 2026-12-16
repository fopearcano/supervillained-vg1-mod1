## Port of src/ui/hud/noticeStack.ts
## The story's notices, stacked under the HUD. A plain controller: each Notice is appended to the
## layer when it is pushed (after whatever the layer holds then) and destroyed when it runs out.
## Held sideways they go where ui/story/story_hud_layout.gd says, each on its plate: right under the
## HUD's text beside its meters while they fit above a mini-game's board, the rest under the whole
## HUD (over a board, they wait for room instead). Upright or sideways is decided at every update,
## from the view's last layout.
##
## (The module's main class is `NoticeStack` (a RefCounted, as the TS plain class); its exported class Notice (the TS
## "extends Container") is the inner class `NoticeStack.Notice extends Node2D`, its text a PixelText and its plate an
## SvGraphics; the interface NoticeHud is any Object with the float properties `bottom` and `text_band_bottom` (StoryHud,
## or the inner class `NoticeStack.NoticeHud`, a plain holder of the two numbers for tests and dumps), read with `get()`.
## The re-export NOTICE_LANDSCAPE is the constant `NoticeStack.NOTICE_LANDSCAPE` (StoryHudLayout's class);
## UPRIGHT_NOTICE_TOP the constant of that name. Renamed (GDScript names): Notice's `bottomAt`, `lowerEdge`,
## `placePlated` are `bottom_at`, `lower_edge`, `_place_plated`; its private `text`, `plate`, `plateW`, `plateH`,
## `message` are `_text`, `_plate`, `_plate_w`, `_plate_h`, `_message`; `place`'s parameter `plated` is `on_plate` (the
## getter's name); its `band` is a String ("beside" or "under") or null; the constructor's `maxWidth = w - 16` is a NAN
## argument for the default. PIXI's `text.x`, `text.y` (read back) are the doubles set, `_text_x`, `_text_y` (a node's
## position is float32); a container's `alpha` is its `modulate.a`; `destroy({ children: true })` is `remove_child` now
## plus `queue_free()`. NoticeStack's `items`, `clearBelow`, `uprightBottom` are the read-only `items`, `clear_below`,
## `upright_bottom`; its private `notices`, `sideways`, `w`, `h`, `clear`, `shownBottom`, `layer`, `hud`,
## `placeSideways`, `fitsAt` are `_notices`, `_sideways`, `_w`, `_h`, `_clear`, `_shown_bottom`, `_layer`, `_hud`,
## `_place_sideways`, `_fits_at`.)
class_name NoticeStack
extends RefCounted

## The notices' sideways numbers live with the HUD's (ui/story/story_hud_layout.gd).
const NOTICE_LANDSCAPE := StoryHudLayout.NOTICE_LANDSCAPE

## Upright, the first notice's top: under the HUD (6 px under its lowest line), never higher than this.
const UPRIGHT_NOTICE_TOP: float = 84.0


## One screen-space change notice (+5 SENTIMENT...): hidden while its delay lasts, then it rises
## and fades for 2 s under the HUD. It stays at (0, 0); its text keeps the uiLayer coordinates.
## Held sideways it sits on a dark plate (the stage runs up to the top edge there) and stays put
## while it fades: the short view has no room for it to rise into. NoticeStack says which, at
## every update, so turning the phone turns the notices on screen too.
class Notice extends Node2D:
	var _text: PixelText
	## The plate behind the text: shown only sideways (hidden upright).
	var _plate: SvGraphics = SvGraphics.new()
	## The text size the plate was drawn for.
	var _plate_w: float = -1.0
	var _plate_h: float = -1.0
	## Seconds left: the delay before it shows, then 2 on screen.
	var life: float
	## Sideways: past its delay but waiting for room (it does not show, and its life does not run).
	var held: bool = false
	## Sideways: where it showed (it stays under the HUD once there, rather than jumping back up beside the meters):
	## "beside", "under" or null.
	var band: Variant = null
	var _message: String
	## Its colour (read-only).
	var color: String
	## The text's place as set (PIXI reads it back; a node's position is float32).
	var _text_x: float = 0.0
	var _text_y: float = 0.0

	## `max_width`: where its text wraps (w - 16 upright; NAN for that default).
	func _init(p_message: String, p_color: String, w: float, p_life: float, max_width: float = NAN) -> void:
		_message = p_message
		color = p_color
		if is_nan(max_width):
			max_width = w - 16.0
		_plate.visible = false
		add_child(_plate)
		var t: PixelText = PixelText.new(p_message, {"color": p_color, "outline": "#000000", "align": "center",
			"max_width": max_width}).set_origin(0.5, 0)
		_text_x = JsMath.round(w / 2.0)
		_text_y = UPRIGHT_NOTICE_TOP
		t.position = Vector2(_text_x, _text_y)
		t.visible = false
		_text = t
		add_child(t)
		life = p_life

	## What it says.
	var words: String:
		get:
			return _message

	## Says `text` instead (a notice pushed while this one waited joined it: merge_notice_text).
	func reword(text: String) -> void:
		_message = text
		_text.set_text(text)

	## Centred on `cx`, wrapping at `max_width` (the text is redrawn only when that changes).
	func fit(cx: float, max_width: float) -> void:
		_text_x = cx
		_text.position.x = cx
		if float(_text.style["max_width"]) != max_width:
			_text.set_style({"max_width": max_width})

	## Sideways: the lower edge of its plate with its text's top at `y`.
	func bottom_at(y: float) -> float:
		return JsMath.round(y) + _text.text_height + NOTICE_LANDSCAPE.PAD_Y

	## Shows it (once its delay is over, unless it is held) with its top near `y`; returns the next
	## notice's `y`. `on_plate`: sideways, on its plate at `y`; upright, rising, with no plate.
	func place(y: float, on_plate: bool) -> float:
		_text.visible = life < 2.0 and not held
		_plate.visible = on_plate and _text.visible
		if on_plate:
			return _place_plated(y)
		if not _text.visible:
			return y
		_text_y = JsMath.round(y - (2.0 - life) * 3.0)
		_text.position.y = _text_y
		_text.modulate.a = JsMath.min(1.0, life * 2.0)
		y += _text.text_height + 4.0
		return y

	## Whether its plate shows (sideways).
	var plated: bool:
		get:
			return _plate.visible

	## The lower edge of its plate while it shows (0 hidden, or upright).
	var lower_edge: float:
		get:
			if not _plate.visible:
				return 0.0
			return _text_y + _text.text_height + NOTICE_LANDSCAPE.PAD_Y

	## Sideways: at `y`, on its plate; the next one's plate starts where this one's ends.
	func _place_plated(y: float) -> float:
		var plate: SvGraphics = _plate
		var t: PixelText = _text
		if not t.visible:
			return y
		var px: float = NOTICE_LANDSCAPE.PAD
		var py: float = NOTICE_LANDSCAPE.PAD_Y
		if t.text_width != _plate_w or t.text_height != _plate_h:
			_plate_w = t.text_width
			_plate_h = t.text_height
			plate.clear().rect(0, 0, t.text_width + px * 2.0, t.text_height + py * 2.0).fill(
				StoryHudLayout.SIDEWAYS_HUD.PLATE, StoryHudLayout.SIDEWAYS_HUD.PLATE_ALPHA)
		_text_y = JsMath.round(y)
		t.position.y = _text_y
		var alpha: float = JsMath.min(1.0, life * 2.0)
		plate.modulate.a = alpha
		t.modulate.a = alpha
		plate.position = Vector2(_text_x - JsMath.round(t.text_width / 2.0) - px, _text_y - py)
		return _text_y + t.text_height + py * 2.0


## What the notices read on the HUD (the TS interface NoticeHud): any Object with these two properties does (StoryHud);
## this plain holder stands for one in tests and dumps.
class NoticeHud extends RefCounted:
	## Its lowest line on screen (notices go below, upright).
	var bottom: float
	## Sideways: the lower edge of its text's plates (its right-hand column aside).
	var text_band_bottom: float

	func _init(p_bottom: float = 0.0, p_text_band_bottom: float = 0.0) -> void:
		bottom = p_bottom
		text_band_bottom = p_text_band_bottom


var _notices: Array[Notice] = []
## The view is wider than tall (StoryScene.resize): sideways_notice_bands.
var _sideways: bool = false
var _w: float = 216.0
var _h: float = 400.0
## Sideways: speech keeps under this line (the notices' lower edge, coming back up gently).
var _clear: float = 0.0
## Upright: below the notices showing (where the next would go), 0 with none.
var _shown_bottom: float = 0.0
## A mini-game's board is up under the HUD (StoryScene, every step): sideways nothing goes under
## the HUD over it; what does not fit beside the meters waits for room.
var board: bool = false
var _layer: Node2D
## The HUD: where its lines end on screen (notices go below); a NoticeHud.
var _hud: Object


func _init(p_layer: Node2D, p_hud: Object) -> void:
	_layer = p_layer
	_hud = p_hud


## The HUD's `bottom` and `text_band_bottom` (the interface NoticeHud).
func _hud_bottom() -> float:
	return float(_hud.get("bottom"))


func _hud_text_band_bottom() -> float:
	return float(_hud.get("text_band_bottom"))


## The view's size (the scene's resize): held sideways, the notices go higher, on plates.
func layout(w: float, h: float) -> void:
	_sideways = Display.is_landscape(w, h)
	_w = w
	_h = h


## `w`: the view's width; `delay`: seconds before it shows. Sideways, a notice like one still
## waiting for room (the same colour and words, or a count of the same meter) joins it instead.
func push(text: String, color: String, w: float, delay: float) -> void:
	if _sideways:
		for n: Notice in _notices:
			if not n.held or n.color != color:
				continue
			var merged: Variant = StoryHudLayout.merge_notice_text(n.words, text)
			if merged == null:
				continue
			n.reword(merged)
			return
	var bands: StoryHudLayout.NoticeBands = (StoryHudLayout.sideways_notice_bands(w, _h, _hud_text_band_bottom())
		if _sideways else null)
	var n: Notice = (Notice.new(text, color, w, 2.0 + delay,
			(bands.beside if bands.beside != null else bands.under).max_width)
		if bands != null else Notice.new(text, color, w, 2.0 + delay))
	_layer.add_child(n)
	_notices.push_back(n)


## The notices, oldest first (read by tests).
var items: Array[Notice]:
	get:
		return _notices


## Sideways: the line speech (StoryScene's popups) keeps under so the two do not print over each
## other: the notices' lower edge (0 without notices), back up at Config.STORY.SAY_INSET.LANDSCAPE_CLEAR_RETURN.
var clear_below: float:
	get:
		return JsMath.round(_clear)


## Upright: below the notices showing (where the next would go), 0 with none or sideways. A
## close-up shown now hangs below them (ui/story/showcase.gd).
var upright_bottom: float:
	get:
		return _shown_bottom


func update(dt: float) -> void:
	var k: int = _notices.size() - 1
	while k >= 0:
		var n: Notice = _notices[k]
		if not n.held:
			n.life -= dt
		if n.life <= 0.0:
			var parent: Node = n.get_parent()
			if parent != null:
				parent.remove_child(n)
			n.queue_free()
			_notices.remove_at(k)
		k -= 1
	if not _sideways:
		# As always: rising under the HUD, as wide as the view allows (also after a turn upright).
		var y: float = JsMath.max(UPRIGHT_NOTICE_TOP, JsMath.round(_hud_bottom() + 6.0))
		var shown: int = 0
		for n: Notice in _notices:
			n.held = false
			n.band = null
			n.fit(JsMath.round(_w / 2.0), _w - 16.0)
			var next: float = n.place(y, false)
			if next != y:
				shown += 1
			y = next
		_shown_bottom = y if shown > 0 else 0.0
		_clear = 0.0
		return
	_shown_bottom = 0.0
	_place_sideways(dt)


## Sideways, in order: beside the meters while each fits above the board's line (a notice that
## went under stays there), then under the whole HUD down to its floor (not over a board). The
## first to show always shows, unless it would cross a board's line; one with no room waits, and
## so do the ones after it.
func _place_sideways(dt: float) -> void:
	var bands: StoryHudLayout.NoticeBands = StoryHudLayout.sideways_notice_bands(_w, _h, _hud_text_band_bottom())
	var beside: StoryHudLayout.NoticeBand = bands.beside
	var under: StoryHudLayout.NoticeBand = bands.under
	var below: StoryHudLayout.NoticeBand = null if board else under
	var band: StoryHudLayout.NoticeBand = beside if beside != null else under
	var y: float = band.top
	var shown: int = 0
	var waiting: bool = false
	var lowest: float = 0.0
	for n: Notice in _notices:
		n.held = false
		if n.life > 2.0:
			# Still in its delay: hidden, it takes no room.
			n.place(y, true)
			continue
		if (not waiting and band == beside and below != null
				and ((n.band is String and n.band == "under") or not _fits_at(n, band, y))):
			band = below
			y = below.top
		n.fit(band.cx, band.max_width)
		var too_low: bool = n.bottom_at(y) > band.bottom
		# Over a board nothing beside the meters goes past the board's line, the first included (it
		# waits, its life frozen, until the board is gone). (With no room beside the meters at all,
		# only the first shows, under the HUD.)
		if (waiting or (below == null and band == beside and too_low)
				or (shown > 0 and (too_low or (band != beside and below == null)))):
			waiting = true
			n.held = true
			n.place(y, true)
			continue
		n.band = "beside" if band == beside else "under"
		y = n.place(y, true)
		shown += 1
		lowest = JsMath.max(lowest, n.lower_edge)
	_clear = (lowest if lowest >= _clear
		else JsMath.max(lowest, _clear - Config.STORY.SAY_INSET.LANDSCAPE_CLEAR_RETURN * dt))


## Whether `n`, wrapped for `band`, ends above its line with its text's top at `y`.
func _fits_at(n: Notice, band: StoryHudLayout.NoticeBand, y: float) -> bool:
	n.fit(band.cx, band.max_width)
	return n.bottom_at(y) <= band.bottom
