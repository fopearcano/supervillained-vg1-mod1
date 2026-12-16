extends TestCase
## Port of tests/band.test.ts (systems/campaign/band.gd, the band in core/state/campaign_save.gd): each it() as a
## test_* method; the TS's memory localStorage is a scratch storage (CampaignCases.begin / end).
## Fixture `campaign_rules/band` (scripts/godot/dump/campaign_rules.dump.ts): levelOf, isBandId, radiatorKnock, mergeBand
## and mergeKit over seeded pairs of finds, findInstrument / findPiece / strikeRadiator sequences, kitPiece of every id.

# --- the One-Dog Band -------------------------------------------------------------------------------------------------

func test_has_six_instruments_with_stable_ids_in_the_order_the_story_meets_them() -> void:
	check_eq(CampaignBand.BAND_IDS, ["echo-bucket", "squeak-pulley", "silver-trumpet", "last-chalk", "campaign-pot", "mail-rings"] as Array[String])
	var ids: Array[String] = []
	var scenes: Array[String] = []
	for i: CampaignBand.Instrument in CampaignBand.INSTRUMENTS:
		ids.append(i.id)
		scenes.append(i.scene)
	check_eq(ids, CampaignBand.BAND_IDS)
	check_eq(scenes, ["1.1", "3.1", "4.1", "5.5", "7.3", "7.7"] as Array[String])
	check_eq(CampaignBand.is_band_id("echo-bucket"), true)
	check_eq(CampaignBand.is_band_id("ECHO BUCKET"), false)
	check_eq(CampaignBand.is_band_id(3.0), false)

func test_a_new_campaign_starts_with_an_empty_band() -> void:
	check_eq(CampaignRules.new_campaign()["band"], {"found": [], "radiator": false})

func test_finding_twice_is_harmless_the_found_list_keeps_the_book_order() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	check_eq(CampaignBand.find_instrument(s, "mail-rings"), true)
	check_eq(CampaignBand.find_instrument(s, "echo-bucket"), true)
	check_eq(CampaignBand.find_instrument(s, "echo-bucket"), false)
	check_eq(s["band"]["found"], ["echo-bucket", "mail-rings"])
	check_eq(CampaignBand.strike_radiator(s), true)
	check_eq(CampaignBand.strike_radiator(s), false)

func test_touches_nothing_of_the_story_meters_flags_book_coins_completion() -> void:
	var s: Dictionary = CampaignRules.new_campaign()
	CampaignRules.apply_effects(s, {"sentiment": 5.0, "flags": {"santinaBall": "kept"}, "marvel": "THE GALLEYS"})
	var before: Dictionary = s.duplicate(true)
	for id: String in CampaignBand.BAND_IDS:
		CampaignBand.find_instrument(s, id)
	CampaignBand.strike_radiator(s)
	var rest: Dictionary = s.duplicate()
	rest["band"] = before["band"]
	_same(rest, before)

func test_unlocks_the_funk_loop_with_all_six_and_the_radiator_in_either_order() -> void:
	var radiator_first: Dictionary = CampaignRules.new_campaign()
	CampaignBand.strike_radiator(radiator_first)
	check_eq(CampaignBand.finale_unlocked(radiator_first["band"]), false)
	for id: String in CampaignBand.BAND_IDS.slice(0, 5):
		CampaignBand.find_instrument(radiator_first, id)
	check_eq(CampaignBand.finale_unlocked(radiator_first["band"]), false)
	CampaignBand.find_instrument(radiator_first, "mail-rings")
	check_eq(CampaignBand.band_complete(radiator_first["band"]), true)
	check_eq(CampaignBand.finale_unlocked(radiator_first["band"]), true)

	var band_first: Dictionary = CampaignRules.new_campaign()
	var reversed: Array[String] = CampaignBand.BAND_IDS.duplicate()
	reversed.reverse()
	for id: String in reversed:
		CampaignBand.find_instrument(band_first, id)
	check_eq(CampaignBand.band_complete(band_first["band"]), true)
	check_eq(CampaignBand.finale_unlocked(band_first["band"]), false)
	CampaignBand.strike_radiator(band_first)
	check_eq(CampaignBand.finale_unlocked(band_first["band"]), true)

