extends TestCase
## Port of tests/sprites.test.ts (Manifest, AnimationTiming, NativeCast: godot/src/core/assets/): each it() as a test_*
## method, over the delivered files copied into res://art/ (PngPixels). Then the Godot-only checks of the DATA+PORT
## modules: the tables read from godot/data/manifest.json, and the cast and timing modules' exports, which the TS
## spreads into CHARACTERS (here equal to its entries, field by field), the ported functions.

const HUMANS: Array[String] = ["bishop", "clerk", "cook", "envoy", "fulk", "greek", "householdWoman", "knight",
	"pilgrim", "prince", "sailmaker", "venetian"]

func _defs() -> Array[Manifest.CharacterDef]:
	var out: Array[Manifest.CharacterDef] = []
	for k: String in Manifest.CHARACTERS:
		out.append(Manifest.CHARACTERS[k])
	return out

func _with_sheet() -> Array[Manifest.CharacterDef]:
	var out: Array[Manifest.CharacterDef] = []
	for d: Manifest.CharacterDef in _defs():
		if d.sheet != "":
			out.append(d)
	return out

## Width and height from a PNG's IHDR, its signature checked (the TS `pngSize`).
func _png_size(path: String) -> Vector2i:
	return PngPixels.png_size(path)

func _sorted(a: Array[String]) -> Array[String]:
	var out: Array[String] = a.duplicate()
	out.sort()
	return out

func _floats(v: Variant) -> Array[float]:
	var out: Array[float] = []
	for x: Variant in v:
		out.append(float(x))
	return out

# describe('sprite sheets match the manifest layout')

func test_uses_a_png_sheet_or_packed_atlas_for_every_character() -> void:
	var missing: Array[String] = []
	for d: Manifest.CharacterDef in _defs():
		if not (d.sheet != "" or d.atlas != ""):
			missing.append(d.key)
	check_eq(missing, [] as Array[String])
	check(Manifest.CHARACTERS.size() == 53, "53 characters, got %d" % Manifest.CHARACTERS.size())

func test_supplies_eight_nonempty_distinct_views_in_every_active_support_and_combat_frame() -> void:
	var directions: int = Manifest.SHEET_DIRS.size()
	var supporting: int = 0
	for def: Manifest.CharacterDef in _with_sheet():
		if not def.sheet.contains("/supporting-cast/"):
			continue
		supporting += 1
		var sheet: Image = PngPixels.visible(def.sheet)
		var index: int = 0
		for anim: String in def.anims:
			var clip: Manifest.AnimDef = def.anims[anim]
			for frame: int in clip.frames:
				_expect_distinct(def, sheet, index * directions, frame, anim)
			index += 1
	check(supporting == 17, "17 supporting-cast sheets (16 and the cat), got %d" % supporting)
	for key: String in Manifest.ARMOURED_SKINS:
		var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
		for anim: String in Manifest.COMBAT_ANIMS:
			var sheet: Image = PngPixels.visible(def.anim_sheets[anim])
			for frame: int in def.anims[anim].frames:
				_expect_distinct(def, sheet, 0, frame, anim)

func test_one_row_per_anim_direction_anims_with_a_sheet_of_their_own_left_out() -> void:
	var dirs: int = Manifest.SHEET_DIRS.size()
	for d: Manifest.CharacterDef in _with_sheet():
		var own: Dictionary[String, String] = d.anim_sheets
		var anims: Array[String] = []
		for a: String in d.anims:
			if own.get(a, "") == "":
				anims.append(a)
		var s: Vector2i = _png_size(d.sheet)
		check_eq(s.y, anims.size() * dirs * d.frame_h, d.key)
		var widest: float = -INF
		for a: String in anims:
			widest = maxf(widest, float(d.anims[a].frames))
		check(float(s.x) >= widest * d.frame_w, "%s: %d >= %s" % [d.key, s.x, widest * d.frame_w])
		for anim: String in own:
			var o: Vector2i = _png_size(own[anim])
			check_eq(o.y, dirs * d.frame_h, "%s %s" % [d.key, anim])
			check_eq(o.x, d.anims[anim].frames * d.frame_w, "%s %s" % [d.key, anim])

