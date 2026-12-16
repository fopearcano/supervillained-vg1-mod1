## Port of tests/landmarkArt.test.ts: the exit thresholds' delivered drawings (E4 of the level 3 design): each bank may
## list them in a `landmarks` supplement of its own (landmarks.png + frames `exit_<style>_<NE|NW>_<back|front>`); a
## listed piece replaces its drawing in code, an absent one keeps it, and the threshold stays scenery that blocks
## nothing. EnvironmentLandmarks (environment_landmarks.gd) and EnvironmentArt's landmarks (environment.gd).
##
## Each it() as a test_* method in its order, except: 'uses a listed frame and falls back to the drawing...' draws
## with LEVEL_1.palette in the TS (phase 04, with LEVEL_1); here its rule is checked with the Green Zone's baked palette
## (BakedPixels), the drawing in code being the baked one (Build.baked). 'keeps the threshold scenery: a delivered
## picture goes on the same prop...' (PropEntity, entities/prop.gd) came in phase 04; the TS's `new Texture()` is a
## one-pixel Tex, and the registry entry it replaces is put back after. The loader's cases serve their manifests from a
## scratch folder as tests/unit/test_environment.gd does (the TS fakes fetch and Image).
extends TestCase

var W: int = EnvironmentLandmarks.EXIT_LANDMARK_FRAME.w
var H: int = EnvironmentLandmarks.EXIT_LANDMARK_FRAME.h
var AX: int = EnvironmentLandmarks.EXIT_LANDMARK_FRAME.anchor_x
var AY: int = EnvironmentLandmarks.EXIT_LANDMARK_FRAME.anchor_y
const BANKS: Array[String] = ["environment-ink", "environment-ink-vibrant"]

## A delivered piece: a post at the frame's left, nothing over the passage.
func _delivered(color: String = "#8a6440", h: int = -1) -> EnvironmentLandmarks.DeliveredLandmark:
	var img: Image = Image.create_empty(W, H if h < 0 else h, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(4, 10, 6, 50), Color(color))
	return EnvironmentLandmarks.DeliveredLandmark.new(W, H, AX, AY, Textures.Region.whole(ImageTexture.create_from_image(img)))

func _same_region(a: Textures.Region, b: Textures.Region) -> bool:
	return a != null and b != null and a.texture == b.texture and [a.x, a.y, a.w, a.h] == [b.x, b.y, b.w, b.h]

## A bank's `landmarks` supplement (its manifest's), or null.
func _bank_landmarks(bank: String) -> Variant:
	var manifest: Variant = JsJson.parse(FileAccess.get_file_as_string("res://art/%s/manifest.json" % bank))
	return (manifest as Dictionary).get("landmarks") if manifest is Dictionary else null

## The two rules the drawn pieces keep (tests/unit/test_exit_landmark_art.gd): the feet's passage open.
func _passage_problems(back: Image, front: Image) -> Array[String]:
	var problems: Array[String] = []
	var opaque: int = 0
	var samples: int = 0
	for y: int in range(AY - 9, AY + 3):
		for x: int in range(AX - 4, AX + 5):
			samples += 1
			if (back != null and BakedPixels.alpha(back, x, y) > 0) or (front != null and BakedPixels.alpha(front, x, y) > 0):
				opaque += 1
	if opaque >= samples * 0.45:
		problems.append("the passage is %d of %d px opaque" % [opaque, samples])
	if front != null:
		var feet: int = 0
		for y: int in range(AY - 4, AY + 3):
			for x: int in range(AX - 3, AX + 4):
				if BakedPixels.alpha(front, x, y) > 0:
					feet += 1
		if feet != 0:
			problems.append("the front piece covers the feet (%d px)" % feet)
	return problems

# --- the exit thresholds drawn from delivered art -------------------------------------------------------------------

