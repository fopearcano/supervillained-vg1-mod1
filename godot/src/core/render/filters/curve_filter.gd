## Port of src/core/render/filters/curveFilter.ts
## The curved world's ground (OPTIONS > WORLD): bends the layer it is set on into the dome of
## core/math/curve.gd. Set by `WorldCurve` on the world's ground layer, with a filter area that
## reaches above the screen (it pulls the ground from there).
##
## Godot (README, section 3; phases/04-world.md, "Outputs"): the TS GLSL is godot/shaders/curve.gdshader (loaded by path
## at run time). PIXI renders the layer a filter is set on into a texture over the filter area and runs the shader on it;
## here the layer is drawn into `viewport`, a SubViewport of the area's size (transparent, nearest, pixel-snapped like
## the logical view) whose canvas transform puts the area's top-left (world px) at its origin, so it follows the camera;
## `display`, a Sprite2D showing the viewport's texture through `material` (the shader), stands where the layer stood in
## its parent, at the area's top-left. The viewport renders only while a layer is set on it (every frame), never while
## the world is flat: the layer is then back in its parent at its place and the display out of the tree (with the
## viewport, its child). The TS `container.filters = [filter]` / `= []` are `apply_to` / `remove_from`, the TS
## `filterArea` is `set_area`; `set` (Object's in Godot) is `set_dome`. The centre is given in the layer's own px (world
## px), the TS's on screen: the shader works in the area's px, where the area's offset on screen cancels out.
class_name CurveFilter
extends RefCounted

const SHADER_PATH: String = "res://shaders/curve.gdshader"

var material: ShaderMaterial = ShaderMaterial.new()
## The ground's own render target while the filter is set (a child of `display`).
var viewport: SubViewport = SubViewport.new()
## What shows the bent ground where the layer stood.
var display: Sprite2D = Sprite2D.new()
## The layer drawn through it (the TS `container.filters[0] === this`), null when none.
var _layer: Node2D = null
## The dome's centre (the layer's px) and the area (the layer's px), as last set.
var _centre_x: float = 0.0
var _centre_y: float = 0.0
var _area_x: float = 0.0
var _area_y: float = 0.0
var _area_w: float = 1.0
var _area_h: float = 1.0


func _init() -> void:
	material.shader = load(SHADER_PATH)
	material.set_shader_parameter("uCentre", Vector2(0.0, 0.0))
	material.set_shader_parameter("uCurve", Vector3(0.0, 0.0, 0.0))
	material.set_shader_parameter("uSize", Vector2(1.0, 1.0))
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.snap_2d_transforms_to_pixel = true
	viewport.snap_2d_vertices_to_pixel = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.gui_disable_input = true
	viewport.size = Vector2i(1, 1)
	display.centered = false
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display.material = material
	display.add_child(viewport)
	# A world drawn before it is on a stage: its area is applied as soon as the viewport's canvas exists.
	viewport.tree_entered.connect(_follow)


## The dome: centred on the layer's point (cx, cy), drop kx·x² + ky·y² − lift.
func set_dome(cx: float, cy: float, kx: float, ky: float, lift: float) -> void:
	_centre_x = cx
	_centre_y = cy
	material.set_shader_parameter("uCurve", Vector3(kx, ky, lift))
	_upload_centre()


## The TS `ground.filterArea = area`: the layer's rectangle (its px) drawn into the viewport and shown bent.
func set_area(area: Depth.Rect) -> void:
	_area_x = area.x
	_area_y = area.y
	_area_w = area.w
	_area_h = area.h
	var size: Vector2i = Vector2i(int(area.w), int(area.h))
	if viewport.size != size:
		viewport.size = size
	display.position = Vector2(area.x, area.y)
	material.set_shader_parameter("uSize", Vector2(area.w, area.h))
	_upload_centre()
	_follow()


## The viewport's canvas put at the area's top-left, and the display showing it: only inside the tree (a viewport's
## canvas exists there alone; out of it nothing is drawn), so again once the display has taken the layer's place.
func _follow() -> void:
	if not viewport.is_inside_tree():
		return
	viewport.canvas_transform = Transform2D(0.0, Vector2(-_area_x, -_area_y))
	if display.texture == null:
		display.texture = viewport.get_texture()


func _upload_centre() -> void:
	material.set_shader_parameter("uCentre", Vector2(_centre_x - _area_x, _centre_y - _area_y))


## Whether `layer` is drawn through this filter (the TS `layer.filters?.[0] === filter`).
func is_on(layer: Node2D) -> bool:
	return _layer == layer


## Whether a layer is drawn through it (the TS `layer.filters?.length`).
func is_set() -> bool:
	return _layer != null


## The TS `layer.filters = [filter]`: the layer leaves its parent for the viewport, the display takes its place.
func apply_to(layer: Node2D) -> void:
	if _layer != null:
		remove_from(_layer)
	var parent: Node = layer.get_parent()
	var index: int = layer.get_index() if parent != null else 0
	if parent != null:
		parent.remove_child(layer)
		parent.add_child(display)
		parent.move_child(display, index)
	viewport.add_child(layer)
	_layer = layer
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_follow()


## The TS `layer.filters = []`: the layer back in the display's place, the viewport no longer drawn.
func remove_from(layer: Node2D) -> void:
	if _layer != layer:
		return
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var parent: Node = display.get_parent()
	var index: int = display.get_index() if parent != null else 0
	viewport.remove_child(layer)
	if parent != null:
		parent.remove_child(display)
		parent.add_child(layer)
		parent.move_child(layer, index)
	_layer = null


## PIXI's `filter.destroy()`: the display and its viewport freed (with the layer, if it is still drawn through them:
## its owner is being destroyed).
func destroy() -> void:
	if not is_instance_valid(display):
		return
	var parent: Node = display.get_parent()
	if parent != null:
		parent.remove_child(display)
	display.queue_free()
	_layer = null
