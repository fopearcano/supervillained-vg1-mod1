extends TestCase
## The automation contract (docs/AUTOMATION.md; written in port phase 15, docs/godot-port/phases/15-locks-screens.md,
## step E): every name the document says the automation reaches exists in the game as it is now, so a change that
## renames or hides one fails here, before a smoke, screens or lock run stops on it. Godot-only (the TypeScript game's
## list, docs/SCRIPT-CONTRACT.md, had no test; it is kept under the tag web-ts-final). The document's tables are read
## as written:
## - section 1, the bridge Sv (automation/sv.gd, the autoload; no class_name): a row's first cell `member` or `method()`;
## - section 2: subsection 2.1's rows, an Args field `field` or method `name()` (a row whose first cell is "(none)" is
##   an option with no field: its second cell `--option` must be read by name somewhere under godot/src, with
##   Args.param/text/flag, the playtest's `_flag` or JsUrl.search_param), and subsection 2.2's rows, a runner `name` of
##   Runner.RUNNERS whose script exists;
## - section 3: a kind `Name` that some file under godot/src sets (`kind = "Name"`, `var kind: String = "Name"`);
## - sections 4 and 5: `ClassName` (a global class_name, or Outer.Inner through the outer script's constants) and the
##   members in the second cell: `name()` a method (the script's, its base scripts', or the native base's: ClassDB;
##   `new()` asks that the class can be made), `name` a property, constant, signal, inner class or static variable
##   (a method written without its "()" is refused, and a property written with one);
## - section 4's tables of names reached by text: 4.12 a Storage key `key` that some file under godot/src outside
##   automation/ still holds (its text on a line with `Storage.` or a `KEY` constant), 4.13 an event `name` that such a
##   file still emits (`emit("name"`), 4.14 a path `res://...` that exists (a folder when it ends in "/").
## A row of those tables whose first cell holds backticks but is not one name is refused (a typo would skip it). The
## other tables (the output lines of 2.3) and the bullets (4.11's dictionary keys) are documentation only.
## `_missing(doc)` lists what does not exist; test_a_made_up_name_fails proves it on a sample document.

const DOC: String = "../docs/AUTOMATION.md"
const SV_PATH: String = "res://src/automation/sv.gd"
const ARGS_CLASS: String = "Args"
const RUNNER_CLASS: String = "Runner"
const AUTOMATION_DIR: String = "res://src/automation/"

## What the last `_missing` checked: rows read and members asked, by section.
var counts: Dictionary[String, int] = {}

var _globals: Dictionary[String, String] = {}
var _scripts: Dictionary[String, Script] = {}
var _names: Dictionary[int, Dictionary] = {}
var _kinds: Dictionary[String, bool] = {}
var _sources: Dictionary[String, String] = {}
var _storage_keys: Dictionary[String, bool] = {}
var _events: Dictionary[String, bool] = {}
var _cell_code: RegEx = RegEx.create_from_string("`([^`]+)`")
var _kind_set: RegEx = RegEx.create_from_string("(?m)^\\s*(?:var\\s+|self\\.)?kind\\s*(?::\\s*String\\s*)?=\\s*\"(\\w+)\"")
var _member_name: RegEx = RegEx.create_from_string("^[A-Za-z_]\\w*(\\(\\))?$")
var _class_path: RegEx = RegEx.create_from_string("^[A-Za-z_]\\w*(\\.[A-Za-z_]\\w*)*$")
var _storage_line: RegEx = RegEx.create_from_string("(?m)^.*(?:Storage\\.|KEY).*$")
var _string_literal: RegEx = RegEx.create_from_string("\"([^\"\\\\]*)\"")
var _emit_call: RegEx = RegEx.create_from_string("\\bemit\\(\\s*\"(\\w+)\"")


