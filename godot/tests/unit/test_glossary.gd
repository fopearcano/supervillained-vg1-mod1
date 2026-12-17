extends TestCase
## Port of tests/glossary.test.ts (every it(): the pages, their layout upright and sideways, the rings, turning pages,
## wrapText), and the GLOSSARY against the TS from the fixtures glossary/* (scripts/godot/dump/glossary.dump.ts, made in
## the harness's Chromium on the booted game: its pixel font): the entries as data, wrap_text and balanced_wrap over
## every text and many widths, section_start, the card's sizes and columns, ring_points (check_near: sin, cos, pow),
## ring_below, sideways_ring, ring_exponent, layout_page and layout_page_sideways of every page at the cards' inner
## widths with tallest_page(_sideways), fit_card and fit_card_sideways over a grid of views (each run of equal answers
## checked at both ends) and odd views; then the scene (GlossaryScene) built on a Game and resized through upright,
## sideways, clipped, odd and negative views, showing pages and drawing their rings (the dim, the card, the mask, the
## buttons and their rects, the counter, every text of the page, the ring's points and strokes), every page shown in
## three views, and scripted runs of keys, taps (the buttons' margins, the card's edges), Back, resizes and the ring's
## first stretch against the TS's clicks, closes, page turns and strokes.
## Exact (check_bits) for what + - * /, Math.round, floor, ceil, min and max make; check_near for what went through
## sin, cos or pow (the rings' points, a ring's stroke).

const SCRATCH: String = "user://test-storage/glossary/"
const DT: float = 1.0 / 60.0
## The card's text widths: the usual phone (216 wide), and the narrowest screens (192, 182).
const INNERS: Array[float] = [180.0, 166.0, 156.0]
## Phones and tablets held sideways (logical px, computeViewport with LANDSCAPE).
const SIDEWAYS_VIEWS: Array[Array] = [[430.0, 200.0], [457.0, 206.0], [480.0, 216.0], [523.0, 235.0], [341.0, 211.0],
	[337.0, 209.0], [320.0, 198.0]]



## The AudioEngine with its `play` calls written into a log (the dump's audio: "sound:<name>", nothing played).
class SoundLog extends AudioEngine:
	var log_to: Array

	func _init(s: Settings, p_log: Array) -> void:
		super(s)
		log_to = p_log

	func play(sound_name: String, _opts: Dictionary = {}) -> Voice:
		log_to.append("sound:" + sound_name)
		return null


var _sounds: SoundLog = null
var _audio_was: AudioEngine = null

# --- Helpers ---------------------------------------------------------------------------------------------------------

static func _max_y(pts: PackedFloat64Array, count: int = -1) -> float:
	var n: int = int(pts.size() / 2.0) if count < 0 else count
	var most: float = -INF
	for k: int in n:
		most = maxf(most, pts[2 * k + 1])
	return most


static func _min_y(pts: PackedFloat64Array, count: int = -1) -> float:
	var n: int = int(pts.size() / 2.0) if count < 0 else count
	var least: float = INF
	for k: int in n:
		least = minf(least, pts[2 * k + 1])
	return least


static func _max_x(pts: PackedFloat64Array) -> float:
	var most: float = -INF
	for k: int in int(pts.size() / 2.0):
		most = maxf(most, pts[2 * k])
	return most


static func _lines(s: String) -> PackedStringArray:
	return s.split("\n")


static func _ring_of(item: GlossaryEntries.Item) -> GlossaryEntries.RingItem:
	return item as GlossaryEntries.RingItem


static func _text_of(item: GlossaryEntries.Item) -> GlossaryEntries.TextItem:
	return item as GlossaryEntries.TextItem

# --- describe('glossary pages') ----------------------------------------------------------------------------------------

func test_opens_on_supervillain_then_the_crusade_then_the_37_entries_about_bullying() -> void:
	check_eq(GlossaryEntries.GLOSSARY_PAGES[0].entry.id, "supervillain")
	var crusade: Array[String] = []
	for e: GlossaryEntries.Entry in GlossaryEntries.GLOSSARY_SECTIONS[1].entries:
		crusade.append(e.id)
	check_eq(crusade, ["crusader", "knight", "journey"] as Array[String])
	var bullying: Array[int] = []
	for s: GlossaryEntries.Section in GlossaryEntries.GLOSSARY_SECTIONS:
		if s.title.begins_with("BULLYING"):
			bullying.append(s.entries.size())
	check_eq(bullying, [10, 4, 6, 5, 12] as Array[int])
	check_eq(GlossaryEntries.GLOSSARY_PAGES.size(), 41)
	var ids: Dictionary = {}
	for p: GlossaryEntries.Page in GlossaryEntries.GLOSSARY_PAGES:
		ids[p.entry.id] = true
	check_eq(ids.size(), 41)


func test_every_page_circles_exactly_one_sense_the_crusade_words_circle_the_values_they_carry() -> void:
	for p: GlossaryEntries.Page in GlossaryEntries.GLOSSARY_PAGES:
		var rings: int = 0
		for s: GlossaryEntries.Sense in p.entry.senses:
			rings += 1 if s.ring else 0
		check_eq(rings, 1, p.entry.id)
	for e: GlossaryEntries.Entry in GlossaryEntries.GLOSSARY_SECTIONS[1].entries:
		for s: GlossaryEntries.Sense in e.senses:
			if s.ring:
				check_eq(s.label, "VALUES,", e.id)
				break


func test_every_page_names_its_source_but_the_games_own_word() -> void:
	for p: GlossaryEntries.Page in GlossaryEntries.GLOSSARY_PAGES:
		if p.entry.id == "supervillain":
			continue
		check(p.section.source.contains("BARBERO") or p.section.source.contains("PELLAI"), p.entry.id)


## /^[\x20-\x7e\nˈːə]*$/
static func _allowed(t: String) -> bool:
	for k: int in t.length():
		var c: int = t.unicode_at(k)
		if not ((c >= 0x20 and c <= 0x7e) or c == 0x0a or c == 0x02c8 or c == 0x02d0 or c == 0x0259):
			return false
	return true


func test_uses_only_characters_the_pixel_font_has_in_upper_case() -> void:
	for p: GlossaryEntries.Page in GlossaryEntries.GLOSSARY_PAGES:
		var entry: GlossaryEntries.Entry = p.entry
		# The pronunciation (/.../) is the one lower-case line.
		var sub: String = entry.sub if entry.sub != "" and not entry.sub.begins_with("/") else ""
		var all: Array[String] = [p.section.title, p.section.source, entry.head, sub, entry.note]
		for s: GlossaryEntries.Sense in entry.senses:
			all.append(s.label)
			all.append(s.text)
		for t: String in all:
			check(_allowed(t), "%s: %s" % [entry.id, t])
			check_eq(t, t.to_upper(), entry.id)
		check(_allowed(entry.sub), entry.id)


