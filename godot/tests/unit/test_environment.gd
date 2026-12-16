## Port of tests/environment.test.ts: EnvironmentArt (godot/src/core/assets/environment.gd), each it() as a test_*
## method in its order (the it.each over four faults as one method each).
##
## The TS test fakes the browser: `fetch` answers a manifest built in the test, `Image` "decodes" any URL as a white
## square of a given size (or fails with "broken PNG"), the canvas gives white pixels. Here the same manifests are
## written as files into a scratch folder (user://test-environment/<bank>/manifest.json) with every PNG they name, a
## white square of that size (a broken one: bytes that are no PNG), and EnvironmentArt.BANK_DIRS points there for the
## test (put back after). What the TS reads off its fakes (the URLs fetched and decoded) is read off the loader's
## results here: a bank read once keeps what it read when its manifest changes on disk; a zone decoded is in
## `loadedZones`, a picture not asked for leaves no decode warning. A broken PNG warns with Chromium's
## `image.decode()` text (environment.gd's header), not the fake's "broken PNG". The module is reset before each test
## (the TS's vi.resetModules()).
extends TestCase

const SCRATCH: String = "user://test-environment/"

var _dirs: Dictionary[String, String] = {}

func _frame() -> Dictionary:
	return {"x": 0, "y": 0, "w": 2, "h": 2, "anchorX": 1, "anchorY": 1}

func _swatch() -> Array:
	return ["#111111", "#222222", "#333333"]

## The TS's `fallback` palette (a fresh copy each time: the tests check it is never changed).
var FALLBACK: Dictionary = {
	"grass": _swatch(), "tallGrass": _swatch(),
	"path": _swatch(), "water": _swatch(),
	"forest": _swatch(), "foliage": _swatch(),
	"pollution": _swatch(), "flowers": ["#ffffff"],
}

func _fixture() -> Dictionary:
	return {
		"version": 1,
		"chapterThemes": {"1": {"greenzone": "opening"}, "8": {"greenzone": "return"}},
		"themeFallbacks": {"greenzone": "opening"},
		"zones": {
			"opening": {"image": "opening.png", "palette": {"grass": ["#159b59", "#07573a", "#97d57e"]}, "frames": {"test_0": _frame()}},
			"return": {"image": "return.png", "palette": {"grass": ["#8aab63", "#52714a", "#c7d68d"], "background": "#243b25"}, "frames": {"test_0": _frame()}},
		},
	}

## The TS's floorFixture(): one floor frame (the same object in the zone's frames and as `floorFrame`, as the TS's
## Object.assign shares it) and the design '1:arcade'.
func _floor_fixture() -> Dictionary:
	var manifest: Dictionary = _fixture()
	var floor_frame: Dictionary = {"x": 0, "y": 0, "w": 32, "h": 16, "anchorX": 16, "anchorY": 0}
	manifest["zones"]["opening"]["frames"]["floorArt_court_0"] = floor_frame
	manifest["floorDesigns"] = {
		"1:arcade": {"environment": "opening", "width": 2, "height": 2, "tiles": {"0": "floorArt_court_0"}},
	}
	manifest["floorFrame"] = floor_frame
	return manifest

# --- the fake browser: the scratch banks ---------------------------------------------------------------------------

func _begin() -> void:
	# The real folders, kept from the first test on (a test stopped by a script error before its _end() leaves the
	# scratch folders in place: the next _begin() must not take them for the real ones).
	if _dirs.is_empty():
		_dirs = EnvironmentArt.BANK_DIRS.duplicate()
	EnvironmentArt.BANK_DIRS = {"current": SCRATCH + "current/", "new": SCRATCH + "new/"}
	EnvironmentArt.reset_for_tests()
	_remove(SCRATCH)

func _end() -> void:
	EnvironmentArt.BANK_DIRS = _dirs
	EnvironmentArt.reset_for_tests()
	_remove(SCRATCH)

func _remove(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for d: String in DirAccess.get_directories_at(dir):
		_remove(dir.path_join(d))
	for f: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)

