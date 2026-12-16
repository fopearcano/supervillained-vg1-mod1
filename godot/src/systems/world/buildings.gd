## Port of src/systems/world/buildings.ts
## Buildings bigger than a tile (the big Constantinople: the Great Church, the columns, the Hippodrome, the sea walls,
## the houses of many shapes; Venice and the Lido of 1202: San Marco, the palace, the campi's churches, the houses, the
## moored fleet, the camp's pavilions and the inside of Saint Mark's). Pure: the catalogue, where a map places them,
## the checks, and how one drawing is cut into depth-sorted columns.
##
## A building stands on a rectangle of '%' (Ground.Wall) tiles in the map's rows, so collision, BFS, the autopilot,
## the apron, the masonry edges and the Tiled round trip see a wall and need nothing new; a ship or a boat (`water`)
## stands on '~' (Ground.Deep) tiles instead, the water it floats on, which nothing walks on either. What it looks like
## is one drawing (`building_<kind>`: its zone's delivered drawing in the art bank, or, until one is delivered, a plain
## block labelled with its kind, core/assets/placeholders/building_art.gd), cut into 16 px columns: each column is its
## own entity sorted at its front edge, so Zampano walking round the building is drawn in front of it or behind it
## rightly (entities/building.gd, World). Wall blocks are not drawn on a footprint.
##
## The drawing of a footprint a x b (a along gx, b along gy) is (a + b) * 16 px wide, anchored at the footprint's front
## (bottom) vertex at the bottom of the image: anchorX = 16a, anchorY = h; a building `height` px tall stands in a frame
## h = height + 8 (a + b) (the footprint's diamond under it).
##
## Each kind belongs to one environment zone (`zone`, the art bank's zone whose `buildings` supplement draws it,
## core/assets/environment.ts): a stage places only its own zone's kinds (`building_problems`), and each zone's drawings
## are packed on a page of their own.
##
## Godot: the TS interfaces BuildingDef, BuildingPlacement, BuildingPiece and the `{ w, h, anchorX, anchorY }` and
## `{ i, j }` results are inner classes (`BuildingDef`, `BuildingPlacement`, `BuildingPiece`, `BuildingFrame`,
## `FootprintTile`), their numbers floats (game numbers, godot/CLAUDE.md rule 3: `(c + 16 * a) / 16` must not divide
## ints). A BuildingKind is a String. The catalogues are static Dictionaries (key order kept) of shared BuildingDefs, as
## the TS's `as const` objects: BUILDINGS holds the same objects as CITY_KINDS and VENICE_KINDS. The optional `landmark`
## and `water` are false when absent; `building_problems`'s optional zone is null when absent.
## `building_pieces` throws in the TS when the drawing is narrower than its footprint: here it logs that error and
## returns an empty list (rule 6; its caller, entities/building.gd, checks).
## Renamed (GDScript names): `isBuildingKind`, `buildingTexture`, `buildingFrame`, `blockFrame`, `footprintTiles`,
## `buildingProblems`, `buildingPieces` are `is_building_kind`, `building_texture`, `building_frame`, `block_frame`,
## `footprint_tiles`, `building_problems`, `building_pieces`; the members `anchorX`, `anchorY` are `anchor_x`,
## `anchor_y`. Not ported: JS's prototype lookups (a kind named like an Object.prototype member, which no map uses).
class_name Buildings
extends RefCounted

## The TS interface BuildingDef.
class BuildingDef extends RefCounted:
	## Footprint along gx (columns) and gy (rows).
	var a: float
	var b: float
	## How tall it stands above its footprint (px): the labelled block is drawn to it (a frame height + 8 (a + b)
	## tall), and scripts/city/plan.py and scripts/venice/ read it for the houses (their packers' tall and low rules, the
	## houses under a landmark's eaves). For the city: the heights of the removed code-drawn drawings (their frame's
	## height less the footprint's diamond, DECISIONS.md "Art from ChatGPT, maps by Claude"), so each block's frame is
	## the size its drawing's was. For Venice: the brief's wall + roof (docs/VENICE.md), the frame the drawing is asked
	## in (a delivered drawing should stand as tall).
	var height: float
	## A landmark (its block in the landmarks' warm tint), not a house (the cool one). False when absent.
	var landmark: bool
	## The environment zone whose buildings supplement draws it (`ch07_constantinople`, `ch03_venice`).
	var zone: String
	## A ship or a boat: its footprint is water ('~'), not wall ('%'). False when absent.
	var water: bool

	func _init(p_a: float, p_b: float, p_height: float, p_zone: String, p_landmark: bool = false,
			p_water: bool = false) -> void:
		a = p_a
		b = p_b
		height = p_height
		landmark = p_landmark
		zone = p_zone
		water = p_water