func test_names_one_frame_per_piece_the_art_briefs_keys() -> void:
	var names: Array[String] = EnvironmentLandmarks.EXIT_LANDMARK_FRAME_NAMES
	check_eq(names.size(), EnvironmentLandmarks.EXIT_LANDMARK_VARIANTS)
	var unique: Dictionary[String, bool] = {}
	for n: String in names:
		unique[n] = true
	check_eq(unique.size(), EnvironmentLandmarks.EXIT_LANDMARK_VARIANTS)
	check_eq(EnvironmentLandmarks.exit_landmark_frame_name(EnvironmentLandmarks.exit_landmark_variant("gangplank", "NE", "back")), "exit_gangplank_NE_back")
	check_eq(EnvironmentLandmarks.exit_landmark_frame_name(EnvironmentLandmarks.exit_landmark_variant("park", "NW", "front")), "exit_park_NW_front")
	var shape: RegEx = RegEx.create_from_string("^exit_[a-zA-Z]+_(NE|NW)_(back|front)\\z")
	for n: String in names:
		check(shape.search(n) != null, n)

func test_uses_a_listed_frame_and_falls_back_to_the_drawing_for_one_absent_or_out_of_shape() -> void:
	for pal: Dictionary in BakedPixels.green_zone_palettes():
		var v: int = EnvironmentLandmarks.exit_landmark_variant("gangplank", "NE", "back")
		var piece: EnvironmentLandmarks.DeliveredLandmark = _delivered()
		var listed: Dictionary[String, EnvironmentLandmarks.DeliveredLandmark] = {"exit_gangplank_NE_back": piece}
		check(is_same(EnvironmentLandmarks.exit_landmark_art(pal, v, listed), piece.image), "the listed frame")
		# Another piece's frame, none, or a frame of another size: the drawing in code (baked).
		var drawn: Textures.Region = Build.baked(Manifest.sprite_name("exitLandmark", v), pal)
		check(drawn != null, "baked")
		var other: Dictionary[String, EnvironmentLandmarks.DeliveredLandmark] = {"exit_gangplank_NE_front": piece}
		check(_same_region(EnvironmentLandmarks.exit_landmark_art(pal, v, other), drawn), "another piece's frame")
		var none: Dictionary[String, EnvironmentLandmarks.DeliveredLandmark] = {}
		check(_same_region(EnvironmentLandmarks.exit_landmark_art(pal, v, none), drawn), "none")
		var small_piece: EnvironmentLandmarks.DeliveredLandmark = _delivered("#8a6440", H - 1)
		small_piece.h = H - 1
		var small: Dictionary[String, EnvironmentLandmarks.DeliveredLandmark] = {"exit_gangplank_NE_back": small_piece}
		check(_same_region(EnvironmentLandmarks.exit_landmark_art(pal, v, small), drawn), "smaller")
		var shifted_piece: EnvironmentLandmarks.DeliveredLandmark = _delivered()
		shifted_piece.anchor_y = AY + 1
		var shifted: Dictionary[String, EnvironmentLandmarks.DeliveredLandmark] = {"exit_gangplank_NE_back": shifted_piece}
		check(_same_region(EnvironmentLandmarks.exit_landmark_art(pal, v, shifted), drawn), "shifted")

func test_reads_a_landmarks_supplement_leaving_out_a_frame_it_cannot_use() -> void:
	var frame: Dictionary = {"x": 0, "y": 0, "w": W, "h": H, "anchorX": AX, "anchorY": AY}
	var front: Dictionary = frame.duplicate()
	front["x"] = 74
	var short: Dictionary = frame.duplicate()
	short["h"] = 60
	var parsed: EnvironmentArt.ParsedLandmarks = EnvironmentArt.parse_landmarks({
		"image": "landmarks.png",
		"frames": {"exit_gangplank_NE_back": frame, "exit_gangplank_NE_front": front, "exit_nowhere_NE_back": frame, "exit_park_NW_back": short},
	})
	check_eq(parsed.image, "landmarks.png")
	check_eq(parsed.frames.map(func(p: Array) -> String: return p[0]), ["exit_gangplank_NE_back", "exit_gangplank_NE_front"])
	check_eq(parsed.problems.size(), 2)
	check(parsed.problems[0].contains("unknown landmark frame 'exit_nowhere_NE_back'"), parsed.problems[0])
	check(parsed.problems[1].contains("'exit_park_NW_back' is not 72 x 68"), parsed.problems[1])
	expect_errors(1, func() -> void:
		check(EnvironmentArt.parse_landmarks({"image": "../x.png", "frames": {}}) == null, "refused")
		check(str(logged_errors.back()).contains("invalid landmarks atlas"), str(logged_errors.back())))
	var negative: Dictionary = frame.duplicate()
	negative["x"] = -1
	var got: EnvironmentArt.ParsedLandmarks = EnvironmentArt.parse_landmarks({"image": "landmarks.png", "frames": {"exit_park_NW_back": negative}})
	check(got != null and got.frames.is_empty(), "not thrown, left out")
	check(got != null and got.problems[0].contains("bad x"), str(got.problems if got != null else []))

