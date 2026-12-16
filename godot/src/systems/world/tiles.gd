## Port of src/systems/world/tiles.ts
## Ground types (one per tile) and props (at most one per tile).
## The TS `Ground` object is the enum `Tiles.Ground` (the same numbers; a ground value travels as an `int`, as in the
## maps' PackedByteArray); a `PropKind` is its String; `LegendEntry.ground`'s 'base' is `Tiles.BASE` (-1); a missing
## `prop` or `marker` is "".
class_name Tiles
extends RefCounted

enum Ground {
	VOID = 0,
	GRASS = 1,
	PATH = 2,
	TALL_GRASS = 3,
	WATER = 4,
	## Dense forest border: never walkable.
	FOREST = 5,
	## Wooden floor (study, ship deck).
	FLOOR = 6,
	## Stone / marble paving.
	STONE = 7,
	SAND = 8,
	SNOW = 9,
	## Deep water (sea, lagoon): never walkable.
	DEEP = 10,
	## City walls and buildings: never walkable, drawn as blocks.
	WALL = 11,
	## Wooden quay / pier planks.
	DOCK = 12,
	CARPET = 13,
}

## LegendEntry.ground's 'base': the map's base ground (story maps choose it).
const BASE: int = -1

## PropKind: 'tree' | 'bush' | 'pole' | 'fountain' | 'forestTree' | 'column' | 'desk' | 'shelf' | 'house' | 'tent' |
## 'galley' | 'rock' | 'statue' | 'crate' | 'palm' | 'altar' | 'stall' | 'throne' | 'vine' | 'gate' | 'bones' | 'table' |
## 'wicket' (a String).

class PropInfo extends RefCounted:
	## Blocks movement (as a circle at the tile center).
	var solid: bool
	## Collision radius in tiles (if solid).
	var radius: float
	## Tall enough to hide Zampanò; fades when it does.
	var tall: bool
	## Counts as a vertical object for marking (leg-lift pee).
	var vertical: bool

	func _init(p_solid: bool, p_radius: float, p_tall: bool, p_vertical: bool) -> void:
		solid = p_solid
		radius = p_radius
		tall = p_tall
		vertical = p_vertical

static func _p(solid: bool, radius: float, tall: bool, vertical: bool) -> PropInfo:
	return PropInfo.new(solid, radius, tall, vertical)

static var PROP_INFO: Dictionary[String, PropInfo] = {
	"tree": _p(true, 0.32, true, true),
	"forestTree": _p(true, 0.4, true, true),
	"bush": _p(false, 0.0, true, true),
	"pole": _p(true, 0.16, true, true),
	"fountain": _p(true, 0.36, false, true),
	"column": _p(true, 0.25, true, true),
	"desk": _p(true, 0.45, false, false),
	"shelf": _p(true, 0.45, true, false),
	"house": _p(true, 0.5, true, true),
	"tent": _p(true, 0.42, true, true),
	"galley": _p(true, 0.5, true, false),
	"rock": _p(true, 0.35, false, true),
	"statue": _p(true, 0.3, true, true),
	"crate": _p(true, 0.35, false, true),
	"palm": _p(true, 0.25, true, true),
	"altar": _p(true, 0.4, false, false),
	"stall": _p(true, 0.45, true, false),
	"throne": _p(true, 0.4, true, false),
	"vine": _p(false, 0.0, true, true),
	"gate": _p(true, 0.5, true, true),
	"wicket": _p(true, 0.45, false, true),
	"bones": _p(false, 0.0, false, false),
	"table": _p(true, 0.42, false, false),
}

## Sprite (manifest key) and variant count drawn for each prop kind.
class PropSprite extends RefCounted:
	var key: String
	var variants: int

	func _init(p_key: String, p_variants: int) -> void:
		key = p_key
		variants = p_variants

