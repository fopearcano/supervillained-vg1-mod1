extends TestCase
## Port of tests/settings.test.ts (Settings, Records and Storage: godot/src/core/state/; Format.level_label): each it()
## as a test_* method. The TS replaces localStorage with a memory store before each test; here each test points
## Storage.dir at a scratch folder (user://test-storage/settings/), empties it first and removes it after, and "the
## item" of a key is its file there (`_put` and `_item` stand for localStorage.setItem and getItem).
## Fixtures (scripts/godot/dump/settings.dump.ts, the real loadSettings, saveSettings and records.ts over Chromium's
## localStorage): `settings/load`, what loadSettings makes of each saved text and the JSON saveSettings writes of it,
## compared parsed (strings, booleans and integers exactly, other numbers within check_near, key order free);
## `settings/records`, the records' and coins' calls in order with their results and the items' texts at the end.

const SCRATCH: String = "user://test-storage/settings/"
const GAME_DIR: String = "user://storage/"

## The mismatches of a fixture table, counted: the first is reported, not one failure per case.
var _misses: int = 0
var _first_miss: String = ""

func _begin() -> void:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH

func _end() -> void:
	_wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = GAME_DIR

static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)

## localStorage.setItem('supervillained:' + key, text); null removes it.
func _put(key: String, text: Variant) -> void:
	var path: String = Storage.path_of(key)
	if text == null:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		return
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer((text as String).to_utf8_buffer())
	f.close()

## localStorage.getItem('supervillained:' + key): the text, or null.
func _item(key: String) -> Variant:
	var path: String = Storage.path_of(key)
	if not FileAccess.file_exists(path):
		return null
	return FileAccess.get_file_as_string(path)

func _settings(muted: bool, music: float, sounds: float, text_speed: String, difficulty: String, lives: float,
		controls: Settings.ControlSettings, new_art: bool, world: String, landscape: bool) -> Settings:
	var s: Settings = Settings.new()
	s.muted = muted
	s.music = music
	s.sounds = sounds
	s.text_speed = text_speed
	s.difficulty = difficulty
	s.lives = lives
	s.controls = controls
	s.new_art = new_art
	s.world = world
	s.landscape = landscape
	s.run_default_v2 = true
	return s

## `{ ...DEFAULT_CONTROLS, ...change }` as the TS object.
func _controls_json(change: Dictionary = {}) -> Dictionary:
	var c: Dictionary = Settings.DEFAULT_CONTROLS.duplicate()
	c.merge(change, true)
	return c

func _controls(c: Dictionary) -> Settings.ControlSettings:
	var out: Settings.ControlSettings = Settings.ControlSettings.new()
	out.swipe_up = c["swipeUp"]
	out.swipe_down = c["swipeDown"]
	out.double_tap = c["doubleTap"]
	out.run = c["run"]
	out.switcher = c["switcher"]
	out.hand = c["hand"]
	return out

# --- describe('storage without localStorage') -------------------------------------------------------------------------

## The TS deletes localStorage; here the folder cannot exist (a file stands where it would be).
func test_falls_back_silently() -> void:
	_begin()
	var f: FileAccess = FileAccess.open(SCRATCH + "blocked", FileAccess.WRITE)
	f.store_string("a file, not a folder")
	f.close()
	Storage.dir = SCRATCH + "blocked/"
	check_eq(Storage.get_value("x", 42.0), 42.0)
	Storage.set_value("x", 1.0)
	check_eq(Storage.get_value("x", 42.0), 42.0, "nothing was written")
	_end()

## The TS's getItem and setItem throw; here the key's file is a folder: it can be neither read nor replaced.
func test_survives_a_throwing_local_storage() -> void:
	_begin()
	DirAccess.make_dir_recursive_absolute(SCRATCH + "x.json")
	check_eq(Storage.get_value("x", "fallback"), "fallback")
	Storage.set_value("x", 1.0)
	check_eq(Storage.get_value("x", "fallback"), "fallback")
	check(not FileAccess.file_exists(SCRATCH + "x.json.tmp"), "no temporary file is left")
	_end()

# --- describe('settings, records and coins') -----------------------------------------------------------------------

