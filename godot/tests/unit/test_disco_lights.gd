extends TestCase
## Port of tests/discoLights.test.ts (every it(), on godot/src/ui/effects/disco_lights.gd), plus the fixtures of area
## `disco` (scripts/godot/dump/disco.dump.ts, computed in the harness's Chromium with src/ui/effects/discoLights.ts):
## - `follow`, `beat_at`: followBeat and beatAt over grids (+ - * / only: exact);
## - `levels`: lightLevels over beat positions and tempos (the beat, its place in the bar and the colour exact; the
##   beam, wash and strobe through Math.exp: within the tolerance);
## - `beams`: beamAt over lamps, indexes, beat positions and views (Math.sin, Math.cos: within the tolerance);
## - `draw`: the seeded specks (exact), the Graphics' blend modes, and scripted DiscoLights runs (resizes, updates with
##   and without the music's position): the clock and the beat after every op (exact), the four Graphics' instructions
##   at the recorded ops (colours and rects exact; alphas and the beam's points within the tolerance).
## Vitest's toBeCloseTo(x, 6) is |got - x| < 5e-7.

const D := Config.TITLE.DISCO
const DT: float = 1.0 / 60.0

func _close6(got: float, want: float, msg: String) -> void:
	check(absf(got - want) < 5e-7, "%s: %s not close to %s" % [msg, got, want])

# --- the title disco lights follow the music ----------------------------------------------------------------------

func test_reads_the_title_track_s_position_as_beats_the_first_kick_is_beat_0() -> void:
	_close6(DiscoLights.beat_at(D.FIRST_BEAT), 0, "the first beat")
	_close6(DiscoLights.beat_at(D.FIRST_BEAT + 60 / D.BPM), 1, "one beat later")
	_close6(DiscoLights.beat_at(D.FIRST_BEAT + 30), (30 * D.BPM) / 60, "30 s later")

func test_keeps_the_tempo_by_itself_without_music_snaps_to_the_music_when_far_off_eases_in_when_close() -> void:
	_close6(DiscoLights.follow_beat(10, null, 1), 10 + D.BPM / 60, "no music: the tempo")
	# The track looped (or just started): straight to it.
	check_bits(DiscoLights.follow_beat(130, 0.2, 1.0 / 60), 0.2, "a loop snaps")
	# A small gap eases in over a few frames, without jumps.
	var beat: float = 5
	for k: int in range(1, 61):
		var before: float = beat
		beat = DiscoLights.follow_beat(beat, _music(k / 60.0), 1.0 / 60)
		check(beat - before > 0, "frame %d: forward" % k)
		check(beat - before < 0.1, "frame %d: no jump" % k)
	check(absf(beat - _music(1)) < 0.01, "caught up within a second")

func _music(t: float) -> float:
	return 5.1 + (t * D.BPM) / 60

# --- the flashes stay safe for photosensitive players -------------------------------------------------------------

## One minute at 60 frames a second, as the game draws them.
func _samples() -> Array[DiscoLights.LightLevels]:
	var out: Array[DiscoLights.LightLevels] = []
	for k: int in 60 * 60:
		out.append(DiscoLights.light_levels(((k * DT) * D.BPM) / 60))
	return out

func test_flash_at_most_3_times_in_any_second_the_wcag_general_flash_threshold() -> void:
	var onsets: Array[float] = []
	var was_on: bool = false
	var samples: Array[DiscoLights.LightLevels] = _samples()
	for k: int in samples.size():
		var lv: DiscoLights.LightLevels = samples[k]
		var on: bool = lv.wash > 0.04 or lv.strobe > 0.04
		if on and not was_on:
			onsets.append(k * DT)
		was_on = on
	check(onsets.size() > 100, "onsets: %d" % onsets.size())
	for i: int in range(0, onsets.size() - 3):
		check(onsets[i + 3] - onsets[i] > 1, "four flashes within a second from %s" % onsets[i])

func test_a_white_strobe_only_on_the_bar_s_first_beat_never_a_full_white_screen_a_coloured_wash_on_the_others() -> void:
	for lv: DiscoLights.LightLevels in _samples():
		check(lv.strobe <= D.STROBE_ALPHA, "strobe %s" % lv.strobe)
		check(lv.wash <= D.WASH_ALPHA, "wash %s" % lv.wash)
		if lv.strobe > 0:
			check_eq(lv.in_bar, 0.0, "a strobe on beat %s" % lv.beat)
		if lv.wash > 0:
			check(lv.in_bar != 0, "a wash on the downbeat %s" % lv.beat)
	check(D.STROBE_ALPHA <= 0.25, "STROBE_ALPHA")