func test_every_line_stays_inside_the_card_and_the_ring_inside_its_margins() -> void:
	for inner: float in INNERS:
		for k: int in GlossaryEntries.GLOSSARY_PAGES.size():
			var id: String = GlossaryEntries.GLOSSARY_PAGES[k].entry.id
			for item: GlossaryEntries.Item in GlossaryEntries.layout_page(k, inner).items:
				if item.kind == "text":
					var t: GlossaryEntries.TextItem = item
					check(t.x >= 0, id)
					check(t.x + t.w <= inner, "%s at %s" % [id, inner])
				elif item.kind == "ring":
					# The hand-drawn wobble grows the ring by up to 8.5% (glossary_scene.gd).
					var r: GlossaryEntries.RingItem = item
					check(r.cx - r.rx * 1.085 >= -10, id)
					check(r.cx + r.rx * 1.085 <= inner + 10, id)


func test_the_card_sized_for_the_tallest_page_fits_a_phone_in_its_normal_layout() -> void:
	for inner: float in INNERS:
		check(GlossaryEntries.card_height(GlossaryEntries.tallest_page(inner), false) <= 400 - 16, "at %s" % inner)
	# A phone (about 216 x 470) and a 400-px view.
	for h: float in [400.0, 470.0]:
		var fit: GlossaryEntries.CardFit = GlossaryEntries.fit_card(216, h)
		check(not fit.compact and not fit.clipped and fit.inner == 180, "216 x %s" % h)


func test_a_short_desktop_window_gets_the_compact_card_whole_with_its_buttons_on_the_screen() -> void:
	# Browser windows (CSS px, dpr 1): the view is at most 0.62 as wide as it is tall.
	for win: Array in [[1920, 940], [1366, 650], [1280, 720], [1440, 800], [1536, 730], [1280, 600], [1024, 600]]:
		var v: Display.SvViewport = Display.compute_viewport(win[0], win[1], 1)
		var fit: GlossaryEntries.CardFit = GlossaryEntries.fit_card(v.width, v.height)
		var at: String = "%sx%s -> %sx%s" % [win[0], win[1], v.width, v.height]
		check(fit.card_h <= v.height - 8, at)
		check(fit.cw <= v.width - 8, at)
		if v.height >= 300:
			check(not fit.clipped, at)


func test_a_tiny_view_cuts_the_text_never_the_buttons() -> void:
	var fit: GlossaryEntries.CardFit = GlossaryEntries.fit_card(186, 220)
	check(fit.clipped, "clipped")
	check(fit.card_h <= 220 - 8, "card height %s" % fit.card_h)


func test_compact_pages_lay_out_inside_the_card_too() -> void:
	for inner: float in [180.0, 166.0, 156.0, 166.0]:
		for k: int in GlossaryEntries.GLOSSARY_PAGES.size():
			for item: GlossaryEntries.Item in GlossaryEntries.layout_page(k, inner, true).items:
				if item.kind == "text":
					var t: GlossaryEntries.TextItem = item
					check(t.x + t.w <= inner, GlossaryEntries.GLOSSARY_PAGES[k].entry.id)


func test_keeps_the_first_page_as_it_was_the_verb_in_a_plain_ellipse() -> void:
	var ring: GlossaryEntries.RingItem = null
	for item: GlossaryEntries.Item in GlossaryEntries.layout_page(0, 180).items:
		if item.kind == "ring":
			ring = item
			break
	check(ring != null and ring.n == 2, "an ellipse")


func test_a_block_of_lines_gets_a_squarer_ring_that_still_holds_its_line_ends() -> void:
	var lines: PackedStringArray = GlossaryEntries.wrap_text(
		"IT WORKS WHEN MANY SHARE IT: IF THE GROUP STEPS IN, THE BULLY IS LEFT ALONE.", 20)
	var w: float = GlossaryEntries._longest(lines) * GlossaryEntries.GLYPH
	var h: float = lines.size() * GlossaryEntries.GLYPH + (lines.size() - 1) * 3
	check(GlossaryEntries.ring_exponent(lines, w / 2 + Config.GLOSSARY.RING_PAD_X, h / 2 + Config.GLOSSARY.RING_PAD_Y) > 2, "squarer")

# --- describe('glossary held sideways') --------------------------------------------------------------------------------

func test_two_columns_the_word_on_the_left_the_circled_sense_the_note_and_the_source_on_the_right() -> void:
	for v: Array in SIDEWAYS_VIEWS:
		var fit: GlossaryEntries.CardFit = GlossaryEntries.fit_card_sideways(v[0], v[1])
		var cols: GlossaryEntries.Columns = GlossaryEntries.sideways_columns(fit.inner)
		check_bits(cols.right_x + cols.right_w, fit.inner, "the columns fill the card")
		for k: int in GlossaryEntries.GLOSSARY_PAGES.size():
			var page: GlossaryEntries.Layout = GlossaryEntries.layout_page_sideways(k, fit.inner, fit.compact, fit.heading)
			var where: String = "%s at %sx%s" % [GlossaryEntries.GLOSSARY_PAGES[k].entry.id, v[0], v[1]]
			var top: float = page.columns_top if page.columns_top != null else 0.0
			for at: int in page.items.size():
				var item: GlossaryEntries.Item = page.items[at]
				if item.kind == "text" and (item as GlossaryEntries.TextItem).style == "heading":
					# GLOSSARY across the card's top, over both columns.
					var t: GlossaryEntries.TextItem = item
					check(t.x >= 0, where)
					check(t.x + t.w <= fit.inner, where)
					check(t.y + t.h <= float(page.columns_top), where)
				elif item.kind == "text":
					var t: GlossaryEntries.TextItem = item
					check(t.y >= top, where)
					# Every text inside one column.
					var left: bool = t.x < cols.right_x
					check(t.x >= (0.0 if left else cols.right_x), where)
					check(t.x + t.w <= (cols.left_w if left else fit.inner), where)
					if t.style == "ringed" or t.style == "small":
						check(not left, where)
					if t.style == "head" or t.style == "section":
						check(left, where)
					check(t.y + t.h <= page.height, where)
				elif item.kind == "rule":
					var r: GlossaryEntries.RuleItem = item
					check(r.x + r.w <= cols.left_w, where)
				else:
					# The ring, wobble and all, in the right column's margins and above the buttons (as
					# drawn: its line, its stroke and shadow, inside the page's height).
					var r: GlossaryEntries.RingItem = item
					check(r.cx - r.rx * 1.085 >= cols.right_x - 10, where)
					check(r.cx + r.rx * 1.085 <= fit.inner + 10, where)
					var pts: PackedFloat64Array = GlossaryEntries.ring_points(r)
					check(_max_y(pts) + 1.5 <= page.height, where)
					# The text under it (the note) keeps RING_CLEAR under its line.
					if at + 1 < page.items.size() and page.items[at + 1].kind == "text":
						check((page.items[at + 1] as GlossaryEntries.TextItem).y >= _max_y(pts) + GlossaryEntries.RING_CLEAR, where)


