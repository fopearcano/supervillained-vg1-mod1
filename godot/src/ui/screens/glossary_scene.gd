## Port of src/ui/screens/glossaryScene.ts
## GLOSSARY (title page): a floating paper card, a dictionary of the game's words turned page by
## page (glossary_entries.gd): "supervillain, supervillained" first, then the crusade's words after
## Barbero, then the words about bullying. On each page the sense the game is about is circled in
## red by hand: the ring draws itself when the page opens. Pages turn with < and > (taps, left and
## right keys); up and down jump to the previous or next section. The card keeps the size of the
## tallest page, so the buttons never move; in a short view (a desktop window) it goes compact, and
## at worst cuts the text, never the buttons (glossary_entries.gd fit_card). Closes with CLOSE, a tap
## outside the card, a continue key (Enter, Space, J) or back.
##
## Godot: the module's `HandRing` is the inner class `GlossaryScene.HandRing` (its TS `draw(pageTime)` is `paint`:
## CanvasItem has a `draw` signal; `clearPoints`, `addRing` are `clear_points`, `add_ring`; its private `line`, `pts`
## are readable: `pts` the ring's points as x, y pairs, ring_points' PackedFloat64Array). PIXI's mask (`textArea.mask =
## textMask`, set when the page is cut, null otherwise) is CanvasItem's clip_children, as the title's shine is
## (menu_shine.gd): the text area is the mask Graphics' child, and the mask clips it (CLIP_CHILDREN_ONLY: the mask's
## own rect is not drawn) while the TS sets the mask, or lets it draw as usual (CLIP_CHILDREN_DISABLED: the mask is
## cleared then, it draws nothing) while the TS's mask is null; `masked` tells which. The body's children keep the TS
## order (the text area inside its mask, then the counter and the buttons). A PIXI `destroy({ children: true })` of the
## page's old pieces is `remove_child` plus `queue_free()`. The rects (`closeRect`...) are `Depth.Rect`s.
## Renamed (GDScript names): the private `textArea`, `textMask`, `pageLayer`, `closeButton`, `prevButton`, `nextButton`,
## `closeRect`, `prevRect`, `nextRect`, `cardRect`, `pageTime`, `onClose`, `layoutSideways` are `text_area`,
## `text_mask`, `page_layer`, `close_button`, `prev_button`, `next_button`, `close_rect`, `prev_rect`, `next_rect`,
## `card_rect`, `page_time`, `_on_close`, `_layout_sideways`; the private `layout`, `show`, `place`, `text`, `turn`,
## `close`, `closed` are `_layout`, `_show`, `_place`, `_text`, `_turn`, `_close`, `_closed`; the getter `pageIndex` is
## `page_index`; the other private members (`dim`, `card`, `body`, `ring`, `counter`, `w`, `h`, `inner`, `compact`,
## `sideways`, `heading`, `time`, `page`) are readable (tests and screenshots read them). The layouts' closure `button`
## is the method `_button`.
class_name GlossaryScene
extends SvScene

const G := Config.GLOSSARY
const RING: float = 0xd42030
const VIOLET_INK: String = "#5b2bc4"


## The hand-drawn red ring around the circled sense of a page: its points, in order, and the
## Graphics they are stroked into, as far as the page's opening animation has reached.
class HandRing:
	extends Node2D

	var line: SvGraphics = SvGraphics.new()
	## Points of the hand-drawn ring around the circled sense, in order (drawn progressively): x, y pairs.
	var pts: PackedFloat64Array = PackedFloat64Array()

	func _init() -> void:
		add_child(line)

	## Forgets the points (a page is being built).
	func clear_points() -> void:
		pts = PackedFloat64Array()

	## A slightly wobbly ring (an ellipse, or squarer around a block of lines) whose end overshoots its start.
	func add_ring(item: GlossaryEntries.RingItem) -> void:
		pts.append_array(GlossaryEntries.ring_points(item))

	## Draws as much of the ring as the page's opening animation has reached (`page_time`: seconds since the page
	## opened).
	func paint(page_time: float) -> void:
		var g: SvGraphics = line.clear()
		var p: float = JsMath.min(1, JsMath.max(0, (page_time - G.RING_DELAY) / G.RING_TIME))
		var n: float = floorf(p * (pts.size() / 2.0 - 1))
		if n < 1:
			return
		for o: Array in [[0.0, 0.0, 1.0], [0.6, 0.5, 0.55]]:
			var ox: float = o[0]
			var oy: float = o[1]
			var alpha: float = o[2]
			g.move_to(pts[0] + ox, pts[1] + oy)
			for k: int in range(1, int(n) + 1):
				g.line_to(pts[2 * k] + ox, pts[2 * k + 1] + oy)
			g.stroke(1.5, RING, alpha)