func test_the_beams_kick_on_every_beat_and_settle_between_beats() -> void:
	var on_beat: DiscoLights.LightLevels = DiscoLights.light_levels(8)
	var between: DiscoLights.LightLevels = DiscoLights.light_levels(8.9)
	_close6(on_beat.beam, D.BEAM_ALPHA + D.BEAM_PULSE, "on the beat")
	check(between.beam < on_beat.beam, "settles")
	check(between.beam >= D.BEAM_ALPHA, "not below the rest")
	# A new colour every beat.
	check(DiscoLights.light_levels(9).color != DiscoLights.light_levels(8).color, "a new colour")

# --- the beams come in from lamps outside the screen --------------------------------------------------------------

## The title on a phone (216 wide) and a tall one, at many points of the sweep.
const VIEWS: Array = [[216.0, 400.0], [216.0, 480.0]]

func _beats() -> Array[float]:
	var out: Array[float] = []
	for k: int in 64:
		out.append(k * 0.37)
	return out

func test_there_is_a_single_beam_one_strobe_light_not_several() -> void:
	check_eq(D.BEAM_X.size(), 1)

func test_every_lamp_hangs_above_the_top_edge_well_out_of_sight() -> void:
	for view: Array in VIEWS:
		var w: float = view[0]
		var h: float = view[1]
		for i: int in D.BEAM_X.size():
			for b: float in _beats():
				check(DiscoLights.beam_at(D.BEAM_X[i], i, b, w, h).y0 <= -0.3 * h, "lamp %d at beat %s" % [i, b])

func test_each_beam_still_crosses_the_top_edge_where_it_always_did_already_wide_no_visible_point() -> void:
	for view: Array in VIEWS:
		var w: float = view[0]
		var h: float = view[1]
		for i: int in D.BEAM_X.size():
			var fx: float = D.BEAM_X[i]
			for b: float in _beats():
				var beam: DiscoLights.Beam = DiscoLights.beam_at(fx, i, b, w, h)
				# The centre line reaches y = 0 at fx of the width.
				var t: float = -beam.y0 / JsMath.sin(beam.angle)
				_close6(beam.x0 + JsMath.cos(beam.angle) * t, w * fx, "beat %s" % b)
				# The cone's two edges meet the top edge at least 8 px apart.
				var a1: float = beam.angle + D.BEAM_SPREAD
				var a0: float = beam.angle - D.BEAM_SPREAD
				var e1: float = beam.x0 + (JsMath.cos(a1) / JsMath.sin(a1)) * -beam.y0
				var e0: float = beam.x0 + (JsMath.cos(a0) / JsMath.sin(a0)) * -beam.y0
				check(absf(e1 - e0) > 8, "beat %s: %s px wide" % [b, absf(e1 - e0)])

# --- fixtures -----------------------------------------------------------------------------------------------------

func test_fixture_follow() -> void:
	var cases: Array = Fixtures.load("disco/follow")
	check(cases.size() > 500, "cases")
	for c: Array in cases:
		var got: float = DiscoLights.follow_beat(c[0], c[1], c[2]) if c[3] == null \
			else DiscoLights.follow_beat(c[0], c[1], c[2], c[3])
		check_bits(got, c[4], "followBeat(%s, %s, %s, %s)" % [c[0], c[1], c[2], c[3]])

func test_fixture_beat_at() -> void:
	var cases: Array = Fixtures.load("disco/beat_at")
	check(cases.size() > 40, "cases")
	for c: Array in cases:
		check_bits(DiscoLights.beat_at(c[0]), c[1], "beatAt(%s)" % c[0])

func test_fixture_levels() -> void:
	var cases: Array = Fixtures.load("disco/levels")
	check(cases.size() > 600, "cases")
	for c: Array in cases:
		var lv: DiscoLights.LightLevels = DiscoLights.light_levels(c[0]) if c[1] == null \
			else DiscoLights.light_levels(c[0], c[1])
		var what: String = "lightLevels(%s, %s)" % [c[0], c[1]]
		check_bits(lv.beat, c[2], what + " beat")
		check_bits(lv.in_bar, c[3], what + " inBar")
		check_near(lv.beam, c[4], what + " beam")
		check_near(lv.wash, c[5], what + " wash")
		check_near(lv.strobe, c[6], what + " strobe")
		check_bits(lv.color, c[7], what + " color")

func test_fixture_beams() -> void:
	var cases: Array = Fixtures.load("disco/beams")
	check(cases.size() > 900, "cases")
	for c: Array in cases:
		var beam: DiscoLights.Beam = DiscoLights.beam_at(c[0], int(c[1]), c[2], c[3], c[4])
		var what: String = "beamAt(%s, %s, %s, %s, %s)" % [c[0], c[1], c[2], c[3], c[4]]
		check_near(beam.x0, c[5], what + " x0")
		check_near(beam.y0, c[6], what + " y0")
		check_near(beam.angle, c[7], what + " angle")

