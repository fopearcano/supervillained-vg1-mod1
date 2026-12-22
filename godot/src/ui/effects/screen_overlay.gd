## Port of src/ui/effects/screenOverlay.ts
## What covers the story's whole screen, first in its uiLayer (under the touch controls, the HUD,
## the dialogue and the cards): the visor's bands, then the fog and the flash. It stays at (0, 0),
## so its children draw in uiLayer px. StoryScene keeps `visor`, `visor_style`, `fog` and `flash()`
## for the scripts, and forwards them here.
##
## (The TS "extends Container" is a Node2D; the fog and flash Graphics is a `ScreenOverlay.CutGraphics`, an SvGraphics
## with PIXI's `cut()` (below). Renamed (GDScript names): `draw` is `paint` (CanvasItem has a `draw` signal), its
## locals `visor`, `fog`, `flash` are `vis`, `fog_on`, `flash_on` (the members' names); `visorStyle` is `visor_style` (a
## VisorStyle: "bucket" or "helmet"); the private `overlayG`, `visorOverlay`, `flashColor`, `flashAlpha`, `overlayShown`,
## `playerOnScreen` are `_overlay_g`, `_visor_overlay`, `_flash_color`, `_flash_alpha`, `_overlay_shown`,
## `_player_on_screen` (it returns an `SvProjection.Vec2`: the TS's scratch `screenPoint` is not needed). PIXI's
## `getGlobalPosition` and `toLocal` are the local transforms multiplied up the tree (`_global_of`): Godot's own
## get_global_transform() is cached for a node outside the tree, and a node's values are float32 (every place up the
## tree is a whole number here: the camera rounds the view relative to him, an entity its own place, so the sums are
## exact). With no parent the TS throws a TypeError at `this.parent!.toLocal`: here the same message is logged and his
## place is taken as it is.)
class_name ScreenOverlay
extends Node2D

