extends TestCase
## Port of tests/dreamCostume.test.ts (systems/campaign/costumes.gd, CampaignRules.is_dream_chapter, the manifest's
## DREAM_ARMOUR): each it() as a test_* method. Fixture `campaign_rules/costume` (scripts/godot/dump/
## campaign_rules.dump.ts): dreamSkin(), and dreamCostume over every character key x chapters x playAs.

## The owner's decision: in the dream the cast show their armoured sheets.
const ARMOUR: Array = [
	["jack", "jackKnight"],
	["watson", "watsonKnight"],
	["santina", "santinaKnight"],
	["confusione", "confusioneKnight"],
	["sbrimbrulon", "sbrimbrulonKnight"],
]
const DREAM: Array[float] = [2.0, 3.0, 4.0, 5.0, 6.0, 7.0]

# --- the dream (levels 2 to 7) ----------------------------------------------------------------------------------------

func test_is_levels_2_to_7_not_the_lawn_1_or_the_study_8() -> void:
	check(DREAM.all(func(c: float) -> bool: return CampaignRules.is_dream_chapter(c)), "2 to 7 are the dream")
	for c: float in [0.0, 1.0, 8.0, 9.0]:
		check_eq(CampaignRules.is_dream_chapter(c), false, str(c))

# --- dreamCostume -----------------------------------------------------------------------------------------------------

func test_dresses_every_cast_member_with_an_armoured_sheet_in_armour_in_every_dream_level() -> void:
	for chapter: float in DREAM:
		for pair: Array in ARMOUR:
			check_eq(Costumes.dream_costume(pair[0], chapter), pair[1], "%s in %d" % [pair[0], chapter])

func test_leaves_the_cast_plain_on_the_lawn_and_in_the_study_levels_1_and_8() -> void:
	for chapter: float in [1.0, 8.0]:
		for pair: Array in ARMOUR:
			check_eq(Costumes.dream_costume(pair[0], chapter), pair[0], "%s in %d" % [pair[0], chapter])

func test_leaves_armoured_keys_bagnaskiz_zampano_the_rest_of_the_cast_and_the_special_figures_alone() -> void:
	var untouched: Array[String] = []
	for pair: Array in ARMOUR:
		untouched.append(pair[1])
	untouched.append_array(["bagnaskiz", "bagnaskizMarshal", "bagnaskizEmperor",
		"zampano", "zampanoCross", "zampanoKnight",
		"doge", "niketas", "fulk", "pilgrim", "knight", "householdWoman", "prince", "varangian", "crowdA", "hound", "cat",
		"professor", "fortune", "falcon", "stag"])
	var chapters: Array[float] = [1.0]
	chapters.append_array(DREAM)
	chapters.append(8.0)
	for chapter: float in chapters:
		for key: String in untouched:
			check_eq(Costumes.dream_costume(key, chapter), key, "%s in %d" % [key, chapter])

func test_never_dresses_a_second_copy_of_the_dog_the_player_is_as() -> void:
	# Played as Sbrimbrulòn he already wears his armour: a plain Sbrimbrulòn in a script stays plain.
	check_eq(Costumes.dream_costume("sbrimbrulon", 3.0, "sbrimbrulon"), "sbrimbrulon")
	# The scripts' own armoured Pierre is still theirs to place.
	check_eq(Costumes.dream_costume("sbrimbrulonKnight", 3.0, "sbrimbrulon"), "sbrimbrulonKnight")
	# Everyone else is dressed as usual, whoever is played.
	for play_as: String in Manifest.PLAY_AS:
		for pair: Array in ARMOUR:
			if pair[0] == play_as:
				continue
			check_eq(Costumes.dream_costume(pair[0], 5.0, play_as), pair[1], "%s played as %s" % [pair[0], play_as])

func test_maps_the_delivered_armoured_sheets_and_preserves_the_plain_animation_clips() -> void:
	var entries: Array = []
	for k: String in Manifest.DREAM_ARMOUR:
		entries.append([k, Manifest.DREAM_ARMOUR[k]])
	entries.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var want: Array = ARMOUR.duplicate()
	want.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	check_eq(entries, want)
	for pair: Array in ARMOUR:
		var plain: Manifest.CharacterDef = Manifest.CHARACTERS[pair[0]]
		var armoured: Manifest.CharacterDef = Manifest.CHARACTERS[pair[1]]
		check_eq(armoured.sheet, "sprites/%s.png" % pair[1])
		# An actor keeps doing what the script asks (sit after 3 s, fetch, hurt...) in his armour.
		var anims: Array = plain.anims.keys()
		if pair[1] == "sbrimbrulonKnight":
			anims.append_array(Manifest.COMBAT_ANIMS)
		check_eq(armoured.anims.keys(), anims, pair[1])
		check_eq(armoured.frame_w, plain.frame_w)
		check_eq(armoured.anchor_y, plain.anchor_y)

# --- fixture ----------------------------------------------------------------------------------------------------------

func test_dream_costume_over_every_key_chapter_and_play_as_matches_the_fixture() -> void:
	var f: Dictionary = Fixtures.load("campaign_rules/costume")
	check_eq(Costumes.dream_skin(), f["skin"])
	var keys: Array = f["keys"]
	var mine: Array = []
	for k: String in Manifest.CHARACTERS:
		mine.append(k)
	check_eq(mine, keys, "CHARACTERS' keys")
	var misses: Array[String] = []
	var plays: Array = f["playAs"]
	var chapters: Array = f["chapters"]
	for p: int in plays.size():
		for c: int in chapters.size():
			for k: int in keys.size():
				var got: String = Costumes.dream_costume(keys[k], float(chapters[c])) if plays[p] == null \
					else Costumes.dream_costume(keys[k], float(chapters[c]), plays[p])
				var want: String = f["table"][p][c][k]
				if got != want:
					misses.append("%s in %s as %s: %s, expected %s" % [keys[k], str(chapters[c]), str(plays[p]), got, want])
	check(misses.is_empty(), "%d differ, first: %s" % [misses.size(), misses[0] if misses.size() else ""])