## The big Constantinople's zone.
const CITY_ZONE: String = "ch07_constantinople"
## Venice's and the Lido's zone (level 3; 4.1's quays share it).
const VENICE_ZONE: String = "ch03_venice"

static func L(a: float, b: float, height: float) -> BuildingDef:
	return BuildingDef.new(a, b, height, CITY_ZONE, true)

static func H(a: float, b: float, height: float) -> BuildingDef:
	return BuildingDef.new(a, b, height, CITY_ZONE)

## The big Constantinople's kinds (none is drawn yet: each shows as its labelled block).
static var CITY_KINDS: Dictionary[String, BuildingDef] = {
	"hagiaSophia": L(6, 6, 155),
	"hagiaEirene": L(4, 3, 126),
	"boukoleon": L(7, 3, 118),
	"palaceHall": L(4, 3, 44),
	"octagon": L(3, 3, 113),
	"pharos": L(2, 2, 163),
	"chalke": L(3, 2, 93),
	"justinianColumn": L(2, 2, 182),
	"milion": L(2, 2, 88),
	"senate": L(4, 2, 77),
	"porphyryColumn": L(2, 2, 168),
	"carvedColumn": L(2, 2, 168),
	"basilica": L(5, 2, 89),
	"quadrigaGate": L(3, 2, 117),
	"standSeats": L(2, 4, 76),
	"standArcade": L(2, 4, 76),
	"standEnd": L(4, 2, 76),
	"kathisma": L(2, 3, 103),
	"obelisk": L(1, 1, 111),
	"walledObelisk": L(1, 1, 121),
	"serpentColumn": L(1, 1, 57),
	"hercules": L(2, 2, 97),
	"pedestal": L(2, 2, 34),
	"tower": L(2, 2, 99),
	"curtainI": L(2, 1, 58),
	"curtainJ": L(1, 2, 58),
	"mosque": L(3, 2, 72),
	"niketasHouse": L(3, 2, 79),
	"aqueduct": L(3, 1, 95),
	"church": L(2, 2, 77),
	"church2": L(2, 2, 77),
	"church3": L(3, 3, 99),
	"h11a": H(1, 1, 45),
	"h11b": H(1, 1, 63),
	"h11c": H(1, 1, 80),
	"h11d": H(1, 1, 44),
	"h11e": H(1, 1, 66),
	"h11f": H(1, 1, 63),
	"h11g": H(1, 1, 45),
	"h11h": H(1, 1, 61),
	"h21a": H(2, 1, 45),
	"h21b": H(2, 1, 63),
	"h21c": H(2, 1, 44),
	"h21d": H(2, 1, 70),
	"h21e": H(2, 1, 45),
	"h21f": H(2, 1, 63),
	"h21g": H(2, 1, 45),
	"h12a": H(1, 2, 45),
	"h12b": H(1, 2, 63),
	"h12c": H(1, 2, 44),
	"h12d": H(1, 2, 65),
	"h12e": H(1, 2, 45),
	"h12f": H(1, 2, 63),
	"h12g": H(1, 2, 46),
	"h22a": H(2, 2, 47),
	"h22b": H(2, 2, 70),
	"h22c": H(2, 2, 70),
	"h22d": H(2, 2, 88),
	"h22e": H(2, 2, 48),
	"h22f": H(2, 2, 89),
	"h31a": H(3, 1, 45),
	"h31b": H(3, 1, 44),
	"h31c": H(3, 1, 65),
	"h31d": H(3, 1, 38),
	"h13a": H(1, 3, 45),
	"h13b": H(1, 3, 44),
	"h13c": H(1, 3, 66),
	"h13d": H(1, 3, 38),
	"h32a": H(3, 2, 87),
	"h32b": H(3, 2, 70),
	"h32c": H(3, 2, 79),
	"h32d": H(3, 2, 98),
	"h32e": H(3, 2, 45),
	"h23a": H(2, 3, 86),
	"h23b": H(2, 3, 69),
	"h23c": H(2, 3, 62),
	"h23d": H(2, 3, 84),
	"h23e": H(2, 3, 61),
	"warehouse": H(3, 2, 61),
	"warehouseJ": H(2, 3, 61),
	"low11a": H(1, 1, 21),
	"low11b": H(1, 1, 23),
	"low11c": H(1, 1, 19),
	"low11d": H(1, 1, 23),
	"low11e": H(1, 1, 17),
	"low11f": H(1, 1, 26),
	"low11g": H(1, 1, 21),
	"low21": H(2, 1, 22),
	"low21b": H(2, 1, 21),
	"low12": H(1, 2, 22),
	"low12b": H(1, 2, 26),
	"yard22": H(2, 2, 58),
	"yard22b": H(2, 2, 58),
}

