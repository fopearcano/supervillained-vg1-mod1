## Port of src/ui/screens/story/storyCardScene.ts
## Full-screen card with stacked texts; tap to continue. Sideways (a view wider than tall) the short
## blocks go in a column on the left and the long texts on the right, or all of them across the
## width, whichever needs fewer pages (story_card_layout.gd); a long text that does not fit goes on over
## pages, each turned by a tap. Upright a card that would end under TAP TO CONTINUE goes on over
## pages the same way (plan_upright_card); one that fits is drawn as it always was.
##
## (A CardLine, the TS interface, is a Dictionary with the TS keys, absent where the TS leaves them out: `text` (a
## String or an Array of span Dictionaries `{"text", "color"}`), `color` (String), `scale` and `gap` (floats), `align`
## ("center" | "justify" | "left"), `portrait` (bool); read with the TS defaults (`l.gap ?? 8`: `_or(l, "gap", 8.0)`).
## The module's functions are statics: `uprightBlocks`, `sidewaysBlocks` are `upright_blocks`, `sideways_blocks`; the
## private `spansOf`, `groupsOf`, `groupSpans`, `sidewaysSpans`, `sidewaysScale`, `isLong`, `wrapSpans`, `sliceSpans`
## are `_spans_of`, `_groups_of`, `_group_spans`, `_sideways_spans`, `_sideways_scale`, `_is_long`, `_wrap_spans`,
## `_slice_spans` (its `{ spans, endsMid }` the inner class `Cut`, `ends_mid`), sidewaysScale's closure `orphan` is
## `_orphan`. JS's `trim()` is `_js_trim`, `/\s+/` the RegEx `_BLANKS` (JS's white space and line terminators), a split
## on a RegEx `_split`. The scene: an SvScene (kind "StoryCardScene"); the TS's private members are readable (tests and
## automation read them): `bg`, `items` (Array of `CardItem`: `t`, a PixelText or the portrait's Sprite2D, and `gap`),
## `tap`, `time`, `lines`, `page_root` (`pageRoot`), `plan`, `sideways`, `page`, `turned_at` (`turnedAt`), `game`,
## `bg_color` (`bgColor`, the TS number 0xRRGGBB, an int), `on_done` (`onDone`); `blocks`, `showPages`, `leavePages`,
## `showPage` are `_blocks`, `_show_pages`, `_leave_pages`, `_show_page`; `_destroy_page` is the TS's
## `for (const c of this.pageRoot.removeChildren()) c.destroy()` (`remove_child` plus `queue_free()`). The portrait is a
## Sprite2D with PIXI's anchor (0.5, 0) (its offset minus half the texture's width) at scale 2 (`_face`).)
class_name StoryCardScene
extends SvScene

const C := Config.C

## A text this long (or justified) is the card's body: sideways it goes on the right, over pages if it must.
const LONG_TEXT: float = 60.0
## Between two lines of a text (upright; sideways, of a short one only).
const LINE_GAP: float = 4.0
## Sideways, the body's lines a little closer (more of it on a page).
const SIDEWAYS_LINE_GAP: float = 3.0
## Sideways, the left column's texts at most this scale (LEVEL 5 is 3x upright).
const SIDEWAYS_LEFT_SCALE: float = 2.0

## Upright, a word at its size keeps at least this much of the view clear on each side (px).
const WORD_EDGE: float = 2.0

## `/ {2,}/`.
static var _DOUBLE_SPACE: RegEx = RegEx.create_from_string(" {2,}")
## `/\s+/`: JS's white space and line terminators.
static var _BLANKS: RegEx = RegEx.create_from_string(
	"[\\t\\n\\x{0B}\\f\\r \\x{A0}\\x{1680}\\x{2000}-\\x{200A}\\x{2028}\\x{2029}\\x{202F}\\x{205F}\\x{3000}\\x{FEFF}]+")