static var PROP_SPRITE: Dictionary[String, PropSprite] = {
	"tree": PropSprite.new("tree", 3),
	"forestTree": PropSprite.new("forestTree", 2),
	"bush": PropSprite.new("bush", 2),
	"pole": PropSprite.new("pole", 1),
	"fountain": PropSprite.new("fountain", 1),
	"column": PropSprite.new("column", 1),
	"desk": PropSprite.new("desk", 1),
	"shelf": PropSprite.new("shelf", 1),
	"house": PropSprite.new("house", 2),
	"tent": PropSprite.new("tent", 2),
	"galley": PropSprite.new("galley", 2),
	"rock": PropSprite.new("rock", 1),
	"statue": PropSprite.new("statue", 1),
	"crate": PropSprite.new("crate", 1),
	"palm": PropSprite.new("palm", 1),
	"altar": PropSprite.new("altar", 1),
	"stall": PropSprite.new("stall", 1),
	"throne": PropSprite.new("throne", 1),
	"vine": PropSprite.new("vine", 1),
	"gate": PropSprite.new("gate", 1),
	"bones": PropSprite.new("bones", 1),
	"table": PropSprite.new("table", 1),
	"wicket": PropSprite.new("wicket", 1),
}

class LegendEntry extends RefCounted:
	## Tiles.BASE (the TS 'base') = the map's base ground (story maps choose it); else a Ground.
	var ground: int
	## A PropKind, or "" (none).
	var prop: String
	## 'start' | 'exit', or "" (none).
	var marker: String

	func _init(p_ground: int, p_prop: String = "", p_marker: String = "") -> void:
		ground = p_ground
		prop = p_prop
		marker = p_marker

static func _e(ground: int, prop: String = "", marker: String = "") -> LegendEntry:
	return LegendEntry.new(ground, prop, marker)

## ASCII legend. Spec symbols plus documented extensions (see DECISIONS.md):
##   ground: ','  tall grass   '_' wood floor   ':' stone   '-' sand   '*' snow
##           '~' deep water    '%' wall/building   '^' dock planks   '+' carpet   ' ' void
##   props (on the map's base ground): F fountain  C column  D desk  K bookshelf  H house
##           N tent  G galley (on deep water)  R rock  U statue  X crate  Y palm  A altar
##           M market stall  O throne  V vine/fig  Q city gate  Z bones  L table  J garden gate
##   digits 0-9: named markers (on base ground) used by story scripts.
static var LEGEND: Dictionary[String, LegendEntry] = {
	".": _e(Ground.GRASS),
	"=": _e(Ground.PATH),
	",": _e(Ground.TALL_GRASS),
	"T": _e(Ground.GRASS, "tree"),
	"B": _e(Ground.GRASS, "bush"),
	"P": _e(BASE, "pole"),
	"W": _e(Ground.WATER),
	"F": _e(BASE, "fountain"),
	"S": _e(BASE, "", "start"),
	"E": _e(BASE, "", "exit"),
	"#": _e(Ground.FOREST),
	" ": _e(Ground.VOID),
	"_": _e(Ground.FLOOR),
	":": _e(Ground.STONE),
	"-": _e(Ground.SAND),
	"*": _e(Ground.SNOW),
	"~": _e(Ground.DEEP),
	"%": _e(Ground.WALL),
	"^": _e(Ground.DOCK),
	"+": _e(Ground.CARPET),
	"C": _e(BASE, "column"),
	"D": _e(BASE, "desk"),
	"K": _e(BASE, "shelf"),
	"H": _e(BASE, "house"),
	"N": _e(BASE, "tent"),
	"G": _e(Ground.DEEP, "galley"),
	"R": _e(BASE, "rock"),
	"U": _e(BASE, "statue"),
	"X": _e(BASE, "crate"),
	"Y": _e(BASE, "palm"),
	"A": _e(BASE, "altar"),
	"M": _e(BASE, "stall"),
	"O": _e(BASE, "throne"),
	"V": _e(BASE, "vine"),
	"Q": _e(BASE, "gate"),
	"J": _e(BASE, "wicket"),
	"Z": _e(BASE, "bones"),
	"L": _e(BASE, "table"),
}

static func is_ground_walkable(g: int) -> bool:
	return g != Ground.VOID and g != Ground.FOREST and g != Ground.DEEP and g != Ground.WALL

## Surfaces where a poop does little harm ("in bushes or tall grass"): PoopSurface = 'low' | 'medium' | 'heavy' (a
## String).