## A Venetian landmark, house, ship or boat (its height the brief's wall + roof, px).
static func VL(a: float, b: float, height: float) -> BuildingDef:
	return BuildingDef.new(a, b, height, VENICE_ZONE, true)

static func VH(a: float, b: float, height: float) -> BuildingDef:
	return BuildingDef.new(a, b, height, VENICE_ZONE)

static func W(a: float, b: float, height: float) -> BuildingDef:
	return BuildingDef.new(a, b, height, VENICE_ZONE, true, true)

## Venice and the Lido in 1202 (level 3: the `venice`, `stMarks` and `lido` stages, content/maps/venicePlan.ts;
## docs/VENICE.md): the landmarks, the houses (`vh*` two storeys, `vl*` low: yard walls, sheds and boat-houses where a
## street lies behind them on screen), the ships and boats on the water (`...I` with their long axis along i, `...J`
## along j; the `...Dressed` ships are the fleet of the departure, 4.1), the camp on the Lido and the inside of Saint
## Mark's (`sm*`). None is drawn yet: each shows as its labelled block until the brief's drawings are delivered.
static var VENICE_KINDS: Dictionary[String, BuildingDef] = {
	"arsenaleGate": VL(4, 4, 64),
	"arsenaleShed": VL(4, 4, 36),
	"bragora": VL(3, 3, 48),
	"ospizioOrseolo": VL(5, 3, 24),
	"palazzoDucale": VL(6, 6, 72),
	"procuratia": VL(4, 4, 48),
	"procuratiaEnd": VL(4, 4, 48),
	"sanGeminiano": VL(4, 3, 40),
	"sanMarco": VL(6, 6, 88),
	"sanMarcoCampanile": VL(2, 2, 200),
	"sanMarcoCanonica": VL(6, 3, 48),
	"sanNicolo": VL(3, 5, 60),
	"sanNicoloCampanile": VL(2, 2, 120),
	"sanNicoloMonastery": VL(4, 4, 38),
	"sanZaccaria": VL(3, 4, 64),
	"vHullOnStocks": VL(4, 2, 36),
	"vh2x2b": VH(2, 2, 48),
	"vh2x3b": VH(2, 3, 48),
	"vh2x4a": VH(2, 4, 48),
	"vh2x4b": VH(2, 4, 48),
	"vh2x4c": VH(2, 4, 48),
	"vh3x3a": VH(3, 3, 56),
	"vh3x3b": VH(3, 3, 56),
	"vh4x2a": VH(4, 2, 48),
	"vh4x2b": VH(4, 2, 48),
	"vh4x2c": VH(4, 2, 48),
	"vl1x1a": VH(1, 1, 14),
	"vl1x1b": VH(1, 1, 22),
	"vl1x2a": VH(1, 2, 14),
	"vl1x2b": VH(1, 2, 22),
	"vl2x1a": VH(2, 1, 14),
	"vl2x1b": VH(2, 1, 22),
	"vl2x2a": VH(2, 2, 22),
	"vl2x2b": VH(2, 2, 14),
	"vl2x3a": VH(2, 3, 22),
	"vl3x2a": VH(3, 2, 22),
	"vl3x2b": VH(3, 2, 22),
	"vl3x3a": VH(3, 3, 22),
	"vDogeGalleyJ": W(1, 6, 60),
	"vGalleyI": W(6, 1, 56),
	"vGalleyIDressed": W(6, 1, 56),
	"vGalleyJ": W(1, 6, 56),
	"vGalleyJDressed": W(1, 6, 56),
	"vRoundShipI": W(5, 2, 92),
	"vRoundShipIDressed": W(5, 2, 92),
	"vRoundShipJ": W(2, 5, 92),
	"vRoundShipJDressed": W(2, 5, 92),
	"vTransportI": W(4, 2, 80),
	"vTransportIDressed": W(4, 2, 80),
	"vTransportJ": W(2, 4, 80),
	"vTransportJDressed": W(2, 4, 80),
	"vBargeI": W(3, 1, 14),
	"vBargeJ": W(1, 3, 14),
	"vBannerBlue": VL(1, 1, 64),
	"vBannerGreen": VL(1, 1, 64),
	"vBannerRed": VL(1, 1, 64),
	"vCouncilAwning": VL(3, 2, 26),
	"vLandingShed": VL(3, 2, 26),
	"vMarketBooth": VL(3, 2, 26),
	"vPavilionA": VL(2, 2, 44),
	"vPavilionB": VL(2, 2, 40),
	"smAmbo": VL(2, 2, 40),
	"smApse": VL(6, 3, 104),
	"smCiborium": VL(2, 2, 64),
	"smCutS": VL(2, 4, 16),
	"smCutW": VL(4, 2, 16),
	"smCutW3": VL(3, 2, 16),
	"smPier": VL(1, 1, 72),
	"smPierCut": VL(1, 1, 16),
	"smScreen": VL(4, 1, 16),
	"smWallE": VL(4, 2, 112),
	"smWallN": VL(2, 4, 112),
}