func test_persists_mute_the_music_and_sounds_levels_text_speed_and_lives() -> void:
	_begin()
	check_eq(Settings.load_settings().muted, false)
	check_eq(Settings.load_settings().text_speed, "normal")
	check_bits(Settings.load_settings().lives, 2.0)
	Settings.save_settings(_settings(true, 0.25, 1.0, "fast", "crusader", 5.0, Settings.default_controls(), true, "globe", false))
	check_eq(Settings.load_settings().to_json(), {"muted": true, "music": 0.25, "sounds": 1.0, "textSpeed": "fast",
		"difficulty": "crusader", "lives": 5.0, "controls": Settings.DEFAULT_CONTROLS, "newArt": true, "world": "globe",
		"landscape": false, "runDefaultV2": true})
	_end()

func test_turns_with_the_phone_unless_landscape_was_turned_off() -> void:
	_begin()
	check_eq(Settings.load_settings().landscape, true)
	Storage.set_value("settings", {"landscape": "no"})
	check_eq(Settings.load_settings().landscape, true)
	Storage.set_value("settings", {"landscape": false})
	check_eq(Settings.load_settings().landscape, false)
	_end()

func test_defaults_to_vibrant_color_ink_when_there_is_no_valid_saved_art_preference() -> void:
	_begin()
	check_eq(Settings.load_settings().new_art, true)
	Storage.set_value("settings", {"art": "new", "newArt": "yes"})
	check_eq(Settings.load_settings().new_art, true)
	Storage.set_value("settings", {"newArt": false})
	check_eq(Settings.load_settings().new_art, false)
	Storage.set_value("settings", {"newArt": true})
	check_eq(Settings.load_settings().new_art, true)
	_end()

func test_draws_the_world_flat_unless_curved_or_globe_was_chosen() -> void:
	_begin()
	check_eq(Settings.load_settings().world, "flat")
	Storage.set_value("settings", {"world": "round"})
	check_eq(Settings.load_settings().world, "flat")
	Storage.set_value("settings", {"world": "globe"})
	check_eq(Settings.load_settings().world, "globe")
	check_eq(Settings.next_world_look("flat"), "curved")
	check_eq(Settings.next_world_look("curved"), "globe")
	check_eq(Settings.next_world_look("globe"), "flat")
	_end()

func test_plays_at_knight_unless_another_difficulty_was_chosen() -> void:
	_begin()
	check_eq(Settings.load_settings().difficulty, "knight")
	Storage.set_value("settings", {"difficulty": "page"})
	check_eq(Settings.load_settings().difficulty, "knight")
	Storage.set_value("settings", {"difficulty": "squire"})
	check_eq(Settings.load_settings().difficulty, "squire")
	check_eq(Settings.next_difficulty("squire"), "knight")
	check_eq(Settings.next_difficulty("knight"), "crusader")
	check_eq(Settings.next_difficulty("crusader"), "squire")
	_end()

func test_difficulty_query_picks_the_level_for_this_visit_else_the_saved_one() -> void:
	check_eq(Settings.difficulty_for("knight", "?auto=1&difficulty=crusader"), "crusader")
	check_eq(Settings.difficulty_for("crusader", "?difficulty=squire"), "squire")
	check_eq(Settings.difficulty_for("squire", "?difficulty=hard"), "squire")
	check_eq(Settings.difficulty_for("knight", ""), "knight")

func test_world_query_picks_the_look_for_this_visit_else_the_saved_one() -> void:
	check_eq(Settings.world_look_for("flat", "?skip=game&world=globe"), "globe")
	check_eq(Settings.world_look_for("globe", "?world=flat"), "flat")
	check_eq(Settings.world_look_for("curved", "?world=wavy"), "curved")
	check_eq(Settings.world_look_for("curved", ""), "curved")

func test_with_nothing_saved_music_and_sounds_both_start_at_the_default_level() -> void:
	_begin()
	var s: Settings = Settings.load_settings()
	check_bits(s.music, Config.AUDIO.DEFAULT_VOLUME)
	check_bits(s.sounds, Config.AUDIO.DEFAULT_VOLUME)
	check(not s.to_json().has("volume"), "no volume")
	_end()