func test_every_name_in_the_contract_exists() -> void:
	var t0: int = Time.get_ticks_msec()
	var path: String = ProjectSettings.globalize_path("res://").path_join(DOC).simplify_path()
	check(FileAccess.file_exists(path), "the contract %s is there" % path)
	if not FileAccess.file_exists(path):
		return
	var missing: PackedStringArray = _missing(FileAccess.get_file_as_string(path))
	for m: String in missing:
		check(false, "AUTOMATION.md names %s" % m)
	# The document is the real one: every section read, and a fair share of rows in each.
	check(counts.get("sv", 0) >= 10, "section 1: %d Sv members read" % counts.get("sv", 0))
	check(counts.get("options", 0) >= 20, "section 2: %d options read" % counts.get("options", 0))
	check(counts.get("runners", 0) >= 5, "section 2: %d runners read" % counts.get("runners", 0))
	check(counts.get("kinds", 0) >= 20, "section 3: %d kinds read" % counts.get("kinds", 0))
	check(counts.get("classes", 0) >= 100, "section 4: %d class rows read" % counts.get("classes", 0))
	check(counts.get("members", 0) >= 500, "section 4: %d members read" % counts.get("members", 0))
	check(counts.get("private", 0) >= 10, "section 5: %d private members read" % counts.get("private", 0))
	for what: String in ["keys", "events", "paths"]:
		check(counts.get(what, 0) >= 1, "section 4: %d %s read" % [counts.get(what, 0), what])
	print("     automation contract: %d rows, %d names checked (Sv %d, options %d, runners %d, kinds %d, %d class rows with %d members, storage keys %d, events %d, paths %d, private %d), %d missing, %d ms" % [
		counts.get("rows", 0), counts.get("checked", 0), counts.get("sv", 0), counts.get("options", 0),
		counts.get("runners", 0), counts.get("kinds", 0), counts.get("classes", 0), counts.get("members", 0),
		counts.get("keys", 0), counts.get("events", 0), counts.get("paths", 0), counts.get("private", 0),
		missing.size(), Time.get_ticks_msec() - t0])


