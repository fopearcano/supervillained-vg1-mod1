class_name JsLocation
extends RefCounted
## The browser's `location.search` (the page's query, "?story=7.3&art=new"), which the TS reads for the debug URLs
## (main.ts) and for the options a visit starts with (`?art=`, `?world=`, `?difficulty=`: Settings.world_look_for,
## Settings.difficulty_for, EnvironmentArt.chosen_art_bank). On the web export it is the page's own query; in the
## app and on the command line there is no URL, so the user arguments after "--" stand for it: `--world=globe`
## is `world=globe`, a bare `--auto` is `auto=1` (main.ts reads `?auto=1`). Read through JsUrl.search_param.

## Tests and automation may set the query of this run ("" = none set: the platform's own).
static var override: String = ""


## The query of this visit, with its leading "?" (or "" when there is none), as `location.search` gives it.
static func search() -> String:
	if override != "":
		return override
	if OS.has_feature("web"):
		var s: Variant = JavaScriptBridge.eval("location.search", true)
		return s if s is String else ""
	return from_args(OS.get_cmdline_user_args())


## The query the user arguments stand for: each `--name=value` (or `--name`, as `name=1`) as a parameter, in order;
## anything else is skipped.
static func from_args(args: PackedStringArray) -> String:
	var parts: PackedStringArray = []
	for arg: String in args:
		if not arg.begins_with("--") or arg.length() <= 2:
			continue
		var body: String = arg.substr(2)
		var eq: int = body.find("=")
		if eq < 0:
			parts.append(body.uri_encode() + "=1")
		else:
			parts.append(body.substr(0, eq).uri_encode() + "=" + body.substr(eq + 1).uri_encode())
	return "" if parts.is_empty() else "?" + "&".join(parts)