## Every file name ending in .png a manifest names (a plain name: no folder).
func _pngs(v: Variant, out: Array[String]) -> void:
	match typeof(v):
		TYPE_STRING:
			var s: String = v
			if s.ends_with(".png") and not s.contains("/") and not out.has(s):
				out.append(s)
		TYPE_ARRAY:
			for x: Variant in v:
				_pngs(x, out)
		TYPE_DICTIONARY:
			for k: Variant in v:
				_pngs(v[k], out)

## The TS's browser(manifest, broken, size) for one bank: its manifest served, every picture it names a white
## size x size square (or broken).
func _serve(manifest: Dictionary, broken: bool = false, size: int = 8, bank: String = "current") -> void:
	var dir: String = EnvironmentArt.BANK_DIRS[bank]
	DirAccess.make_dir_recursive_absolute(dir)
	var f: FileAccess = FileAccess.open(dir + "manifest.json", FileAccess.WRITE)
	f.store_string(JsJson.stringify(manifest))
	f.close()
	var names: Array[String] = []
	_pngs(manifest, names)
	for name: String in names:
		if broken:
			var b: FileAccess = FileAccess.open(dir + name, FileAccess.WRITE)
			b.store_string("not a PNG")
			b.close()
		else:
			var img: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
			img.fill(Color(1, 1, 1, 1))
			img.save_png(dir + name)

## A bank's manifest changed on disk after it was read (to show it is not read again).
func _spoil(bank: String) -> void:
	var f: FileAccess = FileAccess.open(EnvironmentArt.BANK_DIRS[bank] + "manifest.json", FileAccess.WRITE)
	f.store_string("{}")
	f.close()

## The TS's entry(): a generated 2 x 2 frame 'test_0' anchored at (1, 1).
func _entry() -> Textures.AtlasEntry:
	var img: Image = Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
	return Textures.AtlasEntry.new("test_0", Textures.Region.whole(ImageTexture.create_from_image(img)), 1, 1)

func _entries(e: Textures.AtlasEntry) -> Array[Textures.AtlasEntry]:
	var out: Array[Textures.AtlasEntry] = [e]
	return out

func _warnings() -> Array:
	return EnvironmentArt.environment_diagnostics()["warnings"]

func _some_warning(part: String) -> bool:
	return _warnings().any(func(w: String) -> bool: return w.contains(part))

func _sorted(a: Array) -> Array:
	return StableSort.sort(a.duplicate(), func(x: String, y: String) -> int: return -1 if x < y else (1 if x > y else 0))

# --- Color Ink environment loader --------------------------------------------------------------------------------------

func test_loads_the_terrain_supplement_in_the_same_bank_as_the_base_zone() -> void:
	_begin()
	var manifest: Dictionary = _fixture()
	manifest["zones"]["opening"]["terrain"] = "opening-terrain.png"
	_serve(manifest, false, 406)
	EnvironmentArt.preload_environment_art()
	var palette: Dictionary = EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK)
	var terrain: Array[Textures.AtlasEntry] = EnvironmentArt.environment_terrain(palette)
	check_eq(terrain.size(), 65)
	check_eq(terrain.back().name, "terrainBackdrop")
	# The supplement's own picture (the TS: its URL decoded in the bank's folder), not the zone's atlas.
	var zone_frame: EnvironmentArt.DeliveredFrame = EnvironmentArt.banks["current"].frames_by_zone["opening"]["test_0"]
	for e: Textures.AtlasEntry in terrain:
		check(e.image.texture != zone_frame.image.texture and e.image.texture.get_width() == 406,
			"%s is cut from opening-terrain.png" % e.name)
	check_eq(EnvironmentArt.environment_terrain(EnvironmentArt.palette_for_chapter(8, "greenzone", FALLBACK)).size(), 0)
	check_eq(_warnings(), [])
	_end()

func test_keeps_the_zone_atlas_if_a_terrain_supplement_cannot_supply_its_declared_frames() -> void:
	_begin()
	var manifest: Dictionary = _fixture()
	manifest["zones"]["opening"]["terrain"] = "opening-terrain.png"
	_serve(manifest)
	EnvironmentArt.preload_environment_art()
	var palette: Dictionary = EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK)
	check(EnvironmentArt.has_environment_art(palette["environment"]), "the zone's atlas kept")
	check_eq(EnvironmentArt.environment_terrain(palette).size(), 0)
	check(str(_warnings()[0]).contains("using its base environment art"), str(_warnings()))
	check_eq(_warnings()[0], "current art, opening: Error: frame 'terrainEdge_shore_1' exceeds opening-terrain.png; using its base environment art")
	_end()