## One of the card's own blocks (the TS `{ t: PixelText | Sprite; gap }`).
class CardItem:
	extends RefCounted
	## A PixelText, or the Professor's picture (a Sprite2D).
	var t: Node2D
	var gap: float

	func _init(p_t: Node2D, p_gap: float) -> void:
		t = p_t
		gap = p_gap


## sliceSpans' `{ spans, endsMid }`.
class Cut:
	extends RefCounted
	var spans: Array
	var ends_mid: bool

	func _init(p_spans: Array, p_ends_mid: bool) -> void:
		spans = p_spans
		ends_mid = p_ends_mid


## `l.key ?? fallback`: a key absent or null is the fallback.
static func _or(l: Dictionary, key: String, fallback: Variant) -> Variant:
	var v: Variant = l.get(key)
	return fallback if v == null else v


## JS truthiness of `l.portrait`.
static func _portrait(l: Dictionary) -> bool:
	var v: Variant = l.get("portrait")
	return v != null and bool(v)


static func _spans_of(text: Variant) -> Array:
	return [{"text": str(text)}] if text is String or text is StringName else text


## The spans' texts joined (`spans.map((s) => s.text).join('')`).
static func _joined(spans: Array) -> String:
	var parts: PackedStringArray = []
	for s: Dictionary in spans:
		parts.push_back(str(s["text"]))
	return "".join(parts)


## `text.split(re)` for a RegEx that matches no empty text: the pieces between its matches, empty ones kept.
static func _split(text: String, re: RegEx) -> Array[String]:
	var out: Array[String] = []
	var at: int = 0
	for m: RegExMatch in re.search_all(text):
		out.push_back(text.substr(at, m.get_start() - at))
		at = m.get_end()
	out.push_back(text.substr(at))
	return out


## JS's String.prototype.trim: white space and line terminators off both ends (Godot's strip_edges takes other
## control characters too).
static func _js_trim(s: String) -> String:
	var a: int = 0
	var b: int = s.length()
	while a < b and StoryCardScene._js_space(s.unicode_at(a)):
		a += 1
	while b > a and StoryCardScene._js_space(s.unicode_at(b - 1)):
		b -= 1
	return s.substr(a, b - a)


static func _js_space(c: int) -> bool:
	return (c == 0x09 or c == 0x0A or c == 0x0B or c == 0x0C or c == 0x0D or c == 0x20 or c == 0xA0 or c == 0x1680
		or (c >= 0x2000 and c <= 0x200A) or c == 0x2028 or c == 0x2029 or c == 0x202F or c == 0x205F or c == 0x3000
		or c == 0xFEFF)


## `g.trim().replace(/\s+/g, ' ')`.
static func _squeezed(g: String) -> String:
	return _BLANKS.sub(StoryCardScene._js_trim(g), " ", true)


## A short block's groups: the parts its text keeps apart with two spaces or more ("SUPERVILLAINED
## 30  GRACE 75"), or else its words. Each is kept on one line when the block must wrap (_group_spans).
static func _groups_of(spans: Array) -> Array[String]:
	var text: String = StoryCardScene._joined(spans)
	var parts: Array[String] = StoryCardScene._split(text, _DOUBLE_SPACE) if _DOUBLE_SPACE.search(text) != null \
		else StoryCardScene._split(text, _BLANKS)
	var out: Array[String] = []
	for g: String in parts:
		var t: String = StoryCardScene._squeezed(g)
		if t.length() > 0:
			out.push_back(t)
	return out


## A short block's spans wrapped at `max_chars`: as they are when every line fits; else broken at
## their double spaces first, so a meter keeps its value ("SUPERVILLAINED 30" over "GRACE 75", not
## "SUPERVILLAINED" over "30 GRACE 75").
static func _group_spans(spans: Array, max_chars: float) -> Array:
	var text: String = StoryCardScene._joined(spans)
	var fits: bool = true
	for line: String in text.split("\n"):
		if not StoryCardScene._squeezed(line).length() <= max_chars:
			fits = false
			break
	if fits or _DOUBLE_SPACE.search(text) == null:
		return spans.duplicate()
	var out: Array = []
	for s: Dictionary in spans:
		var c: Dictionary = s.duplicate()
		c["text"] = _DOUBLE_SPACE.sub(str(s["text"]), "\n", true)
		out.push_back(c)
	return out