func test_an_old_save_with_one_volume_gives_that_level_to_both_and_the_next_save_drops_it() -> void:
	_begin()
	# What the game saved before MUSIC and SOUNDS: mute, one volume, text speed, lives, controls
	# (RUN on HOLD, its default then: PUSH STICK now).
	var old: Dictionary = {"muted": false, "volume": 0.5, "textSpeed": "slow", "lives": 3.0,
		"controls": _controls_json({"run": "hold", "hand": "left"})}
	_put("settings", JsJson.stringify(old))
	var s: Settings = Settings.load_settings()
	check_eq(s.to_json(), {"muted": false, "music": 0.5, "sounds": 0.5, "textSpeed": "slow", "difficulty": "knight",
		"lives": 3.0, "controls": _controls_json({"hand": "left"}), "newArt": true, "world": "flat", "landscape": true,
		"runDefaultV2": true})
	Settings.save_settings(s)
	var saved: Variant = JsJson.parse(_item("settings"))
	check(saved is Dictionary and not (saved as Dictionary).has("volume"), "the save drops volume")
	check(saved is Dictionary and saved["music"] == 0.5 and saved["sounds"] == 0.5, "music and sounds saved")
	# An old VOLUME out of range is clamped; a level already saved wins over it.
	_put("settings", JsJson.stringify({"volume": 3.0}))
	var a: Settings = Settings.load_settings()
	check(a.music == 1.0 and a.sounds == 1.0, "volume 3 is clamped")
	_put("settings", JsJson.stringify({"volume": 0.25, "music": 0.0}))
	var b: Settings = Settings.load_settings()
	check(b.music == 0.0 and b.sounds == 0.25, "a saved level wins")
	_end()

func test_repairs_corrupted_levels_one_by_one() -> void:
	_begin()
	_put("settings", JsJson.stringify({"music": "loud", "sounds": -2.0}))
	var a: Settings = Settings.load_settings()
	check(a.music == Config.AUDIO.DEFAULT_VOLUME and a.sounds == 0.0, "loud and -2")
	_put("settings", JsJson.stringify({"volume": "max", "music": null, "sounds": 7.0}))
	var b: Settings = Settings.load_settings()
	check(b.music == Config.AUDIO.DEFAULT_VOLUME and b.sounds == 1.0, "max, null and 7")
	# A save that is not an object at all.
	for raw: String in ["null", "0.5", "\"loud\"", "[1, 2]"]:
		_put("settings", raw)
		var s: Settings = Settings.load_settings()
		check(s.muted == false and s.music == Config.AUDIO.DEFAULT_VOLUME and s.sounds == Config.AUDIO.DEFAULT_VOLUME, raw)
	_end()

func test_persists_the_controls_and_old_saves_get_the_default_controls() -> void:
	_begin()
	check_eq(Settings.load_settings().controls.to_json(), Settings.DEFAULT_CONTROLS)
	var mine: Dictionary = {"swipeUp": "bark", "swipeDown": "off", "doubleTap": "switch", "run": "toggle", "switcher": false, "hand": "left"}
	var s: Settings = Settings.load_settings()
	s.controls = _controls(mine)
	Settings.save_settings(s)
	check_eq(Settings.load_settings().controls.to_json(), mine)
	_end()

func test_run_push_stick_is_the_default_and_a_new_install_has_nothing_to_switch() -> void:
	_begin()
	check_eq(Settings.DEFAULT_CONTROLS["run"], "stick")
	var s: Settings = Settings.load_settings()
	check_eq(s.controls.run, "stick")
	check_eq(s.run_default_v2, true)
	_end()