## The checker proves itself: a sample with every kind of row, real names pass, each made-up one is named.
func test_a_made_up_name_fails() -> void:
	var good: String = "\n".join([
		"# Sample", "", "## 1. The bridge", "", "| Member | What |", "|---|---|",
		"| `game()` | the Game |", "| `flow` | the flow |", "",
		"## 2. Options", "", "### 2.1 Args", "", "| Field | Option |", "|---|---|",
		"| `story` | `--story` |", "| `param()` | a method |", "| (none) | `--sub-levels` |", "",
		"### 2.2 Runners", "", "| Runner | File |", "|---|---|", "| `smoke` | smoke.gd |", "",
		"### 2.3 Lines", "", "| Line | Who |", "|---|---|", "| `shot <name> WxH -> <path>` | lock.mjs |", "",
		"## 3. Kinds", "", "| Kind | Where |", "|---|---|", "| `StoryScene` | story_scene.gd |", "| `Object` | step.gd |", "",
		"## 4. Members", "", "| Class | Members | Files |", "|---|---|---|",
		"| `Game` | `input`, `update_settings()`, `back_requested`, `BACKGROUND`, `window_override` | x |",
		"| `SvScene.SceneManager` | `top`, `replace_all()` | x |",
		"| `SvInput.Override` | `new()` | x |",
		"| `Config.STORY.HEAD_GEAR.LIFT` | `TIME` | x |",
		"| `SvRandom` | `draws`, `seed_from_args()` | x |",
		"| `JsMath` | `round()`, `SQRT2` | x |",
		"| `StoryScene` | `kind`, `root`, `update()`, `get_instance_id()` | x |",
		"| `PixelText` | `content`, `visible`, `queue_free()`, `draw` | x |",
		"| `SvScene` | `SceneManager` | x |",
		"| `CarriedLabel` | (by name only) | x |", "",
		"### 4.11 Keys", "", "- `Sv.art()`: `no_such_key` (smoke.gd)", "",
		"### 4.12 Storage keys", "", "| Key | Where | Files |", "|---|---|---|", "| `settings` | x | x |",
		"| `story` | x | x |", "",
		"### 4.13 Events", "", "| Event | Where | Files |", "|---|---|---|", "| `bark` | x | x |", "",
		"### 4.14 Paths", "", "| Path | What | Files |", "|---|---|---|", "| `res://data/themes.json` | x | x |",
		"| `res://data/maps/` | x | x |", "",
		"## 5. Private", "", "| Class | Member | Files | Why |", "|---|---|---|---|",
		"| `Threats` | `_cat_timer` | x | y |", "",
		"## 6. Regenerate", "",
	])
	var none: PackedStringArray = _missing(good)
	check(none.is_empty(), "a sample of real names passes (%s)" % ", ".join(none))
	check(counts.get("checked", 0) >= 20, "the sample's names were all asked (%d)" % counts.get("checked", 0))
	var made_up: Dictionary[String, String] = {
		"| `flow` | the flow |": "| `no_such_bridge` | x |",
		"| `game()` | the Game |": "| `game` | the Game written as a property |",
		"| `story` | `--story` |": "| `no_such_field` | `--no-such` |",
		"| (none) | `--sub-levels` |": "| (none) | `--no-such-option` |",
		"| `smoke` | smoke.gd |": "| `no_such_runner` | x |",
		"| `Object` | step.gd |": "| `NoSuchScene` | x |",
		"| `SvRandom` | `draws`, `seed_from_args()` | x |": "| `SvRandom` | `draws`, `no_such_draws`, `seed_from_args()` | x |",
		"| `SvInput.Override` | `new()` | x |": "| `SvInput.NoSuchInner` | `x` | x |",
		"| `CarriedLabel` | (by name only) | x |": "| `NoSuchClass` | (by name only) | x |",
		"| `Threats` | `_cat_timer` | x | y |": "| `Threats` | `_no_such_timer` | x | y |",
		"| `SvScene.SceneManager` | `top`, `replace_all()` | x |": "| `SvScene.SceneManager` | `top()`, `replace_all()` | x |",
		"| `JsMath` | `round()`, `SQRT2` | x |": "| `JsMath` | `round`, `SQRT2` | x |",
		"| `Config.STORY.HEAD_GEAR.LIFT` | `TIME` | x |": "| `Config.STORY` `HEAD_GEAR.LIFT` | `TIME` | x |",
		"| `story` | x | x |": "| `no-such-key` | x | x |",
		"| `bark` | x | x |": "| `noSuchEvent` | x | x |",
		"| `res://data/themes.json` | x | x |": "| `res://data/no_such.json` | x | x |",
		"| `res://data/maps/` | x | x |": "| `res://data/no_such/` | x | x |",
	}
	var expected: Dictionary[String, String] = {
		"| `flow` | the flow |": "no_such_bridge",
		"| `game()` | the Game |": "Sv.game",
		"| `story` | `--story` |": "no_such_field",
		"| (none) | `--sub-levels` |": "--no-such-option",
		"| `smoke` | smoke.gd |": "no_such_runner",
		"| `Object` | step.gd |": "NoSuchScene",
		"| `SvRandom` | `draws`, `seed_from_args()` | x |": "SvRandom.no_such_draws",
		"| `SvInput.Override` | `new()` | x |": "SvInput.NoSuchInner",
		"| `CarriedLabel` | (by name only) | x |": "NoSuchClass",
		"| `Threats` | `_cat_timer` | x | y |": "Threats._no_such_timer",
		"| `SvScene.SceneManager` | `top`, `replace_all()` | x |": "SvScene.SceneManager.top()",
		"| `JsMath` | `round()`, `SQRT2` | x |": "JsMath.round",
		"| `Config.STORY.HEAD_GEAR.LIFT` | `TIME` | x |": "not one name",
		"| `story` | x | x |": "no-such-key",
		"| `bark` | x | x |": "noSuchEvent",
		"| `res://data/themes.json` | x | x |": "res://data/no_such.json",
		"| `res://data/maps/` | x | x |": "res://data/no_such/",
	}
	for row: String in made_up:
		check(good.contains(row), "the sample holds %s" % row)
		var bad: PackedStringArray = _missing(good.replace(row, made_up[row]))
		check(bad.size() == 1 and bad[0].contains(expected[row]),
			"a made-up %s is named (%s)" % [expected[row], ", ".join(bad)])
	# A document without its sections is refused as a whole, not read as empty.
	check(_missing("# nothing here\n").size() > 0, "a document with no sections fails")