func test_preloads_once_and_reuses_decoded_pixels_on_chapter_revisits() -> void:
	_begin()
	_serve(_fixture())
	EnvironmentArt.preload_environment_art()
	# Asked again (the TS: twice while loading): the bank is read once (its manifest changed on disk is not read).
	_spoil("current")
	EnvironmentArt.preload_environment_art()
	EnvironmentArt.preload_environment_art()
	check_eq(_sorted(EnvironmentArt.environment_diagnostics()["loadedZones"]), ["opening", "return"])
	var pixels: Textures.Region = EnvironmentArt.with_environment_art(EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK), _entries(_entry()))[0].image
	EnvironmentArt.with_environment_art(EnvironmentArt.palette_for_chapter(8, "greenzone", FALLBACK), _entries(_entry()))
	check(is_same(EnvironmentArt.with_environment_art(EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK), _entries(_entry()))[0].image, pixels), "the same decoded frame")
	check_eq(_warnings(), [])
	_end()

func test_gives_the_same_garden_separate_opening_and_homecoming_palettes_without_mutating_shared_data() -> void:
	_begin()
	_serve(_fixture())
	EnvironmentArt.preload_environment_art()
	var opening: Dictionary = EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK)
	var returning: Dictionary = EnvironmentArt.palette_for_chapter(8, "greenzone", FALLBACK)
	check_eq(opening["environment"], "opening")
	check_eq(returning["environment"], "return")
	check_eq(opening["grass"][0], "#159b59")
	check_eq(returning["grass"][0], "#8aab63")
	check_eq(returning["background"], "#243b25")
	check(JsJson.stringify(opening) != JsJson.stringify(returning), "two palettes")
	check_eq(EnvironmentArt.palette_for_chapter(99, "greenzone", FALLBACK)["environment"], "opening")
	returning["grass"][0] = "#ffffff"
	check_eq(EnvironmentArt.palette_for_chapter(8, "greenzone", FALLBACK)["grass"][0], "#8aab63")
	check_eq(FALLBACK["grass"][0], "#111111")
	_end()

func test_keeps_generated_frames_for_a_missing_frame_native_shape_mismatch_or_palette_without_an_atlas() -> void:
	_begin()
	_serve(_fixture())
	EnvironmentArt.preload_environment_art()
	var palette: Dictionary = EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK)
	var original: Textures.AtlasEntry = _entry()
	var mismatch: Textures.AtlasEntry = _entry()
	mismatch.anchor_y = 0
	var missing: Textures.AtlasEntry = _entry()
	missing.name = "other_0"
	check(is_same(EnvironmentArt.with_environment_art(palette, _entries(mismatch))[0], mismatch), "mismatch kept")
	check(is_same(EnvironmentArt.with_environment_art(palette, _entries(missing))[0], missing), "missing kept")
	check(is_same(EnvironmentArt.with_environment_art(FALLBACK, _entries(original))[0], original), "no atlas: kept")
	check(_some_warning("dimensions or anchor"), str(_warnings()))
	check(_some_warning("atlas lacks other_0"), str(_warnings()))
	_end()

func test_rejects_out_of_bounds_png_slices_rather_than_reading_neighbouring_sprites() -> void:
	_begin()
	var manifest: Dictionary = _fixture()
	manifest["zones"]["opening"]["frames"]["test_0"]["x"] = 8
	_serve(manifest)
	EnvironmentArt.preload_environment_art()
	check_eq(EnvironmentArt.environment_diagnostics()["loadedZones"], ["return"])
	check(_some_warning("exceeds opening.png"), str(_warnings()))
	var original: Textures.AtlasEntry = _entry()
	check(is_same(EnvironmentArt.with_environment_art(EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK), _entries(original))[0], original), "kept")
	_end()

