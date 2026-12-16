extends TestCase
## Port of tests/transition.test.ts (ScreenTransition, godot/src/core/scene/transition.gd): each it() as a test_*
## method, with the same calls and times. The TS mocks the GlitchFilter (its shader needs WebGL); here the real one
## runs (a ShaderMaterial needs no GPU), on a plain Node2D standing for the stage (the transition only sets its
## material), freed at the end of each test. Not in the TS test: the material on the stage, the filter's uniforms over
## a run and the input size (test_godot_*).

# --- describe('the glitch transition between scenes') ---------------------------------------------------------------

func test_runs_the_callback_once_at_the_midpoint() -> void:
	var stage: Node2D = Node2D.new()
	var t: ScreenTransition = ScreenTransition.new(stage)
	var calls: Array = []
	t.play(func() -> void: calls.append("swap"), 0.4)
	check_eq(t.swapping, true)
	t.update(0.1)
	check_eq(calls, [])
	t.update(0.15)
	check_eq(calls, ["swap"])
	check_eq(t.swapping, false)
	t.update(0.3)
	check_eq(t.busy, false)
	check_eq(calls, ["swap"])
	stage.free()

func test_a_second_transition_before_the_midpoint_runs_the_first_callback_once_then_its_own() -> void:
	var stage: Node2D = Node2D.new()
	var t: ScreenTransition = ScreenTransition.new(stage)
	var calls: Array = []
	t.play(func() -> void: calls.append("first"), 0.4)
	t.play(func() -> void: calls.append("second"), 0.4)
	check_eq(calls, ["first"])
	t.update(0.25)
	check_eq(calls, ["first", "second"])
	stage.free()

func test_survives_a_pending_callback_that_starts_a_transition_itself_quit_to_title_tapped_twice() -> void:
	var stage: Node2D = Node2D.new()
	var t: ScreenTransition = ScreenTransition.new(stage)
	var calls: Array = []
	# Like Flow.toTitle: the callback ends with a transition of its own.
	var to_title: Callable = func() -> void:
		calls.append("title")
		t.play(Callable(), 0.7)
	t.play(to_title, 0.45)
	t.play(to_title, 0.45)
	check_eq(calls, ["title"])
	for k: int in 20:
		t.update(0.05)
	check_eq(calls, ["title", "title"])
	check_eq(t.busy, false)
	stage.free()

func test_runs_what_a_pending_callback_schedules_before_the_new_one_skip_scene_tapped_twice() -> void:
	var stage: Node2D = Node2D.new()
	var t: ScreenTransition = ScreenTransition.new(stage)
	var calls: Array = []
	var finish: Callable = func() -> void:
		calls.append("finish")
		t.play(func() -> void: calls.append("next card"), 0.5)
	t.play(finish, 0.5)
	t.play(func() -> void: calls.append("again"), 0.5)
	check_eq(calls, ["finish", "next card"])
	for k: int in 20:
		t.update(0.05)
	check_eq(calls, ["finish", "next card", "again"])
	stage.free()

# --- Godot: the stage's material, the uniforms, the input size ---------------------------------------------------------

## The glitch is the stage's material while running (the TS `stage.filters = [filter]`), none after (`[]`).
func test_godot_the_material_is_on_the_stage_only_while_running() -> void:
	var stage: TextureRect = TextureRect.new()
	var t: ScreenTransition = ScreenTransition.new(stage)
	check(stage.material == null, "no material before")
	t.play(Callable(), 0.4)
	check(stage.material == t.filter.material, "the glitch's material while running")
	check(stage.material is ShaderMaterial and (stage.material as ShaderMaterial).shader.resource_path == GlitchFilter.SHADER_PATH,
		"the glitch shader")
	for k: int in 8:
		t.update(0.05)
	# Eight steps of 0.05 make 0.39999999999999997 s (as in JS): not over yet.
	check(t.busy and stage.material != null, "still running after eight steps")
	t.update(0.05)
	check(not t.busy, "over after nine")
	check(stage.material == null, "no material after")
	stage.free()