func test_the_120_px_men_are_packed_atlases_every_frame_inside_its_image_and_its_cell() -> void:
	var packed: Array[String] = []
	for d: Manifest.CharacterDef in _defs():
		if d.atlas != "":
			packed.append(d.key)
	packed.sort()
	check_eq(packed, _sorted(NativeCast.HUMAN_CAST_KEYS))
	check_eq(packed, HUMANS)
	var dirs: int = Manifest.SHEET_DIRS.size()
	for d: Manifest.CharacterDef in _defs():
		if d.atlas == "":
			continue
		check_eq(d.sheet, "", d.key)
		check_eq(d.atlas, "sprites/cast/%s.json" % d.key, d.key)
		check_eq([d.frame_w, d.frame_h, d.anchor_x, d.anchor_y], [120, 120, 60.0, 108.0], d.key)
		var a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PngPixels.res(d.atlas)))
		check_eq(str(a["key"]), d.key)
		# The atlas's numbers as JSON gives them (doubles), compared whole: no truncation to int may hide a fraction.
		check_eq(_floats(a["cell"]), [float(d.frame_w), float(d.frame_h)] as Array[float], d.key)
		check_eq(_floats(a["anchor"]), [d.anchor_x, d.anchor_y] as Array[float], d.key)
		var img: Vector2i = _png_size("sprites/cast/%s" % str(a["image"]))
		check(maxi(img.x, img.y) <= 2048, d.key)
		# Every clip the game plays, eight directions, the manifest's frame count.
		var frames: Dictionary = a["frames"]
		var clip_keys: Array[String] = []
		for k: Variant in frames:
			clip_keys.append(str(k))
		var anim_keys: Array[String] = []
		for k: String in d.anims:
			anim_keys.append(k)
		check_eq(_sorted(clip_keys), _sorted(anim_keys), d.key)
		for anim: String in clip_keys:
			var rows: Array = frames[anim]
			var where: String = "%s %s" % [d.key, anim]
			check_eq(rows.size(), dirs, where)
			if not d.anims.has(anim):
				continue
			var n: int = d.anims[anim].frames
			check_eq(int((a["clips"] as Dictionary)[anim]), n, where)
			for row: Array in rows:
				check_eq(row.size(), n, where)
				for piece: Array in row:
					var x: float = float(piece[0])
					var y: float = float(piece[1])
					var w: float = float(piece[2])
					var h: float = float(piece[3])
					var ox: float = float(piece[4])
					var oy: float = float(piece[5])
					check(w > 0 and h > 0 and x >= 0 and y >= 0, where)
					check(x + w <= img.x and y + h <= img.y, "%s: in the image" % where)
					check(ox >= 0 and oy >= 0 and ox + w <= d.frame_w and oy + h <= d.frame_h, "%s: in the cell" % where)
		var portrait: Array[float] = _floats(a["portrait"])
		check_eq([portrait[2], portrait[3]], [40.0, 40.0], d.key)
		check(portrait[0] + portrait[2] <= img.x and portrait[1] + portrait[3] <= img.y, d.key)

func test_the_plunder_of_1204_a_world_sprite_and_its_close_up_for_each_of_the_six_objects() -> void:
	for key: String in Manifest.PLUNDER_KEYS:
		var def: Manifest.SpriteDef = Manifest.SPRITES[key]
		var size: Vector2i = _png_size(def.file)
		check_eq(size.x % def.w, 0, key)
		check_eq(size.y, def.h, key)
	var details: int = 0
	for k: String in Manifest.PLUNDER_KEYS:
		if k.ends_with("Detail"):
			details += 1
	check_eq(details, 6)

func test_the_run_icon_exists() -> void:
	check_eq(_png_size(Manifest.RUN_ICON), Vector2i(13, 11))

# describe('authored Zampanò timing')

func test_holds_the_first_idle_frames_for_their_authored_durations_and_loops_both_idles() -> void:
	var anims: Dictionary[String, Manifest.AnimDef] = Manifest.CHARACTERS["zampano"].anims
	var idle: Manifest.AnimDef = anims["idle"]
	check_eq(AnimationTiming.animation_frame(idle, 0.099), 0)
	check_eq(AnimationTiming.animation_frame(idle, 0.100), 1)
	check_eq(AnimationTiming.animation_frame(idle, 0.209), 1)
	check_eq(AnimationTiming.animation_frame(idle, 0.210), 2)
	for clip: Manifest.AnimDef in [idle, anims["sit"]]:
		check_eq(AnimationTiming.animation_frame(clip, AnimationTiming.animation_duration(clip) - 0.005), 7)
		check_eq(AnimationTiming.animation_frame(clip, AnimationTiming.animation_duration(clip) + 0.005), 0)