func test_an_old_saves_run_hold_becomes_push_stick_once_tap_on_off_stays() -> void:
	_begin()
	# Saved before the switch: no runDefaultV2, RUN on HOLD, the rest the player's own.
	var controls: Dictionary = {"swipeUp": "bark", "swipeDown": "off", "doubleTap": "switch", "run": "hold", "switcher": false, "hand": "left"}
	var before: Dictionary = {"muted": true, "music": 0.25, "sounds": 0.5, "textSpeed": "fast", "lives": 3.0, "controls": controls, "newArt": false}
	_put("settings", JsJson.stringify(before))
	var s: Settings = Settings.load_settings()
	var switched: Dictionary = controls.duplicate()
	switched["run"] = "stick"
	check_eq(s.controls.to_json(), switched)
	check(s.muted == true and s.music == 0.25 and s.sounds == 0.5 and s.text_speed == "fast" and s.lives == 3.0
		and s.new_art == false and s.run_default_v2 == true, "the rest is kept")
	# Not saved yet: loading again switches it again (nothing changed for the player meanwhile).
	check_eq(Settings.load_settings().controls.run, "stick")
	Settings.save_settings(s)
	var saved: Variant = JsJson.parse(_item("settings"))
	check(saved is Dictionary and saved["runDefaultV2"] == true and saved["controls"]["run"] == "stick", "saved marks it done")
	# A save from before with TAP ON/OFF: the player chose it, it stays.
	var toggled: Dictionary = before.duplicate(true)
	toggled["controls"]["run"] = "toggle"
	_put("settings", JsJson.stringify(toggled))
	check_eq(Settings.load_settings().controls.run, "toggle")
	# Older still, with no controls at all: the default.
	_put("settings", JsJson.stringify({"muted": false}))
	check_eq(Settings.load_settings().controls.run, "stick")
	_end()

func test_once_switched_hold_chosen_again_in_controls_stays_hold() -> void:
	_begin()
	_put("settings", JsJson.stringify({"controls": _controls_json({"run": "hold"})}))
	var s: Settings = Settings.load_settings()
	check_eq(s.controls.run, "stick")
	# CONTROLS > RUN: HOLD (Game.update_settings saves all the settings, runDefaultV2 with them).
	s.controls.run = "hold"
	Settings.save_settings(s)
	check_eq(Settings.load_settings().controls.run, "hold")
	check_eq(Settings.load_settings().controls.run, "hold")
	# Only `true` marks it done.
	_put("settings", JsJson.stringify({"runDefaultV2": "yes", "controls": {"run": "hold"}}))
	check_eq(Settings.load_settings().controls.run, "stick")
	_end()

func test_repairs_unknown_control_values_one_by_one() -> void:
	check_eq(Settings.valid_controls({"swipeUp": "laser", "swipeDown": "run", "run": "sometimes", "switcher": "yes", "hand": "both"}).to_json(),
		_controls_json({"swipeDown": "run"}))
	check_eq(Settings.valid_controls(null).to_json(), Settings.DEFAULT_CONTROLS)
	for run: String in Settings.RUN_MODES:
		check_eq(Settings.valid_controls({"run": run}).run, run)

func test_falls_back_to_normal_text_speed_for_unknown_values() -> void:
	_begin()
	_put("settings", JsJson.stringify({"textSpeed": "warp"}))
	check_eq(Settings.load_settings().text_speed, "normal")
	_end()

func test_keeps_the_best_score_best_stars_and_best_time() -> void:
	_begin()
	check_eq(Records.save_record("l1", {"score": 1000.0, "stars": 3.0, "time": 120.0}), true)
	check_eq(Records.save_record("l1", {"score": 800.0, "stars": 4.5, "time": 100.0}), false)
	check_eq(Records.best_for("l1"), {"score": 1000.0, "stars": 4.5, "time": 100.0})
	check_eq(Records.save_record("l1", {"score": 1500.0, "stars": 2.0, "time": 200.0}), true)
	check_eq(Records.best_for("l1")["score"], 1500.0)
	check(Records.best_for("nope") == null, "no record is null")
	_end()

func test_accumulates_coins() -> void:
	_begin()
	check_bits(Records.load_coins(), 0.0)
	Records.add_coins(5.0)
	check_bits(Records.add_coins(10.0), 15.0)
	check_bits(Records.load_coins(), 15.0)
	_end()

func test_ignores_corrupted_data() -> void:
	_begin()
	_put("coins", "\"lots\"")
	_put("settings", "{not json")
	check_bits(Records.load_coins(), 0.0)
	check_eq(Settings.load_settings().muted, false)
	_end()

# --- describe('stepping through a setting (OPTIONS, the pause menus, CONTROLS)') ---------------------------------------

