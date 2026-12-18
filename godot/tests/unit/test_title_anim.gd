extends TestCase
## Port of tests/titleAnim.test.ts (TitleAnim.TitlePlayer: godot/src/core/assets/title_anim.gd): each it() as a
## test_player_* method, the store's frames ImageTextures compared by identity (the TS's `toBe`). Then what the TS test
## leaves to the browser, against the TS in the harness's Chromium (scripts/godot/dump/title.dump.ts):
## - frames.json (scripts/art/title_frames.py, which explodes the title's animated WebP Godot cannot decode) was made with
##   the TS's numbers (the crop's probe width and alpha cut, TITLE.DOG_CROP_MARGIN, the largest title width);
## - `title/frames`: TitleAnim.title_frames(width) for the widths the dump decoded (92, 124, 24): count, done, frame
##   size (the crop box's shape) and every frame's duration, exactly;
## - `title/pixels`: the first frame at 124 (the size the port stores) and at 92 (drawn from it), and the logo of
##   TitleArt.title_texture (godot/src/core/assets/title_art.gd: no TS test of its own) at 168 and 100, against the TS's
##   getImageData bytes within a tolerance: Chromium's smoothed resampling is Skia's arithmetic, not reproduced bit for
##   bit (the port's is Godot's bilinear resize of premultiplied pixels). Measured when written (the bounds below keep
##   a margin over these): frame 0 at 124, no pixel of 20,708 on the other side of the alpha cut and the colour within
##   a mean of 0.09 levels (worst 12); at 92, drawn from the stored 248-wide frame where the TS samples the 908-wide
##   original (that detail is gone), 82 of 11,408 pixels flipped (0.7%, all on the outline) and a mean of 5.3 levels
##   (worst 91, the fur's fine texture); the logo at 168, 31 of 15,120 flipped and a mean of 3.8; at 100, 2 of 5,400
##   and 1.3. (Godot's other filters, Pillow's area filter and resample.gd's exact area mean all came out further from
##   Chromium than bilinear sampling: the logo at 168 by area means, 125 pixels flipped.)

## Kept pixels whose colour the TS and the port may give differently, at most, on average (levels of 255), and pixels
## on the other side of the alpha cut at most (a share of the image's pixels).
const BOUNDS: Dictionary = {
	"frame_0_124": [0.002, 1.0],
	"frame_0_92": [0.015, 8.0],
	"logo_168": [0.006, 6.0],
	"logo_100": [0.006, 6.0],
}


## tests/titleAnim.test.ts's `store(n, done)`: n frames (distinct textures), durations 0.08, 0.04, 0.05 in turn.
func _store(n: int, done: bool) -> TitleAnim.TitleFrames:
	var f: TitleAnim.TitleFrames = TitleAnim.TitleFrames.new()
	var cycle: Array[float] = [0.08, 0.04, 0.05]
	for i: int in range(n):
		f.frames.append(ImageTexture.new())
		f.durations.append(cycle[i % 3])
	f.count = 3
	f.done = done
	f.width = 10.0
	f.height = 10.0
	return f


## it('shows each frame for its own duration (GIF delays) and loops once decoded')
func test_player_shows_each_frame_for_its_own_duration_and_loops_once_decoded() -> void:
	var f: TitleAnim.TitleFrames = _store(3, true)
	var p: TitleAnim.TitlePlayer = TitleAnim.TitlePlayer.new(f)
	check(p.update(0.0) == f.frames[0], "update(0): frame 0")
	check(p.update(0.079) == f.frames[0], "update(0.079): frame 0")
	check(p.update(0.002) == f.frames[1], "update(0.002): frame 1")
	check(p.update(0.05) == f.frames[2], "update(0.05): frame 2")
	check(p.update(0.05) == f.frames[0], "update(0.05): frame 0 again")