func test_holds_the_final_standing_transition_on_bathroom_one_shots() -> void:
	var anims: Dictionary[String, Manifest.AnimDef] = Manifest.CHARACTERS["zampano"].anims
	for clip: Manifest.AnimDef in [anims["pee"], anims["poop"]]:
		var end: float = AnimationTiming.animation_duration(clip)
		check_eq(AnimationTiming.animation_frame(clip, end + 0.005), 7)
		check_eq(AnimationTiming.animation_frame(clip, end + 0.005, true), 0)

func test_uses_the_complete_authored_layout_for_the_knight_costume() -> void:
	var knight: Manifest.CharacterDef = Manifest.CHARACTERS["zampanoKnight"]
	var cross: Manifest.CharacterDef = Manifest.CHARACTERS["zampanoCross"]
	_expect_match_anims(knight.anims, Manifest.CHARACTERS["zampano"].anims, "zampanoKnight")
	check_eq(knight.anims["slash"].loop, false)
	check_eq(knight.anims["guard"].loop, true)
	check_eq(knight.anims["sit"].frames, 8)
	# The old rag-cross sheet is retired: the crusader costume is the armour.
	check_eq(cross.sheet, knight.sheet)
	_expect_equal_anims(cross.anims, knight.anims, "zampanoCross")

# describe('the story HUD meter icons')

func test_are_drawn_in_code_apart_from_the_delivered_world_props_of_the_same_things() -> void:
	for key: String in ["hudTear", "hudMask", "hudHalo"]:
		check_eq(Manifest.SPRITES[key].file, "", key)
	for pair: Array in [["hudTear", "tear"], ["hudMask", "mask"], ["hudHalo", "halo"]]:
		var hud: Manifest.SpriteDef = Manifest.SPRITES[pair[0]]
		var world: Manifest.SpriteDef = Manifest.SPRITES[pair[1]]
		check_eq([hud.w, hud.h], [world.w, world.h], str(pair[0]))

# Godot only: the DATA+PORT modules.

## The modules' exports equal the entries the TS spreads into CHARACTERS (gomona, menomale, professor, the humans, the
## Doge), and make*Definition build them as the TS does.
func test_the_cast_and_timing_modules_hold_the_characters_entries() -> void:
	_expect_equal_def(GomonaCharacter.GOMONA_CHARACTER, Manifest.CHARACTERS["gomona"])
	_expect_equal_def(MenomaleCharacter.MENOMALE_CHARACTER, Manifest.CHARACTERS["menomale"])
	_expect_equal_def(ProfessorCharacter.PROFESSOR_CHARACTER, Manifest.CHARACTERS["professor"])
	_expect_equal_def(NativeCast.DOGE_CHARACTER, Manifest.CHARACTERS["doge"])
	check_eq(NativeCast.HUMAN_CAST.keys(), NativeCast.HUMAN_CAST_KEYS)
	for k: String in NativeCast.HUMAN_CAST:
		_expect_equal_def(NativeCast.HUMAN_CAST[k], Manifest.CHARACTERS[k])
	var data: Dictionary = JsData.load(Manifest.DATA)
	check_eq(NativeCast.HUMAN_CAST_KEYS, _strings(data["HUMAN_CAST_KEYS"]))
	_expect_equal_anims(GomonaAnimationTiming.GOMONA_ANIMS, Manifest.CHARACTERS["gomona"].anims, "GOMONA_ANIMS")
	_expect_equal_anims(MenomaleAnimationTiming.MENOMALE_ANIMS, Manifest.CHARACTERS["menomale"].anims, "MENOMALE_ANIMS")
	check(is_same(GomonaCharacter.GOMONA_CHARACTER.anims, GomonaAnimationTiming.GOMONA_ANIMS), "gomona's anims are GOMONA_ANIMS")
	var other: Manifest.CharacterDef = GomonaAnimationTiming.make_gomona_definition("gomonaKnight", "gomonaArmoured")
	check_eq([other.key, other.sheet, other.anim_sheets],
		["gomonaKnight", "sprites/gomonaArmoured.png", {"tired": "sprites/gomonaArmoured-tired.png"}])
	other = MenomaleAnimationTiming.make_menomale_definition("m", "b")
	check_eq([other.key, other.sheet, other.anim_sheets, other.frame_w, other.frame_h, other.anchor_x, other.anchor_y],
		["m", "sprites/b.png", {"tired": "sprites/b-tired.png"}, 40, 40, 20.0, 36.0])

