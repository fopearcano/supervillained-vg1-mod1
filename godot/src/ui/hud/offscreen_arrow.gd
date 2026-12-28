## Port of src/ui/hud/offscreenArrow.ts
## The goal pointer of a walk (story/walk/walk_step.gd): an edge arrow toward a target the player
## cannot see (off the view, or behind a visor band), and the goal's name. Where they go is
## systems/story/goal_pointer.gd. Screen space, in the story's UI layer just above the screen
## overlay (the visor's bands), under the touch controls, the HUD, the dialogue and the cards;
## cleared and redrawn by the walk's drawGoal every step, from the camera as it is then.
##
## (The private `g`, `caption`, `captionText` are `_g`, `_caption`, `_caption_text` (a String or null); `setCaption`,
## `pointAt` are `set_caption`, `point_at`, its parameter `hudBottom` is `hud_bottom`. pointAt's `s` is an
## `SvProjection.Vec2`; its `cam` (the walk hands the World's Camera) is typed Object and read with `get`, as is the
## `slit` (GoalPointer's `PointerSlit` or the visor's `VisorSlit.Slit`, null when none). The arrow's outline is PIXI's
## stroke with `alignment: 0` (outside the shape), which SvGraphics lacks: the Graphics is an
## `OffscreenArrow.OuterStrokeGraphics`, whose `stroke_outer` records the stroke as SvGraphics records any and paints
## it as PIXI's buildLine builds it (`build_line`; each shape's by `outer_geometry`). The TS's `destroy` override frees
## the Graphics' context and the caption's canvas texture: here `destroy()` takes the arrow out of its parent now and
## frees it with its children (the Graphics and the caption) at the end of the frame.)
class_name OffscreenArrow
extends Node2D

const SIZE: float = Config.STORY.GOAL_POINTER.SIZE


## What PIXI's buildLine gives for a stroke: the triangle strip's points (x0, y0, x1, y1, ...) and the triangles (three
## indices into those points each), as buildContextBatches makes them for one shape.
class StrokeGeometry extends RefCounted:
	var vertices: PackedFloat64Array = PackedFloat64Array()
	var indices: PackedInt32Array = PackedInt32Array()