## it('starts with the first decoded frame and never runs ahead of the decoder')
func test_player_starts_with_the_first_decoded_frame_and_never_runs_ahead_of_the_decoder() -> void:
	var f: TitleAnim.TitleFrames = _store(0, false)
	var p: TitleAnim.TitlePlayer = TitleAnim.TitlePlayer.new(f)
	check(p.update(0.1) == null, "nothing before the first frame")
	var all: TitleAnim.TitleFrames = _store(3, true)
	f.frames.append(all.frames[0])
	f.durations.append(0.08)
	# Only frame 0 decoded: it holds, however long it waits.
	check(p.update(1.0) == all.frames[0], "frame 0 holds")
	f.frames.append(all.frames[1])
	f.durations.append(0.04)
	check(p.update(0.0) == all.frames[1], "frame 1 once decoded")


## frames.json was made by title_frames.py with the TS's numbers: titleAnim.ts's PROBE_WIDTH and ALPHA_CUT, the config's
## TITLE.DOG_CROP_MARGIN, and twice the largest title width, round(DISPLAY.MAX_WIDTH * TITLE.DOG_WIDTH).
func test_frames_json_was_made_with_the_ts_numbers() -> void:
	var meta: Dictionary = JsData.load(TitleAnim.FRAMES_JSON)
	var key: Dictionary = meta["key"]
	check_eq(int(key["probeWidth"]), TitleAnim.PROBE_WIDTH, "probe width")
	check_eq(int(key["alphaCut"]), TitleAnim.ALPHA_CUT, "alpha cut")
	var margin: Array = key["cropMargin"]
	check_eq(margin.size(), 2, "crop margin")
	check_bits(margin[0], Config.TITLE.DOG_CROP_MARGIN[0], "TITLE.DOG_CROP_MARGIN[0]")
	check_bits(margin[1], Config.TITLE.DOG_CROP_MARGIN[1], "TITLE.DOG_CROP_MARGIN[1]")
	check_bits(key["dogWidth"], Config.TITLE.DOG_WIDTH, "TITLE.DOG_WIDTH")
	check_bits(float(key["maxViewWidth"]), Config.DISPLAY.MAX_WIDTH, "DISPLAY.MAX_WIDTH")
	var largest: float = JsMath.round(Config.DISPLAY.MAX_WIDTH * Config.TITLE.DOG_WIDTH)
	check_bits(float(meta["largestWidth"]), largest, "the largest title width")
	var box: Dictionary = meta["box"]
	check_bits(float(meta["width"]), largest * 2.0, "stored at twice the largest width")
	check_bits(float(meta["height"]), maxf(1.0, JsMath.round((float(box["h"]) * largest) / float(box["w"]))) * 2.0, "and its height")
	check_eq(int(meta["count"]), (meta["frames"] as Array).size(), "every frame listed")
	check_eq([int(meta["sourceWidth"]), int(meta["sourceHeight"])], [1024, 1536], "the WebP's frame size")


## title_frames(width) against the TS's titleFrames(width) once decoded: count, done, frame size, every duration.
func test_frames_and_durations_are_the_ts() -> void:
	var cases: Array = Fixtures.load("title/frames")
	check(cases.size() == 3, "three widths dumped")
	for c: Dictionary in cases:
		var width: float = c["width"]
		var f: TitleAnim.TitleFrames = TitleAnim.title_frames(width)
		var at: String = "width %s" % JsNumber.to_str(width)
		check_eq(f.count, int(c["count"]), at + ": count")
		check_eq(f.done, c["done"], at + ": done")
		check_eq(f.frames.size(), int(c["frames"]), at + ": frames")
		check_bits(f.width, c["frameWidth"], at + ": frame width")
		check_bits(f.height, c["frameHeight"], at + ": frame height")
		var durations: Array = c["durations"]
		check_eq(f.durations.size(), durations.size(), at + ": durations")
		for i: int in range(mini(f.durations.size(), durations.size())):
			check_bits(f.durations[i], durations[i], at + ": duration %d" % i)
		for i: int in range(f.frames.size()):
			var tex: Texture2D = f.frames[i]
			if tex.get_width() != int(f.width) or tex.get_height() != int(f.height):
				check(false, at + ": frame %d is %d x %d" % [i, tex.get_width(), tex.get_height()])
				break
		# The same width gives the same frames (the TS's cache).
		check(TitleAnim.title_frames(width) == f, at + ": cached")


