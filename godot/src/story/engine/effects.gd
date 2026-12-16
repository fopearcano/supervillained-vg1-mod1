## Port of src/story/engine/effects.ts
## The scene's effects and feedback for scripts: campaign effects handed to the notices, popups,
## the screen flash, the visor, the fog, the bleach and the camera shake (StoryScene delegates to
## it). The screen effects are kept by the scene's screen overlay, the bleach on the world's layers.
##
## (The scene is held through a WeakRef (docs/godot-port design note of phase 07, section 4). An Effects is the design
## note's Dictionary; a Point a SvProjection.Vec2; a VisorStyle a String. The TS getters and setters `visor`,
## `visorStyle`, `fog` and the setter `bleach` are properties (`visor_style`; `bleach` keeps the last value set, which
## the TS's setter-only property never gives back: nothing reads it). The TS's private `bleachFilter` is `bleach_filter`.
##
## Godot-only: the bleach. PIXI's `new ColorMatrixFilter()` is the inner class `StoryEffects.ColorMatrixFilter` (its
## matrix, `reset`, `saturate`, `clipToViewport` as `clip_to_viewport`, and the material running
## godot/shaders/color_matrix.gdshader). The TS sets it as the only filter of four layers of the world
## (`l.filters = [bleachFilter]`, `= []`); here each such layer is drawn through it by a `StoryEffects.BleachLayer`: the
## layer leaves its parent for a transparent SubViewport, shown through the filter's material by a Sprite2D at the
## layer's place (as core/render/filters/filter_stack.gd draws a filtered container; that one cannot hold these: it
## takes the view for the container's frame at the screen's origin, and these layers lie inside the world's root, which
## the camera moves every frame, two of them inside the curved world's own SubViewport). The frame is the viewport the
## layer is drawn in, followed after every World.render (`follow_bleach`, from StoryScene.render): the logical view
## while the world is flat, which clips to the screen as PIXI's `clipToViewport` does, and the curved ground's
## SubViewport (its filter area) while it is curved, which keeps the strip above the screen the curve pulls the ground
## from: the meaning of the TS's `clipToViewport = !curve.wanted`, kept as a field.)
class_name StoryEffects
extends RefCounted

## A popup's widest line sideways (px; upright 150): about 27 letters.
const SAY_SIDEWAYS_W: float = 220

## How high the cast's heads are over their feet (px): a world popup's default.
const SAY_TOP: float = 32


## Godot-only: PIXI 8's ColorMatrixFilter, as much of it as the bleach uses (`reset`, `saturate(amount, false)`: the
## matrix loaded, not multiplied; `alpha` 1; `clipToViewport`), with the material that runs it.
class ColorMatrixFilter extends RefCounted:
	const SHADER_PATH: String = "res://shaders/color_matrix.gdshader"

	## The 5 x 4 matrix, row by row (PIXI's uniform uColorMatrix, sent as 32-bit floats).
	var matrix: PackedFloat64Array = PackedFloat64Array()
	## PIXI's `clipToViewport` (see the header: the frame is the viewport the layer is drawn in).
	var clip_to_viewport: bool = true
	var material: ShaderMaterial = ShaderMaterial.new()

	func _init() -> void:
		material.shader = load(SHADER_PATH)
		material.set_shader_parameter("uAlpha", 1.0)
		reset()

	func reset() -> void:
		_load_matrix(PackedFloat64Array([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0]))

	## PIXI's `saturate(amount, multiply)`; `multiply` false only (the bleach's).
	func saturate(amount: float, _multiply: bool) -> void:
		var x: float = amount * 2.0 / 3.0 + 1.0
		var y: float = (x - 1.0) * -0.5
		_load_matrix(PackedFloat64Array([x, y, y, 0, 0, y, x, y, 0, 0, y, y, x, 0, 0, 0, 0, 0, 1, 0]))

	func _load_matrix(m: PackedFloat64Array) -> void:
		matrix = m
		material.set_shader_parameter("uColorMatrix", PackedFloat32Array(Array(m)))

	## PIXI's `destroy()`: the material let go.
	func destroy() -> void:
		material = null


## Godot-only: one layer drawn through the bleach (see the header): `layer` inside `viewport`, shown by `display` at the
## layer's place in its parent.
class BleachLayer extends RefCounted:
	var layer: Node2D
	var viewport: SubViewport
	var display: Sprite2D

	func _init(p_layer: Node2D, filter: ColorMatrixFilter) -> void:
		layer = p_layer
		viewport = SubViewport.new()
		viewport.disable_3d = true
		viewport.transparent_bg = true
		viewport.snap_2d_transforms_to_pixel = true
		viewport.snap_2d_vertices_to_pixel = true
		viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		viewport.gui_disable_input = true
		viewport.size = Vector2i(1, 1)
		display = Sprite2D.new()
		display.centered = false
		display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		display.material = filter.material
		display.add_child(viewport)
		var parent: Node = layer.get_parent()
		var index: int = layer.get_index() if parent != null else 0
		if parent != null:
			parent.remove_child(layer)
		viewport.add_child(layer)
		if parent != null:
			parent.add_child(display)
			parent.move_child(display, index)
		follow()

	## The frame: the viewport the layer's parent is drawn in, its canvas as the parent's (only inside the tree: a
	## viewport has no canvas and no texture outside it).
	func follow() -> void:
		if not display.is_inside_tree():
			return
		var parent: Node = display.get_parent()
		if not (parent is CanvasItem):
			return
		var xf: Transform2D = (parent as CanvasItem).get_global_transform_with_canvas()
		var size: Vector2i = Vector2i(display.get_viewport().get_visible_rect().size)
		if viewport.size != size:
			viewport.size = size
		viewport.canvas_transform = xf
		display.transform = xf.affine_inverse()
		if display.texture == null:
			display.texture = viewport.get_texture()

	## The layer back at the display's place; the display freed (with the viewport).
	func remove() -> void:
		if not is_instance_valid(display):
			return
		var parent: Node = display.get_parent()
		var index: int = display.get_index() if parent != null else 0
		if is_instance_valid(layer) and layer.get_parent() == viewport:
			viewport.remove_child(layer)
			if parent != null:
				parent.add_child(layer)
				parent.move_child(layer, index)
		if parent != null:
			parent.remove_child(display)
		display.material = null
		display.free()
		display = null