## The spans a block is drawn with `max_chars` a line sideways (a short block's groups kept whole).
static func _sideways_spans(l: Dictionary, max_chars: float) -> Array:
	return StoryCardScene._spans_of(l["text"]) if StoryCardScene._is_long(l) \
		else StoryCardScene._group_spans(StoryCardScene._spans_of(l["text"]), max_chars)


## sidewaysScale's `orphan`: drawn at scale `s` in `width` px, a line would hold one or two characters alone.
static func _orphan(l: Dictionary, width: float, advance: float, s: float) -> bool:
	var max_chars: float = JsMath.max(1.0, floorf(width / (advance * s)))
	var lines: Array[PixelText.Line] = StoryCardScene._wrap_spans(StoryCardScene._sideways_spans(l, max_chars), max_chars)
	if lines.size() <= 1:
		return false
	for ln: PixelText.Line in lines:
		var chars: PackedStringArray = []
		for g: PixelText.Glyph in ln.line:
			chars.push_back(g.ch)
		if StoryCardScene._js_trim("".join(chars)).length() <= 2:
			return true
	return false


## A block's scale sideways, `width` px wide: in the left column at most SIDEWAYS_LEFT_SCALE, and
## smaller while its longest word would not fit (CONSTANTINOPLE at 2x is wider than the column) or a
## line would hold one or two characters alone (LEVEL over a lone 7 on a narrow tablet).
static func _sideways_scale(l: Dictionary, width: float, left: bool, advance: float) -> float:
	var spans: Array = StoryCardScene._spans_of(l["text"])
	# Math.max(0, ...spans.flatMap((s) => s.text.split(/\s+/).map((word) => word.length)))
	var longest: float = 0.0
	for s: Dictionary in spans:
		for word: String in StoryCardScene._split(str(s["text"]), _BLANKS):
			longest = JsMath.max(longest, word.length())
	var scale: float = JsMath.min(float(StoryCardScene._or(l, "scale", 1.0)), SIDEWAYS_LEFT_SCALE) if left \
		else float(StoryCardScene._or(l, "scale", 1.0))
	while scale > 1 and (longest * advance * scale > width or StoryCardScene._orphan(l, width, advance, scale)):
		scale -= 1
	return scale


## How a short block is drawn upright on a view `view_w` px wide, as PixelText's `scale` and `snug`: as its line says; but a word that would run off
## the sides (CONSTANTINOPLE at 2x is 224 px wide, most phones' views 200 to 216) with its letters set close, and smaller only if that is not
## enough. Its line keeps its height either way (upright_blocks measures the card at its own scales).
static func _upright_size(l: Dictionary, view_w: float, advance: float) -> Dictionary:
	var scale: float = StoryCardScene._or(l, "scale", 1.0)
	var room: float = view_w - WORD_EDGE * 2
	while scale > 1:
		var wide: bool = false
		var too_wide: bool = false
		for word: String in StoryCardScene._split(StoryCardScene._joined(StoryCardScene._spans_of(l["text"])), _BLANKS):
			if word.length() * advance * scale <= room:
				continue
			wide = true
			var glyphs: Array[PixelText.Glyph] = []
			for ch: String in word:
				glyphs.push_back(PixelText.Glyph.new(ch, ""))
			too_wide = too_wide or PixelText.snug_xs(glyphs, scale)[-1] > room
		if not too_wide:
			return {"scale": scale, "snug": wide}
		scale -= 1
	return {"scale": scale, "snug": false}