func test_fits_phones_in_its_normal_spacing_and_tablets_compact_never_cut_buttons_on_the_screen() -> void:
	for v: Array in SIDEWAYS_VIEWS:
		var fit: GlossaryEntries.CardFit = GlossaryEntries.fit_card_sideways(v[0], v[1])
		var where: String = "%sx%s" % [v[0], v[1]]
		check(not fit.clipped, where)
		check(fit.card_h <= float(v[1]) - 8, where)
		check(fit.cw <= float(v[0]) - 8, where)
		check_bits(fit.card_h, GlossaryEntries.card_height_sideways(fit.text_h, fit.compact), where)
		if SIDEWAYS_VIEWS.find(v) < 4:
			check(not fit.compact, where)


## Ray casting over the ring's first loop (its overshoot left out).
static func _inside(pts: PackedFloat64Array, x: float, y: float) -> bool:
	var n: bool = false
	var count: int = mini(65, int(pts.size() / 2.0))
	var j: int = count - 1
	for i: int in count:
		var xi: float = pts[2 * i]
		var yi: float = pts[2 * i + 1]
		var xj: float = pts[2 * j]
		var yj: float = pts[2 * j + 1]
		if (yi > y) != (yj > y) and x < ((xj - xi) * (y - yi)) / (yj - yi) + xi:
			n = not n
		j = i
	return n


func test_the_hand_drawn_ring_as_drawn_clears_every_circled_glyph_and_its_label_and_keeps_off_the_card_frame() -> void:
	for v: Array in SIDEWAYS_VIEWS:
		var fit: GlossaryEntries.CardFit = GlossaryEntries.fit_card_sideways(v[0], v[1])
		for k: int in GlossaryEntries.GLOSSARY_PAGES.size():
			var page: GlossaryEntries.Layout = GlossaryEntries.layout_page_sideways(k, fit.inner, fit.compact, fit.heading)
			for at: int in page.items.size():
				if page.items[at].kind != "ring":
					continue
				var ring: GlossaryEntries.RingItem = page.items[at]
				var where: String = "%s at %sx%s" % [GlossaryEntries.GLOSSARY_PAGES[k].entry.id, v[0], v[1]]
				var text_item: GlossaryEntries.Item = page.items[at - 1]
				check(text_item.kind == "text" and (text_item as GlossaryEntries.TextItem).style == "ringed", where)
				if text_item.kind != "text":
					continue
				var text: GlossaryEntries.TextItem = text_item
				var pts: PackedFloat64Array = GlossaryEntries.ring_points(ring)
				for n: int in text.lines.size():
					var line: String = text.lines[n]
					var x0: float = text.x + JsMath.round((text.w - line.length() * GlossaryEntries.GLYPH) / 2)
					var y0: float = text.y + n * (GlossaryEntries.GLYPH + text.gap)
					for c: Array in [[x0 - 1, y0 - 1], [x0 + line.length() * GlossaryEntries.GLYPH, y0 - 1], [x0 - 1, y0 + GlossaryEntries.GLYPH],
							[x0 + line.length() * GlossaryEntries.GLYPH, y0 + GlossaryEntries.GLYPH]]:
						check(_inside(pts, c[0], c[1]), "%s: \"%s\"" % [where, line])
				# Inside the card's inner frame (3 px in from its edge), its stroke included.
				check(_max_x(pts) + 1.5 <= fit.inner + fit.pad - 3, where)
				# Under the sense's label (KEY IDEA, VALUES.) by RING_CLEAR, its tails included: every
				# stretch of its line that reaches over the label (and RING_CLEAR either side of it).
				var label_item: GlossaryEntries.Item = page.items[at - 2]
				check(label_item.kind == "text" and (label_item as GlossaryEntries.TextItem).style.begins_with("label"), where)
				if label_item.kind != "text":
					continue
				var label: GlossaryEntries.TextItem = label_item
				var over: int = 0
				for p: int in range(1, int(pts.size() / 2.0)):
					var ax: float = pts[2 * (p - 1)]
					var ay: float = pts[2 * (p - 1) + 1]
					var bx: float = pts[2 * p]
					var by: float = pts[2 * p + 1]
					if maxf(ax, bx) < label.x - GlossaryEntries.RING_CLEAR or minf(ax, bx) > label.x + label.w + GlossaryEntries.RING_CLEAR:
						continue
					over += 1
					check(minf(ay, by) >= label.y + label.h + GlossaryEntries.RING_CLEAR, "%s: under \"%s\"" % [where, label.lines[0]])
				check(over > 0, where)


func test_the_glossary_heading_over_the_columns_where_the_view_has_room_and_section_titles_in_even_lines() -> void:
	for v: Array in [[480.0, 216.0], [523.0, 235.0], [341.0, 211.0]]:
		var fit: GlossaryEntries.CardFit = GlossaryEntries.fit_card_sideways(v[0], v[1])
		check(fit.heading == true, "%sx%s" % [v[0], v[1]])
		var first: GlossaryEntries.Item = GlossaryEntries.layout_page_sideways(0, fit.inner, fit.compact, true).items[0]
		check(first.kind == "text" and (first as GlossaryEntries.TextItem).style == "heading"
			and (first as GlossaryEntries.TextItem).lines == PackedStringArray(["GLOSSARY"]), "the heading first")
	# The tablet's left column (17 characters): "BULLYING: WHAT TO" over "DO" no more.
	check_eq(GlossaryEntries.wrap_text("BULLYING: WHAT TO DO", 17), PackedStringArray(["BULLYING: WHAT TO", "DO"]))
	check_eq(GlossaryEntries.balanced_wrap("BULLYING: WHAT TO DO", 17), PackedStringArray(["BULLYING:", "WHAT TO DO"]))
	check_eq(GlossaryEntries.balanced_wrap("THE CRUSADE", 17), PackedStringArray(["THE CRUSADE"]))


