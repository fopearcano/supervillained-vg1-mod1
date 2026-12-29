extends TestCase
## Port of tests/campaign.test.ts (systems/campaign/rules.gd, core/state/campaign_save.gd, content/campaign/home.gd,
## endings.gd, titles.gd, chapters/chapters.gd, systems/campaign/progression.gd): each it() whose code exists as a
## test_* method. The TS replaces localStorage with a memory store; here each test that saves points Storage.dir at a
## scratch folder (CampaignCases.begin / end, godot/tests/campaign_cases.gd) and sets the harness's fixed clock.
##
## Every it() of the TS test is here, over the eight real levels (Chapters.CHAPTERS: all eight since phase 14; each
## chapter phase added its level, 08 to 14):
## - 'has the eight levels in order with their titles': the titles, and CHAPTERS' numbers [1..8] and titles.
## - 'no story card ends under TAP TO CONTINUE, upright or sideways...': over the real CHAPTERS (phase 09 ported it over
##   the fixture's eight, godot/tests/story_chapters.gd; test_summary.gd checks that fixture equals CHAPTERS), at the end
##   of this file.
## - 'numbers sub-levels n.1, n.2 ... with unique ids (36, plus the 1.0 Green Zone walk)' and 'gives every sub-level a
##   script, a "what happens" and a source': the 37 ids, [6, 3, 4, 3, 5, 3, 9, 4] a level, 1.0 the walk, findSubLevel
##   ('7.3') in level 7 and '9.1' none; every sub-level of the eight levels built (8.1 to 8.4 since 14).
## - "a game that cannot be lost earns less when played roughly, never nothing (mini()'s `rough`)": MiniGame.
##   mini_options_of over every script: the TS's list ('4.2', '5.2', '6.2', '7.7': levels 1 to 3 and 8 have no such
##   game) and its one letter (5.4).
## - 'turns every marvel the dream can award into an object at home (8.2)': homeObject, and the marvels every chapter
##   file awards (the TS reads every file of the chapters' folder with /marvel: '...'/; here every .gd of the port's:
##   `_marvels_awarded`): the TS's whole set, more than ten, the palace and the pedestal among them; level 8's four
##   study spots (ch8.gd's STUDY_SPOTS) are four of level 7's again.
## - 'every period word is spoken somewhere in the dream': every word of OLD_WORDS in the port's chapter files (every .gd
##   of the folder, `\\'` read as `'` as the TS reads its files), and in the TS's chapters' literals
##   (campaign/literals/ch1 to ch8).
##
## Fixtures (scripts/godot/dump/campaign_rules.dump.ts, the real src/ modules over Chromium's localStorage; compared with
## CampaignCases.diff: whole numbers exactly, other numbers within check_near; objects with their keys in the TS's order
## where it reaches a save (states, migrations, loads, cleaned parts, the summary), and the stored items' text exactly):
## `campaign_rules/new_campaign`, `effects`, `meters`, `clean` (belly; the band and the kit too), `migrate`, `load`,
## `save`, `home`, `progression`. `band` is test_band.gd's, `costume` test_dream_costume.gd's.

const DREAM_CAP: float = Config.STORY.SUPERVILLAINED.DREAM_CAP

# --- campaign state rules ---------------------------------------------------------------------------------------------

func test_clamps_meters_and_reports_real_changes_only() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	var changes: Array[Dictionary] = CampaignRules.apply_effects(s, {"sentiment": 500.0, "grace": -500.0})
	check_bits(s["meters"]["sentiment"], CampaignRules.METER_MAX)
	check_bits(s["meters"]["grace"], 0.0)
	check_eq(_labels(changes), ["+80 SENTIMENT", "-70 GRACE"])
	check_eq(CampaignRules.apply_effects(s, {"sentiment": 10.0}), [] as Array[Dictionary])

func test_keeps_the_book_unique_and_labels_in_uppercase() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	var first: Array[Dictionary] = CampaignRules.apply_effects(s, {"marvel": ["THE GALLEYS", "THE GALLEYS"],
		"value": "Kept oaths", "item": "A rag cross"})
	check_eq(s["book"]["marvels"], ["THE GALLEYS"])
	check_eq(_labels(first), ["MARVEL: THE GALLEYS", "GOT: A RAG CROSS", "VALUE: KEPT OATHS"])
	check_eq(CampaignRules.apply_effects(s, {"value": "Kept oaths"}), [] as Array[Dictionary])

func test_spends_sentiment_only_when_he_is_moved_enough() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	check_eq(CampaignRules.can_spend(s, "sentiment", 21.0), false)
	check_eq(CampaignRules.spend(s, "sentiment", 21.0), false)
	check_eq(CampaignRules.spend(s, "sentiment", 20.0), true)
	check_bits(s["meters"]["sentiment"], 0.0)

func test_decides_the_ending_at_7_8_and_the_costume_from_unlocks() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	check_eq(CampaignRules.ending(s), "alpha")
	CampaignRules.apply_effects(s, {"flags": {"oath": "enforced"}})
	check_eq(CampaignRules.ending(s), "knight")
	# The dream dresses him in mail from its first scene; the arms come at 2.3.
	check_eq(Costumes.dream_skin(), "zampanoKnight")
	check_eq(CampaignRules.unshakeable(s), false)
	CampaignRules.apply_effects(s, {"supervillained": 200.0})
	check_eq(CampaignRules.unshakeable(s), true)

## 2.3 skipped before its arms were found is done without the `knight` ability, which nothing gives later (a replay keeps
## none): the arms go by 2.3 too, in saves already so.
func test_the_sword_and_the_shield_are_his_once_2_3_is_done_or_its_ability_given() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	check(not CampaignRules.is_armed(s), "a new story: not armed")
	CampaignRules.mark_complete(s, "2.2")
	check(not CampaignRules.is_armed(s), "2.2 done: not yet")
	CampaignRules.apply_effects(s, {"unlock": "knight"})
	check(CampaignRules.is_armed(s), "in 2.3, once the three arms are found")
	var skipped: Dictionary = CampaignRules.new_campaign()
	CampaignRules.mark_complete(skipped, "2.3")
	check(CampaignRules.is_armed(skipped), "2.3 skipped before that")
	check_eq(Progression.progress_summary(skipped, Chapters.CHAPTERS)["costume"], "knight",
		"COUCH agrees with the combat buttons after a skip")
	check_eq(skipped["abilities"], [], "nothing written in the save")


## Godot only: an Effects key holding null (a port's way of writing the TS undefined) is falsy, as undefined is.
func test_skips_effects_left_null() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	var fx: Dictionary = {"sentiment": null, "supervillained": null, "grace": null, "standing": null, "flags": null,
		"marvel": null, "item": null, "value": null, "remembered": null, "shard": null, "unlock": null, "coins": null}
	check_eq(CampaignRules.apply_effects(s, fx), [] as Array[Dictionary])
	_same(s, CampaignRules.new_campaign())

# --- Supervillained: full only after the dream, 90 to leave it --------------------------------------------------------

func test_stops_at_99_until_the_dream_is_over_7_9_done_then_can_be_full() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	check_bits(CampaignRules.supervillained_cap(s), DREAM_CAP)
	check_eq(_labels(CampaignRules.apply_effects(s, {"supervillained": 500.0})),
		["+%s SUPERVILLAINED" % JsNumber.to_str(DREAM_CAP - float(CampaignRules.METER_START["supervillained"]))])
	check_bits(s["meters"]["supervillained"], 99.0)
	check_eq(CampaignRules.apply_effects(s, {"supervillained": 5.0}), [] as Array[Dictionary])
	CampaignRules.mark_complete(s, "7.9")
	check_bits(CampaignRules.supervillained_cap(s), CampaignRules.METER_MAX)
	CampaignRules.apply_effects(s, {"supervillained": 25.0})
	check_bits(s["meters"]["supervillained"], 100.0)

func test_never_takes_away_what_he_has_and_losses_still_count() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	s["meters"]["supervillained"] = 100.0
	check_eq(CampaignRules.apply_effects(s, {"supervillained": 3.0}), [] as Array[Dictionary])
	check_bits(s["meters"]["supervillained"], 100.0)
	CampaignRules.apply_effects(s, {"supervillained": -3.0})
	check_bits(s["meters"]["supervillained"], 97.0)

func test_lets_him_leave_the_dream_at_90_and_says_how_much_he_lacks() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	s["meters"]["supervillained"] = 72.0
	check_eq(CampaignRules.can_leave_dream(s), false)
	check_bits(CampaignRules.dream_shortfall(s), 18.0)
	check_eq(CampaignRules.unshakeable(s), false)
	s["meters"]["supervillained"] = Config.STORY.SUPERVILLAINED.EXIT
	check_eq(CampaignRules.can_leave_dream(s), true)
	check_bits(CampaignRules.dream_shortfall(s), 0.0)
	check_eq(CampaignRules.unshakeable(s), true)

# --- meters with consequences -----------------------------------------------------------------------------------------

