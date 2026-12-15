class_name ConfigWalk
extends RefCounted
## Walks the config fixture (godot/tests/fixtures/config/config.json: tests/fixtures/config.json with its doubles as
## bits) beside Config (godot/src/config/config.gd, generated): used by tests/unit/test_config_lock.gd and by
## tools/config_readback.gd (which finds the leaves Godot's float parser reads to other bits).
##
## A leaf's path is written as gen_config.ts writes it: "STORY.MINI.OUTRO", "TREAT.GROUPS[0].WEIGHT",
## "AUDIO.FILE_GAIN.coin".

## Every difference: {"path": String, "kind": String, "want": String, "got": String}, kind "bits" (a double with
## other bits), "value" (a string, a boolean or an array's length), "type", "missing" (in the fixture, not in
## Config) or "extra" (in Config, not in the fixture).
static func diff(fixture: Variant, config: GDScript) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_node(fixture, config, "", out)
	return out

static func _add(out: Array[Dictionary], path: String, kind: String, want: Variant, got: Variant) -> void:
	out.append({"path": path, "kind": kind, "want": _text(want), "got": _text(got)})

static func _text(v: Variant) -> String:
	if v is float:
		return "%s (%s)" % [str(v), JsNumber.bits(v)]
	if v is GDScript:
		return "<class>"
	return str(v)

static func _node(want: Variant, got: Variant, path: String, out: Array[Dictionary]) -> void:
	if want is Dictionary:
		var members: Dictionary
		if got is GDScript:
			members = (got as GDScript).get_script_constant_map()
		elif got is Dictionary:
			members = got
		else:
			_add(out, path, "type", "an object", got)
			return
		var w: Dictionary = want
		for k: Variant in w:
			var p: String = str(k) if path == "" else "%s.%s" % [path, k]
			if not members.has(k):
				_add(out, p, "missing", w[k], null)
				continue
			_node(w[k], members[k], p, out)
		for k: Variant in members:
			if not w.has(k):
				_add(out, str(k) if path == "" else "%s.%s" % [path, k], "extra", null, members[k])
	elif want is Array:
		if not got is Array:
			_add(out, path, "type", "an array", got)
			return
		var w: Array = want
		var g: Array = got
		if w.size() != g.size():
			_add(out, path + ".length", "value", w.size(), g.size())
		for i: int in mini(w.size(), g.size()):
			_node(w[i], g[i], "%s[%d]" % [path, i], out)
	elif want is float:
		if not got is float:
			_add(out, path, "type", want, got)
		elif not (is_nan(want) and is_nan(got)) and JsNumber.raw(want) != JsNumber.raw(got):
			_add(out, path, "bits", want, got)
	elif typeof(got) != typeof(want) or got != want:
		_add(out, path, "value", want, got)
