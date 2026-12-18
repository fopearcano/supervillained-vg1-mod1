extends TestCase
## Port of tests/briefStrips.test.ts: the sprite strips the art brief delivers (E5, E6 of the level 3 design): the
## knight's kit pieces and the band's pulley, note and the Book's pulley close-up. briefArt.ts's BRIEF_STRIPS lists the
## strips delivered (scripts/art/import_brief.py writes it; in the port the data file godot/data/brief_art.json); a
## listed sprite loads its strip (godot/src/core/assets/manifest.gd's SPRITES hold the `file` after the TS's `brief`),
## an absent one keeps its drawing in code and no file is asked for. The strips are read from res://art/ (PngPixels).
## The last line of 'keeps them the story's' (no brief strip among the Green Zone edition's files) came in phase 06
## with godot/src/green_zone_edition.gd; describe('the band's drawings from delivered strips') in phase 08 with
## godot/src/ui/story/band/ (BandWorldArt, BandArt): a strip is a texture registered under its sprite name, set and
## taken away again by the test (the registry is the whole run's, where Vitest's is the file's).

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

## The TS checks the text of briefArt.ts, the one format the importer read and rewrote (`  key: 'path',` lines); since
## phase 16 the importer reads and writes godot/data/brief_art.json itself (scripts/shared/godot_data.py). Here, what that
## format can hold, in the data file: a flat table of keys (a letter, then letters and digits) to non-empty one-line texts.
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

## Godot-only (phase 16): the TS's `brief()` ran as manifest.ts loaded, and the export held its result; since phase 16
## the importer lists a strip in brief_art.json alone, so Manifest applies the list as it loads (`apply_brief`). A strip
## listed for a key of the TS's brief() list gives that sprite its file, an unlisted one none, an empty or non-text
## entry none, and a sprite the TS never wrapped keeps its own (here: none of them has one).
func test_applies_the_importers_list_as_the_ts_brief_did_a_strip_listed_after_the_export_included() -> void:
	var raw: Dictionary = JsData.load("res://data/manifest.json")["SPRITES"]
	var made: Callable = func(strips: Dictionary) -> Dictionary[String, Manifest.SpriteDef]:
		var out: Dictionary[String, Manifest.SpriteDef] = {}
		for k: Variant in raw:
			out[str(k)] = Manifest.SpriteDef.from_data(raw[k])
		Manifest.apply_brief(out, strips)
		return out
	# Today's list gives the sprites as they load.
	var today: Dictionary[String, Manifest.SpriteDef] = made.call(_brief_strips())
	for k: String in Manifest.SPRITES:
		check_eq(today[k].file, Manifest.SPRITES[k].file, k)
	check_eq(Manifest.BRIEF_KEYS.size(), 15)
	for k: String in Manifest.BRIEF_KEYS:
		check(Manifest.SPRITES.has(k), k)
	# A delivery after the export: a kit piece and the band's pulley listed, the lance taken off, odd entries ignored.
	var later: Dictionary = {"kitPennon": "sprites/world-props/kitPennon.png", "bandPulley": "sprites/band/bandPulley.png",
		"kitSurcoat": "sprites/world-props/kitSurcoat.png", "kitSpurs": "", "kitSaddle": 3, "tree": "sprites/x.png"}
	var got: Dictionary[String, Manifest.SpriteDef] = made.call(later)
	check_eq(got["kitPennon"].file, "sprites/world-props/kitPennon.png")
	check_eq(got["bandPulley"].file, "sprites/band/bandPulley.png")
	check_eq(got["kitSurcoat"].file, "sprites/world-props/kitSurcoat.png")
	check_eq(got["kitLance"].file, "", "a strip no longer listed: none (the TS's def has no file of its own)")
	check_eq(got["kitSpurs"].file, "", "an empty text is no strip (the TS's `file ?`)")
	check_eq(got["kitSaddle"].file, "", "a number is no strip")
	check_eq(got["tree"].file, today["tree"].file, "a sprite the TS never wrapped in brief() keeps its own")
	for k: String in got:
		if not Manifest.BRIEF_KEYS.has(k):
			check_eq(got[k].file, today[k].file, k)