func test_fades_sentiment_only_in_the_dream_levels_2_7_never_below_zero() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	check_bits(CampaignRules.fade_sentiment(s, 1.0), 0.0)
	check_bits(CampaignRules.fade_sentiment(s, 3.0), Config.STORY.SENTIMENT_FADE)
	check_bits(s["meters"]["sentiment"], 20.0 - Config.STORY.SENTIMENT_FADE)
	check_bits(CampaignRules.fade_sentiment(s, 8.0), 0.0)
	s["meters"]["sentiment"] = 1.0
	check_bits(CampaignRules.fade_sentiment(s, 5.0), 1.0)
	check_bits(s["meters"]["sentiment"], 0.0)

func test_lets_standing_decide_how_the_camp_remembers_him() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	s["meters"]["standing"] = 20.0
	check(Endings.ending_notes(s)[1].contains("MARSHAL REMEMBERS"), "20: the marshal")
	s["meters"]["standing"] = Config.STORY.STANDING.FAIR
	check(Endings.ending_notes(s)[1].contains("MORE OR LESS"), "FAIR: more or less")
	s["meters"]["standing"] = 100.0
	check(Endings.ending_notes(s)[1].contains("FONDLY"), "100: fondly")

func test_shows_grace_the_forms_he_swore_to_in_the_telling_and_the_ending() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	s["meters"]["grace"] = Config.STORY.GRACE.HIGH
	check_eq(CampaignRules.grace_tier(s), "high")
	s["meters"]["grace"] = Config.STORY.GRACE.LOW
	check_eq(CampaignRules.grace_tier(s), "mid")
	s["meters"]["grace"] = 0.0
	check_eq(CampaignRules.grace_tier(s), "low")
	check(Endings.ending_notes(s)[0].contains("EVERYONE FORGAVE HIM"), "0: everyone forgave him")
	s["meters"]["grace"] = 100.0
	check(Endings.ending_notes(s)[0].contains("PROMISES NOBODY CHECKED"), "100: the promises nobody checked")
	check_eq(Endings.ending_notes(s).size(), 2)

# --- VG1 campaign data ------------------------------------------------------------------------------------------------

func test_has_the_eight_levels_in_order_with_their_titles() -> void:
	var numbers: Array = []
	var titles: Array = []
	for c: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		numbers.append(c.number)
		titles.append(c.title)
	check_eq(numbers, [1, 2, 3, 4, 5, 6, 7, 8], "CHAPTERS' numbers")
	check_eq(titles, Array(Titles.CHAPTER_TITLES), "their titles, CHAPTER_TITLES")
	check_eq(Titles.CHAPTER_TITLES[0], "The Greenzone")
	check_eq(Titles.CHAPTER_TITLES[7], "Back to the Greenzone")

## 'numbers sub-levels n.1, n.2 ... with unique ids (36, plus the 1.0 Green Zone walk)'.
func test_numbers_sub_levels_with_unique_ids() -> void:
	var ids: Array[String] = []
	var counts: Array = []
	for c: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		counts.append(c.sub_levels.size())
		for sub: CampaignTypes.SubLevelDef in c.sub_levels:
			ids.append(sub.id)
	var unique: Dictionary = {}
	for id: String in ids:
		unique[id] = true
	check_eq(unique.size(), ids.size(), "unique ids")
	check_eq(ids.size(), 37, "36 sub-levels and the 1.0 walk")
	check_eq(counts, [6, 3, 4, 3, 5, 3, 9, 4], "sub-levels per level")
	check_eq(ids[0], "1.0")
	check_eq(Chapters.CHAPTERS[0].sub_levels[0].green_zone, 1, "1.0 is the Green Zone walk")
	for c: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		var k: int = 0
		for sub: CampaignTypes.SubLevelDef in c.sub_levels:
			if sub.green_zone != 0:
				continue
			k += 1
			check_eq(sub.id, "%d.%d" % [c.number, k], "numbered in order")
	# findSubLevel('7.3')?.chapter.number is 7.
	var found: Variant = Chapters.find_sub_level("7.3")
	check(found != null and (found["chapter"] as CampaignTypes.ChapterDef).number == 7, "7.3 is in level 7")
	check_eq(Chapters.find_sub_level("9.1"), null)

## 'gives every sub-level a script, a "what happens" and a source'.
func test_gives_every_sub_level_a_script_a_what_happens_and_a_source() -> void:
	for c: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		check(str(c.professor["text"]).length() > 10, "level %d: the Professor's aside" % c.number)
		check(StoryMaps.THEMES.has(c.theme), "level %d: its theme" % c.number)
		for sub: CampaignTypes.SubLevelDef in c.sub_levels:
			check_eq(sub.happens, sub.happens.to_upper(), sub.id)
			check(sub.source.length() > 5, sub.id)
			if sub.green_zone != 0:
				continue
			var steps: Array[Step] = sub.script_fn.call()
			check(steps.size() > 1, sub.id)
			# Scripts are rebuilt every time they are played.
			var again: Array[Step] = sub.script_fn.call()
			check(not is_same(again, steps) and again.size() == steps.size() and not is_same(again[0], steps[0]), sub.id)

## "a game that cannot be lost earns less when played roughly, never nothing (mini()'s `rough`)": every mini() that pays
## when won and has no `lost` pays a `rough` of half each meter, rounded up, and the rest the same; the games found are
## the TS's list ('4.2', '5.2', '6.2', '7.7'), and the letter (5.4) is the one mini() with empty options.
func test_a_game_that_cannot_be_lost_earns_less_when_played_roughly_never_nothing() -> void:
	const METERS: Array[String] = ["sentiment", "supervillained", "grace", "standing"]
	var found: Array[String] = []
	var letters: int = 0
	for c: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		for s: CampaignTypes.SubLevelDef in c.sub_levels:
			if s.green_zone != 0:
				continue
			var steps: Array[Step] = s.script_fn.call()
			for step: Step in steps:
				var o: Variant = MiniGame.mini_options_of(step)
				if s.id == "5.4" and o != null:
					# The letter pays by how the whole of it reads, inside LetterGame, not by mini()'s won / rough.
					check_eq(o, {}, "5.4")
					letters += 1
					continue
				if o == null or not WalkStep._truthy((o as Dictionary).get("won")) or WalkStep._truthy((o as Dictionary).get("lost")):
					continue
				found.append(s.id)
				var won: Dictionary = o["won"]
				check((o as Dictionary).get("rough") != null, s.id)
				var rough: Dictionary = (o as Dictionary).get("rough", {})
				var meters: Callable = func(fx: Dictionary) -> Array[String]:
					var out: Array[String] = []
					for k: String in METERS:
						if fx.get(k) != null:
							out.append(k)
					return out
				var won_meters: Array[String] = meters.call(won)
				check_eq(meters.call(rough), won_meters, s.id)
				check(won_meters.size() > 0, s.id)
				for k: String in won_meters:
					check(float(rough[k]) > 0, "%s %s" % [s.id, k])
					check(float(rough[k]) < float(won[k]), "%s %s" % [s.id, k])
					# Half, rounded up.
					check_eq(float(rough[k]), ceilf(float(won[k]) / 2), "%s %s" % [s.id, k])
				var rest: Callable = func(fx: Dictionary) -> Dictionary:
					var out: Dictionary = {}
					for k: Variant in fx:
						if not METERS.has(str(k)):
							out[k] = fx[k]
					return out
				check_eq(rest.call(rough), rest.call(won), s.id)
	check_eq(found, ["4.2", "5.2", "6.2", "7.7"] as Array[String], "the games that cannot be lost")
	check_eq(letters, 1, "the letter (5.4)")


func test_parses_every_story_map_and_its_theme() -> void:
	for key: String in StoryMaps.STORY_MAPS:
		var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
		var m: Level.LevelData = Level.parse_ascii_map(Array(def.rows), def.base, false)
		check_eq(m.width, def.rows[0].length(), key)
		check(StoryMaps.THEMES.has(def.theme), key + ": its theme")

