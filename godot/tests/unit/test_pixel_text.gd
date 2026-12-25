## Tests of godot/src/core/render/text/pixel_text.gd (PixelText), pixel_font.gd (PixelFont) and
## godot/src/port/canvas2d.gd (Canvas2D), the ports of src/core/render/text/pixelText.ts and pixelFont.ts, which have
## no TS test (a Godot-only test: FILES.md's tests table has no row for it).
extends TestCase
## The fixtures (scripts/godot/dump/text.dump.ts, made in the harness's Chromium with the TS PixelText over the atlas
## the booted game built, which scripts/godot/bake_art.mjs bakes into godot/art-baked/font/):
## - `text/layout_<k>`: layoutLines over every uppercase string literal of src/ and hand cases, at several maxChars:
##   the lines and their `last` flags, exactly;
## - `text/renders`: PixelText built and changed (setText, setStyle, setOrigin) over style combinations: after each
##   call the padding, the body's size, the canvas's size, the pivot (exact) and every pixel of the canvas
##   (getImageData's RGBA, run-length coded), byte for byte.

const STYLE_KEYS: Dictionary = {
	"color": "color", "scale": "scale", "outline": "outline", "outlineWidth": "outline_width", "glow": "glow",
	"glowAlpha": "glow_alpha", "shadow": "shadow", "align": "align", "maxWidth": "max_width", "lineGap": "line_gap",
	"letterSpacing": "letter_spacing", "justifyLast": "justify_last",
}

# --- The font ---------------------------------------------------------------------------------------------------------

func test_font_is_the_bake() -> void:
	var f: PixelFont = PixelFont.pixel_font()
	check(f.loaded, "Press Start 2P was loaded when the atlas was baked")
	check_bits(f.advance, 8.0)
	check_bits(f.cell_h, 8.0)
	check_eq(f.atlas.get_width(), 768)
	check_eq(f.atlas.get_height(), 8)
	check_eq(f.atlas.get_format(), Image.FORMAT_RGBA8)
	check_eq(f.first, 32)
	check_eq(f.last, 126)
	# 1-bit white on transparent.
	var d: PackedByteArray = f.atlas.get_data()
	var bad: int = 0
	for at: int in range(0, d.size(), 4):
		var a: int = d[at + 3]
		if not ((a == 0 and d[at] == 0 and d[at + 1] == 0 and d[at + 2] == 0) or (a == 255 and d[at] == 255 and d[at + 1] == 255 and d[at + 2] == 255)):
			bad += 1
	check_eq(bad, 0, "pixels neither clear nor opaque white")
	check(PixelFont.pixel_font() == f, "pixel_font() gives the loaded font")

func test_glyph_x() -> void:
	var f: PixelFont = PixelFont.pixel_font()
	check_bits(f.glyph_x(" "), 0.0)
	check_bits(f.glyph_x("A"), (65 - 32) * 8.0)
	check_bits(f.glyph_x("~"), (126 - 32) * 8.0)
	var q: float = (63 - 32) * 8.0
	check_bits(f.glyph_x("?"), q)
	# Unknown characters map to '?': control characters, DEL, past ASCII, past the BMP.
	for ch: String in ["\t", "\n", char(127), "Ü", "€", "é", "😀"]:
		check_bits(f.glyph_x(ch), q, "unknown %s" % ch.c_escape())
	# Borrowed: the stress and length marks are ' and :; the schwa has a cell of its own, after the ASCII ones.
	check_bits(f.glyph_x("ˈ"), f.glyph_x("'"))
	check_bits(f.glyph_x("ː"), f.glyph_x(":"))
	check_bits(f.glyph_x("ə"), 95 * 8.0)
	check(is_nan(f.glyph_x("")), "charCodeAt(0) of '' is NaN")

func test_inked() -> void:
	var f: PixelFont = PixelFont.pixel_font()
	var d: PackedByteArray = f.atlas.get_data()
	var w: int = f.atlas.get_width()
	for ch: String in ["A", "e", "ə", "?", "Ü", "ˈ"]:
		var gx: int = int(f.glyph_x(ch))
		for y: int in 8:
			for x: int in 8:
				check_eq(f.inked(ch, x, y), d[(y * w + gx + x) * 4 + 3] > 0, "%s at %d,%d" % [ch, x, y])
	check(not f.inked("A", -1, 0), "outside the cell")
	check(not f.inked("A", 8, 0), "outside the cell")
	check(not f.inked("A", 0, 8), "outside the cell")
	check(not f.inked("A", 0.5, 3), "a fractional index is undefined in the TS")
	# The schwa is the "e" turned by 180 degrees inside its bounding box.
	var inked_e: int = 0
	var inked_schwa: int = 0
	for y: int in 8:
		for x: int in 8:
			inked_e += 1 if f.inked("e", x, y) else 0
			inked_schwa += 1 if f.inked("ə", x, y) else 0
	check(inked_e > 0 and inked_e == inked_schwa, "the schwa has the e's pixels")