## What the document names that the game does not have ("section 4: Game.no_such()"): empty when everything exists.
func _missing(doc: String) -> PackedStringArray:
	counts = {}
	var out: PackedStringArray = PackedStringArray()
	var section: String = ""
	var sub: String = ""
	var seen: Dictionary[String, bool] = {}
	for raw: String in doc.split("\n"):
		var line: String = raw.strip_edges()
		if line.begins_with("## "):
			section = line.substr(3).get_slice(".", 0).strip_edges()
			sub = ""
			seen[section] = true
			continue
		if line.begins_with("### "):
			sub = line.substr(4).get_slice(" ", 0).strip_edges()
			continue
		if not line.begins_with("|") or line.begins_with("|-") or line.begins_with("| -"):
			continue
		var cells: PackedStringArray = _cells(line)
		if cells.size() < 2:
			continue
		var first: String = cells[0]
		var named: bool = section in ["1", "3", "4", "5"] or (section == "2" and sub in ["2.1", "2.2"])
		if named and first.contains("`") and _code(first) == "":
			_count("rows")
			out.append("section %s: a row whose first cell is not one name (%s)" % [section, first])
			continue
		match section:
			"1":
				var m: String = _code(first)
				if m == "":
					continue
				_count("rows")
				_count("sv")
				if not _has_member(_script_at(SV_PATH), m):
					out.append("section 1: Sv.%s" % m)
			"2":
				if sub == "2.1":
					var field: String = _code(first)
					if field == "" and first != "(none)":
						continue
					_count("rows")
					_count("options")
					if field == "":
						var option: String = _code(cells[1]).trim_prefix("--").get_slice("=", 0)
						if option != "" and not _option_read(option):
							out.append("section 2: the option --%s (read by no Args.param/text/flag)" % option)
						_count("checked")
						continue
					_count("checked")
					if not _has_member(_class_script(ARGS_CLASS), field):
						out.append("section 2: Args.%s" % field)
				elif sub == "2.2":
					var runner: String = _code(first)
					if runner == "":
						continue
					_count("rows")
					_count("runners")
					_count("checked")
					var table: Variant = _constant(_class_script(RUNNER_CLASS), "RUNNERS")
					var runners: Dictionary = table if table is Dictionary else {}
					if not runners.has(runner) or not ResourceLoader.exists(str(runners[runner])):
						out.append("section 2: the runner %s (Runner.RUNNERS)" % runner)
			"3":
				var kind: String = _code(first)
				if kind == "":
					continue
				_count("rows")
				_count("kinds")
				_count("checked")
				if not _known_kinds().has(kind):
					out.append("section 3: the kind %s (no file under godot/src sets it)" % kind)
			"4", "5":
				var cls: String = _code(first)
				if cls == "":
					continue
				if section == "4" and sub in ["4.12", "4.13", "4.14"]:
					_count("rows")
					_count("checked")
					if sub == "4.12":
						_count("keys")
						if not _known_storage_keys().has(cls):
							out.append("section 4: the Storage key %s (no file under godot/src outside automation/ uses it)" % cls)
					elif sub == "4.13":
						_count("events")
						if not _known_events().has(cls):
							out.append("section 4: the event %s (no file under godot/src outside automation/ emits it)" % cls)
					else:
						_count("paths")
						var there: bool = DirAccess.dir_exists_absolute(cls) if cls.ends_with("/") else FileAccess.file_exists(cls)
						if not cls.begins_with("res://") or not there:
							out.append("section 4: the path %s (not there)" % cls)
					continue
				if _class_path.search(cls) == null:
					_count("rows")
					out.append("section %s: a row whose first cell is not one name (%s)" % [section, first])
					continue
				_count("rows")
				_count("classes" if section == "4" else "private_rows")
				_count("checked")
				var script: Script = _class_script(cls)
				if script == null:
					out.append("section %s: the class %s" % [section, cls])
					continue
				for code: RegExMatch in _cell_code.search_all(cells[1]):
					var member: String = code.get_string(1)
					_count("members" if section == "4" else "private")
					if _member_name.search(member) == null:
						out.append("section %s: %s's member `%s` is not a name" % [section, cls, member])
						continue
					if not _has_member(script, member):
						out.append("section %s: %s.%s" % [section, cls, member])
	for s: String in ["1", "2", "3", "4", "5", "6"]:
		if not seen.has(s):
			out.append("the document has no section %s" % s)
	return out