## PIXI's stroke `alignment: 0` (outside the shape), which SvGraphics lacks (it strokes on the outline's middle,
## PIXI's 0.5). The arrow records its stroke as SvGraphics records any (`stroke_outer` calls `stroke`: the fixtures
## compare the instructions with the TS's) and notes it; it paints a stroke outside its shape with the triangles PIXI's
## buildLine builds (`build_line`, with the style the TS's stroke has: miter joins, butt caps, miter limit 10) and every
## other instruction as SvGraphics paints it, in order.
class OuterStrokeGraphics:
	extends SvGraphics
	## PIXI's const.ts: closePointEps and curveEps.
	const CLOSE_POINT_EPS: float = 0.0001
	const CURVE_EPS: float = 0.0001
	## PIXI's default stroke style: miterLimit.
	const MITER_LIMIT: float = 10
	## The strokes that lie outside their shapes.
	var _outer: Array[SvGraphics.Instruction] = []

	## The TS `stroke({ width, color, alpha, alignment: 0 })`.
	func stroke_outer(width: float, color: float, alpha: float = 1.0) -> OuterStrokeGraphics:
		var n: int = instructions.size()
		stroke(width, color, alpha)
		if instructions.size() > n:
			_outer.append(instructions[n])
		return self

	## Whether `ins` is a stroke outside its shape.
	func is_outer(ins: SvGraphics.Instruction) -> bool:
		return _outer.has(ins)

	func clear() -> SvGraphics:
		_outer.clear()
		return super()

	## A shape's points as PIXI's shape builders give them (a rect's corners, a circle's buildCircle points, a
	## polygon's own); empty where the builder refuses the shape (a rect with no area).
	static func points_of(s: SvGraphics.Shape) -> PackedFloat64Array:
		if s is SvGraphics.RectShape:
			var rs: SvGraphics.RectShape = s
			if not (rs.w > 0 and rs.h > 0):
				return PackedFloat64Array()
			return PackedFloat64Array([rs.x, rs.y, rs.x + rs.w, rs.y, rs.x + rs.w, rs.y + rs.h, rs.x, rs.y + rs.h])
		if s is SvGraphics.CircleShape:
			var cs: SvGraphics.CircleShape = s
			return SvGraphics.circle_points(cs.x, cs.y, cs.r)
		return (s as SvGraphics.PolyShape).points

	## PIXI's getOrientationOfPoints: -1 when the points turn one way, 1 the other way (or fewer than three points).
	static func orientation_of_points(points: PackedFloat64Array) -> float:
		var m: int = points.size()
		if m < 6:
			return 1.0
		var area: float = 0.0
		var x1: float = points[m - 2]
		var y1: float = points[m - 1]
		for i: int in range(0, m, 2):
			var x2: float = points[i]
			var y2: float = points[i + 1]
			area += (x2 - x1) * (y2 + y1)
			x1 = x2
			y1 = y2
		if area < 0:
			return -1.0
		return 1.0

	## PIXI's buildLine (8.23) for a stroke `width` px wide at `alignment` (flipAlignment false), closed or open, with
	## the style the TS's strokes have: miter joins (a bevel past the miter limit), butt caps. The round joins and the
	## round and square caps are not ported (no stroke of the game asks for them).
	static func build_line(points_in: PackedFloat64Array, width_in: float, style_alignment: float,
			closed: bool) -> StrokeGeometry:
		var out: StrokeGeometry = StrokeGeometry.new()
		var eps: float = CLOSE_POINT_EPS
		if points_in.size() == 0:
			return out
		var points: PackedFloat64Array = points_in
		var alignment: float = style_alignment
		if style_alignment != 0.5:
			var orientation: float = OuterStrokeGraphics.orientation_of_points(points)
			alignment = (alignment - 0.5) * orientation + 0.5
		var first_x: float = points[0]
		var first_y: float = points[1]
		var last_x: float = points[points.size() - 2]
		var last_y: float = points[points.size() - 1]
		var closed_shape: bool = closed
		var closed_path: bool = absf(first_x - last_x) < eps and absf(first_y - last_y) < eps
		if closed_shape:
			points = points.duplicate()
			if closed_path:
				points.resize(points.size() - 2)
				last_x = points[points.size() - 2]
				last_y = points[points.size() - 1]
			var mid_point_x: float = (first_x + last_x) * 0.5
			var mid_point_y: float = (last_y + first_y) * 0.5
			var opened: PackedFloat64Array = PackedFloat64Array([mid_point_x, mid_point_y])
			opened.append_array(points)
			opened.append(mid_point_x)
			opened.append(mid_point_y)
			points = opened
		var verts: PackedFloat64Array = PackedFloat64Array()
		var length: int = points.size() >> 1
		var index_count: int = points.size()
		var index_start: int = 0
		var width: float = width_in / 2
		var width_squared: float = width * width
		var miter_limit_squared: float = MITER_LIMIT * MITER_LIMIT
		var x0: float = points[0]
		var y0: float = points[1]
		var x1: float = points[2]
		var y1: float = points[3]
		var x2: float = 0.0
		var y2: float = 0.0
		var perp_x: float = -(y0 - y1)
		var perp_y: float = x0 - x1
		var perp1x: float = 0.0
		var perp1y: float = 0.0
		var dist: float = JsMath.sqrt(perp_x * perp_x + perp_y * perp_y)
		perp_x /= dist
		perp_y /= dist
		perp_x *= width
		perp_y *= width
		var ratio: float = alignment
		var inner_weight: float = (1 - ratio) * 2
		var outer_weight: float = ratio * 2
		# (not closedShape: a butt cap adds nothing)
		verts.append_array(PackedFloat64Array([x0 - perp_x * inner_weight, y0 - perp_y * inner_weight]))
		verts.append_array(PackedFloat64Array([x0 + perp_x * outer_weight, y0 + perp_y * outer_weight]))
		for i: int in range(1, length - 1):
			x0 = points[(i - 1) * 2]
			y0 = points[(i - 1) * 2 + 1]
			x1 = points[i * 2]
			y1 = points[i * 2 + 1]
			x2 = points[(i + 1) * 2]
			y2 = points[(i + 1) * 2 + 1]
			perp_x = -(y0 - y1)
			perp_y = x0 - x1
			dist = JsMath.sqrt(perp_x * perp_x + perp_y * perp_y)
			perp_x /= dist
			perp_y /= dist
			perp_x *= width
			perp_y *= width
			perp1x = -(y1 - y2)
			perp1y = x1 - x2
			dist = JsMath.sqrt(perp1x * perp1x + perp1y * perp1y)
			perp1x /= dist
			perp1y /= dist
			perp1x *= width
			perp1y *= width
			var dx0: float = x1 - x0
			var dy0: float = y0 - y1
			var dx1: float = x1 - x2
			var dy1: float = y2 - y1
			var dot: float = dx0 * dx1 + dy0 * dy1
			var cross: float = dy0 * dx1 - dy1 * dx0
			var clockwise: bool = cross < 0
			if absf(cross) < 0.001 * absf(dot):
				verts.append_array(PackedFloat64Array([x1 - perp_x * inner_weight, y1 - perp_y * inner_weight]))
				verts.append_array(PackedFloat64Array([x1 + perp_x * outer_weight, y1 + perp_y * outer_weight]))
				if dot >= 0:
					# (join miter: no round join)
					index_count += 2
					verts.append_array(PackedFloat64Array([x1 - perp1x * outer_weight, y1 - perp1y * outer_weight]))
					verts.append_array(PackedFloat64Array([x1 + perp1x * inner_weight, y1 + perp1y * inner_weight]))
				continue
			var c1: float = (-perp_x + x0) * (-perp_y + y1) - (-perp_x + x1) * (-perp_y + y0)
			var c2: float = (-perp1x + x2) * (-perp1y + y1) - (-perp1x + x1) * (-perp1y + y2)
			var px: float = (dx0 * c2 - dx1 * c1) / cross
			var py: float = (dy1 * c1 - dy0 * c2) / cross
			var p_dist: float = (px - x1) * (px - x1) + (py - y1) * (py - y1)
			var imx: float = x1 + (px - x1) * inner_weight
			var imy: float = y1 + (py - y1) * inner_weight
			var omx: float = x1 - (px - x1) * outer_weight
			var omy: float = y1 - (py - y1) * outer_weight
			var smaller_inside_segment_sq: float = minf(dx0 * dx0 + dy0 * dy0, dx1 * dx1 + dy1 * dy1)
			var inside_weight: float = inner_weight if clockwise else outer_weight
			var smaller_inside_diagonal_sq: float = smaller_inside_segment_sq + inside_weight * inside_weight * width_squared
			var inside_miter_ok: bool = p_dist <= smaller_inside_diagonal_sq
			if inside_miter_ok:
				# (join miter: the bevel past the miter limit; no round join)
				if p_dist / width_squared > miter_limit_squared:
					if clockwise:
						verts.append_array(PackedFloat64Array([imx, imy]))
						verts.append_array(PackedFloat64Array([x1 + perp_x * outer_weight, y1 + perp_y * outer_weight]))
						verts.append_array(PackedFloat64Array([imx, imy]))
						verts.append_array(PackedFloat64Array([x1 + perp1x * outer_weight, y1 + perp1y * outer_weight]))
					else:
						verts.append_array(PackedFloat64Array([x1 - perp_x * inner_weight, y1 - perp_y * inner_weight]))
						verts.append_array(PackedFloat64Array([omx, omy]))
						verts.append_array(PackedFloat64Array([x1 - perp1x * inner_weight, y1 - perp1y * inner_weight]))
						verts.append_array(PackedFloat64Array([omx, omy]))
					index_count += 2
				else:
					verts.append_array(PackedFloat64Array([imx, imy]))
					verts.append_array(PackedFloat64Array([omx, omy]))
			else:
				verts.append_array(PackedFloat64Array([x1 - perp_x * inner_weight, y1 - perp_y * inner_weight]))
				verts.append_array(PackedFloat64Array([x1 + perp_x * outer_weight, y1 + perp_y * outer_weight]))
				if p_dist / width_squared <= miter_limit_squared:
					if clockwise:
						verts.append_array(PackedFloat64Array([omx, omy]))
						verts.append_array(PackedFloat64Array([omx, omy]))
					else:
						verts.append_array(PackedFloat64Array([imx, imy]))
						verts.append_array(PackedFloat64Array([imx, imy]))
					index_count += 2
				verts.append_array(PackedFloat64Array([x1 - perp1x * inner_weight, y1 - perp1y * inner_weight]))
				verts.append_array(PackedFloat64Array([x1 + perp1x * outer_weight, y1 + perp1y * outer_weight]))
				index_count += 2
		x0 = points[(length - 2) * 2]
		y0 = points[(length - 2) * 2 + 1]
		x1 = points[(length - 1) * 2]
		y1 = points[(length - 1) * 2 + 1]
		perp_x = -(y0 - y1)
		perp_y = x0 - x1
		dist = JsMath.sqrt(perp_x * perp_x + perp_y * perp_y)
		perp_x /= dist
		perp_y /= dist
		perp_x *= width
		perp_y *= width
		verts.append_array(PackedFloat64Array([x1 - perp_x * inner_weight, y1 - perp_y * inner_weight]))
		verts.append_array(PackedFloat64Array([x1 + perp_x * outer_weight, y1 + perp_y * outer_weight]))
		# (not closedShape: a butt cap adds nothing)
		var eps2: float = CURVE_EPS * CURVE_EPS
		var indices: PackedInt32Array = PackedInt32Array()
		for i: int in range(index_start, index_count + index_start - 2):
			x0 = verts[i * 2]
			y0 = verts[i * 2 + 1]
			x1 = verts[(i + 1) * 2]
			y1 = verts[(i + 1) * 2 + 1]
			x2 = verts[(i + 2) * 2]
			y2 = verts[(i + 2) * 2 + 1]
			if absf(x0 * (y1 - y2) + x1 * (y2 - y0) + x2 * (y0 - y1)) < eps2:
				continue
			indices.append_array(PackedInt32Array([i, i + 1, i + 2]))
		out.vertices = verts
		out.indices = indices
		return out

	## What `_draw` paints for a stroke outside its shapes: PIXI's buildLine of each shape, as buildContextBatches
	## builds it (the shape's points, its `closePath ?? true`, alignment 0); a shape the builder refuses gives no point.
	static func outer_geometry(ins: SvGraphics.Instruction) -> Array[StrokeGeometry]:
		var out: Array[StrokeGeometry] = []
		var w: float = (ins as SvGraphics.Stroke).width
		for s: SvGraphics.Shape in ins.shapes:
			var closed: bool = not (s is SvGraphics.PolyShape) or (s as SvGraphics.PolyShape).closed
			out.append(OuterStrokeGraphics.build_line(OuterStrokeGraphics.points_of(s), w, 0.0, closed))
		return out

	func _draw() -> void:
		var all: Array[SvGraphics.Instruction] = instructions
		for ins: SvGraphics.Instruction in all:
			if not _outer.has(ins):
				var one: Array[SvGraphics.Instruction] = [ins]
				instructions = one
				super()
				continue
			var c: Color = SvGraphics.to_color(ins.color, ins.alpha)
			var cs: PackedColorArray = PackedColorArray([c, c, c])
			for geo: StrokeGeometry in OuterStrokeGraphics.outer_geometry(ins):
				var v: PackedFloat64Array = geo.vertices
				for k: int in range(0, geo.indices.size(), 3):
					var tri: PackedVector2Array = PackedVector2Array()
					for t: int in 3:
						var at: int = geo.indices[k + t] * 2
						tri.append(Vector2(v[at], v[at + 1]))
					draw_primitive(tri, cs, PackedVector2Array())
		instructions = all