var game: Game
## The title keeps animating behind the card (it ignores input while covered): pauses_below false.
var dim: SvGraphics = SvGraphics.new()
var card: SvGraphics = SvGraphics.new()
var body: Node2D = Node2D.new()
## The text area: the page and its ring (masked when the view is too short for the page).
var text_area: Node2D = Node2D.new()
var text_mask: SvGraphics = SvGraphics.new()
## The current page's text (rebuilt when the page turns).
var page_layer: Node2D = Node2D.new()
var ring: HandRing = HandRing.new()
var counter: PixelText = PixelText.new("", {"color": PaperCard.FADED})
var close_button: PaperCard.CardButton = PaperCard.CardButton.new("CLOSE", VIOLET_INK)
var prev_button: PaperCard.CardButton = PaperCard.CardButton.new("<", VIOLET_INK)
var next_button: PaperCard.CardButton = PaperCard.CardButton.new(">", VIOLET_INK)
var close_rect: Depth.Rect = Depth.Rect.new(0, 0, 0, 0)
var prev_rect: Depth.Rect = Depth.Rect.new(0, 0, 0, 0)
var next_rect: Depth.Rect = Depth.Rect.new(0, 0, 0, 0)
var card_rect: Depth.Rect = Depth.Rect.new(0, 0, 0, 0)
var w: float = 216
var h: float = 400
var inner: float = 180
var compact: bool = false
## Held sideways: the card in two columns (glossary_entries.gd layout_page_sideways).
var sideways: bool = false
## Sideways, the GLOSSARY heading over the columns (where the view has room for it).
var heading: bool = false
var time: float = 0.0
## Seconds since the page opened (its ring draws itself).
var page_time: float = 0.0
var page: int = 0
var _on_close: Callable
var _closed: bool = false


func _init(p_game: Game, on_close: Callable) -> void:
	kind = "GlossaryScene"
	pauses_below = false
	root = Node2D.new()
	game = p_game
	_on_close = on_close
	text_area.add_child(page_layer)
	text_area.add_child(ring)
	# The TS's body children: textArea, textMask, counter, prevButton, closeButton, nextButton; the text area is its
	# mask's child here (PIXI's mask as a clip).
	text_mask.add_child(text_area)
	body.add_child(text_mask)
	body.add_child(counter)
	body.add_child(prev_button)
	body.add_child(close_button)
	body.add_child(next_button)
	root.add_child(dim)
	root.add_child(card)
	root.add_child(body)


## The page shown (0 = "supervillain"; read by the smoke checks).
var page_index: int:
	get:
		return page

## Whether the text area is cut to its mask (the TS's `textArea.mask === textMask`).
var masked: bool:
	get:
		return text_mask.clip_children == CanvasItem.CLIP_CHILDREN_ONLY


func resize(width: float, height: float) -> void:
	w = width
	h = height
	dim.clear().rect(0, 0, w, h).fill(0x000000, G.DIM)
	_layout()


## The TS's `textMask.clear()` and `textArea.mask = null`, then, when the page is cut, the mask's rect and
## `textArea.mask = textMask`.
func _set_mask(clipped: bool, pad: float, text_h: float) -> void:
	text_mask.clear()
	text_mask.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
	if clipped:
		text_mask.rect(-pad, -pad, inner + pad * 2, text_h + pad).fill(0xffffff)
		text_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY


