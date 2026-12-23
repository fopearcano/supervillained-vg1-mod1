## The columns on the shorter way to Jerusalem's gate (2.1; ADAPTATION): the road goes round; a gap in the long wall goes straight up, through
## them. They keep the dream's rule, the gate's own (always one step away): as he comes up to a row, the whole row takes one step to the side.
## The lane he was making for is a column, and the column he walks straight at is out of his way. The helmet is far too big: walk into one and
## it throws him back and drops over his eyes. A column never steps onto him: it waits until he is clear. The statue and the houses never move.
##
## They are the stage's own columns (the scene lays them: Ch2.COLUMN_TILES), a row on each line across the screen, each with a free tile
## beside it for its step. The numbers are STORY.COLUMNS. The scene's walk holds it through its hooks; it holds nothing of the scene.
class_name DreamColumns
extends RefCounted

## One step: a tile across the screen, to the right; the next one is back.
const STEP_X: int = 1
const STEP_Y: int = -1

## One column that steps.
class Column extends RefCounted:
	var entity: PropEntity
	var prop: GameMap.MapProp
	## Its tile before any step.
	var i: int
	var j: int
	## Where it stands between its two places: 0 its own, 1 a step aside.
	var k: float = 0.0

	func _init(p_entity: PropEntity) -> void:
		entity = p_entity
		prop = p_entity.map_prop
		i = prop.i
		j = prop.j


## The columns on one line across the screen, which step together.
class Row extends RefCounted:
	var columns: Array[Column] = []
	## The place they go to or stand at (0 their own, 1 a step aside).
	var side: float = 0.0
	## They have taken their step for this coming of his: no other until he has been away.
	var stepped: bool = false


## By the line (i + j), as the stage lists them.
var rows: Dictionary[int, Row] = {}
## How many times he has walked into one, and how many steps the rows have taken.
var knocks: int = 0
var steps: int = 0
## What throws him back: the columns and the statue.
var _stones: Array[GameMap.MapProp] = []
## The ones he has walked into since he last saw, or is still beside: none throws him back twice, so nobody is kept blind against one.
var _met: Array[GameMap.MapProp] = []


func _init(world: World) -> void:
	for e: Entity in world.entities:
		if not (e is PropEntity) or (e as PropEntity).map_prop == null:
			continue
		var p: PropEntity = e
		if p.kind == "column":
			var c: Column = Column.new(p)
			if not rows.has(c.i + c.j):
				rows[c.i + c.j] = Row.new()
			rows[c.i + c.j].columns.append(c)
		if p.kind == "column" or p.kind == "statue":
			_stones.append(p.map_prop)


## The one he walked into this step (null: none; a graze along it, or leaning on it, does not count). `sees`: the helmet is up.
func knocked(p: Zampano, sees: bool) -> GameMap.MapProp:
	const C := Config.STORY.COLUMNS
	if sees:
		_met = _met.filter(func(q: GameMap.MapProp) -> bool: return DreamColumns._gap(p, q) <= C.CLEAR)
	for q: GameMap.MapProp in _stones:
		if _met.has(q) or _gap(p, q) > C.TOUCH:
			continue
		var d: float = JsMath.hypot(q.x - p.gx, q.y - p.gy)
		if (p.vx * (q.x - p.gx) + p.vy * (q.y - p.gy)) / d < C.SPEED:
			continue
		_met.append(q)
		knocks += 1
		return q
	return null


## The rows on the stage's map, with him where he is. True as one sets out.
func update(p: Zampano, map: GameMap, dt: float) -> bool:
	const C := Config.STORY.COLUMNS
	var began: bool = false
	for line: int in rows:
		var row: Row = rows[line]
		var near: float = INF
		for c: Column in row.columns:
			near = JsMath.min(near, JsMath.hypot(c.prop.x - p.gx, c.prop.y - p.gy))
		if not row.stepped and near < C.AHEAD:
			row.stepped = true
			row.side = 1.0 - row.side
			steps += 1
			began = true
		elif row.stepped and near > C.AWAY:
			row.stepped = false
		for c: Column in row.columns:
			if c.k != row.side and _room(p, c, row.side):
				_move(map, c, JsMath.min(1.0, c.k + dt / C.SLIDE) if row.side > c.k else JsMath.max(0.0, c.k - dt / C.SLIDE))
	return began


## How far he is from touching it.
static func _gap(p: Zampano, q: GameMap.MapProp) -> float:
	return JsMath.hypot(q.x - p.gx, q.y - p.gy) - q.info.radius - Config.PLAYER.RADIUS


## Whether it can go from where it is to its place `to` with ROOM left for him all the way.
static func _room(p: Zampano, c: Column, to: float) -> bool:
	var x0: float = c.prop.x
	var y0: float = c.prop.y
	var dx: float = c.i + 0.5 + STEP_X * to - x0
	var dy: float = c.j + 0.5 + STEP_Y * to - y0
	var l2: float = dx * dx + dy * dy
	var t: float = 0.0
	if l2 > 0:
		t = JsMath.max(0, JsMath.min(1, ((p.gx - x0) * dx + (p.gy - y0) * dy) / l2))
	return JsMath.hypot(x0 + dx * t - p.gx, y0 + dy * t - p.gy) >= Config.STORY.COLUMNS.ROOM


## Stands it `k` of the way to its step, on the map (what stops him) and on the stage.
static func _move(map: GameMap, c: Column, k: float) -> void:
	map.prop_index[map.index(c.prop.i, c.prop.j)] = -1
	c.k = k
	c.prop.x = c.i + 0.5 + STEP_X * k
	c.prop.y = c.j + 0.5 + STEP_Y * k
	var over: int = 1 if k >= 0.5 else 0
	c.prop.i = c.i + STEP_X * over
	c.prop.j = c.j + STEP_Y * over
	map.prop_index[map.index(c.prop.i, c.prop.j)] = c.prop.id
	c.entity.set_grid_position(c.prop.x, c.prop.y)
