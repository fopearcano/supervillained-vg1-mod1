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
## Since phase 16 the catalogue is data, godot/data/buildings.json (`CITY_KINDS`, `VENICE_KINDS`: each kind
## `{a, b, height, landmark?, zone, water?}` in the TS's order), the one source the game and the tools read
## (scripts/city/plan.py, scripts/venice/catalogue.py, scripts/shared/tables.ts); the TS's `L`, `H`, `VL`, `VH` and `W`
## helpers wrote the same objects.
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

## The catalogue's data file (from phase 16 the source of the catalogue: see the header).
const DATA: String = "res://data/buildings.json"

## The big Constantinople's kinds (none is drawn yet: each shows as its labelled block).
static var CITY_KINDS: Dictionary[String, BuildingDef] = _kinds("CITY_KINDS")

## Venice and the Lido in 1202 (level 3: the `venice`, `stMarks` and `lido` stages, content/maps/venicePlan.ts;
## docs/VENICE.md): the landmarks, the houses (`vh*` two storeys, `vl*` low: yard walls, sheds and boat-houses where a
## street lies behind them on screen), the ships and boats on the water (`...I` with their long axis along i, `...J`
## along j; the `...Dressed` ships are the fleet of the departure, 4.1), the camp on the Lido and the inside of Saint
## Mark's (`sm*`). None is drawn yet: each shows as its labelled block until the brief's drawings are delivered.
static var VENICE_KINDS: Dictionary[String, BuildingDef] = _kinds("VENICE_KINDS")

## One table of the catalogue's data file, each kind a BuildingDef in the file's order (the TS's `L(a, b, height)` is
## `{a, b, height, landmark: true, zone}`, `W(...)` adds `water: true`); a missing or broken table logs an error and gives
## none.
static func _kinds(table: String) -> Dictionary[String, BuildingDef]:
	var out: Dictionary[String, BuildingDef] = {}
	var data: Variant = JsData.load(DATA)
	var kinds: Variant = (data as Dictionary).get(table) if data is Dictionary else null
	if not kinds is Dictionary:
		push_error("Buildings: no %s in %s" % [table, DATA])
		return out
	for k: Variant in kinds:
		var d: Dictionary = kinds[k]
		out[str(k)] = BuildingDef.new(float(d["a"]), float(d["b"]), float(d["height"]), str(d["zone"]),
			d.get("landmark", false) == true, d.get("water", false) == true)
	return out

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
