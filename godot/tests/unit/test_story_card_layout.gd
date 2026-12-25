extends TestCase
## Port of tests/storyCardLayout.test.ts (godot/src/ui/screens/story/story_card_layout.gd, story_card_scene.gd's
## upright_blocks, godot/src/core/flow/story_cards.gd): every it() as a test_* method; the TS's chapters (findSubLevel)
## are the real ones (Chapters.find_sub_level: all eight since phase 14; phases 09 to 13 read the eight of
## StoryChaptersFixture, godot/tests/story_chapters.gd, which test_summary.gd checks equal to them).
##
## Then the fixtures of area story_cards (scripts/godot/dump/story_cards.dump.ts, made in the harness's Chromium on the
## booted game: its pixel font, its textures): every card of the campaign built by StoryCards (the eight levels of
## Chapters.CHAPTERS, since phase 14; until then the levels not ported yet from StoryChaptersFixture's chapters), the
## endings over sample states (one a save lacking a meter), level 1's Professor with an `after`) against the TS's
## CardLines, and synthetic cards for the edges of the
## helpers (a text of exactly LONG_TEXT characters, groups, JS's other blanks inside words and at their ends, paragraph
## breaks, spans with no colour, a long text at 2x over pages, one or two characters alone at 2x); the blocks of most
## of them measured upright and sideways at a range of widths and left columns; every card's plans over views upright and
## sideways (a grid and the TS tests' views for the notices, the levels' and the Professor's cards, level 1's scenes,
## the longest scenes, some endings and the synthetic cards; a few views for the rest) and pageAfterReplan between views
## in turn; paginate, the plans, leftWishOf and pageAfterReplan over synthetic blocks and plans (negative and odd views,
## fractional sizes); and StoryCardScene built on a Game in nine runs, resized upright and sideways and updated with
## taps and continue presses: every child's text, style, position, origin and visibility, TAP TO CONTINUE's text and
## place, the page, the calls of on_done and the sounds. Every number is made by + - * /, floor, ceil, Math.round,
## Math.max/min: exact (check_bits; node positions are float32, compared with the TS's doubles rounded so: every one is
## a whole number here). The file takes about 8 s (a long text wrapped by PixelText.layout_lines costs about 0.5 ms).

const SCRATCH: String = "user://test-storage/story-card-layout/"


func _init() -> void:
	# The Professor's face (the cards' portrait).
	if not Textures.textures.has("professorFace_0"):
		Build.build_global_textures("current")


# --- The TS test's helpers ---------------------------------------------------------------------------------------------

## Lines of `n` characters wrapped `width` px wide (8-px glyphs, about 0.85 of a line filled).
static func _lines_of(n: float, width: float, scale: float = 1.0) -> float:
	return JsMath.max(1.0, ceilf(n / JsMath.max(1.0, floorf((width / (8 * scale)) * 0.85))))


## A short text (a title: `scale` 3 drawn at 2 in the left column).
static func _short(n: float, scale: float = 1.0, gap: float = 8.0) -> StoryCardLayout.CardBlock:
	var height: Callable = func(width: float, left: bool) -> float:
		var s: float = JsMath.min(scale, 2.0) if left else scale
		var k: float = _lines_of(n, width, s)
		return k * 8 * s + (k - 1) * 4
	return StoryCardLayout.CardBlock.new(height, gap)


## A long text of `n` characters (lines 8 px high, 3 px apart).
static func _long(n: float, gap: float = 8.0) -> StoryCardLayout.CardBlock:
	var height: Callable = func(width: float, _left: bool) -> float: return _lines_of(n, width) * 11 - 3
	var lines: Callable = func(width: float) -> float: return _lines_of(n, width)
	return StoryCardLayout.CardBlock.new(height, gap, Callable(), StoryCardLayout.LongText.new(lines, 8, 3))


## A block `h` px high whatever its width (the TS's `{ gap, height: () => h }`).
static func _fixed(h: float, gap: float) -> StoryCardLayout.CardBlock:
	var height: Callable = func(_w: float, _left: bool) -> float: return h
	return StoryCardLayout.CardBlock.new(height, gap)


## `{ ...b, leftWish }`.
static func _with_wish(b: StoryCardLayout.CardBlock, wish: Callable) -> StoryCardLayout.CardBlock:
	return StoryCardLayout.CardBlock.new(b.height, b.gap, wish, b.long)


static func _blocks(list: Array) -> Array[StoryCardLayout.CardBlock]:
	var out: Array[StoryCardLayout.CardBlock] = []
	for b: StoryCardLayout.CardBlock in list:
		out.push_back(b)
	return out


static func _ints(list: Array) -> Array[int]:
	var out: Array[int] = []
	for x: Variant in list:
		out.push_back(int(x))
	return out


static func _page(plan: StoryCardLayout.CardPlan, k: int) -> Array[StoryCardLayout.CardPiece]:
	return plan.pages[k]


## The first piece of `page` showing `block` (null when none).
static func _find(page: Array[StoryCardLayout.CardPiece], block: int) -> StoryCardLayout.CardPiece:
	for p: StoryCardLayout.CardPiece in page:
		if p.block == block:
			return p
	return null


## The pieces' height on the page.
static func _piece_h(blocks: Array[StoryCardLayout.CardBlock], p: StoryCardLayout.CardPiece) -> float:
	var b: StoryCardLayout.CardBlock = blocks[p.block]
	if p.lines != null and b.long != null:
		return p.lines.count * (b.long.line_h + b.long.line_gap) - b.long.line_gap
	return b.height.call(p.width, p.left)


## Every piece inside the view, above TAP TO CONTINUE, and no two pieces of a column overlapping.
func _expect_inside(blocks: Array[StoryCardLayout.CardBlock], plan: StoryCardLayout.CardPlan, w: float, h: float,
		at: String) -> void:
	var sc: Dictionary = StoryCardLayout.SIDEWAYS_CARD
	for pv: Variant in plan.pages:
		var page: Array[StoryCardLayout.CardPiece] = pv
		for p: StoryCardLayout.CardPiece in page:
			check(p.x >= 0, "%s: block %d x %s >= 0" % [at, p.block, p.x])
			check(p.x + p.width <= w, "%s: block %d right edge within %s" % [at, p.block, w])
			check(p.y >= float(sc["TOP"]), "%s: block %d y %s >= TOP" % [at, p.block, p.y])
			check(p.y + _piece_h(blocks, p) <= h - float(sc["BOTTOM"]), "%s: block %d above the prompt" % [at, p.block])
		for col: bool in [true, false]:
			var ps: Array[StoryCardLayout.CardPiece] = []
			for p: StoryCardLayout.CardPiece in page:
				if p.left == col:
					ps.push_back(p)
			StableSort.sort(ps, func(a: StoryCardLayout.CardPiece, b: StoryCardLayout.CardPiece) -> float: return a.y - b.y)
			for k: int in range(1, ps.size()):
				check(ps[k].y >= ps[k - 1].y + _piece_h(blocks, ps[k - 1]), "%s: pieces %d and %d apart" % [at, k - 1, k])
	check(plan.tap_y <= h - 4, "%s: TAP within the view" % at)


## Phone and tablet views held sideways (logical px: computeViewport with LANDSCAPE).
const VIEWS: Array[Array] = [
	[430, 200],
	[457, 206],
	[480, 216],
	[523, 235],
	[341, 211],
	[320, 198],
]


# --- a story card held sideways ----------------------------------------------------------------------------------------

func test_a_sub_level_card_its_level_and_title_on_the_left_what_happens_on_the_right_on_one_page() -> void:
	var blocks: Array[StoryCardLayout.CardBlock] = _blocks([_short(7), _short(28, 1, 14), _long(340, 14)])
	for v: Array in VIEWS.slice(0, 4):
		var w: float = v[0]
		var h: float = v[1]
		var at: String = "%sx%s" % [w, h]
		var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_sideways_card(blocks, w, h)
		check(plan.side, at + ": side by side")
		check_eq(plan.pages.size(), 1, at + ": one page")
		var lefts: Array[int] = []
		for p: StoryCardLayout.CardPiece in _page(plan, 0):
			if p.left:
				lefts.push_back(p.block)
		check_eq(lefts, [0, 1] as Array[int], at + ": the left column")
		check(_find(_page(plan, 0), 2).lines == null, at + ": the body whole")
		# TAP TO CONTINUE under the text it continues.
		var body: StoryCardLayout.CardPiece = _find(_page(plan, 0), 2)
		check_bits(plan.tap_x, JsMath.round(body.x + body.width / 2), at + ": TAP under the body")
		_expect_inside(blocks, plan, w, h, at)


