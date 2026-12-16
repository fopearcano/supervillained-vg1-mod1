extends TestCase
## Port of tests/briefStrips.test.ts: the sprite strips the art brief delivers (E5, E6 of the level 3 design): the
## knight's kit pieces and the band's pulley, note and the Book's pulley close-up. briefArt.ts's BRIEF_STRIPS lists the
## strips delivered (scripts/art/import_brief.py writes it; in the port the data file godot/data/brief_art.json); a
## listed sprite loads its strip (godot/src/core/assets/manifest.gd's SPRITES hold the `file` after the TS's `brief`),
## an absent one keeps its drawing in code and no file is asked for. The strips are read from res://art/ (PngPixels).
## Cases of later phases (the last line of 'keeps them the story's', no brief strip among the Green Zone edition's
## files, came in phase 06 with godot/src/green_zone_edition.gd):
## - describe('the band's drawings from delivered strips'), both cases (deliveredWorldArt, worldArt, deliveredPulley,
##   BAND_ART: src/ui/story/band/): phase 08.

func _brief_strips() -> Dictionary:
	var data: Variant = JsData.load("res://data/brief_art.json")
	return (data as Dictionary)["BRIEF_STRIPS"] if data is Dictionary else {}

func _kit_keys() -> Array[String]:
	var out: Array[String] = []
	for k: String in Manifest.SPRITES:
		if k.begins_with("kit"):
			out.append(k)
	return out

func _brief_keys() -> Array[String]:
	var out: Array[String] = _kit_keys()
	out.append_array(Manifest.BAND_STRIP_KEYS)
	return out

# describe('the art brief's delivered strips')

func test_lists_only_sprites_the_brief_asks_for_each_with_its_strip_at_the_manifests_size() -> void:
	var strips: Dictionary = _brief_strips()
	var path_form: RegEx = RegEx.create_from_string("^sprites/[a-z-]+/[A-Za-z0-9_-]+\\.png$")
	for key: Variant in strips:
		var k: String = str(key)
		var file: String = str(strips[key])
		check(_brief_keys().has(k), k)
		check(path_form.search(file) != null, "%s: %s" % [k, file])
		check(FileAccess.file_exists(PngPixels.res(file)), file)
		var def: Manifest.SpriteDef = Manifest.SPRITES[k]
		check_eq(PngPixels.png_format(file), [8, 6, 0] as Array[int], k)
		var sheet: Image = PngPixels.decode(file)
		check_eq([sheet.get_width(), sheet.get_height()], [def.w * def.variants, def.h], k)
		for v: int in def.variants:
			var visible: int = PngPixels.count_drawn(sheet.get_region(Rect2i(v * def.w, 0, def.w, def.h)))
			check(visible > 0, "%s frame %d" % [k, v])

func test_gives_a_sprite_its_file_only_once_delivered_never_a_file_that_is_not_there() -> void:
	var strips: Dictionary = _brief_strips()
	check_eq(_kit_keys().size(), 12)
	for key: String in _brief_keys():
		check_eq(Manifest.SPRITES[key].file, str(strips.get(key, "")), key)
	# The frames the brief asks for (docs/art-brief/level3/catalogue.json): the kit's and the band's.
	var s: Dictionary[String, Manifest.SpriteDef] = Manifest.SPRITES
	check_eq([s["kitSurcoat"].w, s["kitSurcoat"].h, s["kitSurcoat"].anchor_x, s["kitSurcoat"].anchor_y], [14, 11, 7.0, 9.0])
	check_eq([s["kitLance"].w, s["kitLance"].h, s["kitLance"].anchor_x, s["kitLance"].anchor_y], [20, 8, 9.0, 6.0])
	check_eq([s["bandPulley"].w, s["bandPulley"].h, s["bandPulley"].variants], [24, 36, 4])
	check_eq([s["bandNote"].w, s["bandNote"].h, s["bandNote"].anchor_x, s["bandNote"].anchor_y, s["bandNote"].variants],
		[10, 11, 5.0, 11.0, 2])
	check_eq([s["bookPulley"].w, s["bookPulley"].h, s["bookPulley"].variants], [34, 36, 4])

func test_keeps_them_the_storys_kit_pieces_are_story_items_the_bands_strips_not() -> void:
	for key: String in _kit_keys():
		check(Manifest.STORY_ITEM_KEYS.has(key), key)
	for key: String in Manifest.BAND_STRIP_KEYS:
		check(not Manifest.STORY_ITEM_KEYS.has(key), key)
	# No brief strip among EDITION_FILES (the Green Zone edition's files).
	var strips: Dictionary = JsData.load("res://data/brief_art.json")["BRIEF_STRIPS"]
	for file: Variant in strips.values():
		check(not GreenZoneEdition.EDITION_FILES.has(String(file)), "%s not shipped in the edition" % file)

## The TS checks the text of briefArt.ts, the one format the importer reads and rewrites (`  key: 'path',` lines);
## that file stays the TS's until phase 16 retargets the importer at godot/data/brief_art.json. Here, what that format
## can hold, in the data file: a flat table of keys (a letter, then letters and digits) to non-empty one-line texts.
func test_is_written_in_the_one_format_the_importer_reads_and_rewrites() -> void:
	var data: Variant = JsData.load("res://data/brief_art.json")
	check(data is Dictionary, "brief_art.json is a JSON object")
	if not data is Dictionary:
		return
	check_eq((data as Dictionary).keys(), ["source", "BRIEF_STRIPS"])
	check_eq(str((data as Dictionary)["source"]), "src/core/assets/briefArt.ts")
	var key_form: RegEx = RegEx.create_from_string("^[a-zA-Z][a-zA-Z0-9]*$")
	var strips: Dictionary = _brief_strips()
	for key: Variant in strips:
		check(key is String and key_form.search(str(key)) != null, str(key))
		var v: Variant = strips[key]
		check(v is String and str(v) != "" and not str(v).contains("\n") and not str(v).contains("'"), str(key))