func test_a_replay_merges_only_the_band_new_instruments_and_the_radiator_never_the_story() -> void:
	var saved: Dictionary = CampaignRules.new_campaign()
	saved["completed"] = ["1.0", "1.1", "2.1", "3.1", "8.2"]
	saved["flags"] = {"santinaBall": "kept", "drawing": "bowl"}
	saved["coins"] = 12.0
	CampaignBand.find_instrument(saved, "echo-bucket")
	var replay: Dictionary = CampaignSave.begin_attempt(saved)
	# The replay's own choices, meters, coins and book differ...
	CampaignRules.apply_effects(replay, {"sentiment": 30.0, "coins": 9.0, "flags": {"santinaBall": "given", "drawing": "ship"},
		"marvel": "THE GALLEYS"})
	# ...and it found the pulley (and the bucket again) and struck the radiator.
	CampaignBand.find_instrument(replay, "squeak-pulley")
	CampaignBand.find_instrument(replay, "echo-bucket")
	CampaignBand.strike_radiator(replay)
	var before: Dictionary = saved.duplicate(true)
	check_eq(CampaignBand.merge_band(saved, replay["band"]), ["squeak-pulley"])
	check_eq(saved["band"], {"found": ["echo-bucket", "squeak-pulley"], "radiator": true})
	var rest: Dictionary = saved.duplicate()
	rest["band"] = before["band"]
	_same(rest, before)
	# Merging again adds nothing; a replay that found nothing takes nothing away.
	check_eq(CampaignBand.merge_band(saved, replay["band"]), [])
	check_eq(CampaignBand.merge_band(saved, CampaignBand.new_band()), [])
	check_eq(saved["band"], {"found": ["echo-bucket", "squeak-pulley"], "radiator": true})

func test_the_radiator_struck_first_the_last_instrument_found_on_a_replay_the_loop_opens_at_once() -> void:
	var saved: Dictionary = CampaignRules.new_campaign()
	for id: String in CampaignBand.BAND_IDS:
		if id != "campaign-pot":
			CampaignBand.find_instrument(saved, id)
	CampaignBand.strike_radiator(saved)
	check_eq(CampaignBand.finale_unlocked(saved["band"]), false)
	var replay: Dictionary = CampaignSave.begin_attempt(saved)
	CampaignBand.find_instrument(replay, "campaign-pot")
	CampaignBand.merge_band(saved, replay["band"])
	check_eq(CampaignBand.finale_unlocked(saved["band"]), true)

func test_cleans_a_damaged_band_unknown_ids_dropped_duplicates_once_a_radiator_only_if_true() -> void:
	check_eq(CampaignBand.clean_band(null), {"found": [], "radiator": false})
	check_eq(CampaignBand.clean_band("x"), {"found": [], "radiator": false})
	check_eq(CampaignBand.clean_band({"found": "echo-bucket", "radiator": "yes"}), {"found": [], "radiator": false})
	check_eq(CampaignBand.clean_band({"found": ["mail-rings", "kazoo", "echo-bucket", "mail-rings", 7.0], "radiator": true}),
		{"found": ["echo-bucket", "mail-rings"], "radiator": true})

func test_knocks_the_radiator_a_little_unevenly_a_strike_per_rate_the_gaps_in_turn() -> void:
	var knock: Array[Dictionary] = CampaignBand.radiator_knock([1.0, 0.9, 1.1, 1.0], [0.2, 0.3])
	var want: Array = [[0.0, 1.0], [0.2, 0.9], [0.5, 1.1], [0.7, 1.0]]
	check_eq(knock.size(), want.size())
	for k: int in mini(knock.size(), want.size()):
		# expect.closeTo(at, 9): within 5e-10.
		check_abs(knock[k]["at"], want[k][0], 5e-10, "at %d" % k)
		check_bits(knock[k]["rate"], want[k][1])
	check_eq(CampaignBand.radiator_knock([1.0], []), [{"at": 0.0, "rate": 1.0}] as Array[Dictionary])
	# The knock as tuned: three strikes, never evenly spaced, quick enough to read as one knock.
	var k3: Array[Dictionary] = CampaignBand.radiator_knock(Config.STORY.BAND.KNOCK_RATES, Config.STORY.BAND.KNOCK_GAPS)
	check(k3.size() >= 3, "three strikes or more")
	var gaps: Dictionary = {}
	for i: int in range(1, k3.size()):
		gaps[JsMath.to_fixed(float(k3[i]["at"]) - float(k3[i - 1]["at"]), 3)] = true
	check(gaps.size() > 1, "not evenly spaced")
	check(float(k3[k3.size() - 1]["at"]) < Config.STORY.BAND.THING_ANIM + 0.2, "quick enough")

# --- the band in saves ------------------------------------------------------------------------------------------------

func test_a_version_3_save_from_before_the_band_opens_with_an_empty_band_and_keeps_its_progress() -> void:
	CampaignCases.begin()
	var old: Dictionary = CampaignRules.new_campaign()
	old.erase("band")
	old.merge({"completed": ["1.0", "1.1", "1.2", "2.1"], "coins": 7.0, "flags": {"santinaBall": "kept"},
		"savedAt": 1700000000000.0}, true)
	CampaignCases.put("story", JsJson.stringify(old))
	var s: Dictionary = CampaignSave.load_campaign()
	check_eq(s["band"], {"found": [], "radiator": false})
	check_eq(s["completed"], ["1.0", "1.1", "1.2", "2.1"])
	check_bits(s["coins"], 7.0)
	check_eq(s["flags"]["santinaBall"], "kept")
	CampaignCases.end()

