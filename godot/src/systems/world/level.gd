## Port of src/systems/world/level.ts
## The level types, the ASCII parser and the loader. The TS interfaces that are data (Swatch, Palette, SpawnSettings,
## EventSettings, AmbushSettings, PollutionWaveSettings, LevelSource, LevelDef) are Dictionaries as the exported data
## holds them (godot/data/: themes.json's palettes, levels/level1.json's LEVEL_1, read with JsData), with the TS's keys;
## the parser's types are inner classes (`Level.LevelData`, `Level.PropPlacement`, `Level.TilePoint` for `{ i, j }`).
## No exceptions: a LevelFormatError is `push_error(<its message>)` and a null result, which the callers check.
class_name Level
extends RefCounted

## Swatch: colors used by the code-generated tile/prop textures of a zone, [base, dark, light] (an Array of 3 Strings).
##
## Palette (a Dictionary):
##   environment?: String   Delivered Color Ink atlas; omitted by custom palettes that use generated art.
##   background?: String    Optional chapter backdrop/reference colour; gameplay does not depend on it.
##   grass, tallGrass, path, water, forest, pollution: [base, dark, light]; foliage: [dark, mid, light];
##   flowers: Array of Strings;
##   floor?, stone?, sand?, snow?, deep?, wall?, roof?, cloth?, dock?, carpet?: Swatch
##     (story themes, optional; sensible defaults are used when missing).
##
## SpawnSettings (a Dictionary):
##   treats: { count }   Treats in the whole level, in small groups (rows, arcs, circles, diamonds, a few alone:
##                       `TREAT.GROUPS`) scattered over all the ground reachable from the start, like rings.
##   cats: { first (seconds before the first cat), interval: [min, max] (random delay range between cats), max }
##   balls: { first, interval: [min, max], max }
##
## EventSettings (a Dictionary):
##   underAttack: { threshold? (overrides config ATTACK.HEALTH_THRESHOLD when set), scriptedProgress (level progress
##     0..1 along start->exit at which a scripted attack starts; null = none), bagnaskizHits }
##   pollutionWaves?: Array of PollutionWaveSettings: one-shot outbreaks placed around the player as they enter new
##     park districts. They are level data (not global tuning), so later arcade maps can define a different encounter
##     rhythm.
##   ambush?: AmbushSettings: Bagnaskiz's band, out of sight (systems/greenZone/ambush.ts): their voices from
##     off-screen from `warnFrom`, more and more often; at `at` a big NOW! and they rush in from outside the view,
##     frighten Zampanò, poop around him and run off. Timings are in config/ (AMBUSH).
##
## AmbushSettings (a Dictionary): who is in the band and what they say (level data: the scene's text).
##   warnFrom: route progress (0..1) at which the voices start;
##   at: route progress at which they jump in (the middle of the walk);
##   until: past this progress without having been triggered (a teleport), the ambush is skipped;
##   band: the band, leader first (the leader shouts `now`); character keys of the manifest; out of sight until `at`,
##     then in from outside the view (AMBUSH.ENTRY_DIRS: the leader from the left);
##   voices: the voices heard before, in turn: [{ who (a band member), text (the line) }];
##   now: the leader's shout when they jump in.
##
## PollutionWaveSettings (a Dictionary):
##   progress: route progress (0..1) that triggers the outbreak; count: number of separate dirty patches in this
##   outbreak; radius; strength; distance: [min, max] tile distance from the player (spots ahead on the route are
##   preferred).
##
## LevelSource (a Dictionary): where the map comes from. Only ASCII is implemented; Tiled is reserved for later.
##   { format: 'ascii', rows: Array of Strings } | { format: 'tiled', url: String }
##
## LevelDef (a Dictionary):
##   id, number, zoneName, palette: Palette, source: LevelSource,
##   seed: RNG seed for deterministic treat placement and decoration,
##   parTime: seconds; finishing faster earns a time bonus,
##   spawns: SpawnSettings, events: EventSettings.

class PropPlacement extends RefCounted:
	## A PropKind (Tiles).
	var kind: String
	var i: int
	var j: int

	func _init(p_kind: String, p_i: int, p_j: int) -> void:
		kind = p_kind
		i = p_i
		j = p_j

## A tile's place, the TS `{ i: number; j: number }`.
class TilePoint extends RefCounted:
	var i: int
	var j: int

	func _init(p_i: int = 0, p_j: int = 0) -> void:
		i = p_i
		j = p_j

	## `{ ...p }`: a copy.
	func copy() -> TilePoint:
		return TilePoint.new(i, j)

