## Port of tests/resample.test.ts
extends TestCase
## Every it() of tests/resample.test.ts, then the resample fixtures (scripts/godot/dump/resample.dump.ts, computed in
## the harness's Chromium with src/core/util/resample.ts): areaDownscale and cropRGBA over images both sides build
## from the same integer formulas, each output compared exactly (its length, the FNV-1a hash of its bytes, the bytes
## themselves as hex where the fixture holds them), and the RangeErrors as logged errors carrying the TS messages.
##
## Reducing a painting by area (core/util/resample.ts): the flying bridge's dawn sky, 2172 x 724,
## drawn at 387 to 1119 px wide (ui/minigames/bridgeView.ts bridgeSky, core/assets/downscale.ts).

## A w x h RGBA image from a pixel function `px(x: int, y: int) -> Array` of [r, g, b, a] (the TS test's `image`;
## its Uint8ClampedArray.set stores through JsMath.u8_clamp).
static func image(w: int, h: int, px: Callable) -> PackedByteArray:
	var d: PackedByteArray = PackedByteArray()
	d.resize(w * h * 4)
	for y: int in range(h):
		for x: int in range(w):
			var c: Array = px.call(x, y)
			var o: int = (y * w + x) * 4
			for i: int in range(4):
				d[o + i] = JsMath.u8_clamp(float(c[i]))
	return d

## image(w, h, () => rgba): the same bytes, built by doubling (1.6 million pixel calls are slow in GDScript).
static func flat(w: int, h: int, rgba: Array) -> PackedByteArray:
	var d: PackedByteArray = PackedByteArray()
	for v: Variant in rgba:
		d.append(JsMath.u8_clamp(float(v)))
	var n: int = w * h * 4
	while d.size() < n:
		d.append_array(d)
	d.resize(n)
	return d

## The pixel (x, y) of a w-wide RGBA image, as [r, g, b, a].
static func at(d: PackedByteArray, w: int, x: int, y: int) -> Array:
	var o: int = (y * w + x) * 4
	return Array(d.slice(o, o + 4))

## The mean of channel `c` over the pixels.
static func mean(d: PackedByteArray, c: int) -> float:
	var s: float = 0.0
	for k: int in range(c, d.size(), 4):
		s += d[k]
	return s / (float(d.size()) / 4.0)

static func win(x: int, y: int, w: int, h: int) -> Resample.PixelWindow:
	return Resample.PixelWindow.new(x, y, w, h)

# --- describe('areaDownscale') --------------------------------------------------------------------------------------

func test_keeps_a_flat_colour_flat_at_the_skys_own_sizes() -> void:
	var t0: int = Time.get_ticks_msec()
	# 2172 x 724 to 807 x 269 (216 x 464 upright) and to 387 x 129 (320 x 198 sideways).
	var src: PackedByteArray = flat(2172, 724, [93, 120, 171, 255])
	for size: Array in [[807, 269], [387, 129]]:
		var dw: int = size[0]
		var dh: int = size[1]
		var out: PackedByteArray = Resample.area_downscale(src, 2172, 724, dw, dh)
		check_eq(out.size(), dw * dh * 4)
		var off: int = 0
		for k: int in range(0, out.size(), 4):
			if out[k] != 93 or out[k + 1] != 120 or out[k + 2] != 171 or out[k + 3] != 255:
				off += 1
		check_eq(off, 0, "%d x %d" % [dw, dh])
	print("     test_resample: the 2172 x 724 sky reduced twice in %d ms" % (Time.get_ticks_msec() - t0))

func test_averages_a_checker_of_0_and_255_halved_is_128_everywhere_a_non_integer_ratio_keeps_the_mean() -> void:
	var checker: PackedByteArray = image(8, 6, func(x: int, y: int) -> Array:
		return [255, 255, 255, 255] if (x + y) & 1 else [0, 0, 0, 255])
	var half: PackedByteArray = Resample.area_downscale(checker, 8, 6, 4, 3)
	check_eq(half.size(), 4 * 3 * 4)
	for k: int in range(0, half.size(), 4):
		check_eq(Array(half.slice(k, k + 4)), [128, 128, 128, 255], "pixel %d" % (k >> 2))
	# 17 x 5 to 7 x 3: every source pixel counts as much as any other.
	var ramp: PackedByteArray = image(17, 5, func(x: int, y: int) -> Array:
		return [(x * 13 + y * 41) % 256, (x * 7) % 256, (y * 50) % 256, 255])
	var small: PackedByteArray = Resample.area_downscale(ramp, 17, 5, 7, 3)
	for c: int in [0, 1, 2]:
		check(absf(mean(small, c) - mean(ramp, c)) < 0.5, "channel %d: mean %s vs %s" % [c, mean(small, c), mean(ramp, c)])