## 'turns every marvel the dream can award into an object at home (8.2)'.
func test_turns_every_marvel_the_dream_can_award_into_an_object_at_home_8_2() -> void:
	# The marvels the chapters award (the TS reads every chapter file's source with /marvel: '...'/): each known.
	var awarded: Array[String] = _marvels_awarded()
	check(awarded.size() > 10, "more than ten (%d)" % awarded.size())
	for m: String in awarded:
		check(Home.KNOWN_MARVELS.has(m), m)
	var first_award: Array[String] = awarded.duplicate()
	awarded.erase(ADDED_MARVEL)
	check(awarded.has("THE PALACE OF THE LION'S MOUTH"), "the palace is awarded")
	check(awarded.has("AN EMPTY PEDESTAL"), "the pedestal is awarded")
	check_eq(Home.home_object("THE HIPPODROME"), "THE RUG (IT IS A RACETRACK)")
	check_eq(Home.home_object("AN EMPTY PEDESTAL"), "AN EMPTY SPOT ON THE SHELF")
	check_eq(Home.home_object("THE MOON"), "A SOUVENIR OF MOON")
	# The TS's Set in its order (the files read in turn, ch1 to ch8 first): level 3's three ships (3.1), the fleet
	# leaving Venice (4.1), then level 7's: the walls, the roofs and the domes (7.1), the palace, Hercules, the column and
	# the lamp (7.4), the great church and the Hippodrome (7.8), the pedestal (7.9). Levels 5 and 6 award none; level 8's
	# study spots (8.2) name four of level 7's again (the TS's regex reads them too), so they add none.
	check_eq(awarded, ["THE HORSE TRANSPORTS", "THE GALLEYS", "THE GREAT SHIPS", "THE FLEET LEAVING VENICE",
		"THE GREAT WALLS", "THE CITY OF ROOFS", "THE GOLDEN DOMES", "THE PALACE OF THE LION'S MOUTH", "THE BRONZE HERCULES",
		"THE CARVED COLUMN", "A LAMP IN A COURTYARD", "THE GREAT CHURCH", "THE HIPPODROME", "AN EMPTY PEDESTAL"] as Array[String],
		"the TS's set, in its order")
	check(first_award.has(ADDED_MARVEL), "and the bread of 7.4")
	check_eq(Home.home_object(ADDED_MARVEL), "HIS OWN BOWL (IT IS ALWAYS FULL)")
	check(Ch8.CITY_MARVELS.has(ADDED_MARVEL), "a marvel of the city, told of in 8.2")
	var ch8: Array[String] = _marvels_in(FileAccess.get_file_as_string(CHAPTERS_DIR + "ch8.gd"))
	check_eq(ch8, ["THE CARVED COLUMN", "THE GOLDEN DOMES", "THE HIPPODROME", "A LAMP IN A COURTYARD"] as Array[String],
		"ch8.gd's study spots")
	var spots: Array[String] = []
	for spot: Dictionary in Ch8.STUDY_SPOTS:
		spots.append(spot["marvel"])
	check_eq(spots, ch8, "Ch8.STUDY_SPOTS' marvels")
	# Every level's file is among those read.
	var files: Array[String] = _chapter_files()
	for n: int in range(1, 9):
		check(files.has("ch%d.gd" % n), "ch%d.gd read" % n)

## The port's chapters' folder (the TS's 'src/content/campaign/chapters').
const CHAPTERS_DIR: String = "res://src/content/campaign/chapters/"

## The GDScript files of the chapters' folder, as the TS's readdirSync lists its own (sorted by name; the `.uid` files
## Godot writes beside them left out).
static func _chapter_files() -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(CHAPTERS_DIR):
		if f.ends_with(".gd"):
			out.append(f)
	out.sort()
	return out

## The marvels a source awards, once each in source order (the TS's /marvel: (?:'([^']+)'|"([^"]+)")/g; in the port an
## Effects' or a spot's `"marvel": "..."`).
static func _marvels_in(src: String) -> Array[String]:
	var re: RegEx = RegEx.create_from_string("\"marvel\": \"([^\"]+)\"")
	var out: Array[String] = []
	for m: RegExMatch in re.search_all(src):
		if not out.has(m.get_string(1)):
			out.append(m.get_string(1))
	return out

## The marvels the chapters' folder awards, once each, file by file (the TS's Set over readdirSync).
static func _marvels_awarded() -> Array[String]:
	var out: Array[String] = []
	for f: String in _chapter_files():
		for m: String in _marvels_in(FileAccess.get_file_as_string(CHAPTERS_DIR + f)):
			if not out.has(m):
				out.append(m)
	return out


# --- saves from before the Fourth Crusade rewrite (version 1) ---------------------------------------------------------

## A version-1 save (the anthology dream) as the game wrote it: storage key and JSON shape.
static func _v1_save(over: Dictionary = {}) -> Dictionary:
	var s: Dictionary = {
		"version": 1.0,
		"completed": ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "2.4", "2.5", "3.1", "6.4", "7.8"],
		"meters": {"commozione": 55.0, "supervillain": 70.0, "grace": 30.0, "standing": 80.0},
		"flags": {"pawOffered": true, "longWay": false, "santinaBall": "kept", "reenacted": true, "oath": "enforced",
			"blackHole24": true},
		"book": {
			"marvels": ["THE DROMONS", "THE HERMIT"],
			"items": ["A RELIC"],
			"values": ["Forms matter"],
			"remembered": ["THERE WAS A GATE, AND IT WAS A CHIHUAHUA.", "THERE WAS A FALCON, AND IT WAS A KING."],
			"shards": ["A FLEET BOUGHT ON CREDIT", "A SHARD OF HATTIN"],
		},
		"abilities": ["cross", "knight", "sermon"],
		"coins": 17.0,
		"playTime": 3600.0,
		"savedAt": 1700000000000.0,
	}
	s.merge(over, true)
	return s

func test_keeps_the_walk_and_the_unchanged_neighborhood_scenes_and_starts_the_dream_again_at_1_1() -> void:
	var s: Dictionary = CampaignSave.migrate_v1(_v1_save())
	check_bits(s["version"], CampaignModel.STORY_VERSION)
	check_eq(s["completed"], ["1.0", "1.2", "1.3", "1.4"])
	check_eq(s["flags"], {"pawOffered": true, "longWay": false, "santinaBall": "kept"})
	check_eq(s["book"]["shards"], ["A FLEET BOUGHT ON CREDIT"])
	check_eq(s["book"]["remembered"], ["THERE WAS A GATE, AND IT WAS A CHIHUAHUA."])
	check_eq(s["book"]["marvels"], [])
	check_eq(s["book"]["items"], [])
	check_eq(s["book"]["values"], [])
	check_bits(s["coins"], 17.0)
	check_bits(s["playTime"], 3600.0)
	check_bits(s["savedAt"], 1700000000000.0)
	check_eq(s["notice"], "dream-rewritten")

func test_resets_the_meters_and_the_costume_the_rag_cross_and_the_armour_are_earned_again() -> void:
	var s: Dictionary = CampaignSave.migrate_v1(_v1_save())
	check_eq(s["abilities"], [])
	# The kept 1.3 choice (offering the paw) keeps its own small cost.
	var want: Dictionary = CampaignRules.METER_START.duplicate()
	want["supervillained"] = float(CampaignRules.METER_START["supervillained"]) - 3.0
	_same(s["meters"], want)
	_same(CampaignSave.migrate_v1(_v1_save({"flags": {}}))["meters"], CampaignRules.METER_START)
	check_eq(CampaignRules.ending(s), "alpha")

func test_says_nothing_when_no_played_scene_is_lost() -> void:
	check_eq(CampaignSave.migrate_v1(_v1_save({"completed": ["1.0", "1.2"]}))["notice"], null)
	var empty: Dictionary = CampaignSave.migrate_v1(_v1_save({"completed": []}))
	check_eq(empty["notice"], null)
	check_eq(empty["completed"], [])
	check_eq(empty["flags"], {})

func test_counts_the_green_zone_walk_1_0_as_done_in_saves_made_before_it_became_part_of_the_story() -> void:
	check_eq(CampaignSave.migrate_v1(_v1_save({"completed": ["1.1", "1.2"]}))["completed"], ["1.0", "1.2"])

func test_v1_survives_damaged_saves() -> void:
	var s: Dictionary = CampaignSave.migrate_v1({"version": 1.0, "completed": "nope", "coins": -4.0, "playTime": NAN})
	check_eq(s["completed"], [])
	check_bits(s["coins"], 0.0)
	check_bits(s["playTime"], 0.0)

func test_migrates_once_on_load_keeps_the_old_save_aside_untouched_and_remembers_the_notice_until_it_is_shown() -> void:
	CampaignCases.begin()
	var raw: Dictionary = _v1_save()
	CampaignCases.put("story", JsJson.stringify(raw))
	var s: Dictionary = CampaignSave.load_campaign()
	check_bits(s["version"], 3.0)
	# Version 3 rewrote 1.2 and 1.4 again: only the walk and the bowl stay played.
	check_eq(s["completed"], ["1.0", "1.3"])
	check_eq(s["flags"], {"pawOffered": true, "longWay": false})
	check_eq(s["book"]["shards"], [])
	check_eq(s["book"]["remembered"], [])
	_same(CampaignCases.parsed(CampaignSave.V1_BACKUP_KEY), raw)
	check_bits(CampaignCases.parsed("story")["version"], 3.0)
	# Loading again neither migrates again nor overwrites the backup.
	_same(CampaignSave.load_campaign(), s)
	check_eq(CampaignSave.load_campaign()["notice"], "dream-rewritten")
	# The flow clears the notice once it has shown it.
	s["notice"] = null
	CampaignSave.save_campaign(s)
	check_eq(CampaignSave.load_campaign()["notice"], null)
	_same(CampaignCases.parsed(CampaignSave.V1_BACKUP_KEY), raw)
	CampaignCases.end()

func test_still_says_the_story_changed_when_only_1_2_or_1_4_which_version_3_rewrote_again_are_lost() -> void:
	CampaignCases.begin()
	CampaignCases.put("story", JsJson.stringify(_v1_save({"completed": ["1.0", "1.2", "1.3", "1.4"]})))
	var s: Dictionary = CampaignSave.load_campaign()
	check_eq(s["completed"], ["1.0", "1.3"])
	check_eq(s["notice"], "dream-rewritten")
	CampaignCases.end()