# --- layoutLines ------------------------------------------------------------------------------------------------------

static func _glyphs(text: String) -> Array[PixelText.Glyph]:
	var out: Array[PixelText.Glyph] = []
	for ch: String in text:
		out.append(PixelText.Glyph.new(ch, "#ffffff"))
	return out

func test_layout_lines_corpus() -> void:
	var parts: int = 0
	var cases: int = 0
	var shown: int = 0
	while FileAccess.file_exists("res://tests/fixtures/text/layout_%d.json" % (parts + 1)):
		parts += 1
		for c: Variant in Fixtures.load("text/layout_%d" % parts):
			var text: String = c[0]
			var glyphs: Array[PixelText.Glyph] = _glyphs(text)
			for r: Variant in c[1]:
				cases += 1
				var lines: Array[PixelText.Line] = PixelText.layout_lines(glyphs, float(r[0]))
				var got: Array[String] = []
				var lasts: String = ""
				for l: PixelText.Line in lines:
					var s: String = ""
					for g: PixelText.Glyph in l.line:
						s += g.ch
					got.append(s)
					lasts += "1" if l.last else "0"
				var want: Array[String] = []
				for s: Variant in r[1]:
					want.append(str(s))
				if got != want or lasts != str(r[2]):
					if shown < 10:
						check(false, "%s at %d: %s %s, expected %s %s" % [text.c_escape(), int(r[0]), str(got), lasts, str(want), str(r[2])])
					shown += 1
	check(parts >= 1, "the layout fixtures")
	check(cases > 10000, "the corpus is there (%d cases)" % cases)
	check_eq(shown, 0, "layouts that differ")

func test_layout_lines_keeps_the_next_words_colour_for_the_space() -> void:
	var glyphs: Array[PixelText.Glyph] = []
	for g: Array in [["A", "#111111"], [" ", "#222222"], ["B", "#333333"], ["C", "#444444"]]:
		glyphs.append(PixelText.Glyph.new(g[0], g[1]))
	var lines: Array[PixelText.Line] = PixelText.layout_lines(glyphs, 10)
	check_eq(lines.size(), 1)
	check_eq(lines[0].line.size(), 4)
	check_eq(lines[0].line[1].ch, " ")
	check_eq(lines[0].line[1].color, "#333333", "the inserted space takes the next word's first colour")
	check(lines[0].last, "one line, the last")

# --- Reference renders ------------------------------------------------------------------------------------------------