func test_a_window_gives_exactly_the_whole_results_pixels_there() -> void:
	var src: PackedByteArray = image(97, 31, func(x: int, y: int) -> Array:
		return [(x * 29 + y * 3) % 256, (x * y) % 256, (x + 5 * y) % 256, 255])
	var whole: PackedByteArray = Resample.area_downscale(src, 97, 31, 40, 13)
	var w: Resample.PixelWindow = win(11, 4, 17, 7)
	var part: PackedByteArray = Resample.area_downscale(src, 97, 31, 40, 13, w)
	check_eq(part.size(), w.w * w.h * 4)
	for y: int in range(w.h):
		for x: int in range(w.w):
			check_eq(at(part, w.w, x, y), at(whole, 40, w.x + x, w.y + y), "(%d, %d)" % [x, y])
	var got: Array = []
	expect_errors(1, func() -> void:
		got.append(Resample.area_downscale(src, 97, 31, 40, 13, win(30, 0, 11, 13))))
	check(got.size() == 1 and (got[0] as PackedByteArray).is_empty(), "a window outside gives no pixels")

func test_weighs_colour_by_alpha_a_transparent_pixel_lends_nothing_of_its_colour() -> void:
	var src: PackedByteArray = image(2, 1, func(x: int, _y: int) -> Array:
		return [255, 0, 0, 255] if x == 0 else [0, 255, 0, 0])
	check_eq(Array(Resample.area_downscale(src, 2, 1, 1, 1)), [255, 0, 0, 128])

func test_enlarging_repeats_pixels_nearest() -> void:
	var src: PackedByteArray = image(2, 2, func(x: int, y: int) -> Array:
		return [x * 200, y * 200, 50, 255])
	var big: PackedByteArray = Resample.area_downscale(src, 2, 2, 4, 4)
	for y: int in range(4):
		for x: int in range(4):
			check_eq(at(big, 4, x, y), [(x >> 1) * 200, (y >> 1) * 200, 50, 255], "(%d, %d)" % [x, y])

# --- describe('cropRGBA') -------------------------------------------------------------------------------------------

func test_cuts_a_window_out_as_its_own_image_row_by_row_the_tugs_plain_run_before_it_is_reduced() -> void:
	var src: PackedByteArray = image(9, 5, func(x: int, y: int) -> Array:
		return [x * 20, y * 40, x + y, 255])
	var w: Resample.PixelWindow = win(3, 1, 4, 3)
	var part: PackedByteArray = Resample.crop_rgba(src, 9, w)
	check_eq(part.size(), 4 * 3 * 4)
	for y: int in range(w.h):
		for x: int in range(w.w):
			check_eq(at(part, w.w, x, y), at(src, 9, w.x + x, w.y + y), "(%d, %d)" % [x, y])
	check_eq(Resample.crop_rgba(src, 9, win(0, 0, 9, 5)), src)
	var got: Array = []
	expect_errors(1, func() -> void:
		got.append(Resample.crop_rgba(src, 9, win(6, 0, 4, 1))))
	expect_errors(1, func() -> void:
		got.append(Resample.crop_rgba(src, 9, win(0, 3, 1, 3))))
	check(got.size() == 2 and (got[0] as PackedByteArray).is_empty() and (got[1] as PackedByteArray).is_empty(),
		"windows outside give no pixels")

# --- The fixtures (resample.dump.ts) --------------------------------------------------------------------------------

## FNV-1a (32 bits) over bytes: _lib.ts's `fnv1a`.
static func fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h

## The TS test's own images, by name (resample.dump.ts's NAMED).
static func named_px(img_name: String) -> Callable:
	match img_name:
		"flat":
			return func(_x: int, _y: int) -> Array: return [93, 120, 171, 255]
		"checker":
			return func(x: int, y: int) -> Array: return [255, 255, 255, 255] if (x + y) & 1 else [0, 0, 0, 255]
		"ramp":
			return func(x: int, y: int) -> Array: return [(x * 13 + y * 41) % 256, (x * 7) % 256, (y * 50) % 256, 255]
		"grid97":
			return func(x: int, y: int) -> Array: return [(x * 29 + y * 3) % 256, (x * y) % 256, (x + 5 * y) % 256, 255]
		"alpha2":
			return func(x: int, _y: int) -> Array: return [255, 0, 0, 255] if x == 0 else [0, 255, 0, 0]
		"nearest2":
			return func(x: int, y: int) -> Array: return [x * 200, y * 200, 50, 255]
		"crop9":
			return func(x: int, y: int) -> Array: return [x * 20, y * 40, x + y, 255]
	push_error("test_resample: no image named %s" % img_name)
	return Callable()