func test_the_short_blocks_after_the_text_a_footnote_the_end_join_the_left_column() -> void:
	var blocks: Array[StoryCardLayout.CardBlock] = _blocks([_short(11, 2, 14), _long(390, 10), _long(110, 14),
		_short(25), _short(30, 1, 16), _short(7, 2)])
	var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_sideways_card(blocks, 480, 216)
	check(plan.side, "side by side")
	for pv: Variant in plan.pages:
		var lefts: Array[int] = []
		for p: StoryCardLayout.CardPiece in (pv as Array[StoryCardLayout.CardPiece]):
			if p.left:
				lefts.push_back(p.block)
		check_eq(lefts, [0, 3, 4, 5] as Array[int], "the left column")
	_expect_inside(blocks, plan, 480, 216, "480x216")


func test_the_longest_text_goes_on_over_pages_every_line_once_and_in_order_on_every_view() -> void:
	var blocks: Array[StoryCardLayout.CardBlock] = _blocks([_short(7), _short(24, 1, 14), _long(706, 14), _short(36)])
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		var at: String = "%sx%s" % [w, h]
		var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_sideways_card(blocks, w, h)
		check(plan.pages.size() > 1, at + ": more than one page")
		check(plan.pages.size() <= 3, at + ": three pages at most")
		_expect_inside(blocks, plan, w, h, at)
		var width: float = _find(_page(plan, 0), 2).width
		var total: float = blocks[2].long.lines.call(width)
		var next: float = 0.0
		for pv: Variant in plan.pages:
			for p: StoryCardLayout.CardPiece in (pv as Array[StoryCardLayout.CardPiece]):
				if p.block != 2:
					continue
				check_bits(p.lines.from, next, at + ": in order")
				next += p.lines.count
		check_bits(next, total, at + ": every line")


func test_takes_the_layout_with_fewer_pages_a_long_text_across_the_whole_width_rather_than_two_narrow_pages() -> void:
	var blocks: Array[StoryCardLayout.CardBlock] = _blocks([_short(7), _short(24, 1, 14), _long(470, 14)])
	var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_sideways_card(blocks, 430, 200)
	var sc: Dictionary = StoryCardLayout.SIDEWAYS_CARD
	var side_only: Array[StoryCardLayout.Page] = StoryCardLayout.paginate(blocks, [2] as Array[int], 430 - 20 - 14 - 129,
		200 - float(sc["TOP"]) - float(sc["BOTTOM"]))
	check(side_only.size() > 1, "two narrow pages")
	check(not plan.side, "stacked")
	check_eq(plan.pages.size(), 1, "one page")
	check_bits(plan.tap_x, 215, "TAP in the middle")
	_expect_inside(blocks, plan, 430, 200, "430x200")


func test_a_card_of_short_blocks_only_is_centred_across_the_width() -> void:
	var blocks: Array[StoryCardLayout.CardBlock] = _blocks([_short(28, 1, 14), _short(39)])
	var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_sideways_card(blocks, 430, 200)
	check(not plan.side, "stacked")
	check_eq(plan.pages.size(), 1, "one page")
	_expect_inside(blocks, plan, 430, 200, "430x200")


## The left column's width (the first left piece's).
static func _left_of(plan: StoryCardLayout.CardPlan) -> float:
	for p: StoryCardLayout.CardPiece in _page(plan, 0):
		if p.left:
			return p.width
	return NAN


## A short block that shows whole only `want` px wide or more (LEVEL 1 at double size, SUPERVILLAINED 30).
static func _wanting(want: float) -> StoryCardLayout.CardBlock:
	var wish: Callable = func(cap: float) -> float: return JsMath.min(cap, want)
	return _with_wish(_short(7), wish)


## The TS's `at(want?)`: the left column of the card whose first block asks for `want` (null: asks nothing).
static func _at(want: Variant, w: float, h: float) -> float:
	var first: StoryCardLayout.CardBlock = _short(7) if want == null else _wanting(float(want))
	return _left_of(StoryCardLayout.plan_sideways_card(_blocks([first, _short(20, 1, 14), _long(200, 14)]), w, h))


func test_the_left_column_grows_up_to_left_grow_of_the_width_for_a_short_block_that_asks_for_it() -> void:
	var sc: Dictionary = StoryCardLayout.SIDEWAYS_CARD
	for v: Array in VIEWS:
		var w: float = v[0]
		var h: float = v[1]
		var at: String = "%sx%s" % [w, h]
		var base: float = JsMath.round(JsMath.max(sc["LEFT_MIN"], JsMath.min(sc["LEFT_MAX"], w * float(sc["LEFT_SHARE"]))))
		var cap: float = JsMath.max(base, JsMath.min(sc["LEFT_MAX"], JsMath.round(w * float(sc["LEFT_GROW"]))))
		check_bits(_at(null, w, h), base, at + ": the share")
		# Never narrower than the share, wider as asked, never past the cap.
		check_bits(_at(base - 30, w, h), base, at + ": never narrower")
		check_bits(_at(base + 6, w, h), JsMath.min(cap, base + 6), at + ": wider as asked")
		check_bits(_at(999, w, h), cap, at + ": the cap")
		check(cap <= float(sc["LEFT_MAX"]), at + ": the cap within LEFT_MAX")
		var blocks: Array[StoryCardLayout.CardBlock] = _blocks([_wanting(999), _short(20, 1, 14), _long(200, 14)])
		var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_sideways_card(blocks, w, h)
		_expect_inside(blocks, plan, w, h, at)
	# The tablet (341 wide): 102 px by its share, up to 136 when a block asks.
	check_bits(_at(999, 341, 211), 136, "the tablet")


## The TS test's `block`: a short block of `words` (8-px glyphs) drawn at most at `max_scale`: at 2x only where its
## longest word and its whole text fit one line (no word alone, as sidewaysScale keeps it). [scale_at, whole].
static func _word_block(words: Array, max_scale: float, groups: Array = []) -> Array[Callable]:
	var one: float = " ".join(PackedStringArray(words)).length()
	var lens: Array[float] = []
	for g: String in (groups if groups.size() > 0 else words):
		lens.push_back(g.length())
	var scale_at: Callable = func(width: float) -> float: return 2.0 if max_scale >= 2 and one * 16 <= width else 1.0
	var whole: Callable = func(width: float, s: float) -> bool:
		for g: float in lens:
			if not g * 8 * s <= width:
				return false
		return true
	return [scale_at, whole]


static func _wish(b: Array[Callable], cap: float, heading: bool) -> float:
	return StoryCardLayout.left_wish_of(cap, heading, b[0], b[1])


## The TS's `asked(b, heading)`: `{ ...short(10), leftWish: (cap) => wish(b, cap, heading) }`.
static func _asked(b: Array[Callable], heading: bool) -> StoryCardLayout.CardBlock:
	var wish: Callable = func(cap: float) -> float: return _wish(b, cap, heading)
	return _with_wish(_short(10), wish)


func test_for_the_cards_heading_at_its_best_size_for_any_other_block_only_at_a_readable_one_left_wish_of() -> void:
	var level: Array[Callable] = _word_block(["LEVEL", "1"], 2)
	var sub: Array[Callable] = _word_block(["The", "Greenzone"], 2)
	var meters: Array[Callable] = _word_block(["SUPERVILLAINED", "30", "GRACE", "75"], 1, ["SUPERVILLAINED 30", "GRACE 75"])
	# LEVEL 1, the heading: double size on one line (7 letters of 16 px).
	check_bits(_wish(level, 160, true), 112, "LEVEL 1")
	# The Greenzone under it: whole at 1x (its longest word), never asking for 2x (208 px).
	check_bits(_wish(sub, 160, false), 72, "The Greenzone")
	check_bits(_wish(sub, 240, true), 208, "The Greenzone as a heading")
	# A meter with its value: SUPERVILLAINED 30 on one line (17 letters), up to the cap.
	check_bits(_wish(meters, 160, false), 136, "the meters")
	check_bits(_wish(meters, 130, false), 130, "the meters, capped")
	# The Green Zone card at 430 x 200: LEVEL 1 and The Greenzone fit the column's share (129 px),
	# so it does not grow: the body keeps its width.
	var sc: Dictionary = StoryCardLayout.SIDEWAYS_CARD
	var base: float = JsMath.round(JsMath.max(sc["LEFT_MIN"], JsMath.min(sc["LEFT_MAX"], 430 * float(sc["LEFT_SHARE"]))))
	var card: Array[StoryCardLayout.CardBlock] = _blocks([_asked(level, true), _asked(sub, false), _long(300, 14)])
	check_bits(_left_of(StoryCardLayout.plan_sideways_card(card, 430, 200)), base, "the Green Zone card")
	# The ending's meters line on the tablet (341 x 211): the column grows for it (102 px to 136).
	var ending: Array[StoryCardLayout.CardBlock] = _blocks([_asked(_word_block(["THE", "WITNESS"], 2), true),
		_long(300, 14), _asked(meters, false)])
	check_bits(_left_of(StoryCardLayout.plan_sideways_card(ending, 341, 211)), 136, "the ending on the tablet")