func test_keeps_the_threshold_scenery_a_delivered_picture_goes_on_the_same_prop_which_no_map_collides_with() -> void:
	# What the stage (story/engine/stage.gd) and the Green Zone's gate (entities/effects/exit_marker.gd)
	# build: a prop with no map prop, of the threshold's frame, whatever its picture.
	var v: int = EnvironmentLandmarks.exit_landmark_variant("park", "NW", "back")
	var picture: Textures.Tex = Textures.Tex.new(
		Textures.Region.whole(ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))), 0.0, 0.0)
	var name: String = Manifest.sprite_name("exitLandmark", v)
	var kept: Variant = Textures.textures.map.get(name)
	Textures.textures.set_tex(name, picture)
	var prop: PropEntity = PropEntity.new("exitLandmark", v, 3.5, 4.5, null, false)
	check(prop.sprite.texture == picture.texture, "the delivered picture")
	check(prop.map_prop == null, "no map prop")
	check_eq([prop.cull_box.x, prop.cull_box.y, prop.cull_box.w, prop.cull_box.h], [float(-AX), float(-AY), float(W), float(H)])
	prop.free()
	if kept == null:
		Textures.textures.map.erase(name)
	else:
		Textures.textures.set_tex(name, kept)

# --- the banks' landmarks supplements -----------------------------------------------------------------------------------

func test_list_the_same_pieces_in_both_banks_from_byte_identical_atlases() -> void:
	var lists: Array = BANKS.map(func(b: String) -> Variant: return _bank_landmarks(b))
	check_eq(lists[1], lists[0])
	if lists[0] != null:
		var image: String = lists[0]["image"]
		check(FileAccess.get_file_as_bytes("res://art/%s/%s" % [BANKS[1], lists[1]["image"]])
			== FileAccess.get_file_as_bytes("res://art/%s/%s" % [BANKS[0], image]), "byte-identical atlases")

func test_list_only_frames_the_game_uses_inside_their_atlas_keeping_the_passage_open() -> void:
	for bank: String in BANKS:
		var def: Variant = _bank_landmarks(bank)
		if def == null:
			continue
		var parsed: EnvironmentArt.ParsedLandmarks = EnvironmentArt.parse_landmarks(def)
		check(parsed != null and parsed.problems.is_empty(), "%s: %s" % [bank, str(parsed.problems if parsed != null else [])])
		if parsed == null:
			continue
		var sheet: Image = PngPixels.decode("%s/%s" % [bank, parsed.image])
		var pixels: Dictionary[String, Image] = {}
		for pair: Array in parsed.frames:
			var f: EnvironmentArt.FrameDef = pair[1]
			check(f.x + f.w <= sheet.get_width() and f.y + f.h <= sheet.get_height(), "%s/%s inside %s" % [bank, pair[0], parsed.image])
			pixels[pair[0]] = sheet.get_region(Rect2i(f.x, f.y, f.w, f.h))
		for name: String in EnvironmentLandmarks.EXIT_LANDMARK_FRAME_NAMES:
			if not name.ends_with("_back"):
				continue
			var pair_name: String = name.trim_suffix("_back")
			var back: Image = pixels.get(name)
			var front: Image = pixels.get(pair_name + "_front")
			if back != null or front != null:
				check_eq(_passage_problems(back, front), [], "%s/%s" % [bank, pair_name])

# --- the landmarks supplement in the loader ---------------------------------------------------------------------------

const SCRATCH: String = "user://test-landmark-art/"
var _dirs: Dictionary[String, String] = {}