func test_is_about_twice_as_wide_as_the_upright_card_and_much_shorter() -> void:
	var upright: GlossaryEntries.CardFit = GlossaryEntries.fit_card(216, 470)
	var sideways: GlossaryEntries.CardFit = GlossaryEntries.fit_card_sideways(480, 216)
	check(sideways.cw >= upright.cw * 2, "wide")
	check(sideways.card_h < upright.card_h * 0.6, "short")


func test_the_views_held_sideways_come_from_compute_viewport_with_landscape() -> void:
	# A 412 x 915 phone (dpr 2.625) turned: the logical view the tests above use.
	var v: Display.SvViewport = Display.compute_viewport(915, 412, 2.625, true)
	check(v.width > v.height, "wider than tall")
	var fit: GlossaryEntries.CardFit = GlossaryEntries.fit_card_sideways(v.width, v.height)
	check(not fit.clipped, "not clipped")
	check(fit.card_h <= v.height - 8, "fits")

# --- describe('the ring under a label (ringBelow)') -------------------------------------------------------------------

static func _test_ring() -> GlossaryEntries.RingItem:
	return GlossaryEntries.RingItem.new(100, 50, 60, 20, 4)


func test_ring_below_goes_down_as_far_as_its_highest_point_over_the_label_must_to_keep_ring_clear_under_it() -> void:
	var ring: GlossaryEntries.RingItem = _test_ring()
	var top: float = _min_y(GlossaryEntries.ring_points(ring))
	# A label whose lower edge is at the ring's top: down by RING_CLEAR (whole px).
	check_bits(GlossaryEntries.ring_below(ring, 40, 100, top), ceilf(GlossaryEntries.RING_CLEAR))
	# Already far enough under it: it stays.
	check_bits(GlossaryEntries.ring_below(ring, 40, 100, top - 10), 0)
	# Over the ring's top by 3 px: 3 more.
	check_bits(GlossaryEntries.ring_below(ring, 40, 100, top + 3), ceilf(3 + GlossaryEntries.RING_CLEAR))


func test_ring_below_counts_only_what_reaches_over_the_label_far_to_the_side_of_the_ring_nothing() -> void:
	var ring: GlossaryEntries.RingItem = _test_ring()
	var pts: PackedFloat64Array = GlossaryEntries.ring_points(ring)
	var top: float = _min_y(pts)
	check_bits(GlossaryEntries.ring_below(ring, 400, 450, top + 5), 0)
	# The start's tail and the end's overshoot (top left) count: they are the highest points.
	var loop_top: float = _min_y(pts, 65)
	check(top < loop_top, "the overshoot is the highest")
	var tx: float = NAN
	for k: int in int(pts.size() / 2.0):
		if pts[2 * k + 1] == top:
			tx = pts[2 * k]
			break
	check(tx < ring.cx, "at the left")
	check_bits(GlossaryEntries.ring_below(ring, tx - 4, tx + 4, top), ceilf(GlossaryEntries.RING_CLEAR))

# --- describe('turning pages') -----------------------------------------------------------------------------------------

func test_up_and_down_jump_between_sections_going_round() -> void:
	var starts: Array[float] = []
	for s: GlossaryEntries.Section in GlossaryEntries.GLOSSARY_SECTIONS:
		for k: int in GlossaryEntries.GLOSSARY_PAGES.size():
			if GlossaryEntries.GLOSSARY_PAGES[k].section == s:
				starts.append(k)
				break
	check_bits(GlossaryEntries.section_start(0, 1), starts[1])
	check_bits(GlossaryEntries.section_start(starts[1] + 2, 1), starts[2])
	check_bits(GlossaryEntries.section_start(0, -1), starts[starts.size() - 1])
	check_bits(GlossaryEntries.section_start(GlossaryEntries.GLOSSARY_PAGES.size() - 1, 1), 0)

# --- describe('wrapText') ----------------------------------------------------------------------------------------------

func test_wrap_text_wraps_on_spaces_keeps_line_breaks_cuts_words_longer_than_a_line() -> void:
	check_eq(GlossaryEntries.wrap_text("A BB CCC DDDD", 6), PackedStringArray(["A BB", "CCC", "DDDD"]))
	check_eq(GlossaryEntries.wrap_text("ONE\nTWO THREE", 20), PackedStringArray(["ONE", "TWO THREE"]))
	check_eq(GlossaryEntries.wrap_text("ABCDEFGHIJ", 4), PackedStringArray(["ABCD", "EFGH", "IJ"]))

# --- The fixtures: pure functions --------------------------------------------------------------------------------------

func test_the_entries_are_the_ts_entries() -> void:
	var want: Array = Fixtures.load("glossary/sections")
	check_eq(GlossaryEntries.GLOSSARY_SECTIONS.size(), want.size(), "sections")
	for i: int in mini(want.size(), GlossaryEntries.GLOSSARY_SECTIONS.size()):
		var s: GlossaryEntries.Section = GlossaryEntries.GLOSSARY_SECTIONS[i]
		var w: Dictionary = want[i]
		check_eq(s.title, w["title"])
		check_eq(s.source, "" if w["source"] == null else w["source"], s.title)
		var entries: Array = w["entries"]
		check_eq(s.entries.size(), entries.size(), s.title)
		for j: int in mini(entries.size(), s.entries.size()):
			var e: GlossaryEntries.Entry = s.entries[j]
			var we: Dictionary = entries[j]
			check_eq(e.id, we["id"])
			check_eq(e.head, we["head"], e.id)
			check_eq(e.sub, "" if we["sub"] == null else we["sub"], e.id)
			check_eq(e.note, "" if we["note"] == null else we["note"], e.id)
			var senses: Array = we["senses"]
			check_eq(e.senses.size(), senses.size(), e.id)
			for k: int in mini(senses.size(), e.senses.size()):
				var x: GlossaryEntries.Sense = e.senses[k]
				check_eq([x.label, x.text, x.ring, x.faded], senses[k], e.id)
	var page: int = 0
	for i: int in GlossaryEntries.GLOSSARY_SECTIONS.size():
		for e: GlossaryEntries.Entry in GlossaryEntries.GLOSSARY_SECTIONS[i].entries:
			var p: GlossaryEntries.Page = GlossaryEntries.GLOSSARY_PAGES[page]
			check(p.entry == e and p.section == GlossaryEntries.GLOSSARY_SECTIONS[i] and p.section_index == i, "page %d" % page)
			page += 1


