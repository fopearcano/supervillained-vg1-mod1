## Port of src/core/render/filters/textGlitchFilter.ts
class_name TextGlitchFilter
extends RefCounted
## Glitch for the title's lettering (SUPERVILLAINED CRUSADER): in a burst, horizontal slices
## jump sideways, the colors split and rows flicker; in between, a faint shiver. `burst` and `idle`
## are 0..1. The filter needs `padding` so the displaced slices are not clipped.
##
## Godot: the TS GLSL is godot/shaders/text_glitch.gdshader (loaded by path at run time), the PIXI Filter is
## `material` (freed with its last holder), the setters write the uniforms by their TS names, `set_input_size` the
## filter globals PIXI fills from its input texture. The material reads premultiplied colours, as PIXI's filter
## textures hold them (the lettering drawn into a transparent SubViewport or a CanvasGroup: the shader's header).
## PIXI's `padding: 14` grows the filter's area around the lettering; a material has no area of its own, so it is
## PADDING here: the margin around the lettering that phase 06 draws it with.

const SHADER_PATH: String = "res://shaders/text_glitch.gdshader"
## The TS filter's `padding` (px): room around the lettering for the displaced slices.
const PADDING: float = 14.0

var material: ShaderMaterial = ShaderMaterial.new()
## The TS UniformGroup's values.
var _u_time: float = 0.0
var _u_burst: float = 0.0
var _u_idle: float = 0.0


func _init() -> void:
	material.shader = load(SHADER_PATH)
	material.set_shader_parameter("uTime", 0.0)
	material.set_shader_parameter("uBurst", 0.0)
	material.set_shader_parameter("uIdle", 0.0)


## The input is `w` x `h` pixels (the lettering with PADDING around it); `texture_w` x `texture_h`: PIXI's pooled
## texture, when it is bigger (GlitchFilter.set_filter_globals).
func set_input_size(w: float, h: float, texture_w: float = 0.0, texture_h: float = 0.0) -> void:
	GlitchFilter.set_filter_globals(material, w, h, false, texture_w, texture_h)


var time: float:
	set(v):
		_u_time = v
		material.set_shader_parameter("uTime", v)
	get:
		return _u_time

var burst: float:
	set(v):
		_u_burst = v
		material.set_shader_parameter("uBurst", v)
	get:
		return _u_burst

var idle: float:
	set(v):
		_u_idle = v
		material.set_shader_parameter("uIdle", v)
	get:
		return _u_idle
