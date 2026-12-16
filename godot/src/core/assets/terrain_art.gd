## Port of src/core/assets/terrainArt.ts
## Common floor frames already supplied by each Color Ink atlas. Stages without placed floor
## designs still use chapter materials, with stable variation across returns and art-bank switches.
##
## Godot: a TS `string | undefined` result is a String, "" for undefined (no frame name is empty); the `zone` parameter
## likewise ("" for none). The `GroundLookup` (x, y) -> Ground is a Callable taking two ints and returning an int; the
## default (the map's own ground) is `map.ground_at`. The `TerrainFrame` objects of `terrainArtworkFrames` are
## `TerrainFrame`s (`anchorX`, `anchorY` as `anchor_x`, `anchor_y`), in the TS's key order.
## Renamed (GDScript names): `materialFloorFrame`, `terrainEdgeFrames`, `terrainSurfaceFrame` are
## `material_floor_frame`, `terrain_edge_frames`, `terrain_surface_frame`; `terrainArtworkFrames` is
## `TERRAIN_ARTWORK_FRAMES`; the module's `zoneMaterial`, `surfaceOf`, `edgeName`, `wet`, `accentName` are
## `_zone_material`, `_surface_of`, `_edge_name`, `_wet`, `_accent_name`.
class_name TerrainArt
extends RefCounted

const STONE: Dictionary[String, String] = {
	"ch01_greenzone": "cobble",
	"ch01_study": "marble",
	"ch02_darkwood": "cobble",
	"ch02_jerusalem": "flagstone",
	"ch02_road": "flagstone",
	"ch03_venice": "flagstone",
	"ch05_zara": "brick",
	"ch06_island": "flagstone",
	"ch07_constantinople": "flagstone",
	"ch07_palace": "marble",
	"ch08_shattered": "marble",
	"ch08_study": "marble",
	"ch08_greenzone": "cobble",
}

const ADJACENT: Array[Array] = [[0, -1], [1, 0], [0, 1], [-1, 0]]

## The ground drawn at a tile: the map's own by default; the map renderer passes one that also
## reads the apron beyond the map's edge (systems/world/apron.ts), so its edges and materials
## carry on past it. (The TS type GroundLookup: here a Callable (x: int, y: int) -> int.)


## Dry ground keeps its material. Unauthored path rims keep the native connecting edge tiles.
static func material_floor_frame(map: GameMap, x: int, y: int, zone: String,
		ground_at: Callable = Callable()) -> String:
	var at: Callable = ground_at if ground_at.is_valid() else map.ground_at
	if zone == "":
		return ""
	var ground: int = at.call(x, y)
	# Keep native wildflowers while giving the lawn distinct seed and clover patches.
	if ground == Tiles.Ground.GRASS and (Rng.hash2(floori(float(x) / 4.0), floori(float(y) / 4.0), 646) > 0.6 \
			or Rng.hash2(x, y, 1) < 0.1):
		return ""
	if ground == Tiles.Ground.PATH:
		for d: Array in ADJACENT:
			if int(at.call(x + int(d[0]), y + int(d[1]))) != Tiles.Ground.PATH:
				return ""
	var material: String = _zone_material(ground, zone)
	if material == "":
		return ""
	var variant: int = floori(Rng.hash2(x, y, 649) * 4)
	return "floorArt_%s_%d_0" % [material, variant]


## The floor material a zone gives a ground (materialFloorFrame's, before its exceptions).
static func _zone_material(ground: int, zone: String) -> String:
	match ground:
		Tiles.Ground.GRASS:
			return "meadow"
		Tiles.Ground.PATH:
			return "marble" if zone == "ch08_shattered" else ("earth" if zone == "ch02_road" or zone == "ch02_darkwood" else "gravel")
		Tiles.Ground.FLOOR:
			return "deck" if zone == "ch04_sea" else "planks"
		Tiles.Ground.STONE:
			return STONE.get(zone, "cobble")
		Tiles.Ground.SAND:
			return "sand"
		Tiles.Ground.SNOW:
			return "snow"
		Tiles.Ground.DOCK:
			return "quay"
		Tiles.Ground.CARPET:
			return "rug"
		_:
			return ""


## The kind of surface each floor material is. A zone's accents are drawn for its own material of
## the accent ground (plank scratches for the study's boards, flowers for the meadow, drifts for
## snow): where a floor design paints that ground as another kind of surface (a rug on the boards,
## cobbles on the lawn, mud in the snow), the accent would lie on the wrong thing.
const SURFACE: Dictionary[String, String] = {
	"meadow": "meadow",
	"earth": "soil", "gravel": "soil", "mud": "soil",
	"cobble": "paving", "flagstone": "paving", "brick": "paving", "marble": "paving", "mosaic": "paving", "quay": "paving",
	"planks": "wood", "deck": "wood", "hatch": "wood",
	# The Lido's battalion pitches (level 3's brief): trodden sand, so they take the sand's details.
	"sand": "sand", "pitch": "sand",
	"snow": "snow",
	"rug": "rug",
}

static func _surface_of(material: String) -> String:
	return SURFACE.get(material, "") if material != "" else ""


const EDGES: Array[String] = ["shore", "quay", "masonry", "verge"]

static func _edge_name(kind: String, mask: int) -> String:
	return "terrainEdge_%s_%d" % [kind, mask]

static func _wet(ground: int) -> bool:
	return ground == Tiles.Ground.WATER or ground == Tiles.Ground.DEEP