func test_never_leaves_one_line_alone_at_the_foot_of_a_page_when_more_follow() -> void:
	# 12 px of room after the first block: one line would fit, two would not.
	var blocks: Array[StoryCardLayout.CardBlock] = _blocks([_fixed(80, 0), _long(400)])
	var pages: Array[StoryCardLayout.Page] = StoryCardLayout.paginate(blocks, [0, 1] as Array[int], 160, 96)
	check_eq(pages[0].items.size(), 1, "the first page holds the first block alone")
	for p: StoryCardLayout.Page in pages:
		check(p.height <= 96, "a page within 96 px")


# --- a story card held upright -----------------------------------------------------------------------------------------

## The pixel font (Press Start 2P at 8 px: 8 px a glyph, lines 8 px high) and the Professor's picture at 2x.
static func _real_blocks(lines: Array) -> Array[StoryCardLayout.CardBlock]:
	return StoryCardScene.upright_blocks(lines, 8, 8, Manifest.SPRITES["professorFace"].h * 2)


## Where the last piece of each page ends.
static func _page_bottoms(blocks: Array[StoryCardLayout.CardBlock], plan: StoryCardLayout.CardPlan) -> Array[float]:
	var out: Array[float] = []
	for pv: Variant in plan.pages:
		var bottom: float = -INF
		for p: StoryCardLayout.CardPiece in (pv as Array[StoryCardLayout.CardPiece]):
			bottom = JsMath.max(bottom, p.y + _piece_h(blocks, p))
		out.push_back(bottom)
	return out


## Every page inside the view and above TAP TO CONTINUE, its pieces one under the other, and every
## block shown once: whole, or its lines once each and in order over the pages.
func _expect_upright(blocks: Array[StoryCardLayout.CardBlock], plan: StoryCardLayout.CardPlan, w: float, h: float,
		at: String) -> void:
	var uc: Dictionary = StoryCardLayout.UPRIGHT_CARD
	check_bits(plan.tap_x, JsMath.round(w / 2), at + ": TAP x")
	check_bits(plan.tap_y, h - float(uc["TAP"]), at + ": TAP y")
	var shown: Array[StoryCardLayout.CardPiece] = []
	for pv: Variant in plan.pages:
		var page: Array[StoryCardLayout.CardPiece] = pv
		for p: StoryCardLayout.CardPiece in page:
			check_bits(p.x, uc["MARGIN"], at + ": x")
			check_bits(p.width, w - float(uc["MARGIN"]) * 2, at + ": width")
			check(p.y >= float(uc["TOP"]), at + ": below TOP")
			shown.push_back(p)
		for k: int in range(1, page.size()):
			check(page[k].y >= page[k - 1].y + _piece_h(blocks, page[k - 1]), at + ": one under the other")
	for bottom: float in _page_bottoms(blocks, plan):
		check(bottom <= h - float(uc["BOTTOM"]), "%s: a page ends at %s, above TAP" % [at, bottom])
	for k: int in blocks.size():
		var pieces: Array[StoryCardLayout.CardPiece] = []
		var cut: bool = false
		for p: StoryCardLayout.CardPiece in shown:
			if p.block == k:
				pieces.push_back(p)
				cut = cut or p.lines != null
		if not cut:
			check_eq(pieces.size(), 1, "%s: block %d once" % [at, k])
			continue
		var next: float = 0.0
		for p: StoryCardLayout.CardPiece in pieces:
			check_bits(p.lines.from, next, "%s: block %d in order" % [at, k])
			next += p.lines.count
		check_bits(next, blocks[k].long.lines.call(w - float(uc["MARGIN"]) * 2), "%s: block %d every line" % [at, k])


## Phone views held upright (logical px): 16:9 (1080 x 1920), the screenshots' 400 x 860 at 2x, 18:9, 19:9.
const UPRIGHT_VIEWS: Array[Array] = [
	[216, 384],
	[200, 430],
	[216, 432],
	[216, 456],
]


func test_a_card_that_fits_is_one_page_drawn_where_it_has_always_been() -> void:
	var cards: Array = [
		_blocks([_short(7), _short(28, 1, 14), _long(340, 14)]),
		_blocks([_short(7, 3, 6), _short(14, 2, 16), _long(300)]),
		_blocks([_fixed(80, 10), _short(30, 1, 12), _long(300)]),
	]
	var views: Array[Array] = UPRIGHT_VIEWS.duplicate()
	views.push_back([270, 436])
	for bv: Variant in cards:
		var blocks: Array[StoryCardLayout.CardBlock] = bv
		for v: Array in views:
			var w: float = v[0]
			var h: float = v[1]
			var at: String = "%sx%s" % [w, h]
			var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_upright_card(blocks, w, h)
			check_eq(plan.pages.size(), 1, at + ": one page")
			_expect_upright(blocks, plan, w, h, at)
			# StoryCardScene's layout before pages: the blocks and gaps centred on 45% of the height,
			# 16 px down at the least, each text centred across the width.
			var heights: Array[float] = []
			for b: StoryCardLayout.CardBlock in blocks:
				heights.push_back(b.height.call(w - 20, false))
			var total: float = 0.0
			for k: int in blocks.size():
				total = total + heights[k] + blocks[k].gap
			var y: float = JsMath.max(16, JsMath.round(h * 0.45 - total / 2))
			var page: Array[StoryCardLayout.CardPiece] = _page(plan, 0)
			for k: int in page.size():
				var p: StoryCardLayout.CardPiece = page[k]
				check_eq(p.block, k, at + ": in order")
				check(p.lines == null, at + ": whole")
				check_bits(JsMath.round(p.x + p.width / 2), JsMath.round(w / 2), at + ": centred")
				check_bits(p.y, y, "%s: block %d's top" % [at, k])
				y += heights[k] + blocks[k].gap
			check_bits(plan.tap_y, h - 24, at + ": TAP")


## A long text of `n` lines whatever its width (8 px high, 4 apart, as upright).
static func _n_lines(n: float, gap: float) -> StoryCardLayout.CardBlock:
	var height: Callable = func(_w: float, _left: bool) -> float: return n * 12 - 4
	var lines: Callable = func(_w: float) -> float: return n
	return StoryCardLayout.CardBlock.new(height, gap, Callable(), StoryCardLayout.LongText.new(lines, 8, 4))


## 40 + gap + 320 px from TOP (too tall to be centred).
static func _gap_card(gap: float) -> Array[StoryCardLayout.CardBlock]:
	return _blocks([_fixed(40, gap), _n_lines(27, 0)])


func test_goes_on_over_pages_exactly_when_its_one_page_would_end_under_tap_to_continue() -> void:
	# With a gap of 26 the text's last line ends at 402, TAP TO CONTINUE's top on a 430 px high view.
	var fits: StoryCardLayout.CardPlan = StoryCardLayout.plan_upright_card(_gap_card(26), 200, 430)
	check_eq(fits.pages.size(), 1, "one page")
	check_eq(_page_bottoms(_gap_card(26), fits), [430 - float(StoryCardLayout.UPRIGHT_CARD["BOTTOM"])] as Array[float],
		"it ends at TAP's top")
	_expect_upright(_gap_card(26), fits, 200, 430, "gap 26")
	# One pixel more: the text is cut between two lines, its last on the next page, from the top.
	var over: StoryCardLayout.CardPlan = StoryCardLayout.plan_upright_card(_gap_card(27), 200, 430)
	check_eq(over.pages.size(), 2, "two pages")
	_expect_upright(_gap_card(27), over, 200, 430, "gap 27")
	for pv: Variant in over.pages:
		check_bits((pv as Array[StoryCardLayout.CardPiece])[0].y, StoryCardLayout.UPRIGHT_CARD["TOP"], "from the top")
	var got: Array = []
	for pv: Variant in over.pages:
		var row: Array = []
		for p: StoryCardLayout.CardPiece in (pv as Array[StoryCardLayout.CardPiece]):
			row.push_back([p.block, p.lines.count if p.lines != null else null])
		got.push_back(row)
	check_eq(got, [[[0, null], [1, 26.0]], [[1, 1.0]]], "the cut")


func test_the_longest_scenes_cards_7_7_7_9_fit_on_one_page_on_every_phone_replayed_7_7_goes_on_over_pages_where_it_would_reach_the_prompt() -> void:
	# The TS's chapters (_chapters(): the longest cards are the TS's; SV-Bowl prompt 13 made every live entry card one
	# short cue, test_framing.gd).
	var ts: Array[CampaignTypes.ChapterDef] = _chapters()
	for id: String in ["7.7", "7.9"]:
		# const { chapter, index } = findSubLevel(id)!
		var chapter: CampaignTypes.ChapterDef = StoryChaptersFixture.chapter(ts, int(id.get_slice(".", 0)))
		var sub: CampaignTypes.SubLevelDef = StoryChaptersFixture.sub_level(ts, id)
		for replaying: bool in [false, true]:
			for v: Array in UPRIGHT_VIEWS:
				var w: float = v[0]
				var h: float = v[1]
				var at: String = "%s%s at %sx%s" % [id, " replayed" if replaying else "", w, h]
				var blocks: Array[StoryCardLayout.CardBlock] = _real_blocks(StoryCards.sub_level_card(chapter, sub, replaying))
				var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_upright_card(blocks, w, h)
				_expect_upright(blocks, plan, w, h, at)
				# Replayed (the REPLAY note under it), 7.7 reached the prompt on the 16:9 phone and at 200 x 430.
				var over: bool = replaying and id == "7.7" and (h == 384 or w == 200)
				check_eq(plan.pages.size(), 2 if over else 1, at)


