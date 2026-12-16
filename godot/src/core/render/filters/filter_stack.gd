## New, no TS twin (docs/godot-port/FILES.md, "New files with no TS twin"): PIXI's filter list on a container that
## covers the view (the TS `container.filters = [a, b, ...]`), for the Green Zone walk's world root: the title's
## backdrop `[blur, glitch]` (src/core/flow/walkFlow.ts, showTitle), the attack's `[glitch]`
## (src/core/flow/greenZone/greenZoneScene.ts, updateAttackFx) and `[]` (WalkFlow.startPlaying). It replaces phase 05's
## GameScene.WorldGlitch, which held the attack glitch alone: one holder for every filter the world root gets.
##
## PIXI (node_modules/pixi.js, FilterSystem and TexturePool): the container is drawn into a texture of its frame (its
## bounds clipped to the screen, then grown on every side by the sum of the filters' paddings), each filter runs over the
## last one's output in the list's order, the last onto the screen at the frame's place. A pooled texture is, on each
## axis, the next power of two of the frame, or the screen's size when the frame fits in the screen and the screen is
## smaller (`pooled_size`); the frame sits at its top left and the shaders read the texture's size through the filter
## globals (uInputSize, uInputClamp: GlitchFilter.set_filter_globals). A BlurFilter runs as its passes (blur.gd), each a
## filter of its own over a texture of the same size.
##
## Godot: the container (`layer`) leaves its parent for `source`, a transparent SubViewport of the pooled size whose
## canvas is moved by the padding (the frame's top left is the texture's); each pass but the last is a Sprite2D drawing
## the previous texture (its frame region) through the pass's material into a SubViewport of its own, which holds the one
## before it (Godot renders the innermost first: the passes run in order within a frame); the last pass is `display`, a
## Sprite2D at the frame's place in the layer's parent, at the layer's index. With no filter the layer is back in its
## place and nothing extra is drawn. Here the container covers the view (a world: its ground fills it), so the frame is
## the view grown by the padding. Blur passes and the title glitch sample linearly (their PIXI textures do), the walk's
## glitch nearest (as phase 05's WorldGlitch, checked against the TS's gz-attack).
class_name FilterStack
extends RefCounted

## The filters as given (the TS `layer.filters`): BlurFilter, GlitchFilter, TitleGlitchFilter or TextGlitchFilter.
var filters: Array = []
## The layer drawn through them, null when none.
var _layer: Node2D = null
## The view's size (the screen the frame is clipped to), as last resized.
var _view_w: float = 1.0
var _view_h: float = 1.0
## The nodes of the chain while filters are set: the first viewport, every viewport (first to last), the sprite of
## every pass (`display` is the last).
var source: SubViewport = null
var _viewports: Array[SubViewport] = []
var _sprites: Array[Sprite2D] = []
var display: Sprite2D = null


## The view is `w` x `h` (the scene's resize): the frame and the textures follow.
func resize(w: float, h: float) -> void:
	_view_w = w
	_view_h = h
	if _layer != null and not filters.is_empty():
		_size_chain()


## The TS `layer.filters = list` (a new array: `[]` takes every filter off).
func set_filters(layer: Node2D, list: Array) -> void:
	if _layer != null:
		_unchain()
	filters = list.duplicate()
	if list.is_empty():
		return
	_chain(layer)


## Whether `layer` is drawn through exactly `list` (the TS `layer.filters?.length === n && layer.filters[k] === ...`).
func holds(layer: Node2D, list: Array) -> bool:
	if _layer != layer or filters.size() != list.size():
		return false
	for k: int in list.size():
		if not is_same(filters[k], list[k]):
			return false
	return true


## The sum of the filters' paddings (PIXI's FilterSystem adds them up): the blur's, the text glitch's; the walk's and the
## title's glitch have none.
func padding() -> float:
	var p: float = 0.0
	for f: Variant in filters:
		if f is BlurFilter:
			p += (f as BlurFilter).padding
		elif f is TextGlitchFilter:
			p += TextGlitchFilter.PADDING
	return p


## PIXI's TexturePool.getOptimalSize on one axis (resolution 1): the next power of two of `frame`, or `screen` when the
## frame fits in it and it is smaller.
static func pooled_size(frame: float, screen: float) -> int:
	var px: int = int(ceilf(frame - 0.000001))
	var po2: int = FilterStack._next_pow2(px)
	if px <= int(screen):
		return mini(int(screen), po2)
	return po2


## PIXI's nextPow2 (maths/misc/pow2): the smallest power of two at least `v` (1 for 0).
static func _next_pow2(v: int) -> int:
	var n: int = maxi(v, 1) - 1
	n |= n >> 1
	n |= n >> 2
	n |= n >> 4
	n |= n >> 8
	n |= n >> 16
	return n + 1


## Every pass in the order PIXI runs them: [material, linear sampling, the filter it belongs to].
func _passes() -> Array:
	var out: Array = []
	for f: Variant in filters:
		if f is BlurFilter:
			for m: ShaderMaterial in (f as BlurFilter).passes():
				out.append([m, true, f])
		elif f is GlitchFilter:
			out.append([(f as GlitchFilter).material, false, f])
		elif f is TitleGlitchFilter:
			out.append([(f as TitleGlitchFilter).material, true, f])
		elif f is TextGlitchFilter:
			out.append([(f as TextGlitchFilter).material, true, f])
		else:
			push_error("FilterStack: not a filter: %s" % [f])
	return out