func test_cycles_a_music_sounds_level_upward_the_loudest_back_to_off() -> void:
	check_bits(Settings.next_level(0.0), 0.25)
	check_bits(Settings.next_level(0.25), 0.5)
	check_bits(Settings.next_level(0.5), 0.7)
	check_bits(Settings.next_level(0.7), 1.0)
	check_bits(Settings.next_level(1.0), 0.0)
	# A level between steps (hand-edited storage) goes to the step just above it.
	check_bits(Settings.next_level(0.6), 0.7)
	check_bits(Settings.next_level(0.1), 0.25)
	# From any step, five presses come back to it.
	for v: float in Settings.LEVEL_STEPS:
		var l: float = v
		for k: int in Settings.LEVEL_STEPS.size():
			l = Settings.next_level(l)
			check(Settings.LEVEL_STEPS.has(l), "%s is a step" % l)
		check_bits(l, v)

func test_labels_a_level_as_the_menus_show_it_short_enough_for_the_pause_menu() -> void:
	var labels: Array[String] = []
	for v: float in Settings.LEVEL_STEPS:
		labels.append(Format.level_label(v))
	check_eq(labels, ["OFF", "25%", "50%", "70%", "100%"] as Array[String])
	# The pause menu's buttons are 132 px wide; the pixel font is 8 px a glyph.
	for v: float in Settings.LEVEL_STEPS:
		check(("MUSIC: %s" % Format.level_label(v)).length() * 8 <= 132, "MUSIC row")
		check(("SOUNDS: %s" % Format.level_label(v)).length() * 8 <= 132, "SOUNDS row")

func test_cycles_the_text_speed_and_the_gesture_bindings_in_their_listed_order() -> void:
	check_eq(Settings.next_text_speed("slow"), "normal")
	check_eq(Settings.next_text_speed("instant"), "slow")
	check_eq(Settings.next_binding("off"), Settings.GESTURE_BINDINGS[1])
	check_eq(Settings.next_binding(Settings.GESTURE_BINDINGS[Settings.GESTURE_BINDINGS.size() - 1]), "off")

func test_the_walks_controls_know_no_sword_shield_or_switcher() -> void:
	check_eq(Settings.WALK_GESTURE_BINDINGS, ["off", "action", "bark", "run"] as Array[String])
	for b: String in Settings.WALK_GESTURE_BINDINGS:
		check_eq(Settings.walk_binding(b), b)
	for b: String in ["sword", "shield", "switch"]:
		check_eq(Settings.walk_binding(b), "off")
	# The full game's defaults read OFF, OFF, BARK in the walk.
	check_eq([Settings.walk_binding(Settings.DEFAULT_CONTROLS["swipeUp"]), Settings.walk_binding(Settings.DEFAULT_CONTROLS["swipeDown"]),
		Settings.walk_binding(Settings.DEFAULT_CONTROLS["doubleTap"])], ["off", "off", "bark"])
	check_eq(Settings.next_walk_binding("off"), "action")
	check_eq(Settings.next_walk_binding("bark"), "run")
	check_eq(Settings.next_walk_binding("run"), "off")
	# From a knight's binding (shown as OFF), the next is the one after OFF.
	check_eq(Settings.next_walk_binding("sword"), "action")
	for b: String in Settings.GESTURE_BINDINGS:
		check(Settings.WALK_GESTURE_BINDINGS.has(Settings.next_walk_binding(b)), b)

func test_cycles_run_push_stick_hold_tap_on_off_and_back() -> void:
	check_eq(Settings.next_run_mode("stick"), "hold")
	check_eq(Settings.next_run_mode("hold"), "toggle")
	check_eq(Settings.next_run_mode("toggle"), "stick")

# --- The fixtures -------------------------------------------------------------------------------------------------

## `got` against `want` as JSON values: the same keys (order free) and lengths, strings, booleans and integers equal,
## other numbers within check_near (the phase's rule for every save). Counts the first mismatch.
func _same_json(got: Variant, want: Variant, at: String) -> void:
	var why: String = _json_diff(got, want)
	if why != "":
		_misses += 1
		if _first_miss == "":
			_first_miss = "%s: %s" % [at, why]