static func _is_long(l: Dictionary) -> bool:
	if StoryCardScene._portrait(l):
		return false
	var align: Variant = l.get("align")
	if align != null and str(align) == "justify":
		return true
	var n: float = 0.0
	for s: Dictionary in StoryCardScene._spans_of(l["text"]):
		n = n + str(s["text"]).length()
	return n > LONG_TEXT


## The lines PixelText wraps `spans` into at `max_chars` a line (its own layout_lines).
static func _wrap_spans(spans: Array, max_chars: float) -> Array[PixelText.Line]:
	var glyphs: Array[PixelText.Glyph] = []
	for s: Dictionary in spans:
		var color: Variant = s.get("color")
		for ch: String in str(s["text"]):
			glyphs.push_back(PixelText.Glyph.new(ch, str(color) if color != null else ""))
	return PixelText.layout_lines(glyphs, max_chars)


## JS's `a.slice(start, end)` bounds for a list of `n`: an index truncated, from the end when negative, within 0..n.
static func _slice_index(x: float, n: int) -> int:
	if is_nan(x):
		return 0
	var t: float = floorf(x) if x >= 0 else ceilf(x)
	if t < 0:
		return int(JsMath.max(float(n) + t, 0.0))
	return int(JsMath.min(t, float(n)))


## Two span colours alike (`last.color === c`: absent or null alike).
static func _same_color(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return a == null and b == null
	return str(a) == str(b)


## sliceSpans' `push`: the character joins the last span when it has the same colour ("" is none).
static func _push(out: Array, ch: String, color: String) -> void:
	var last: Variant = out[out.size() - 1] if out.size() > 0 else null
	var c: Variant = color if color != "" else null
	if last != null and StoryCardScene._same_color((last as Dictionary).get("color"), c):
		(last as Dictionary)["text"] = str((last as Dictionary)["text"]) + ch
	else:
		out.push_back({"text": ch, "color": c} if c != null else {"text": ch})


## Lines `from` .. `from + count` of `spans` wrapped at `max_chars`, as spans that wrap into the same
## lines again; `ends_mid`: the last of them is not the end of a paragraph.
static func _slice_spans(spans: Array, max_chars: float, from: float, count: float) -> Cut:
	var all: Array[PixelText.Line] = StoryCardScene._wrap_spans(spans, max_chars)
	var a: int = StoryCardScene._slice_index(from, all.size())
	var b: int = StoryCardScene._slice_index(from + count, all.size())
	var lines: Array[PixelText.Line] = []
	for k: int in range(a, b):
		lines.push_back(all[k])
	var out: Array = []
	for k: int in lines.size():
		var line: Array[PixelText.Glyph] = lines[k].line
		if k > 0:
			StoryCardScene._push(out, "\n" if lines[k - 1].last else " ", line[0].color if line.size() > 0 else "")
		for g: PixelText.Glyph in line:
			StoryCardScene._push(out, g.ch, g.color)
	return Cut.new(out, not (lines[lines.size() - 1].last if lines.size() > 0 else true))


## A card's blocks measured as they are drawn upright (plan_upright_card): each text at its own scale
## with LINE_GAP between its lines, as its PixelText wraps it; `advance` and `cell_h` are the pixel
## font's, `face_h` the height of the Professor's picture as drawn.
static func upright_blocks(card_lines: Array, advance: float, cell_h: float,
		face_h: float) -> Array[StoryCardLayout.CardBlock]:
	var out: Array[StoryCardLayout.CardBlock] = []
	for lv: Variant in card_lines:
		var l: Dictionary = lv
		var gap: float = StoryCardScene._or(l, "gap", 8.0)
		if StoryCardScene._portrait(l):
			out.push_back(StoryCardLayout.CardBlock.new(func(_w: float, _left: bool) -> float: return face_h, gap))
			continue
		var scale: float = StoryCardScene._or(l, "scale", 1.0)
		var line_h: float = cell_h * scale
		var spans: Array = StoryCardScene._spans_of(l["text"])
		var count: Callable = func(width: float) -> float:
			return StoryCardScene._wrap_spans(spans, JsMath.max(1.0, floorf(width / (advance * scale)))).size()
		var height: Callable = func(width: float, _left: bool) -> float:
			var n: float = count.call(width)
			return n * line_h + (n - 1) * LINE_GAP
		out.push_back(StoryCardLayout.CardBlock.new(height, gap, Callable(),
			StoryCardLayout.LongText.new(count, line_h, LINE_GAP) if StoryCardScene._is_long(l) else null))
	return out


## A card's blocks measured as they are drawn sideways (plan_sideways_card): a short block at the
## scale it is given in the left column or across (_sideways_scale), kept in groups, asking for the
## column it shows whole in; a long text at its own scale, its lines closer. `advance` and `cell_h`
## are the pixel font's, `face_h` the height of the Professor's picture as drawn.
static func sideways_blocks(card_lines: Array, advance: float, cell_h: float,
		face_h: float) -> Array[StoryCardLayout.CardBlock]:
	var chars: Callable = func(width: float, scale: float) -> float:
		return JsMath.max(1.0, floorf(width / (advance * scale)))
	var out: Array[StoryCardLayout.CardBlock] = []
	for k: int in card_lines.size():
		var l: Dictionary = card_lines[k]
		var gap: float = StoryCardScene._or(l, "gap", 8.0)
		if StoryCardScene._portrait(l):
			out.push_back(StoryCardLayout.CardBlock.new(func(_w: float, _left: bool) -> float: return face_h, gap))
			continue
		var scale: float = StoryCardScene._or(l, "scale", 1.0)
		var long: bool = StoryCardScene._is_long(l)
		var line_gap: float = SIDEWAYS_LINE_GAP if long else LINE_GAP
		var count: Callable = func(width: float, s: float) -> float:
			return StoryCardScene._wrap_spans(StoryCardScene._sideways_spans(l, chars.call(width, s)),
				chars.call(width, s)).size()
		var height: Callable = func(width: float, left: bool) -> float:
			var s: float = StoryCardScene._sideways_scale(l, width, left, advance)
			var n: float = count.call(width, s)
			return n * cell_h * s + (n - 1) * line_gap
		# A long text keeps its scale (they are all 1x): its lines are cut over pages at that height.
		if long:
			var lines_at: Callable = func(width: float) -> float: return count.call(width, scale)
			out.push_back(StoryCardLayout.CardBlock.new(height, gap, Callable(),
				StoryCardLayout.LongText.new(lines_at, cell_h * scale, line_gap)))
			continue
		# A short one asks for the narrowest left column it shows whole in: the card's heading (its
		# first block) at its best size there, any other at a readable one.
		var groups: Array[String] = StoryCardScene._groups_of(StoryCardScene._spans_of(l["text"]))
		var heading: bool = k == 0
		var scale_at: Callable = func(width: float) -> float:
			return StoryCardScene._sideways_scale(l, width, true, advance)
		var whole: Callable = func(width: float, s: float) -> bool:
			for g: String in groups:
				if not g.length() <= float(chars.call(width, s)):
					return false
			return true
		var left_wish: Callable = func(cap: float) -> float:
			return StoryCardLayout.left_wish_of(cap, heading, scale_at, whole)
		out.push_back(StoryCardLayout.CardBlock.new(height, gap, left_wish))
	return out


var bg: SvGraphics = SvGraphics.new()
var items: Array[CardItem] = []
var tap: PixelText = PixelText.new("TAP TO CONTINUE", {"color": C.yellow, "shadow": "#000000"}).set_origin(0.5)
var time: float = 0.0
var lines: Array
## A card over pages (sideways, or upright when it does not fit): the page shown (its texts
## rebuilt per page), the plan of the pages and whether they are laid out sideways.
var page_root: Node2D = Node2D.new()
var plan: StoryCardLayout.CardPlan = null
var sideways: bool = false
var page: int = 0
## The view's width, as last resized.
var view_w: float = 0.0
var turned_at: float = 0.0
var game: Game
var bg_color: int
var on_done: Callable


## The portrait: the Professor's face at 2x, PIXI's anchor (0.5, 0).
static func _face() -> Sprite2D:
	var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name("professorFace"))
	var s: Sprite2D = Sprite2D.new()
	s.centered = false
	s.texture = tex.texture
	s.scale = Vector2(2, 2)
	s.offset = Vector2(-0.5 * tex.width(), 0)
	return s


