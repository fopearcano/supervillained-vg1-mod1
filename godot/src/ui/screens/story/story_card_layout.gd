## Port of src/ui/screens/story/storyCardLayout.ts
## A story card (StoryCardScene): where its blocks go, held sideways (a view wider than tall,
## OPTIONS > LANDSCAPE: plan_sideways_card) or upright (plan_upright_card). Pure
## (godot/tests/unit/test_story_card_layout.gd).
##
## A card is a list of blocks: short ones (LEVEL 5, a title, the Professor's picture, a footnote) and
## long texts (what happens, the Professor's aside). Sideways there are two layouts:
## - SIDE BY SIDE: the short blocks before and after the long ones in a column on the left, the
##   long ones on the right;
## - STACKED: every block in order, the whole width.
## When the long texts do not fit the view's height they go on over pages (a tap turns them), cut
## between two lines. The layout with fewer pages wins; side by side on a tie. Upright the card is
## always stacked, and goes on over pages the same way when it would end under TAP TO CONTINUE.
##
## (A module with no class: `class_name StoryCardLayout`, its functions static. The TS interfaces are inner classes:
## `CardBlock` (`height` a Callable (width: float, left: bool) -> float, `gap`, `left_wish` a Callable (cap: float) ->
## float or an empty Callable for the TS's absent `leftWish`, `long` a `LongText` or null), `LongText` (`lines` a
## Callable (width: float) -> float, `line_h`, `line_gap`), `CardPiece` (`lines` a `LineRange` or null: absent),
## `CardPlan` (`pages` an Array of Array[CardPiece], `tap_x`, `tap_y`), the module's `Placed` and paginate's page
## `{ items, height }` (`Page`). Numbers are floats as in the TS (a block's index an int). Renamed (GDScript names):
## `leftWishOf`, `planSidewaysCard`, `planUprightCard`, `pageAfterReplan`, `lineH`, `lineGap`, `leftWish`, `tapX`,
## `tapY` are `left_wish_of`, `plan_sideways_card`, `plan_upright_card`, `page_after_replan`, `line_h`, `line_gap`,
## `left_wish`, `tap_x`, `tap_y`; the closures `turn` (paginate), `place`, `stacked` (planSidewaysCard), `piece`
## (planUprightCard) and `cuts` (pageAfterReplan) are the statics `_turn` (written out), `_place`, `_stacked`,
## `_piece`, `_cuts`. SIDEWAYS_CARD and UPRIGHT_CARD are Dictionaries with the TS keys.)
class_name StoryCardLayout
extends RefCounted


## A long text's lines (the TS CardBlock's `long`).
class LongText:
	extends RefCounted
	## Its number of lines `width` px wide: (width: float) -> float.
	var lines: Callable
	## A line's height and the gap between two lines (px).
	var line_h: float
	var line_gap: float

	func _init(p_lines: Callable, p_line_h: float, p_line_gap: float) -> void:
		lines = p_lines
		line_h = p_line_h
		line_gap = p_line_gap


## One block of a card.
class CardBlock:
	extends RefCounted
	## Its height (px) laid out `width` px wide (`left`: in the side-by-side layout's left column):
	## (width: float, left: bool) -> float.
	var height: Callable
	## Space under it (px).
	var gap: float
	## A short block: the narrowest left column (px, at most `cap`) it shows whole in (left_wish_of:
	## the card's heading at its best size there, LEVEL 1 at double size on one line; any other at
	## a readable size, SUPERVILLAINED 30 together): (cap: float) -> float; an empty Callable: absent (any).
	var left_wish: Callable = Callable()
	## A long text: it can be cut between its lines across pages (null: absent).
	var long: LongText = null

	func _init(p_height: Callable, p_gap: float, p_left_wish: Callable = Callable(), p_long: LongText = null) -> void:
		height = p_height
		gap = p_gap
		left_wish = p_left_wish
		long = p_long


## Some of a long block's lines: from `from`, `count` of them.
class LineRange:
	extends RefCounted
	var from: float
	var count: float

	func _init(p_from: float, p_count: float) -> void:
		from = p_from
		count = p_count


## A block, or some of a long block's lines, placed on a page (its top-left corner and its width).
class CardPiece:
	extends RefCounted
	var block: int
	var x: float
	var y: float
	var width: float
	## A long block cut over pages: its lines shown here (`from`, `count`); null: all of it.
	var lines: LineRange = null
	## In the side-by-side layout's left column.
	var left: bool

	func _init(p_block: int, p_x: float, p_y: float, p_width: float, p_left: bool, p_lines: LineRange = null) -> void:
		block = p_block
		x = p_x
		y = p_y
		width = p_width
		left = p_left
		lines = p_lines