func _layout() -> void:
	sideways = Display.is_landscape(w, h)
	if sideways:
		_layout_sideways()
		return
	var fit: GlossaryEntries.CardFit = GlossaryEntries.fit_card(w, h)
	var cw: float = fit.cw
	var PAD: float = fit.pad
	var text_h: float = fit.text_h
	var card_h: float = fit.card_h
	inner = fit.inner
	compact = fit.compact
	# Cut the text, never the buttons, when even the compact card is too tall (a mask a little
	# wider than the text, for the ring).
	_set_mask(fit.clipped, PAD, text_h)
	var cx: float = JsMath.round((w - cw) / 2)
	var cy: float = maxf(4, JsMath.round((h - card_h) / 2))
	card_rect = Depth.Rect.new(cx, cy, cw, card_h)
	body.position = Vector2(cx + PAD, cy + PAD)
	# The card: paper with a shadow and a violet double frame.
	PaperCard.draw_paper_card(card, cx, cy, cw, card_h, Retro.C.violet, VIOLET_INK)
	# The counter (not when compact) and the buttons, under the tallest page: < at the left,
	# CLOSE centred, > at the right.
	counter.position.y = text_h
	counter.visible = not compact
	var by: float = text_h + (GlossaryEntries.COMPACT_BUTTON_GAP if compact else GlossaryEntries.COUNTER_H
		+ GlossaryEntries.COUNTER_GAP)
	prev_rect = _button(prev_button, 0.0, by, cx, cy, PAD)
	close_rect = _button(close_button, "center", by, cx, cy, PAD)
	next_rect = _button(next_button, "right", by, cx, cy, PAD)
	_show(page, false)


## The layouts' closure `button`: places `b` at `x` (a number, "center" or "right") on the row `by`, and gives its rect
## on the screen.
func _button(b: PaperCard.CardButton, x: Variant, by: float, cx: float, cy: float, PAD: float) -> Depth.Rect:
	var bw: float = JsMath.round(b.caption_width) + 16
	var bx: float
	if x is String and x == "center":
		bx = JsMath.round((inner - bw) / 2)
	elif x is String and x == "right":
		bx = inner - bw
	else:
		bx = x
	var bh: float = b.place(bx, by, Retro.C.violet, VIOLET_INK)["h"]
	return Depth.Rect.new(cx + PAD + bx, cy + PAD + by, bw, bh)


## Sideways: a card about twice as wide, the word on the left and the circled sense, the note and
## the source on the right, the page counter at its top right corner, < CLOSE > under both.
func _layout_sideways() -> void:
	var fit: GlossaryEntries.CardFit = GlossaryEntries.fit_card_sideways(w, h)
	var cw: float = fit.cw
	var PAD: float = fit.pad
	var text_h: float = fit.text_h
	var card_h: float = fit.card_h
	inner = fit.inner
	compact = fit.compact
	heading = fit.heading if fit.heading != null else false
	_set_mask(fit.clipped, PAD, text_h)
	var cx: float = JsMath.round((w - cw) / 2)
	var cy: float = maxf(4, JsMath.round((h - card_h) / 2))
	card_rect = Depth.Rect.new(cx, cy, cw, card_h)
	body.position = Vector2(cx + PAD, cy + PAD)
	PaperCard.draw_paper_card(card, cx, cy, cw, card_h, Retro.C.violet, VIOLET_INK)
	counter.position.y = 0
	counter.visible = true
	var by: float = text_h + (GlossaryEntries.COMPACT_BUTTON_GAP if compact else GlossaryEntries.COUNTER_GAP)
	prev_rect = _button(prev_button, 0.0, by, cx, cy, PAD)
	close_rect = _button(close_button, "center", by, cx, cy, PAD)
	next_rect = _button(next_button, "right", by, cx, cy, PAD)
	_show(page, false)