## Godot-only: a whole number too large for an int (1e20 is an integer to JS, and passes the manifest's checks) is
## out of bounds as in the TS (int() of 1e20 wraps to -2^63, which would pass the bounds check).
func test_a_frame_past_2_53_is_out_of_bounds_as_in_the_ts() -> void:
	_begin()
	var manifest: Dictionary = _fixture()
	manifest["zones"]["opening"]["frames"]["test_0"]["x"] = 1e20
	_serve(manifest)
	EnvironmentArt.preload_environment_art()
	check_eq(EnvironmentArt.environment_diagnostics()["loadedZones"], ["return"])
	check_eq(_warnings(), ["current art, opening: Error: frame 'test_0' exceeds opening.png; using generated art for this zone"])
	_end()

func test_retains_usable_generated_art_and_chapter_colours_when_a_delivered_png_cannot_decode() -> void:
	_begin()
	_serve(_fixture(), true)
	EnvironmentArt.preload_environment_art()
	var palette: Dictionary = EnvironmentArt.palette_for_chapter(8, "greenzone", FALLBACK)
	var original: Textures.AtlasEntry = _entry()
	check_eq(palette["grass"][0], "#8aab63")
	check(is_same(EnvironmentArt.with_environment_art(palette, _entries(original))[0], original), "kept")
	check_eq(EnvironmentArt.environment_diagnostics()["loadedZones"], [])
	# The TS's fake decoder throws "broken PNG"; a browser's (and the port's) decode failure is EncodingError's text.
	check(_some_warning("EncodingError: The source image cannot be decoded."), str(_warnings()))
	_end()

func test_falls_back_cleanly_for_a_malformed_chapter_mapping() -> void:
	_begin()
	var manifest: Dictionary = _fixture()
	manifest["chapterThemes"]["8"]["greenzone"] = "missing"
	_serve(manifest)
	EnvironmentArt.preload_environment_art()
	check(_some_warning("bad atlas"), str(_warnings()))
	check_eq(_warnings(), ["current art: Error: bad atlas in 'chapterThemes/8/greenzone'; using generated environment art"])
	check_eq(EnvironmentArt.palette_for_chapter(8, "greenzone", FALLBACK), FALLBACK)
	_end()

func test_rejects_malformed_palette_colours_before_generating_or_decoding_any_zone() -> void:
	_begin()
	var manifest: Dictionary = _fixture()
	manifest["zones"]["return"]["palette"]["grass"][0] = "not-a-colour"
	_serve(manifest)
	# No picture is asked for: with the pictures gone, a decode would warn.
	DirAccess.remove_absolute(EnvironmentArt.BANK_DIRS["current"] + "opening.png")
	DirAccess.remove_absolute(EnvironmentArt.BANK_DIRS["current"] + "return.png")
	EnvironmentArt.preload_environment_art()
	check_eq(_warnings(), ["current art: Error: bad palette 'return/grass'; using generated environment art"])
	check(_some_warning("bad palette 'return/grass'"), str(_warnings()))
	check_eq(EnvironmentArt.palette_for_chapter(8, "greenzone", FALLBACK), FALLBACK)
	_end()

func test_loads_authored_floor_choices_only_for_the_exact_chapter_bank_and_current_map_dimensions() -> void:
	_begin()
	_serve(_floor_fixture(), false, 64)
	EnvironmentArt.preload_environment_art()
	var palette: Dictionary = EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK)
	var design: EnvironmentArt.FloorDesign = EnvironmentArt.floor_design_for_map(1, "arcade", palette, {"width": 2, "height": 2})
	check(design != null and design.tiles.get("0") == "floorArt_court_0", "the design")
	var names: Array = EnvironmentArt.with_environment_art(palette, _entries(_entry())).map(func(f: Textures.AtlasEntry) -> String: return f.name)
	check_eq(names, ["test_0", "floorArt_court_0"])
	check(EnvironmentArt.floor_design_for_map(1, "arcade", palette, {"width": 3, "height": 2}) == null, "other size")
	check(EnvironmentArt.floor_design_for_map(1, "arcade", EnvironmentArt.palette_for_chapter(8, "greenzone", FALLBACK), {"width": 2, "height": 2}) == null, "other zone")
	check(EnvironmentArt.floor_design_for_map(8, "arcade", palette, {"width": 2, "height": 2}) == null, "other chapter")
	_end()

