extends TestCase
## Port of tests/pixelCast.test.ts (godot/src/core/assets/manifest.gd: the campaign cast, the Professor, the playable
## dogs, costume_for). Each it() is a test_* method, an it.each looping inside one.
## Since phase 07 the SPEAKERS halves (godot/src/ui/story/speakers.gd) are here too: 'keeps the three church roles and
## Niketas distinct from reused crowd identities' whole, and the Professor's speaker name ('PROFESSOR BEARDER').
## Not ported:
## - 'has an emergency procedural fallback for every declared character' reads CAST_SPECS
##   (src/core/assets/placeholders/cast.ts), which the port does not port (BAKE: the fallback figures the TS draws are
##   baked PNGs, godot/art-baked/placeholders/, only for the characters drawn); the loaders' registry fixtures
##   (assets/registry_cast_<key>) and the smoke group `textures` check that every character has its frames.

# describe('dedicated campaign cast')

func test_keeps_the_three_church_roles_and_niketas_distinct_from_reused_crowd_identities() -> void:
	var roles: Array[String] = ["abbot", "envoy", "bishop", "niketas", "clerk", "cook", "sailmaker", "fulk", "householdWoman"]
	var portraits: Array[String] = []
	for role: String in roles:
		portraits.append(str(Speakers.SPEAKERS[role]["portrait"]))
	var distinct: Dictionary = {}
	for key: String in portraits:
		distinct[key] = true
	check_eq(distinct.size(), roles.size())
	for key: String in portraits:
		# The delivered 120 px men are packed atlases (sprites/cast); the abbot and Niketas are still pixel-cast.
		if NativeCast.HUMAN_CAST_KEYS.has(key):
			check_eq(Manifest.CHARACTERS[key].atlas, "sprites/cast/%s.json" % key, key)
		else:
			check_eq(Manifest.CHARACTERS[key].sheet, "sprites/pixel-cast/%s.png" % key, key)
	check(Speakers.SPEAKERS["niketas"]["portrait"] != Speakers.SPEAKERS["greek"]["portrait"], "Niketas is not a Greek")
	check(Speakers.SPEAKERS["householdWoman"]["portrait"] != Speakers.SPEAKERS["lady"]["portrait"],
		"the woman of the household is not a lady")

func test_the_professor_alex_bearder_is_his_eight_direction_delivery_three_times_the_dog_with_his_own_face() -> void:
	var prof: Manifest.CharacterDef = Manifest.CHARACTERS["professor"]
	check_eq([prof.frame_w, prof.frame_h, prof.anchor_x, prof.anchor_y], [120, 120, 60.0, 108.0])
	check_eq(prof.sheet, "sprites/professor/professor_idle.png")
	check_eq(prof.anim_sheets, {
		"walk": "sprites/professor/professor_walk.png",
		"run": "sprites/professor/professor_run.png",
		"bark": "sprites/professor/professor_talk.png",
		"hurt": "sprites/professor/professor_hurt.png",
	})
	check_eq(prof.anims["idle"].frame_durations_ms, PackedFloat64Array([1600, 120]))
	# A man's box and step (the cast's are 30 x 35 and 0.25 tiles).
	check(prof.body.box.h > 97, "box h %s" % prof.body.box.h)
	check_bits(prof.body.radius, 0.45)
	check_eq(Manifest.SPRITES["professorFace"].file, "sprites/professor/professorFace.png")
	check_eq([Manifest.SPRITES["professorFace"].w, Manifest.SPRITES["professorFace"].h], [40, 40])
	check_eq(Manifest.SPRITES.has("legs"), false)
	check_eq(Speakers.SPEAKERS["professor"]["name"], "PROFESSOR BEARDER")

func test_his_purple_dog_bed_is_the_owners_art() -> void:
	var bed: Manifest.SpriteDef = Manifest.SPRITES["dogBed"]
	check_eq(bed.file, "sprites/dogBed.png")
	check_eq([bed.w, bed.h, bed.variants], [40, 24, 1])

# describe('additional player-ready dogs')

func test_permits_dog_player_skins_without_marking_human_npcs_as_playable() -> void:
	check_eq(Manifest.PLAYABLE_CHARACTER_KEYS, [
		"zampano", "zampanoCross", "zampanoKnight", "sbrimbrulon", "sbrimbrulonKnight",
		"bagnaskiz", "bagnaskizEmperor",
	] as Array[String])

func test_each_bagnaskiz_supplies_every_controller_action_with_a_native_ground_anchor() -> void:
	for key: String in ["bagnaskiz", "bagnaskizEmperor"]:
		var def: Manifest.CharacterDef = Manifest.CHARACTERS[key]
		var keys: Array[String] = []
		for k: String in def.anims:
			keys.append(k)
		var expected: Array[String] = Manifest.ANIMS.duplicate()
		if key != "bagnaskiz":
			expected.append_array(Manifest.COMBAT_ANIMS)
		check_eq(keys, expected, key)
		check_eq([def.frame_w, def.frame_h, def.anchor_x, def.anchor_y], [40, 40, 20.0, 36.0], key)
		# The full-colour 8-directions delivery (see test_bagnaskiz_animations.gd).
		check_eq(def.anim_sheets.get("tired", ""),
			"sprites/bagnaskiz-tired.png" if key == "bagnaskiz" else "sprites/bagnaskizArmoured-tired.png", key)
		for anim: String in ["pee", "poop", "bark", "fetch"]:
			check_eq(def.anims[anim].loop, false, "%s %s" % [key, anim])
		check_eq(def.anims["hurt"].loop, key == "bagnaskiz", key)

# describe('playing as another dog (?as=)')

func test_maps_zampanos_costumes_to_the_dogs_own_armour_for_armour() -> void:
	check_eq(Manifest.costume_for("zampano", "zampanoKnight"), "zampanoKnight")
	check_eq(Manifest.costume_for("sbrimbrulon", "zampano"), "sbrimbrulon")
	check_eq(Manifest.costume_for("sbrimbrulon", "zampanoCross"), "sbrimbrulon")
	check_eq(Manifest.costume_for("sbrimbrulon", "zampanoKnight"), "sbrimbrulonKnight")
	check_eq(Manifest.costume_for("bagnaskiz", "zampano"), "bagnaskiz")
	check_eq(Manifest.costume_for("bagnaskiz", "zampanoKnight"), "bagnaskizEmperor")
	# An explicit other dog stays as asked.
	check_eq(Manifest.costume_for("bagnaskiz", "sbrimbrulonKnight"), "sbrimbrulonKnight")
	for k: String in ["zampanoKnight", "sbrimbrulonKnight", "bagnaskizEmperor"]:
		check_eq(Manifest.ARMOURED_SKINS.has(k), true, k)
	check_eq(Manifest.ARMOURED_SKINS.has("bagnaskizMarshal"), false)
