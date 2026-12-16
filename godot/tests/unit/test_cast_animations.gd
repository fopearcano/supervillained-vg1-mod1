extends TestCase
## Port of tests/castAnimations.test.ts (the manifest's Jack, Watson, Santina, Confusione, Gomona and Menomale entries,
## godot/src/core/assets/manifest.gd), over the delivered sheets copied into res://art/ (PngPixels: the TS's
## decodePng, visibleCell and lowestRow). Each it() is a test_* method; an `it.each` or a describe per key loops over
## its keys inside the method (the failure names the key).

## The Jack, Watson, Santina and Confusione animation deliveries, plain and armoured.
const CAST: Array[String] = ["jack", "watson", "santina", "confusione"]

func _keys() -> Array[String]:
	var out: Array[String] = []
	for k: String in CAST:
		out.append(k)
		out.append(k + "Knight")
	return out

## Where an action's frames are: its own sheet (tired) or its rows in the main sheet.
func _frames_of(key: String, action: String) -> Dictionary:
	var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
	var own: String = def.anim_sheets.get(action, "")
	var main: Array[String] = []
	for a: String in Manifest.ANIMS:
		if def.anim_sheets.get(a, "") == "":
			main.append(a)
	return {
		"image": PngPixels.visible(own if own != "" else def.sheet),
		"firstRow": 0 if own != "" else main.find(action) * Manifest.SHEET_DIRS.size(),
		"frames": def.anims[action].frames,
	}

func _anim_keys(def: Manifest.CharacterDef) -> Array[String]:
	var out: Array[String] = []
	for k: String in def.anims:
		out.append(k)
	return out

# describe('Jack, Watson, Santina and Confusione: twelve actions, plain and armoured')

func test_each_loads_its_own_delivered_sheets_in_the_native_frame_with_the_cast_table() -> void:
	var dirs: int = Manifest.SHEET_DIRS.size()
	var sbrimbrulon: Manifest.CharacterDef = Manifest.CHARACTERS["sbrimbrulon"]
	for key: String in _keys():
		var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
		check_eq(def.sheet, "sprites/%s.png" % key, key)
		check_eq(def.anim_sheets, {"tired": "sprites/%s-tired.png" % key}, key)
		check_eq(_anim_keys(def), Manifest.ANIMS, key)
		check_eq([def.frame_w, def.frame_h, def.anchor_x, def.anchor_y], [40, 40, 20.0, 36.0], key)
		# The deliveries' timing modules are Sbrimbrulòn's table, hold for hold.
		check_eq(_anim_keys(def), _anim_keys(sbrimbrulon), key)
		for anim: String in def.anims:
			var a: Manifest.AnimDef = def.anims[anim]
			var b: Manifest.AnimDef = sbrimbrulon.anims.get(anim)
			if b == null:
				continue
			check_eq([a.frames, a.loop, a.frame_durations_ms], [b.frames, b.loop, b.frame_durations_ms], "%s %s" % [key, anim])
			check_bits(a.fps, b.fps, "%s %s fps" % [key, anim])
		var main: Vector2i = PngPixels.decode(def.sheet).get_size()
		var tired: Vector2i = PngPixels.decode(def.anim_sheets["tired"]).get_size()
		check_eq(main, Vector2i(8 * 40, 11 * dirs * 40), key)
		check_eq(tired, Vector2i(2 * 40, dirs * 40), key)
		check_eq(PngPixels.png_format(def.sheet), [8, 6, 0] as Array[int], key)

func test_each_in_armour_is_a_sheet_of_its_own_not_a_copy_of_the_plain_one() -> void:
	for key: String in CAST:
		var armour: Image = PngPixels.decode("sprites/%sKnight.png" % key)
		var plain: Image = PngPixels.decode("sprites/%s.png" % key)
		check(armour.get_data() != plain.get_data(), key)

# describe(`${key}: the delivered pixels`), for each of the eight.