const ACCENTS: Dictionary[String, int] = {
	"ch01_greenzone": Tiles.Ground.GRASS,
	"ch01_study": Tiles.Ground.FLOOR,
	"ch02_darkwood": Tiles.Ground.GRASS,
	"ch02_jerusalem": Tiles.Ground.SAND,
	"ch02_road": Tiles.Ground.PATH,
	"ch03_venice": Tiles.Ground.STONE,
	"ch04_sea": Tiles.Ground.FLOOR,
	"ch05_zara": Tiles.Ground.STONE,
	"ch06_island": Tiles.Ground.SAND,
	"ch06_winter": Tiles.Ground.SNOW,
	"ch07_constantinople": Tiles.Ground.STONE,
	"ch07_palace": Tiles.Ground.STONE,
	"ch08_shattered": Tiles.Ground.PATH,
	"ch08_study": Tiles.Ground.FLOOR,
	"ch08_greenzone": Tiles.Ground.GRASS,
}

static func _accent_name(variant: int) -> String:
	return "terrainAccent_%d" % variant

const TERRAIN_BACKDROP: String = "terrainBackdrop"


## A frame of the terrain atlas (the TS interface TerrainFrame).
class TerrainFrame extends RefCounted:
	var x: int
	var y: int
	var w: int
	var h: int
	var anchor_x: int
	var anchor_y: int

	func _init(p_x: int, p_y: int, p_w: int, p_h: int, p_anchor_x: int, p_anchor_y: int) -> void:
		x = p_x
		y = p_y
		w = p_w
		h = p_h
		anchor_x = p_anchor_x
		anchor_y = p_anchor_y


## Source geometry for scripts/paint_terrain_art.py. Backdrops share the edge atlas's final column.
static var TERRAIN_ARTWORK_FRAMES: Dictionary[String, TerrainFrame] = _artwork_frames()

static func _artwork_frames() -> Dictionary[String, TerrainFrame]:
	var tw: int = int(SvProjection.TW)
	var th: int = int(SvProjection.TH)
	var names: Array[String] = []
	for kind: String in EDGES:
		for i: int in 15:
			names.append(_edge_name(kind, i + 1))
	for i: int in 4:
		names.append(_accent_name(i))
	var out: Dictionary[String, TerrainFrame] = {}
	for i: int in names.size():
		out[names[i]] = TerrainFrame.new(2 + i % 8 * (tw + 2), 2 + floori(float(i) / 8.0) * (th + 2), tw, th,
			floori(float(tw) / 2.0), 0)
	out[TERRAIN_BACKDROP] = TerrainFrame.new(276, 2, 128, 128, 0, 0)
	return out


## The edge overlays a tile takes from its four neighbours: shore and quay on wet ground, masonry beside a wall, verge
## beside the forest.
static func terrain_edge_frames(map: GameMap, x: int, y: int, ground_at: Callable = Callable()) -> Array[String]:
	var at: Callable = ground_at if ground_at.is_valid() else map.ground_at
	var tile: int = at.call(x, y)
	if tile == Tiles.Ground.VOID or tile == Tiles.Ground.WALL or tile == Tiles.Ground.FOREST or tile == Tiles.Ground.TALL_GRASS:
		return []
	var shore: int = 0
	var quay: int = 0
	var masonry: int = 0
	var verge: int = 0
	for i: int in ADJACENT.size():
		var d: Array = ADJACENT[i]
		var neighbor: int = at.call(x + int(d[0]), y + int(d[1]))
		if _wet(tile):
			if _wet(neighbor) or neighbor == Tiles.Ground.VOID:
				continue
			if neighbor == Tiles.Ground.DOCK or neighbor == Tiles.Ground.STONE or neighbor == Tiles.Ground.FLOOR \
					or neighbor == Tiles.Ground.WALL:
				quay |= JsMath.shl(1, i)
			else:
				shore |= JsMath.shl(1, i)
		elif neighbor == Tiles.Ground.WALL:
			masonry |= JsMath.shl(1, i)
		elif neighbor == Tiles.Ground.FOREST and (tile == Tiles.Ground.PATH or tile == Tiles.Ground.GRASS \
				or tile == Tiles.Ground.SNOW):
			verge |= JsMath.shl(1, i)
	var result: Array[String] = []
	if shore != 0:
		result.append(_edge_name("shore", shore))
	if quay != 0:
		result.append(_edge_name("quay", quay))
	if masonry != 0:
		result.append(_edge_name("masonry", masonry))
	if verge != 0:
		result.append(_edge_name("verge", verge))
	return result


static var _material_of: RegEx = RegEx.create_from_string("^floorArt_([a-z]+)_")

## Small regional details on compatible ground, with stable placement across visits. `floor_frame`:
## the floor design's frame drawn on the tile, if any ("" for none); a design that paints it as another kind of
## surface than the zone's own (`SURFACE`) gets no accent there.
static func terrain_surface_frame(map: GameMap, x: int, y: int, zone: String, ground_at: Callable = Callable(),
		floor_frame: String = "") -> String:
	var at: Callable = ground_at if ground_at.is_valid() else map.ground_at
	var has_accent: bool = zone != "" and ACCENTS.has(zone)
	var ground: int = ACCENTS[zone] if has_accent else -1
	if zone == "" or not has_accent or map.prop_at(x, y) != null or int(at.call(x, y)) != ground \
			or Rng.hash2(x, y, 812) >= 0.21:
		return ""
	var material: String = ""
	if floor_frame != "":
		var m: RegExMatch = _material_of.search(floor_frame)
		if m != null:
			material = m.get_string(1)
	var drawn: String = _surface_of(material)
	if drawn != "" and drawn != _surface_of(_zone_material(ground, zone)):
		return ""
	return _accent_name(floori(Rng.hash2(x, y, 813) * 4))