## PIXI 8's Graphics with `cut()` (GraphicsContext.cut, pixi.js 8.23), which SvGraphics has not: the current path's
## shapes become a hole of the last instruction (PIXI's `data.hole`); when that instruction has one already, they are
## added to it and the instruction before is cut too (the TS loop of two, as it is). SvGraphics records no
## instruction that paints nothing, where PIXI does: the "last instruction" here is the last one that paints (the fog's
## rect always does). `clear()` drops the holes with the instructions. Painting (`_draw`) as PIXI's
## buildContextBatches builds it: an instruction with no hole as SvGraphics paints it (its body for one instruction,
## `_paint_plain`); a stroke with a hole strokes the hole's outline first, then its own; a fill with a hole gives the
## hole to its last shape only (`fill_polygons`: the shapes before it as PIXI's builders give them), and that shape is
## painted as `cut_polygons` gives it: its outline minus each hole that earcut 3.2.4 (PIXI's triangulator) bridges to it
## (`hole_bridged`: earcut leaves out a hole it finds no bridge to, and the shape is then painted whole: the fog's veil
## with no hole when the circle reaches left of the view's edge, or its leftmost point is above or below the view). The
## pieces are Geometry2D.clip_polygons', each cut in two at the hole's middle first so that no piece encloses a hole
## (Godot draws no polygon with a hole); PIXI triangulates the shape round the bridged hole with earcut: the same region
## while the hole lies inside the shape (a hole bridged but crossing the shape's edge is earcut's polygon there, which
## this does not reproduce: the fog's circle crossing the view's right, top or bottom edge with its leftmost point on
## the view).
class CutGraphics extends SvGraphics:
	## The holes cut in an instruction (PIXI's `data.hole`), by instruction: the shapes of the paths cut.
	var holes: Dictionary = {}

	## Empties the graphics (the instructions, their holes and the current path).
	func clear() -> SvGraphics:
		holes = {}
		return super.clear()

	## PIXI's `cut()`: the current path's shapes cut out of the last instruction, then a new path.
	func cut() -> CutGraphics:
		for i: int in 2:
			var k: int = instructions.size() - 1 - i
			var hole: Array[SvGraphics.Shape] = SvGraphics._shapes_of(_path)
			if k >= 0:
				var last: SvGraphics.Instruction = instructions[k]
				if holes.has(last):
					var shapes: Array[SvGraphics.Shape] = holes[last]
					shapes.append_array(hole)
				else:
					holes[last] = hole
					break
		_init_next_path_location()
		queue_redraw()
		return self

	func _draw() -> void:
		if holes.is_empty():
			super._draw()
			return
		for ins: SvGraphics.Instruction in instructions:
			if not holes.has(ins):
				_paint_plain(ins)
				continue
			var hole_shapes: Array[SvGraphics.Shape] = holes[ins]
			if ins is SvGraphics.Stroke:
				# PIXI strokes the hole's shapes with the stroke's style, then the stroke's own (no hole in a line).
				_paint_plain(SvGraphics.Stroke.new(hole_shapes, (ins as SvGraphics.Stroke).width, ins.color, ins.alpha))
				_paint_plain(ins)
			else:
				_paint_cut(ins, hole_shapes)

	## SvGraphics._draw's body for one instruction.
	func _paint_plain(ins: SvGraphics.Instruction) -> void:
		var c: Color = SvGraphics.to_color(ins.color, ins.alpha)
		if ins is SvGraphics.Stroke:
			var w: float = (ins as SvGraphics.Stroke).width
			for s: SvGraphics.Shape in ins.shapes:
				var pts: PackedVector2Array = SvGraphics.outline_of(s)
				if pts.size() < 2:
					continue
				var closed: bool = not (s is SvGraphics.PolyShape) or (s as SvGraphics.PolyShape).closed
				if closed:
					pts.append(pts[0])
				draw_polyline(pts, c, w, false)
			return
		for s: SvGraphics.Shape in ins.shapes:
			_paint_fill_shape(s, c)

	## One shape of a fill, as SvGraphics._draw paints it.
	func _paint_fill_shape(s: SvGraphics.Shape, c: Color) -> void:
		if s is SvGraphics.RectShape:
			var rs: SvGraphics.RectShape = s
			draw_rect(Rect2(rs.x, rs.y, rs.w, rs.h).abs(), c, true)
			return
		var poly_pts: PackedVector2Array = SvGraphics.outline_of(s)
		if poly_pts.size() >= 3 and not Geometry2D.triangulate_polygon(poly_pts).is_empty():
			draw_colored_polygon(poly_pts, c)

	## A fill with holes: the polygons `fill_polygons` gives.
	func _paint_cut(ins: SvGraphics.Instruction, hole_shapes: Array[SvGraphics.Shape]) -> void:
		var c: Color = SvGraphics.to_color(ins.color, ins.alpha)
		for p: PackedVector2Array in CutGraphics.fill_polygons(ins.shapes, hole_shapes):
			if p.size() >= 3 and not Geometry2D.triangulate_polygon(p).is_empty():
				draw_colored_polygon(p, c)

	## What a fill of `shapes` with the holes `hole_shapes` paints, as polygons with no hole (buildContextBatches gives
	## the holes to the path's last shape only): each shape before the last as PIXI's builder gives it (none where it
	## refuses it), the last as `cut_polygons` gives it.
	static func fill_polygons(shapes: Array[SvGraphics.Shape], hole_shapes: Array) -> Array[PackedVector2Array]:
		var pieces: Array[PackedVector2Array] = []
		var last: int = shapes.size() - 1
		for k: int in maxi(last, 0):
			var points: PackedFloat64Array = CutGraphics.built_points(shapes[k])
			if not points.is_empty():
				pieces.append(CutGraphics._vectors(points))
		if last >= 0:
			pieces.append_array(CutGraphics.cut_polygons(shapes[last], hole_shapes))
		return pieces

	## A shape's points as PIXI's shape builders give them to the triangulator (x0, y0, x1, y1, ...): empty where the
	## builder refuses the shape (a rect not wider and higher than 0, a circle with no radius: PIXI draws nothing of it,
	## and leaves out such a hole).
	static func built_points(s: SvGraphics.Shape) -> PackedFloat64Array:
		if s is SvGraphics.RectShape:
			var rs: SvGraphics.RectShape = s
			if not (rs.w > 0.0 and rs.h > 0.0):
				return PackedFloat64Array()
			return PackedFloat64Array([rs.x, rs.y, rs.x + rs.w, rs.y, rs.x + rs.w, rs.y + rs.h, rs.x, rs.y + rs.h])
		if s is SvGraphics.CircleShape:
			var cs: SvGraphics.CircleShape = s
			return SvGraphics.circle_points(cs.x, cs.y, cs.r)
		return (s as SvGraphics.PolyShape).points

	## Whether earcut 3.2.4 bridges the hole `hole` to the ring `outer` (both as `built_points`), or leaves it out
	## (findHoleBridge returns null). Its rule (eliminateHoles, findHoleBridge): the ring as linkedList makes it (the
	## points in their order when signedArea is positive, else reversed); the hole's leftmost point (getLeftmost: the
	## least x, then the least y); a bridge when that point is one of the ring's, or when the ray from it to the left
	## meets an edge p -> next with p.y >= y >= next.y (not level) at an x <= its own. With several holes earcut also
	## bridges a hole to the holes merged before it (left to right): not ported, nothing cuts twice in the TS.
	static func hole_bridged(outer: PackedFloat64Array, hole: PackedFloat64Array) -> bool:
		if outer.size() < 2 or hole.size() < 2:
			return false
		var hx: float = hole[0]
		var hy: float = hole[1]
		for k: int in range(2, hole.size() - 1, 2):
			if hole[k] < hx or (hole[k] == hx and hole[k + 1] < hy):
				hx = hole[k]
				hy = hole[k + 1]
		# signedArea(data, 0, outerLen, 2).
		var sum: float = 0.0
		var j: int = outer.size() - 2
		for i: int in range(0, outer.size() - 1, 2):
			sum += (outer[j] - outer[i]) * (outer[i + 1] + outer[j + 1])
			j = i
		var count: int = floori(outer.size() / 2.0)
		for k: int in count:
			var a: int = 2 * (k if sum > 0.0 else count - 1 - k)
			var b: int = 2 * ((k + 1) % count if sum > 0.0 else count - 1 - (k + 1) % count)
			var px: float = outer[a]
			var py: float = outer[a + 1]
			var qx: float = outer[b]
			var qy: float = outer[b + 1]
			if qx == hx and qy == hy:
				return true
			if hy <= py and hy >= qy and qy != py:
				var x: float = px + (hy - py) * (qx - px) / (qy - py)
				if x <= hx:
					return true
		return false

	## The region the fill's shape `shape` covers with the holes `hole_shapes` cut out (the holes earcut bridges to it),
	## as polygons with no hole: its outline minus each hole's (`Geometry2D.clip_polygons`), every piece first cut in two
	## at the hole's middle, so that no piece encloses the hole. Empty when PIXI's builder refuses the shape; a hole
	## refused (a radius of 0 or less) or not bridged cuts nothing.
	static func cut_polygons(shape: SvGraphics.Shape, hole_shapes: Array) -> Array[PackedVector2Array]:
		var pieces: Array[PackedVector2Array] = []
		var outer: PackedFloat64Array = CutGraphics.built_points(shape)
		if outer.is_empty():
			return pieces
		pieces.append(CutGraphics._vectors(outer))
		for hs: SvGraphics.Shape in hole_shapes:
			var hole_points: PackedFloat64Array = CutGraphics.built_points(hs)
			if hole_points.size() < 6 or not CutGraphics.hole_bridged(outer, hole_points):
				continue
			var hole: PackedVector2Array = CutGraphics._vectors(hole_points)
			var hx0: float = hole_points[0]
			var hx1: float = hole_points[0]
			for k: int in range(0, hole_points.size() - 1, 2):
				hx0 = minf(hx0, hole_points[k])
				hx1 = maxf(hx1, hole_points[k])
			var mid: float = (hx0 + hx1) / 2.0
			var cut_pieces: Array[PackedVector2Array] = []
			for piece: PackedVector2Array in pieces:
				if piece.size() < 3:
					continue
				var x0: float = piece[0].x
				var x1: float = piece[0].x
				var y0: float = piece[0].y
				var y1: float = piece[0].y
				for p: Vector2 in piece:
					x0 = minf(x0, p.x)
					x1 = maxf(x1, p.x)
					y0 = minf(y0, p.y)
					y1 = maxf(y1, p.y)
				var halves: Array[PackedVector2Array] = [
					PackedVector2Array([Vector2(x0 - 1.0, y0 - 1.0), Vector2(mid, y0 - 1.0), Vector2(mid, y1 + 1.0),
						Vector2(x0 - 1.0, y1 + 1.0)]),
					PackedVector2Array([Vector2(mid, y0 - 1.0), Vector2(x1 + 1.0, y0 - 1.0), Vector2(x1 + 1.0, y1 + 1.0),
						Vector2(mid, y1 + 1.0)]),
				]
				for side: PackedVector2Array in halves:
					for half: PackedVector2Array in Geometry2D.intersect_polygons(piece, side):
						cut_pieces.append_array(Geometry2D.clip_polygons(half, hole))
			pieces = cut_pieces
		return pieces

	## Points x0, y0, x1, y1, ... as screen points.
	static func _vectors(points: PackedFloat64Array) -> PackedVector2Array:
		var out: PackedVector2Array = PackedVector2Array()
		for k: int in range(0, points.size() - 1, 2):
			out.append(Vector2(points[k], points[k + 1]))
		return out


