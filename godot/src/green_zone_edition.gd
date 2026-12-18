## Port of src/greenZoneEdition.ts
## The Green Zone test edition (the export presets "Web Green Zone" and "Android Green Zone", entry
## main_green_zone.gd): what its boot builds and the files it ships. The lists are data, godot/data/
## green_zone_edition.json (exported from the TS's plain data, which vite.config.ts reads, in phases 06 to 15);
## scripts/godot/edition_filter.py writes the presets' filters from them, and godot/tests/unit/test_green_zone_edition.gd
## checks them against the level data, the sprite manifest and the presets.
##
## (`class_name GreenZoneEdition`: the module's constants are static vars read from the JSON (EDITION_BOOT a
## Build.BootArt); `editionBank` is `edition_bank`, its result the inner class `EditionBank` (`manifest`, `files`); the
## TS interface BankManifest is the manifest's Dictionary (JSON keys). The cut manifests of both banks,
## godot/data/edition/<bank>.json, which EnvironmentArt reads in the edition, are written with `edition_bank` by
## godot/tools/export_tools_data.gd since phase 16 (`npm run tools-data`, after an art delivery; the export
## wrote them before).)
class_name GreenZoneEdition
extends RefCounted

static var _data: Dictionary = JsData.load("res://data/green_zone_edition.json")

## The test edition's line under the title, longest first: the title shows the first that fits the
## screen (TitleScene: with its letter spacing, else without; the shorter text on a window under
## 192 px wide: the narrowest the display gives elsewhere is DISPLAY.MIN_WIDTH).
static var EDITION_TAGS: Array[String] = _strings(_data["EDITION_TAGS"])

## The walk's cast: Zampanò, the cats, Bagnaskiz, and his band in the ambush (Jack, Watson).
static var WALK_CHARACTERS: Array[String] = _strings(_data["WALK_CHARACTERS"])

## The edition's boot: the walk's cast only, and the story items drawn in code (their strips are not shipped).
static var EDITION_BOOT: Build.BootArt = Build.BootArt.from_data(_data["EDITION_BOOT"])

## The environment art banks (OPTIONS > ART switches between them), as folders of godot/art/.
static var EDITION_BANKS: Array[String] = _strings(_data["EDITION_BANKS"])

## The environment zones of the walk and of the title's backdrop (the same park), in both banks.
static var EDITION_ZONES: Array[String] = _strings(_data["EDITION_ZONES"])

## The other files of godot/art/ the edition ships: the RUN button's icon and the walk cast's delivered sheets (until
## the switch-over also the TS web page's icons, which the Godot web builds take from godot/branding/web/).
static var EDITION_FILES: Array[String] = _strings(_data["EDITION_FILES"])


static func _strings(a: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(a)
	return out


## A bank cut down for the edition: `manifest` lists only EDITION_ZONES, their theme lookups, and the bank's
## exit-threshold drawings when it has them (the floor designs are the story stages': the walk draws none); `files`
## the bank's files that manifest names, relative to the bank's folder.
class EditionBank extends RefCounted:
	var manifest: Dictionary
	var files: Array[String]

	func _init(p_manifest: Dictionary, p_files: Array[String]) -> void:
		manifest = p_manifest
		files = p_files


## A bank cut down for the edition (the TS's vite.config.ts writes it; here godot/tools/export_tools_data.gd writes it
## into godot/data/edition/). A zone the manifest lacks is an error (the TS throws) and gives null.
static func edition_bank(manifest: Dictionary) -> EditionBank:
	var zones: Dictionary = {}
	var files: Array[String] = []
	var all_zones: Dictionary = manifest["zones"]
	for id: String in EDITION_ZONES:
		var zone: Variant = all_zones.get(id)
		if zone == null:
			push_error("greenzone edition: no zone %s" % id)
			return null
		zones[id] = zone
		files.append(String(zone["image"]))
		if (zone as Dictionary).get("terrain") != null and String(zone["terrain"]) != "":
			files.append(String(zone["terrain"]))
		if (zone as Dictionary).get("buildings") != null:
			files.append(String(zone["buildings"]["image"]))
	var kept: Callable = func(lookup: Variant) -> Dictionary:
		var out: Dictionary = {}
		if lookup is Dictionary:
			for k: String in (lookup as Dictionary):
				if zones.has(String(lookup[k])):
					out[k] = lookup[k]
		return out
	var chapter_themes: Dictionary = {}
	var themes: Variant = manifest.get("chapterThemes")
	if themes is Dictionary:
		for chapter: String in (themes as Dictionary):
			var lookup: Dictionary = kept.call(themes[chapter])
			if lookup.size() > 0:
				chapter_themes[chapter] = lookup
	var cut: Dictionary = {"version": manifest["version"], "chapterThemes": chapter_themes,
		"themeFallbacks": kept.call(manifest.get("themeFallbacks")), "zones": zones}
	var landmarks: Variant = manifest.get("landmarks")
	if landmarks != null:
		cut["landmarks"] = landmarks
		files.append(String(landmarks["image"]))
	return EditionBank.new(cut, files)