func test_human_pack_names_each_humans_delivery() -> void:
	var data: Dictionary = JsData.load(Manifest.DATA)
	var humans: Dictionary = data["HUMANS"]
	check_eq(humans.size(), 12)
	for k: Variant in humans:
		check_eq(NativeCast.human_pack(str(k)), str((humans[k] as Dictionary)["pack"]))
		var box: Depth.Rect = NativeCast.HUMAN_CAST[str(k)].body.box
		var b: Dictionary = (humans[k] as Dictionary)["box"]
		check_eq([box.x, box.y, box.w, box.h], [float(b["x"]), float(b["y"]), float(b["w"]), float(b["h"])], str(k))
	check_eq(NativeCast.human_pack("bishop"), "Bishop")
	check_eq(NativeCast.human_pack("greek"), "Constantinople_Bread_Seller")
	check_eq(NativeCast.human_pack("zampano"), "")

## The tables as the export holds them (the TS module's exports, read back), and the name functions.
func test_the_tables_are_the_exported_ones() -> void:
	var data: Dictionary = JsData.load(Manifest.DATA)
	check_eq(Manifest.ANIMS, ["idle", "walk", "run", "sniff", "pee", "poop", "eat", "bark", "fetch", "hurt", "sit", "tired"] as Array[String])
	check_eq(Manifest.COMBAT_ANIMS, ["slash", "guard"] as Array[String])
	check_eq(Manifest.SHEET_DIRS, ["N", "NE", "E", "SE", "S", "SW", "W", "NW"] as Array[String])
	check_eq(Manifest.CAST_KEYS, _strings(data["CAST_KEYS"]))
	check_eq(Manifest.CAST_KEYS.size(), 50)
	check_eq(Manifest.PLAY_AS, ["zampano", "sbrimbrulon", "bagnaskiz"] as Array[String])
	check_eq(Manifest.ARMOURED_SKINS.keys(), ["zampanoKnight", "sbrimbrulonKnight", "bagnaskizEmperor"])
	check_eq(Manifest.DREAM_ARMOUR, {"jack": "jackKnight", "watson": "watsonKnight", "santina": "santinaKnight",
		"confusione": "confusioneKnight", "sbrimbrulon": "sbrimbrulonKnight"})
	check_eq(Manifest.RUN_ICON, "sprites/runIcon.png")
	check_eq(Manifest.GEAR_FIT.keys(), ["sandBucket", "bigHelm"])
	check_eq(Manifest.GEAR_FIT["sandBucket"].rest, -10.0)
	check_eq(Manifest.GEAR_FIT["bigHelm"].rest, -10.0)
	check_eq(Manifest.TILE_VARIANTS, {"grass": 4, "tallGrass": 3, "water": 2, "forest": 3, "path": 2, "dirt": 4})
	check_eq(Manifest.STORY_ITEM_KEYS, _strings(data["STORY_ITEM_KEYS"]))
	check_eq(Manifest.BAND_STRIP_KEYS, ["bandPulley", "bandNote", "bookPulley"] as Array[String])
	check_eq(Manifest.PLUNDER_KEYS.size(), 12)
	# The keys in the TS's order: CHARACTERS's (zampano, bagnaskiz, cat, then CAST_KEYS) and SPRITES's.
	var keys: Array[String] = ["zampano", "bagnaskiz", "cat"]
	keys.append_array(Manifest.CAST_KEYS)
	check_eq(Manifest.CHARACTERS.keys(), keys)
	check_eq(Manifest.SPRITES.keys(), (data["SPRITES"] as Dictionary).keys())
	for k: String in Manifest.SPRITES:
		var s: Manifest.SpriteDef = Manifest.SPRITES[k]
		var d: Dictionary = (data["SPRITES"] as Dictionary)[k]
		check_eq([s.key, s.w, s.h, s.anchor_x, s.anchor_y, s.variants, s.file],
			[str(d["key"]), int(d["w"]), int(d["h"]), float(d["anchorX"]), float(d["anchorY"]), int(d["variants"]),
			str(d.get("file", ""))], k)
	check_eq(Manifest.texture_name("zampano", "walk", "NE", 2), "zampano_walk_NE_2")
	check_eq(Manifest.sprite_name("tree", 1), "tree_1")
	check_eq(Manifest.sprite_name("tree"), "tree_0")