## A fixture style (TS keys) as a PixelText style (snake_case keys).
static func _style(ts: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in ts:
		out[STYLE_KEYS[k]] = ts[k]
	return out

## A fixture content: a String, or spans (an Array of Dictionaries) copied.
static func _content(c: Variant) -> Variant:
	if c is String:
		return c
	var out: Array = []
	for s: Variant in c:
		out.append((s as Dictionary).duplicate())
	return out

## The RGBA bytes a run-length coded fixture image holds.
static func _unrle(pixels: Dictionary) -> PackedByteArray:
	var palette: Array[PackedByteArray] = []
	for p: Variant in pixels["palette"]:
		palette.append(str(p).hex_decode())
	var out: PackedByteArray = PackedByteArray()
	var runs: Array = pixels["runs"]
	for k: int in range(0, runs.size(), 2):
		var px: PackedByteArray = palette[int(runs[k])]
		for n: int in int(runs[k + 1]):
			out.append_array(px)
	return out

## Every pixel of `got` (an Image) against the fixture's: "" when equal, else what differs.
static func _compare(got: Image, w: int, h: int, pixels: Dictionary) -> String:
	if got.get_width() != w or got.get_height() != h:
		return "size %dx%d, expected %dx%d" % [got.get_width(), got.get_height(), w, h]
	var want: PackedByteArray = _unrle(pixels)
	var have: PackedByteArray = got.get_data()
	if want.size() != have.size():
		return "%d bytes, expected %d" % [have.size(), want.size()]
	var differ: int = 0
	var partial: int = 0
	var worst: int = 0
	var first: String = ""
	for at: int in range(0, want.size(), 4):
		var same: bool = true
		for k: int in 4:
			if want[at + k] != have[at + k]:
				same = false
				worst = maxi(worst, absi(int(want[at + k]) - int(have[at + k])))
		if not same:
			differ += 1
			if want[at + 3] != 0 and want[at + 3] != 255:
				partial += 1
			if first == "":
				var i: int = at >> 2
				first = " first at %d,%d: %s, expected %s" % [i % w, floori(float(i) / w), str(have.slice(at, at + 4)),
					str(want.slice(at, at + 4))]
	if differ == 0:
		return ""
	return "%d pixels differ (%d of them partly transparent), by up to %d;%s" % [differ, partial, worst, first]

func test_reference_renders() -> void:
	var cases: Array = Fixtures.load("text/renders")
	check(cases.size() > 50, "the renders fixture")
	var steps: int = 0
	for c: Variant in cases:
		var name: String = c["name"]
		var t: PixelText = null
		var calls: Array = c["steps"]
		var after: Array = c["after"]
		for k: int in calls.size():
			var call: Array = calls[k]
			match str(call[0]):
				"new":
					t = PixelText.new(_content(call[1]), _style(call[2]))
				"text":
					t.set_text(_content(call[1]))
				"style":
					t.set_style(_style(call[1]))
				"origin":
					if call.size() > 2:
						t.set_origin(call[1], call[2])
					else:
						t.set_origin(call[1])
			steps += 1
			var want: Dictionary = after[k]
			var at: String = "%s step %d (%s)" % [name, k, str(call[0])]
			check_bits(t.pad, Fixtures.num(want["pad"]), at + " pad")
			check_bits(t.text_width, Fixtures.num(want["textWidth"]), at + " textWidth")
			check_bits(t.text_height, Fixtures.num(want["textHeight"]), at + " textHeight")
			check_eq(t.canvas_width, float(want["cw"]), at + " canvas width")
			check_eq(t.canvas_height, float(want["ch"]), at + " canvas height")
			check_bits(t.pivot_x, Fixtures.num(want["px"]), at + " pivot x")
			check_bits(t.pivot_y, Fixtures.num(want["py"]), at + " pivot y")
			var diff: String = _compare(t.baked, int(want["cw"]), int(want["ch"]), want["pixels"])
			check(diff == "", "%s pixels: %s" % [at, diff])
		t.free()
	check(steps > 100, "every step replayed (%d)" % steps)

# --- The canvas's size, the shortcut, the style --------------------------------------------------------------------

func test_canvas_grows_first_then_shrinks_past_twice() -> void:
	var t: PixelText = PixelText.new("A")
	# 8 px of text: the canvas (1 x 1 at first) grows to 16 x 8, the least.
	check_eq([t.canvas_width, t.canvas_height], [16.0, 8.0])
	# 26 glyphs, 208 px: grown to 208 x 8.
	t.set_text("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
	check_eq([t.canvas_width, t.canvas_height], [208.0, 8.0])
	# Three lines of one glyph (28 px tall, 32 rounded up): grown first to 208 x 32, then 208 is past twice 16:
	# shrunk to 16 x 32.
	t.set_text("A\nB\nC")
	check_eq([t.canvas_width, t.canvas_height], [16.0, 32.0])
	# One wide line again: grown to 208 x 32, then 32 is past twice 8: shrunk to 208 x 8.
	t.set_text("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
	check_eq([t.canvas_width, t.canvas_height], [208.0, 8.0])
	# Half as wide (104 px, 112 rounded up): 208 is not past twice 112, so the canvas is kept.
	t.set_text("ABCDEFGHIJKLM")
	check_eq([t.canvas_width, t.canvas_height], [208.0, 8.0])
	check_bits(t.text_width, 104.0)
	t.free()

func test_set_text_with_the_same_spans_draws_nothing() -> void:
	var t: PixelText = PixelText.new([{"text": "AB", "color": "#ff0000"}])
	var before: Image = t.baked
	t.set_text([{"text": "AB", "color": "#ff0000"}])
	check(t.baked == before, "same spans: no redraw")
	t.set_text([{"text": "AB"}])
	check(t.baked != before, "another colour: redrawn")
	before = t.baked
	t.set_text("AB")
	check(t.baked == before, "a string is one span without a colour")
	t.free()

func test_style_is_read_only_and_keys_are_checked() -> void:
	var t: PixelText = PixelText.new("X", {"scale": 2})
	check_eq(t.style["scale"], 2)
	check_eq(t.style["glow_alpha"], 0.35)
	check(t.style.is_read_only(), "style() is read-only")
	var old: Dictionary = t.style
	t.set_style({"color": "#00ff00"})
	check(t.style != old and old["color"] == "#ffffff" and t.style["color"] == "#00ff00", "set_style makes a new style")
	expect_errors(1, func() -> void: t.set_style({"letterSpacing": 2}))
	t.free()

func test_set_origin_defaults_oy_to_ox() -> void:
	var t: PixelText = PixelText.new("ORIGIN", {"outline": "#000000"})
	t.set_origin(0.5)
	# pad 1, body 48 x 8: round(1 + 24), round(1 + 4).
	check_bits(t.pivot_x, 25.0)
	check_bits(t.pivot_y, 5.0)
	t.set_origin(1, 0)
	check_bits(t.pivot_x, 49.0)
	check_bits(t.pivot_y, 1.0)
	t.free()

# --- Canvas2D -----------------------------------------------------------------------------------------------------

func test_canvas_compositing() -> void:
	# fillRect at an alpha over fillRect (measured in Chromium: premultiplied round(c * a / 255), then
	# s + ((d * (256 - sa)) >> 8)), read back unpremultiplied.
	var c: Canvas2D = Canvas2D.new(2, 1)
	c.global_alpha = 168 / 255.0
	c.fill_style = "#a10000"
	c.fill_rect(0, 0, 2, 1)
	c.global_alpha = 78 / 255.0
	c.fill_style = "#fe0000"
	c.fill_rect(0, 0, 1, 1)
	var d: PackedByteArray = c.to_image().get_data()
	# Alpha: 78 + ((168 * 178) >> 8) = 194 (the exact 194.6 would round to 195).
	check_eq(d[3], 194)
	check_eq(d[7], 168)
	# An alpha outside [0, 1] and an unknown colour are ignored, as the canvas does.
	c.global_alpha = 2.0
	check_bits(c.global_alpha, 78 / 255.0)
	c.fill_style = "nonsense"
	check_eq(c.fill_style, "#fe0000")
	check_eq(Canvas2D.parse_color("#AbC"), PackedInt32Array([0xaa, 0xbb, 0xcc, 255]))
	check_eq(Canvas2D.parse_color("#12345678"), PackedInt32Array([0x12, 0x34, 0x56, 0x78]))
	check(Canvas2D.parse_color("#-12").is_empty(), "a sign is no hex digit")
	check_eq(Canvas2D.alpha_byte(0.3), 77)
	check_eq(Canvas2D.alpha_byte(0.25), 64)
	check_eq(Canvas2D.alpha_byte(0.3 * 0.35), 27)


# ------------------------------------------------------------------ snug (not the TS's)

func test_snug_letters_stand_one_pixel_clear_and_no_further() -> void:
	var font: PixelFont = PixelFont.pixel_font()
	for s: float in [1.0, 2.0, 3.0]:
		for pair: String in ["Co", "st", "ti", "pl", "le", "WI", "AV", "LT", "o.", "ll"]:
			var step: float = font.snug_step(pair[0], pair[1], s)
			# The nearest two inked pixels of the letters drawn so, in a row or corner to corner: exactly 1 px clear.
			var nearest: float = INF
			for y: int in 8:
				for x: int in 8:
					if not font.inked(pair[0], x, y):
						continue
					for y2: int in range(y - 1, y + 2):
						for x2: int in 8:
							if font.inked(pair[1], x2, y2):
								nearest = minf(nearest, step + x2 * s - (x + 1) * s)
			check_eq(nearest, 1.0, "%s at %.0fx" % [pair, s])
	check_eq([font.snug_step(" ", "a", 2.0), font.snug_step("a", " ", 2.0)], [16.0, 16.0], "a blank keeps its cell")
	check_eq([font.ink_columns("t"), font.ink_columns(" ")], [PackedInt32Array([1, 6]), PackedInt32Array([0, 7])], "the inked columns")


func test_a_snug_text_is_as_wide_as_its_ink_and_the_others_are_as_they_were() -> void:
	var t: PixelText = PixelText.new("Constantinople", {"scale": 2.0, "color": "#ffffff"})
	check_eq(t.text_width, 224.0, "a cell a letter")
	t.set_style({"snug": true})
	check_eq(t.text_width, 193.0, "set close")
	var lo: int = 9999
	var hi: int = -1
	for y: int in t.baked.get_height():
		for x: int in t.baked.get_width():
			if t.baked.get_pixel(x, y).a > 0.0:
				lo = mini(lo, x)
				hi = maxi(hi, x)
	check_eq([lo, hi], [0, 192], "from its first inked column to its last")
	# A first letter with a blank column before it (t) starts at the edge too.
	t.set_text("ton")
	lo = 9999
	hi = -1
	for y: int in t.baked.get_height():
		for x: int in t.baked.get_width():
			if t.baked.get_pixel(x, y).a > 0.0:
				lo = mini(lo, x)
				hi = maxi(hi, x)
	check_eq([lo, hi], [0, int(t.text_width) - 1], "from its first inked column to its last")
	# Two lines, centred: the shorter one in the middle of the longer.
	t.set_style({"align": "center"})
	t.set_text("Constantinople\nll")
	check_eq(t.text_width, 193.0, "as wide as the longer")
	t.set_style({"snug": false})
	check_eq(t.text_width, 224.0, "and back")
	t.set_text("")
	t.set_style({"snug": true})
	check_eq(t.text_width, 0.0, "no text")
	t.free()