## The fog (7.4) and the flash, cleared and redrawn only while they show (or just stopped).
var _overlay_g: CutGraphics = CutGraphics.new()
## The visor's bands (1.1's bucket, 2.1's helm), under the fog and flash overlay.
var _visor_overlay: VisorOverlay = VisorOverlay.new()
var _flash_color: float = 0xffffff
var _flash_alpha: float = 0.0
## 1.1's bucket, 2.1's great helm slipping over his eyes (0 = up, Config.STORY.VISOR.MAX = down to a
## slit round him). `visor_style`: what the bands look like (entities/head_gear.gd sets it).
var visor: float = 0.0
var visor_style: String = "helmet"
## 7.4: smoke (0 = clear, 1 = only a small circle around Zampanò is visible).
var fog: float = 0.0
var _overlay_shown: bool = false


func _init() -> void:
	add_child(_visor_overlay)
	add_child(_overlay_g)


## The visor's slit as last drawn (uiLayer px; top 0 and bottom h while the visor is up): the
## walk's goal pointer reads it to tell a target behind a band.
var slit: VisorSlit.Slit:
	get:
		return _visor_overlay.slit


func flash(color: float, alpha: float) -> void:
	_flash_color = color
	_flash_alpha = alpha


## One logic step: the flash fades.
func update(dt: float) -> void:
	_flash_alpha = JsMath.max(0.0, _flash_alpha - dt * 2.5)