func test_both_endings_at_the_extremes_of_grace_and_standing_end_above_tap_to_continue_on_a_short_phone_over_pages() -> void:
	var counts: Dictionary = {}
	for oath: String in ["enforced", "silent"]:
		for grace: float in [0.0, 100.0]:
			for standing: float in [0.0, 100.0]:
				var s: Dictionary = CampaignRules.new_campaign()
				(s["flags"] as Dictionary)["oath"] = oath
				(s["meters"] as Dictionary)["grace"] = grace
				(s["meters"] as Dictionary)["standing"] = standing
				(s["meters"] as Dictionary)["supervillained"] = 99.0
				# The TS's copy (the pages below are the TS's; the live copy's: test_framing.gd).
				var lines: Array = StoryCards.ending_card(s, StoryChaptersFixture.TS_ENDING_BODY, StoryChaptersFixture.TS_NOTES)
				check_eq((lines[0] as Dictionary)["text"], "THE KNIGHT" if oath == "enforced" else "THE WITNESS", oath)
				for v: Array in [[216, 384], [200, 430]]:
					var w: float = v[0]
					var h: float = v[1]
					var blocks: Array[StoryCardLayout.CardBlock] = _real_blocks(lines)
					var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_upright_card(blocks, w, h)
					var key: String = "%s G%d S%d %dx%d" % [(lines[0] as Dictionary)["text"], grace, standing, w, h]
					_expect_upright(blocks, plan, w, h, key)
					counts[key] = plan.pages.size()
	# THE KNIGHT ran under the prompt on both views at every extreme: it goes on over two pages.
	# THE WITNESS is shorter: with high Grace and low Standing it fits on one page.
	check_eq(counts, {
		"THE KNIGHT G0 S0 216x384": 2,
		"THE KNIGHT G0 S0 200x430": 2,
		"THE KNIGHT G0 S100 216x384": 2,
		"THE KNIGHT G0 S100 200x430": 2,
		"THE KNIGHT G100 S0 216x384": 2,
		"THE KNIGHT G100 S0 200x430": 2,
		"THE KNIGHT G100 S100 216x384": 2,
		"THE KNIGHT G100 S100 200x430": 2,
		"THE WITNESS G0 S0 216x384": 2,
		"THE WITNESS G0 S0 200x430": 2,
		"THE WITNESS G0 S100 216x384": 2,
		"THE WITNESS G0 S100 200x430": 2,
		"THE WITNESS G100 S0 216x384": 1,
		"THE WITNESS G100 S0 200x430": 1,
		"THE WITNESS G100 S100 216x384": 2,
		"THE WITNESS G100 S100 200x430": 2,
	}, "the pages of each ending")
	check_eq(counts.size(), 16, "16 cases")


# --- a card laid out again (a resize, the phone turned) ----------------------------------------------------------------

static func _rp(block: int, from: Variant = null, count: Variant = null) -> StoryCardLayout.CardPiece:
	return StoryCardLayout.CardPiece.new(block, 10, 16, 180, false,
		null if from == null else StoryCardLayout.LineRange.new(float(from), float(count)))


## `{ ...piece, key: value }` for the keys the tests change (width, left).
static func _with(p: StoryCardLayout.CardPiece, width: float, left: bool) -> StoryCardLayout.CardPiece:
	return StoryCardLayout.CardPiece.new(p.block, p.x, p.y, width, left, p.lines)


static func _rplan(pages: Array) -> StoryCardLayout.CardPlan:
	var out: Array = []
	for pv: Variant in pages:
		var row: Array[StoryCardLayout.CardPiece] = []
		for p: StoryCardLayout.CardPiece in (pv as Array):
			row.push_back(p)
		out.push_back(row)
	return StoryCardLayout.CardPlan.new(false, out, 100, 400)


func test_stays_on_its_page_while_the_card_is_cut_into_the_same_pages_a_resize_that_changes_nothing() -> void:
	var a: StoryCardLayout.CardPlan = _rplan([[_rp(0), _rp(1, 0, 20)], [_rp(1, 20, 6), _rp(2), _rp(3)]])
	var b: StoryCardLayout.CardPlan = _rplan([[_with(_rp(0), 200, false), _rp(1, 0, 20)], [_rp(1, 20, 6), _rp(2), _rp(3)]])
	check_eq(StoryCardLayout.page_after_replan(a, 1, b), 1)


func test_wrapped_at_another_width_a_window_made_wider_a_long_text_cut_at_the_same_lines_is_cut_otherwise() -> void:
	# 2.2's card at 208 and at 216 px: its text cut after line 19 both times, but page 2 of the
	# narrower one began "BAGNASKIZ HAS FOLLOWED", which the wider one ends page 1 with.
	var narrow: StoryCardLayout.CardPlan = _rplan([[_rp(0), _rp(1), _rp(2, 0, 19)], [_rp(2, 19, 2)]])
	var wide: StoryCardLayout.CardPlan = _rplan([[_rp(0), _rp(1), _with(_rp(2, 0, 19), 196, false)],
		[_with(_rp(2, 19, 2), 196, false)]])
	check_eq(StoryCardLayout.page_after_replan(narrow, 1, wide), 0)


func test_cut_otherwise_goes_back_to_the_page_holding_the_first_block_shown_nothing_unread_is_skipped() -> void:
	# On page 2, from line 20 of the long text; the new view cuts it at line 24, then later.
	var old: StoryCardLayout.CardPlan = _rplan([[_rp(0), _rp(1, 0, 20)], [_rp(1, 20, 6), _rp(2), _rp(3)]])
	check_eq(StoryCardLayout.page_after_replan(old, 1, _rplan([[_rp(0), _rp(1, 0, 24)], [_rp(1, 24, 2), _rp(2), _rp(3)]])),
		0, "cut later")
	# Page 2 began with the notes (block 2): the new plan holds them on its own page 2.
	var notes: StoryCardLayout.CardPlan = _rplan([[_rp(0), _rp(1)], [_rp(2), _rp(3), _rp(4)]])
	check_eq(StoryCardLayout.page_after_replan(notes, 1, _rplan([[_rp(0), _rp(1), _rp(2)], [_rp(3), _rp(4)]])), 0,
		"the notes on page 1")
	check_eq(StoryCardLayout.page_after_replan(notes, 1, _rplan([[_rp(0)], [_rp(1)], [_rp(2), _rp(3), _rp(4)]])), 2,
		"the notes on page 3")
	# From a sideways page: its left column (the heading, on every page) does not count.
	var left: StoryCardLayout.CardPiece = _with(_rp(0), 180, true)
	var p0: Array[StoryCardLayout.CardPiece] = [left, _rp(1), _rp(2)]
	var p1: Array[StoryCardLayout.CardPiece] = [left, _rp(3), _rp(4)]
	var side: StoryCardLayout.CardPlan = StoryCardLayout.CardPlan.new(true, [p0, p1], 300, 190)
	check_eq(StoryCardLayout.page_after_replan(side, 1, _rplan([[_rp(0), _rp(1), _rp(2)], [_rp(3), _rp(4)]])), 1,
		"the left column does not count")
	# On one page now, or a page from no plan: the first.
	check_eq(StoryCardLayout.page_after_replan(notes, 1, _rplan([[_rp(0), _rp(1), _rp(2), _rp(3), _rp(4)]])), 0,
		"one page now")
	check_eq(StoryCardLayout.page_after_replan(null, 3, notes), 0, "no plan before")


# --- The fixtures: the cards ---------------------------------------------------------------------------------------------

## The TS's chapters: Chapters.CHAPTERS (all eight since phase 14; until then StoryChaptersFixture's stood in for the
## levels not ported yet).
static func _chapters() -> Array[CampaignTypes.ChapterDef]:
	# The TS's chapters (the fixture story_chapters/chapters): the layouts below were recorded from the TS game on its texts.
	# Since SV-Bowl prompt 02 the live chapters' copy is edited on purpose (1.0's entry card is one line now), so the renderer
	# is held to the texts the goldens were recorded on, not to the live copy (test_summary keeps the two equal but for the
	# listed deliberate differences).
	return StoryChaptersFixture.chapters()


## The campaign state an ending card of the fixture is made from: newCampaign, its oath, its meters, its book.
static func _state_of(spec: Dictionary) -> Dictionary:
	var s: Dictionary = CampaignRules.new_campaign()
	if spec["oath"] != null:
		(s["flags"] as Dictionary)["oath"] = spec["oath"]
	var meters: Dictionary = spec["meters"]
	for k: String in meters:
		(s["meters"] as Dictionary)[k] = Fixtures.num(meters[k])
	# A damaged save: the meters it lacks.
	for k: String in spec["drop"]:
		(s["meters"] as Dictionary).erase(k)
	var book: Dictionary = s["book"]
	book["values"] = (spec["values"] as Array).duplicate()
	book["marvels"] = (spec["marvels"] as Array).duplicate()
	return s