func test_round_trips_the_band_a_damaged_band_in_storage_loads_clean() -> void:
	CampaignCases.begin()
	var s: Dictionary = CampaignRules.new_campaign()
	CampaignBand.find_instrument(s, "last-chalk")
	CampaignBand.strike_radiator(s)
	CampaignSave.save_campaign(s)
	check_eq(CampaignSave.load_campaign()["band"], {"found": ["last-chalk"], "radiator": true})
	var raw: Dictionary = CampaignCases.parsed("story")
	raw["band"] = {"found": ["last-chalk", "last-chalk", "theremin"], "radiator": 1.0}
	CampaignCases.put("story", JsJson.stringify(raw))
	check_eq(CampaignSave.load_campaign()["band"], {"found": ["last-chalk"], "radiator": false})
	CampaignCases.end()

# --- fixture ----------------------------------------------------------------------------------------------------------

func test_band_and_kit_rules_match_the_fixture() -> void:
	var f: Dictionary = Fixtures.load("campaign_rules/band")
	var misses: Array[String] = []
	for c: Dictionary in f["levelOf"]:
		_note(misses, CampaignCases.diff(CampaignBand.level_of(c["scene"]), c["level"], "levelOf %s" % c["scene"]))
	for c: Dictionary in f["isBandId"]:
		_note(misses, CampaignCases.diff(CampaignBand.is_band_id(c.get("v")), c["is"], "isBandId %s" % str(c.get("v"))))
	for c: Dictionary in f["knocks"]:
		_note(misses, CampaignCases.diff(Array(CampaignBand.radiator_knock(c["rates"], c["gaps"])), c["out"], "radiatorKnock"))
	for c: Dictionary in f["merges"]:
		var into: Dictionary = CampaignRules.new_campaign()
		into["band"] = (c["into"] as Dictionary).duplicate(true)
		_note(misses, CampaignCases.diff(CampaignBand.merge_band(into, c["from"]), c["added"], "mergeBand added"))
		_note(misses, CampaignCases.diff(into["band"], c["after"], "mergeBand after"))
	for c: Dictionary in f["kits"]:
		var into: Dictionary = CampaignRules.new_campaign()
		into["kit"] = (c["into"] as Dictionary).duplicate(true)
		_note(misses, CampaignCases.diff(Kit.merge_kit(into, c["from"]), c["added"], "mergeKit added"))
		_note(misses, CampaignCases.diff(into["kit"], c["after"], "mergeKit after"))
	var s: Dictionary = CampaignRules.new_campaign()
	for c: Dictionary in f["finds"]:
		_note(misses, CampaignCases.diff(CampaignBand.find_instrument(s, c["id"]), c["result"], "findInstrument %s" % c["id"]))
		_note(misses, CampaignCases.diff(s["band"]["found"], c["found"], "findInstrument %s found" % c["id"]))
	_note(misses, CampaignCases.diff([CampaignBand.strike_radiator(s), CampaignBand.strike_radiator(s)], f["strikes"], "strikeRadiator"))
	var k: Dictionary = CampaignRules.new_campaign()
	for c: Dictionary in f["pieces"]:
		_note(misses, CampaignCases.diff(Kit.find_piece(k, c["id"]), c["result"], "findPiece %s" % c["id"]))
		_note(misses, CampaignCases.diff(k["kit"]["found"], c["found"], "findPiece %s found" % c["id"]))
	var pieces: Array = []
	for id: String in Kit.KIT_IDS:
		var p: Kit.KitPiece = Kit.kit_piece(id)
		pieces.append({"id": p.id, "name": p.name, "line": p.line, "scene": p.scene, "sprite": p.sprite})
	_note(misses, CampaignCases.diff(pieces, f["kitPieces"], "kitPiece"))
	check(Kit.kit_piece("kazoo") == null, "kitPiece of an unknown id: none")
	check(misses.is_empty(), "%d differ, first: %s" % [misses.size(), misses[0] if misses.size() else ""])

func test_band_helpers_have_the_ts_data() -> void:
	var r: CampaignBand.Instrument = CampaignBand.RADIATOR
	check_eq([r.name, r.short, r.sound, r.line, r.scene], ["THE PROFESSOR'S RADIATOR", "RADIATOR", "TONK",
		"IT KEEPS TIME. NOBODY ASKED IT TO.", "8.2"])
	check_eq(CampaignBand.has_instrument(CampaignRules.new_campaign(), "echo-bucket"), false)
	var s: Dictionary = CampaignRules.new_campaign()
	Kit.find_piece(s, "horn")
	check_eq(Kit.has_piece(s, "horn"), true)
	check_eq(Kit.kit_complete(s["kit"]), false)
	for id: String in Kit.KIT_IDS:
		Kit.find_piece(s, id)
	check_eq(Kit.kit_complete(s["kit"]), true)
	check_eq(Kit.is_kit_id("seal"), true)
	check_eq(Kit.is_kit_id(5.0), false)

# --- helpers ----------------------------------------------------------------------------------------------------------

func _same(got: Variant, want: Variant) -> void:
	var d: String = CampaignCases.diff(got, want)
	if d != "":
		failures.append("%s: %s" % [current, d])

static func _note(misses: Array[String], d: String) -> void:
	if d != "":
		misses.append(d)