var _g: OuterStrokeGraphics = OuterStrokeGraphics.new()
## The goal's name: over the target while it is in view, beside the arrow while it is not. Made
## (with its style, once) the first time a walk names its target: the scripts build their walks
## up front, some where there is no canvas (tests/campaign.test.ts).
var _caption: PixelText = null
## A String or null.
var _caption_text: Variant = null
## The place of the arrow drawn now (null: none).
var _arrow_at: GoalPointer.PointerPlace = null


func _init() -> void:
	add_child(_g)


func clear() -> void:
	_g.clear()
	_arrow_at = null
	if _caption != null:
		_caption.visible = false


## The name to show with the pointer (null: none). Redrawn only when it changes.
func set_caption(text: Variant) -> void:
	if text == _caption_text:
		return
	_caption_text = text
	if text == null or text == "":
		return
	if _caption != null:
		_caption.set_text(text)
	else:
		_caption = PixelText.new(text, {"color": "#fff36a", "outline": "#120818",
			"max_width": Config.STORY.GOAL_POINTER.CAPTION_MAX_W, "align": "center"}).set_origin(0.5)
		_caption.visible = false
		add_child(_caption)


## Points at the target at screen point `s` (world pixels): `cam` is the camera's centre, `w` x
## `h` the view, `slit` the visor's slit while the visor is down (null otherwise), `near` true
## when he is next to the target (its name is not needed over it then), `top` how tall the target
## stands (px; 0 for a place on the ground), `hud_bottom` the HUD's lowest line (px; upright
## read for the arrow alone). A target he cannot see gets the arrow (steady) with its name beside it; a
## target in view gets its name above it.
func point_at(s: SvProjection.Vec2, cam: Object, w: float, h: float, slit: Object, near: bool, top: float = 0.0,
		hud_bottom: float = 0.0) -> void:
	var cam_x: float = cam.get("x")
	var cam_y: float = cam.get("y")
	show_at(GoalPointer.goal_pointer(s.x - (cam_x - w / 2), s.y - (cam_y - h / 2), w, h, slit, hud_bottom), w, h, near, top,
		hud_bottom)