# describe('the band's drawings from delivered strips')

## A texture standing for a delivered frame (the TS's `new Texture()`): any Tex, compared by identity.
func _strip_frame() -> Textures.Tex:
	return Textures.Tex.new(Textures.white().region, 0.0, 0.0)

## Registers `tex` under `name` for `fn`, then takes it away (and the drawings cached meanwhile).
func _with_strips(strips: Dictionary, fn: Callable) -> void:
	for n: String in strips:
		check(not Textures.textures.has(n), n + " is not delivered (the test sets it)")
		Textures.textures.set_tex(n, strips[n])
	fn.call()
	for n: String in strips:
		Textures.textures.map.erase(n)
	BandWorldArt.reset_for_tests()
	BandArt.reset_for_tests()

func test_draws_the_pulley_and_the_note_from_their_strips_once_loaded_the_rest_always_in_code() -> void:
	check(BandWorldArt.delivered_world_art("pulley", 2) == null, "pulley 2 not delivered")
	check(BandWorldArt.delivered_world_art("note", 1) == null, "note 1 not delivered")
	var turned: Textures.Tex = _strip_frame()
	var bob: Textures.Tex = _strip_frame()
	var checks: Callable = func() -> void:
		check(BandWorldArt.delivered_world_art("pulley", 2) == turned, "the pulley's frame 2 is its strip's")
		check(BandWorldArt.world_art("pulley", 6) == turned, "frame 6 is frame 2")
		check(BandWorldArt.world_art("note", 3) == bob, "the note's frame 3 is frame 1")
		check(BandWorldArt.delivered_world_art("pulley", 1) == null, "pulley 1 not delivered")
		check(BandWorldArt.delivered_world_art("pot", 0) == null, "no strip for the pot")
	_with_strips({Manifest.sprite_name("bandPulley", 2): turned, Manifest.sprite_name("bandNote", 1): bob}, checks)

func test_shows_the_books_pulley_close_up_from_its_strip_once_loaded() -> void:
	check(BandArt.delivered_pulley(3) == null, "the close-up's frame 3 not delivered")
	var close: Textures.Tex = _strip_frame()
	var checks: Callable = func() -> void:
		check(BandArt.delivered_pulley(7) == close, "frame 7 is frame 3")
		check(BandArt.band_art("pulley", 3) == close, "BAND_ART.pulley(3) is the strip's")
	_with_strips({Manifest.sprite_name("bookPulley", 3): close}, checks)

## Not delivered (no strip in the bank): the baked drawings, one texture per frame, made once.
func test_draws_the_rest_from_the_baked_drawings_made_once() -> void:
	var a: Textures.Tex = BandWorldArt.world_art("pot", 1)
	check(a != Textures.white() and a.region != null and a.region.w > 0, "the pot's frame 1 is baked")
	check(BandWorldArt.world_art("pot", 3) == a, "frame 3 is frame 1 (2 frames), the same texture")
	check(BandWorldArt.world_art("pot", -1) == a, "frame -1 is frame 1")
	check(BandArt.close_up_art("last-chalk") == BandArt.band_art("boardWithStub"), "the chalk's close-up: the board with its stub")
	check(BandArt.close_up_art("campaign-pot") == BandArt.band_art("potWithPestle"), "the pot's: with its pestle")
	check(BandArt.close_up_art("mail-rings") == BandArt.band_art("mail", 0), "the rings' at rest: frame 0")
	for id: String in BandArt.PAD_ART:
		var t: Textures.Tex = BandArt.close_up_art(id)
		check(t != Textures.white() and t.region != null, id + " has a baked close-up")
	BandWorldArt.reset_for_tests()
	BandArt.reset_for_tests()