## The TS's it.each over the faults: one design fault, the chapter's art kept.
func _ignores_a_floor_design_with(fault: String, why: String) -> void:
	_begin()
	var manifest: Dictionary = _floor_fixture()
	var design: Dictionary = manifest["floorDesigns"]["1:arcade"]
	if fault == "index":
		design["tiles"]["4"] = "floorArt_court_0"
	if fault == "missing frame":
		design["tiles"]["0"] = "floorArt_missing"
	if fault == "bank":
		design["environment"] = "return"
	if fault == "shape":
		manifest["floorFrame"]["anchorY"] = 1
	_serve(manifest, false, 64)
	EnvironmentArt.preload_environment_art()
	var palette: Dictionary = EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK)
	check(EnvironmentArt.floor_design_for_map(1, "arcade", palette, {"width": 2, "height": 2}) == null, fault)
	check_eq(_sorted(EnvironmentArt.environment_diagnostics()["loadedZones"]), ["opening", "return"], fault)
	var original: Textures.AtlasEntry = _entry()
	check(not is_same(EnvironmentArt.with_environment_art(palette, _entries(original))[0].image, original.image), fault)
	check(_some_warning("1:arcade:"), str(_warnings()))
	check(_warnings().has("current art, 1:arcade: Error: %s; using native ground choices" % why), str(_warnings()))
	_end()

func test_ignores_a_floor_design_with_an_invalid_index_while_retaining_chapter_art() -> void:
	_ignores_a_floor_design_with("index", "invalid tile index '4'")

func test_ignores_a_floor_design_with_an_invalid_missing_frame_while_retaining_chapter_art() -> void:
	_ignores_a_floor_design_with("missing frame", "missing or non-native frame 'floorArt_missing'")

func test_ignores_a_floor_design_with_an_invalid_bank_while_retaining_chapter_art() -> void:
	_ignores_a_floor_design_with("bank", "environment is not selected by this chapter")

func test_ignores_a_floor_design_with_an_invalid_shape_while_retaining_chapter_art() -> void:
	_ignores_a_floor_design_with("shape", "missing or non-native frame 'floorArt_court_0'")

func test_never_paints_authored_dry_floor_over_wet_tall_blocked_or_void_ground() -> void:
	var tiles: Dictionary[String, String] = {"0": "floorArt_court_0"}
	var design: EnvironmentArt.FloorDesign = EnvironmentArt.FloorDesign.new("opening", 2, 2, tiles)
	var G: Dictionary = Tiles.Ground
	for ground: int in [G.GRASS, G.PATH, G.FLOOR, G.STONE, G.SAND, G.SNOW, G.DOCK, G.CARPET]:
		check_eq(EnvironmentArt.floor_frame_for_ground(design, 0, ground), "floorArt_court_0", str(ground))
	for ground: int in [G.VOID, G.WATER, G.DEEP, G.TALL_GRASS, G.FOREST, G.WALL]:
		check_eq(EnvironmentArt.floor_frame_for_ground(design, 0, ground), "", str(ground))
	# The ground under a building: the one wall a design floors (where an open drawing shows it).
	check_eq(EnvironmentArt.floor_frame_for_ground(design, 0, G.WALL, true), "floorArt_court_0")
	for ground: int in [G.VOID, G.WATER, G.DEEP, G.TALL_GRASS, G.FOREST]:
		check_eq(EnvironmentArt.floor_frame_for_ground(design, 0, ground, true), "", str(ground))
	check_eq(EnvironmentArt.floor_frame_for_ground(design, 4, G.FLOOR), "")
	check_eq(EnvironmentArt.floor_frame_for_ground(design, -1, G.FLOOR), "")
	check_eq(EnvironmentArt.floor_frame_for_ground(design, 1, G.FLOOR), "")

# --- two environment art banks (OPTIONS > ART: CURRENT / NEW, a temporary test option) ------------------------------

## The same zones in another bank, with its own colours (as the vibrant v2 recolour).
func _vibrant() -> Dictionary:
	var m: Dictionary = _fixture()
	m["zones"]["opening"]["palette"] = {"grass": ["#16a765", "#107e4f", "#96d29c"]}
	return m

## The TS's twoBanks(): the current bank's folder serves the fixture, the vibrant one's its recolour.
func _two_banks() -> void:
	_serve(_fixture())
	_serve(_vibrant(), false, 8, "new")