## Draws the pointer `p` (point_at's own second half: the TS's `pointAt` was one method).
func show_at(p: GoalPointer.PointerPlace, w: float, h: float, near: bool, top: float = 0.0, hud_bottom: float = 0.0) -> void:
	if not p.seen:
		_arrow_at = p
		var at: Callable = func(a: float) -> PackedFloat64Array:
			return PackedFloat64Array([p.x + JsMath.cos(a) * SIZE, p.y + JsMath.sin(a) * SIZE])
		var pts: PackedFloat64Array = PackedFloat64Array()
		pts.append_array(at.call(p.angle))
		pts.append_array(at.call(p.angle + 2.5))
		pts.append_array(at.call(p.angle - 2.5))
		_g.poly(pts).fill(0xfff36a)
		_g.stroke_outer(1, 0x120818)
	elif near:
		return
	var c: PixelText = _caption
	if c == null or _caption_text == null or _caption_text == "":
		return
	var place: SvProjection.Vec2 = GoalPointer.caption_centre(p, c.text_width, c.text_height, w, h, top, hud_bottom)
	c.position = Vector2(place.x, place.y)
	c.visible = true


## Whether the arrow or the name shown now lies over `box` (view px).
func lies_over(box: Depth.Rect) -> bool:
	var over: Callable = func(x: float, y: float, hw: float, hh: float) -> bool:
		return x - hw < box.x + box.w and x + hw > box.x and y - hh < box.y + box.h and y + hh > box.y
	if _arrow_at != null and over.call(_arrow_at.x, _arrow_at.y, SIZE, SIZE):
		return true
	return _caption != null and _caption.visible and over.call(_caption.position.x, _caption.position.y, _caption.text_width / 2,
		_caption.text_height / 2)


## The walk destroys the arrow (`this.arrow.destroy()`): out of its parent now, freed with its children (the Graphics
## and the caption) at the end of the frame.
func destroy() -> void:
	var parent: Node = get_parent()
	if parent != null:
		parent.remove_child(self)
	queue_free()