var bleach_filter: ColorMatrixFilter = ColorMatrixFilter.new()
## Godot-only: the layers drawn through `bleach_filter` (the TS's `l.filters[0] === bleachFilter`), by layer.
var _bleached: Dictionary[Node2D, BleachLayer] = {}
var _bleach: float = 0.0
var _scene_ref: WeakRef


func _init(p_scene: StoryScene) -> void:
	_scene_ref = weakref(p_scene)


var _scene: StoryScene:
	get:
		return _scene_ref.get_ref() as StoryScene


## Applies campaign effects to this attempt and shows what changed. They are saved with the
## campaign when the scene is finished (core/flow/storyFlow.ts), never half way through.
func apply(fx: Dictionary) -> void:
	var scene: StoryScene = _scene
	var changes: Array[Dictionary] = CampaignRules.apply_effects(scene.state, fx)
	for k: int in changes.size():
		var c: Dictionary = changes[k]
		scene.notice(c["label"], Config.C.green if c["positive"] else Config.C.red, k * 0.25)


## A text popup above a world position (grid). `top`: how far above the ground point the
## speaker's head is (px); the cast's is 32. Sideways (a view wider than tall) it is wider, so it
## takes fewer lines of the short view (SAY_SIDEWAYS_W).
func say(text: String, at: SvProjection.Vec2, color: String, top: float = SAY_TOP) -> void:
	var scene: StoryScene = _scene
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(at.x, at.y)
	var widest: float = SAY_SIDEWAYS_W if Display.is_landscape(scene.w, scene.h) else 150.0
	scene.popups.text(text, s.x, s.y - JsMath.max(40, top + 8), {"color": color, "glow": "self", "glow_alpha": 0.3,
		"align": "center", "max_width": JsMath.min(widest, scene.w - 24)}, 1.2, -16, true, s.y)


func flash(color: float, alpha: float) -> void:
	_scene.screen_overlay.flash(color, alpha)


## 1.1's bucket, 2.1's great helm slipping over his eyes (0 = up, STORY.VISOR.MAX = down to a
## slit round him). `visor_style`: what the bands look like (entities/head_gear.gd sets it). Kept
## by the screen overlay, which draws them.
var visor: float:
	get:
		return _scene.screen_overlay.visor
	set(v):
		_scene.screen_overlay.visor = v

var visor_style: String:
	get:
		return _scene.screen_overlay.visor_style
	set(v):
		_scene.screen_overlay.visor_style = v

## 7.4: smoke (0 = clear, 1 = only a small circle around Zampanò is visible).
var fog: float:
	get:
		return _scene.screen_overlay.fog
	set(v):
		_scene.screen_overlay.fog = v

## 6.4: the desert bleaching the drawing (0 = normal colour, 1 = grey; negative = more saturated,
## 7.1's city). The fx layer keeps its colour.
var bleach: float:
	get:
		return _bleach
	set(v):
		_bleach = v
		var world: World = _scene.world
		if world == null:
			return
		var layers: Array[Node2D] = [world.map_renderer.root, world.decal_layer, world.stand_layer, world.object_layer]
		if absf(v) <= 0.001:
			for l: Node2D in layers:
				_set_bleached(l, false)
			return
		bleach_filter.reset()
		bleach_filter.saturate(-JsMath.max(-1, JsMath.min(1, v)), false)
		# In the curved world the ground is pulled into view from above the screen: inside the
		# curve's filter the bleach must keep that strip (PIXI clips a filter to the screen).
		bleach_filter.clip_to_viewport = not world.curve.wanted
		for l: Node2D in layers:
			if not _bleached.has(l):
				_set_bleached(l, true)


## Godot-only: whether `layer` is drawn through the bleach (the TS's `l.filters[0] === bleachFilter`).
func bleached(layer: Node2D) -> bool:
	return _bleached.has(layer)


## Godot-only: the TS's `l.filters = [bleachFilter]` (on) or `l.filters = []` (off).
func _set_bleached(layer: Node2D, on: bool) -> void:
	if on:
		if not _bleached.has(layer):
			_bleached[layer] = BleachLayer.new(layer, bleach_filter)
		return
	if _bleached.has(layer):
		_bleached[layer].remove()
		_bleached.erase(layer)


## Godot-only: the bleached layers follow the camera and the curve (after World.render, every frame).
func follow_bleach() -> void:
	for b: BleachLayer in _bleached.values():
		if is_instance_valid(b.display):
			b.follow()


func shake(amount: float) -> void:
	var world: World = _scene.world
	if world != null:
		world.camera.shake(amount)


## The scene is torn down, its stage first (StoryScene.exit): the bleach filter goes too (PIXI
## leaves a container's filters alone when it is destroyed). Every stage of the scene shares it.
## (Godot: the layers' displays went with the world's root; the records of them go here.)
func destroy() -> void:
	_bleached.clear()
	bleach_filter.destroy()