func test_starts_on_the_current_bank_and_switches_to_the_new_one_from_its_own_folder() -> void:
	_begin()
	_two_banks()
	EnvironmentArt.preload_environment_art()
	check_eq(EnvironmentArt.environment_art_bank(), "current")
	check_eq(EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK)["grass"][0], "#159b59")
	var current_frame: Textures.Region = EnvironmentArt.with_environment_art(EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK), _entries(_entry()))[0].image
	EnvironmentArt.preload_environment_art("new")
	check_eq(EnvironmentArt.environment_art_bank(), "new")
	check_eq(EnvironmentArt.wanted_art_bank(), "new")
	# Its own folder (the TS: environment-ink-vibrant/manifest.json fetched): the vibrant colours.
	check_eq(EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK)["grass"][0], "#16a765")
	# A delivered frame replaces the generated one, and it is the new bank's own decoded frame.
	var generated: Textures.AtlasEntry = _entry()
	var new_frame: Textures.Region = EnvironmentArt.with_environment_art(EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK), _entries(generated))[0].image
	check(not is_same(new_frame, generated.image), "delivered")
	check(not is_same(new_frame, current_frame) and new_frame.texture != current_frame.texture, "the new bank's own")
	check_eq(EnvironmentArt.environment_diagnostics()["bank"], "new")
	_end()

func test_switching_back_reuses_the_decoded_bank_no_second_fetch() -> void:
	_begin()
	_two_banks()
	EnvironmentArt.preload_environment_art("current")
	EnvironmentArt.preload_environment_art("new")
	# Each manifest read once: changed on disk now, they are not read again.
	_spoil("current")
	_spoil("new")
	EnvironmentArt.preload_environment_art("current")
	check_eq(EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK)["grass"][0], "#159b59")
	EnvironmentArt.preload_environment_art("new")
	check_eq(EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK)["grass"][0], "#16a765")
	check_eq(EnvironmentArt.environment_art_bank(), "new")
	check_eq(_warnings(), [])
	_end()

func test_each_bank_reports_its_own_problems_the_same_gap_in_both_banks_warns_twice() -> void:
	_begin()
	_two_banks()
	var unknown: Textures.AtlasEntry = _entry()
	unknown.name = "notInTheAtlas_0"
	var both: Array[Textures.AtlasEntry] = [_entry(), unknown]
	EnvironmentArt.preload_environment_art("current")
	EnvironmentArt.with_environment_art(EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK), both)
	EnvironmentArt.preload_environment_art("new")
	EnvironmentArt.with_environment_art(EnvironmentArt.palette_for_chapter(1, "greenzone", FALLBACK), both)
	var gaps: Array = _warnings().filter(func(w: String) -> bool: return w.contains("notInTheAtlas_0"))
	check_eq(gaps.size(), 2)
	check(str(gaps[0]).begins_with("current art, opening"), str(gaps))
	check(str(gaps[1]).begins_with("new art, opening"), str(gaps))
	_end()

func test_shows_the_bank_chosen_in_options_unless_the_address_asks_for_one() -> void:
	check_eq(EnvironmentArt.chosen_art_bank(false), "current")
	check_eq(EnvironmentArt.chosen_art_bank(true), "new")
	check_eq(EnvironmentArt.chosen_art_bank(false, "?story=1.1&art=new"), "new")
	check_eq(EnvironmentArt.chosen_art_bank(true, "?art=current"), "current")
	check_eq(EnvironmentArt.chosen_art_bank(true, "?art=vibrant"), "new")

## The TS's "keeps building from the bank in use until the other one is decoded, and the last request wins": its
## first half (the bank in use stays while the other decodes, OPTIONS already showing the one asked for) has no twin
## here, where a bank is loaded before preload_environment_art returns (environment.gd's header, STATUS.md
## "Deviations"); the last request still wins.
func test_the_last_request_wins() -> void:
	_begin()
	_two_banks()
	EnvironmentArt.preload_environment_art("current")
	EnvironmentArt.preload_environment_art("new")
	check_eq(EnvironmentArt.environment_art_bank(), "new")
	check_eq(EnvironmentArt.wanted_art_bank(), "new")
	# Back to CURRENT: CURRENT stays.
	EnvironmentArt.preload_environment_art("current")
	check_eq(EnvironmentArt.environment_art_bank(), "current")
	check_eq(EnvironmentArt.wanted_art_bank(), "current")
	_end()