## headFit: the table's entry, else the knight's.
func test_head_fit_gives_the_skins_fit_or_the_knights() -> void:
	var z: Manifest.HeadFit = Manifest.head_fit("zampano")
	check_eq(z.eyes["SE"], PackedFloat64Array([7, -13]))
	check_eq(z.eyes.keys(), ["N", "NE", "E", "SE", "S", "SW", "W", "NW"])
	check_eq(z.sniff, {"N": 2.0, "NE": 4.0, "E": 5.0, "S": 4.0, "W": 5.0, "SE": 1.0})
	check(Manifest.head_fit("bagnaskiz") == Manifest.KNIGHT_HEAD, "the others: the knight's")
	check(Manifest.head_fit("cat") == Manifest.KNIGHT_HEAD, "the cat: the knight's")
	for k: String in ["zampanoKnight", "zampanoCross"]:
		var f: Manifest.HeadFit = Manifest.head_fit(k)
		check_eq(f.eyes, Manifest.KNIGHT_HEAD.eyes, k)
		check_eq(f.sniff, Manifest.KNIGHT_HEAD.sniff, k)
	check_eq(Manifest.KNIGHT_HEAD.eyes["NW"], PackedFloat64Array([-3, -19]))
	check_eq(Manifest.KNIGHT_HEAD.sniff, {"NE": 3.0, "E": 7.0, "SE": 4.0, "SW": 6.0, "W": 7.0, "NW": 2.0})

## animationFrame without holds (floor of time x fps, looped or held) and with them; the default loop is the clip's.
func test_animation_frame_with_and_without_holds() -> void:
	var walk: Manifest.AnimDef = Manifest.CHARACTERS["cat"].anims["walk"]
	check_eq([walk.frames, walk.fps, walk.loop], [4, 9.0, true])
	check(walk.frame_durations_ms.is_empty(), "no holds")
	check_eq(AnimationTiming.animation_frame(walk, 0.0), 0)
	check_eq(AnimationTiming.animation_frame(walk, 1.0 / 9.0 + 1e-9), 1)
	check_eq(AnimationTiming.animation_frame(walk, 0.5), 0)
	check_eq(AnimationTiming.animation_frame(walk, 0.5, false), 3)
	var bark: Manifest.AnimDef = Manifest.CHARACTERS["zampano"].anims["bark"]
	check_eq(bark.loop, false)
	check_eq(AnimationTiming.animation_frame(bark, 5.0), 1)
	check_eq(AnimationTiming.animation_frame(bark, 0.15, true), 1)
	check_eq(AnimationTiming.animation_frame(bark, 0.25, true), 0)
	check_bits(AnimationTiming.animation_duration(bark), 0.2)
	var idle: Manifest.AnimDef = Manifest.CHARACTERS["professor"].anims["idle"]
	check_eq(idle.frame_durations_ms, PackedFloat64Array([1600, 120]))
	check_eq(AnimationTiming.animation_frame(idle, 1.599), 0)
	check_eq(AnimationTiming.animation_frame(idle, 1.6), 1)
	check_eq(AnimationTiming.animation_frame(idle, 1.72 + 0.5), 0)
	check_eq(AnimationTiming.animation_frame(idle, 1.72 + 0.5, false), 1)

## Fixture `manifest/animation_frames` (scripts/godot/dump/manifest.dump.ts): every distinct clip of CHARACTERS, its
## animationDuration (exact) and animationFrame (exact) at the clock's times and at the clip's own frame ends, an ulp
## either side, with its own loop, looped and held.
func test_animation_frame_is_the_ts_at_the_clock_times_and_the_clips_edges() -> void:
	var cases: Dictionary = Fixtures.load("manifest/animation_frames")
	var times: Array = cases["times"]
	var clips: Array = cases["clips"]
	check(clips.size() >= 20, "%d clips" % clips.size())
	for c: Dictionary in clips:
		var where: String = "%s %s" % [c["key"], c["anim"]]
		var clip: Manifest.AnimDef = Manifest.CHARACTERS[str(c["key"])].anims[str(c["anim"])]
		check_bits(AnimationTiming.animation_duration(clip), float(c["duration"]), where)
		var all: Array = times.duplicate()
		all.append_array(c["edges"])
		var modes: Array = [["frames", null], ["looped", true], ["held", false]]
		for mode: Array in modes:
			var expected: String = c[mode[0]]
			var got: String = ""
			for t: Variant in all:
				got += str(AnimationTiming.animation_frame(clip, float(t), mode[1]))
			if got != expected:
				var at: int = 0
				while at < mini(got.length(), expected.length()) and got[at] == expected[at]:
					at += 1
				check(false, "%s %s: at t = %s, frame %s, the TS's %s" % [where, mode[0],
					String.num(float(all[at]), 17) if at < all.size() else "?", got.substr(at, 1), expected.substr(at, 1)])

