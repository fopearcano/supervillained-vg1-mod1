extends TestCase
## The shaders of godot/shaders/ and their drivers (godot/src/core/render/filters/), Godot only: the TS filters have no
## test of their own (their GLSL needs WebGL). Headless Godot runs a dummy renderer, which still compiles each shader
## with Godot's shader compiler (a broken shader logs "SHADER ERROR", which fails the test that loads it) and lists its
## uniforms; the pixels are compared under Xvfb (godot/tools/filter_cards.gd and scripts/godot/filter_cards.mjs: the
## sheets in docs/screens-godot/compare/filter-*.png).
## - Each .gdshader loads as a canvas_item shader with blend_premul_alpha (the TS maths are premultiplied), and its
##   uniforms are exactly the TS fragment shader's (read from the TS source; its uTexture is Godot's TEXTURE), with
##   uHorizontal for the blur (PIXI generates one program per direction);
## - each driver's setters reach its material's parameters, and its filter globals are PIXI's;
## - the blur's passes and strengths are PIXI 8's BlurFilter (kernel 5, its GAUSSIAN_VALUES read from node_modules).

const ROOT_TS: String = "../src/core/render/filters/"

## The uniforms the TS fragment shader of `ts_file` declares (in `const fragment = \`...\``), uTexture apart.
func _ts_uniforms(ts_file: String) -> Array[String]:
	var path: String = ProjectSettings.globalize_path("res://").path_join(ROOT_TS + ts_file)
	var text: String = FileAccess.get_file_as_string(path)
	check(text != "", "read %s" % path)
	var start: int = text.find("const fragment = `")
	var body: String = text.substr(start, text.find("`;", start) - start)
	var out: Array[String] = []
	var re: RegEx = RegEx.create_from_string("(?m)^uniform\\s+(?:highp\\s+|mediump\\s+|lowp\\s+)?\\w+\\s+(\\w+)\\s*;")
	for m: RegExMatch in re.search_all(body):
		if m.get_string(1) != "uTexture":
			out.append(m.get_string(1))
	out.sort()
	return out

func _godot_uniforms(shader: Shader) -> Array[String]:
	var out: Array[String] = []
	for u: Dictionary in shader.get_shader_uniform_list():
		out.append(String(u["name"]))
	out.sort()
	return out

func _shader(path: String) -> Shader:
	var s: Shader = load(path)
	check(s != null, "%s loads" % path)
	if s == null:
		return null
	check_eq(s.get_mode(), Shader.MODE_CANVAS_ITEM, "%s is a canvas_item shader" % path)
	check(s.code.contains("render_mode blend_premul_alpha;"), "%s blends premultiplied (the TS maths are)" % path)
	check(s.code.contains("fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453)") or path.ends_with("blur.gdshader"),
		"%s keeps the TS noise" % path)
	return s

func test_the_glitch_shader_has_the_ts_uniforms() -> void:
	var s: Shader = _shader(GlitchFilter.SHADER_PATH)
	var want: Array[String] = _ts_uniforms("glitchFilter.ts")
	check_eq(want, ["uFlash", "uGlitch", "uInputClamp", "uInputSize", "uRgb", "uScanlines", "uSepia", "uTime"] as Array[String],
		"the TS fragment's uniforms (read from the TS)")
	check_eq(_godot_uniforms(s), want)

func test_the_text_glitch_shader_has_the_ts_uniforms() -> void:
	var s: Shader = _shader(TextGlitchFilter.SHADER_PATH)
	var want: Array[String] = _ts_uniforms("textGlitchFilter.ts")
	check_eq(want, ["uBurst", "uIdle", "uInputClamp", "uInputSize", "uTime"] as Array[String], "the TS fragment's uniforms")
	check_eq(_godot_uniforms(s), want)

func test_the_title_glitch_shader_has_the_ts_uniforms() -> void:
	var s: Shader = _shader(TitleGlitchFilter.SHADER_PATH)
	var want: Array[String] = _ts_uniforms("titleGlitchFilter.ts")
	check_eq(want, ["uBurst", "uFilmA", "uFilmB", "uIdle", "uInputClamp", "uInputSize", "uOutputFrame", "uTime"] as Array[String],
		"the TS fragment's uniforms")
	check_eq(_godot_uniforms(s), want)