## A card of the fixture's list built by StoryCards: [kind, args] as the dump names them.
static func _card_lines(chapters: Array[CampaignTypes.ChapterDef], kind: String, args: Array) -> Array:
	match kind:
		"notice":
			return StoryCards.notice_card(str(args[0]))
		"level":
			return StoryCards.level_card(StoryChaptersFixture.chapter(chapters, int(args[0])))
		"professor":
			return StoryCards.professor_card(StoryChaptersFixture.chapter(chapters, int(args[0])))
		"professor-after":
			# The TS's `{ ...ch, professor: { ...ch.professor, after } }` (professor_card reads only `professor`).
			var source: CampaignTypes.ChapterDef = StoryChaptersFixture.chapter(chapters, int(args[0]))
			var copy: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
			copy.number = source.number
			copy.title = source.title
			copy.professor = source.professor.duplicate()
			copy.professor["after"] = args[1]
			return StoryCards.professor_card(copy)
		"sub":
			var id: String = args[0]
			var ch: CampaignTypes.ChapterDef = StoryChaptersFixture.chapter(chapters, int(id.get_slice(".", 0)))
			for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
				if sub.id == id:
					return StoryCards.sub_level_card(ch, sub, bool(args[1]))
		"ending":
			# The TS's copy (SV-Bowl prompt 13 rewrote the live one on purpose: test_framing.gd).
			return StoryCards.ending_card(_state_of(args[0]), StoryChaptersFixture.TS_ENDING_BODY,
				StoryChaptersFixture.TS_NOTES)
	push_error("test_story_card_layout: a card of kind %s" % kind)
	return []


## Every card of the fixture `lines`, built in Godot: {name: lines}.
static func _built() -> Dictionary:
	var chapters: Array[CampaignTypes.ChapterDef] = _chapters()
	var out: Dictionary = {}
	for c: Array in (Fixtures.load("story_cards/lines") as Dictionary)["cards"]:
		# A synthetic card (kind "raw") is the fixture's own lines.
		out[str(c[0])] = c[3] if str(c[1]) == "raw" else _card_lines(chapters, str(c[1]), c[2])
	return out


## A CardLine against the dump's: its keys in order, each value exactly (a text's spans one by one).
func _check_line(got: Dictionary, want: Dictionary, at: String) -> void:
	check_eq(got.keys(), want.keys(), at + ": keys")
	for k: Variant in want:
		if not got.has(k):
			continue
		var g: Variant = got[k]
		var w: Variant = want[k]
		if w is float:
			check(g is float, "%s: %s a number" % [at, k])
			if g is float:
				check_bits(g, w, "%s: %s" % [at, k])
		elif w is Array:
			check(g is Array, "%s: %s spans" % [at, k])
			if not g is Array:
				continue
			var gs: Array = g
			var ws: Array = w
			check_eq(gs.size(), ws.size(), "%s: %s span count" % [at, k])
			for j: int in mini(gs.size(), ws.size()):
				var gsp: Dictionary = gs[j]
				var wsp: Dictionary = ws[j]
				check_eq(gsp.keys(), wsp.keys(), "%s: span %d keys" % [at, j])
				check_eq(str(gsp.get("text")), str(wsp.get("text")), "%s: span %d text" % [at, j])
				check_eq(gsp.get("color"), wsp.get("color"), "%s: span %d colour" % [at, j])
		else:
			check(typeof(g) == typeof(w) and g == w, "%s: %s is %s, got %s" % [at, k, w, g])


func test_fixture_every_card_says_what_the_ts_cards_say() -> void:
	var f: Dictionary = Fixtures.load("story_cards/lines")
	var font: PixelFont = PixelFont.pixel_font()
	check_bits(font.advance, f["font"][0], "the font's advance")
	check_bits(font.cell_h, f["font"][1], "the font's line")
	check_bits(Textures.textures.get_tex(Manifest.sprite_name("professorFace")).height() * 2, f["font"][2],
		"the Professor's picture at 2x")
	var built: Dictionary = _built()
	var cards: Array = f["cards"]
	check(cards.size() >= 120, "%d cards" % cards.size())
	for c: Array in cards:
		var name: String = c[0]
		var got: Array = built[name]
		var want: Array = c[3]
		check_eq(got.size(), want.size(), name + ": lines")
		for k: int in mini(got.size(), want.size()):
			_check_line(got[k], want[k], "%s line %d" % [name, k])


## The groups of `measure/` and `plans/`.
const GROUPS: Array[String] = ["notices", "level1", "level2", "level3", "level4", "level5", "level6", "level7", "level8",
	"endings", "synthetic"]


func _check_long(b: StoryCardLayout.CardBlock, want: Variant, widths: Array, at: String) -> void:
	check_eq(b.long == null, want == null, at + ": long")
	if b.long == null or want == null:
		return
	check_bits(b.long.line_h, want[0], at + ": line height")
	check_bits(b.long.line_gap, want[1], at + ": line gap")
	for j: int in widths.size():
		check_bits(b.long.lines.call(widths[j]), want[2][j], "%s: lines at %s" % [at, widths[j]])


func test_fixture_the_blocks_measured_upright_and_sideways_as_the_ts_measures_them() -> void:
	var built: Dictionary = _built()
	var font: PixelFont = PixelFont.pixel_font()
	var face_h: float = Textures.textures.get_tex(Manifest.sprite_name("professorFace")).height() * 2
	var n: int = 0
	for g: String in GROUPS:
		var f: Dictionary = Fixtures.load("story_cards/measure/" + g)
		var widths: Array = f["widths"]
		var caps: Array = f["caps"]
		for c: Array in f["cards"]:
			var name: String = c[0]
			var lines: Array = built[name]
			var want: Dictionary = c[1]
			var up: Array[StoryCardLayout.CardBlock] = StoryCardScene.upright_blocks(lines, font.advance, font.cell_h, face_h)
			var side: Array[StoryCardLayout.CardBlock] = StoryCardScene.sideways_blocks(lines, font.advance, font.cell_h, face_h)
			check_eq(up.size(), (want["up"] as Array).size(), name + ": upright blocks")
			check_eq(side.size(), (want["side"] as Array).size(), name + ": sideways blocks")
			for k: int in mini(up.size(), (want["up"] as Array).size()):
				var wu: Array = want["up"][k]
				var at: String = "%s block %d upright" % [name, k]
				check_bits(up[k].gap, wu[0], at + ": gap")
				for j: int in widths.size():
					check_bits(up[k].height.call(widths[j], false), wu[1][j], "%s: height at %s" % [at, widths[j]])
				_check_long(up[k], wu[2], widths, at)
				check(up[k].left_wish.is_null(), at + ": no left wish")
			for k: int in mini(side.size(), (want["side"] as Array).size()):
				var ws: Array = want["side"][k]
				var at: String = "%s block %d sideways" % [name, k]
				check_bits(side[k].gap, ws[0], at + ": gap")
				for j: int in widths.size():
					check_bits(side[k].height.call(widths[j], true), ws[1][j], "%s: left height at %s" % [at, widths[j]])
					check_bits(side[k].height.call(widths[j], false), ws[2][j], "%s: height at %s" % [at, widths[j]])
				_check_long(side[k], ws[3], widths, at)
				check_eq(side[k].left_wish.is_null(), ws[4] == null, at + ": a left wish")
				if not side[k].left_wish.is_null() and ws[4] != null:
					for j: int in caps.size():
						check_bits(side[k].left_wish.call(caps[j]), ws[4][j], "%s: left wish at %s" % [at, caps[j]])
			n += 1
	check(n >= 30, "%d cards measured" % n)


## A plan against the dump's [side, tapX, tapY, pages].
func _check_plan(got: StoryCardLayout.CardPlan, want: Array, at: String) -> void:
	check_eq(1 if got.side else 0, int(want[0]), at + ": side")
	check_bits(got.tap_x, want[1], at + ": TAP x")
	check_bits(got.tap_y, want[2], at + ": TAP y")
	var pages: Array = want[3]
	check_eq(got.pages.size(), pages.size(), at + ": pages")
	for k: int in mini(got.pages.size(), pages.size()):
		var gp: Array = got.pages[k]
		var wp: Array = pages[k]
		check_eq(gp.size(), wp.size(), "%s: page %d pieces" % [at, k])
		for j: int in mini(gp.size(), wp.size()):
			var p: StoryCardLayout.CardPiece = gp[j]
			var w: Array = wp[j]
			var ph: String = "%s: page %d piece %d" % [at, k, j]
			check_eq(p.block, int(w[0]), ph + " block")
			check_bits(p.x, w[1], ph + " x")
			check_bits(p.y, w[2], ph + " y")
			check_bits(p.width, w[3], ph + " width")
			check_eq(1 if p.left else 0, int(w[4]), ph + " left")
			check_eq(p.lines == null, w[5] == null, ph + " lines")
			if p.lines != null and w[5] != null:
				check_bits(p.lines.from, w[5], ph + " from")
				check_bits(p.lines.count, w[6], ph + " count")