func _init(p_game: Game, p_bg_color: int, p_lines: Array, p_on_done: Callable) -> void:
	kind = "StoryCardScene"
	root = Node2D.new()
	pauses_below = true
	game = p_game
	bg_color = p_bg_color
	on_done = p_on_done
	lines = p_lines
	root.add_child(bg)
	for lv: Variant in p_lines:
		var l: Dictionary = lv
		if StoryCardScene._portrait(l):
			var s: Sprite2D = StoryCardScene._face()
			items.push_back(CardItem.new(s, StoryCardScene._or(l, "gap", 8.0)))
			root.add_child(s)
			continue
		var t: PixelText = PixelText.new(l["text"], {
			"color": StoryCardScene._or(l, "color", C.white),
			"glow_alpha": 0.3,
			"align": StoryCardScene._or(l, "align", "center"),
			"line_gap": LINE_GAP,
		}.merged(StoryCardScene._weight(StoryCardScene._or(l, "scale", 1.0)))).set_origin(0.5, 0)
		items.push_back(CardItem.new(t, StoryCardScene._or(l, "gap", 8.0)))
		root.add_child(t)
	root.add_child(page_root)
	root.add_child(tap)


## A text's scale, with what goes with it: a big one is outlined and glows, a small one has a shadow.
static func _weight(scale: float) -> Dictionary:
	return {
		"scale": scale,
		"outline": "#120818" if scale > 1 else null,
		"shadow": null if scale > 1 else "#000000",
		"glow": "self" if scale > 1 else null,
	}


