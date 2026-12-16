extends TestCase
## Port of tests/worldPropArt.test.ts (the SPRITES of godot/src/core/assets/manifest.gd with a delivered strip in
## sprites/world-props/), over the strips copied into res://art/ (PngPixels.decode: the TS's decodePng).

# describe('delivered world props')

func test_use_the_manifest_cell_sizes_and_contain_artwork_in_every_variant() -> void:
	var strips: Array[Manifest.SpriteDef] = []
	for k: String in Manifest.SPRITES:
		var def: Manifest.SpriteDef = Manifest.SPRITES[k]
		if def.file.begins_with("sprites/world-props/"):
			strips.append(def)
	check(strips.size() >= 33, "%d strips" % strips.size())
	for def: Manifest.SpriteDef in strips:
		check_eq(PngPixels.png_format(def.file), [8, 6, 0] as Array[int], def.key)
		var sheet: Image = PngPixels.decode(def.file)
		check_eq([sheet.get_width(), sheet.get_height()], [def.w * def.variants, def.h], def.key)
		for frame: int in def.variants:
			var visible: int = PngPixels.count_drawn(sheet.get_region(Rect2i(frame * def.w, 0, def.w, def.h)))
			check(visible > 0, "%s frame %d: %d" % [def.key, frame, visible])
			check(visible < def.w * def.h, "%s frame %d: %d" % [def.key, frame, visible])
