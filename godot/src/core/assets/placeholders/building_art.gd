## Port of src/core/assets/placeholders/buildingArt.ts
## A building the art bank does not draw (systems/world/buildings.gd), as a plain labelled block: a block-out until its
## drawing is delivered (DECISIONS.md, "Art from ChatGPT, maps by Claude"). The footprint's diamond extruded to the
## catalogue's height, in the buildings' frame contract ((a + b) * 16 px wide, h = height + 8 (a + b), anchored at the
## footprint's front vertex at the bottom: anchorX = 16a, anchorY = h), so it hides, fades and leaves in sight what a
## drawing of that height would. Flat faces only (a light top, a mid left (+j) face, a darker right (+i) face, a 1 px
## dark outline round it and along the top's front edges), landmarks in a warm tint, houses in a cool one, ships and
## boats in an ochre one (level 3's banners each in its own: `BLOCK_TINTS`), and the kind's name written on its front
## in the game's pixel font (`block_label`; some of level 3's on the face or the roof a block in front leaves in sight:
## `LabelPlace`): no texture, no windows, no detail. Every column stands on the footprint's front edge (the ground
## tiles' own rows), so no ground shows where he cannot walk.
##
## Godot: the one drawing the port makes at run time (godot/CLAUDE.md, rule 10): the live placeholder of any building
## the bank does not deliver, drawn into a PixelBuffer (core/assets/pixel_buffer.gd) exactly as the TS draws it
## (godot/tests/unit/test_buildings.gd compares every kind's pixels with the TS's). The TS interfaces and object
## results are inner classes: `LabelFont`, `BlockTint`, `BlockColumn`, `BlockLabel`, `LabelLine`, `LabelPlace` (its
## optional `cols` empty when absent, `stack` false when absent), `LabelLayout` (layoutLabel's `{ lines, text }`).
## A font is any object with `advance`, `cell_h` and `inked(ch, x, y)`, read dynamically (the TS's LabelFont and
## `Pick<LabelFont, ...>`): PixelFont (core/render/text/pixel_font.gd, the TS's `pixelFont()`) is one, a test's
## stand-in extends `LabelFont`. A Venetian label table's entry is found with `has` (the TS's truthiness: an empty
## list of words is truthy in JS, falsy in GDScript). Not ported: JS's prototype lookups (a kind named like an
## Object.prototype member, which no map uses).
## Renamed (GDScript names): `blockTint`, `blockColumn`, `labelWords`, `blockLabel`, `labelLines`, `roofLines`,
## `wrapLabel`, `layoutLabel`, `drawBuildingPlaceholder` are `block_tint`, `block_column`, `label_words`, `block_label`,
## `label_lines`, `roof_lines`, `wrap_label`, `layout_label`, `draw_building_placeholder`; the module's `VENICE_TINTS`,
## `VENICE_LABELS`, `VENICE_LABEL_AT`, `houseAt`, `labelSpan`, `lineAt`, `wordsWritten` are `_VENICE_TINTS`,
## `_VENICE_LABELS`, `_VENICE_LABEL_AT`, `_house_at`, `_label_span` (its `{ lo, hi }` a two-number array), `_line_at`,
## `_words_written`; the font's `cellH` is `cell_h`.
class_name BuildingArt
extends RefCounted

## The glyphs the label is written in: a monospace 1-bit font, the game's own (`PixelFont`,
## core/render/text/pixel_font.gd). `inked` says whether pixel (x, y) of a character's cell is set.
## (The TS interface: any object with these members is a font here; this class is the base of a stand-in.)
class LabelFont extends RefCounted:
	## Px per glyph (the cell's width, its last column the spacing).
	var advance: float
	## The cell's height.
	var cell_h: float

	func _init(p_advance: float, p_cell_h: float) -> void:
		advance = p_advance
		cell_h = p_cell_h

	func inked(_ch: String, _x: float, _y: float) -> bool:
		return false