class CardPlan:
	extends RefCounted
	var side: bool
	## Each page's pieces (an Array of Array[CardPiece]).
	var pages: Array
	## The centre of TAP TO CONTINUE.
	var tap_x: float
	var tap_y: float

	func _init(p_side: bool, p_pages: Array, p_tap_x: float, p_tap_y: float) -> void:
		side = p_side
		pages = p_pages
		tap_x = p_tap_x
		tap_y = p_tap_y


## A block (or some of a long one's lines) on a page of paginate's.
class Placed:
	extends RefCounted
	var block: int
	var y: float
	var h: float
	var lines: LineRange = null

	func _init(p_block: int, p_y: float, p_h: float, p_lines: LineRange = null) -> void:
		block = p_block
		y = p_y
		h = p_h
		lines = p_lines


## A page of paginate's (the TS `{ items, height }`).
class Page:
	extends RefCounted
	var items: Array[Placed]
	var height: float

	func _init(p_items: Array[Placed], p_height: float) -> void:
		items = p_items
		height = p_height


## Margins and columns of a sideways card (px).
const SIDEWAYS_CARD: Dictionary = {
	"MARGIN": 10.0,
	## Between the left column and the long texts.
	"GUTTER": 14.0,
	"TOP": 8.0,
	## Kept free at the bottom for TAP TO CONTINUE.
	"BOTTOM": 18.0,
	## The left column: this share of the width, within MIN..MAX px.
	"LEFT_SHARE": 0.3,
	"LEFT_MIN": 100.0,
	"LEFT_MAX": 160.0,
	## ...wider, up to this share of the width (and MAX), when its blocks ask for it (CardBlock.left_wish).
	"LEFT_GROW": 0.4,
	## Between the short blocks before the long ones and those after, in the left column.
	"LEFT_BREAK": 12.0,
}

## Margins of an upright card (px): the layout it has always had.
const UPRIGHT_CARD: Dictionary = {
	## On each side: the texts are the view's width less two margins.
	"MARGIN": 10.0,
	## A card on one page is centred on this share of the view's height, its top TOP px down at the least.
	"CENTRE": 0.45,
	"TOP": 16.0,
	## TAP TO CONTINUE's centre, this far above the bottom.
	"TAP": 24.0,
	## Kept free at the bottom for TAP TO CONTINUE: its line (8 px high) starts this far above the bottom.
	"BOTTOM": 28.0,
}


## A short block's CardBlock.left_wish: the narrowest left column, up to `cap` px, it shows whole in,
## `scale_at(width)` being the scale it is drawn at in a column that wide and `whole(width, scale)`
## whether its groups (SUPERVILLAINED 30, a word) each keep to one line there. The card's heading
## (`heading`: its first block) asks for its best size in the widest column (LEVEL 1 at double
## size); any other block only for a readable one (1x): the column never grows to show a subtitle
## at the heading's size (The Greenzone at 2x under LEVEL 1), taking the body's width for it.
static func left_wish_of(cap: float, heading: bool, scale_at: Callable, whole: Callable) -> float:
	var want: float = float(scale_at.call(cap)) if heading else 1.0
	var width: float = 1.0
	while width < cap:
		var s: float = scale_at.call(width)
		if s >= want and bool(whole.call(width, s)):
			return width
		width += 1
	return cap


## Lays `order` (block indices) out `width` px wide in pages `avail` px high: a short block that does
## not fit goes to the next page; a long one is cut between its lines (never one line alone at the
## foot of a page when more follow).
static func paginate(blocks: Array[CardBlock], order: Array[int], width: float, avail: float) -> Array[Page]:
	var pages: Array[Page] = []
	var items: Array[Placed] = []
	var y: float = 0.0
	var bottom: float = 0.0
	for i: int in order:
		var b: CardBlock = blocks[i]
		if b.long == null:
			var h: float = b.height.call(width, false)
			if items.size() > 0 and y + h > avail:
				# turn()
				pages.push_back(Page.new(items, bottom))
				items = []
				y = 0.0
				bottom = 0.0
			items.push_back(Placed.new(i, y, h))
			bottom = y + h
			y = bottom + b.gap
			continue
		var line_h: float = b.long.line_h
		var line_gap: float = b.long.line_gap
		var total: float = JsMath.max(1.0, float(b.long.lines.call(width)))
		var from: float = 0.0
		while from < total:
			var rest: float = total - from
			var fit: float = floorf((avail - y + line_gap) / (line_h + line_gap))
			if items.size() > 0 and fit < JsMath.min(2.0, rest):
				# turn()
				pages.push_back(Page.new(items, bottom))
				items = []
				y = 0.0
				bottom = 0.0
				continue
			var count: float = JsMath.max(1.0, JsMath.min(rest, fit))
			var h: float = count * (line_h + line_gap) - line_gap
			items.push_back(Placed.new(i, y, h, LineRange.new(from, count) if count < total else null))
			bottom = y + h
			from += count
			if from < total:
				# turn()
				pages.push_back(Page.new(items, bottom))
				items = []
				y = 0.0
				bottom = 0.0
			else:
				y = bottom + b.gap
	if items.size() > 0 or pages.is_empty():
		# turn()
		pages.push_back(Page.new(items, bottom))
		items = []
	return pages