func test_the_constants_are_the_ts_constants() -> void:
	var c: Dictionary = Fixtures.load("glossary/constants")
	check_bits(GlossaryEntries.GLYPH, c["GLYPH"])
	check_bits(GlossaryEntries.LINE_GAP, c["LINE_GAP"])
	check_bits(GlossaryEntries.RING_CLEAR, c["RING_CLEAR"])
	check_bits(GlossaryEntries.RING_STROKE, c["RING_STROKE"])
	check_bits(GlossaryEntries.CARD_PAD, c["CARD_PAD"])
	check_bits(GlossaryEntries.COMPACT_PAD, c["COMPACT_PAD"])
	check_bits(GlossaryEntries.COUNTER_H, c["COUNTER_H"])
	check_bits(GlossaryEntries.COUNTER_GAP, c["COUNTER_GAP"])
	check_bits(GlossaryEntries.BUTTON_H, c["BUTTON_H"])
	check_bits(GlossaryEntries.COMPACT_BUTTON_GAP, c["COMPACT_BUTTON_GAP"])
	check_bits(GlossaryEntries.SIDEWAYS_CARD_WIDTH, c["SIDEWAYS_CARD_WIDTH"])
	check_bits(GlossaryEntries.SIDEWAYS_GUTTER, c["SIDEWAYS_GUTTER"])
	check_bits(GlossaryEntries.SIDEWAYS_HEADING_GAP, c["SIDEWAYS_HEADING_GAP"])
	check_eq(GlossaryEntries.GLOSSARY_PAGES.size(), int(c["pages"]))


func test_wrap_text_and_balanced_wrap_over_every_text_and_many_widths() -> void:
	var f: Dictionary = Fixtures.load("glossary/wrap")
	var widths: Array = f["widths"]
	var texts: Array = f["texts"]
	var wraps: Array = f["wrap"]
	var balanced: Array = f["balanced"]
	var bad: int = 0
	var count: int = 0
	var differ: int = 0
	for i: int in texts.size():
		var t: String = texts[i]
		for k: int in widths.size():
			count += 1
			var c: float = widths[k]
			var want: String = wraps[i][k]
			var got: String = "\n".join(GlossaryEntries.wrap_text(t, c))
			var want_b: String = want if balanced[i][k] == null else str(balanced[i][k])
			differ += 0 if balanced[i][k] == null else 1
			var got_b: String = "\n".join(GlossaryEntries.balanced_wrap(t, c))
			if got != want or got_b != want_b:
				bad += 1
				if bad <= 5:
					check_eq(got, want, "wrapText(%s, %s)" % [JSON.stringify(t), c])
					check_eq(got_b, want_b, "balancedWrap(%s, %s)" % [JSON.stringify(t), c])
	check_eq(bad, 0, "of %d" % count)
	check(count > 4000 and differ > 50, "only %d cases, %d balanced apart" % [count, differ])


func test_section_start_over_pages_and_steps() -> void:
	var cases: Array = Fixtures.load("glossary/section_start")
	var bad: int = 0
	for c: Array in cases:
		var got: float = GlossaryEntries.section_start(c[0], c[1])
		if JsNumber.raw(got) != JsNumber.raw(float(c[2])):
			bad += 1
			if bad <= 5:
				check_bits(got, c[2], "sectionStart(%s, %s)" % [c[0], c[1]])
	check_eq(bad, 0, "of %d" % cases.size())
	check(cases.size() > 900, "only %d cases" % cases.size())


func test_card_heights_and_sideways_columns() -> void:
	var f: Dictionary = Fixtures.load("glossary/cards")
	for c: Array in f["heights"]:
		check_bits(GlossaryEntries.card_height(c[0], false), c[1], "cardHeight(%s, false)" % c[0])
		check_bits(GlossaryEntries.card_height(c[0], true), c[2], "cardHeight(%s, true)" % c[0])
		check_bits(GlossaryEntries.card_height_sideways(c[0], false), c[3], "cardHeightSideways(%s, false)" % c[0])
		check_bits(GlossaryEntries.card_height_sideways(c[0], true), c[4], "cardHeightSideways(%s, true)" % c[0])
	for c: Array in f["columns"]:
		var cols: GlossaryEntries.Columns = GlossaryEntries.sideways_columns(c[0])
		check_bits(cols.left_w, c[1], "leftW(%s)" % c[0])
		check_bits(cols.right_x, c[2], "rightX(%s)" % c[0])
		check_bits(cols.right_w, c[3], "rightW(%s)" % c[0])


func test_ring_points_of_the_pages_rings_and_odd_ones() -> void:
	var layout: Dictionary = Fixtures.load("glossary/ring_points")
	var values: PackedFloat64Array = Fixtures.doubles("glossary/ring_points.bin")
	var rings: Array = layout["rings"]
	var count: int = layout["count"]
	check_eq(values.size(), rings.size() * count * 2, "doubles")
	if values.size() != rings.size() * count * 2:
		return
	var bad: int = 0
	var exact: int = 0
	var at: int = 0
	for r: Array in rings:
		var pts: PackedFloat64Array = GlossaryEntries.ring_points(GlossaryEntries.RingItem.new(r[0], r[1], r[2], r[3], r[4]))
		check_eq(pts.size(), count * 2, "points of %s" % [r])
		for k: int in mini(pts.size(), count * 2):
			var want: float = values[at + k]
			exact += 1 if JsNumber.raw(pts[k]) == JsNumber.raw(want) else 0
			if not TestCase.near(pts[k], want):
				bad += 1
				if bad <= 5:
					check_near(pts[k], want, "ring %s, value %d" % [r, k])
		at += count * 2
	check_eq(bad, 0, "of %d values (%d bit for bit)" % [values.size(), exact])
	check(rings.size() > 100, "only %d rings" % rings.size())