func resize(w: float, h: float) -> void:
	view_w = w
	bg.clear().rect(0, 0, w, h).fill(bg_color)
	if Display.is_landscape(w, h):
		_show_pages(StoryCardLayout.plan_sideways_card(_blocks(), w, h), true)
		return
	var font: PixelFont = PixelFont.pixel_font()
	var face_h: float = Textures.textures.get_tex(Manifest.sprite_name("professorFace")).height() * 2
	var p_plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_upright_card(
		StoryCardScene.upright_blocks(lines, font.advance, font.cell_h, face_h), w, h)
	if p_plan.pages.size() > 1:
		_show_pages(p_plan, false)
		return
	# It fits: the card's own texts, where they have always been.
	_leave_pages()
	for p: StoryCardLayout.CardPiece in (p_plan.pages[0] as Array[StoryCardLayout.CardPiece]):
		var t: Node2D = items[p.block].t
		if t is PixelText:
			var size: Dictionary = StoryCardScene._upright_size(lines[p.block], w, font.advance)
			(t as PixelText).set_style({"max_width": p.width, "snug": size["snug"]}.merged(StoryCardScene._weight(size["scale"])))
		t.position = Vector2(JsMath.round(p.x + p.width / 2), p.y)
	tap.position = Vector2(p_plan.tap_x, p_plan.tap_y)


## The card's blocks measured as story_card_layout.gd needs them sideways.
func _blocks() -> Array[StoryCardLayout.CardBlock]:
	var font: PixelFont = PixelFont.pixel_font()
	return StoryCardScene.sideways_blocks(lines, font.advance, font.cell_h,
		Textures.textures.get_tex(Manifest.sprite_name("professorFace")).height() * 2)


## The card over pages: its own texts hidden, the page shown built from the plan.
func _show_pages(p_plan: StoryCardLayout.CardPlan, p_sideways: bool) -> void:
	for it: CardItem in items:
		it.t.visible = false
	# Laid out again (a resize, the phone turned): never past lines not yet read.
	page = StoryCardLayout.page_after_replan(plan, page, p_plan)
	plan = p_plan
	sideways = p_sideways
	_show_page()


