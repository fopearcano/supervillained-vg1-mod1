extends TestCase
## Port of tests/bagnaskizAnimations.test.ts (Bagnaskiz's entries of godot/src/core/assets/manifest.gd, and
## AnimationTiming), over the delivered sheets copied into res://art/ (PngPixels: the TS's decodePng, which checks a
## non-interlaced 8-bit RGBA PNG, and visibleCell, alpha at least 128). Each it() is a test_* method; the describe per
## key and its it.each over the actions loop inside one method (the failure names the key and the action).

const KEYS: Array[String] = ["bagnaskiz", "bagnaskizEmperor"]

func _anim_keys(def: Manifest.CharacterDef) -> Array[String]:
	var out: Array[String] = []
	for k: String in def.anims:
		out.append(k)
	return out

# describe('Bagnaskiz normal and Byzantine armoured integration')

func test_uses_the_full_colour_8_directions_sheets_the_emperor_wears_the_armour_the_marshal_his_own() -> void:
	check_eq(Manifest.CHARACTERS["bagnaskiz"].sheet, "sprites/bagnaskiz.png")
	check_eq(Manifest.CHARACTERS["bagnaskizEmperor"].sheet, "sprites/bagnaskizArmoured.png")
	check_eq(Manifest.CHARACTERS["bagnaskizMarshal"].sheet, "sprites/pixel-cast/bagnaskizMarshal.png")
	for key: String in KEYS:
		var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
		var expected: Array[String] = Manifest.ANIMS.duplicate()
		if key != "bagnaskiz":
			expected.append_array(Manifest.COMBAT_ANIMS)
		check_eq(_anim_keys(def), expected, key)
		check_eq([def.frame_w, def.frame_h, def.anchor_x, def.anchor_y], [40, 40, 20.0, 36.0], key)

func test_keeps_his_yellow_eyes_a_32_colour_copy_of_the_sheet_lost_them() -> void:
	var path: String = Manifest.CHARACTERS["bagnaskiz"].sheet
	check_eq(PngPixels.png_format(path), [8, 6, 0] as Array[int])
	var rgba: PackedByteArray = PngPixels.decode(path).get_data()
	var yellow: int = 0
	var k: int = 0
	while k < rgba.size():
		if rgba[k + 3] >= 128 and rgba[k] > 200 and rgba[k + 1] > 170 and rgba[k + 2] < 90:
			yellow += 1
		k += 4
	check(yellow > 500, "yellow pixels: %d" % yellow)

func test_keeps_the_arcade_hurt_clip_looping_throughout_the_green_zone_stun() -> void:
	var hurt: Manifest.AnimDef = Manifest.CHARACTERS["bagnaskiz"].anims["hurt"]
	check_eq(hurt.loop, true)
	check_eq(AnimationTiming.animation_frame(hurt, AnimationTiming.animation_duration(hurt) + 0.05), 0)

# describe(`${key} actual eight-direction sprite pixels`), for both keys:
# it.each(ANIMS)('%s has eight distinct visible views in every active frame').

func test_each_has_eight_distinct_visible_views_in_every_active_frame() -> void:
	for key: String in KEYS:
		var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
		var own: Dictionary[String, String] = def.anim_sheets
		var main: Array[String] = []
		for action: String in def.anims:
			if own.get(action, "") == "":
				main.append(action)
		for action: String in Manifest.ANIMS:
			var path: String = own.get(action, "")
			var image: Image = PngPixels.visible(path if path != "" else def.sheet)
			check_eq(PngPixels.png_format(path if path != "" else def.sheet), [8, 6, 0] as Array[int], key)
			var first_row: int = 0 if path != "" else main.find(action) * Manifest.SHEET_DIRS.size()
			for frame: int in def.anims[action].frames:
				var signatures: Dictionary[String, bool] = {}
				for direction_index: int in Manifest.SHEET_DIRS.size():
					var where: String = "%s %s %s frame %d" % [key, action, Manifest.SHEET_DIRS[direction_index], frame]
					var pixels: Image = PngPixels.cell(image, first_row + direction_index, frame)
					check(PngPixels.drawn(pixels), "%s: empty sprite" % where)
					check(PngPixels.clear_edges(pixels), "%s: artwork touches frame boundary" % where)
					signatures[PngPixels.signature(pixels)] = true
				check_eq(signatures.size(), 8, "%s %s frame %d: a direction repeats another view" % [key, action, frame])
