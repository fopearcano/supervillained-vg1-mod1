## Port of tests/visorSlit.test.ts
extends TestCase
## Every it() of tests/visorSlit.test.ts (VisorSlit.visor_slit, godot/src/systems/story/visor_slit.gd), and the same
## function over view heights, player positions, visors (NaN too) and shapes against the TS (fixture
## story_layout/visor_slit, scripts/godot/dump/story_layout.dump.ts): + - * /, floor, ceil, min and max make these
## numbers, so every one is exact (check_bits).

const SLIT := Config.STORY.VISOR_SLIT
const MAX: float = Config.STORY.VISOR.MAX

## Logical view heights: a 390x844 phone, the owner's tall 9:20 phone, a short landscape-ish one.
const HEIGHTS: Array[float] = [390.0, 470.0, 520.0, 300.0]

static func _shape() -> VisorSlit.SlitShape:
	return VisorSlit.SlitShape.new(SLIT.COVER, SLIT.FOCUS, SLIT.ABOVE, SLIT.BELOW)

static func slit(h: float, y: float, v: float) -> VisorSlit.Slit:
	return VisorSlit.visor_slit(h, y, v, MAX, _shape())

## The same double (any NaN for any NaN), as check_bits compares.
static func _same(a: float, b: float) -> bool:
	return (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b)

func _check_slit(s: VisorSlit.Slit, top: float, bottom: float, msg: String = "") -> void:
	check_bits(s.top, top, "top " + msg)
	check_bits(s.bottom, bottom, "bottom " + msg)

# describe('the visor slit')

func test_no_visor_no_bands() -> void:
	_check_slit(slit(470, 235, 0), 0, 470)
	_check_slit(slit(470, 235, -0.3), 0, 470)

func test_at_max_the_bands_cover_the_old_share_of_the_view_when_he_is_in_the_middle() -> void:
	for h: float in HEIGHTS:
		var s: VisorSlit.Slit = slit(h, h / 2 + SLIT.FOCUS, MAX)
		var covered: float = s.top + (h - s.bottom)
		# The old bands: h/2 x visor from the top and 0.82 of that from the bottom.
		check(absf(covered - h * MAX * SLIT.COVER) <= 2, "h %s: covered %s" % [h, covered])
		# Centred on his head.
		check(absf(s.top - (h - s.bottom)) <= 2, "h %s: centred" % h)

func test_the_bands_close_in_toward_him_as_the_visor_rises() -> void:
	for h: float in HEIGHTS:
		for y: float in [40.0, h * 0.3, h / 2, h * 0.75, h - 10]:
			var prev: VisorSlit.Slit = slit(h, y, 0)
			var v: float = 0.05
			while v <= MAX + 1e-9:
				var s: VisorSlit.Slit = slit(h, y, v)
				check(s.top >= prev.top, "h %s y %s v %s: top" % [h, y, v])
				check(s.bottom <= prev.bottom, "h %s y %s v %s: bottom" % [h, y, v])
				prev = s
				v += 0.05

func test_never_covers_him_the_dog_and_his_head_gear_stay_in_view_wherever_he_is_on_any_phone() -> void:
	var heights: Array[float] = HEIGHTS.duplicate()
	heights.append_array([844.0, 915.0])
	for h: float in heights:
		var y: float = SLIT.ABOVE
		while y <= h - SLIT.BELOW:
			for v: float in [0.2, 0.5, MAX, 1.5]:
				var s: VisorSlit.Slit = slit(h, y, v)
				check(s.top <= y - SLIT.ABOVE, "h %s y %s v %s" % [h, y, v])
				check(s.bottom >= y + SLIT.BELOW, "h %s y %s v %s" % [h, y, v])
			y += 7

func test_near_the_top_or_the_bottom_of_the_view_the_slit_moves_with_him() -> void:
	var h: float = 470
	var high: VisorSlit.Slit = slit(h, 70, MAX)
	check(high.top <= 70 - SLIT.ABOVE, "high top")
	check(high.bottom < h / 2, "high bottom")
	var low: VisorSlit.Slit = slit(h, h - 20, MAX)
	check(low.bottom >= h - 20 + SLIT.BELOW - 1, "low bottom")
	check(low.top > h / 2, "low top")

func test_stays_inside_the_view_when_he_is_off_it_and_the_visor_is_clamped_to_max() -> void:
	for y: float in [-80.0, 0.0, 500.0, 900.0]:
		var s: VisorSlit.Slit = slit(470, y, MAX)
		check(s.top >= 0, "y %s top" % y)
		check(s.bottom <= 470, "y %s bottom" % y)
		check(s.top <= s.bottom, "y %s order" % y)
	var at_max: VisorSlit.Slit = slit(470, 235, MAX)
	_check_slit(slit(470, 235, 3), at_max.top, at_max.bottom)

func test_writes_into_the_object_it_is_given() -> void:
	var out: VisorSlit.Slit = VisorSlit.Slit.new(-1, -1)
	check(is_same(VisorSlit.visor_slit(400, 200, MAX, MAX, _shape(), out), out), "the same object")
	check(out.top > 0, "written")

# --- Godot-only: the function over a grid, against the TS ------------------------------------------------------------

func test_visor_slit_over_heights_positions_visors_and_shapes_against_the_ts() -> void:
	var f: Dictionary = Fixtures.load("story_layout/visor_slit")
	var heights: Array = f["heights"]
	var ys: Array = f["ys"]
	var shapes: Array[VisorSlit.SlitShape] = []
	for s: Array in f["shapes"]:
		shapes.append(VisorSlit.SlitShape.new(s[0], s[1], s[2], s[3]))
	var count: int = 0
	var bad: Array[String] = []
	var out: VisorSlit.Slit = VisorSlit.Slit.new()
	for c: Array in f["cases"]:
		var h: float = heights[int(c[0])]
		var shape: VisorSlit.SlitShape = shapes[int(c[1])]
		var v: float = c[2]
		var want: Array = c[3]
		var list: Array = ys[int(c[0])]
		for k: int in list.size():
			var y: float = list[k]
			var s: VisorSlit.Slit = VisorSlit.visor_slit(h, y, v, MAX, shape, out)
			count += 1
			if not _same(s.top, want[2 * k]) or not _same(s.bottom, want[2 * k + 1]):
				bad.append("h %s y %s v %s shape %d: got %s %s, want %s %s" % [h, y, v, int(c[1]), s.top, s.bottom,
					want[2 * k], want[2 * k + 1]])
	check(count > 50000, "%d cases" % count)
	check(bad.is_empty(), "%d of %d differ: %s" % [bad.size(), count, ", ".join(bad.slice(0, 5))])