func _chain(layer: Node2D) -> void:
	_layer = layer
	var passes: Array = _passes()
	source = FilterStack._new_viewport()
	_viewports = [source]
	_sprites = []
	var parent: Node = layer.get_parent()
	var index: int = layer.get_index() if parent != null else 0
	if parent != null:
		parent.remove_child(layer)
	source.add_child(layer)
	var inner: SubViewport = source
	for k: int in passes.size():
		var pass_entry: Array = passes[k]
		var sprite: Sprite2D = Sprite2D.new()
		sprite.centered = false
		sprite.region_enabled = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if pass_entry[1] else CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		sprite.material = pass_entry[0]
		_sprites.append(sprite)
		if k < passes.size() - 1:
			var vp: SubViewport = FilterStack._new_viewport()
			vp.add_child(inner)
			vp.add_child(sprite)
			_viewports.append(vp)
			inner = vp
		else:
			display = sprite
			display.add_child(inner)
	if parent != null:
		parent.add_child(display)
		parent.move_child(display, index)
	_size_chain()
	# The textures exist once the viewports are in the tree. A node's `tree_entered` comes before its children enter, so
	# the hook is the innermost viewport's: when `source` enters, every viewport around it is in already (and again
	# whenever the chain comes back into the tree).
	source.tree_entered.connect(_follow)
	if source.is_inside_tree():
		_follow()


## The textures of the viewports and the source's canvas offset, once in the tree (a viewport's texture and canvas exist
## there alone).
func _follow() -> void:
	for k: int in _sprites.size():
		if is_instance_valid(_viewports[k]) and _viewports[k].is_inside_tree():
			_sprites[k].texture = _viewports[k].get_texture()
	_place_canvas()


## The frame's top left is the texture's: the layer drawn `padding` right and down (only inside the tree: a viewport has
## no canvas outside it).
func _place_canvas() -> void:
	if source != null and source.is_inside_tree():
		var p: float = padding()
		source.canvas_transform = Transform2D(0.0, Vector2(p, p))


## The frame (the view grown by the padding), the pooled size, every viewport, region, place and filter global.
func _size_chain() -> void:
	var p: float = padding()
	var fw: float = _view_w + 2.0 * p
	var fh: float = _view_h + 2.0 * p
	var tw: int = FilterStack.pooled_size(fw, _view_w)
	var th: int = FilterStack.pooled_size(fh, _view_h)
	var size: Vector2i = Vector2i(tw, th)
	for vp: SubViewport in _viewports:
		if vp.size != size:
			vp.size = size
	_place_canvas()
	for sprite: Sprite2D in _sprites:
		sprite.region_rect = Rect2(0.0, 0.0, fw, fh)
	display.position = Vector2(-p, -p)
	for f: Variant in filters:
		if f is BlurFilter:
			for m: ShaderMaterial in (f as BlurFilter).passes():
				GlitchFilter.set_filter_globals(m, fw, fh, false, float(tw), float(th))
		elif f is GlitchFilter:
			(f as GlitchFilter).set_input_size(fw, fh, float(tw), float(th))
		elif f is TitleGlitchFilter:
			(f as TitleGlitchFilter).set_input_size(fw, fh, float(tw), float(th))
		elif f is TextGlitchFilter:
			(f as TextGlitchFilter).set_input_size(fw, fh, float(tw), float(th))


## The layer back in the display's place; the chain's nodes freed.
func _unchain() -> void:
	var layer: Node2D = _layer
	_layer = null
	if display == null:
		return
	var parent: Node = display.get_parent()
	var index: int = display.get_index() if parent != null else 0
	if is_instance_valid(layer) and layer.get_parent() == source:
		source.remove_child(layer)
		if parent != null:
			parent.remove_child(display)
			parent.add_child(layer)
			parent.move_child(layer, index)
	elif parent != null:
		parent.remove_child(display)
	for s: Sprite2D in _sprites:
		s.material = null
	# Freed now (not queued): the chain is the stack's own, nothing else holds it, and a filter put on and off during the
	# walk would otherwise pile queued nodes up until the frame ends.
	display.free()
	display = null
	source = null
	_viewports = []
	_sprites = []


## The owner goes (PIXI leaves a container's filters alone when it is destroyed: the filters themselves are the owners'):
## the chain's nodes freed, the layer left where it is (its owner frees it: World.destroy takes the world's root out).
func destroy() -> void:
	if display != null:
		var parent: Node = display.get_parent()
		if parent != null:
			parent.remove_child(display)
		if is_instance_valid(_layer) and _layer.get_parent() == source:
			source.remove_child(_layer)
		for s: Sprite2D in _sprites:
			s.material = null
		display.free()
	display = null
	source = null
	_viewports = []
	_sprites = []
	_layer = null
	filters = []


## The chain's nodes out of the tree when the holder goes without `destroy` (a node is not reference-counted).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and display != null and is_instance_valid(display) and display.get_parent() == null \
			and not display.is_queued_for_deletion():
		if is_instance_valid(_layer) and _layer.get_parent() == source:
			source.remove_child(_layer)
		display.free()


static func _new_viewport() -> SubViewport:
	var vp: SubViewport = SubViewport.new()
	vp.disable_3d = true
	vp.transparent_bg = true
	vp.snap_2d_transforms_to_pixel = true
	vp.snap_2d_vertices_to_pixel = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.gui_disable_input = true
	vp.size = Vector2i(1, 1)
	return vp