## Every frame has crisp edges: alpha 0 or 255 only, and a transparent pixel is (0, 0, 0, 0), as the TS's canvas
## holds it (premultiplied) after putImageData.
func test_frames_have_crisp_alpha() -> void:
	var f: TitleAnim.TitleFrames = TitleAnim.title_frames(92.0)
	var soft: int = 0
	var tinted: int = 0
	for tex: Texture2D in f.frames:
		var data: PackedByteArray = tex.get_image().get_data()
		for k: int in range(3, data.size(), 4):
			if data[k] != 0 and data[k] != 255:
				soft += 1
			elif data[k] == 0 and (data[k - 3] != 0 or data[k - 2] != 0 or data[k - 1] != 0):
				tinted += 1
	check_eq(soft, 0, "pixels neither opaque nor transparent")
	check_eq(tinted, 0, "transparent pixels with a colour")


## The first frame's pixels near the TS's (BOUNDS).
func test_frame_pixels_are_near_the_ts() -> void:
	var px: Dictionary = Fixtures.load("title/pixels")
	_near(TitleAnim.title_frames(124.0).frames[0], px["frame_0_124"], "frame_0_124")
	_near(TitleAnim.title_frames(92.0).frames[0], px["frame_0_92"], "frame_0_92")


## The logo (TitleArt): loaded once, its natural size, scaled near the TS's (BOUNDS), cached per width.
func test_logo_is_near_the_ts() -> void:
	var px: Dictionary = Fixtures.load("title/pixels")
	var art: TitleArt = TitleArt.load_title_art()
	check(art != null, "the logo loads")
	if art == null:
		return
	check(TitleArt.load_title_art() == art, "loaded once")
	var natural: Dictionary = px["logo_natural"]
	check_eq([art.logo.get_width(), art.logo.get_height()], [int(natural["w"]), int(natural["h"])], "natural size")
	for width: int in [168, 100]:
		var tex: Texture2D = TitleArt.title_texture(art.logo, float(width))
		_near(tex, px["logo_%d" % width], "logo_%d" % width)
		check(TitleArt.title_texture(art.logo, float(width)) == tex, "logo at %d: cached" % width)


## `tex` against the TS's getImageData bytes `ts` ({w, h, rgba}): the same size, at most BOUNDS[label][0] of the pixels
## on the other side of the alpha cut, the colour of the pixels both keep within a mean of BOUNDS[label][1] levels, and
## the pixels both drop exactly the TS's bytes, (0, 0, 0, 0).
func _near(tex: Texture2D, ts: Dictionary, label: String) -> void:
	var w: int = int(ts["w"])
	var h: int = int(ts["h"])
	check_eq([tex.get_width(), tex.get_height()], [w, h], label + ": size")
	if tex.get_width() != w or tex.get_height() != h:
		return
	var want: PackedByteArray = Marshalls.base64_to_raw(ts["rgba"])
	var got: PackedByteArray = tex.get_image().get_data()
	var flipped: int = 0
	var kept: int = 0
	var sum: float = 0.0
	var worst: int = 0
	var clear_off: int = 0
	for k: int in range(0, want.size(), 4):
		var a: bool = got[k + 3] == 255
		var b: bool = want[k + 3] == 255
		if a != b:
			flipped += 1
		elif a:
			kept += 1
			for ch: int in range(3):
				var dv: int = absi(int(got[k + ch]) - int(want[k + ch]))
				sum += float(dv)
				worst = maxi(worst, dv)
		elif got.slice(k, k + 4) != want.slice(k, k + 4):
			clear_off += 1
	var mean: float = sum / float(maxi(1, kept * 3))
	var bounds: Array = BOUNDS[label]
	print("     %s: %d of %d pixels flipped, colour mean %s, worst %d, over %d kept" % [label, flipped, w * h,
		JsMath.to_fixed(mean, 3), worst, kept])
	check(float(flipped) <= float(bounds[0]) * float(w * h), "%s: %d pixels on the other side of the alpha cut" % [label, flipped])
	check(mean <= float(bounds[1]), "%s: colour off by %s on average" % [label, JsMath.to_fixed(mean, 3)])
	check_eq(clear_off, 0, label + ": transparent pixels not (0, 0, 0, 0)")