## Every building a map can place, every zone's (a key is unique across zones: tests/venicePlan.test.ts).
static var BUILDINGS: Dictionary[String, BuildingDef] = _all_kinds()

## The TS's `{ ...CITY_KINDS, ...VENICE_KINDS }`: the same objects, the city's first.
static func _all_kinds() -> Dictionary[String, BuildingDef]:
	var out: Dictionary[String, BuildingDef] = {}
	for k: String in CITY_KINDS:
		out[k] = CITY_KINDS[k]
	for k: String in VENICE_KINDS:
		out[k] = VENICE_KINDS[k]
	return out

static func is_building_kind(kind: String) -> bool:
	return BUILDINGS.has(kind)

## The texture name of a building's whole drawing.
static func building_texture(kind: String) -> String:
	return "building_%s" % kind

## Where a map puts a building: (i, j) is the footprint's back (top) corner tile.
class BuildingPlacement extends RefCounted:
	var kind: String
	var i: float
	var j: float

	func _init(p_kind: String, p_i: float, p_j: float) -> void:
		kind = p_kind
		i = p_i
		j = p_j

## The TS's `{ w, h, anchorX, anchorY }` of `building_frame` and `block_frame`.
class BuildingFrame extends RefCounted:
	var w: float
	var h: float
	var anchor_x: float
	var anchor_y: float

	func _init(p_w: float, p_h: float, p_anchor_x: float, p_anchor_y: float) -> void:
		w = p_w
		h = p_h
		anchor_x = p_anchor_x
		anchor_y = p_anchor_y

## The drawing's size and anchor for a footprint and a height (the art contract).
static func building_frame(def: BuildingDef, h: float) -> BuildingFrame:
	return BuildingFrame.new((def.a + def.b) * 16, h, def.a * 16, h)

## The frame of a building as tall as the catalogue says (its labelled block's).
static func block_frame(def: BuildingDef) -> BuildingFrame:
	return building_frame(def, def.height + 8 * (def.a + def.b))

## The TS's `{ i, j }` of `footprint_tiles`.
class FootprintTile extends RefCounted:
	var i: float
	var j: float

	func _init(p_i: float, p_j: float) -> void:
		i = p_i
		j = p_j

## Every tile a placement covers, row-major.
static func footprint_tiles(p: BuildingPlacement) -> Array[FootprintTile]:
	var d: BuildingDef = BUILDINGS[p.kind]
	var out: Array[FootprintTile] = []
	var j: float = p.j
	while j < p.j + d.b:
		var i: float = p.i
		while i < p.i + d.a:
			out.append(FootprintTile.new(i, j))
			i += 1
		j += 1
	return out

## What is wrong with a map's buildings (empty when nothing): each one inside the map, on '%' tiles only (rows[j][i]),
## a ship or a boat (`water`) on '~' tiles only, no two on the same tile, and, given the stage's environment zone
## (a String; null: none given), every kind of that zone (a zone's bank draws only its own).
static func building_problems(rows: PackedStringArray, placements: Array[BuildingPlacement],
		zone: Variant = null) -> Array[String]:
	var problems: Array[String] = []
	var taken: Dictionary[String, int] = {}
	for n: int in placements.size():
		var p: BuildingPlacement = placements[n]
		if not is_building_kind(p.kind):
			problems.append("#%d: unknown building '%s'" % [n, p.kind])
			continue
		var d: BuildingDef = BUILDINGS[p.kind]
		var at: String = "#%d %s at (%s, %s)" % [n, p.kind, JsNumber.to_str(p.i), JsNumber.to_str(p.j)]
		if zone != null and d.zone != zone:
			problems.append("%s: a %s building on a %s stage" % [at, d.zone, str(zone)])
		var ground: String = "~" if d.water else "%"
		for t: FootprintTile in footprint_tiles(p):
			var ch: Variant = _tile_char(rows, t.i, t.j)
			var tile: String = "(%s, %s)" % [JsNumber.to_str(t.i), JsNumber.to_str(t.j)]
			if ch == null:
				problems.append("%s: tile %s is outside the map" % [at, tile])
			elif ch != ground:
				problems.append("%s: tile %s is '%s', not '%s'" % [at, tile, ch, ground])
			var key: String = "%s,%s" % [JsNumber.to_str(t.i), JsNumber.to_str(t.j)]
			if taken.has(key):
				problems.append("%s overlaps #%d on %s" % [at, taken[key], tile])
			else:
				taken[key] = n
	return problems