## PIXI's blur pass: uStrength (its own uniform), uInputSize (read by its vertex shader) and uInputClamp (its
## fragment's), plus uHorizontal for the program PIXI generates per direction; the kernel is PIXI's GAUSSIAN_VALUES[5].
func test_the_blur_shader_has_pixi_s_uniforms_and_kernel() -> void:
	var s: Shader = _shader(BlurFilter.SHADER_PATH)
	check_eq(_godot_uniforms(s), ["uHorizontal", "uInputClamp", "uInputSize", "uStrength"] as Array[String])
	var pixi: String = FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join(
		"../node_modules/pixi.js/lib/filters/defaults/blur/const.mjs"))
	check(pixi.contains("5: [0.153388, 0.221461, 0.250301]"), "PIXI's kernel of size 5 (node_modules/pixi.js, run npm install)")
	var weights: Array[String] = []
	var re: RegEx = RegEx.create_from_string("\\* (0\\.\\d+)")
	for m: RegExMatch in re.search_all(s.code):
		weights.append(m.get_string(1))
	check_eq(weights, ["0.153388", "0.221461", "0.250301", "0.221461", "0.153388"] as Array[String],
		"five samples, edge to centre to edge")

func test_the_glitch_filter_writes_its_uniforms() -> void:
	var f: GlitchFilter = GlitchFilter.new()
	var m: ShaderMaterial = f.material
	check(m.shader == load(GlitchFilter.SHADER_PATH), "the shader, loaded by path")
	for name_u: String in ["uTime", "uGlitch", "uRgb", "uSepia", "uScanlines", "uFlash"]:
		check_eq(m.get_shader_parameter(name_u), 0.0, "%s starts at 0 (the TS UniformGroup)" % name_u)
	check(not f.active, "nothing to show at first")
	f.time = 1.25
	f.glitch = 0.5
	f.rgb = 2.0
	f.sepia = 0.25
	f.scanlines = 0.75
	f.flash = 0.125
	check_eq([m.get_shader_parameter("uTime"), m.get_shader_parameter("uGlitch"), m.get_shader_parameter("uRgb"),
		m.get_shader_parameter("uSepia"), m.get_shader_parameter("uScanlines"), m.get_shader_parameter("uFlash")],
		[1.25, 0.5, 2.0, 0.25, 0.75, 0.125])
	check(f.active, "active")

## `active`: any effect above its threshold (uRgb above 0.5, the others above 0.001), compared as the numbers set.
func test_the_glitch_filter_is_active_when_any_effect_shows() -> void:
	var f: GlitchFilter = GlitchFilter.new()
	f.rgb = 0.5
	check(not f.active, "rgb 0.5 is not above 0.5")
	f.rgb = 0.51
	check(f.active, "rgb above 0.5")
	f.rgb = 0.0
	for setter: String in ["glitch", "sepia", "scanlines", "flash"]:
		f.set(setter, 0.001)
		check(not f.active, "%s 0.001 is not above 0.001" % setter)
		f.set(setter, 0.0011)
		check(f.active, "%s above 0.001" % setter)
		f.set(setter, 0.0)

func test_the_text_glitch_filter_writes_its_uniforms() -> void:
	var f: TextGlitchFilter = TextGlitchFilter.new()
	var m: ShaderMaterial = f.material
	check_eq([m.get_shader_parameter("uTime"), m.get_shader_parameter("uBurst"), m.get_shader_parameter("uIdle")], [0.0, 0.0, 0.0])
	f.time = 2.5
	f.burst = 0.75
	f.idle = 1.0
	check_eq([m.get_shader_parameter("uTime"), m.get_shader_parameter("uBurst"), m.get_shader_parameter("uIdle")], [2.5, 0.75, 1.0])
	check_bits(TextGlitchFilter.PADDING, 14.0, "the TS filter's padding")
	f.set_input_size(180.0, 60.0)
	check_eq(m.get_shader_parameter("uInputSize"), Vector4(180.0, 60.0, JsMath.fround(1.0 / 180.0), JsMath.fround(1.0 / 60.0)))