## A block's four flat colours ('#rrggbb').
class BlockTint extends RefCounted:
	var top: String
	var left: String
	var right: String
	var ink: String

	func _init(p_top: String, p_left: String, p_right: String, p_ink: String) -> void:
		top = p_top
		left = p_left
		right = p_right
		ink = p_ink

## The blocks' flat colours, the same in every zone and bank: a landmark warm, a house cool, a ship or a boat on the
## water (`BuildingDef.water`) a muted ochre, so the fleet on the Molo does not stand out as the Basilica does; the
## Lido camp's three banners (a pole and a pennant, 1 x 1 and as tall as a house) each in its pennant's colour, so they
## do not read as stone pillars.
static var BLOCK_TINTS: Dictionary[String, BlockTint] = {
	"landmark": BlockTint.new("#eadbc0", "#c9a982", "#9a7a58", "#2a1d14"),
	"house": BlockTint.new("#d5dde5", "#a3b1bf", "#738393", "#1a222b"),
	"ship": BlockTint.new("#d6cd94", "#aa9f5e", "#7b723f", "#24200f"),
	"bannerRed": BlockTint.new("#eab3aa", "#c96a5e", "#91433a", "#2b1210"),
	"bannerBlue": BlockTint.new("#b9c6ec", "#7088c9", "#4a5c96", "#11172b"),
	"bannerGreen": BlockTint.new("#b7dcb0", "#6fa866", "#4a7743", "#122410"),
}

## Level 3's kinds in a tint of their own (BLOCK_TINTS).
const _VENICE_TINTS: Dictionary[String, String] = {
	"vBannerRed": "bannerRed",
	"vBannerBlue": "bannerBlue",
	"vBannerGreen": "bannerGreen",
}

## The tint of a kind's block.
static func block_tint(def: Buildings.BuildingDef, kind: String = "") -> BlockTint:
	var own: String = _VENICE_TINTS.get(kind, "") if def.zone == Buildings.VENICE_ZONE else ""
	if own != "":
		return BLOCK_TINTS[own]
	return BLOCK_TINTS["ship"] if def.water else (BLOCK_TINTS["landmark"] if def.landmark else BLOCK_TINTS["house"])

## One column of a block: its first row, the last row of its top face, its last row (the footprint's front edge).
class BlockColumn extends RefCounted:
	var top: float
	var eaves: float
	var foot: float

	func _init(p_top: float, p_eaves: float, p_foot: float) -> void:
		top = p_top
		eaves = p_eaves
		foot = p_foot

## Column x of a block, in frame rows. The footprint's edges are drawn as the ground tiles draw theirs (two px per row,
## the 32 x 16 diamond's own steps), the top face the same diamond `height` px higher.
static func block_column(def: Buildings.BuildingDef, x: float) -> BlockColumn:
	var a: float = def.a
	var b: float = def.b
	var height: float = def.height
	var h: float = Buildings.block_frame(def).h
	var foot: float = h - 1 - floorf((16 * a - 1 - x) / 2) if x < 16 * a else h - 1 - floorf((x - 16 * a) / 2)
	var back: float = h - 8 * (a + b) + (floorf((16 * b - 1 - x) / 2) if x < 16 * b else floorf((x - 16 * b) / 2))
	return BlockColumn.new(back - height, foot - height, foot)

## /([a-z0-9])([A-Z])/g: a capital after a small letter or a digit starts a word.
static var _camel: RegEx = RegEx.create_from_string("([a-z0-9])([A-Z])")