## The uniforms at each step, as update computes them (peak = 1 - |2u - 1|), and the f64 values the setters keep.
func test_godot_the_uniforms_follow_the_peak() -> void:
	var stage: Node2D = Node2D.new()
	var t: ScreenTransition = ScreenTransition.new(stage)
	t.play(Callable(), 0.4, 0.5)
	var f: GlitchFilter = t.filter
	var elapsed: float = 0.0
	for k: int in 9:
		t.update(0.05)
		elapsed += 0.05
		var u: float = minf(1.0, elapsed / 0.4)
		var peak: float = 1.0 - absf(u * 2.0 - 1.0)
		check_bits(f.time, elapsed, "time at step %d" % k)
		check_bits(f.glitch, peak, "glitch at step %d" % k)
		check_bits(f.rgb, 1.0 + peak * 3.0, "rgb at step %d" % k)
		check_bits(f.scanlines, 0.6 * peak, "scanlines at step %d" % k)
		check_bits(f.flash, maxf(0.0, peak - 0.6) * 2.5 * 0.5, "flash at step %d" % k)
		check_eq(f.material.get_shader_parameter("uGlitch"), peak, "uGlitch at step %d" % k)
		check_eq(f.material.get_shader_parameter("uTime"), elapsed, "uTime at step %d" % k)
	check_eq(t.busy, false, "over at the ninth step (eight make 0.39999999999999997 s)")
	stage.free()

## The default duration (FX.TRANSITION_TIME) and flash (0.6).
func test_godot_the_defaults() -> void:
	var stage: Node2D = Node2D.new()
	var t: ScreenTransition = ScreenTransition.new(stage)
	t.play()
	check_eq(t.swapping, false, "no midpoint")
	check_eq(t.busy, true)
	t.update(Config.FX.TRANSITION_TIME / 2.0)
	check_bits(t.filter.glitch, 1.0, "the peak at half the default duration")
	check_bits(t.filter.flash, (1.0 - 0.6) * 2.5 * 0.6, "the default flash")
	t.update(Config.FX.TRANSITION_TIME / 2.0)
	check_eq(t.busy, false)
	stage.free()

## resize gives the filter its input (the TS stage.filterArea): the logical view's size in PIXI's filter globals
## (FilterSystem._updateFilterUniforms: inputSize = (w, h, 1 / w, 1 / h) in a Float32Array, the clamp computed from
## the stored inverses: (0.5 / w, 0.5 / h, w * (1 / w) - 0.5 / w, ...)).
func test_godot_resize_sets_the_input_size() -> void:
	var stage: Node2D = Node2D.new()
	var t: ScreenTransition = ScreenTransition.new(stage)
	t.resize(216.0, 400.0)
	var m: ShaderMaterial = t.filter.material
	var iw: float = JsMath.fround(1.0 / 216.0)
	var ih: float = JsMath.fround(1.0 / 400.0)
	check_eq(m.get_shader_parameter("uInputSize"), Vector4(216.0, 400.0, iw, ih))
	check_eq(m.get_shader_parameter("uInputClamp"), Vector4(0.5 * iw, 0.5 * ih, 216.0 * iw - 0.5 * iw, 400.0 * ih - 0.5 * ih))
	var clamp_v: Vector4 = m.get_shader_parameter("uInputClamp")
	check_abs(clamp_v.x * 216.0, 0.5, 1e-6, "the first texel's centre")
	check_abs(clamp_v.z * 216.0, 215.5, 1e-4, "the last texel's centre")
	check(m.get_shader_parameter("uOutputFrame") == null, "the glitch has no uOutputFrame")
	t.resize(430.0, 200.0)
	check_eq(m.get_shader_parameter("uInputSize"), Vector4(430.0, 200.0, JsMath.fround(1.0 / 430.0), JsMath.fround(1.0 / 200.0)),
		"sideways")
	stage.free()