## The plan the scene makes in a `w` x `h` view (sideways when wider than tall).
static func _scene_plan(lines: Array, w: float, h: float) -> StoryCardLayout.CardPlan:
	var font: PixelFont = PixelFont.pixel_font()
	var face_h: float = Textures.textures.get_tex(Manifest.sprite_name("professorFace")).height() * 2
	if Display.is_landscape(w, h):
		return StoryCardLayout.plan_sideways_card(StoryCardScene.sideways_blocks(lines, font.advance, font.cell_h, face_h), w, h)
	return StoryCardLayout.plan_upright_card(StoryCardScene.upright_blocks(lines, font.advance, font.cell_h, face_h), w, h)


func test_fixture_every_card_planned_over_views_upright_and_sideways_as_the_ts_plans_it() -> void:
	var built: Dictionary = _built()
	var font: PixelFont = PixelFont.pixel_font()
	var face_h: float = Textures.textures.get_tex(Manifest.sprite_name("professorFace")).height() * 2
	var n: int = 0
	var full_n: int = 0
	var pages_seen: Dictionary = {}
	for g: String in GROUPS:
		var f: Dictionary = Fixtures.load("story_cards/plans/" + g)
		var replan: Array = f["replan"]
		for c: Array in f["cards"]:
			var name: String = c[0]
			var lines: Array = built[name]
			var want: Dictionary = c[1]
			var full: bool = want["full"]
			var ups: Array = f["up"] if full else f["upFew"]
			var sides: Array = f["side"] if full else f["sideFew"]
			var up: Array[StoryCardLayout.CardBlock] = StoryCardScene.upright_blocks(lines, font.advance, font.cell_h, face_h)
			var side: Array[StoryCardLayout.CardBlock] = StoryCardScene.sideways_blocks(lines, font.advance, font.cell_h, face_h)
			check_eq((want["up"] as Array).size(), ups.size(), name + ": upright views")
			check_eq((want["side"] as Array).size(), sides.size(), name + ": sideways views")
			for k: int in mini(ups.size(), (want["up"] as Array).size()):
				var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_upright_card(up, ups[k][0], ups[k][1])
				_check_plan(plan, want["up"][k], "%s upright at %sx%s" % [name, ups[k][0], ups[k][1]])
				pages_seen[plan.pages.size()] = true
			for k: int in mini(sides.size(), (want["side"] as Array).size()):
				var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_sideways_card(side, sides[k][0], sides[k][1])
				_check_plan(plan, want["side"][k], "%s sideways at %sx%s" % [name, sides[k][0], sides[k][1]])
				pages_seen[plan.pages.size() + 100 * (1 if plan.side else 0)] = true
			check_eq(want["replan"] == null, not full, name + ": replanned when full")
			if full and want["replan"] != null:
				full_n += 1
				var plans: Array[StoryCardLayout.CardPlan] = []
				for v: Array in replan:
					plans.push_back(_scene_plan(lines, v[0], v[1]))
				for k: int in range(1, plans.size()):
					var got: Array = []
					for page: int in range(-1, plans[k - 1].pages.size() + 1):
						got.push_back(float(StoryCardLayout.page_after_replan(plans[k - 1], page, plans[k])))
					check_eq(got, want["replan"][k - 1], "%s replanned from %s to %s" % [name, replan[k - 1], replan[k]])
			n += 1
	check(n >= 120, "%d cards planned" % n)
	check(full_n >= 40, "%d cards over every view" % full_n)
	# The fixture reaches one page and two, upright, stacked and side by side.
	for key: int in [1, 2, 101, 102]:
		check(pages_seen.has(key), "a plan of %d page(s)%s" % [key % 100, " side by side" if key >= 100 else ""])


# --- The fixtures: pure cases --------------------------------------------------------------------------------------------

## A block of the dump's specs: ['short', n, scale, gap, want | null], ['greedy', n, scale, gap, want] (a leftWish of
## `want` whatever the cap), ['long', n, gap], ['fixed', h, gap], ['lines', n, gap, lineH, lineGap].
static func _block_of(spec: Array) -> StoryCardLayout.CardBlock:
	match str(spec[0]):
		"short":
			var b: StoryCardLayout.CardBlock = _short(spec[1], spec[2], spec[3])
			if spec[4] == null:
				return b
			var want: float = spec[4]
			var wish: Callable = func(cap: float) -> float: return JsMath.min(cap, want)
			return _with_wish(b, wish)
		"greedy":
			var greedy: float = spec[4]
			var asks: Callable = func(_cap: float) -> float: return greedy
			return _with_wish(_short(spec[1], spec[2], spec[3]), asks)
		"long":
			return _long(spec[1], spec[2])
		"fixed":
			return _fixed(spec[1], spec[2])
		"lines":
			var n: float = spec[1]
			var line_h: float = spec[3]
			var line_gap: float = spec[4]
			var height: Callable = func(_w: float, _left: bool) -> float: return n * (line_h + line_gap) - line_gap
			var lines: Callable = func(_w: float) -> float: return n
			return StoryCardLayout.CardBlock.new(height, spec[2], Callable(), StoryCardLayout.LongText.new(lines, line_h, line_gap))
	push_error("test_story_card_layout: a block spec %s" % spec[0])
	return null


static func _specs(list: Array) -> Array[StoryCardLayout.CardBlock]:
	var out: Array[StoryCardLayout.CardBlock] = []
	for s: Array in list:
		out.push_back(_block_of(s))
	return out


## A plan of the dump's [side, tapX, tapY, pages] (null: null).
static func _plan_of(v: Variant) -> StoryCardLayout.CardPlan:
	if v == null:
		return null
	var pages: Array = []
	for pv: Array in v[3]:
		var row: Array[StoryCardLayout.CardPiece] = []
		for w: Array in pv:
			row.push_back(StoryCardLayout.CardPiece.new(int(w[0]), w[1], w[2], w[3], int(w[4]) == 1,
				null if w[5] == null else StoryCardLayout.LineRange.new(w[5], w[6])))
		pages.push_back(row)
	return StoryCardLayout.CardPlan.new(int(v[0]) == 1, pages, v[1], v[2])


func test_fixture_paginate_over_synthetic_blocks_as_the_ts() -> void:
	var cases: Array = (Fixtures.load("story_cards/pure") as Dictionary)["paginate"]
	check(cases.size() >= 200, "%d cases" % cases.size())
	for i: int in cases.size():
		var c: Array = cases[i]
		var at: String = "paginate case %d" % i
		var pages: Array[StoryCardLayout.Page] = StoryCardLayout.paginate(_specs(c[0]), _ints(c[1]), c[2], c[3])
		var want: Array = c[4]
		check_eq(pages.size(), want.size(), at + ": pages")
		for k: int in mini(pages.size(), want.size()):
			var wp: Array = want[k]
			check_bits(pages[k].height, wp[1], "%s page %d: height" % [at, k])
			check_eq(pages[k].items.size(), (wp[0] as Array).size(), "%s page %d: items" % [at, k])
			for j: int in mini(pages[k].items.size(), (wp[0] as Array).size()):
				var it: StoryCardLayout.Placed = pages[k].items[j]
				var w: Array = wp[0][j]
				var ih: String = "%s page %d item %d" % [at, k, j]
				check_eq(it.block, int(w[0]), ih + " block")
				check_bits(it.y, w[1], ih + " y")
				check_bits(it.h, w[2], ih + " h")
				check_eq(it.lines == null, w[3] == null, ih + " lines")
				if it.lines != null and w[3] != null:
					check_bits(it.lines.from, w[3], ih + " from")
					check_bits(it.lines.count, w[4], ih + " count")


func test_fixture_plans_over_synthetic_blocks_and_odd_views_as_the_ts() -> void:
	var cases: Array = (Fixtures.load("story_cards/pure") as Dictionary)["plans"]
	check(cases.size() >= 300, "%d cases" % cases.size())
	for i: int in cases.size():
		var c: Array = cases[i]
		var blocks: Array[StoryCardLayout.CardBlock] = _specs(c[0])
		var at: String = "plan case %d at %sx%s" % [i, c[1], c[2]]
		_check_plan(StoryCardLayout.plan_upright_card(blocks, c[1], c[2]), c[3], at + " upright")
		_check_plan(StoryCardLayout.plan_sideways_card(blocks, c[1], c[2]), c[4], at + " sideways")