## A kind's name as its label reads: its words (a capital starts one), in capitals.
static func label_words(kind: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(_camel.sub(kind, "$1 $2", true).to_upper().split(" "))
	return out

## Venetian kinds whose name would not read on its block: said in words that fit it (a campanile's seven glyphs a line,
## a tent's; San Nicolo's church ABBEY on the five glyphs of its front its bell tower leaves, its monastery CLOISTER and
## San Geminiano CHURCH on the part of their roofs that shows, the Arsenale's shed SHED; a banner's word down its pole),
## or none on a block too thin or too low for a word (a pier, Saint Mark's cut-down walls, a barge).
const _VENICE_LABELS: Dictionary[String, Array] = {
	"sanMarcoCampanile": ["SAN", "MARCO", "BELL", "TOWER"],
	"sanNicoloCampanile": ["SAN", "NICOLO", "BELL", "TOWER"],
	"sanNicolo": ["ABBEY"],
	"sanNicoloMonastery": ["CLOISTER"],
	"sanGeminiano": ["CHURCH"],
	"arsenaleShed": ["SHED"],
	"ospizioOrseolo": ["OSPIZIO"],
	"vCouncilAwning": ["COUNCIL"],
	"vLandingShed": ["LANDING"],
	"vMarketBooth": ["MARKET"],
	"vPavilionA": ["TENT"],
	"vPavilionB": ["TENT"],
	"smCiborium": ["ALTAR"],
	"vBannerBlue": ["FLAG"],
	"vBannerGreen": ["FLAG"],
	"vBannerRed": ["FLAG"],
	"vBargeI": [],
	"vBargeJ": [],
	"smPier": [],
	"smPierCut": [],
	"smCutS": [],
	"smCutW": [],
	"smCutW3": [],
	"smScreen": [],
}

## Level 3's blocks whose label would not show where it is written by default (round the front corner), because a
## block stands in front of it there (STORY_MAPS; tests/venicePlan.test.ts holds every label whole or wholly out of
## sight where it stands, the camera going past a stage's top by the HUD's band and a margin, CAMERA.STORY_TOP_REACH):
## written on the face or the roof that shows (LabelPlace).
## Every house's HOUSE is on its roof (`_house_at`).
static var _VENICE_LABEL_AT: Dictionary[String, LabelPlace] = {
	# The Basilica's front on the Piazza, left of its bell tower (which stands before its corner).
	"sanMarco": LabelPlace.new("wall", [0.0, 4.0]),
	# San Nicolo's front (+j), left of its bell tower, whose corner is the church's.
	"sanNicolo": LabelPlace.new("wall", [0.0, 3.0]),
	# Behind the church: the part of its roof left of the church's.
	"sanNicoloMonastery": LabelPlace.new("roof", [0.0, 5.0]),
	# Its walls behind the houses before it: the middle of its roof, between them and the gate.
	"arsenaleShed": LabelPlace.new("roof", [1.0, 5.0]),
	# Their walls behind houses, the next arcade, the yards' walls: their roofs.
	"sanGeminiano": LabelPlace.new("roof"),
	"bragora": LabelPlace.new("roof"),
	"ospizioOrseolo": LabelPlace.new("roof"),
	"procuratia": LabelPlace.new("roof"),
	"procuratiaEnd": LabelPlace.new("roof"),
	"vPavilionA": LabelPlace.new("roof"),
	"vPavilionB": LabelPlace.new("roof"),
	# A 1 x 1 pole: its word down it.
	"vBannerBlue": LabelPlace.new("wall", [], true),
	"vBannerGreen": LabelPlace.new("wall", [], true),
	"vBannerRed": LabelPlace.new("wall", [], true),
}

## A house's label: on its roof, which the next house in the row leaves in sight more often than its front.
static var _house_at: LabelPlace = LabelPlace.new("roof")

## blockLabel's result: the words, whether they are written whole, and where (null: round the front corner).
class BlockLabel extends RefCounted:
	var words: Array[String]
	var whole: bool
	var at: LabelPlace

	func _init(p_words: Array[String], p_whole: bool, p_at: LabelPlace = null) -> void:
		words = p_words
		whole = p_whole
		at = p_at

## /^vh\d/, /^vl\d/: a two-storey Venetian house, a low one.
static var _vh: RegEx = RegEx.create_from_string("^vh\\d")
static var _vl: RegEx = RegEx.create_from_string("^vl\\d")
## /^(v|sm)(?=[A-Z])/: the zone's prefix; /([A-Z])([A-Z][a-z])/g: a word after a one-letter one;
## /^[A-Z]\d*$/: a variant or orientation letter.
static var _prefix: RegEx = RegEx.create_from_string("^(v|sm)(?=[A-Z])")
static var _caps: RegEx = RegEx.create_from_string("([A-Z])([A-Z][a-z])")
static var _letter: RegEx = RegEx.create_from_string("^[A-Z]\\d*$")

## The words on a kind's block. The big city's: its name's (`label_words`). Level 3's (VENICE_ZONE) read as names, not
## codes: the zone's prefix (`v`, `sm`) and the variant and orientation letters (A, B, C; I, J; N, E, S, W) left off, a
## two-storey house HOUSE, a low one (a yard wall, a shed, a boat-house) none, a few in words of their own
## (_VENICE_LABELS); written in whole words (`wrap_label`, `whole`), and, where a block in front would hide them, where
## they show (`at`, _VENICE_LABEL_AT).
static func block_label(kind: String, def: Buildings.BuildingDef) -> BlockLabel:
	if def.zone != Buildings.VENICE_ZONE:
		return BlockLabel.new(label_words(kind), false)
	var at: LabelPlace = _VENICE_LABEL_AT.get(kind, null)
	if at == null and _vh.search(kind) != null:
		at = _house_at
	if _vh.search(kind) != null:
		return _label(["HOUSE"], at)
	if _vl.search(kind) != null:
		return _label([], at)
	if _VENICE_LABELS.has(kind):
		return _label(_VENICE_LABELS[kind], at)
	var text: String = _prefix.sub(kind, "", false)
	text = _camel.sub(text, "$1 $2", true)
	text = _caps.sub(text, "$1 $2", true)
	var words: Array[String] = []
	for w: String in text.to_upper().split(" "):
		if _letter.search(w) == null:
			words.append(w)
	return _label(words, at)

## blockLabel's `label(words)`: a copy of the words, whole, and the place when there is one.
static func _label(words: Array, at: LabelPlace) -> BlockLabel:
	var copy: Array[String] = []
	copy.assign(words)
	return BlockLabel.new(copy, true, at)

## A line of the label: its first row, the columns it may use (x0 to x1, inclusive) and how many glyphs fit.
class LabelLine extends RefCounted:
	var y: float
	var x0: float
	var x1: float
	var fits: float

	func _init(p_y: float, p_x0: float, p_x1: float, p_fits: float) -> void:
		y = p_y
		x0 = p_x0
		x1 = p_x1
		fits = p_fits

## Where a block's label is written: on its walls (`wall`: from the front corner's eaves down, the default) or on its
## roof (`roof`: the top face, the lines round its middle row), and within which of its 16 px columns (`cols`: [from,
## to), the columns the engine cuts the block into and sorts each at its own front edge, `building_pieces`; 0 at the
## left vertex, the +j face's 0 to a, the +i face's a to a + b; empty when absent). A label kept to some columns keeps a
## blank px inside them too, so the outline of a block standing in front of the others does not touch it.
class LabelPlace extends RefCounted:
	var on: String
	var cols: Array[float] = []
	## One glyph a line, down a block too thin for its word across it (a banner's pole).
	var stack: bool

	func _init(p_on: String, p_cols: Array = [], p_stack: bool = false) -> void:
		on = p_on
		cols.assign(p_cols)
		stack = p_stack

## The px columns a label may use: a blank px inside the outline (and inside its `cols`): [lo, hi].
static func _label_span(def: Buildings.BuildingDef, at: LabelPlace) -> PackedFloat64Array:
	var w: float = Buildings.block_frame(def).w
	var c0: float = 0.0
	var c1: float = def.a + def.b
	if at != null and not at.cols.is_empty():
		c0 = at.cols[0]
		c1 = at.cols[1]
	return PackedFloat64Array([JsMath.max(2.0, 16 * c0 + 1), JsMath.min(w - 3, 16 * c1 - 2)])

## The line at row y: the run of columns from lo to hi whose face holds rows y to last with a blank px round them.
static func _line_at(def: Buildings.BuildingDef, font: Object, y: float, lo: float, hi: float, roof: bool) -> LabelLine:
	var last: float = y + font.cell_h - 1
	var x0: float = -1.0
	var x1: float = -1.0
	var x: float = lo
	while x <= hi:
		var c: BlockColumn = block_column(def, x)
		var ok: bool = (c.top <= y - 2 and c.eaves >= last + 2) if roof else (c.eaves <= y - 2 and c.foot >= last + 2)
		if not ok:
			# On the roof the face is convex: a run once begun ends at the first column out of it.
			if roof and x0 >= 0:
				break
		else:
			if x0 < 0:
				x0 = x
			x1 = x
		x += 1
	return null if x0 < 0 else LabelLine.new(y, x0, x1, floorf((x1 - x0 + 2) / font.advance))

## The label's lines on a block's front: the walls below the top face, a blank px inside the outline all round, a
## blank row between lines. Each line keeps to the columns whose walls hold its whole height (round the front corner,
## where the walls stand lowest), as many as there are rows. `at` keeps them to some of its columns (LabelPlace; on the
## walls: `roof_lines` for a roof).
static func label_lines(def: Buildings.BuildingDef, font: Object, at: LabelPlace = null) -> Array[LabelLine]:
	var h: float = Buildings.block_frame(def).h
	var span: PackedFloat64Array = _label_span(def, at)
	var lines: Array[LabelLine] = []
	var y: float = h - def.height + 1
	while y + font.cell_h - 1 <= h - 3:
		var line: LabelLine = _line_at(def, font, y, span[0], span[1], false)
		if line == null:
			break
		lines.append(line)
		y += font.cell_h + 1
	return lines

## `n` lines of a label on a block's roof (the top face), a blank row between them, the block round their middle row
## the top face's own; each line the run of columns (within `at.cols`) where the face holds its whole height with a
## blank px round it. Empty when n lines do not fit.
static func roof_lines(def: Buildings.BuildingDef, font: Object, n: int, at: LabelPlace = null) -> Array[LabelLine]:
	var span: PackedFloat64Array = _label_span(def, at)
	var tall: float = n * font.cell_h + (n - 1)
	var y0: float = 4 * (def.a + def.b) - floorf(tall / 2)
	var lines: Array[LabelLine] = []
	for k: int in n:
		var line: LabelLine = _line_at(def, font, y0 + k * (font.cell_h + 1), span[0], span[1], true)
		if line == null:
			return []
		lines.append(line)
	return lines

## The words laid on lines that hold `fits[k]` glyphs each: as many words as fit on a line, a word longer than a line
## broken across lines (the rest of it on a line of its own); what does not fit is left off (a small block shows the
## start of its name). `whole`: a word is never broken; one longer than its line is cut short with a dot ("MONAST."),
## or, on a line of under six glyphs, left for the next line.
static func wrap_label(words: Array[String], fits: Array[float], whole: bool = false) -> Array[String]:
	var queue: Array[String] = words.duplicate()
	var out: Array[String] = []
	## queue[0] is the rest of a word broken at the end of the line before.
	var rest: bool = false
	for cap: float in fits:
		if queue.is_empty():
			break
		var line: String = ""
		while not queue.is_empty():
			var word: String = queue[0]
			if ((line.length() + 1) if line != "" else 0) + word.length() <= cap:
				line = "%s %s" % [line, word] if line != "" else word
				queue.pop_front()
				if rest:
					rest = false
					break
			else:
				if whole:
					if line == "" and cap >= 6:
						line = "%s." % word.substr(0, int(cap - 1))
						queue.pop_front()
					break
				if line == "" and cap > 0:
					line = word.substr(0, int(cap))
					queue[0] = word.substr(int(cap))
					rest = true
				break
		out.append(line)
	while not out.is_empty() and out[out.size() - 1] == "":
		out.pop_back()
	return out

## How many of the words a label's text writes whole (a word cut short with a dot is not).
static func _words_written(text: Array[String]) -> int:
	var n: int = 0
	for t: String in " ".join(PackedStringArray(text)).split(" "):
		if t != "" and not t.ends_with("."):
			n += 1
	return n

## layoutLabel's result: the lines and the text on each.
class LabelLayout extends RefCounted:
	var lines: Array[LabelLine]
	var text: Array[String]

	func _init(p_lines: Array[LabelLine], p_text: Array[String]) -> void:
		lines = p_lines
		text = p_text

## The `fits` of some lines (the TS's `lines.map((l) => l.fits)`).
static func _fits(lines: Array[LabelLine]) -> Array[float]:
	var out: Array[float] = []
	for l: LabelLine in lines:
		out.append(l.fits)
	return out

## A kind's label laid out on its block: the lines (`label_lines`, on a roof `roof_lines`, as few as hold all its
## words) and the text on each (`wrap_label`).
static func layout_label(kind: String, def: Buildings.BuildingDef, font: Object) -> LabelLayout:
	var label: BlockLabel = block_label(kind, def)
	if label.at != null and label.at.stack:
		# One glyph a line: the whole word, or none.
		var stacked: Array[LabelLine] = label_lines(def, font, label.at)
		var glyphs: Array[String] = []
		for ch: String in " ".join(PackedStringArray(label.words)):
			glyphs.append(ch)
		var ok: bool = glyphs.size() <= stacked.size()
		if ok:
			for l: LabelLine in stacked.slice(0, glyphs.size()):
				if not (l.fits >= 1):
					ok = false
					break
		return LabelLayout.new(stacked, glyphs if ok else ([] as Array[String]))
	if label.at == null or label.at.on != "roof":
		var lines: Array[LabelLine] = label_lines(def, font, label.at)
		return LabelLayout.new(lines, wrap_label(label.words, _fits(lines), label.whole))
	var best: LabelLayout = LabelLayout.new([], [])
	for n: int in range(1, 4):
		var roof: Array[LabelLine] = roof_lines(def, font, n, label.at)
		if roof.is_empty():
			break
		var text: Array[String] = wrap_label(label.words, _fits(roof), label.whole)
		if _words_written(text) > _words_written(best.text):
			best = LabelLayout.new(roof, text)
		if _words_written(text) == label.words.size():
			break
	return best

## The labelled block of a building kind the bank does not draw (its label left off without a font: null).
static func draw_building_placeholder(kind: String, def: Buildings.BuildingDef, font: Object = null) -> PixelBuffer:
	var frame: Buildings.BuildingFrame = Buildings.block_frame(def)
	var w: float = frame.w
	var h: float = frame.h
	var pb: PixelBuffer = PixelBuffer.new(int(w), int(h))
	var tint: BlockTint = block_tint(def, kind)
	var top: int = ColorUtil.rgba(tint.top)
	var left: int = ColorUtil.rgba(tint.left)
	var right: int = ColorUtil.rgba(tint.right)
	var ink: int = ColorUtil.rgba(tint.ink)
	var x: float = 0.0
	while x < w:
		var c: BlockColumn = block_column(def, x)
		var wall: int = left if x < 16 * def.a else right
		var y: float = c.top
		while y <= c.foot:
			var edge: bool = x == 0 or x == w - 1 or y == c.top or y == c.eaves or y == c.foot
			pb.set_px(x, y, ink if edge else (top if y < c.eaves else wall))
			y += 1
		x += 1
	if font == null:
		return pb
	var layout: LabelLayout = layout_label(kind, def, font)
	for k: int in layout.text.size():
		var s: String = layout.text[k]
		var line: LabelLine = layout.lines[k]
		var lx: float = line.x0 + floorf((line.x1 - line.x0 + 2 - s.length() * font.advance) / 2)
		for n: int in s.length():
			var gy: float = 0.0
			while gy < font.cell_h:
				var gx: float = 0.0
				while gx < font.advance:
					var px: float = lx + n * font.advance + gx
					if px >= line.x0 and px <= line.x1 and font.inked(s[n], gx, gy):
						pb.set_px(px, line.y + gy, ink)
					gx += 1
				gy += 1
	return pb