func test_the_title_glitch_filter_writes_its_uniforms_and_film() -> void:
	var f: TitleGlitchFilter = TitleGlitchFilter.new()
	var m: ShaderMaterial = f.material
	check_eq(m.get_shader_parameter("uFilmA"), Vector4.ZERO, "the TS Float32Array(4)")
	f.time = 3.0
	f.burst = 0.5
	f.idle = 0.25
	check_eq([m.get_shader_parameter("uTime"), m.get_shader_parameter("uBurst"), m.get_shader_parameter("uIdle")], [3.0, 0.5, 0.25])
	# As the title sets it: TITLE.FILM (Config.TITLE.FILM, a class of constants).
	f.film = Config.TITLE.FILM
	check_eq(m.get_shader_parameter("uFilmA"), Vector4(Config.TITLE.FILM.GRAIN, Config.TITLE.FILM.FPS, Config.TITLE.FILM.FLICKER,
		Config.TITLE.FILM.SEPIA))
	check_eq(m.get_shader_parameter("uFilmB"), Vector4(Config.TITLE.FILM.VIGNETTE, Config.TITLE.FILM.SCRATCHES,
		Config.TITLE.FILM.DUST, Config.TITLE.FILM.WEAVE))
	check_eq((m.get_shader_parameter("uFilmA") as Vector4).y, 18.0, "the film's fps")
	# Or a Dictionary with the TS keys.
	f.film = {"GRAIN": 0.5, "FPS": 24.0, "FLICKER": 0.25, "SEPIA": 1.0, "VIGNETTE": 0.0, "SCRATCHES": 1.0, "DUST": 0.125, "WEAVE": 2.0}
	check_eq(m.get_shader_parameter("uFilmA"), Vector4(0.5, 24.0, 0.25, 1.0))
	check_eq(m.get_shader_parameter("uFilmB"), Vector4(0.0, 1.0, 0.125, 2.0))
	# Its input size gives uOutputFrame too (the frame's size: the scratches and the vignette read it).
	f.set_input_size(216.0, 400.0)
	check_eq(m.get_shader_parameter("uOutputFrame"), Vector4(0.0, 0.0, 216.0, 400.0))
	check_eq(m.get_shader_parameter("uInputSize"), Vector4(216.0, 400.0, JsMath.fround(1.0 / 216.0), JsMath.fround(1.0 / 400.0)))

## PIXI's pooled texture bigger than the frame (a padded frame: the next power of two each way): uInputSize is the
## texture's, the clamp stops at the frame's last texels, uOutputFrame is the frame.
func test_the_filter_globals_of_a_frame_inside_a_bigger_texture() -> void:
	var f: TitleGlitchFilter = TitleGlitchFilter.new()
	f.set_input_size(268.0, 140.0, 512.0, 256.0)
	var m: ShaderMaterial = f.material
	check_eq(m.get_shader_parameter("uInputSize"), Vector4(512.0, 256.0, 1.0 / 512.0, 1.0 / 256.0))
	check_eq(m.get_shader_parameter("uInputClamp"), Vector4(0.5 / 512.0, 0.5 / 256.0, 267.5 / 512.0, 139.5 / 256.0))
	check_eq(m.get_shader_parameter("uOutputFrame"), Vector4(0.0, 0.0, 268.0, 140.0))
	var g: GlitchFilter = GlitchFilter.new()
	g.set_input_size(100.0, 50.0, 128.0, 64.0)
	check_eq(g.material.get_shader_parameter("uInputSize"), Vector4(128.0, 64.0, 1.0 / 128.0, 1.0 / 64.0))
	check(g.material.get_shader_parameter("uOutputFrame") == null, "only the title glitch has uOutputFrame")

## The materials are each filter's own: two filters never share one (PIXI's filters have their own uniform groups).
func test_every_filter_has_its_own_material() -> void:
	var a: GlitchFilter = GlitchFilter.new()
	var b: GlitchFilter = GlitchFilter.new()
	check(a.material != b.material, "two materials")
	check(a.material.shader == b.material.shader, "one shader")
	a.time = 1.0
	check_eq(b.material.get_shader_parameter("uTime"), 0.0, "the other is untouched")