func test_every_frame_drawn_in_every_direction_inside_its_cell_nothing_past_the_last_frame() -> void:
	for key: String in _keys():
		for action: String in Manifest.ANIMS:
			var f_of: Dictionary = _frames_of(key, action)
			var image: Image = f_of["image"]
			var first_row: int = f_of["firstRow"]
			var frames: int = f_of["frames"]
			# The TS loops while f < w / 40 (a whole number for every delivered sheet).
			var columns: int = ceili(image.get_width() / 40.0)
			for d: int in Manifest.SHEET_DIRS.size():
				for f: int in columns:
					var c: Image = PngPixels.cell(image, first_row + d, f)
					var where: String = "%s %s %s frame %d" % [key, action, Manifest.SHEET_DIRS[d], f]
					if f >= frames:
						check_eq(PngPixels.lowest_row(c), -1, "%s: art past the last frame" % where)
						continue
					check(PngPixels.lowest_row(c) >= 0, "%s: empty" % where)
					check(PngPixels.clear_edges(c), "%s: art touches the cell's edge" % where)

func test_stands_on_the_ground_line_the_anchor_y_36_in_every_frame_of_both_idles_and_the_panting() -> void:
	for key: String in _keys():
		for action: String in ["idle", "sit", "tired"]:
			var f_of: Dictionary = _frames_of(key, action)
			for d: int in Manifest.SHEET_DIRS.size():
				for f: int in int(f_of["frames"]):
					var c: Image = PngPixels.cell(f_of["image"], int(f_of["firstRow"]) + d, f)
					check_eq(PngPixels.lowest_row(c), int(Manifest.CHARACTERS[key].anchor_y) - 1,
						"%s %s %s frame %d" % [key, action, Manifest.SHEET_DIRS[d], f])

func test_shows_eight_distinct_views_in_every_frame() -> void:
	for key: String in _keys():
		for action: String in Manifest.ANIMS:
			var f_of: Dictionary = _frames_of(key, action)
			for f: int in int(f_of["frames"]):
				var all: Dictionary[String, bool] = {}
				for d: int in Manifest.SHEET_DIRS.size():
					all[PngPixels.signature(PngPixels.cell(f_of["image"], int(f_of["firstRow"]) + d, f))] = true
				check_eq(all.size(), 8, "%s %s frame %d: a direction repeats another" % [key, action, f])

# Level 1.4's bullies: their own deliveries, with their own frame holds (timing modules).
# describe('Gomona and Menomale: twelve actions, their own timing')

func test_gomona_and_menomale_load_their_delivered_sheets_in_the_native_frame() -> void:
	var dirs: int = Manifest.SHEET_DIRS.size()
	for key: String in ["gomona", "menomale"]:
		var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
		check_eq(def.sheet, "sprites/%s.png" % key, key)
		check_eq(def.anim_sheets, {"tired": "sprites/%s-tired.png" % key}, key)
		check_eq(_anim_keys(def), Manifest.ANIMS, key)
		check_eq([def.frame_w, def.frame_h, def.anchor_x, def.anchor_y], [40, 40, 20.0, 36.0], key)
		check_eq(PngPixels.decode(def.sheet).get_size(), Vector2i(8 * 40, 11 * dirs * 40), key)
		check_eq(PngPixels.decode(def.anim_sheets["tired"]).get_size(), Vector2i(2 * 40, dirs * 40), key)
		# Pee, poop, bark, hurt and fetch are one-shots (the deliveries' notes).
		for a: String in ["pee", "poop", "bark", "hurt", "fetch"]:
			check_eq(def.anims[a].loop, false, "%s %s" % [key, a])
		for action: String in Manifest.ANIMS:
			var f_of: Dictionary = _frames_of(key, action)
			for d: int in dirs:
				for f: int in int(f_of["frames"]):
					check(PngPixels.lowest_row(PngPixels.cell(f_of["image"], int(f_of["firstRow"]) + d, f)) >= 0,
						"%s %s %s %d: empty" % [key, action, Manifest.SHEET_DIRS[d], f])