func _count(what: String) -> void:
	counts[what] = counts.get(what, 0) + 1
	if what in ["sv", "members", "private"]:
		counts["checked"] = counts.get("checked", 0) + 1


## A table row's cells, without the outer bars (a `\\|` inside a cell is a bar of its text).
static func _cells(line: String) -> PackedStringArray:
	var inner: String = line.trim_prefix("|").trim_suffix("|").replace("\\|", "\u0001")
	var out: PackedStringArray = PackedStringArray()
	for c: String in inner.split("|"):
		out.append(c.replace("\u0001", "|").strip_edges())
	return out


## The cell's text when it is one name in backticks (`x`), else "".
func _code(cell: String) -> String:
	if cell.length() < 3 or not cell.begins_with("`") or not cell.ends_with("`") or cell.count("`") != 2:
		return ""
	return cell.substr(1, cell.length() - 2)


func _script_at(path: String) -> Script:
	if _scripts.has(path):
		return _scripts[path]
	var s: Script = load(path) as Script if ResourceLoader.exists(path) else null
	_scripts[path] = s
	return s


## A class by its name in the document: a global class_name, or Outer.Inner (Outer.Inner.Deeper) through the outer
## script's constants; null when there is none.
func _class_script(cls: String) -> Script:
	if _globals.is_empty():
		for c: Dictionary in ProjectSettings.get_global_class_list():
			_globals[str(c["class"])] = str(c["path"])
	var parts: PackedStringArray = cls.split(".")
	if not _globals.has(parts[0]):
		return null
	var s: Script = _script_at(_globals[parts[0]])
	for k: int in range(1, parts.size()):
		if s == null:
			return null
		var inner: Variant = _constant(s, parts[k])
		s = inner as Script if inner is Script else null
	return s


## A constant of the script or of its base scripts (an inner class is one), null when none.
func _constant(s: Script, const_name: String) -> Variant:
	var at: Script = s
	while at != null:
		var map: Dictionary = at.get_script_constant_map()
		if map.has(StringName(const_name)):
			return map[StringName(const_name)]
		at = at.get_base_script()
	return null