## Draws the frame: `w` × `h` is the view; `player` is Zampanò on the stage (null without a
## stage).
func paint(w: float, h: float, player: Node2D) -> void:
	# The visor: the bands close in toward him, the slit stays round him (redrawn on change only).
	var vis: float = visor if player != null and visor > 0.01 else 0.0
	_visor_overlay.update(w, h, _player_on_screen(player).y if vis > 0.0 else 0.0, vis, visor_style)
	var fog_on: bool = fog > 0.01 and player != null
	var flash_on: bool = _flash_alpha > 0.0
	# Cleared only when it shows something now or did last frame.
	if not fog_on and not flash_on and not _overlay_shown:
		return
	var g: CutGraphics = _overlay_g
	g.clear()
	_overlay_shown = fog_on or flash_on
	if fog_on:
		var p: SvProjection.Vec2 = _player_on_screen(player)
		var r: float = JsMath.max(w, h) * (1.0 - fog) + 34.0 * fog
		# The veil goes past the view wherever the circle does: a circle past the veil's edge was left out whole (the TS's
		# look: no clear circle at all, and he could not be seen; 7.5, DECISIONS.md "The streets that burn").
		var x0: float = JsMath.min(0.0, floorf(p.x - r) - 2.0)
		var y0: float = JsMath.min(0.0, floorf(p.y - 12.0 - r) - 2.0)
		var x1: float = JsMath.max(w, ceilf(p.x + r) + 2.0)
		var y1: float = JsMath.max(h, ceilf(p.y - 12.0 + r) + 2.0)
		(g.rect(x0, y0, x1 - x0, y1 - y0).fill(0x2a2228, 0.92).circle(p.x, p.y - 12.0, r) as CutGraphics).cut()
	if flash_on:
		g.rect(0, 0, w, h).fill(_flash_color, _flash_alpha)


## Zampanò's feet in screen (uiLayer, this overlay's parent) px, as last rendered.
func _player_on_screen(player: Node2D) -> SvProjection.Vec2:
	var at: Vector2 = ScreenOverlay._global_of(player.get_parent()) * player.position
	var parent: Node = get_parent()
	if parent == null:
		push_error("Cannot read properties of null (reading 'toLocal')")
		return SvProjection.Vec2.new(at.x, at.y)
	var local: Vector2 = ScreenOverlay._global_of(parent).affine_inverse() * at
	return SvProjection.Vec2.new(local.x, local.y)


## PIXI's global transform of a container: its local transforms multiplied up the tree, as far as the Node2Ds go
## (the identity for null).
static func _global_of(n: Node) -> Transform2D:
	var t: Transform2D = Transform2D.IDENTITY
	var c: Node = n
	while c is Node2D:
		t = (c as Node2D).transform * t
		c = c.get_parent()
	return t