## PIXI 8's BlurFilter at the game's settings: horizontal passes then vertical ones, the first of each at
## strength / sqrt(1 + 1/4 + ...), each next at half (BlurFilterPass._applyOptimized); padding = strength * 2.
func test_the_blur_s_passes_are_pixi_s() -> void:
	var cases: Array = [
		# strength, quality, [[horizontal, uStrength], ...]
		[3.0, 2, [[true, 3.0 / JsMath.sqrt(1.25)], [true, 3.0 / JsMath.sqrt(1.25) * 0.5],
			[false, 3.0 / JsMath.sqrt(1.25)], [false, 3.0 / JsMath.sqrt(1.25) * 0.5]]],
		[6.0, 3, [[true, 6.0 / JsMath.sqrt(1.3125)], [true, 6.0 / JsMath.sqrt(1.3125) * 0.5], [true, 6.0 / JsMath.sqrt(1.3125) * 0.25],
			[false, 6.0 / JsMath.sqrt(1.3125)], [false, 6.0 / JsMath.sqrt(1.3125) * 0.5], [false, 6.0 / JsMath.sqrt(1.3125) * 0.25]]],
		[8.0, 1, [[true, 8.0], [false, 8.0]]],
		# Strength 0: PIXI runs the horizontal passes only (BlurFilter.apply's last branch).
		[0.0, 2, [[true, 0.0], [true, 0.0]]],
		# NaN is false in JS too (`xStrength && yStrength`): the same last branch.
		[NAN, 2, [[true, NAN], [true, NAN]]],
	]
	for c: Array in cases:
		var blur: BlurFilter = BlurFilter.new(c[0], c[1])
		var want: Array = c[2]
		check_eq(blur.passes().size(), want.size(), "passes at %s, %s" % [c[0], c[1]])
		for k: int in mini(want.size(), blur.passes().size()):
			var m: ShaderMaterial = blur.passes()[k]
			check_eq(m.get_shader_parameter("uHorizontal"), want[k][0], "pass %d's direction at %s, %s" % [k, c[0], c[1]])
			check_bits(m.get_shader_parameter("uStrength"), want[k][1], "pass %d's strength at %s, %s" % [k, c[0], c[1]])
		check_bits(blur.padding, c[0] * 2.0, "padding")
	# The defaults (BlurFilter.defaultOptions) and a change of strength or quality.
	var d: BlurFilter = BlurFilter.new()
	check_bits(d.strength, 8.0)
	check_eq(d.quality, 4)
	check_eq(d.passes().size(), 8)
	d.quality = 2
	check_eq(d.passes().size(), 4)
	d.strength = 3.0
	check_bits(d.passes()[0].get_shader_parameter("uStrength"), 3.0 / JsMath.sqrt(1.25))
	check_bits(d.padding, 6.0)

## The chain: the source and a SubViewport per pass but the last, nested so the first pass renders first; the last
## pass drawn by the chain itself; every pass node samples linearly; the input size on every pass.
func test_the_blur_chain_nests_its_passes() -> void:
	var blur: BlurFilter = BlurFilter.new(3.0, 2)
	var chain: BlurFilter.Chain = BlurFilter.Chain.new(blur, 64, 32)
	check_eq(chain.source.size, Vector2i(64, 32))
	check(chain.source.transparent_bg, "a transparent source (premultiplied texture)")
	var outer: SubViewport = null
	var last: Sprite2D = null
	for n: Node in chain.get_children():
		if n is SubViewport:
			outer = n
		elif n is Sprite2D:
			last = n
	check(outer != null and last != null, "a SubViewport and the last pass's Sprite2D under the chain")
	check(last.material == blur.passes()[3], "the chain draws the last pass")
	# Inward: pass 3's SubViewport holds pass 2's, which holds pass 1's, which holds the source.
	var vp: SubViewport = outer
	for k: int in [2, 1, 0]:
		var sprite: Sprite2D = null
		var inner: SubViewport = null
		for n: Node in vp.get_children():
			if n is Sprite2D:
				sprite = n
			elif n is SubViewport:
				inner = n
		check(sprite != null and sprite.material == blur.passes()[k], "pass %d draws in its SubViewport" % (k + 1))
		check(sprite != null and sprite.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR, "pass %d samples linearly" % (k + 1))
		check(inner != null, "pass %d's SubViewport holds its input's" % (k + 1))
		if inner == null:
			break
		vp = inner
	check(vp == chain.source, "the innermost is the source")
	for m: ShaderMaterial in blur.passes():
		check_eq(m.get_shader_parameter("uInputSize"), Vector4(64.0, 32.0, 1.0 / 64.0, 1.0 / 32.0))
	chain.resize(128, 64)
	check_eq(chain.source.size, Vector2i(128, 64))
	check_eq(outer.size, Vector2i(128, 64))
	check_eq(blur.passes()[0].get_shader_parameter("uInputSize"), Vector4(128.0, 64.0, 1.0 / 128.0, 1.0 / 64.0))
	chain.free()