## The TS's `rows[t.j]?.[t.i]`: the character, or null (undefined) where there is none (an index that is negative,
## fractional or past the end).
static func _tile_char(rows: PackedStringArray, i: float, j: float) -> Variant:
	if j < 0 or j != floorf(j) or j >= rows.size():
		return null
	var row: String = rows[int(j)]
	if i < 0 or i != floorf(i) or i >= row.length():
		return null
	return row[int(i)]

## One column of a building's drawing: an entity of its own.
class BuildingPiece extends RefCounted:
	## The columns of the drawing it shows (px, in the drawing).
	var x0: float
	var x1: float
	## Where it is sorted (grid): its front edge, pulled back; its screen point is a whole px.
	var gx: float
	var gy: float
	## Its anchor in its own piece of the drawing (px), so it draws where the whole drawing would.
	var anchor_x: float
	var anchor_y: float

	func _init(p_x0: float, p_x1: float, p_gx: float, p_gy: float, p_anchor_x: float, p_anchor_y: float) -> void:
		x0 = p_x0
		x1 = p_x1
		gx = p_gx
		gy = p_gy
		anchor_x = p_anchor_x
		anchor_y = p_anchor_y

## Depth taken off a column's front edge (tiles of gx + gy): 6 px up on screen.
const BUILDING_BACKOFF: float = 0.75

## Cuts the drawing (w x h, anchored at the front vertex) of a building whose back corner is tile (i0, j0) into a + b
## columns of 16 px. Column k is sorted at the point of the footprint's front edge under its middle (the +j face left of
## the front vertex, the +i face right of it), pulled back by BUILDING_BACKOFF but never past the middle of the column,
## so the dog in front of a face is drawn over it and the dog behind the building under it. The two end columns also
## take whatever the drawing has beyond the side vertices. A drawing narrower than its footprint (the TS throws) logs
## an error and gives no piece.
static func building_pieces(i0: float, j0: float, def: BuildingDef, w: float, h: float) -> Array[BuildingPiece]:
	var a: float = def.a
	var b: float = def.b
	var anchor_x: float = 16 * a
	var anchor_y: float = h
	if w < 16 * (a + b):
		push_error("building drawing narrower than its footprint")
		return []
	var fx: float = i0 + a
	var fy: float = j0 + b
	var n: float = a + b
	var pieces: Array[BuildingPiece] = []
	var k: float = 0.0
	while k < n:
		var dx0: float = -anchor_x if k == 0 else 16 * (k - a)
		var dx1: float = w - anchor_x if k == n - 1 else 16 * (k - a + 1)
		var c: float = 16 * (k - a) + 8  # the column's middle, px from the front vertex
		var front_x: float
		var front_y: float
		if c < 0:
			front_x = fx + c / 16
			front_y = fy
		else:
			front_x = fx
			front_y = fy - c / 16
		var t: float = (c + 16 * a) / 16  # px from the left vertex, in tiles
		var back_x: float
		var back_y: float
		if t < b:
			back_x = i0
			back_y = fy - t
		else:
			back_x = i0 + (t - b)
			back_y = j0
		var depth: float = front_x + front_y - (back_x + back_y)
		# A multiple of 1/16 of a tile along (-1, -1) keeps the sort point on whole screen px.
		var off: float = floorf((JsMath.min(BUILDING_BACKOFF, depth / 2) / 2) * 16) / 16
		var gx: float = front_x - off
		var gy: float = front_y - off
		var sx: float = (gx - gy - (fx - fy)) * 16
		var sy: float = (gx + gy - (fx + fy)) * 8
		pieces.append(BuildingPiece.new(anchor_x + dx0, anchor_x + dx1, gx, gy, anchor_x + sx - (anchor_x + dx0),
			anchor_y + sy))
		k += 1
	return pieces