func test_ring_below_sideways_ring_and_ring_exponent() -> void:
	var f: Dictionary = Fixtures.load("glossary/ring_fns")
	var strings: Array = f["strings"]
	var bad: int = 0
	for c: Array in f["below"]:
		var got: float = GlossaryEntries.ring_below(GlossaryEntries.RingItem.new(c[0], c[1], c[2], c[3], c[4]), c[5], c[6], c[7])
		if JsNumber.raw(got) != JsNumber.raw(float(c[8])):
			bad += 1
			if bad <= 5:
				check_bits(got, c[8], "ringBelow(%s)" % [c.slice(0, 8)])
	check_eq(bad, 0, "ringBelow of %d" % (f["below"] as Array).size())
	bad = 0
	var grew: int = 0
	var narrowed: int = 0
	for c: Array in f["sideways"]:
		var lines: PackedStringArray = _lines(strings[int(c[0])])
		var got: GlossaryEntries.SidewaysRing = GlossaryEntries.sideways_ring(lines, c[1], c[2], c[3], c[4], c[5], c[6])
		grew += 1 if float(c[10]) > 0 else 0
		narrowed += 1 if float(c[7]) < float(c[3]) / 2 + Config.GLOSSARY.RING_PAD_X else 0
		var same: bool = JsNumber.raw(got.rx) == JsNumber.raw(float(c[7])) and JsNumber.raw(got.ry) == JsNumber.raw(float(c[8])) \
			and JsNumber.raw(got.n) == JsNumber.raw(float(c[9])) and JsNumber.raw(got.grow) == JsNumber.raw(float(c[10]))
		if not same:
			bad += 1
			if bad <= 5:
				check(false, "sidewaysRing(%s, %s): got [%s, %s, %s, %s], want %s" % [JSON.stringify(lines), c.slice(1, 7),
					got.rx, got.ry, got.n, got.grow, c.slice(7)])
	check_eq(bad, 0, "sidewaysRing of %d" % (f["sideways"] as Array).size())
	check(grew > 0 and narrowed > 0, "the cases grow (%d) and narrow (%d) rings" % [grew, narrowed])
	bad = 0
	var squarer: int = 0
	for c: Array in f["exponent"]:
		var lines: PackedStringArray = _lines(strings[int(c[0])])
		var got: float = GlossaryEntries.ring_exponent(lines, c[1], c[2]) if c[3] == null else GlossaryEntries.ring_exponent(lines, c[1], c[2], c[3])
		squarer += 1 if float(c[4]) > 2 else 0
		if JsNumber.raw(got) != JsNumber.raw(float(c[4])):
			bad += 1
			if bad <= 5:
				check_bits(got, c[4], "ringExponent(%s, %s, %s, %s)" % [JSON.stringify(lines), c[1], c[2], c[3]])
	check_eq(bad, 0, "ringExponent of %d" % (f["exponent"] as Array).size())
	check(squarer > 20, "only %d squarer rings" % squarer)


## A layout's items as the dump writes them (strings by their text, not their index).
static func _items(layout: GlossaryEntries.Layout) -> Array:
	var out: Array = []
	for item: GlossaryEntries.Item in layout.items:
		if item.kind == "text":
			var t: GlossaryEntries.TextItem = item
			out.append(["t", t.style, "\n".join(t.lines), t.x, t.y, t.w, t.h, t.gap])
		elif item.kind == "rule":
			var r: GlossaryEntries.RuleItem = item
			out.append(["r", r.x, r.y, r.w])
		else:
			var g: GlossaryEntries.RingItem = item
			out.append(["g", g.cx, g.cy, g.rx, g.ry, g.n])
	return out


## The dump's items with their strings put back.
static func _want_items(raw: Array, strings: Array) -> Array:
	var out: Array = []
	for i: Array in raw:
		var x: Array = i.duplicate()
		if x[0] == "t":
			x[2] = strings[int(x[2])]
		out.append(x)
	return out


## `got` and `want` alike: arrays element by element, numbers bit for bit (`near`: within check_near's rule).
static func same(got: Variant, want: Variant, near_numbers: bool = false) -> bool:
	if got is Array and want is Array:
		var a: Array = got
		var b: Array = want
		if a.size() != b.size():
			return false
		for k: int in a.size():
			if not same(a[k], b[k], near_numbers):
				return false
		return true
	if (got is float or got is int) and (want is float or want is int):
		if near_numbers:
			return TestCase.near(float(got), float(want))
		return JsNumber.raw(float(got)) == JsNumber.raw(float(want)) or (is_nan(float(got)) and is_nan(float(want)))
	if got == null or want == null:
		return got == null and want == null
	return typeof(got) == typeof(want) and got == want


func test_every_page_laid_out_upright_at_the_cards_widths() -> void:
	var f: Dictionary = Fixtures.load("glossary/layout_upright")
	var strings: Array = f["strings"]
	var pages: int = 0
	for l: Dictionary in f["layouts"]:
		var inner: float = l["inner"]
		var compact: bool = l["compact"]
		check_bits(GlossaryEntries.tallest_page(inner, compact), l["tallest"], "tallestPage(%s, %s)" % [inner, compact])
		var want_pages: Array = l["pages"]
		for k: int in want_pages.size():
			pages += 1
			var got: GlossaryEntries.Layout = GlossaryEntries.layout_page(k, inner, compact)
			var w: Array = want_pages[k]
			check_bits(got.height, w[0], "page %d at %s, %s: height" % [k, inner, compact])
			check(got.columns_top == null, "upright: no columnsTop")
			var gi: Array = _items(got)
			var wi: Array = _want_items(w[1], strings)
			if not same(gi, wi):
				check(false, "page %d at %s, %s: items %s, want %s" % [k, inner, compact, gi, wi])
	check(pages > 500, "only %d pages" % pages)


func test_every_page_laid_out_sideways_at_the_cards_widths() -> void:
	var f: Dictionary = Fixtures.load("glossary/layout_sideways")
	var strings: Array = f["strings"]
	var pages: int = 0
	for l: Dictionary in f["layouts"]:
		var inner: float = l["inner"]
		var compact: bool = l["compact"]
		var heading: bool = l["heading"]
		var at: String = "%s, %s, %s" % [inner, compact, heading]
		check_bits(GlossaryEntries.tallest_page_sideways(inner, compact, heading), l["tallest"], "tallestPageSideways(%s)" % at)
		var want_pages: Array = l["pages"]
		for k: int in want_pages.size():
			pages += 1
			var got: GlossaryEntries.Layout = GlossaryEntries.layout_page_sideways(k, inner, compact, heading)
			var w: Array = want_pages[k]
			check_bits(got.height, w[0], "page %d at %s: height" % [k, at])
			check_bits(got.columns_top, w[1], "page %d at %s: columnsTop" % [k, at])
			var gi: Array = _items(got)
			var wi: Array = _want_items(w[2], strings)
			if not same(gi, wi):
				check(false, "page %d at %s: items %s, want %s" % [k, at, gi, wi])
	check(pages > 800, "only %d pages" % pages)


static func _fit_of(f: GlossaryEntries.CardFit) -> Array:
	return [f.compact, f.cw, f.pad, f.inner, f.text_h, f.clipped, f.card_h, f.heading]


func _check_runs(entries: Array, fit: Callable, what: String) -> int:
	var calls: int = 0
	for e: Dictionary in entries:
		var w: float = e["w"]
		for run: Array in e["runs"]:
			var h0: float = run[0]
			var h1: float = run[1]
			var got0: Array = _fit_of(fit.call(w, h0))
			calls += 1
			if not same(got0, run[2]):
				check(false, "%s(%s, %s): %s, want %s" % [what, w, h0, got0, run[2]])
			if h1 != h0:
				var got1: Array = _fit_of(fit.call(w, h1))
				calls += 1
				if not same(got1, run[3]):
					check(false, "%s(%s, %s): %s, want %s" % [what, w, h1, got1, run[3]])
	return calls