func _json_diff(got: Variant, want: Variant) -> String:
	if (typeof(want) == TYPE_FLOAT or typeof(want) == TYPE_INT) and (typeof(got) == TYPE_FLOAT or typeof(got) == TYPE_INT):
		var g: float = float(got)
		var w: float = float(want)
		var same: bool = g == w if is_finite(w) and w == floorf(w) else TestCase.near(g, w)
		return "" if same else "%s vs %s" % [JsNumber.bits(g), JsNumber.bits(w)]
	if typeof(got) != typeof(want):
		return "%s (%s) vs %s (%s)" % [str(got), type_string(typeof(got)), str(want), type_string(typeof(want))]
	if want is Dictionary:
		var g: Dictionary = got
		var w: Dictionary = want
		if g.size() != w.size():
			return "keys %s vs %s" % [g.keys(), w.keys()]
		for k: Variant in w:
			if not g.has(k):
				return "no key %s" % k
			var d: String = _json_diff(g[k], w[k])
			if d != "":
				return "%s: %s" % [k, d]
		return ""
	if want is Array:
		var ga: Array = got
		var wa: Array = want
		if ga.size() != wa.size():
			return "length %d vs %d" % [ga.size(), wa.size()]
		for k: int in wa.size():
			var d: String = _json_diff(ga[k], wa[k])
			if d != "":
				return "[%d]: %s" % [k, d]
		return ""
	return "" if got == want else "%s vs %s" % [str(got), str(want)]

func _report(what: String) -> void:
	check(_misses == 0, "%s: %d differ, the first at %s" % [what, _misses, _first_miss])
	_misses = 0
	_first_miss = ""

func test_loading_and_saving_the_saved_texts_match_the_ts() -> void:
	var cases: Variant = Fixtures.load("settings/load")
	check(cases != null, "fixture settings/load")
	if cases == null:
		return
	check((cases as Array).size() > 300, "%d cases" % (cases as Array).size())
	_begin()
	for c: Dictionary in cases:
		var raw: Variant = c["raw"]
		var at: String = "raw %s" % ("null" if raw == null else (raw as String).c_escape())
		_put("settings", raw)
		var s: Settings = Settings.load_settings()
		_same_json(s.to_json(), c["loaded"], at + ", loaded")
		Settings.save_settings(s)
		var mine: Variant = JsJson.parse(_item("settings"))
		var theirs: Variant = JsJson.parse(c["saved"])
		check(not JsJson.failed(mine) and not JsJson.failed(theirs), at + ": both saves parse")
		_same_json(mine, theirs, at + ", saved")
	_report("settings/load")
	_end()

func test_records_and_coins_match_the_ts() -> void:
	var seqs: Variant = Fixtures.load("settings/records")
	check(seqs != null, "fixture settings/records")
	if seqs == null:
		return
	_begin()
	for seq: Dictionary in seqs:
		var at0: String = "records %s, coins %s" % [seq["records"], seq["coins"]]
		_put("records", seq["records"])
		_put("coins", seq["coins"])
		for op: Array in seq["ops"]:
			var at: String = "%s: %s" % [at0, str(op)]
			match op[0]:
				"saveRecord":
					_same_json(Records.save_record(op[1], op[2]), op[3], at)
				"bestFor":
					_same_json(Records.best_for(op[1]), op[2], at)
				"loadRecords":
					_same_json(Records.load_records(), op[1], at)
				"loadCoins":
					check_bits(Records.load_coins(), Fixtures.num(op[1]), at)
				"addCoins":
					check_bits(Records.add_coins(Fixtures.num(op[1])), Fixtures.num(op[2]), at)
				_:
					check(false, "unknown call %s" % op[0])
		var end: Dictionary = seq["end"]
		for key: String in ["records", "coins"]:
			var want: Variant = end[key]
			var got: Variant = _item(key)
			if want == null:
				check(got == null, "%s: no %s item" % [at0, key])
			elif got == null:
				check(false, "%s: the %s item is missing" % [at0, key])
			else:
				_same_json(JsJson.parse(got), JsJson.parse(want), "%s: %s at the end" % [at0, key])
	_report("settings/records")
	_end()