## A fixture's image `{ name, w, h, seed, alpha, extra }` (resample.dump.ts's `build` and `formula`).
static func build(img: Dictionary) -> PackedByteArray:
	var img_name: String = img["name"]
	var w: int = int(img["w"])
	var h: int = int(img["h"])
	var s: int = int(img["seed"])
	var alpha: int = int(img["alpha"])
	var extra: int = int(img["extra"])
	var d: PackedByteArray
	if img_name == "flat":
		d = flat(w, h, [93, 120, 171, 255])
	elif img_name != "formula":
		d = image(w, h, named_px(img_name))
	else:
		d = PackedByteArray()
		d.resize(w * h * 4)
		var o: int = 0
		for y: int in range(h):
			for x: int in range(w):
				var a: int = 255
				if alpha == 1:
					a = (x * 17 + y * 31 + s * 3) % 256
				elif alpha == 2:
					a = 0 if (x + 2 * y + s) % 5 == 0 else 255
				elif alpha == 3:
					a = 0 if ((x >> 3) + (y >> 2) + s) % 3 == 0 else 200
				elif alpha == 4:
					a = 0 if (x * 7 + y * 13 + s) % 9 < 6 else (x * 3 + y + s) % 256
				d[o] = (x * 29 + y * 3 + s) % 256
				d[o + 1] = (x * y + s * 7) % 256
				d[o + 2] = (x * 5 + y * 11 + s * 13) % 256
				d[o + 3] = a
				o += 4
	for k: int in range(extra):
		d.append((k * 7 + s) % 256)
	return d

## A fixture's window [x, y, w, h], or null (areaDownscale's default).
static func win_of(v: Variant) -> Resample.PixelWindow:
	if v == null:
		return null
	var a: Array = v
	return win(int(a[0]), int(a[1]), int(a[2]), int(a[3]))

## The case's operation on `src`.
static func run_case(c: Dictionary, src: PackedByteArray) -> PackedByteArray:
	var img: Dictionary = c["img"]
	if c["op"] == "crop":
		return Resample.crop_rgba(src, int(c["sw"]) if c.has("sw") else int(img["w"]), win_of(c["win"]))
	var sw: int = int(c["sw"]) if c.has("sw") else int(img["w"])
	var sh: int = int(c["sh"]) if c.has("sh") else int(img["h"])
	return Resample.area_downscale(src, sw, sh, int(c["dw"]), int(c["dh"]), win_of(c["win"]))

## The output equals the case's: length, hash, and the bytes where it holds them.
func check_output(out: PackedByteArray, c: Dictionary, at_case: String) -> void:
	check_eq(out.size(), int(c["len"]), "length, " + at_case)
	check_eq(fnv1a(out), int(c["hash"]), "hash, " + at_case)
	if c.has("hex"):
		check_eq(out.hex_encode(), str(c["hex"]), "bytes, " + at_case)

func _rows(fixture_name: String) -> Array:
	var rows: Variant = Fixtures.load("resample/" + fixture_name)
	check(rows is Array and (rows as Array).size() > 0, "fixture resample/%s" % fixture_name)
	return rows if rows is Array else []

func _cases(fixture_name: String) -> void:
	var images: Dictionary = {}
	var n: int = 0
	var t0: int = Time.get_ticks_msec()
	for c: Dictionary in _rows(fixture_name):
		var key: String = JSON.stringify(c["img"])
		if not images.has(key):
			images[key] = build(c["img"])
		var at_case: String = "%s %s" % [fixture_name, JSON.stringify(c)]
		check_output(run_case(c, images[key]), c, at_case.left(200))
		n += 1
	print("     test_resample: %s, %d cases in %d ms" % [fixture_name, n, Time.get_ticks_msec() - t0])

func test_fixture_test_inputs() -> void:
	_cases("test_inputs")

func test_fixture_area() -> void:
	_cases("area")

func test_fixture_sky() -> void:
	_cases("sky")

func test_fixture_crop() -> void:
	_cases("crop")

## The RangeErrors: an error logged with the TS message and no pixels; the edge cases beside them give their output.
func test_fixture_errors() -> void:
	var thrown: int = 0
	for c: Dictionary in _rows("errors"):
		var src: PackedByteArray = build(c["img"]).slice(0, int(c["srcLen"]))
		var at_case: String = "errors %s" % JSON.stringify(c)
		if c["message"] == null:
			check_output(run_case(c, src), c, at_case)
			continue
		thrown += 1
		var got: Array = []
		expect_errors(1, func() -> void:
			got.append(run_case(c, src))
			got.append(logged_errors[logged_errors.size() - 1] if logged_errors.size() > 0 else ""), at_case)
		check(got.size() == 2 and (got[0] as PackedByteArray).is_empty(), "no pixels, " + at_case)
		check(got.size() == 2 and str(got[1]).contains(str(c["message"])), "the TS message, %s: logged %s" % [at_case, got[1] if got.size() == 2 else ""])
	check(thrown > 20, "the errors fixture holds its RangeErrors")