func test_fit_card_and_fit_card_sideways_over_a_grid_of_views() -> void:
	var f: Dictionary = Fixtures.load("glossary/fits")
	var upright: int = _check_runs(f["upright"], func(w: float, h: float) -> GlossaryEntries.CardFit: return GlossaryEntries.fit_card(w, h),
		"fitCard")
	var sideways: int = _check_runs(f["sideways"],
		func(w: float, h: float) -> GlossaryEntries.CardFit: return GlossaryEntries.fit_card_sideways(w, h), "fitCardSideways")
	check(upright > 50 and sideways > 50, "only %d and %d views" % [upright, sideways])
	for c: Array in f["odd"]:
		var got: Array = _fit_of(GlossaryEntries.fit_card(c[0], c[1]))
		if not same(got, c[2]):
			check(false, "fitCard(%s, %s): %s, want %s" % [c[0], c[1], got, c[2]])
		if c[3] != null:
			var got_s: Array = _fit_of(GlossaryEntries.fit_card_sideways(c[0], c[1]))
			if not same(got_s, c[3]):
				check(false, "fitCardSideways(%s, %s): %s, want %s" % [c[0], c[1], got_s, c[3]])

# --- The fixtures: the scene -------------------------------------------------------------------------------------------

func _begin(log_to: Array) -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	var game: Game = Game.new()
	_audio_was = game.audio
	_sounds = SoundLog.new(game.settings, log_to)
	game.audio = _sounds
	game.input = SvInput.new()
	return game


func _end(game: Game) -> void:
	game.audio = _audio_was
	_sounds.free()
	_sounds = null
	_audio_was = null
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
	DirAccess.remove_absolute(path)


## The page's old pieces the scene queued (remove_child plus queue_free: the test runner never flushes the queue), freed.
static func _free_queued(nodes: Array) -> void:
	for n: Variant in nodes:
		if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
			var parent: Node = (n as Node).get_parent()
			if parent != null:
				parent.remove_child(n)
			(n as Node).free()


## A Graphics' instructions as the dump writes them: [action, color, alpha, width or null, shapes], a shape ["rect", x,
## y, w, h] or ["poly", closed, points (all, or [count, first x, first y, last x, last y])].
static func _gfx(g: SvGraphics, full: bool = true) -> Array:
	var out: Array = []
	for ins: SvGraphics.Instruction in g.instructions:
		var shapes: Array = []
		for s: SvGraphics.Shape in ins.shapes:
			if s is SvGraphics.RectShape:
				var r: SvGraphics.RectShape = s
				shapes.append(["rect", r.x, r.y, r.w, r.h])
			elif s is SvGraphics.PolyShape:
				var p: SvGraphics.PolyShape = s
				var pts: Array = Array(p.points)
				var n: int = pts.size()
				shapes.append(["poly", p.closed, pts if full else [n / 2.0, pts[0], pts[1], pts[n - 2], pts[n - 1]]])
			else:
				shapes.append(["?"])
		var stroke: bool = ins is SvGraphics.Stroke
		out.append(["stroke" if stroke else "fill", ins.color, ins.alpha, (ins as SvGraphics.Stroke).width if stroke else null,
			shapes])
	return out


static func _content(t: PixelText) -> String:
	var out: String = ""
	for span: Dictionary in t.content:
		out += str(span["text"])
	return out


static func _pixel_text(t: PixelText) -> Array:
	var st: Dictionary = t.style
	return ["p", _content(t), st["color"], st["scale"], st["max_width"], st["align"], st["line_gap"], t.position.x,
		t.position.y, t.text_width, t.text_height]


static func _item(o: Node) -> Array:
	if o is PixelText:
		return _pixel_text(o)
	if o is PaperCard.BoldText:
		var b: Node2D = o
		return ["b", b.position.x, b.position.y, _pixel_text(b.get_child(0)), _pixel_text(b.get_child(1))]
	if o is SvGraphics:
		return ["g", _gfx(o)]
	return ["?", o.get_class()]


static func _rect(r: Depth.Rect) -> Array:
	return [r.x, r.y, r.w, r.h]


static func _button(b: PaperCard.CardButton) -> Array:
	return [b._caption.position.x, b._caption.position.y, b._box]


## Compares the scene with a frame of the dump (`gfx`: the dump's table).
func _check_frame(s: GlossaryScene, want: Dictionary, gfx: Array, at: String) -> void:
	var simple: Array = [[s.w, want["w"]], [s.h, want["h"]], [s.sideways, want["sideways"]], [s.compact, want["compact"]],
		[s.heading, want["heading"]], [s.inner, want["inner"]], [s.page, want["page"]], [s.page_time, want["pageTime"]],
		[s.time, want["time"]]]
	var names: Array[String] = ["w", "h", "sideways", "compact", "heading", "inner", "page", "pageTime", "time"]
	for k: int in simple.size():
		if not same(simple[k][0], simple[k][1]):
			check(false, "%s: %s %s, want %s" % [at, names[k], simple[k][0], simple[k][1]])
	var graphics: Array = [[s.dim, want["dim"], "dim"], [s.card, want["card"], "card"]]
	for g: Array in graphics:
		var got: Array = _gfx(g[0])
		if not same(got, gfx[int(g[1])]):
			check(false, "%s: %s %s, want %s" % [at, g[2], got, gfx[int(g[1])]])
	check(same([s.body.position.x, s.body.position.y], want["body"]), "%s: body at %s, want %s" % [at, s.body.position,
		want["body"]])
	var mask: Array = want["mask"]
	check_eq(s.masked, mask[0], "%s: masked" % at)
	if not same(_gfx(s.text_mask), gfx[int(mask[1])]):
		check(false, "%s: mask %s, want %s" % [at, _gfx(s.text_mask), gfx[int(mask[1])]])
	var rects: Array = [_rect(s.card_rect), _rect(s.prev_rect), _rect(s.close_rect), _rect(s.next_rect)]
	if not same(rects, want["rects"]):
		check(false, "%s: rects %s, want %s" % [at, rects, want["rects"]])
	var buttons: Array = [_button(s.prev_button), _button(s.close_button), _button(s.next_button)]
	for k: int in 3:
		var wb: Array = want["buttons"][k]
		var b: Array = buttons[k]
		if not same([b[0], b[1]], [wb[0], wb[1]]) or not same(_gfx(b[2]), gfx[int(wb[2])]):
			check(false, "%s: button %d at %s, %s %s, want %s, %s %s" % [at, k, b[0], b[1], _gfx(b[2]), wb[0], wb[1],
				gfx[int(wb[2])]])
	var counter: Array = [_content(s.counter), s.counter.position.x, s.counter.position.y, s.counter.visible,
		s.counter.text_width]
	if not same(counter, want["counter"]):
		check(false, "%s: counter %s, want %s" % [at, counter, want["counter"]])
	var items: Array = []
	for c: Node in s.page_layer.get_children():
		items.append(_item(c))
	if not same(items, want["items"]):
		check(false, "%s: items %s, want %s" % [at, items, want["items"]])
	_check_ring(s, want["ring"], true, at)