func test_fixture_left_wish_of_as_the_ts() -> void:
	var cases: Array = (Fixtures.load("story_cards/pure") as Dictionary)["wish"]
	check(cases.size() >= 200, "%d cases" % cases.size())
	for c: Array in cases:
		var one: float = c[2]
		var max_scale: float = c[3]
		var lens: Array = c[4]
		var scale_at: Callable = func(width: float) -> float: return 2.0 if max_scale >= 2 and one * 16 <= width else 1.0
		var whole: Callable = func(width: float, s: float) -> bool:
			for g: float in lens:
				if not g * 8 * s <= width:
					return false
			return true
		check_bits(StoryCardLayout.left_wish_of(c[0], c[1], scale_at, whole), c[5], "cap %s heading %s one %s max %s %s" % [
			c[0], c[1], one, max_scale, lens])


func test_fixture_page_after_replan_over_synthetic_plans_as_the_ts() -> void:
	var cases: Array = (Fixtures.load("story_cards/pure") as Dictionary)["replan"]
	check(cases.size() >= 300, "%d cases" % cases.size())
	var results: Dictionary = {}
	for i: int in cases.size():
		var c: Array = cases[i]
		var got: int = StoryCardLayout.page_after_replan(_plan_of(c[0]), int(c[1]), _plan_of(c[2]))
		check_eq(got, int(c[3]), "replan case %d (page %d)" % [i, int(c[1])])
		results[got] = true
	check(results.size() >= 3, "the cases give several pages: %s" % [results.keys()])


# --- The fixtures: the scene ---------------------------------------------------------------------------------------------

## The AudioEngine with its `play` calls written down (the dump records the scene's `game.audio.play`).
class SoundLog extends AudioEngine:
	var played: Array[String] = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append(sound_name)
		return super.play(sound_name, opts)


func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	return Game.new()


func _end(game: Game) -> void:
	game.free()
	Game.window_override = Vector2i.ZERO
	_wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
		DirAccess.remove_absolute(path.path_join(d))


## A node's coordinate (float32) against the TS's double.
func _pos(got: float, want: Variant, what: String) -> void:
	check_bits(got, JsMath.fround(Fixtures.num(want)), what)


## A child of the card: ['text', content, style, x, y, pivot x, pivot y, textWidth, textHeight, visible] or ['sprite',
## x, y, scale x, scale y, anchor x, anchor y, texture width, height, visible].
func _check_node(n: Node2D, want: Array, contents: Array, at: String) -> void:
	if str(want[0]) == "text":
		check(n is PixelText, at + ": a text")
		if not n is PixelText:
			return
		var t: PixelText = n
		var spans: Array = contents[int(want[1])]
		check_eq(t.content.size(), spans.size(), at + ": spans")
		for k: int in mini(t.content.size(), spans.size()):
			var sp: Dictionary = t.content[k]
			check_eq(str(sp["text"]), spans[k][0], "%s: span %d text" % [at, k])
			check_eq(sp.get("color"), spans[k][1], "%s: span %d colour" % [at, k])
		var st: Dictionary = t.style
		var ws: Array = want[2]
		check_eq(st["color"], ws[0], at + ": colour")
		check_bits(float(st["scale"]), ws[1], at + ": scale")
		check_eq(st["align"], ws[2], at + ": align")
		check_bits(float(st["max_width"]), ws[3], at + ": max width")
		check_bits(float(st["line_gap"]), ws[4], at + ": line gap")
		check_eq(st["justify_last"], ws[5], at + ": justify last")
		check_eq(st["outline"], ws[6], at + ": outline")
		check_eq(st["shadow"], ws[7], at + ": shadow")
		check_eq(st["glow"], ws[8], at + ": glow")
		check_bits(float(st["glow_alpha"]), ws[9], at + ": glow alpha")
		_pos(t.position.x, want[3], at + ": x")
		_pos(t.position.y, want[4], at + ": y")
		check_bits(t.pivot_x, want[5], at + ": pivot x")
		check_bits(t.pivot_y, want[6], at + ": pivot y")
		check_bits(t.text_width, want[7], at + ": text width")
		check_bits(t.text_height, want[8], at + ": text height")
		check_eq(t.visible, want[9], at + ": visible")
		return
	check(n is Sprite2D and not n is PixelText, at + ": a sprite")
	if not n is Sprite2D:
		return
	var s: Sprite2D = n
	_pos(s.position.x, want[1], at + ": x")
	_pos(s.position.y, want[2], at + ": y")
	_pos(s.scale.x, want[3], at + ": scale x")
	_pos(s.scale.y, want[4], at + ": scale y")
	var tw: float = want[7]
	var th: float = want[8]
	check_bits(float(s.texture.get_width()), tw, at + ": texture width")
	check_bits(float(s.texture.get_height()), th, at + ": texture height")
	check(not s.centered, at + ": placed by its offset")
	# PIXI draws the texture from minus the anchor (0 - 0 is +0: a node keeps the +0 set).
	_pos(s.offset.x, 0.0 - Fixtures.num(want[5]) * tw, at + ": anchor x")
	_pos(s.offset.y, 0.0 - Fixtures.num(want[6]) * th, at + ": anchor y")
	check_eq(s.visible, want[9], at + ": visible")


## The card's background against the dump's fills.
func _check_bg(g: SvGraphics, want: Array, at: String) -> void:
	check_eq(g.instructions.size(), want.size(), at + ": instructions")
	for k: int in mini(g.instructions.size(), want.size()):
		var ins: SvGraphics.Instruction = g.instructions[k]
		var w: Array = want[k]
		check(ins is SvGraphics.Fill and str(w[0]) == "fill", at + ": a fill")
		check_bits(ins.color, w[1], at + ": colour")
		check_bits(ins.alpha, w[2], at + ": alpha")
		var shapes: Array = w[4]
		check_eq(ins.shapes.size(), shapes.size(), at + ": shapes")
		for j: int in mini(ins.shapes.size(), shapes.size()):
			var rs: SvGraphics.RectShape = ins.shapes[j] as SvGraphics.RectShape
			check(rs != null and str(shapes[j][0]) == "rect", at + ": a rect")
			if rs != null:
				var got: Array[float] = [rs.x, rs.y, rs.w, rs.h]
				for i: int in 4:
					check_bits(got[i], shapes[j][i + 1], "%s: rect [%d]" % [at, i])


## Frees what a scene's pages queued (the test runner never flushes the queue) and the scene's root.
static func _free_scene(scene: StoryCardScene, seen: Array) -> void:
	for n: Variant in seen:
		if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
			(n as Node).free()
	scene.root.free()


## The made-up card's line whose word (14 letters at 2x) ran off the sides upright in the TS; set close or smaller now, on purpose (DECISIONS.md,
## "Constantinople whole on the card"). What it says, where it stands and whether it shows are the TS's still.
const SET_CLOSE: Dictionary = {"synthetic 1": [5]}


func _check_set_close(n: Node2D, want: Array, at: String, w: float) -> void:
	var t: PixelText = n as PixelText
	_pos(t.position.x, want[3], at + ": x")
	_pos(t.position.y, want[4], at + ": y")
	check_eq(t.visible, want[9], at + ": visible")
	if t.visible:
		check(t.text_width <= w - 4.0, "%s: whole on the view (%.0f of %.0f px)" % [at, t.text_width, w])