# Helpers.

func _strings(v: Variant) -> Array[String]:
	var out: Array[String] = []
	for s: Variant in v:
		out.append(str(s))
	return out

## The TS `expectDistinct`: eight nonempty, distinct views of a frame (rows `row` .. `row + 7`, column `frame`).
func _expect_distinct(def: Manifest.CharacterDef, sheet: Image, row: int, frame: int, anim: String) -> void:
	var views: Dictionary[String, bool] = {}
	for index: int in Manifest.SHEET_DIRS.size():
		var c: Image = PngPixels.cell(sheet, row + index, frame, def.frame_w)
		check(PngPixels.lowest_row(c) >= 0, "%s %s %s frame %d" % [def.key, anim, Manifest.SHEET_DIRS[index], frame])
		views[PngPixels.signature(c)] = true
	check_eq(views.size(), Manifest.SHEET_DIRS.size(), "%s %s frame %d" % [def.key, anim, frame])

## Jest's toMatchObject over two anims tables: every clip of `expected` in `got`, its fields equal (holds when it has
## them).
func _expect_match_anims(got: Dictionary[String, Manifest.AnimDef], expected: Dictionary[String, Manifest.AnimDef],
		what: String) -> void:
	for anim: String in expected:
		if not got.has(anim):
			check(false, "%s lacks %s" % [what, anim])
			continue
		var g: Manifest.AnimDef = got[anim]
		var e: Manifest.AnimDef = expected[anim]
		check_eq([g.frames, g.loop], [e.frames, e.loop], "%s %s" % [what, anim])
		check_bits(g.fps, e.fps, "%s %s fps" % [what, anim])
		if not e.frame_durations_ms.is_empty():
			check_eq(g.frame_durations_ms, e.frame_durations_ms, "%s %s holds" % [what, anim])

## Jest's toEqual over two anims tables: the same clips, each the same.
func _expect_equal_anims(got: Dictionary[String, Manifest.AnimDef], expected: Dictionary[String, Manifest.AnimDef],
		what: String) -> void:
	check_eq(_sorted(_keys(got)), _sorted(_keys(expected)), what)
	_expect_match_anims(got, expected, what)
	for anim: String in got:
		if expected.has(anim):
			check_eq(got[anim].frame_durations_ms, expected[anim].frame_durations_ms, "%s %s holds" % [what, anim])

func _keys(d: Dictionary[String, Manifest.AnimDef]) -> Array[String]:
	var out: Array[String] = []
	for k: String in d:
		out.append(k)
	return out

## Two CharacterDefs equal field by field (the anims in the same order: the sheets' row order).
func _expect_equal_def(got: Manifest.CharacterDef, expected: Manifest.CharacterDef) -> void:
	if got == null or expected == null:
		check(false, "a definition is missing")
		return
	var k: String = expected.key
	check_eq([got.key, got.frame_w, got.frame_h, got.anchor_x, got.anchor_y, got.sheet, got.atlas],
		[expected.key, expected.frame_w, expected.frame_h, expected.anchor_x, expected.anchor_y, expected.sheet,
		expected.atlas], k)
	check_eq(got.anim_sheets, expected.anim_sheets, k)
	check_eq(_keys(got.anims), _keys(expected.anims), k)
	_expect_equal_anims(got.anims, expected.anims, k)
	check_eq(got.body == null, expected.body == null, k)
	if got.body != null and expected.body != null:
		check_eq([got.body.box.x, got.body.box.y, got.body.box.w, got.body.box.h],
			[expected.body.box.x, expected.body.box.y, expected.body.box.w, expected.body.box.h], k)
		check_bits(got.body.radius, expected.body.radius, k)