func _check_ring(s: GlossaryScene, want: Array, full: bool, at: String) -> void:
	check_eq(s.ring.pts.size() / 2.0, float(want[0]), "%s: ring points" % at)
	var got: Array = _gfx(s.ring.line, full)
	# Numbers near (the points went through sin, cos and pow), the rest exact: the action, colour, alpha, width, closed
	# and the counts compared as numbers within check_near are whole numbers, where it is exact too.
	if not same(got, want[1], true):
		check(false, "%s: ring strokes %s, want %s" % [at, got, want[1]])


func test_the_scene_through_the_views_showing_pages_and_drawing_rings() -> void:
	var f: Dictionary = Fixtures.load("glossary/scene_frames")
	var gfx: Array = Fixtures.load("glossary/gfx")
	var log_to: Array = []
	var game: Game = _begin(log_to)
	var scene: GlossaryScene = GlossaryScene.new(game, func() -> void: log_to.append("close"))
	var strokes: int = 0
	var masked: int = 0
	var sideways: int = 0
	for fr: Dictionary in f["frames"]:
		var op: Array = fr["op"]
		var before: Array = scene.page_layer.get_children()
		var at: String = "%s" % [op]
		if op[0] == "resize":
			scene.resize(op[1], op[2])
		else:
			scene._show(int(op[1]))
			for k: int in int(op[2]):
				game.input.update(DT)
				scene.update(DT)
		_free_queued(before)
		_check_frame(scene, fr["frame"], gfx, at)
		strokes += 1 if scene.ring.line.instructions.size() > 0 else 0
		masked += 1 if scene.masked else 0
		sideways += 1 if scene.sideways else 0
	check_eq(log_to, f["log"], "the log")
	check(strokes > 10 and masked > 0 and sideways > 10, "frames: %d with a ring, %d masked, %d sideways" % [strokes,
		masked, sideways])
	var last: Array = scene.page_layer.get_children()
	scene.root.free()
	_free_queued(last)
	_end(game)


func test_every_page_shown_upright_clipped_and_sideways() -> void:
	var f: Dictionary = Fixtures.load("glossary/scene_pages")
	var gfx: Array = Fixtures.load("glossary/gfx")
	var log_to: Array = []
	var game: Game = _begin(log_to)
	var pages: int = 0
	for walk: Dictionary in f["walks"]:
		var scene: GlossaryScene = GlossaryScene.new(game, func() -> void: log_to.append("close"))
		var before: Array = scene.page_layer.get_children()
		scene.resize(walk["w"], walk["h"])
		_free_queued(before)
		var shown: Array = walk["pages"]
		for k: int in shown.size():
			var at: String = "page %d at %s x %s" % [k, walk["w"], walk["h"]]
			before = scene.page_layer.get_children()
			scene._show(k)
			_free_queued(before)
			var want: Array = shown[k]
			_check_frame_summary(scene, want[0], gfx, at)
			for n: int in 60:
				game.input.update(DT)
				scene.update(DT)
			var after: Array = want[1]
			check_bits(scene.page_time, after[0], "%s: pageTime" % at)
			check_bits(scene.time, after[1], "%s: time" % at)
			_check_ring(scene, after[2], false, at + ", ring drawn")
			pages += 1
		var last: Array = scene.page_layer.get_children()
		scene.root.free()
		_free_queued(last)
	check_eq(pages, 3 * 41, "pages")
	_end(game)


## _check_frame with the ring's strokes in summary (their counts, first and last points).
func _check_frame_summary(s: GlossaryScene, want: Dictionary, gfx: Array, at: String) -> void:
	var ring: Array = want["ring"]
	var copy: Dictionary = want.duplicate()
	copy["ring"] = [ring[0], []]
	# The ring has not started (pageTime 0): no stroke either side.
	check_eq((ring[1] as Array).size(), 0, "%s: the TS drew no ring yet" % at)
	_check_frame(s, copy, gfx, at)


## The centre of a rect (the dump's taps at the buttons).
static func _centre(r: Depth.Rect) -> Array:
	return [r.x + r.w / 2, r.y + r.h / 2]


func test_scripted_runs_keys_taps_back_and_resizes() -> void:
	var runs: Array = Fixtures.load("glossary/scene_runs")
	var log_to: Array = []
	var game: Game = _begin(log_to)
	var closes: int = 0
	var turns: int = 0
	for run: Dictionary in runs:
		var name: String = run["name"]
		game.input = SvInput.new()
		var scene: GlossaryScene = GlossaryScene.new(game, func() -> void: log_to.append("close"))
		var ops: Array = run["ops"]
		var states: Array = run["states"]
		check_eq(ops.size(), states.size(), name)
		for k: int in mini(ops.size(), states.size()):
			var op: Array = ops[k]
			log_to.clear()
			var before: Array = scene.page_layer.get_children()
			match String(op[0]):
				"resize":
					scene.resize(op[1], op[2])
				"key":
					game.input.trigger(op[1])
				"update":
					game.input.update(DT)
					scene.update(DT)
				"step":
					game.input.update(op[1])
					scene.update(op[1])
				"tap":
					game.input.push_tap(op[1], op[2])
				"back":
					scene.back()
				_:
					check(false, "%s: op %s" % [name, op[0]])
			_free_queued(before)
			var line_ins: Array[SvGraphics.Instruction] = scene.ring.line.instructions
			var drawn: float = 0.0
			if line_ins.size() > 0 and line_ins[0].shapes.size() > 0:
				drawn = (line_ins[0].shapes[0] as SvGraphics.PolyShape).points.size() / 2.0
			var got: Array = [log_to.duplicate(), scene.page, scene.page_time, scene.time, _content(scene.counter), drawn,
				line_ins.size()]
			if not same(got, states[k]):
				check(false, "%s, op %d %s: %s, want %s" % [name, k, op, got, states[k]])
			closes += 1 if log_to.has("close") else 0
			turns += 1 if log_to.has("sound:click") and not log_to.has("close") else 0
		var last: Array = scene.page_layer.get_children()
		scene.root.free()
		_free_queued(last)
	check(closes >= 6 and turns >= 10, "the runs close %d times and turn %d pages" % [closes, turns])
	_end(game)
