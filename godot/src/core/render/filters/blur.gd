## Port of src/core/render/filters/blur.ts
class_name BlurFilter
extends RefCounted
## PIXI 8's BlurFilter as the game makes it (`new BlurFilter({ strength, quality, resolution: 1 })`: the title's
## backdrop at strength 3 and quality 2, the title's footer glow and the snap's halo at quality 3), with its two
## BlurFilterPass (horizontal, then vertical) over godot/shaders/blur.gdshader, and the TS's destroyBlur.
##
## PIXI (node_modules/pixi.js, filters/defaults/blur, not `legacy`, kernel size 5): each direction runs `quality`
## passes; the first at strength / sqrt(1 + 1/4 + 1/16 ...) (one term per pass: the variances add up to the
## strength's), each next one at half the last; BlurFilter.apply runs every horizontal pass, then every vertical one
## when both strengths are non-zero, else only the vertical ones if that strength is non-zero, else only the
## horizontal ones. A pass draws its input 1:1, sampling linearly between texels; the last one blends onto the target.
##
## Godot: one ShaderMaterial per pass (`materials`, in that order). A material reads the texture of the node it is on,
## so the passes are chained through SubViewports: BlurFilter.Chain puts what is to be blurred into `source` (a
## transparent SubViewport of the chain's size), draws each pass but the last into a SubViewport of its own, nested so
## that Godot renders the innermost first, and draws the last pass itself, at its own position. PIXI's `padding` (the
## room the blur needs around its content) is `padding`: PIXI clips the filter's frame to the screen, then grows it by
## the padding on every side, and draws into it what lies there (transparent where nothing does), so the blur pulls
## that in at the edges; the same here is a `source` grown by `padding` on every side, the content drawn `padding`
## right and down in it, and the chain placed `padding` left and up. The filter globals live on the materials: one
## size at a time per BlurFilter (the chain sets them; Chain.resize after a resize).

const SHADER_PATH: String = "res://shaders/blur.gdshader"

## The materials of the passes, in the order they run (see `passes`).
var materials: Array[ShaderMaterial] = []
## The TS BlurFilter's padding (px), as PIXI's updatePadding computes it (repeatEdgePixels false).
var padding: float = 0.0
var _strength: float = 8.0
var _quality: int = 4
var _input_w: float = 1.0
var _input_h: float = 1.0


## PIXI's BlurFilter.defaultOptions: strength 8, quality 4 (the resolution is always 1 here, as the game asks).
func _init(p_strength: float = 8.0, p_quality: int = 4) -> void:
	_strength = p_strength
	_quality = p_quality
	_update()


## The strength of the blur in both directions (PIXI's strengthX = strengthY).
var strength: float:
	set(value):
		_strength = value
		_update()
	get:
		return _strength

## The number of passes in each direction.
var quality: int:
	set(value):
		_quality = value
		_update()
	get:
		return _quality


## The input of the passes is `w` x `h` pixels (each pass reads a texture of that size: PIXI's filter globals).
func set_input_size(w: float, h: float) -> void:
	_input_w = w
	_input_h = h
	for m: ShaderMaterial in materials:
		GlitchFilter.set_filter_globals(m, w, h)


## The passes' materials in the order BlurFilter.apply runs them, each with its direction and uStrength.
func passes() -> Array[ShaderMaterial]:
	return materials


## The strength of a direction's first pass (BlurFilterPass._calculateInitialStrength): with the halving scheme
## (s, s/2, s/4, ...) the passes' variances add up to the strength's.
func initial_strength() -> float:
	var sum_of_squares: float = 1.0
	var coefficient: float = 0.5
	for i: int in range(1, _quality):
		sum_of_squares += coefficient * coefficient
		coefficient *= 0.5
	return _strength / JsMath.sqrt(sum_of_squares)


## The materials again after a change of strength or quality: the passes of BlurFilter.apply (both directions when
## both strengths are non-zero, else the one PIXI picks) with BlurFilterPass._applyOptimized's strengths.
func _update() -> void:
	padding = absf(_strength) * 2.0
	var directions: Array[bool] = []
	var x_strength: float = absf(_strength)
	var y_strength: float = absf(_strength)
	# JS truthiness: 0 and NaN are false.
	if (x_strength != 0.0 and not is_nan(x_strength)) and (y_strength != 0.0 and not is_nan(y_strength)):
		directions = [true, false]
	elif y_strength != 0.0 and not is_nan(y_strength):
		directions = [false]
	else:
		directions = [true]
	var shader: Shader = load(SHADER_PATH)
	materials = []
	for horizontal: bool in directions:
		var u_strength: float = initial_strength()
		for i: int in maxi(1, _quality):
			var m: ShaderMaterial = ShaderMaterial.new()
			m.shader = shader
			m.set_shader_parameter("uHorizontal", horizontal)
			m.set_shader_parameter("uStrength", u_strength)
			GlitchFilter.set_filter_globals(m, _input_w, _input_h)
			materials.append(m)
			u_strength *= 0.5


## Destroys a BlurFilter and its two passes. PIXI 8's BlurFilter draws through a horizontal and a
## vertical BlurFilterPass, each a filter of its own, and its destroy() frees only itself.
## (Godot: the materials are RefCounted, freed with their last holder; dropping them here lets a chain that is still
## drawn keep its own references.)
static func destroy_blur(blur: BlurFilter) -> void:
	blur.materials = []


## The passes of a BlurFilter as nodes: what is put under `source` is drawn blurred at the chain's position.
class Chain:
	extends Node2D

	## The filter whose passes the chain draws.
	var blur: BlurFilter
	## What is to be blurred goes under it: a transparent SubViewport of the chain's size.
	var source: SubViewport = SubViewport.new()
	## The SubViewport of each pass but the last, innermost (the first pass) first.
	var _viewports: Array[SubViewport] = []
	## The node of each pass: a Sprite2D drawing the previous texture through the pass's material.
	var _sprites: Array[Sprite2D] = []

	func _init(p_blur: BlurFilter, width: int, height: int) -> void:
		blur = p_blur
		blur.set_input_size(float(width), float(height))
		_prepare(source, width, height)
		var mats: Array[ShaderMaterial] = blur.passes()
		var inner: SubViewport = source
		for k: int in mats.size():
			var sprite: Sprite2D = Sprite2D.new()
			sprite.centered = false
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
			sprite.material = mats[k]
			_sprites.append(sprite)
			if k < mats.size() - 1:
				# This pass draws into a SubViewport of its own, which holds the one before it: Godot renders a
				# SubViewport's inner SubViewports first, so the passes run in order within one frame.
				var vp: SubViewport = SubViewport.new()
				_prepare(vp, width, height)
				vp.add_child(inner)
				vp.add_child(sprite)
				_viewports.append(vp)
				inner = vp
			else:
				add_child(inner)
				add_child(sprite)

	func _ready() -> void:
		# A SubViewport's texture is ready once the SubViewport is in the tree.
		_sprites[0].texture = source.get_texture()
		for k: int in _viewports.size():
			_sprites[k + 1].texture = _viewports[k].get_texture()

	## A new size (the logical view's after a resize): every SubViewport and the passes' input.
	func resize(width: int, height: int) -> void:
		blur.set_input_size(float(width), float(height))
		source.size = Vector2i(width, height)
		for vp: SubViewport in _viewports:
			vp.size = Vector2i(width, height)

	static func _prepare(vp: SubViewport, width: int, height: int) -> void:
		vp.size = Vector2i(width, height)
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.gui_disable_input = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
