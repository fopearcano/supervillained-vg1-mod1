class_name JsLocalStorage
extends RefCounted
## The page's localStorage, read on the web export through JavaScriptBridge (new, no TS twin: docs/godot-port/README.md,
## D11; phases/17-platforms-release.md). The TypeScript game kept its saves there, every item named "supervillained:" and
## its key (src/core/state/storage.ts, PREFIX); the Godot build keeps them as files under user:// (Storage), and on the
## web it brings the TS game's items in once (Storage.import_legacy_once). Only reading: nothing here writes or removes
## an item, so the TS game's saves stay as they were.

## The TS game's prefix of its items (storage.ts's PREFIX).
const PREFIX: String = "supervillained:"

## Every item of this origin's localStorage whose name starts with PREFIX, as {key without the prefix: its text}, in
## the page's order. Empty off the web, where localStorage cannot be read (a private mode, a refused storage) or holds
## none. One call of JavaScript: the items as one JSON text of strings, read back exactly (JsJson.parse).
static func items() -> Dictionary:
	if not OS.has_feature("web"):
		return {}
	var js: String = ("(function () { try { var o = {}; var n = localStorage.length;"
		+ " for (var i = 0; i < n; i++) { var k = localStorage.key(i);"
		+ " if (k !== null && k.indexOf('" + PREFIX + "') === 0) o[k.slice(" + str(PREFIX.length()) + ")] = localStorage.getItem(k); }"
		+ " return JSON.stringify(o); } catch (e) { return null; } })()")
	var text: Variant = JavaScriptBridge.eval(js, true)
	if not text is String:
		return {}
	var parsed: Variant = JsJson.parse(text)
	if not parsed is Dictionary:
		return {}
	var out: Dictionary = {}
	for k: Variant in parsed:
		var v: Variant = parsed[k]
		if k is String and v is String:
			out[k] = v
	return out