# --- saves from before Level 1 was rewritten (version 2) --------------------------------------------------------------

## A version-2 save (the Fourth Crusade dream, before Level 1 was rewritten), as the game wrote it, in level 4.
static func _v2_save(over: Dictionary = {}) -> Dictionary:
	var s: Dictionary = {
		"version": 2.0,
		"completed": ["1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "2.4", "3.1", "3.2", "3.3", "3.4", "4.1"],
		"meters": {"commozione": 33.0, "supervillain": 41.0, "grace": 64.0, "standing": 47.0},
		"flags": {"pawOffered": true, "longWay": true, "santinaBall": "performed", "comradeship": true, "oath": "enforced"},
		"book": {
			"marvels": ["THE GALLEYS"],
			"items": ["MERAVIGLIA, THE BOOK OF MARVELS", "A SWORD"],
			"values": ["Comradeship"],
			"remembered": ["THERE WAS A BUCKET, AND IT FELT LIKE A HELMET.", "AND A DOG DREAMS LECTURES.",
				"THERE WAS A GATE, AND IT WAS A CHIHUAHUA.", "THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY.",
				"THERE WAS A GATE, AND I WAS MAGNIFICENT AT IT.", "THERE WAS A RAG, AND IT WAS A CROSS, AND NOBODY LOOKED.",
				"THERE WERE SHIPS, AND THEY WERE OWED."],
			"shards": ["A FLEET BOUGHT ON CREDIT", "A KNIGHT WHO KEPT WALKING", "A CITY SEEN FROM ITS WALLS"],
		},
		"abilities": ["cross", "knight"],
		"coins": 21.0,
		"playTime": 5400.0,
		"savedAt": 1750000000000.0,
		"notice": null,
	}
	s.merge(over, true)
	return s

const V2_KEPT: Array = ["1.0", "1.1", "1.3", "2.1", "2.2", "2.3", "2.4", "3.1", "3.2", "3.3", "3.4", "4.1"]

func test_renames_the_meters_and_the_book_keeps_the_dream_and_replays_1_2_1_4_and_1_5() -> void:
	var s: Dictionary = CampaignSave.migrate_v2(_v2_save())
	check_bits(s["version"], CampaignModel.STORY_VERSION)
	_same(s["meters"], {"sentiment": 33.0, "supervillained": 41.0, "grace": 64.0, "standing": 47.0})
	check_eq(s["completed"], V2_KEPT)
	check_eq(s["flags"], {"pawOffered": true, "longWay": true, "comradeship": true, "oath": "enforced"})
	check_eq(s["book"]["items"], ["THE WONDERS BOOK", "A SWORD"])
	check_eq(s["book"]["marvels"], ["THE GALLEYS"])
	check_eq(s["book"]["values"], ["Comradeship"])
	check_eq(s["book"]["shards"], [])
	check_eq(s["book"]["remembered"], ["THERE WAS A BUCKET, AND IT FELT LIKE A HELMET.",
		"THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY.", "THERE WERE SHIPS, AND THEY WERE OWED."])
	# The rag cross is gone (the dream dresses him); the arms of 2.3 stay.
	check_eq(s["abilities"], ["knight"])
	_same([s["coins"], s["playTime"], s["savedAt"]], [21.0, 5400.0, 1750000000000.0])
	check_eq(s["notice"], "level1-rewritten")

func test_holds_supervillained_under_100_while_the_dream_is_unfinished_not_after_it() -> void:
	check_bits(CampaignSave.migrate_v2(_v2_save({"meters": {"supervillain": 100.0}}))["meters"]["supervillained"], DREAM_CAP)
	var done: Dictionary = CampaignSave.migrate_v2(_v2_save({"completed": ["1.0", "7.9", "8.1"], "meters": {"supervillain": 100.0}}))
	check_bits(done["meters"]["supervillained"], 100.0)
	check_bits(done["meters"]["sentiment"], float(CampaignRules.METER_START["sentiment"]))

func test_drops_the_rag_cross_the_old_8_2_gave_back_and_keeps_the_other_things_he_brought_home() -> void:
	var completed: Array = V2_KEPT.duplicate()
	completed.append_array(["7.9", "8.1", "8.2"])
	var s: Dictionary = CampaignSave.migrate_v2(_v2_save({"completed": completed,
		"book": {"items": ["MERAVIGLIA, THE BOOK OF MARVELS", "THE RAG CROSS", "A DRAWING OF THE BOWL"]}}))
	check_eq(s["book"]["items"], ["THE WONDERS BOOK", "A DRAWING OF THE BOWL"])
	check((s["completed"] as Array).has("8.2"), "8.2 stays done")

func test_says_nothing_when_no_played_scene_is_replayed_and_keeps_a_notice_not_shown_yet() -> void:
	check_eq(CampaignSave.migrate_v2(_v2_save({"completed": ["1.0", "1.1"]}))["notice"], null)
	check_eq(CampaignSave.migrate_v2(_v2_save({"notice": "dream-rewritten"}))["notice"], "dream-rewritten")

func test_v2_survives_damaged_saves() -> void:
	var s: Dictionary = CampaignSave.migrate_v2({"version": 2.0, "completed": "nope",
		"meters": {"commozione": "x", "supervillain": -5.0}, "abilities": 7.0, "coins": -4.0, "playTime": NAN})
	check_eq(s["completed"], [])
	var want: Dictionary = CampaignRules.METER_START.duplicate()
	want["supervillained"] = 0.0
	_same(s["meters"], want)
	check_eq(s["abilities"], [])
	_same([s["coins"], s["playTime"]], [0.0, 0.0])

func test_v2_migrates_once_on_load_and_keeps_the_old_save_aside_untouched() -> void:
	CampaignCases.begin()
	var raw: Dictionary = _v2_save()
	CampaignCases.put("story", JsJson.stringify(raw))
	var s: Dictionary = CampaignSave.load_campaign()
	check_eq(s["completed"], V2_KEPT)
	_same(CampaignCases.parsed(CampaignSave.V2_BACKUP_KEY), raw)
	check_bits(CampaignCases.parsed("story")["version"], 3.0)
	_same(CampaignSave.load_campaign(), s)
	check_eq(CampaignSave.load_campaign()["notice"], "level1-rewritten")
	s["notice"] = null
	CampaignSave.save_campaign(s)
	check_eq(CampaignSave.load_campaign()["notice"], null)
	CampaignCases.end()

# --- saved stories ----------------------------------------------------------------------------------------------------

func test_round_trips_a_version_3_save_and_ignores_unknown_versions() -> void:
	CampaignCases.begin()
	var s: Dictionary = CampaignRules.new_campaign()
	s["completed"] = ["1.0", "1.1", "2.1"]
	CampaignRules.apply_effects(s, {"unlock": "knight", "marvel": "THE GALLEYS", "flags": {"comradeship": true}})
	CampaignSave.save_campaign(s)
	var back: Dictionary = CampaignSave.load_campaign()
	check_eq(back["completed"], ["1.0", "1.1", "2.1"])
	check_eq(back["abilities"], ["knight"])
	check_eq(back["book"]["marvels"], ["THE GALLEYS"])
	check_eq(back["flags"]["comradeship"], true)
	check_eq(back["notice"], null)
	CampaignCases.put("story", JsJson.stringify({"version": 99.0, "completed": ["1.0"]}))
	check_eq(CampaignSave.load_campaign()["completed"], [])
	CampaignCases.end()

func test_keeps_a_save_it_does_not_know_a_newer_game_aside_untouched_before_starting_afresh() -> void:
	CampaignCases.begin()
	var newer: Dictionary = {"version": 99.0, "completed": ["1.0", "1.1", "9.9"], "meters": {"resolve": 12.0}, "playTime": 7200.0}
	CampaignCases.put("story", JsJson.stringify(newer))
	var s: Dictionary = CampaignSave.load_campaign()
	_same(s, CampaignRules.new_campaign())
	_same(CampaignCases.parsed(CampaignSave.UNKNOWN_BACKUP_KEY), newer)
	# The fresh campaign is saved over it; the backup stays.
	CampaignSave.save_campaign(s)
	check_bits(CampaignCases.parsed("story")["version"], CampaignModel.STORY_VERSION)
	check_eq(CampaignSave.load_campaign()["completed"], [])
	_same(CampaignCases.parsed(CampaignSave.UNKNOWN_BACKUP_KEY), newer)
	CampaignCases.end()

func test_keeps_the_first_unknown_save_a_later_one_does_not_overwrite_the_backup() -> void:
	CampaignCases.begin()
	var first: Dictionary = {"version": 99.0, "completed": ["1.0", "1.1"]}
	CampaignCases.put("story", JsJson.stringify(first))
	CampaignSave.load_campaign()
	# A damaged save with no version at all is not known either.
	CampaignCases.put("story", JsJson.stringify({"completed": ["1.0"], "coins": 3.0}))
	check_eq(CampaignSave.load_campaign()["completed"], [])
	CampaignCases.put("story", JsJson.stringify({"version": "2", "completed": ["1.0"]}))
	check_eq(CampaignSave.load_campaign()["completed"], [])
	_same(CampaignCases.parsed(CampaignSave.UNKNOWN_BACKUP_KEY), first)
	CampaignCases.end()

func test_keeps_a_damaged_save_aside_too_no_version_or_a_version_that_is_not_a_number() -> void:
	var no_version: Dictionary = {"completed": ["1.0", "1.1"], "coins": 3.0}
	CampaignCases.begin()
	CampaignCases.put("story", JsJson.stringify(no_version))
	_same(CampaignSave.load_campaign(), CampaignRules.new_campaign())
	_same(CampaignCases.parsed(CampaignSave.UNKNOWN_BACKUP_KEY), no_version)
	var text_version: Dictionary = {"version": "2", "completed": ["1.0"]}
	CampaignCases.begin()
	CampaignCases.put("story", JsJson.stringify(text_version))
	check_eq(CampaignSave.load_campaign()["completed"], [])
	_same(CampaignCases.parsed(CampaignSave.UNKNOWN_BACKUP_KEY), text_version)
	CampaignCases.end()

func test_keeps_nothing_aside_for_an_empty_storage_or_for_the_saves_it_knows() -> void:
	CampaignCases.begin()
	_same(CampaignSave.load_campaign(), CampaignRules.new_campaign())
	check_eq(CampaignCases.keys().size(), 0)
	var s: Dictionary = CampaignRules.new_campaign()
	s["completed"] = ["1.0"]
	CampaignSave.save_campaign(s)
	check_eq(CampaignSave.load_campaign()["completed"], ["1.0"])
	CampaignCases.put("story", JsJson.stringify(_v1_save()))
	check_eq(CampaignSave.load_campaign()["completed"], ["1.0", "1.3"])
	CampaignCases.put("story", JsJson.stringify(_v2_save()))
	check_eq(CampaignSave.load_campaign()["completed"], V2_KEPT)
	check(not CampaignCases.keys().has(CampaignSave.UNKNOWN_BACKUP_KEY), "no unknown backup")
	CampaignCases.end()

# --- attempts at a sub-level (RESTART SCENE, QUIT TO TITLE, SKIP SCENE) -----------------------------------------------

## What one attempt at 6.1 does: the feeling fades, he shares his half loaf (a costly choice).
static func _play_share_the_loaf(attempt: Dictionary, seconds: float) -> void:
	CampaignRules.fade_sentiment(attempt, 6.0)
	CampaignRules.spend(attempt, "sentiment", 10.0)
	CampaignRules.apply_effects(attempt, {"supervillained": 8.0, "value": "Comradeship", "flags": {"comradeship": true}})
	attempt["playTime"] = float(attempt["playTime"]) + seconds

func test_leaves_the_campaign_untouched_until_the_scene_is_finished() -> void:
	var campaign: Dictionary = CampaignRules.new_campaign()
	campaign["meters"]["sentiment"] = 40.0
	var attempt: Dictionary = CampaignSave.begin_attempt(campaign)
	_play_share_the_loaf(attempt, 30.0)
	var want: Dictionary = CampaignRules.METER_START.duplicate()
	want["sentiment"] = 40.0
	_same(campaign["meters"], want)
	check_eq(campaign["flags"], {})
	check_eq(campaign["book"]["values"], [])

func test_counts_a_restarted_scene_once_the_choices_the_cost_and_the_fade_of_the_attempt_that_finishes() -> void:
	var campaign: Dictionary = CampaignRules.new_campaign()
	campaign["meters"]["sentiment"] = 40.0
	var once: Dictionary = CampaignSave.begin_attempt(campaign)
	_play_share_the_loaf(once, 30.0)

	# First attempt abandoned half way (RESTART SCENE), then played to the end.
	var first: Dictionary = CampaignSave.begin_attempt(campaign)
	_play_share_the_loaf(first, 20.0)
	CampaignSave.keep_attempt_time(campaign, first)
	var second: Dictionary = CampaignSave.begin_attempt(campaign)
	_play_share_the_loaf(second, 10.0)
	campaign = second # finished: the attempt becomes the campaign

	_same(campaign["meters"], once["meters"])
	check_eq(campaign["book"]["values"], ["Comradeship"])
	check_bits(campaign["playTime"], 30.0) # both attempts' time is played time

func test_keeps_only_the_time_played_when_an_attempt_is_abandoned_never_less_than_what_was_saved() -> void:
	var campaign: Dictionary = CampaignRules.new_campaign()
	campaign["playTime"] = 100.0
	var attempt: Dictionary = CampaignSave.begin_attempt(campaign)
	_play_share_the_loaf(attempt, 12.0)
	CampaignSave.keep_attempt_time(campaign, attempt)
	check_bits(campaign["playTime"], 112.0)
	_same(campaign["meters"], CampaignRules.METER_START)
	CampaignSave.keep_attempt_time(campaign, CampaignRules.new_campaign())
	check_bits(campaign["playTime"], 112.0)

func test_plays_an_attempt_on_its_own_copy_nested_book_lists_and_flags_are_not_shared() -> void:
	var campaign: Dictionary = CampaignRules.new_campaign()
	CampaignRules.apply_effects(campaign, {"marvel": "THE GALLEYS"})
	var attempt: Dictionary = CampaignSave.begin_attempt(campaign)
	CampaignRules.apply_effects(attempt, {"marvel": "THE HORSES OF SAINT MARK", "flags": {"x": 1.0}})
	check_eq(campaign["book"]["marvels"], ["THE GALLEYS"])
	check_eq(campaign["flags"], {})

# --- fixtures ---------------------------------------------------------------------------------------------------------

func test_new_campaign_matches_the_fixture() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	_same(s, Fixtures.load("campaign_rules/new_campaign"))
	# newCampaign's own key order (the save's).
	check_eq(CampaignCases.key_list(s), ["version", "completed", "meters", "flags", "book", "band", "kit", "belly",
		"abilities", "coins", "playTime", "savedAt", "notice"])
	check_eq(CampaignCases.key_list(s["meters"]), ["sentiment", "supervillained", "grace", "standing"])
	check_eq(CampaignCases.key_list(s["book"]), ["marvels", "items", "values", "remembered", "shards"])

func test_effect_sequences_match_the_fixture() -> void:
	var misses: Array[String] = []
	var steps: int = 0
	for c: Dictionary in Fixtures.load("campaign_rules/effects"):
		var s: Dictionary = (c["start"] as Dictionary).duplicate(true)
		for k: int in (c["steps"] as Array).size():
			var st: Dictionary = c["steps"][k]
			var result: Variant = null
			match str(st["op"]):
				"apply":
					result = Array(CampaignRules.apply_effects(s, st["fx"]))
				"complete":
					CampaignRules.mark_complete(s, st["id"])
				"spend":
					result = CampaignRules.spend(s, st["meter"], float(st["amount"]))
				"canSpend":
					result = CampaignRules.can_spend(s, st["meter"], float(st["amount"]))
				"fade":
					result = CampaignRules.fade_sentiment(s, float(st["chapter"]))
			var where: String = "%s, step %d (%s)" % [c["name"], k, st["op"]]
			var d: String = CampaignCases.diff(result, st.get("result"), where + " result")
			if d == "":
				d = CampaignCases.diff(s, st["state"], where + " state", true)
			if d != "":
				misses.append(d)
			steps += 1
	check(misses.is_empty(), "%d of %d steps differ, first: %s" % [misses.size(), steps, misses[0] if misses.size() else ""])
	check(steps > 60, "the sequences ran (%d steps)" % steps)

func test_meter_rules_over_a_grid_match_the_fixture() -> void:
	var f: Dictionary = Fixtures.load("campaign_rules/meters")
	var misses: Array[String] = []
	for c: Dictionary in f["grace"]:
		var s: Dictionary = _with_meters({"grace": c.get("grace"), "standing": c.get("standing")})
		_note(misses, CampaignCases.diff(CampaignRules.grace_tier(s), c["tier"], "graceTier %s" % str(c.get("grace"))))
		# The TS's sentences (StoryChaptersFixture.TS_NOTES): the branches held to the TS's grid; the live copy is
		# test_framing.gd's.
		_note(misses, CampaignCases.diff(Array(Endings.ending_notes(s, StoryChaptersFixture.TS_NOTES)), c["notes"],
			"endingNotes %s %s" % [str(c.get("grace")), str(c.get("standing"))]))
	for c: Dictionary in f["sv"]:
		var s: Dictionary = _with_meters({"supervillained": c.get("supervillained")})
		if c["done"]:
			s["completed"] = ["7.9"]
		var where: String = "supervillained %s, 7.9 %s" % [str(c.get("supervillained")), str(c["done"])]
		_note(misses, CampaignCases.diff(CampaignRules.supervillained_cap(s), c["cap"], where + " cap"))
		_note(misses, CampaignCases.diff(CampaignRules.can_leave_dream(s), c["leave"], where + " leave"))
		_note(misses, CampaignCases.diff(CampaignRules.dream_shortfall(s), c["short"], where + " short"))
		_note(misses, CampaignCases.diff(CampaignRules.unshakeable(s), c["unshakeable"], where + " unshakeable"))
	for c: Dictionary in f["oath"]:
		var s: Dictionary = CampaignRules.new_campaign()
		if c.has("oath"):
			s["flags"]["oath"] = c["oath"]
		_note(misses, CampaignCases.diff(CampaignRules.ending(s), c["ending"], "ending %s" % str(c.get("oath"))))
	for c: Dictionary in f["fade"]:
		var s: Dictionary = _with_meters({"sentiment": c.get("sentiment")})
		var where: String = "fade %s chapter %s" % [str(c.get("sentiment")), str(c["chapter"])]
		_note(misses, CampaignCases.diff(CampaignRules.fade_sentiment(s, float(c["chapter"])), c["lost"], where))
		_note(misses, CampaignCases.diff(s["meters"]["sentiment"], c["after"], where + " after"))
	for c: Dictionary in f["dream"]:
		_note(misses, CampaignCases.diff(CampaignRules.is_dream_chapter(float(c["chapter"])), c["dream"], "dream %s" % str(c["chapter"])))
	check(misses.is_empty(), "%d differ, first: %s" % [misses.size(), misses[0] if misses.size() else ""])

func test_clean_band_kit_and_belly_match_the_fixture() -> void:
	var f: Dictionary = Fixtures.load("campaign_rules/clean")
	var misses: Array[String] = []
	for c: Dictionary in f["band"]:
		_note(misses, CampaignCases.diff(CampaignBand.clean_band(c.get("raw")), c["out"], "cleanBand %s" % str(c.get("raw")), true))
	for c: Dictionary in f["kit"]:
		_note(misses, CampaignCases.diff(Kit.clean_kit(c.get("raw")), c["out"], "cleanKit %s" % str(c.get("raw")), true))
	for c: Dictionary in f["belly"]:
		_note(misses, CampaignCases.diff(Belly.clean_belly(c.get("raw")), c["out"], "cleanBelly %s" % str(c.get("raw")), true))
	check(misses.is_empty(), "%d differ, first: %s" % [misses.size(), misses[0] if misses.size() else ""])

func test_migrations_match_the_fixture() -> void:
	var f: Dictionary = Fixtures.load("campaign_rules/migrate")
	var misses: Array[String] = []
	var errors: int = 0
	for c: Dictionary in f["v1"]:
		var raw: Dictionary = (c["raw"] as Dictionary).duplicate(true)
		if c.has("error"):
			# The TS throws (V8's TypeError): the port logs its message and goes on (campaign_save.gd).
			var before: int = logged_errors.size()
			CampaignSave.migrate_v1(raw)
			var logged: Array[String] = logged_errors.slice(before)
			logged_errors.resize(before)
			errors += 1
			if logged.size() != 1 or not logged[0].contains(str(c["error"])):
				misses.append("migrateV1 %s: expected the error \"%s\", logged %s" % [str(c["raw"]), c["error"], str(logged)])
			continue
		_note(misses, CampaignCases.diff(CampaignSave.migrate_v1(raw), c["result"], "migrateV1 %s" % str(c["raw"]), true))
		_note(misses, CampaignCases.diff(raw, c["raw"], "migrateV1 leaves its input alone"))
	for c: Dictionary in f["v2"]:
		var raw: Dictionary = (c["raw"] as Dictionary).duplicate(true)
		_note(misses, CampaignCases.diff(CampaignSave.migrate_v2(raw), c["result"], "migrateV2 %s" % str(c["raw"]), true))
	for c: Dictionary in f["replay"]:
		var s: Dictionary = (c["state"] as Dictionary).duplicate(true)
		_note(misses, CampaignCases.diff(CampaignSave.replay_level1(s), c["result"], "replayLevel1 result"))
		_note(misses, CampaignCases.diff(s, c["after"], "replayLevel1 state", true))
	check(misses.is_empty(), "%d differ, first: %s" % [misses.size(), misses[0] if misses.size() else ""])
	check_eq(errors, 7, "the cases where the TS throws")

func test_load_campaign_matches_the_fixture_the_baselines_saves_included() -> void:
	var misses: Array[String] = []
	var n: int = 0
	for c: Dictionary in Fixtures.load("campaign_rules/load"):
		CampaignCases.begin()
		var before: Dictionary = c["before"]
		for k: String in before:
			CampaignCases.put(k, before[k])
		var where: String = "load %s" % str(before).left(120)
		if c.has("error"):
			var at: int = logged_errors.size()
			CampaignSave.load_campaign()
			var logged: Array[String] = logged_errors.slice(at)
			logged_errors.resize(at)
			if logged.size() != 1 or not logged[0].contains(str(c["error"])):
				misses.append("%s: expected the error \"%s\", logged %s" % [where, c["error"], str(logged)])
			# The backup was written before the TS threw; the port goes on (campaign_save.gd), so the story differs.
			_note(misses, CampaignCases.diff(CampaignCases.parsed(CampaignSave.V1_BACKUP_KEY),
				JsJson.parse(c["after"][CampaignSave.V1_BACKUP_KEY]), where + " backup", true))
			if CampaignCases.item(CampaignSave.V1_BACKUP_KEY) != c["after"][CampaignSave.V1_BACKUP_KEY]:
				misses.append("%s: the backup's text %s, expected %s" % [where, CampaignCases.item(CampaignSave.V1_BACKUP_KEY),
					c["after"][CampaignSave.V1_BACKUP_KEY]])
		else:
			_note(misses, CampaignCases.diff(CampaignSave.load_campaign(), c["loaded"], where + " loaded", true))
			var after: Dictionary = c["after"]
			var stored: Array[String] = CampaignCases.keys()
			var want_keys: Array[String] = []
			for k: String in after:
				want_keys.append(k)
			want_keys.sort()
			if stored != want_keys:
				misses.append("%s: items %s, expected %s" % [where, str(stored), str(want_keys)])
			for k: String in after:
				_note(misses, CampaignCases.diff(CampaignCases.parsed(k), JsJson.parse(after[k]), "%s item %s" % [where, k], true))
				# The text itself (JSON.stringify's: key order and number text).
				if CampaignCases.item(k) != after[k]:
					misses.append("%s item %s: the text %s, expected %s" % [where, k, CampaignCases.item(k), after[k]])
		CampaignCases.end()
		n += 1
	check(misses.is_empty(), "%d differ, first: %s" % [misses.size(), misses[0] if misses.size() else ""])
	check(n > 40, "the cases ran (%d)" % n)

func test_save_campaign_writes_the_ts_text() -> void:
	for c: Dictionary in Fixtures.load("campaign_rules/save"):
		CampaignCases.begin()
		var s: Dictionary = (c["state"] as Dictionary).duplicate(true)
		CampaignSave.save_campaign(s)
		check_eq(CampaignCases.item("story"), c["text"])
		check_bits(s["savedAt"], CampaignCases.FIXED_NOW)
		CampaignCases.end()

func test_reset_campaign_saves_a_fresh_campaign_on_the_clock() -> void:
	CampaignCases.begin()
	var s: Dictionary = CampaignSave.reset_campaign()
	var want: Dictionary = CampaignRules.new_campaign()
	want["savedAt"] = CampaignCases.FIXED_NOW
	_same(s, want)
	check_eq(CampaignCases.item("story"), JsJson.stringify(want))
	CampaignCases.end()

## `saveCampaign(state, now)`: a time given is the one saved; none is Date.now() (the injected clock, else the system's
## whole milliseconds).
func test_save_campaign_takes_the_time_given_else_the_clock() -> void:
	CampaignCases.begin()
	var s: Dictionary = CampaignRules.new_campaign()
	CampaignSave.save_campaign(s, 5.0)
	check_bits(s["savedAt"], 5.0)
	check_bits(CampaignCases.parsed("story")["savedAt"], 5.0)
	CampaignSave.save_campaign(s)
	check_bits(s["savedAt"], CampaignCases.FIXED_NOW)
	CampaignCases.end()
	var before: float = floorf(Time.get_unix_time_from_system() * 1000.0)
	var now: float = CampaignSave.date_now()
	var after: float = floorf(Time.get_unix_time_from_system() * 1000.0)
	check(now >= before and now <= after and now == floorf(now), "the system clock in whole ms (%s)" % str(now))

## The marvel 7.4's rework added (2026-12-24, "The bread seller's street"): the TS's lists do not know it.
const ADDED_MARVEL: String = "BREAD NOBODY PAID FOR"

func test_home_objects_match_the_fixture() -> void:
	var f: Dictionary = Fixtures.load("campaign_rules/home")
	check_eq(Array(Home.KNOWN_MARVELS).filter(func(m: String) -> bool: return m != ADDED_MARVEL), f["known"])
	for c: Dictionary in f["objects"]:
		check_eq(Home.home_object(c["marvel"]), c["object"], c["marvel"])

func test_progression_matches_the_fixture() -> void:
	var f: Dictionary = Fixtures.load("campaign_rules/progression")
	var chapters: Array[CampaignTypes.ChapterDef] = CampaignCases.chapters(f["chapters"])
	var ids: Array = f["ids"]
	var misses: Array[String] = []
	var errors: int = 0
	for c: Dictionary in f["states"]:
		var s: Dictionary = (c["state"] as Dictionary).duplicate(true)
		if c.has("error"):
			# The TS throws (V8's TypeError on a damaged save's list): the port logs its message and goes on.
			var at: int = logged_errors.size()
			Progression.progress_summary(s, chapters)
			var logged: Array[String] = logged_errors.slice(at)
			logged_errors.resize(at)
			errors += 1
			if logged.size() != 1 or not logged[0].contains(str(c["error"])):
				misses.append("%s: expected the error \"%s\", logged %s" % [c["name"], c["error"], str(logged)])
		else:
			var expected: Dictionary = c["summary"].duplicate()
			# The TS lost the sword and shield on skipping 2.3. Keep the fixture for everything else.
			if (s["completed"] as Array).has("2.3"):
				expected["costume"] = "knight"
			_note(misses, CampaignCases.diff(Progression.progress_summary(s, chapters), expected, "%s summary" % c["name"],
				true))
		for k: int in ids.size():
			var n: Variant = Progression.next_unfinished(s, chapters, ids[k])
			var got: Variant = null if n == null else [float((n["chapter"] as CampaignTypes.ChapterDef).number),
				(n["sub"] as CampaignTypes.SubLevelDef).id]
			_note(misses, CampaignCases.diff(got, c["next"][k], "%s nextUnfinished %s" % [c["name"], ids[k]]))
	check(misses.is_empty(), "%d differ, first: %s" % [misses.size(), misses[0] if misses.size() else ""])
	check_eq(errors, 5, "the cases where the TS throws")

## Godot-only: findSubLevel's index (the TS's `{ chapter, index }`), over the real chapters and over the progression
## fixture's (the TS's eight levels, swapped in and put back).
func test_find_sub_level_finds_the_index() -> void:
	for id: String in ["1.0", "1.3", "7.3", "8.1", "8.4"]:
		var found: Variant = Chapters.find_sub_level(id)
		check(found != null, id)
		if found == null:
			continue
		var ch: CampaignTypes.ChapterDef = found["chapter"]
		check_eq(ch.number, int(id.get_slice(".", 0)), id + ": its level")
		check_eq(ch.sub_levels[int(found["index"])].id, id, id + ": its index")
	# (A missing id fails a check here, not with a script error: the list swapped in below is always put back.)
	var last: Variant = Chapters.find_sub_level("8.4")
	check(last != null and int((last as Dictionary)["index"]) == 3, "8.4: the last of level 8")
	var second: Variant = Chapters.find_sub_level("8.2")
	check(second != null and is_same((second as Dictionary)["chapter"], Ch8.CH8), "8.2 is in Ch8.CH8")
	check_eq(Chapters.find_sub_level("8.5"), null)
	var saved: Array[CampaignTypes.ChapterDef] = Chapters.CHAPTERS
	Chapters.CHAPTERS = CampaignCases.chapters(Fixtures.load("campaign_rules/progression")["chapters"])
	var in_fixture: Variant = Chapters.find_sub_level("7.3")
	check(in_fixture != null and (in_fixture["chapter"] as CampaignTypes.ChapterDef).number == 7 and in_fixture["index"] == 2,
		"7.3")
	var first: Variant = Chapters.find_sub_level("1.0")
	check(first != null and int((first as Dictionary)["index"]) == 0, "1.0: index 0")
	check_eq(Chapters.find_sub_level("9.1"), null)
	Chapters.CHAPTERS = saved

# --- helpers ----------------------------------------------------------------------------------------------------------

static func _labels(changes: Array[Dictionary]) -> Array:
	var out: Array = []
	for c: Dictionary in changes:
		out.append(c["label"])
	return out

func _same(got: Variant, want: Variant) -> void:
	var d: String = CampaignCases.diff(got, want)
	if d != "":
		failures.append("%s: %s" % [current, d])

static func _note(misses: Array[String], d: String) -> void:
	if d != "":
		misses.append(d)

## A new campaign whose meters are the given ones (a missing value: JSON's null, which the fixture writes for undefined
## only where the dump's grid has null).
static func _with_meters(meters: Dictionary) -> Dictionary:
	var s: Dictionary = CampaignRules.new_campaign()
	for k: String in meters:
		s["meters"][k] = meters[k]
	return s


# --- the choices and the period words (story/steps/dialogue.gd, story/names.gd) ---------------------------------------

func test_locks_costly_choices_when_he_is_unmoved_and_shows_the_cost() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	s["meters"]["sentiment"] = 5.0
	var o: Dictionary = {"label": "WE DEFY YOU.", "cost": 10.0}
	check_eq(DialogueSteps.option_view(o, s), {"label": "WE DEFY YOU.", "locked": "TOO UNMOVED: NEEDS 10 SENTIMENT"}, "unmoved")
	s["meters"]["sentiment"] = 10.0
	check_eq(DialogueSteps.option_view(o, s), {"label": "WE DEFY YOU.  (-10 SENTIMENT)"}, "moved enough")
	check_eq(DialogueSteps.option_view({"label": "FREE"}, s), {"label": "FREE"}, "free")


func test_colours_whole_period_words_only_longest_first_as_the_line_is_typed() -> void:
	var line: String = "NOBODY SAYS CRUSADE, BROTHER. IT IS THE HOLY VOYAGE. AND WE ARE PILGRIMS."
	var words: Array = []
	for r: Array in Names.old_word_ranges(line):
		words.push_back(line.substr(int(r[0]), int(r[1]) - int(r[0])))
	check_eq(words, ["THE HOLY VOYAGE", "PILGRIMS"], "the ranges")
	# Not inside another word.
	check_eq(Names.old_word_ranges("UNROMANSLIKE LATINSKI").size(), 0, "inside a word")
	var all_spans: Array = Names.with_old_words(line, line.length(), "#fff")
	var joined: String = ""
	var coloured: Array = []
	for sp: Dictionary in all_spans:
		joined += String(sp["text"])
		if sp["color"] == Names.OLD_WORD_COLOR:
			coloured.push_back(sp["text"])
	check_eq(joined, line, "every letter once")
	check_eq(coloured, ["THE HOLY VOYAGE", "PILGRIMS"], "the coloured spans")
	# Half typed: the visible part of the word is already coloured.
	var cut: int = line.find("VOYAGE")
	var half: Array = Names.with_old_words(line, cut, "#fff")
	var half_text: String = ""
	for sp: Dictionary in half:
		half_text += String(sp["text"])
	check_eq(half_text, line.substr(0, cut), "half typed")
	check_eq(half[half.size() - 1], {"text": "THE HOLY ", "color": Names.OLD_WORD_COLOR}, "the word coloured as it is typed")


## 'every period word is spoken somewhere in the dream': the TS joins every file of the chapters' folder, `\\'` read as
## `'`, and looks for each word of OLD_WORDS; here every .gd of the port's folder, read the same way. Each word is also
## in the TS's chapters' uppercase literals (campaign/literals/ch1 to ch8: the TS speaks each one).
## Period words the dream no longer speaks, on purpose (SV-Bowl prompt 03: the kit's copy for 2.2 drops Fulk's THE GENERAL PASSAGE
## and the clerk's CRUCESIGNATI line; prompt 04: the kit's copy for 3.1 drops Pierre's DROMONS, for 3.2 the Marshal's A WEIGHT OF SILVER
## and OUR COMPANY, for 3.3 his OUTREMER; prompt 07: the kit's CUT of 6.2's cook, who told the marquis's guests twice, takes THE LOMBARD with
## it (the clue at the cook's feet says BONIFACE only); the words stay in `Names.OLD_WORDS`, coloured wherever one is written again; prompt 08: the kit's EDIT of 7.1's Niketas drops the calendar (THE YEAR 6711) and the shaving digression (THOSE OF THE WEST, BARBARIANS), and 7.2's guard roll call is a notice of three words; prompt 11: the kit's CUT of 7.9's division line takes LI RIKE HOMME and LI POVRE CHEVALIER with it: the
## remembered line, GOLD, THEN SILVER, THEN ME, carries it; whether the glossary keeps them is the owner's to decide).
const UNSPOKEN_ON_PURPOSE: Array[String] = ["THE GENERAL PASSAGE", "CRUCESIGNATI", "DROMONS", "A WEIGHT OF SILVER", "OUR COMPANY", "OUTREMER", "THE LOMBARD",
	"THOSE OF THE WEST", "BARBARIANS", "THE YEAR 6711", "LI RIKE HOMME", "LI POVRE CHEVALIER"]


func test_every_period_word_is_spoken_somewhere_in_the_dream() -> void:
	var all: String = ""
	var files: Array[String] = _chapter_files()
	for f: String in files:
		all += FileAccess.get_file_as_string(CHAPTERS_DIR + f) + "\n"
	all = all.replace("\\'", "'")
	check(files.size() >= 8, "the chapters' files read (%d)" % files.size())
	var ts: String = ""
	for n: int in range(1, 9):
		for e: Array in Fixtures.load("campaign/literals/ch%d" % n):
			ts += str(e[2]) + "\n"
	check(Names.OLD_WORDS.size() > 0, "the period words")
	for w: String in Names.OLD_WORDS:
		if UNSPOKEN_ON_PURPOSE.has(w):
			check(not all.contains(w), w + " is no longer spoken (named)")
			continue
		check(all.contains(w), w)
		check(ts.contains(w), w + " (the TS's literals)")


# --- the story cards (core/flow/story_cards.gd, ui/screens/story/story_card_layout.gd, phase 09) -----------------------

## tests/campaign.test.ts's it() over the eight levels of CHAPTERS (phase 09 ran it over StoryChaptersFixture's eight,
## godot/tests/story_chapters.gd, until the port listed them all; test_summary.gd checks the two are equal).
func test_no_story_card_ends_under_tap_to_continue_upright_or_sideways_it_fits_on_one_page_or_goes_on_over_two() -> void:
	# Every card StoryCardScene shows: the notices, each level's card and the Professor's aside,
	# every scene's card (first played and replayed) and both endings at the extremes of the meters.
	var cards: Array[Array] = [
		["the dream notice", StoryCards.notice_card("dream-rewritten")],
		["the Level 1 notice", StoryCards.notice_card("level1-rewritten")],
	]
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		cards.push_back(["level %d" % ch.number, StoryCards.level_card(ch)])
		cards.push_back(["level %d's Professor" % ch.number, StoryCards.professor_card(ch)])
		for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
			cards.push_back([sub.id, StoryCards.sub_level_card(ch, sub, false)])
			cards.push_back(["%s replayed" % sub.id, StoryCards.sub_level_card(ch, sub, true)])
		# SV-Bowl prompt 13: a level entered fresh at its first scene shows its opening over that scene's cue on one card
		# (level 1's first is the park's own page).
		if ch.number > 1:
			cards.push_back(["level %d's entry, over %s" % [ch.number, ch.sub_levels[0].id],
				StoryCards.sub_level_card(ch, ch.sub_levels[0], false, true)])
	for oath: String in ["enforced", "silent"]:
		for grace: float in [0.0, 100.0]:
			for standing: float in [0.0, 100.0]:
				var s: Dictionary = CampaignRules.new_campaign()
				s["flags"]["oath"] = oath
				# Object.assign(s.meters, { grace, standing, supervillained: 100 })
				s["meters"].merge({"grace": grace, "standing": standing, "supervillained": 100.0}, true)
				s["book"]["values"] = ["COMRADESHIP", "PHYSICAL COURAGE", "KEPT OATHS", "AN HONEST SHARE", "RESISTANCE"]
				var marvels: Array = []
				marvels.assign(Home.KNOWN_MARVELS)
				s["book"]["marvels"] = marvels
				cards.push_back(["%s ending, grace %s, standing %s" % [CampaignRules.ending(s), grace, standing],
					StoryCards.ending_card(s)])
	check_eq(cards.size(), 2 + 8 * 2 + 37 * 2 + 7 + 8, "every card")
	# Upright views (computeViewport): the narrowest and the widest at their shortest, the 4:3
	# tablet, the phones (16:9, the screenshots' 400 x 860 at 2x, 18:9, 19:9) and the tallest.
	var views: Array[Array] = [
		[192, 310],
		[270, 436],
		[211, 341],
		[216, 384],
		[200, 430],
		[216, 432],
		[216, 456],
		[192, 457],
	]
	var uc: Dictionary = StoryCardLayout.UPRIGHT_CARD
	var face_h: float = Manifest.SPRITES["professorFace"].h * 2
	var wrong: Array[String] = []
	for card: Array in cards:
		var name: String = card[0]
		# The pixel font (8 px a glyph, lines 8 px high) and the Professor's picture at 2x.
		var blocks: Array[StoryCardLayout.CardBlock] = StoryCardScene.upright_blocks(card[1], 8, 8, face_h)
		for v: Array in views:
			var w: float = v[0]
			var h: float = v[1]
			var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_upright_card(blocks, w, h)
			# Two pages at the most (today most scene cards on the two smallest views, 192 x 310 and
			# the 211 x 341 tablet; 7.7 replayed and the endings on more): a card that needs a third
			# has a text to shorten.
			if plan.pages.size() > 2:
				wrong.push_back("%s at %dx%d: %d pages" % [name, w, h, plan.pages.size()])
			var shown: Array[StoryCardLayout.CardPiece] = []
			for pv: Variant in plan.pages:
				for p: StoryCardLayout.CardPiece in (pv as Array[StoryCardLayout.CardPiece]):
					shown.push_back(p)
					var b: StoryCardLayout.CardBlock = blocks[p.block]
					var bottom: float = p.y + (p.lines.count * (b.long.line_h + b.long.line_gap) - b.long.line_gap
						if p.lines != null else float(b.height.call(p.width, false)))
					if p.y < float(uc["TOP"]) or bottom > h - float(uc["BOTTOM"]):
						wrong.push_back("%s at %dx%d: block %d from y %s to %s" % [name, w, h, p.block,
							JsNumber.to_str(p.y), JsNumber.to_str(bottom)])
			# Over pages, nothing is lost: each block shown whole once, or each of its lines once.
			for k: int in blocks.size():
				var cut: bool = false
				var count: float = 0.0
				var pieces: float = 0.0
				for p: StoryCardLayout.CardPiece in shown:
					if p.block == k:
						pieces += 1
						if p.lines != null:
							cut = true
							count += p.lines.count
				var got: float = count if cut else pieces
				var want: float = float(blocks[k].long.lines.call(w - float(uc["MARGIN"]) * 2)) if cut else 1.0
				if got != want:
					wrong.push_back("%s at %dx%d: block %d shows %s of %s" % [name, w, h, k, JsNumber.to_str(got),
						JsNumber.to_str(want)])
	check_eq(wrong, [] as Array[String], "upright")

	# Sideways (OPTIONS > LANDSCAPE: phones and the 4:3 tablet, computeViewport): every page within
	# the margins and above TAP TO CONTINUE, every block shown, a long text line by line once (the
	# left column of a side-by-side card is on every page).
	var sideways: Array[Array] = [
		[430, 200],
		[457, 206],
		[480, 216],
		[523, 235],
		[341, 211],
		[320, 198],
	]
	var sc: Dictionary = StoryCardLayout.SIDEWAYS_CARD
	for card: Array in cards:
		var name: String = card[0]
		var blocks: Array[StoryCardLayout.CardBlock] = StoryCardScene.sideways_blocks(card[1], 8, 8, face_h)
		for v: Array in sideways:
			var w: float = v[0]
			var h: float = v[1]
			var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_sideways_card(blocks, w, h)
			# Two pages at the most here too (today 69 of the 600 cards and views take two).
			if plan.pages.size() > 2:
				wrong.push_back("%s at %dx%d sideways: %d pages" % [name, w, h, plan.pages.size()])
			var shown: Array[StoryCardLayout.CardPiece] = []
			for pv: Variant in plan.pages:
				for p: StoryCardLayout.CardPiece in (pv as Array[StoryCardLayout.CardPiece]):
					shown.push_back(p)
					var b: StoryCardLayout.CardBlock = blocks[p.block]
					var bottom: float = p.y + (p.lines.count * (b.long.line_h + b.long.line_gap) - b.long.line_gap
						if p.lines != null else float(b.height.call(p.width, p.left)))
					if p.y < float(sc["TOP"]) or bottom > h - float(sc["BOTTOM"]):
						wrong.push_back("%s at %dx%d sideways: block %d from y %s to %s" % [name, w, h, p.block,
							JsNumber.to_str(p.y), JsNumber.to_str(bottom)])
					if p.x < float(sc["MARGIN"]) or p.x + p.width > w - float(sc["MARGIN"]):
						wrong.push_back("%s at %dx%d sideways: block %d from x %s to %s" % [name, w, h, p.block,
							JsNumber.to_str(p.x), JsNumber.to_str(p.x + p.width)])
			for k: int in blocks.size():
				var pieces: Array[StoryCardLayout.CardPiece] = []
				var cut: bool = false
				var left: bool = false
				var count: float = 0.0
				for p: StoryCardLayout.CardPiece in shown:
					if p.block == k:
						pieces.push_back(p)
						cut = cut or p.lines != null
						left = left or p.left
						if p.lines != null:
							count += p.lines.count
				var got: float = count if cut else float(pieces.size())
				var want: float = float(blocks[k].long.lines.call(pieces[0].width)) if cut \
					else float(plan.pages.size()) if left else 1.0
				if got != want:
					wrong.push_back("%s at %dx%d sideways: block %d shows %s of %s" % [name, w, h, k, JsNumber.to_str(got),
						JsNumber.to_str(want)])
	check_eq(wrong, [] as Array[String], "sideways")