func test_fixture_draw() -> void:
	var f: Dictionary = Fixtures.load("disco/draw")
	var probe: DiscoLights = DiscoLights.new()
	check(probe.root == probe, "its own root")
	# The seeded scatter.
	var dots: Array = f["dots"]
	check_eq(probe._dots.size(), dots.size(), "the specks")
	for k: int in mini(probe._dots.size(), dots.size()):
		var s: DiscoLights.Speck = probe._dots[k]
		var want: Array = dots[k]
		check_bits(s.x, want[0], "speck %d x" % k)
		check_bits(s.y, want[1], "speck %d y" % k)
		check_bits(s.size, want[2], "speck %d size" % k)
		check_bits(s.phase, want[3], "speck %d phase" % k)
	# The Graphics in the TS order, the veil normal ('inherit'), the others added.
	var gs: Array[SvGraphics] = [probe._veil, probe._beams, probe._specks, probe._flash]
	check_eq(probe.get_child_count(), 4, "four Graphics")
	var blend: Array = f["blend"]
	for k: int in gs.size():
		check(probe.get_child(k) == gs[k], "child %d" % k)
		var mat: CanvasItemMaterial = gs[k].material as CanvasItemMaterial
		if blend[k] == "add":
			check(mat != null and mat.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "Graphics %d adds" % k)
		else:
			check(gs[k].material == null, "Graphics %d blends normally (%s)" % [k, blend[k]])
	probe.free()
	var compared: int = 0
	for r: Dictionary in f["runs"]:
		var lights: DiscoLights = DiscoLights.new()
		var ops: Array = r["ops"]
		var states: Array = r["states"]
		check_eq(ops.size(), states.size(), str(r["name"]))
		for k: int in mini(ops.size(), states.size()):
			var op: Array = ops[k]
			if op[0] == "resize":
				lights.resize(op[1], op[2])
			else:
				lights.update(op[1], op[2])
			var want: Array = states[k]
			var at: String = "%s op %d %s" % [r["name"], k, str(op)]
			check_bits(lights._time, want[0], at + ": time")
			check_bits(lights._beat_pos, want[1], at + ": beat")
			if want[2] != null:
				var gfx: Dictionary = want[2]
				_check_gfx(lights._veil, gfx["veil"], at + ": veil")
				_check_gfx(lights._beams, gfx["beams"], at + ": beams")
				_check_gfx(lights._specks, gfx["specks"], at + ": specks")
				_check_gfx(lights._flash, gfx["flash"], at + ": flash")
				compared += 1
		lights.free()
	check(compared > 60, "Graphics compared: %d" % compared)

## An SvGraphics' instructions against PIXI's GraphicsContext as the fixture writes it: colours and rects exact, the
## alphas (Math.exp, Math.sin) and the polygons' points (Math.cos, Math.sin) within the tolerance.
func _check_gfx(g: SvGraphics, want: Array, what: String) -> void:
	check_eq(g.instructions.size(), want.size(), what + ": instructions")
	for k: int in mini(g.instructions.size(), want.size()):
		var ins: SvGraphics.Instruction = g.instructions[k]
		var w: Array = want[k]
		var wh: String = "%s: instruction %d" % [what, k]
		check_eq("stroke" if ins is SvGraphics.Stroke else "fill", w[0], wh)
		check_bits(ins.color, w[1], wh + " color")
		check_near(ins.alpha, w[2], wh + " alpha")
		var shapes: Array = w[4]
		check_eq(ins.shapes.size(), shapes.size(), wh + " shapes")
		for j: int in mini(ins.shapes.size(), shapes.size()):
			var s: SvGraphics.Shape = ins.shapes[j]
			var ws: Array = shapes[j]
			var sh: String = "%s shape %d" % [wh, j]
			match str(ws[0]):
				"rect":
					check(s is SvGraphics.RectShape, sh + ": a rect")
					if s is SvGraphics.RectShape:
						var rs: SvGraphics.RectShape = s
						var got: Array[float] = [rs.x, rs.y, rs.w, rs.h]
						for i: int in 4:
							check_bits(got[i], ws[i + 1], "%s [%d]" % [sh, i])
				"poly":
					check(s is SvGraphics.PolyShape, sh + ": a polygon")
					if s is SvGraphics.PolyShape:
						var ps: SvGraphics.PolyShape = s
						check_eq(ps.closed, ws[1], sh + ": closed")
						var pts: Array = ws[2]
						check_eq(ps.points.size(), pts.size(), sh + ": points")
						for i: int in mini(ps.points.size(), pts.size()):
							check_near(ps.points[i], pts[i], "%s point [%d]" % [sh, i])
				_:
					check(false, sh + ": unknown shape %s" % str(ws[0]))