func _manifest(landmarks: Variant = null) -> Dictionary:
	var m: Dictionary = {
		"version": 1,
		"chapterThemes": {"1": {"greenzone": "opening"}},
		"themeFallbacks": {"greenzone": "opening"},
		"zones": {"opening": {"image": "opening.png", "frames": {"test_0": {"x": 0, "y": 0, "w": 2, "h": 2, "anchorX": 1, "anchorY": 1}}}},
	}
	if landmarks != null:
		m["landmarks"] = landmarks
	return m

## A bank that serves the manifest and pictures as white 160 x 80 squares: `pictures` (the TS's browser decodes any;
## here only those written exist, so a picture the loader asks for and is not written would warn).
func _serve(data: Dictionary, pictures: Array[String]) -> void:
	# The real folders, kept from the first test on (one stopped before its _done() leaves the scratch ones in place).
	if _dirs.is_empty():
		_dirs = EnvironmentArt.BANK_DIRS.duplicate()
	EnvironmentArt.BANK_DIRS = {"current": SCRATCH + "current/", "new": SCRATCH + "new/"}
	EnvironmentArt.reset_for_tests()
	var dir: String = EnvironmentArt.BANK_DIRS["current"]
	DirAccess.make_dir_recursive_absolute(dir)
	var f: FileAccess = FileAccess.open(dir + "manifest.json", FileAccess.WRITE)
	f.store_string(JsJson.stringify(data))
	f.close()
	for name: String in pictures:
		var img: Image = Image.create_empty(160, 80, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 1))
		img.save_png(dir + name)

func _done() -> void:
	EnvironmentArt.BANK_DIRS = _dirs
	EnvironmentArt.reset_for_tests()
	var dir: String = SCRATCH + "current/"
	for f: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + f)
	DirAccess.remove_absolute(dir)
	DirAccess.remove_absolute(SCRATCH)

func _warnings() -> Array:
	return EnvironmentArt.environment_diagnostics()["warnings"]

func test_asks_for_the_landmarks_atlas_only_when_the_manifest_lists_it() -> void:
	# Only opening.png exists: a request for landmarks.png would warn.
	_serve(_manifest(), ["opening.png"])
	EnvironmentArt.preload_environment_art()
	check_eq(EnvironmentArt.environment_diagnostics()["loadedZones"], ["opening"])
	check_eq(EnvironmentArt.environment_landmarks().size(), 0)
	check_eq(_warnings(), [])
	_done()

func test_decodes_the_listed_pieces_and_warns_about_a_frame_out_of_the_contract() -> void:
	var good: Dictionary = {"x": 0, "y": 0, "w": W, "h": H, "anchorX": AX, "anchorY": AY}
	var narrow: Dictionary = good.duplicate()
	narrow["w"] = 70
	_serve(_manifest({"image": "landmarks.png", "frames": {"exit_gangplank_NE_back": good, "exit_gangplank_NE_front": narrow}}),
		["opening.png", "landmarks.png"])
	EnvironmentArt.preload_environment_art()
	var landmarks: Dictionary[String, EnvironmentLandmarks.DeliveredLandmark] = EnvironmentArt.environment_landmarks()
	check_eq(landmarks.keys(), ["exit_gangplank_NE_back"])
	if landmarks.has("exit_gangplank_NE_back"):
		check_eq(landmarks["exit_gangplank_NE_back"].image.w, W)
		check_eq(landmarks["exit_gangplank_NE_back"].image.texture.get_width(), 160)
	check(_warnings().any(func(w: String) -> bool: return w.contains("'exit_gangplank_NE_front' is not 72 x 68")), str(_warnings()))
	_done()

func test_draws_every_threshold_in_code_when_the_landmarks_supplement_is_broken() -> void:
	_serve(_manifest({"image": "landmarks.gif", "frames": {}}), ["opening.png"])
	EnvironmentArt.preload_environment_art()
	check_eq(EnvironmentArt.environment_landmarks().size(), 0)
	check(_warnings().any(func(w: String) -> bool: return w.contains("invalid landmarks atlas")), str(_warnings()))
	check_eq(EnvironmentArt.environment_diagnostics()["loadedZones"], ["opening"])
	_done()