## planSidewaysCard's `place`: a page of one centred in the free height; pages that turn start at the top.
static func _place(pages: Array[Page], x: float, width: float, avail: float) -> Array:
	var sc: Dictionary = SIDEWAYS_CARD
	var out: Array = []
	for p: Page in pages:
		var top: float = float(sc["TOP"]) + (0.0 if pages.size() > 1
			else JsMath.max(0.0, JsMath.round((avail - p.height) / 2)))
		var row: Array[CardPiece] = []
		for it: Placed in p.items:
			row.push_back(CardPiece.new(it.block, x, top + it.y, width, false, it.lines))
		out.push_back(row)
	return out


## planSidewaysCard's `stacked`: every block in order, the whole width.
static func _stacked(blocks: Array[CardBlock], all: Array[int], w: float, avail: float, tap_y: float) -> CardPlan:
	var sc: Dictionary = SIDEWAYS_CARD
	var full_w: float = w - float(sc["MARGIN"]) * 2
	return CardPlan.new(false, StoryCardLayout._place(StoryCardLayout.paginate(blocks, all, full_w, avail), sc["MARGIN"],
		full_w, avail), JsMath.round(w / 2), tap_y)


## The card's plan in a `w` x `h` view.
static func plan_sideways_card(blocks: Array[CardBlock], w: float, h: float) -> CardPlan:
	var sc: Dictionary = SIDEWAYS_CARD
	var avail: float = h - float(sc["TOP"]) - float(sc["BOTTOM"])
	var tap_y: float = h - JsMath.round(float(sc["BOTTOM"]) / 2)
	var all: Array[int] = []
	for k: int in blocks.size():
		all.push_back(k)

	# blocks.findIndex((b) => b.long)
	var first: int = -1
	for k: int in blocks.size():
		if blocks[k].long != null:
			first = k
			break
	if first < 0:
		return StoryCardLayout._stacked(blocks, all, w, avail, tap_y)
	var last: int = first
	for k: int in blocks.size():
		if blocks[k].long != null:
			last = k
	# The left column: the short blocks before the long ones, then those after them; its width, the
	# share of the view, or wider (up to LEFT_GROW) for a block that would not show whole in it.
	var before: Array[int] = all.slice(0, first)
	var after: Array[int] = all.slice(last + 1)
	var column: Array[int] = []
	column.append_array(before)
	column.append_array(after)
	var base: float = JsMath.round(JsMath.max(sc["LEFT_MIN"], JsMath.min(sc["LEFT_MAX"], w * float(sc["LEFT_SHARE"]))))
	var cap: float = JsMath.max(base, JsMath.min(sc["LEFT_MAX"], JsMath.round(w * float(sc["LEFT_GROW"]))))
	# Math.max(0, ...[...before, ...after].map((k) => blocks[k]!.leftWish?.(cap) ?? 0))
	var wish: float = 0.0
	for k: int in column:
		var lw: Callable = blocks[k].left_wish
		wish = JsMath.max(wish, float(lw.call(cap)) if not lw.is_null() else 0.0)
	var left_w: float = JsMath.min(cap, JsMath.max(base, wish))
	var body_x: float = float(sc["MARGIN"]) + left_w + float(sc["GUTTER"])
	var body_w: float = w - float(sc["MARGIN"]) - body_x
	var left_items: Array[Placed] = []
	var y: float = 0.0
	var left_h: float = 0.0
	for k: int in column:
		if not after.is_empty() and k == after[0] and before.size() > 0:
			y = left_h + float(sc["LEFT_BREAK"])
		var bh: float = blocks[k].height.call(left_w, true)
		left_items.push_back(Placed.new(k, y, bh))
		left_h = y + bh
		y = left_h + blocks[k].gap
	if left_h > avail:
		return StoryCardLayout._stacked(blocks, all, w, avail, tap_y)
	var body_pages: Array[Page] = StoryCardLayout.paginate(blocks, all.slice(first, last + 1), body_w, avail)
	var other: CardPlan = StoryCardLayout._stacked(blocks, all, w, avail, tap_y)
	if body_pages.size() > other.pages.size():
		return other
	var left_top: float = float(sc["TOP"]) + JsMath.max(0.0, JsMath.round((avail - left_h) / 2))
	var left: Array[CardPiece] = []
	for it: Placed in left_items:
		left.push_back(CardPiece.new(it.block, sc["MARGIN"], left_top + it.y, left_w, true))
	var pages: Array = []
	for p: Variant in StoryCardLayout._place(body_pages, body_x, body_w, avail):
		var row: Array[CardPiece] = []
		row.append_array(left)
		row.append_array(p as Array[CardPiece])
		pages.push_back(row)
	return CardPlan.new(true, pages, JsMath.round(body_x + body_w / 2), tap_y)


