## Port of src/core/render/filters/glitchFilter.ts
class_name GlitchFilter
extends RefCounted
## Retro glitch / CRT post effect: horizontal slices, RGB split, scanlines, sepia palette shift
## and a white flash. Only attached while needed (transitions, "under attack").
##
## Godot: the TS GLSL is godot/shaders/glitch.gdshader (a canvas_item shader, loaded by path at run time); the PIXI
## Filter is `material`, a ShaderMaterial put on the node to glitch (`node.material = filter.material` for the TS
## `container.filters = [filter]`, null to take it off) and freed with its last holder (RefCounted). The setters write
## the uniforms by their TS names. PIXI fills the filter globals (uInputSize, uInputClamp) from the filter's input
## texture: here `set_input_size` does, with the logical size of what the material draws (the TS filterArea).

const SHADER_PATH: String = "res://shaders/glitch.gdshader"

var material: ShaderMaterial = ShaderMaterial.new()
## The TS UniformGroup's values (PIXI keeps the numbers as given; the GPU reads them as 32-bit floats).
var _u_time: float = 0.0
var _u_glitch: float = 0.0
var _u_rgb: float = 0.0
var _u_sepia: float = 0.0
var _u_scanlines: float = 0.0
var _u_flash: float = 0.0


func _init() -> void:
	material.shader = load(SHADER_PATH)
	material.set_shader_parameter("uTime", 0.0)
	material.set_shader_parameter("uGlitch", 0.0)
	material.set_shader_parameter("uRgb", 0.0)
	material.set_shader_parameter("uSepia", 0.0)
	material.set_shader_parameter("uScanlines", 0.0)
	material.set_shader_parameter("uFlash", 0.0)


## The input is `w` x `h` logical pixels (the TS transition's filterArea: the logical view, whose pooled texture is the
## screen's size); `texture_w` x `texture_h`: see set_filter_globals.
func set_input_size(w: float, h: float, texture_w: float = 0.0, texture_h: float = 0.0) -> void:
	GlitchFilter.set_filter_globals(material, w, h, false, texture_w, texture_h)


## PIXI's filter globals (FilterSystem._updateFilterUniforms, at resolution 1) for a frame of `w` x `h` pixels at the
## top left of an input texture of `texture_w` x `texture_h` (0: the frame's size): uInputSize = (tw, th, 1/tw, 1/th),
## uInputClamp = the first and last texels' centres of the frame in UV, and with `output_frame` uOutputFrame =
## (0, 0, w, h) (the title glitch reads its size). PIXI keeps them in Float32Arrays and computes the clamp from the
## stored 1/tw and 1/th (JsMath.fround); Vector4 is 32-bit too. PIXI's pooled input texture is the frame's size when
## the frame is the screen (the transition) or a power of two each way; else it is the next power of two (or the
## screen's size if smaller), and the shaders read that size (the title glitch's sweep, its far sample): then the node
## drawing the material must show only the frame's part of a texture of that size (a Sprite2D's region over a
## SubViewport of the texture's size), so that UV keeps PIXI's texture coordinates. The other filters' drivers
## (text_glitch_filter.gd, title_glitch_filter.gd, blur.gd) call it as well.
static func set_filter_globals(mat: ShaderMaterial, w: float, h: float, output_frame: bool = false, texture_w: float = 0.0,
		texture_h: float = 0.0) -> void:
	var tw: float = texture_w if texture_w > 0.0 else w
	var th: float = texture_h if texture_h > 0.0 else h
	var iw: float = JsMath.fround(1.0 / tw)
	var ih: float = JsMath.fround(1.0 / th)
	mat.set_shader_parameter("uInputSize", Vector4(tw, th, iw, ih))
	mat.set_shader_parameter("uInputClamp", Vector4(0.5 * iw, 0.5 * ih, w * iw - 0.5 * iw, h * ih - 0.5 * ih))
	if output_frame:
		mat.set_shader_parameter("uOutputFrame", Vector4(0.0, 0.0, w, h))


var time: float:
	set(v):
		_u_time = v
		material.set_shader_parameter("uTime", v)
	get:
		return _u_time

var glitch: float:
	set(v):
		_u_glitch = v
		material.set_shader_parameter("uGlitch", v)
	get:
		return _u_glitch

var rgb: float:
	set(v):
		_u_rgb = v
		material.set_shader_parameter("uRgb", v)
	get:
		return _u_rgb

var sepia: float:
	set(v):
		_u_sepia = v
		material.set_shader_parameter("uSepia", v)
	get:
		return _u_sepia

var scanlines: float:
	set(v):
		_u_scanlines = v
		material.set_shader_parameter("uScanlines", v)
	get:
		return _u_scanlines

var flash: float:
	set(v):
		_u_flash = v
		material.set_shader_parameter("uFlash", v)
	get:
		return _u_flash


## True if any effect is non-zero (otherwise the filter can be detached).
var active: bool:
	get:
		return _u_glitch > 0.001 or _u_rgb > 0.5 or _u_sepia > 0.001 or _u_scanlines > 0.001 or _u_flash > 0.001