## On one page again (upright): the card's own texts, as they always were.
func _leave_pages() -> void:
	if plan == null:
		return
	plan = null
	page = 0
	_destroy_page()
	for it: CardItem in items:
		it.t.visible = true
	tap.set_text("TAP TO CONTINUE")


## `for (const c of this.pageRoot.removeChildren()) c.destroy()`.
func _destroy_page() -> void:
	for c: Node in page_root.get_children():
		page_root.remove_child(c)
		c.queue_free()


## Builds the page shown. Sideways a short block may be drawn smaller (_sideways_scale) and kept in
## groups (_sideways_spans), and a long text's lines are closer; upright every text is drawn as on
## the card's one page, a long one cut between its lines.
func _show_page() -> void:
	var p_plan: StoryCardLayout.CardPlan = plan
	_destroy_page()
	var font: PixelFont = PixelFont.pixel_font()
	var shown: Array = p_plan.pages[page] if page >= 0 and page < p_plan.pages.size() else []
	for p: StoryCardLayout.CardPiece in shown:
		var l: Dictionary = lines[p.block]
		if StoryCardScene._portrait(l):
			var s: Sprite2D = StoryCardScene._face()
			s.position = Vector2(JsMath.round(p.x + p.width / 2), p.y)
			page_root.add_child(s)
			continue
		var size: Dictionary = {"scale": float(StoryCardScene._or(l, "scale", 1.0)), "snug": false} if p.lines != null \
			else {"scale": StoryCardScene._sideways_scale(l, p.width, p.left, font.advance), "snug": false} if sideways \
			else StoryCardScene._upright_size(l, view_w, font.advance)
		var scale: float = size["scale"]
		var max_chars: float = JsMath.max(1.0, floorf(p.width / (font.advance * scale)))
		var content: Variant = l["text"] if StoryCardScene._is_long(l) or not sideways \
			else StoryCardScene._sideways_spans(l, max_chars)
		var justify_last: bool = false
		if p.lines != null:
			var cut: Cut = StoryCardScene._slice_spans(StoryCardScene._spans_of(l["text"]), max_chars, p.lines.from,
				p.lines.count)
			content = cut.spans
			justify_last = cut.ends_mid
		var t: PixelText = PixelText.new(content, {
			"color": StoryCardScene._or(l, "color", C.white),
			"snug": size["snug"],
			"glow_alpha": 0.3,
			"align": StoryCardScene._or(l, "align", "center"),
			"line_gap": SIDEWAYS_LINE_GAP if StoryCardScene._is_long(l) and sideways else LINE_GAP,
			"max_width": p.width,
			"justify_last": justify_last,
		}.merged(StoryCardScene._weight(scale))).set_origin(0.5, 0)
		t.position = Vector2(JsMath.round(p.x + p.width / 2), p.y)
		page_root.add_child(t)
	var n: int = p_plan.pages.size()
	tap.set_text("TAP TO CONTINUE %d/%d" % [page + 1, n] if n > 1 else "TAP TO CONTINUE")
	tap.position = Vector2(p_plan.tap_x, p_plan.tap_y)


func update(dt: float) -> void:
	time += dt
	tap.visible = time > 0.8 and JsMath.rem(floorf(time * 2.5), 2.0) == 0
	var input: SvInput = game.input
	var taps: bool = input.consume_taps().size() > 0
	if time > 0.6 and (taps or input.consume_continue()):
		# A card over pages: a tap turns the page first. The second tap of a double tap does
		# nothing, so it cannot close the card on a last page just turned to.
		if plan != null and page > 0 and time - turned_at < 0.25:
			return
		if plan != null and page < plan.pages.size() - 1:
			turned_at = time
			page += 1
			_show_page()
			game.audio.play("click")
			return
		on_done.call()