func test_fixture_the_scene_draws_turns_its_pages_and_finishes_as_the_ts() -> void:
	var f: Dictionary = Fixtures.load("story_cards/scene")
	var contents: Array = f["contents"]
	var gfx: Array = f["gfx"]
	var built: Dictionary = _built()
	var game: Game = _begin()
	var audio_was: AudioEngine = game.audio
	var runs: Array = f["runs"]
	check_eq(runs.size(), 9, "nine runs")
	var fulls: int = 0
	for run: Array in runs:
		var name: String = run[0]
		var sounds: SoundLog = SoundLog.new(game.settings)
		game.audio = sounds
		game.input.clear_pending()
		var done: Array[int] = [0]
		var on_done: Callable = func() -> void: done[0] += 1
		var scene: StoryCardScene = StoryCardScene.new(game, int(run[1]), built[name], on_done)
		var seen: Array = []
		var ops: Array = run[2]
		var states: Array = run[3]
		check_eq(ops.size(), states.size(), name + ": a state per op")
		for k: int in mini(ops.size(), states.size()):
			var op: Array = ops[k]
			if str(op[0]) == "resize":
				scene.resize(op[1], op[2])
			else:
				for _t: int in int(op[2]):
					game.input.push_tap(100, 100)
				if op[3]:
					game.input.trigger("confirm")
				scene.update(op[1])
			for c: Node in scene.page_root.get_children():
				seen.push_back(c)
			var at: String = "%s op %d %s" % [name, k, op]
			var light: Array = states[k][0]
			check_eq(scene.tap.visible, light[0], at + ": TAP visible")
			check_eq(scene.page, int(light[1]), at + ": page")
			check_eq(done[0], int(light[2]), at + ": done")
			check_eq(sounds.played.size(), int(light[3]), at + ": sounds")
			check_eq(scene.page_root.get_child_count(), int(light[4]), at + ": page texts")
			var full: Variant = states[k][1]
			if full == null:
				continue
			fulls += 1
			_check_bg(scene.bg, gfx[int(full[0])], at + ": background")
			var items: Array = full[1]
			check_eq(scene.items.size(), items.size(), at + ": items")
			for j: int in mini(scene.items.size(), items.size()):
				if (SET_CLOSE.get(name, []) as Array).has(j):
					_check_set_close(scene.items[j].t, items[j][0], "%s: item %d" % [at, j], scene.view_w)
				else:
					_check_node(scene.items[j].t, items[j][0], contents, "%s: item %d" % [at, j])
				check_bits(scene.items[j].gap, items[j][1], "%s: item %d gap" % [at, j])
			var page: Array = full[2]
			var children: Array[Node] = scene.page_root.get_children()
			check_eq(children.size(), page.size(), at + ": page children")
			for j: int in mini(children.size(), page.size()):
				_check_node(children[j] as Node2D, page[j], contents, "%s: page child %d" % [at, j])
			_check_node(scene.tap, full[3], contents, at + ": TAP")
			check_eq(scene.sideways, full[4], at + ": sideways")
			check_eq(scene.plan == null, full[5] == null, at + ": a plan")
			if scene.plan != null and full[5] != null:
				_check_plan(scene.plan, full[5], at + ": the plan")
			check_bits(scene.time, full[6], at + ": time")
			# The root's children: the background, the card's own blocks, the page, TAP.
			var kids: Array[Node] = scene.root.get_children()
			check_eq(kids.size(), scene.items.size() + 3, at + ": the root's children")
			if kids.size() == scene.items.size() + 3:
				check(kids[0] == scene.bg and kids[kids.size() - 2] == scene.page_root and kids[kids.size() - 1] == scene.tap,
					at + ": in the TS's order")
		var played: Array = []
		played.assign(sounds.played)
		check_eq(played, run[4], name + ": the sounds")
		game.audio = audio_was
		sounds.free()
		_free_scene(scene, seen)
	check(fulls >= 50, "%d full states" % fulls)
	game.input.clear_pending()
	_end(game)


# ------------------------------------------------------------------ a word too wide for the view

## Every card the story shows.
func _story_cards() -> Array:
	var out: Array = [["the notice", StoryCards.notice_card("dream-rewritten")], ["the level 1 notice", StoryCards.notice_card("level1")]]
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		out.append(["level %s" % ch.number, StoryCards.level_card(ch)])
		out.append(["the Professor after level %s" % ch.number, StoryCards.professor_card(ch)])
		for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
			for with_chapter: bool in [false, true]:
				out.append([sub.id, StoryCards.sub_level_card(ch, sub, not with_chapter, with_chapter)])
	for oath: bool in [true, false]:
		var st: Dictionary = CampaignRules.new_campaign()
		st["flags"]["oath"] = oath
		out.append(["the ending", StoryCards.ending_card(st)])
	return out


func test_no_word_of_any_card_runs_off_an_upright_view_and_only_a_word_that_would_is_set_close() -> void:
	var font: PixelFont = PixelFont.pixel_font()
	var close: Dictionary = {}
	for c: Array in _story_cards():
		for lv: Variant in c[1]:
			var l: Dictionary = lv
			if StoryCardScene._portrait(l):
				continue
			var own: float = StoryCardScene._or(l, "scale", 1.0)
			for w: int in range(int(Config.DISPLAY.MIN_WIDTH), int(Config.DISPLAY.MAX_WIDTH) + 1):
				var size: Dictionary = StoryCardScene._upright_size(l, w, font.advance)
				var ran_off: bool = false
				for word: String in StoryCardScene._split(StoryCardScene._joined(StoryCardScene._spans_of(l["text"])), StoryCardScene._BLANKS):
					var glyphs: Array[PixelText.Glyph] = []
					for ch: String in word:
						glyphs.push_back(PixelText.Glyph.new(ch, ""))
					var wide: float = word.length() * font.advance * float(size["scale"])
					if size["snug"] and word != "":
						wide = PixelText.snug_xs(glyphs, size["scale"])[-1]
					ran_off = ran_off or word.length() * font.advance * own > w - 4
					if wide > w - 4:
						check(false, "%s: %s is %.0f px wide on a view of %d" % [c[0], word, wide, w])
				if not ran_off and (size["snug"] or size["scale"] != own):
					check(false, "%s: %s changed for nothing on a view of %d" % [c[0], str(l["text"]), w])
				if ran_off:
					close[l["text"]] = true
	check_eq(close.keys(), ["Constantinople"], "the one title that needs it")


func _level_7(w: float, h: float, game: Game) -> StoryCardScene:
	var ch: CampaignTypes.ChapterDef = Chapters.CHAPTERS[6]
	var scene: StoryCardScene = StoryCardScene.new(game, 0x120818, StoryCards.sub_level_card(ch, ch.sub_levels[0], false, true), func() -> void: pass)
	scene.resize(w, h)
	return scene


## [the first and the last column of the view with a pixel of the title's own colour, the number of its separate shapes].
func _title_ink(t: PixelText) -> Array:
	var im: Image = t.baked
	var green: Color = Color(Config.C.green)
	var left: Dictionary = {}
	for y: int in im.get_height():
		for x: int in im.get_width():
			if im.get_pixel(x, y).is_equal_approx(green):
				left[Vector2i(x, y)] = true
	var lo: int = 9999
	var hi: int = -1
	var shapes: int = 0
	while not left.is_empty():
		shapes += 1
		var todo: Array = [left.keys()[0]]
		left.erase(todo[0])
		while not todo.is_empty():
			var q: Vector2i = todo.pop_back()
			lo = mini(lo, q.x)
			hi = maxi(hi, q.x)
			for dy: int in [-1, 0, 1]:
				for dx: int in [-1, 0, 1]:
					var n: Vector2i = q + Vector2i(dx, dy)
					if left.has(n):
						left.erase(n)
						todo.append(n)
	var at: float = t.position.x - t.pivot_x
	return [at + lo, at + hi, shapes]


func test_constantinople_is_whole_big_and_every_letter_apart_on_the_phones_there_are() -> void:
	var game: Game = _begin()
	# [the view's width, the title's scale, set close]
	for c: Array in [[240.0, 2.0, false], [234.0, 2.0, false], [225.0, 2.0, true], [216.0, 2.0, true], [210.0, 2.0, true], [205.0, 2.0, true], [200.0, 2.0, true], [197.0, 2.0, true], [196.0, 1.0, false], [192.0, 1.0, false]]:
		var w: float = c[0]
		var scene: StoryCardScene = _level_7(w, 468.0, game)
		var t: PixelText = scene.items[1].t
		check_eq([str((t.content[0] as Dictionary)["text"]), t.style["scale"], t.style["snug"], t.visible], ["Constantinople", c[1], c[2], true], "%.0f px" % w)
		check_eq([t.style["outline"] != null, t.style["shadow"] != null], [c[1] > 1.0, c[1] == 1.0], "%.0f px: dressed for its size" % w)
		var ink: Array = _title_ink(t)
		check(ink[0] >= 1.0 and ink[1] <= w - 2.0, "%.0f px: its ink from %.0f to %.0f" % [w, ink[0], ink[1]])
		check(absf(ink[0] - (w - 1.0 - ink[1])) <= 3.0, "%.0f px: in the middle (%.0f, %.0f)" % [w, ink[0], w - 1.0 - ink[1]])
		# Fourteen letters, the i's dot.
		check_eq(ink[2], 15, "%.0f px: no letter touches the next" % w)
		check_eq((scene.items[0].t as PixelText).style["snug"], false, "LEVEL 7 is as it was")
		_free_scene(scene, [])
	# The phone turned on its side and back.
	var turned: StoryCardScene = _level_7(216.0, 468.0, game)
	turned.resize(468.0, 216.0)
	turned.resize(205.0, 445.0)
	check_eq([(turned.items[1].t as PixelText).style["snug"], (turned.items[1].t as PixelText).visible], [true, true], "turned back")
	_free_scene(turned, [])
	# A card so long that it goes on over pages (none of the story's with this title does).
	var long: Array = StoryCards.level_card(Chapters.CHAPTERS[6])
	long.append({"text": "A STREET AND ANOTHER STREET. ".repeat(30), "color": Config.C.white})
	var paged: StoryCardScene = StoryCardScene.new(game, 0x120818, long, func() -> void: pass)
	paged.resize(205.0, 300.0)
	check(paged.plan != null and not paged.sideways, "over pages")
	var titles: Array = paged.page_root.get_children().filter(func(n: Node) -> bool: return n is PixelText and str(((n as PixelText).content[0] as Dictionary)["text"]) == "Constantinople")
	check_eq(titles.map(func(n: PixelText) -> Array: return [n.style["snug"], n.style["scale"], n.text_width]), [[true, 2.0, 193.0]], "set close there too")
	_free_scene(paged, paged.page_root.get_children())
	_end(game)