## Engine-facing, format-independent level description (what any loader must produce).
class LevelData extends RefCounted:
	## The arcade level definition (absent for story maps): a LevelDef Dictionary, or null.
	var def: Variant = null
	var width: int
	var height: int
	## Row-major ground types, index = j * width + i (j = gy row, i = gx column).
	var ground: PackedByteArray
	var props: Array[PropPlacement] = []
	var start: TilePoint
	var exit: TilePoint
	## Digit markers ('0'..'9') used by story scripts.
	var markers: Dictionary[String, TilePoint] = {}

## ParseOptions (the parameters of parse_ascii_map):
##   base: Ground symbol used under props, markers, S and E (default '.').
##   require_exit: Require an exit 'E' (default true). Without it, the exit is the start.

## LevelFormatError: every error of the parser and the loader is `push_error(message)` and a null result.

## Parses an ASCII map. Rows are gy (top to bottom), columns are gx (left to right).
## Shorter rows are padded with void.
## (A row's length counts its characters, as the TS counts UTF-16 code units: the same for every map, whose rows are
## ASCII; a character outside the legend is an error either way.)
static func parse_ascii_map(rows: Array, base: String = ".", require_exit: bool = true) -> LevelData:
	var base_entry: Tiles.LegendEntry = Tiles.LEGEND.get(base)
	if base_entry == null or base_entry.ground == Tiles.BASE:
		push_error("Bad base ground '%s'" % base)
		return null
	var base_ground: int = base_entry.ground
	var markers: Dictionary[String, TilePoint] = {}
	var height: int = rows.size()
	if height == 0:
		push_error("Empty map")
		return null
	var width: int = 0
	for r: Variant in rows:
		width = maxi(width, (r as String).length())
	var ground: PackedByteArray = PackedByteArray()
	ground.resize(width * height)
	var props: Array[PropPlacement] = []
	var start: TilePoint = null
	var exit: TilePoint = null

	for j: int in height:
		var row: String = rows[j]
		for i: int in width:
			var ch: String = row[i] if i < row.length() else " "
			var code: int = ch.unicode_at(0)
			if code >= 48 and code <= 57:
				ground[j * width + i] = base_ground
				markers[ch] = TilePoint.new(i, j)
				continue
			var entry: Tiles.LegendEntry = Tiles.LEGEND.get(ch)
			if entry == null:
				push_error("Unknown map symbol '%s' at row %d, column %d" % [ch, j, i])
				return null
			ground[j * width + i] = base_ground if entry.ground == Tiles.BASE else entry.ground
			if entry.prop != "":
				props.append(PropPlacement.new(entry.prop, i, j))
			if entry.marker == "start":
				if start != null:
					push_error("Duplicate start 'S' at row %d, column %d" % [j, i])
					return null
				start = TilePoint.new(i, j)
			elif entry.marker == "exit":
				if exit != null:
					push_error("Duplicate exit 'E' at row %d, column %d" % [j, i])
					return null
				exit = TilePoint.new(i, j)
	if start == null:
		push_error("Map has no start 'S'")
		return null
	if exit == null and require_exit:
		push_error("Map has no exit 'E'")
		return null
	var out: LevelData = LevelData.new()
	out.width = width
	out.height = height
	out.ground = ground
	out.props = props
	out.start = start
	out.exit = exit if exit != null else start.copy()
	# A JS object lists integer-like keys ('0'..'9') first, in ascending order, whatever the order they were set in:
	# the markers keep that order here.
	for c: int in 10:
		var d: String = char(48 + c)
		if markers.has(d):
			out.markers[d] = markers[d]
	return out

## Turns a level definition into engine data. New formats (e.g. a Tiled isometric JSON importer)
## plug in here and must return the same LevelData shape.
static func load_level(def: Dictionary) -> LevelData:
	var source: Dictionary = def["source"]
	match source["format"]:
		"ascii":
			var level: LevelData = parse_ascii_map(source["rows"])
			if level == null:
				return null
			level.def = def
			return level
		"tiled":
			push_error("Tiled import is not implemented yet")
			return null
	return null

## The ground of a tile of anything with `width`, `height` and `ground` (a LevelData, a GameMap); Void outside.
static func ground_at(level: Object, i: int, j: int) -> int:
	var width: int = level.get("width")
	var height: int = level.get("height")
	if i < 0 or j < 0 or i >= width or j >= height:
		return Tiles.Ground.VOID
	var ground: PackedByteArray = level.get("ground")
	return ground[j * width + i]