## Whether `member` (`name` or `name()`) exists on the script: its own, its base scripts', its native base's.
func _has_member(s: Script, member: String) -> bool:
	if s == null:
		return false
	var method: bool = member.ends_with("()")
	var member_name: String = member.trim_suffix("()")
	var names: Dictionary = _names_of(s)
	if method:
		if member_name == "new":
			return s.can_instantiate()
		return names["methods"].has(member_name) or ClassDB.class_has_method(s.get_instance_base_type(), member_name)
	if names["values"].has(member_name):
		return true
	# A method written without its "()" (a static one would pass the script's `in` below: it gives a Callable).
	if names["methods"].has(member_name) or ClassDB.class_has_method(s.get_instance_base_type(), member_name):
		return false
	# A static variable: Godot lists none in get_script_property_list; the script object answers for it.
	var at: Script = s
	while at != null:
		if member_name in at:
			return true
		at = at.get_base_script()
	var native: StringName = s.get_instance_base_type()
	if ClassDB.class_has_signal(native, member_name) or ClassDB.class_has_integer_constant(native, member_name):
		return true
	for p: Dictionary in ClassDB.class_get_property_list(native):
		if str(p["name"]) == member_name:
			return true
	return false


## The script's methods and its other names (properties, constants, signals), its base scripts' included; cached.
func _names_of(s: Script) -> Dictionary:
	var id: int = s.get_instance_id()
	if _names.has(id):
		return _names[id]
	var methods: Dictionary[String, bool] = {}
	var values: Dictionary[String, bool] = {}
	var at: Script = s
	while at != null:
		for m: Dictionary in at.get_script_method_list():
			methods[str(m["name"])] = true
		for p: Dictionary in at.get_script_property_list():
			values[str(p["name"])] = true
		for k: Variant in at.get_script_constant_map():
			values[str(k)] = true
		for g: Dictionary in at.get_script_signal_list():
			values[str(g["name"])] = true
		at = at.get_base_script()
	var names: Dictionary = {"methods": methods, "values": values}
	_names[id] = names
	return names


## Every .gd under godot/src: path -> text; read once.
func _source_texts() -> Dictionary[String, String]:
	if _sources.is_empty():
		var files: Array[String] = []
		_walk("res://src", files)
		for f: String in files:
			_sources[f] = FileAccess.get_file_as_string(f)
	return _sources


## Every kind some file under godot/src sets.
func _known_kinds() -> Dictionary[String, bool]:
	if _kinds.is_empty():
		for text: String in _source_texts().values():
			for m: RegExMatch in _kind_set.search_all(text):
				_kinds[m.get_string(1)] = true
	return _kinds


## Every Storage key a file under godot/src outside automation/ holds: the string literals on its lines with `Storage.`
## or a `KEY` constant (`Storage.get_value("settings", {})`, `const KEY: String = "story"`).
func _known_storage_keys() -> Dictionary[String, bool]:
	if _storage_keys.is_empty():
		for path: String in _source_texts():
			if path.begins_with(AUTOMATION_DIR):
				continue
			for line: RegExMatch in _storage_line.search_all(_sources[path]):
				for lit: RegExMatch in _string_literal.search_all(line.get_string()):
					_storage_keys[lit.get_string(1)] = true
	return _storage_keys


## Every event a file under godot/src outside automation/ emits by name (`events.emit("bark", ...)`).
func _known_events() -> Dictionary[String, bool]:
	if _events.is_empty():
		for path: String in _source_texts():
			if path.begins_with(AUTOMATION_DIR):
				continue
			for m: RegExMatch in _emit_call.search_all(_sources[path]):
				_events[m.get_string(1)] = true
	return _events


## Whether some file under godot/src reads the option `name` with Args.param, text or flag, the playtest's `_flag` or
## JsUrl.search_param on the query (`args.param("max")`, `_flag("from", "1.1")`, `search_param(..., "presses")`).
func _option_read(option: String) -> bool:
	var read: RegEx = RegEx.create_from_string("(?:param|text|flag)\\([^\\n]*\"%s\"" % option.replace("-", "\\-"))
	for text: String in _source_texts().values():
		if read.search(text) != null:
			return true
	return false


func _walk(dir: String, out: Array[String]) -> void:
	for d: String in DirAccess.get_directories_at(dir):
		_walk(dir.path_join(d), out)
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