## Builds page `k` (and restarts its ring unless only the layout changed).
func _show(k: int, fresh: bool = true) -> void:
	page = k
	if fresh:
		page_time = 0
	for old: Node in page_layer.get_children():
		page_layer.remove_child(old)
		old.queue_free()
	var layout: GlossaryEntries.Layout = GlossaryEntries.layout_page_sideways(k, inner, compact, heading) if sideways \
		else GlossaryEntries.layout_page(k, inner, compact)
	ring.clear_points()
	for item: GlossaryEntries.Item in layout.items:
		_place(item)
	counter.set_text("%d/%d" % [k + 1, GlossaryEntries.GLOSSARY_PAGES.size()])
	# Upright under the text, centred; sideways at the right column's top right corner.
	counter.position.x = inner - JsMath.round(counter.text_width) if sideways \
		else JsMath.round((inner - counter.text_width) / 2)
	if sideways:
		counter.position.y = layout.columns_top if layout.columns_top != null else 0.0
	ring.paint(page_time)


func _place(item: GlossaryEntries.Item) -> void:
	if item.kind == "rule":
		var rule: GlossaryEntries.RuleItem = item
		var g: SvGraphics = SvGraphics.new()
		g.rect(rule.x, rule.y, rule.w, 1).fill(ColorUtil.hex(PaperCard.INK))
		page_layer.add_child(g)
		return
	if item.kind == "ring":
		ring.add_ring(item)
		return
	var t: GlossaryEntries.TextItem = item
	var o: Node2D = _text(t.style, "\n".join(t.lines), t.gap)
	o.position = Vector2(t.x, t.y)
	page_layer.add_child(o)


## A piece of text in its style; the circled text and the section title are centred line by line.
func _text(style: String, s: String, line_gap: float) -> Node2D:
	match style:
		"heading":
			return PaperCard.BoldText.new(s, VIOLET_INK, 2, 0, line_gap)
		"head", "label":
			return PaperCard.BoldText.new(s, PaperCard.INK, 1, 0, line_gap)
		"labelFaded":
			return PaperCard.BoldText.new(s, PaperCard.FADED, 1, 0, line_gap)
		"section":
			return PixelText.new(s, {"color": PaperCard.FADED, "line_gap": line_gap, "align": "center"})
		"ringed":
			return PixelText.new(s, {"color": PaperCard.INK, "line_gap": line_gap, "align": "center"})
		"faded", "small":
			return PixelText.new(s, {"color": PaperCard.FADED, "line_gap": line_gap})
		_:
			return PixelText.new(s, {"color": PaperCard.INK, "line_gap": line_gap})


## Turns to page `k` (any whole number: the pages go round).
func _turn(k: float) -> void:
	var n: float = GlossaryEntries.GLOSSARY_PAGES.size()
	var next: float = JsMath.rem(JsMath.rem(k, n) + n, n)
	if next == page:
		return
	game.audio.play("click")
	_show(int(next))


## Android Back: closes the card, as Escape does.
func back() -> void:
	_close()


func update(dt: float) -> void:
	time += dt
	page_time += dt
	if page_time < G.RING_DELAY + G.RING_TIME + dt * 2:
		ring.paint(page_time)
	var input: SvInput = game.input
	if input.consume("back"):
		_close()
		return
	if time < 0.25:
		return
	if input.consume_continue():
		_close()
		return
	if input.consume("left"):
		_turn(page - 1)
	if input.consume("right"):
		_turn(page + 1)
	if input.consume("up"):
		_turn(GlossaryEntries.section_start(page, -1))
	if input.consume("down"):
		_turn(GlossaryEntries.section_start(page, 1))
	# < and >, CLOSE, or a tap outside the card.
	var r: Depth.Rect = card_rect
	for t: InputTypes.Tap in input.consume_taps():
		var outside: bool = t.x < r.x or t.x > r.x + r.w or t.y < r.y or t.y > r.y + r.h
		if outside or GlossaryScene._hit(close_rect, t):
			_close()
			return
		if GlossaryScene._hit(prev_rect, t):
			_turn(page - 1)
		elif GlossaryScene._hit(next_rect, t):
			_turn(page + 1)


## The update's closure `hit`: a tap on a button, with a margin.
static func _hit(b: Depth.Rect, t: InputTypes.Tap) -> bool:
	return t.x >= b.x - 6 and t.x <= b.x + b.w + 6 and t.y >= b.y - 5 and t.y <= b.y + b.h + 5


func _close() -> void:
	if _closed:
		return
	_closed = true
	game.audio.play("click")
	_on_close.call()
