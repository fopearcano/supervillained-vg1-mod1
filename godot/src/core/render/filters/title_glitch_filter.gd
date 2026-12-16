## Port of src/core/render/filters/titleGlitchFilter.ts
class_name TitleGlitchFilter
extends RefCounted
## The title page's background: an old dirty film (grain, flicker, faded warm colors, vertical
## scratches, dust specks, a vignette, a weaving gate; see `film`) with an occasional glitch,
## mostly vertical (columns tearing up and down, a vertical RGB split, rolling, tall corrupted
## blocks, vertical bars and scanlines), with a few horizontal tears. `burst` (0..1) is the
## strong glitch, `idle` (0..1) the faint one in between.
##
## Godot: the TS GLSL is godot/shaders/title_glitch.gdshader (loaded by path at run time), the PIXI Filter is
## `material` (freed with its last holder), the setters write the uniforms by their TS names, `set_input_size` the
## filter globals PIXI fills from its input texture (uOutputFrame too: the shader reads the frame's size). The node
## the material is on samples linearly (texture_filter linear), as PIXI's filter textures do.

const SHADER_PATH: String = "res://shaders/title_glitch.gdshader"

var material: ShaderMaterial = ShaderMaterial.new()
## The TS UniformGroup's values (uFilmA and uFilmB are Float32Arrays there: Vector4 is 32-bit too).
var _u_time: float = 0.0
var _u_burst: float = 0.0
var _u_idle: float = 0.0
var _u_film_a: Vector4 = Vector4.ZERO
var _u_film_b: Vector4 = Vector4.ZERO


func _init() -> void:
	material.shader = load(SHADER_PATH)
	material.set_shader_parameter("uTime", 0.0)
	material.set_shader_parameter("uBurst", 0.0)
	material.set_shader_parameter("uIdle", 0.0)
	material.set_shader_parameter("uFilmA", _u_film_a)
	material.set_shader_parameter("uFilmB", _u_film_b)


## The input is `w` x `h` logical pixels (the title's backdrop); `texture_w` x `texture_h`: PIXI's pooled texture, when
## it is bigger (GlitchFilter.set_filter_globals: the backdrop's frame is the view grown by the blur's padding, so its
## texture is the next power of two, whose width the sweep reads).
func set_input_size(w: float, h: float, texture_w: float = 0.0, texture_h: float = 0.0) -> void:
	GlitchFilter.set_filter_globals(material, w, h, true, texture_w, texture_h)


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


## The old-film look (strengths 0..1, fps and weave in px): see TITLE.FILM. A Dictionary with the TS keys (GRAIN,
## FPS, FLICKER, SEPIA, VIGNETTE, SCRATCHES, DUST, WEAVE) or a class holding them as constants (Config.TITLE.FILM).
var film: Variant:
	set(f):
		var v: Dictionary = f if f is Dictionary else (f as GDScript).get_script_constant_map()
		_u_film_a = Vector4(v["GRAIN"], v["FPS"], v["FLICKER"], v["SEPIA"])
		_u_film_b = Vector4(v["VIGNETTE"], v["SCRATCHES"], v["DUST"], v["WEAVE"])
		material.set_shader_parameter("uFilmA", _u_film_a)
		material.set_shader_parameter("uFilmB", _u_film_b)
	get:
		return {
			"GRAIN": _u_film_a.x, "FPS": _u_film_a.y, "FLICKER": _u_film_a.z, "SEPIA": _u_film_a.w,
			"VIGNETTE": _u_film_b.x, "SCRATCHES": _u_film_b.y, "DUST": _u_film_b.z, "WEAVE": _u_film_b.w,
		}