## planUprightCard's `piece`: a block the whole width at `y` (some of its lines: `lines`).
static func _piece(block: int, y: float, width: float, lines: LineRange = null) -> CardPiece:
	return CardPiece.new(block, UPRIGHT_CARD["MARGIN"], y, width, false, lines)


## The card's plan in a `w` x `h` view held upright: every block the whole width, one under the
## other. When the last one ends above TAP TO CONTINUE (h - BOTTOM) they are one page, centred on
## CENTRE of the height (TOP at the least), as the card has always been drawn; else they go on over
## pages from TOP, cut as sideways (paginate: a long text between two lines, a short block whole).
static func plan_upright_card(blocks: Array[CardBlock], w: float, h: float) -> CardPlan:
	var uc: Dictionary = UPRIGHT_CARD
	var width: float = w - float(uc["MARGIN"]) * 2
	var tap_x: float = JsMath.round(w / 2)
	var tap_y: float = h - float(uc["TAP"])
	# One page: the blocks and their gaps (the last one's too) centred on CENTRE.
	var heights: Array[float] = []
	for b: CardBlock in blocks:
		heights.push_back(b.height.call(width, false))
	var total: float = 0.0
	for k: int in blocks.size():
		total = total + heights[k] + blocks[k].gap
	var y: float = JsMath.max(uc["TOP"], JsMath.round(h * float(uc["CENTRE"]) - total / 2))
	var bottom: float = y
	var one: Array[CardPiece] = []
	for k: int in blocks.size():
		var p: CardPiece = StoryCardLayout._piece(k, y, width)
		bottom = y + heights[k]
		y = bottom + blocks[k].gap
		one.push_back(p)
	if bottom <= h - float(uc["BOTTOM"]):
		return CardPlan.new(false, [one], tap_x, tap_y)
	var order: Array[int] = []
	for k: int in blocks.size():
		order.push_back(k)
	var pages: Array = []
	for p: Page in StoryCardLayout.paginate(blocks, order, width, h - float(uc["BOTTOM"]) - float(uc["TOP"])):
		var row: Array[CardPiece] = []
		for it: Placed in p.items:
			row.push_back(StoryCardLayout._piece(it.block, float(uc["TOP"]) + it.y, width, it.lines))
		pages.push_back(row)
	return CardPlan.new(false, pages, tap_x, tap_y)


## pageAfterReplan's `cuts`: a long text cut at the same lines but wrapped at another width holds other words on them.
static func _cuts(p: CardPlan) -> String:
	var out: Array[String] = []
	for pg: Variant in p.pages:
		var row: Array[String] = []
		for c: CardPiece in (pg as Array[CardPiece]):
			row.push_back("%d:%s" % [c.block, ("%s:%s:%s" % [StoryCardLayout._number(c.lines.from),
				StoryCardLayout._number(c.lines.count), StoryCardLayout._number(c.width)]) if c.lines != null else ""])
		out.push_back(",".join(row))
	return "|".join(out)


## `${x}` of a number (NaN and the infinities by name).
static func _number(x: float) -> String:
	if is_nan(x) or is_inf(x):
		return JsNumber.to_str(x)
	return JsJson.number_text(x)


## The page to show when a card on page `page` of `old` is laid out again as `plan` (a resize, the
## phone turned): the same page while the card is cut into the same pages, else the first page
## that holds the first block the shown page had (not counting a sideways left column, which is on
## every page), so no line goes unread (a few may be read twice).
static func page_after_replan(old: CardPlan, page: int, plan: CardPlan) -> int:
	if old == null:
		return 0
	if StoryCardLayout._cuts(old) == StoryCardLayout._cuts(plan):
		return mini(page, plan.pages.size() - 1)
	# old.pages[page] ?? []
	var shown: Array = old.pages[page] if page >= 0 and page < old.pages.size() else []
	if shown.is_empty():
		return 0
	var own: Array[CardPiece] = []
	for c: CardPiece in shown:
		if not c.left:
			own.push_back(c)
	var first: int = 0
	var from: Array = own if own.size() > 0 else shown
	for k: int in from.size():
		var b: int = (from[k] as CardPiece).block
		first = b if k == 0 else mini(first, b)
	# plan.pages.findIndex((pg) => pg.some((c) => c.block === first))
	var found: int = -1
	for k: int in plan.pages.size():
		for c: CardPiece in (plan.pages[k] as Array[CardPiece]):
			if c.block == first:
				found = k
				break
		if found >= 0:
			break
	return maxi(0, found)
